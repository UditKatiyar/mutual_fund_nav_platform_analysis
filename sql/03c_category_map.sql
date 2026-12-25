-- Category map: AMFI uses two naming systems at the same time.
-- This table maps every raw name to one clean name and an asset class.
-- CASE stops at the first match, so the order of the conditions matters.

CREATE OR REPLACE TABLE workspace.mf.silver_category_map AS
WITH raw_names AS (
  SELECT DISTINCT category, upper(category) AS u
  FROM workspace.mf.silver_nav
)
SELECT category AS raw_category,
  CASE
    WHEN u = 'MONEY MARKET' THEN 'Debt'
    WHEN u LIKE '%INDEX FUNDS%' THEN 'Index'
    WHEN u LIKE '%FOF%' OR u LIKE '%FUND OF FUNDS%' THEN 'Fund of Funds'
    WHEN u LIKE '%ETF%' THEN 'ETF'
    WHEN u LIKE '%CHILDREN%' OR u LIKE '%RETIREMENT%' OR u LIKE '%LIFE CYCLE%' THEN 'Goal Based'
    WHEN u LIKE 'EQUITY%' OR u LIKE '%ELSS%' THEN 'Equity'
    WHEN u LIKE 'HYBRID%' THEN 'Hybrid'
    WHEN u LIKE 'DEBT%' OR u LIKE 'INCOME%' THEN 'Debt'
    ELSE 'Other'
  END AS asset_class,
  CASE
    WHEN u LIKE '%ETFS INVESTING OVERSEAS%' THEN 'Overseas ETF'
    WHEN u LIKE '%OTHER DEBT%'         THEN 'Other Debt'
    WHEN u LIKE '%INDEX FUNDS%'        THEN 'Index Fund'
    WHEN u LIKE '%OVERSEAS%'           THEN 'FoF Overseas'
    WHEN u LIKE '%FOF%' OR u LIKE '%FUND OF FUNDS%' THEN 'FoF Domestic'
    WHEN u LIKE '%GOLD ETF%'           THEN 'Gold ETF'
    WHEN u LIKE '%SILVER ETF%'         THEN 'Silver ETF'
    WHEN u LIKE '%DEBT ETF%'           THEN 'Debt ETF'
    WHEN u LIKE '%EQUITY ETF%'         THEN 'Equity ETF'
    WHEN u LIKE '%ETF%'                THEN 'Other ETF'
    WHEN u LIKE '%CHILDREN%'           THEN 'Children Fund'
    WHEN u LIKE '%RETIREMENT%'         THEN 'Retirement Fund'
    WHEN u LIKE '%LIFE CYCLE%'         THEN 'Life Cycle Fund'
    WHEN u LIKE '%ELSS%'               THEN 'ELSS'
    WHEN u LIKE 'INCOME%SECTORAL%'     THEN 'Sectoral Debt'
    WHEN u LIKE '%SECTORAL%' OR u LIKE '%THEMATIC%' THEN 'Sectoral / Thematic'
    WHEN u LIKE '%LARGE & MID%'        THEN 'Large & Mid Cap'
    WHEN u LIKE '%LARGE CAP%'          THEN 'Large Cap'
    WHEN u LIKE '%MID CAP%'            THEN 'Mid Cap'
    WHEN u LIKE '%SMALL CAP%'          THEN 'Small Cap'
    WHEN u LIKE '%MULTI CAP%'          THEN 'Multi Cap'
    WHEN u LIKE '%FLEXI CAP%'          THEN 'Flexi Cap'
    WHEN u LIKE '%FOCUSED%'            THEN 'Focused'
    WHEN u LIKE '%CONTRA%'             THEN 'Contra'
    WHEN u LIKE '%DIVIDEND YIELD%'     THEN 'Dividend Yield'
    WHEN u LIKE '%VALUE%'              THEN 'Value'
    WHEN u LIKE '%BALANCED ADVANTAGE%' THEN 'Balanced Advantage'
    WHEN u LIKE '%AGGRESSIVE%'         THEN 'Aggressive Hybrid'
    WHEN u LIKE '%CONSERVATIVE%'       THEN 'Conservative Hybrid'
    WHEN u LIKE '%BALANCED HYBRID%'    THEN 'Balanced Hybrid'
    WHEN u LIKE '%ARBITRAGE%'          THEN 'Arbitrage'
    WHEN u LIKE '%EQUITY SAVINGS%'     THEN 'Equity Savings'
    WHEN u LIKE '%MULTI ASSET%'        THEN 'Multi Asset'
    WHEN u LIKE '%10-YEAR%' OR u LIKE '%10 YEAR%' THEN '10-Year Gilt'
    WHEN u LIKE '%GILT%'               THEN 'Gilt'
    WHEN u LIKE '%BANKING AND PSU%'    THEN 'Banking & PSU Debt'
    WHEN u LIKE '%CORPORATE BOND%'     THEN 'Corporate Bond'
    WHEN u LIKE '%CREDIT RISK%'        THEN 'Credit Risk'
    WHEN u LIKE '%DYNAMIC%'            THEN 'Dynamic Bond'
    WHEN u LIKE '%ULTRA SHORT TO SHORT%' OR u LIKE '%LOW DURATION%' THEN 'Low Duration'
    WHEN u LIKE '%ULTRA SHORT%'        THEN 'Ultra Short Duration'
    WHEN u LIKE '%SHORT%'              THEN 'Short Duration'
    WHEN u LIKE '%MEDIUM TO LONG%'     THEN 'Medium to Long Duration'
    WHEN u LIKE '%MEDIUM%'             THEN 'Medium Duration'
    WHEN u LIKE '%LONG%'               THEN 'Long Duration'
    WHEN u LIKE '%LIQUID%'             THEN 'Liquid'
    WHEN u LIKE '%OVERNIGHT%'          THEN 'Overnight'
    WHEN u LIKE '%MONEY MARKET%'       THEN 'Money Market'
    WHEN u LIKE '%FLOAT%'              THEN 'Floating Rate'
    WHEN u LIKE '%FIXED TERM%'         THEN 'Fixed Term Plan'
    ELSE category
  END AS category_clean
FROM raw_names;
