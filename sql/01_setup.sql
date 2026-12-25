-- Creates the schema for the tables and the Volume for the raw AMFI files.
-- Run once, before uploading any files.

CREATE SCHEMA IF NOT EXISTS workspace.mf;
CREATE VOLUME IF NOT EXISTS workspace.mf.raw;
