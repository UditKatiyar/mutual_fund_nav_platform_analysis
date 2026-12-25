-- Gold: rank and average within each category.
-- Direct plans only, so that each fund appears once.

CREATE OR REPLACE TABLE workspace.mf.gold_category_ranking AS
WITH base AS (
  SELECT r.scheme_code, r.scheme_name, r.fund_house, r.return_3y_pct,
         m.asset_class, m.category_clean,
         r.latest_date, r.latest_nav,
         r.return_1m_pct, r.return_3m_pct, r.return_6m_pct, r.return_1y_pct
  FROM workspace.mf.gold_scheme_returns r
  JOIN workspace.mf.silver_category_map m
    ON r.category = m.raw_category
  WHERE r.plan_group = 'Direct'
    AND r.return_1y_pct IS NOT NULL
)
SELECT *,
       rank()   OVER (PARTITION BY category_clean ORDER BY return_1y_pct DESC) AS rank_in_category,
       count(*) OVER (PARTITION BY category_clean)                             AS funds_in_category,
       round(avg(return_1y_pct) OVER (PARTITION BY category_clean), 2)         AS category_avg_1y_pct
FROM base;
