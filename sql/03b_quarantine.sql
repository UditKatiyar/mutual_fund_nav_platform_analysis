-- Quarantine: every data line that did not reach silver, with the reason.

CREATE OR REPLACE TABLE workspace.mf.quarantine_nav AS
WITH data_lines AS (
  SELECT source_file, pos AS line_no, trim(line) AS raw_line
  FROM workspace.mf.bronze_nav_files
  LATERAL VIEW posexplode(split(file_content, '\r?\n')) t AS pos, line
  WHERE trim(line) RLIKE '^[0-9]+;'
),
rejected AS (
  SELECT d.*,
         trim(get(split(d.raw_line, ';'), 6)) AS raw_nav,
         trim(get(split(d.raw_line, ';'), 7)) AS raw_date
  FROM data_lines d
  LEFT ANTI JOIN workspace.mf.silver_nav s
    ON d.source_file = s.source_file AND d.line_no = s.line_no
)
SELECT *,
  CASE
    WHEN try_cast(raw_nav AS DECIMAL(18,6)) IS NULL THEN 'nav_not_a_number'
    WHEN try_cast(raw_nav AS DECIMAL(18,6)) <= 0    THEN 'nav_zero_or_negative'
    WHEN try_to_timestamp(raw_date, 'dd-MMM-yyyy') IS NULL THEN 'bad_date'
    ELSE 'duplicate_scheme_date'
  END AS reject_reason
FROM rejected;
