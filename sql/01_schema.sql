-- The source is one flat file. It is loaded as text first, then split into a
-- small star schema: one fact table (employees) and three lookup tables.

DROP SCHEMA IF EXISTS hr CASCADE;
CREATE SCHEMA hr;
SET search_path = hr;

CREATE TABLE raw_employees (
    gender             text,
    department         text,
    department_name    text,
    division           text,
    assignment         text,
    job_title          text,
    date_first_hired   text,
    year_first_hired   text,
    annual_salary      text
);

CREATE TABLE departments (
    department_id    text PRIMARY KEY,      -- the county's own short code
    department_name  text NOT NULL
);

CREATE TABLE divisions (
    division_id    int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    department_id  text NOT NULL REFERENCES departments,
    division_name  text NOT NULL,
    UNIQUE (department_id, division_name)
);

CREATE TABLE job_titles (
    job_title_id  int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    job_title     text NOT NULL UNIQUE
);

CREATE TABLE employees (
    employee_id    int GENERATED ALWAYS AS IDENTITY PRIMARY KEY, -- made up here, the source has no ID
    division_id    int  NOT NULL REFERENCES divisions,
    job_title_id   int  NOT NULL REFERENCES job_titles,
    gender         char(1) CHECK (gender IN ('F', 'M')),         -- empty for 17 people
    full_time      boolean NOT NULL,
    hired_on       date NOT NULL,
    annual_salary  numeric(10,2) NOT NULL CHECK (annual_salary > 0)
);
