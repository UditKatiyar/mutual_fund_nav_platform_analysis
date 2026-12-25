-- Gold: Rs 1,000 invested every month for 12 months, compared with
-- investing the same Rs 12,000 at the start of the year.

CREATE OR REPLACE TABLE workspace.mf.gold_sip_returns AS
WITH bounds AS (
  SELECT trunc(max(latest_date), 'MM') AS last_month
  FROM workspace.mf.gold_category_ranking
),
months AS (
  SELECT explode(sequence(add_months(last_month, -11), last_month, INTERVAL 1 MONTH)) AS sip_date
  FROM bounds
),
-- Buy on the 1st, or on the next day that has a NAV
buys AS (
  SELECT r.scheme_code, m.sip_date,
         min_by(s.nav, s.nav_date) AS buy_nav
  FROM workspace.mf.gold_category_ranking r
  CROSS JOIN months m
  JOIN workspace.mf.silver_nav_adjusted s
    ON s.scheme_code = r.scheme_code
   AND s.nav_date BETWEEN m.sip_date AND date_add(m.sip_date, 10)
  GROUP BY r.scheme_code, m.sip_date
),
totals AS (
  SELECT scheme_code,
         count(*)            AS instalments,
         count(*) * 1000     AS invested,
         sum(1000 / buy_nav) AS units
  FROM buys
  GROUP BY scheme_code
  HAVING count(*) = 12
)
SELECT r.scheme_code, r.scheme_name, r.category_clean, r.return_1y_pct,
       t.invested,
       round(t.units * r.latest_nav, 0)                          AS sip_value,
       round((t.units * r.latest_nav / t.invested - 1) * 100, 2) AS sip_gain_pct,
       round(t.invested * (1 + r.return_1y_pct / 100), 0)        AS lumpsum_value
FROM totals t
JOIN workspace.mf.gold_category_ranking r
  ON r.scheme_code = t.scheme_code;
