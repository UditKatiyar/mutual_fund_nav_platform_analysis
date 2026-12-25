-- Checks to run by hand after a load. These only read data.

-- 1. Rows and dates for each file
SELECT source_file, count(*) AS total_rows,
       min(nav_date) AS first_date, max(nav_date) AS last_date
FROM workspace.mf.silver_nav
GROUP BY source_file
ORDER BY first_date;

-- 2. Missing periods. No rows means no gaps.
WITH days AS (
  SELECT DISTINCT nav_date FROM workspace.mf.silver_nav
),
gaps AS (
  SELECT lag(nav_date) OVER (ORDER BY nav_date) AS previous_date,
         nav_date AS next_date
  FROM days
)
SELECT previous_date, next_date,
       datediff(next_date, previous_date) - 1 AS missing_days
FROM gaps
WHERE datediff(next_date, previous_date) > 5
ORDER BY previous_date;

-- 3. Why rows were rejected
SELECT reject_reason, count(*) AS total_rows, min(raw_line) AS example
FROM workspace.mf.quarantine_nav
GROUP BY reject_reason
ORDER BY total_rows DESC;

-- 4. Unit splits that were detected
SELECT nav_date, scheme_name, split_factor, count(*) AS plans
FROM workspace.mf.silver_nav_adjusted
WHERE split_factor <> 1
GROUP BY nav_date, scheme_name, split_factor
ORDER BY nav_date;

-- 5. One-day moves above 20% that remain after the split adjustment
WITH daily AS (
  SELECT scheme_code, nav_date, nav,
         lag(nav) OVER (PARTITION BY scheme_code ORDER BY nav_date) AS prev_nav
  FROM workspace.mf.silver_nav_adjusted
)
SELECT f.scheme_name, f.category_clean, d.nav_date, d.prev_nav, d.nav,
       round((d.nav / d.prev_nav - 1) * 100, 2) AS one_day_change_pct
FROM daily d
JOIN workspace.mf.gold_fund_summary f ON f.scheme_code = d.scheme_code
WHERE abs(d.nav / d.prev_nav - 1) > 0.20
ORDER BY one_day_change_pct;

-- 6. Final table: funds and unique_funds should match
SELECT count(*) AS funds,
       count(DISTINCT scheme_code) AS unique_funds,
       count_if(volatility_pct IS NULL) AS missing_risk,
       count_if(sip_value IS NULL) AS missing_sip,
       min(return_1y_pct) AS lowest_1y,
       max(return_1y_pct) AS highest_1y
FROM workspace.mf.gold_fund_summary;
