# Power BI build guide — Melbourne Housing dashboard

A three-page dashboard on the model-scored extracts in this folder. Takes roughly 45–60 minutes in Power BI Desktop (free, Windows).

## 1. Load the data

1. Open Power BI Desktop → **Get Data → Text/CSV** → `property_sales_scored.csv` → Load
2. Repeat for `suburb_summary.csv` and `quarterly_market.csv`
3. In **Table view**, check `property_sales_scored`: `Date` should be Date type, `ActualPrice`/`PredictedPrice` whole numbers, `Latitude`/`Longitude` decimal numbers
4. Select `Latitude` column → Column tools → Data category → **Latitude**; same for `Longitude` (and for the two columns in `suburb_summary`) — this unlocks the map visuals

## 2. Calendar table and relationship

1. **Modeling → New table**:
   ```dax
   Calendar = CALENDARAUTO ()
   ```
2. **Model view**: drag `Calendar[Date]` onto `property_sales_scored[Date]` (one-to-many, single direction)
3. Add the measures from `dax-measures.md`

## 3. Page 1 — Market Overview

| Visual | Fields | Notes |
|---|---|---|
| 3 KPI cards | `Total Sales`, `Median Price`, `Typical Error %` | Top row |
| Line chart | X: `Quarter` (from quarterly_market), Y: `MedianPrice` | Shows the 2017 peak and 2018 cooling |
| Map (bubble) | From `suburb_summary`: Location: Latitude/Longitude, Size: `Sales`, Legend or tooltip: `MedianPrice` | The centrepiece |
| Donut | Legend: `Type`, Values: `Total Sales` | House / Unit / Townhouse mix |
| Slicers | `Region`, `Type`, `Calendar[Year]` | Left rail |

## 4. Page 2 — Suburb Explorer

| Visual | Fields | Notes |
|---|---|---|
| Table | Suburb, Region, Sales, MedianPrice, TypicalErrorPct | Conditional formatting: data bars on MedianPrice |
| Bar chart | Top suburbs by `MedianPrice` | Filter: top 15 by MedianPrice, minimum 30 sales |
| Scatter | X: `MedianPrice`, Y: `TypicalErrorPct`, size: `Sales` | Where the model struggles: expensive, thin markets |
| Slicer | `Region` | |

## 5. Page 3 — Model Performance

| Visual | Fields | Notes |
|---|---|---|
| Scatter | X: `ActualPrice`, Y: `PredictedPrice`, from property_sales_scored | Add a diagonal reference: Analytics pane → trend line. Enable "high-density sampling" |
| Histogram | `ErrorPct` binned: right-click field → New group → bins of 5 | Error distribution, roughly centred on zero |
| Bar | X: `Type`, Y: `Typical Error %` | Units predict slightly better than houses |
| Cards | `Typical Error %`, `Model Gap %` | |
| Slicer | `Split` (Test vs Train out-of-bag) | Honest evaluation: check Test only |

## 6. Finishing touches

- **Theme**: View → Themes → pick a clean theme, or customise to the portfolio blue `#2563EB`
- Page tooltips: add `Median Price per Room` and `Price YoY %` to card tooltips
- Publish: File → Publish → Power BI Service (free account) if you want a shareable link; otherwise export page snapshots as PNG for the GitHub README

## What the dashboard answers

- Which suburbs are hot, and how did the 2018 cooling spread? (Page 1)
- Where is the median price highest, and where are prices hardest to predict? (Page 2)
- Can the R model be trusted, and for which property types? (Page 3)
