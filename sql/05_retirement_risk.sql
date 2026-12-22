-- Q2. Where could long-serving staff leave a hole?
-- The file has no ages, so years of service stands in for being near retirement.
\o results/03_long_service_by_department.csv
SELECT department_name,
       count(*)                                                      AS employees,
       count(*) FILTER (WHERE years >= 20)                           AS staff_20_plus,
       round(100.0 * count(*) FILTER (WHERE years >= 20) / count(*), 1) AS pct_20_plus,
       round(100.0 * count(*) FILTER (WHERE years >= 25) / count(*), 1) AS pct_25_plus,
       round(100.0 * count(*) FILTER (WHERE years <  2)  / count(*), 1) AS pct_under_2,
       round(100.0 * sum(annual_salary) FILTER (WHERE years >= 20)
                   / sum(annual_salary), 1)                          AS payroll_pct_20_plus
FROM staff
GROUP BY department_name
HAVING count(*) >= 100
ORDER BY pct_20_plus DESC, department_name COLLATE "C";
\o

-- Job titles where the 20+ group is large compared with the people behind them.
-- "next_in_line" is staff in the same title with 5 to 19 years.
CREATE VIEW titles_at_risk AS
SELECT job_title,
       count(*)                                       AS employees,
       count(*) FILTER (WHERE years >= 20)            AS staff_20_plus,
       100.0 * count(*) FILTER (WHERE years >= 20) / count(*) AS pct_20_plus,
       count(*) FILTER (WHERE years BETWEEN 5 AND 19) AS next_in_line
FROM staff
GROUP BY job_title
HAVING count(*) >= 40;

\o results/04_titles_at_risk.csv
SELECT job_title,
       employees,
       staff_20_plus,
       round(pct_20_plus, 1)                          AS pct_20_plus,
       next_in_line,
       round(next_in_line::numeric / nullif(staff_20_plus, 0), 2) AS next_in_line_per_leaver
FROM titles_at_risk
ORDER BY pct_20_plus DESC, job_title COLLATE "C"
LIMIT 12;
\o
