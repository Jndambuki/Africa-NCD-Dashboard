# Africa NCD Burden Explorer, 1990-2019

An interactive R Shiny dashboard showing how the burden of non-communicable diseases (NCDs) has changed across 52 African countries from 1990 to 2019, measured in disability-adjusted life years (DALYs).

**Live app:** [ADD SHINYAPPS.IO LINK]
**Analysis report:** `01_data_analysis.html`

## Key findings

- Across 52 African countries, NCD DALYs rose by about 71% between 1990 and 2019, from 120 million to 205 million.
- Cardiovascular disease is the largest NCD group, at about 20% of the NCD burden in 2019.
- The cardiovascular share ranges from about 14% (Nigeria) to 35% (Morocco), with North African countries highest.
- In Kenya, NCD DALYs grew by 133% since 1990; cancers (neoplasms) grew fastest, by 214%.

Full analysis and charts are in the report.

## Dashboard

Built with `shinydashboard`: a sidebar menu with three sections, each holding tabbed views.

| Section | Tabs |
|---|---|
| **Dataset** | About (summary and key figures), Data (full table), Structure, Summary Stats |
| **Visualization** | NCD Burden by Country (with top 5 and bottom 5 countries), Distribution, Correlation Matrix, Trends over Time, Relationship among Disease Groups (with lm or loess fit) |
| **Choropleth Map** | Animated map of any disease group, by share of NCD burden or total DALYs, 1990-2019 |

The sidebar inputs change with the open tab (disease group, year, countries, or X and Y variables).

## Workflow

1. `01_data_analysis.Rmd` loads the raw CSV, checks data quality, cleans and reshapes the data, runs the exploratory analysis, and saves the cleaned files to `data/`.
2. `make_banner.R` draws the illustration on the About tab from the cleaned data (`www/ncd_banner.png`).
3. `app.R` reads the cleaned files and runs the dashboard.

## Run it yourself

```r
install.packages(c("shiny", "shinydashboard", "shinycssloaders", "sf", "dplyr", "tidyr",
                   "ggplot2", "plotly", "DT", "rnaturalearthdata",
                   "rmarkdown", "knitr", "scales", "forcats",
                   "fontawesome", "rsvg", "png", "ragg"))

rmarkdown::render("01_data_analysis.Rmd")   # analysis + cleaned data
source("make_banner.R")                     # About-tab illustration (optional)
shiny::runApp()                             # dashboard
```

## Data

- **NCD burden:** Institute for Health Metrics and Evaluation (IHME), Global Burden of Disease Study 2019, via Our World in Data ("Disease burden from non-communicable diseases"). DALYs for both sexes and all ages.
- **Country boundaries:** Natural Earth, via the `rnaturalearthdata` R package.

## Limitations

- GBD figures are modelled estimates with uncertainty.
- No population data is included, so growth in totals partly reflects population growth and ageing.
- The data ends in 2019.

## Project structure

```
01_data_analysis.Rmd                data loading, cleaning and EDA
01_data_analysis.html               rendered analysis report
make_banner.R                       draws the About-tab illustration
app.R                               Shiny dashboard
www/ncd_banner.png                  About-tab illustration
data/disease-burden-from-ncds.csv   raw data
data/*.rds                          cleaned data used by the app
```

## Author

Jane Ndinda Ndambuki | "https://github.com/Jndambuki"
