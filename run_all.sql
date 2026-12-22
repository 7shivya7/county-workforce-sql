-- Rebuilds everything. From the project folder:  psql -d hr -f run_all.sql
\set ON_ERROR_STOP on
\set QUIET on
\set as_of 2017-01-01
SET client_min_messages = warning;

\i sql/01_schema.sql
\i sql/02_load.sql
\i sql/03_model.sql

\pset format csv
\i sql/04_headcount.sql
\i sql/05_retirement_risk.sql
\i sql/06_pay_gap.sql
\i sql/07_pay_for_experience.sql

SET client_min_messages = notice;
\i sql/08_checks.sql
\i sql/09_headline_numbers.sql
\i sql/10_report_data.sql
