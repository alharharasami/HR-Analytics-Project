# HR Analytics – Workforce Attrition & Replacement Cost Analysis

## Executive Summary

This project analyses federal workforce headcounts and employee
separations using public data from the U.S. Office of Personnel
Management. SQL Server was used to clean, integrate and analyse
workforce data from October 2024 to March 2025. An interactive
Power BI dashboard identifies high-turnover agencies, voluntary
departure patterns and estimated workforce replacement costs.
The findings support workforce planning and targeted employee
retention strategies.

## Dashboard Preview

![Supply Chain Analytics Dashboard](images/Dashboard_Preview.png)

[View the full dashboard (PDF)](images/Dashboard_Preview.pdf)

## Key Findings & Recommendations

- The matched workforce recorded 116,815 separations, including
  40,670 voluntary quits, with an overall six-month turnover
  rate of 5.08%. Prioritize workforce retention reviews.

- The Office of Management and Budget recorded the highest
  turnover rate of 37.15% among eligible agencies. Investigate
  the reasons for increased employee departures.

- Approximately 11,000 voluntary quits occurred among employees
  with 1–4 years of service. Strengthen career development,
  mentoring and early-career retention initiatives.

- Estimated replacement costs reached $671.60 million.
  A hypothetical 10% reduction could save $67.16 million.
  Prioritize targeted retention initiatives to reduce costs.

## Tools & SQL Highlights

- **Tools:** SQL Server, SSMS, Power BI and GitHub.
- **SQL:** BULK INSERT, data cleaning, JOINs, CTEs, CASE
  expressions, views, aggregations and window functions.
- **Power BI:** Data relationships, DAX measures, KPI cards,
  interactive slicers and business visualizations.

## Data Source & Limitations

- **Source:** [OPM FedScope](https://www.opm.gov/data/datasets/).
- **Analysis period:** October 2024 – March 2025.
- The analysis covers 114 agencies and 492 matched sub-agencies.
- Agency rankings use a minimum average headcount of 500.
- A total of 142 unmatched separations were excluded.
- Turnover includes all separation types, including transfers out.
- Replacement costs are estimated at 30% of annual salary and cover
  58.60% of voluntary quits. Salary information is unavailable for
  the remaining 41.40%.
- Missing salary and service information limit the analysis.
- Overtime and commute distance data are unavailable.
- The separations dataset is preliminary.

## Setup & Usage

1. Extract the project ZIP file to your preferred location.
2. Update the local dataset file paths in `sql/02_Import_Data.sql`.
3. Execute the SQL scripts in numerical order (01–05) using SQL Server Management Studio.
4. Open the HR Analytics `.pbix` file in Power BI Desktop.
5. Update the SQL Server connection settings if a data refresh is required.
6. Use the interactive dashboard filters to explore workforce turnover, voluntary quits and estimated replacement costs.