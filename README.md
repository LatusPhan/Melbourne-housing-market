# Project 02 — Melbourne Housing Analytics (R + Power BI)

## Business problem

Buyers, sellers and lenders in Melbourne all need one number: what is this property worth? This project analyses **34,857 Melbourne sales (2016–2018)** to identify what drives prices, builds a valuation model in **R**, and ships the results as a **Power BI dashboard** so non-technical stakeholders can explore the market and the model's accuracy interactively.

## Key results

- **Location dominates price**: latitude, longitude, property type and CBD distance are the top predictors — you pay for the suburb first, the building second
- **Random forest cuts the typical valuation error to 10.2%** of sale price (R² = 0.86), versus 17.3% for linear regression — non-linear spatial structure is where the signal lives
- **The market turned mid-window**: median prices peaked at ~$940K in early 2017 and cooled to ~$837K by early 2018, visible quarter by quarter in the dashboard
- Houses sell for roughly **2x the median unit price**, and the gap widens away from the CBD

![Price map](reports/figures/price_map.png)

## Deliverables

- [`reports/melbourne-housing-report.html`](reports/melbourne-housing-report.html) — full R Markdown report: cleaning policy, market EDA, three models compared, feature importance, and a literature review situating the approach against gradient boosting, deep tabular models and generative-AI-era methods (10 references)
- [`reports/melbourne-housing-report.Rmd`](reports/melbourne-housing-report.Rmd) — reproducible source
- [`src/run_analysis.R`](src/run_analysis.R) — end-to-end pipeline: clean → explore → model → export
- [`powerbi/`](powerbi/) — model-scored extracts (every sale with an honest out-of-sample prediction), suburb and quarterly aggregates, ready-made DAX measures, and a click-by-click three-page dashboard build guide

## Tech stack

**R 4.1** — dplyr, tidyr, readr (wrangling) · ggplot2, scales (visualisation) · glmnet (elastic net) · ranger (random forest) · R Markdown + knitr (reporting) — plus **Power BI** for the stakeholder-facing dashboard.

## Models

| Model | R² (test) | Typical error |
|---|---|---|
| Linear regression | 0.707 | 17.3% |
| Elastic net (glmnet) | 0.707 | 17.4% |
| **Random forest (ranger)** | **0.864** | **10.2%** |

Evaluation on a held-out 20% test set; dashboard scores use out-of-bag predictions for training rows so every number a stakeholder sees is out-of-sample.

## Reproduce

```r
# from this project folder, R 4.1+
install.packages(c("dplyr","tidyr","readr","ggplot2","scales","glmnet","ranger","rmarkdown"))
source("src/run_analysis.R")                      # figures + Power BI extracts
rmarkdown::render("reports/melbourne-housing-report.Rmd")
```

The dataset (`data/raw/melbourne_housing_full.csv.gz`) is the public [Melbourne Housing Market](https://www.kaggle.com/datasets/anthonypino/melbourne-housing-market) snapshot from Kaggle, included here compressed for reproducibility.

## Status

Completed — July 2026.

---

*This project is part of my [data science portfolio](https://github.com/LatusPhan/data-science-portfolio-for-customer).*
