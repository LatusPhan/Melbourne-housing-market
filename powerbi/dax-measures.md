# DAX measures — Melbourne Housing dashboard

Paste each measure into Power BI Desktop: **Modeling → New measure**, one at a time.
All measures assume the table names `property_sales_scored`, `suburb_summary`, and a `Calendar` table (created in step 2 of the build guide).

## Core market measures

```dax
Total Sales = COUNTROWS ( property_sales_scored )
```

```dax
Median Price = MEDIAN ( property_sales_scored[ActualPrice] )
```

```dax
Median Price ($K) =
DIVIDE ( [Median Price], 1000 )
```

```dax
Median Price per Room =
MEDIANX ( property_sales_scored,
    DIVIDE ( property_sales_scored[ActualPrice], property_sales_scored[Rooms] ) )
```

## Model accuracy measures

```dax
Median Predicted = MEDIAN ( property_sales_scored[PredictedPrice] )
```

```dax
Typical Error % =
MEDIANX ( property_sales_scored, ABS ( property_sales_scored[ErrorPct] ) )
```

```dax
Model Gap % =
DIVIDE ( [Median Predicted] - [Median Price], [Median Price] )
```
*Positive = the model thinks the filtered properties sold below their predicted value (potentially undervalued pocket).*

## Time comparison (requires the Calendar relationship)

```dax
Median Price PY =
CALCULATE ( [Median Price], SAMEPERIODLASTYEAR ( 'Calendar'[Date] ) )
```

```dax
Price YoY % =
DIVIDE ( [Median Price] - [Median Price PY], [Median Price PY] )
```

## Formatting tips

- Set `Median Price`, `Median Predicted`, `Median Price per Room` to currency ($ English Australia), 0 decimals
- Set `Typical Error %`, `Model Gap %`, `Price YoY %` to percentage, 1 decimal
- `Typical Error %` is stored as a number 0–100 in the CSV, so divide by 100 or set the format accordingly
