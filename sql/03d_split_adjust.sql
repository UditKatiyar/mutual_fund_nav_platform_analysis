-- Split adjustment: a 1:10 unit split cuts the NAV by 90% in one day
-- without any loss to investors. This finds round-number splits and
-- adjusts the earlier NAVs. The original value is kept in nav_raw.

CREATE OR REPLACE TABLE workspace.mf.silver_nav_adjusted AS
WITH ratios AS (
  SELECT *,
         CAST(lag(nav) OVER (PARTITION BY scheme_code ORDER BY nav_date) AS DOUBLE)
           / CAST(nav AS DOUBLE) AS r
  FROM workspace.mf.silver_nav
),
-- A ratio within 1% of a round number is treated as a split (or a merge of units)
events AS (
  SELECT *,
         coalesce(
           get(filter(array(2, 5, 10, 20, 50, 100, 1000), x -> abs(r / x - 1) < 0.01), 0),
           1D / get(filter(array(2, 5, 10, 20, 50, 100, 1000), x -> abs(r * x - 1) < 0.01), 0),
           1D
         ) AS split_factor
  FROM ratios
),
-- Multiply together all the splits that happened after each date
later AS (
  SELECT *,
         exp(coalesce(sum(ln(split_factor)) OVER (
           PARTITION BY scheme_code ORDER BY nav_date
           ROWS BETWEEN 1 FOLLOWING AND UNBOUNDED FOLLOWING), 0)) AS later_factor
  FROM events
)
SELECT * EXCEPT (nav, r, later_factor),
       nav AS nav_raw,
       CAST(nav / later_factor AS DECIMAL(18,6)) AS nav
FROM later;
