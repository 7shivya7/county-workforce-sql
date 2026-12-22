-- Writes docs/data.js, the only file the report page reads.
-- COLLATE "C" sorts names the same way on every computer, whatever its language.
\pset format unaligned
\pset tuples_only on
\o docs/data.js
SELECT 'const DATA = ' || json_build_object(
    'years', (
        SELECT json_agg(count ORDER BY y)
        FROM (SELECT y, count(s.employee_id) AS count
              FROM generate_series(0, 40) y
              LEFT JOIN staff s ON least(s.years, 40) = y
              GROUP BY y) x),
    -- people and salaries by department and years of service, for the planner
    'planner', (
        SELECT json_agg(json_build_array(department_name, years, people, salaries) ORDER BY department_name COLLATE "C", years)
        FROM (
            SELECT department_name, least(years, 35) AS years, count(*) AS people, round(sum(annual_salary)) AS salaries
            FROM staff
            GROUP BY 1, 2
        ) p),
    'steps', (
        SELECT json_agg(json_build_array(compared_within, women_vs_men_pct, low_pct, high_pct, women) ORDER BY step)
        FROM pay_gap_steps),
    'departments', (
        SELECT json_agg(json_build_array(department_name, bands, total) ORDER BY long_service DESC)
        FROM (
            SELECT department_name,
                   json_agg(n ORDER BY band)                               AS bands,
                   sum(n)                                                  AS total,
                   sum(n) FILTER (WHERE band >= 5) / sum(n)                AS long_service
            FROM (
                SELECT d.department_name, band, count(s.employee_id) AS n
                FROM departments d
                CROSS JOIN generate_series(0, 6) AS band
                LEFT JOIN staff s ON s.department_name = d.department_name AND s.tenure_band = band
                GROUP BY d.department_name, band
            ) cells
            GROUP BY department_name
            HAVING sum(n) >= 100
        ) dept),
    'titles', (
        SELECT json_agg(json_build_array(job_title, staff_20_plus, next_in_line) ORDER BY pct_20_plus DESC, job_title COLLATE "C")
        FROM (SELECT * FROM titles_at_risk ORDER BY pct_20_plus DESC, job_title COLLATE "C" LIMIT 8) t),
    'gaps', (
        SELECT json_agg(json_build_array(job_title, round(years_gap, 1), round(pay_gap_pct, 1), women, men) ORDER BY job_title COLLATE "C")
        FROM title_gaps)
) || ';';
\o
\pset tuples_only off
