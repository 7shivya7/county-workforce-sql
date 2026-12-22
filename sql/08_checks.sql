-- Stops the run if the numbers don't hold together.
DO $$
BEGIN
    ASSERT (SELECT count(*) FROM raw_employees) = 9228, 'raw file: unexpected row count';

    -- splitting the flat file into tables must not lose or repeat anyone
    ASSERT (SELECT count(*) FROM staff) = (SELECT count(*) FROM raw_employees),
           'staff: row count does not match the raw file';

    ASSERT (SELECT sum(annual_salary) FROM staff)
         = (SELECT sum(annual_salary::numeric) FROM raw_employees),
           'staff: payroll does not match the raw file';

    ASSERT (SELECT count(*) FROM raw_employees
            WHERE extract(year FROM to_date(date_first_hired, 'MM/DD/YYYY')) <> year_first_hired::int) = 0,
           'hire date and hire year disagree';

    ASSERT (SELECT min(years) FROM staff) >= 0, 'someone was hired after the end of 2016';

    -- the two parts of the pay gap must add back up to the whole
    ASSERT (SELECT abs(women_avg_salary - men_avg_salary - from_jobs_held - from_pay_in_a_job) < 0.01
            FROM pay_gap_split),
           'pay gap parts do not add up to the gap';

    RAISE NOTICE 'All checks passed';
END $$;
