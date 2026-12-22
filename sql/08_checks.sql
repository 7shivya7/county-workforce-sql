-- Stops the run if the numbers don't hold together.
SET search_path = hr;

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

    -- the split must add back up to the gap it explains (checked on all titles
    -- that have both women and men)
    ASSERT (
        WITH t AS (
            SELECT count(*) FILTER (WHERE gender = 'F') AS w, count(*) FILTER (WHERE gender = 'M') AS m,
                   avg(annual_salary) FILTER (WHERE gender = 'F') AS wp,
                   avg(annual_salary) FILTER (WHERE gender = 'M') AS mp
            FROM staff WHERE full_time GROUP BY job_title
            HAVING count(DISTINCT gender) = 2
        ),
        s AS (SELECT *, w / sum(w) OVER () AS ws, m / sum(m) OVER () AS ms FROM t)
        SELECT abs(sum(ws * wp) - sum(ms * mp)
                   - sum((ws - ms) * (wp + mp) / 2)
                   - sum((wp - mp) * (ws + ms) / 2)) < 0.01
        FROM s
    ), 'pay gap parts do not add up to the gap';

    RAISE NOTICE 'All checks passed';
END $$;
