-- Gold: volatility and worst fall from a peak, over the last year.
-- Weekends are left out so that all funds are measured on similar days.

CREATE OR REPLACE TABLE workspace.mf.gold_scheme_risk AS
WITH daily AS (
  SELECT s.scheme_code,
         s.nav_date,
         s.nav / lag(s.nav) OVER (PARTITION BY s.scheme_code ORDER BY s.nav_date) - 1 AS daily_return,
         s.nav / max(s.nav) OVER (PARTITION BY s.scheme_code ORDER BY s.nav_date) - 1 AS drawdown
  FROM workspace.mf.silver_nav_adjusted s
  JOIN workspace.mf.gold_category_ranking r
    ON r.scheme_code = s.scheme_code
  WHERE s.nav_date >= add_months(r.latest_date, -12)
    AND dayofweek(s.nav_date) NOT IN (1, 7)
)
SELECT scheme_code,
       count(*)                                         AS nav_days,
       round(stddev(daily_return) * sqrt(252) * 100, 2) AS volatility_pct,
       round(min(drawdown) * 100, 2)                    AS max_drawdown_pct
FROM daily
GROUP BY scheme_code;
