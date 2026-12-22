-- Writes docs/data.js, the only file the report page reads.
SET search_path = hr;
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
        SELECT json_agg(json_build_array(department_name, years, people, salaries) ORDER BY department_name, years)
        FROM (
            SELECT department_name, least(years, 35) AS years, count(*) AS people, round(sum(annual_salary)) AS salaries
            FROM staff
            GROUP BY 1, 2
        ) p),
    'steps', (
        SELECT json_agg(json_build_array(compared_within,
                   round(100 * (women_avg_salary / men_avg_salary_same_mix - 1), 1),
                   round(100 * (women_avg_salary - men_avg_salary_same_mix - 1.96 * standard_error) / men_avg_salary_same_mix, 1),
                   round(100 * (women_avg_salary - men_avg_salary_same_mix + 1.96 * standard_error) / men_avg_salary_same_mix, 1),
                   women) ORDER BY step)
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
        SELECT json_agg(json_build_array(job_title, veterans, next_in_line) ORDER BY veterans::numeric / n DESC)
        FROM (
            SELECT job_title, count(*) AS n,
                   count(*) FILTER (WHERE years >= 20)            AS veterans,
                   count(*) FILTER (WHERE years BETWEEN 5 AND 19) AS next_in_line
            FROM staff GROUP BY job_title HAVING count(*) >= 40
            ORDER BY count(*) FILTER (WHERE years >= 20)::numeric / count(*) DESC, job_title
            LIMIT 8
        ) t),
    'gaps', (
        SELECT json_agg(json_build_array(job_title, round(years_gap, 1), round(pay_gap_pct, 1), women, men))
        FROM title_gaps)
) || ';';
\o
\pset tuples_only off
