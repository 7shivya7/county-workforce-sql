-- Q1. Where are the people and the money?
SET search_path = hr;

\o results/01_departments.csv
SELECT department_name,
       count(*)                                                     AS employees,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1)           AS headcount_pct,
       round(sum(annual_salary) / 1e6, 1)                           AS payroll_musd,
       round(100.0 * sum(annual_salary)
                   / sum(sum(annual_salary)) OVER (), 1)            AS payroll_pct,
       round(100.0 * sum(sum(annual_salary)) OVER (ORDER BY sum(annual_salary) DESC)
                   / sum(sum(annual_salary)) OVER (), 1)            AS running_payroll_pct,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY annual_salary)
             FILTER (WHERE full_time))                              AS median_full_time_salary
FROM staff
GROUP BY department_name
ORDER BY sum(annual_salary) DESC;

-- Today's staff by the year they were hired. This is not hiring history:
-- people who were hired and later left are not in the file.
\o results/02_staff_by_hire_year.csv
SELECT y.hire_year,
       count(s.employee_id)                                         AS current_staff
FROM generate_series(1990, 2016) AS y(hire_year)
LEFT JOIN staff s ON extract(year FROM s.hired_on) = y.hire_year
GROUP BY y.hire_year
ORDER BY y.hire_year;
\o
