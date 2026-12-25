# Mutual Fund NAV Platform on Databricks

A SQL pipeline that turns three years of official Indian mutual fund prices into returns, risk, category rankings and SIP results.

It runs on Databricks Free Edition and uses real data published by AMFI (Association of Mutual Funds in India).

## What it answers

- Which funds returned the most over 1 month, 3 months, 6 months, 1 year and 3 years?
- How much risk came with that return?
- Is a fund ahead of or behind its own category?
- Would a monthly SIP have done better or worse than investing the same amount at once?

## Key findings (as of 30 November 2026)

| Finding | Numbers |
|---|---|
| A top 1-year return can still mean a loss for SIP investors | Nippon India Taiwan Equity Fund returned 39.35% over the year. ₹12,000 invested at the start became ₹16,722, but the same amount as 12 monthly instalments became ₹11,138. |
| Similar returns can carry very different risk | The Taiwan fund (39.35%) fell 47.10% from its peak. Kotak Healthcare (36.85%) fell only 10.43%. |
| A 1-year return can hide a crash | Silver funds were down only about 8% over the year, but fell more than 60% from their peak along the way. |

## Architecture

```mermaid
flowchart LR
    A[AMFI NAV files] --> B[bronze_nav_files]
    B --> C[silver_nav]
    C --> D[quarantine_nav]
    C --> E[silver_category_map]
    C --> F[silver_nav_adjusted]
    F --> G[gold_scheme_returns]
    G --> H[gold_category_ranking]
    E --> H
    H --> I[gold_scheme_risk]
    H --> J[gold_sip_returns]
    I --> K[gold_fund_summary]
    J --> K
    K --> L[Dashboard]
```

A Databricks Job runs all 10 tasks in dependency order. If one fails, the tasks that depend on it do not run.

![Job](images/job.png)

## Data

- **Source:** AMFI NAV history reports
- **Period:** 17 November 2023 to 30 November 2026
- **Size:** 13 text files, more than 5.7 million valid NAV rows
- **Funds in the final table:** 1,606 (Direct plan, Growth option, at least 1 year of history). 1,216 of them have 3 years of history.

The raw files are not in this repository. They can be downloaded from the [AMFI website](https://www.amfiindia.com/net-asset-value/nav-download), up to 90 days at a time.

## Problems in the data and how I handled them

**1. Category and fund house are not columns.**
They appear as heading lines above each group of funds. I load each file whole to keep the line order, number the lines, and use `last_value` ignoring nulls to carry each heading down to its funds.

**2. One fund showed a return of -89.34%.**
UTI Liquid Fund had a 1:10 unit split, so its NAV dropped by 90% in a day with no loss to investors. I detect round-number splits and adjust the earlier NAVs. Its corrected return is 6.58%. The original value is kept in `nav_raw`.

**3. Silver funds showed falls of more than 60%.**
I checked these the same way. Funds from many companies fell together and the ratios were not round numbers, so this was a real market fall and I left it unchanged.

**4. The same category had two names.**
For example, `Debt Scheme - Dynamic Bond` and `Income/Debt Oriented Schemes - Dynamic Term Fund`. A mapping table combines them so that rankings are not split in two.

**5. Some NAVs were zero.**
About 1.2% of rows in the first year of data loaded. They go to a quarantine table with the reason and the original line, instead of being deleted.

**6. The plan option was written in about 50 ways.**
I group them into Growth, IDCW, Bonus and Other. Returns use Growth only, because IDCW payouts lower the NAV and make returns look worse than they were.

## How the main numbers are calculated

| Metric | Method |
|---|---|
| 1M, 3M, 6M and 1Y return | Latest NAV compared with the last NAV available on or up to 10 days before the target date |
| 3Y return | Average yearly growth rate (CAGR) |
| Volatility | Standard deviation of daily returns over 1 year, multiplied by the square root of 252 |
| Worst fall | Largest drop from a previous peak over 1 year |
| SIP value | ₹1,000 invested on the first available NAV of each month for 12 months |

## Project files

All SQL files are in the `sql` folder.

| File | Purpose |
|---|---|
| `01_setup.sql` | Creates the schema and Volume |
| `02_bronze.sql` | Loads new files only, using a streaming table |
| `03_silver.sql` | Parses, cleans and removes duplicates |
| `03b_quarantine.sql` | Stores rejected rows with a reason |
| `03c_category_map.sql` | Combines category names |
| `03d_split_adjust.sql` | Detects unit splits and adjusts NAVs |
| `04_gold.sql` | Returns for each fund |
| `04b_gold_ranking.sql` | Rank and average within each category |
| `04c_gold_risk.sql` | Volatility and worst fall |
| `04d_gold_sip.sql` | SIP compared with a lump sum |
| `04e_gold_fund_summary.sql` | Final table for the dashboard |
| `05_data_checks.sql` | Checks for gaps, rejected rows, splits and duplicates |

## How to run it

1. Run `01_setup.sql` in a Databricks workspace.
2. Download the NAV history files from AMFI and upload them to `/Volumes/workspace/mf/raw/`.
3. Run files `02` to `04e` in order, or create a Job with the dependencies shown above.
4. Run the queries in `05_data_checks.sql` to confirm the load.

To add new data, upload the next file and run the Job again. Files that were already loaded are skipped.

## Limitations

- Files are downloaded and uploaded by hand.
- Closed funds are excluded, so averages may look slightly better than reality (survivorship bias).
- Splits with unusual ratios, such as 3:1, are not detected.
- Index funds are in one group because the older category names do not separate equity from debt.
- `SIP gain` is the total gain, not a yearly return.
- HSBC Brazil Fund and Mirae Asset S&P 500 Top 50 ETF Fund of Fund each had a one-day move of more than 20% that I could not explain. I left both unchanged.

## Tools

Databricks Free Edition, SQL, Delta Lake, Unity Catalog, streaming tables, Databricks Jobs and AI/BI dashboards.

This project is for learning and is not investment advice.
