-- Loads the flat file and fills the tables. Run from the project folder.
\copy raw_employees FROM 'data/employee_salaries.csv' CSV HEADER

INSERT INTO departments
SELECT DISTINCT department, department_name
FROM raw_employees;

INSERT INTO job_titles (job_title)
SELECT DISTINCT job_title
FROM raw_employees;

INSERT INTO employees (department_id, job_title_id, gender, full_time, hired_on, annual_salary)
SELECT r.department,
       j.job_title_id,
       r.gender,
       r.assignment = 'Fulltime-Regular',
       to_date(r.date_first_hired, 'MM/DD/YYYY'),
       r.annual_salary::numeric
FROM raw_employees r
JOIN job_titles j USING (job_title);

ANALYZE;
