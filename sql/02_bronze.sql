-- Bronze: one row per raw file, loaded incrementally.
-- wholeText keeps the original line order, which silver needs to match
-- each fund with the category and fund house headings above it.

CREATE OR REFRESH STREAMING TABLE workspace.mf.bronze_nav_files AS
SELECT value AS file_content,
       _metadata.file_name AS source_file,
       current_timestamp() AS loaded_at
FROM STREAM read_files(
  '/Volumes/workspace/mf/raw/',
  format => 'text',
  wholeText => true
);
