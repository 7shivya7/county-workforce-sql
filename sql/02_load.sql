-- Loads the flat file and fills the tables. Run from the project folder.
SET search_path = hr;

\copy raw_employees FROM 'data/employee_salaries.csv' CSV HEADER

INSERT INTO departments
SELECT DISTINCT department, department_name
FROM raw_employees;

INSERT INTO divisions (department_id, division_name)
SELECT DISTINCT department, division
FROM raw_employees
ORDER BY 1, 2;

INSERT INTO job_titles (job_title)
SELECT DISTINCT job_title
FROM raw_employees
ORDER BY 1;

INSERT INTO employees (division_id, job_title_id, gender, full_time, hired_on, annual_salary)
SELECT v.division_id,
       j.job_title_id,
       r.gender,
       r.assignment = 'Fulltime-Regular',
       to_date(r.date_first_hired, 'MM/DD/YYYY'),
       r.annual_salary::numeric
FROM raw_employees r
JOIN divisions  v ON v.department_id = r.department AND v.division_name = r.division
JOIN job_titles j USING (job_title);

CREATE INDEX ON employees (division_id);
CREATE INDEX ON employees (job_title_id);
ANALYZE;
