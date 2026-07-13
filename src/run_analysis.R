# Melbourne Housing Analytics — full pipeline
# Cleans the data, fits models, saves figures, model artifacts and Power BI extracts.
# Run from the project root:  R --no-save -f src/run_analysis.R

suppressMessages({
  library(dplyr); library(readr); library(tidyr)
  library(ggplot2); library(scales)
  library(glmnet); library(ranger)
})

RAW <- "data/raw/melbourne_housing_full.csv.gz"
FIG <- "reports/figures"
PBI <- "powerbi"
set.seed(42)

theme_set(theme_minimal(base_size = 12))
ACCENT <- "#2563eb"

# ---------------------------------------------------------------- 1. Clean --
raw <- read_csv(RAW, show_col_types = FALSE)

d <- raw %>%
  filter(!is.na(Price)) %>%
  mutate(
    Date = as.Date(Date, format = "%d/%m/%Y"),
    Distance = as.numeric(Distance),
    Landsize = as.numeric(Landsize),
    Quarter = paste0(format(Date, "%Y"), "-Q", ceiling(as.integer(format(Date, "%m")) / 3)),
    Type = recode(Type, h = "House", u = "Unit", t = "Townhouse")
  ) %>%
  filter(!is.na(Distance), !is.na(Regionname), Regionname != "#N/A",
         Price >= 1e5, Price <= 9e6) %>%
  mutate(
    Car = replace_na(Car, 0),
    Bathroom = ifelse(is.na(Bathroom) | Bathroom == 0, 1, Bathroom),
    LandsizeClean = ifelse(is.na(Landsize) | Landsize <= 0 | Landsize > 5000, NA, Landsize),
    LogLand = log1p(coalesce(LandsizeClean, median(LandsizeClean, na.rm = TRUE))),
    HasBuildingArea = as.integer(!is.na(BuildingArea)),
    PropertyAge = ifelse(!is.na(YearBuilt) & YearBuilt > 1840, 2018 - YearBuilt, NA),
    AgeKnown = as.integer(!is.na(PropertyAge)),
    PropertyAgeImp = coalesce(PropertyAge, median(PropertyAge, na.rm = TRUE)),
    LogPrice = log(Price)
  ) %>%
  rename(PropCount = Propertycount) %>%
  filter(!is.na(Lattitude), !is.na(Longtitude))

cat("Modelling dataset:", nrow(d), "sales,", n_distinct(d$Suburb), "suburbs\n")
write_csv(select(d, -LandsizeClean), "data/processed/melbourne_housing_clean.csv.gz")

# ------------------------------------------------------------------ 2. EDA --
p <- d %>% group_by(Quarter) %>% summarise(median_price = median(Price), n = n()) %>%
  ggplot(aes(Quarter, median_price, group = 1)) +
  geom_line(color = ACCENT, size = 1.2) + geom_point(color = ACCENT, size = 2.4) +
  scale_y_continuous(labels = label_dollar(scale = 1e-3, suffix = "K")) +
  labs(title = "Melbourne median sale price peaked in early 2017, then cooled",
       x = NULL, y = "Median sale price (AUD)") +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "quarterly_trend.png"), p, width = 9.5, height = 4.4, dpi = 150)

p <- ggplot(d, aes(Type, Price, fill = Type)) +
  geom_boxplot(outlier.alpha = 0.15, show.legend = FALSE) +
  scale_y_log10(labels = label_dollar(scale = 1e-6, suffix = "M")) +
  scale_fill_manual(values = c(House = ACCENT, Townhouse = "#059669", Unit = "#94a3b8")) +
  labs(title = "Houses command roughly twice the price of units",
       x = NULL, y = "Sale price (log scale)") +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "price_by_type.png"), p, width = 8, height = 4.4, dpi = 150)

p <- ggplot(d, aes(Distance, Price)) +
  geom_point(alpha = 0.06, color = ACCENT, size = 0.7) +
  geom_smooth(method = "gam", formula = y ~ s(x, bs = "cs"), color = "#dc2626", size = 1.1) +
  scale_y_log10(labels = label_dollar(scale = 1e-6, suffix = "M")) +
  labs(title = "Prices fall with distance from the CBD — but not linearly",
       x = "Distance from CBD (km)", y = "Sale price (log scale)") +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "price_vs_distance.png"), p, width = 9, height = 4.6, dpi = 150)

p <- d %>% filter(Price <= 3e6) %>%
  ggplot(aes(Longtitude, Lattitude, color = Price)) +
  geom_point(size = 0.5, alpha = 0.45) +
  scale_color_viridis_c(option = "plasma", labels = label_dollar(scale = 1e-6, suffix = "M")) +
  coord_fixed(1.25) +
  labs(title = "Melbourne price map — the expensive inner south-east",
       x = NULL, y = NULL, color = "Price") +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "price_map.png"), p, width = 8.5, height = 6.5, dpi = 150)

# --------------------------------------------------------------- 3. Models --
n <- nrow(d)
idx <- sample(n, round(0.8 * n))
train <- d[idx, ]; test <- d[-idx, ]

form <- LogPrice ~ Rooms + Type + Distance + Bathroom + Car + LogLand +
  PropertyAgeImp + AgeKnown + HasBuildingArea + Regionname +
  Lattitude + Longtitude + PropCount

metrics <- function(pred_log, truth_log, truth_price) {
  c(RMSE_log = sqrt(mean((pred_log - truth_log)^2)),
    R2 = 1 - sum((pred_log - truth_log)^2) / sum((truth_log - mean(truth_log))^2),
    MedAPE = median(abs(exp(pred_log) - truth_price) / truth_price))
}

lmod <- lm(form, data = train)
m_lm <- metrics(predict(lmod, test), test$LogPrice, test$Price)

Xtr <- model.matrix(form, train)[, -1]; Xte <- model.matrix(form, test)[, -1]
cvg <- cv.glmnet(Xtr, train$LogPrice, alpha = 0.5, nfolds = 5)
m_gn <- metrics(as.vector(predict(cvg, Xte, s = "lambda.min")), test$LogPrice, test$Price)

rf <- ranger(form, data = train, num.trees = 500, importance = "permutation", seed = 42)
m_rf <- metrics(predict(rf, test)$predictions, test$LogPrice, test$Price)

results <- tibble(
  Model = c("Linear regression", "Elastic net (glmnet)", "Random forest (ranger)"),
  RMSE_log = c(m_lm[1], m_gn[1], m_rf[1]),
  R2 = c(m_lm[2], m_gn[2], m_rf[2]),
  MedAPE = c(m_lm[3], m_gn[3], m_rf[3])
)
print(results)
write_csv(results, "data/processed/model_results.csv")

imp <- sort(rf$variable.importance, decreasing = TRUE)
imp_df <- tibble(Feature = names(imp), Importance = imp)
write_csv(imp_df, "data/processed/rf_importance.csv")

p <- imp_df %>% mutate(Feature = reorder(Feature, Importance)) %>%
  ggplot(aes(Importance, Feature)) +
  geom_col(fill = ACCENT, width = 0.7) +
  labs(title = "Location dominates Melbourne prices",
       subtitle = "Permutation importance, random forest",
       x = "Permutation importance (increase in MSE)", y = NULL) +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "rf_importance.png"), p, width = 8.5, height = 4.8, dpi = 150)

pred_test <- exp(predict(rf, test)$predictions)
p <- tibble(actual = test$Price, pred = pred_test) %>%
  ggplot(aes(actual, pred)) +
  geom_point(alpha = 0.12, color = ACCENT, size = 0.8) +
  geom_abline(color = "#dc2626", size = 1) +
  scale_x_log10(labels = label_dollar(scale = 1e-6, suffix = "M")) +
  scale_y_log10(labels = label_dollar(scale = 1e-6, suffix = "M")) +
  labs(title = "Predicted vs actual sale price (test set)",
       subtitle = sprintf("Random forest — R² = %.2f, typical error %.1f%%", m_rf[2], m_rf[3] * 100),
       x = "Actual price", y = "Predicted price") +
  theme(plot.title = element_text(face = "bold"))
ggsave(file.path(FIG, "pred_vs_actual.png"), p, width = 7.5, height = 6, dpi = 150)

# ------------------------------------------------- 4. Power BI extracts ----
# Honest scores: out-of-bag predictions for training rows, model predictions for test rows
d$PredictedPrice <- NA_real_
d$PredictedPrice[idx] <- exp(rf$predictions)          # OOB
d$PredictedPrice[-idx] <- pred_test
d$Split <- "Train (out-of-bag)"; d$Split[-idx] <- "Test"

scored <- d %>%
  transmute(
    Suburb, Region = Regionname, Postcode, Type, Date, Quarter,
    Rooms, Bathroom, Car, DistanceKm = Distance,
    Landsize = LandsizeClean, PropertyAge,
    Latitude = Lattitude, Longitude = Longtitude,
    ActualPrice = Price, PredictedPrice = round(PredictedPrice),
    ErrorPct = round((PredictedPrice - ActualPrice) / ActualPrice * 100, 1),
    Split
  )
write_csv(scored, file.path(PBI, "property_sales_scored.csv"))

suburb <- scored %>% group_by(Suburb, Region) %>%
  summarise(Sales = n(), MedianPrice = median(ActualPrice),
            MedianPredicted = median(PredictedPrice),
            TypicalErrorPct = median(abs(ErrorPct)),
            Latitude = median(Latitude), Longitude = median(Longitude), .groups = "drop")
write_csv(suburb, file.path(PBI, "suburb_summary.csv"))

quarterly <- scored %>% group_by(Quarter, Type) %>%
  summarise(Sales = n(), MedianPrice = median(ActualPrice), .groups = "drop")
write_csv(quarterly, file.path(PBI, "quarterly_market.csv"))

saveRDS(list(results = results, importance = imp_df,
             n_model = nrow(d), n_suburbs = n_distinct(d$Suburb),
             date_range = range(d$Date)), "data/processed/analysis_artifacts.rds")

cat("\nDone. Figures ->", FIG, "| extracts ->", PBI, "\n")
