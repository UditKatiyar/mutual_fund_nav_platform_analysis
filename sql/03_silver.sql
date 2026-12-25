-- Silver: one clean row per scheme per date.

CREATE OR REPLACE TABLE workspace.mf.silver_nav AS
-- Split each file into numbered lines
WITH lines AS (
  SELECT source_file, pos AS line_no, trim(line) AS line
  FROM workspace.mf.bronze_nav_files
  LATERAL VIEW posexplode(split(file_content, '\r?\n')) t AS pos, line
),
-- Work out what each line is
typed AS (
  SELECT *,
    CASE
      WHEN line = '' THEN 'blank'
      WHEN line LIKE 'Scheme Code;%' THEN 'header'
      WHEN line RLIKE '^[0-9]+;' THEN 'data'
      WHEN line RLIKE '(?i)^(open|close|interval).*scheme' THEN 'category'
      ELSE 'fund_house'
    END AS line_type
  FROM lines
),
-- Carry the nearest category and fund house heading down to each fund
filled AS (
  SELECT *,
    last_value(CASE WHEN line_type = 'category' THEN line END, true)
      OVER (PARTITION BY source_file ORDER BY line_no) AS category_line,
    last_value(CASE WHEN line_type = 'fund_house' THEN line END, true)
      OVER (PARTITION BY source_file ORDER BY line_no) AS fund_house
  FROM typed
),
parsed AS (
  SELECT *, split(line, ';') AS c
  FROM filled
  WHERE line_type = 'data'
),
cleaned AS (
  SELECT
    try_cast(get(c, 0) AS INT)                             AS scheme_code,
    trim(get(c, 1))                                        AS scheme_name,
    nullif(trim(get(c, 2)), '')                            AS plan,
    nullif(trim(get(c, 3)), '')                            AS option_type,
    nullif(nullif(trim(get(c, 4)), ''), '-')               AS isin_growth_payout,
    nullif(nullif(trim(get(c, 5)), ''), '-')               AS isin_reinvestment,
    try_cast(trim(get(c, 6)) AS DECIMAL(18,6))             AS nav,
    CAST(try_to_timestamp(trim(get(c, 7)), 'dd-MMM-yyyy') AS DATE) AS nav_date,
    fund_house,
    trim(split_part(category_line, '(', 1))                AS scheme_type,
    trim(regexp_extract(category_line, '[(](.*)[)]', 1))   AS category,
    source_file,
    line_no
  FROM parsed
)
SELECT *,
  -- IDCW is checked before Growth so that a payout option is never treated as Growth
  CASE
    WHEN option_type IS NULL THEN 'Not specified'
    WHEN upper(option_type) RLIKE 'IDCW|INCOME DISTRIBUTION|DIVIDEND|PAYOUT|REINVEST|RE-INVEST' THEN 'IDCW'
    WHEN upper(option_type) RLIKE 'GROWTH|CUMULATIVE' THEN 'Growth'
    WHEN upper(option_type) LIKE '%BONUS%' THEN 'Bonus'
    ELSE 'Other'
  END AS option_group,
  CASE
    WHEN upper(plan) LIKE '%DIRECT%'         THEN 'Direct'
    WHEN upper(plan) LIKE '%REGULAR%'        THEN 'Regular'
    WHEN upper(option_type) LIKE '%DIRECT%'  THEN 'Direct'
    WHEN upper(option_type) LIKE '%REGULAR%' THEN 'Regular'
    WHEN plan IS NULL THEN 'Not specified'
    ELSE 'Other'
  END AS plan_group
FROM cleaned
WHERE nav > 0 AND nav_date IS NOT NULL
-- One row per scheme and date, even if files overlap
QUALIFY row_number() OVER (
  PARTITION BY scheme_code, nav_date
  ORDER BY source_file DESC, line_no DESC
) = 1;
