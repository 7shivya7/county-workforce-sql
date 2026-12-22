-- staff_as_of(day) returns everyone in the file with their years of service on
-- that day. The date is an argument so nothing depends on when this is run, and
-- so next year's file only needs one change, in run_all.sql.
SET search_path = hr;

CREATE FUNCTION staff_as_of(as_of date)
RETURNS TABLE (
    employee_id      int,
    department_name  text,
    division_name    text,
    job_title        text,
    gender           char(1),
    full_time        boolean,
    hired_on         date,
    annual_salary    numeric,
    years            int,
    tenure_band      int       -- 0: under 2 years, 1: 2-4, 2: 5-9 ... 6: 25 and over
)
LANGUAGE sql STABLE AS $$
    SELECT e.employee_id, d.department_name, v.division_name, j.job_title,
           e.gender, e.full_time, e.hired_on, e.annual_salary,
           t.years,
           width_bucket(t.years, ARRAY[2, 5, 10, 15, 20, 25])
    FROM employees e
    JOIN divisions   v USING (division_id)
    JOIN departments d USING (department_id)
    JOIN job_titles  j USING (job_title_id)
    CROSS JOIN LATERAL (
        SELECT extract(year FROM age(as_of, e.hired_on))::int AS years
    ) t
    WHERE e.hired_on <= as_of
$$;

-- The analysis files read this view. :'as_of' is set in run_all.sql.
CREATE VIEW staff AS
SELECT * FROM staff_as_of(:'as_of');
