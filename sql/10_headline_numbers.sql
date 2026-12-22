-- The numbers in the README and the report text that no other file in results/
-- shows directly, so that each one can be looked up.
SET search_path = hr;

\o results/10_headline_numbers.csv
SELECT n.what, n.value
FROM (
    SELECT count(*)                                                        AS staff,
           sum(annual_salary)                                              AS payroll,
           count(*) FILTER (WHERE years >= 20)                             AS staff_20,
           sum(annual_salary) FILTER (WHERE years >= 20)                   AS payroll_20,
           count(*) FILTER (WHERE years >= 25)                             AS staff_25,
           sum(annual_salary) FILTER (WHERE years >= 25)                   AS payroll_25,
           count(*) FILTER (WHERE extract(year FROM hired_on) BETWEEN 2009 AND 2011) AS hired_2009_2011,
           count(*) FILTER (WHERE extract(year FROM hired_on) BETWEEN 2006 AND 2008) AS hired_2006_2008
    FROM staff
) s
CROSS JOIN LATERAL (VALUES
    (1, 'Employees',                                      s.staff::numeric),
    (2, 'Salaries, million dollars',                      round(s.payroll / 1e6, 1)),
    (3, 'Staff with 20 or more years',                    s.staff_20),
    (4, 'Staff with 20 or more years, percent',           round(100.0 * s.staff_20 / s.staff, 1)),
    (5, 'Their share of salaries, percent',               round(100.0 * s.payroll_20 / s.payroll, 1)),
    (6, 'Staff with 25 or more years',                    s.staff_25),
    (7, 'Their salaries, million dollars',                round(s.payroll_25 / 1e6, 1)),
    (8, 'Current staff hired 2009 to 2011',               s.hired_2009_2011),
    (9, 'Current staff hired 2006 to 2008',               s.hired_2006_2008)
) AS n (position, what, value)
ORDER BY n.position;
\o
