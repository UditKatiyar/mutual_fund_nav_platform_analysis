-- Gold: returns for each active Growth fund.
-- If there is no NAV on the target date, the last one from the 10 days before is used.

CREATE OR REPLACE TABLE workspace.mf.gold_scheme_returns AS
WITH growth AS (
  SELECT *
  FROM workspace.mf.silver_nav_adjusted
  WHERE option_group = 'Growth'
),
latest AS (
  SELECT scheme_code,
         max(nav_date)                  AS latest_date,
         max_by(nav, nav_date)          AS latest_nav,
         max_by(scheme_name, nav_date)  AS scheme_name,
         max_by(fund_house, nav_date)   AS fund_house,
         max_by(category, nav_date)     AS category,
         max_by(plan_group, nav_date)   AS plan_group
  FROM growth
  GROUP BY scheme_code
),
past AS (
  SELECT l.scheme_code,
         max_by(g.nav, g.nav_date) FILTER (WHERE g.nav_date BETWEEN date_sub(add_months(l.latest_date, -1), 10)  AND add_months(l.latest_date, -1))  AS nav_1m_ago,
         max_by(g.nav, g.nav_date) FILTER (WHERE g.nav_date BETWEEN date_sub(add_months(l.latest_date, -3), 10)  AND add_months(l.latest_date, -3))  AS nav_3m_ago,
         max_by(g.nav, g.nav_date) FILTER (WHERE g.nav_date BETWEEN date_sub(add_months(l.latest_date, -6), 10)  AND add_months(l.latest_date, -6))  AS nav_6m_ago,
         max_by(g.nav, g.nav_date) FILTER (WHERE g.nav_date BETWEEN date_sub(add_months(l.latest_date, -12), 10) AND add_months(l.latest_date, -12)) AS nav_1y_ago,
         max_by(g.nav, g.nav_date) FILTER (WHERE g.nav_date BETWEEN date_sub(add_months(l.latest_date, -36), 10) AND add_months(l.latest_date, -36)) AS nav_3y_ago
  FROM latest l
  JOIN growth g ON g.scheme_code = l.scheme_code
  GROUP BY l.scheme_code
)
SELECT l.*,
       p.nav_1y_ago,
       round((l.latest_nav / p.nav_1m_ago - 1) * 100, 2) AS return_1m_pct,
       round((l.latest_nav / p.nav_3m_ago - 1) * 100, 2) AS return_3m_pct,
       round((l.latest_nav / p.nav_6m_ago - 1) * 100, 2) AS return_6m_pct,
       round((l.latest_nav / p.nav_1y_ago - 1) * 100, 2) AS return_1y_pct,
       -- Average yearly growth rate (CAGR)
       round((power(l.latest_nav / p.nav_3y_ago, 1.0 / 3) - 1) * 100, 2) AS return_3y_pct
FROM latest l
JOIN past p ON p.scheme_code = l.scheme_code
-- Leave out funds that have stopped publishing a NAV
WHERE l.latest_date >= (SELECT date_sub(max(nav_date), 10) FROM growth);
