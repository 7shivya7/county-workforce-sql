-- Q3. Are women and men paid the same for the same job?
-- Full-time staff with a recorded gender. Each step compares closer matches.
-- In steps 2 and 3 the gap is weighted by the number of women in each group.
--
-- "low" and "high" are a 95% range: how far the gap could move by chance, given
-- how much pay varies between people in the same group. If the range includes 0,
-- the data can't tell the gap apart from no gap.
SET search_path = hr;

DROP TABLE IF EXISTS pay_gap_steps;
CREATE TABLE pay_gap_steps AS
WITH base AS (
    SELECT * FROM staff WHERE full_time AND gender IS NOT NULL
),
groups AS (
    SELECT 1 AS step, 'Everyone' AS compared_within, 'all' AS grp, gender, annual_salary FROM base
    UNION ALL
    SELECT 2, 'Same job title', job_title, gender, annual_salary FROM base
    UNION ALL
    SELECT 3, 'Same job title and years of service', job_title || '|' || tenure_band, gender, annual_salary FROM base
),
paired AS (
    SELECT step, compared_within, grp,
           count(*)           FILTER (WHERE gender = 'F') AS women,
           count(*)           FILTER (WHERE gender = 'M') AS men,
           avg(annual_salary) FILTER (WHERE gender = 'F') AS women_avg,
           avg(annual_salary) FILTER (WHERE gender = 'M') AS men_avg,
           var_samp(annual_salary) FILTER (WHERE gender = 'F') AS women_var,
           var_samp(annual_salary) FILTER (WHERE gender = 'M') AS men_var
    FROM groups
    GROUP BY step, compared_within, grp
    HAVING count(*) FILTER (WHERE gender = 'F') >= 3
       AND count(*) FILTER (WHERE gender = 'M') >= 3
)
SELECT step,
       compared_within,
       count(*)                                              AS groups_compared,
       sum(women)                                            AS women,
       sum(men)                                              AS men,
       sum(women_avg * women) / sum(women)                   AS women_avg_salary,
       sum(men_avg   * women) / sum(women)                   AS men_avg_salary_same_mix,
       -- standard error of a weighted average of differences
       sqrt(sum(women * women * (women_var / women + men_var / men))) / sum(women) AS standard_error
FROM paired
GROUP BY step, compared_within;

\o results/05_pay_gap_steps.csv
SELECT step, compared_within, groups_compared, women, men,
       round(women_avg_salary)                                                  AS women_avg_salary,
       round(men_avg_salary_same_mix)                                           AS men_avg_salary_same_mix,
       round(100 * (women_avg_salary / men_avg_salary_same_mix - 1), 1)         AS women_vs_men_pct,
       round(100 * (women_avg_salary - men_avg_salary_same_mix - 1.96 * standard_error)
                 / men_avg_salary_same_mix, 1)                                  AS low_pct,
       round(100 * (women_avg_salary - men_avg_salary_same_mix + 1.96 * standard_error)
                 / men_avg_salary_same_mix, 1)                                  AS high_pct
FROM pay_gap_steps
ORDER BY step;

-- Why does the overall average favour women when the same-job average doesn't?
-- This splits the gap in two (a Kitagawa decomposition):
--   jobs held:    women and men are spread differently across job titles
--   pay in a job: women and men are paid differently within a title
-- The two parts add up to the whole gap. Titles with 3+ women and 3+ men.
\o results/06_pay_gap_split.csv
WITH titles AS (
    SELECT job_title,
           count(*)           FILTER (WHERE gender = 'F') AS women,
           count(*)           FILTER (WHERE gender = 'M') AS men,
           avg(annual_salary) FILTER (WHERE gender = 'F') AS women_pay,
           avg(annual_salary) FILTER (WHERE gender = 'M') AS men_pay
    FROM staff
    WHERE full_time
    GROUP BY job_title
    HAVING count(*) FILTER (WHERE gender = 'F') >= 3
       AND count(*) FILTER (WHERE gender = 'M') >= 3
),
shares AS (
    SELECT *,
           women / sum(women) OVER () AS women_share,
           men   / sum(men)   OVER () AS men_share
    FROM titles
)
SELECT round(sum(women_share * women_pay))                                   AS women_avg_salary,
       round(sum(men_share * men_pay))                                       AS men_avg_salary,
       round(sum(women_share * women_pay) - sum(men_share * men_pay))        AS gap_usd,
       round(sum((women_share - men_share) * (women_pay + men_pay) / 2))     AS from_jobs_held_usd,
       round(sum((women_pay - men_pay) * (women_share + men_share) / 2))     AS from_pay_in_a_job_usd
FROM shares;

-- Do gaps inside a title follow experience? One row per title with 10+ of each.
DROP VIEW IF EXISTS title_gaps;
CREATE VIEW title_gaps AS
SELECT job_title,
       count(*) FILTER (WHERE gender = 'F')                                AS women,
       count(*) FILTER (WHERE gender = 'M')                                AS men,
       100 * (avg(annual_salary) FILTER (WHERE gender = 'F')
            / avg(annual_salary) FILTER (WHERE gender = 'M') - 1)          AS pay_gap_pct,
       avg(years) FILTER (WHERE gender = 'F')
     - avg(years) FILTER (WHERE gender = 'M')                              AS years_gap
FROM staff
WHERE full_time
GROUP BY job_title
HAVING count(*) FILTER (WHERE gender = 'F') >= 10
   AND count(*) FILTER (WHERE gender = 'M') >= 10;

\o results/07_pay_gap_by_title.csv
SELECT job_title, women, men,
       round(pay_gap_pct, 1)  AS women_vs_men_pct,
       round(years_gap, 1)    AS women_minus_men_years
FROM title_gaps
ORDER BY abs(pay_gap_pct) DESC;

\o results/08_gap_and_experience.csv
SELECT count(*)                                                        AS titles,
       count(*) FILTER (WHERE sign(pay_gap_pct) = sign(years_gap))     AS titles_where_longer_serving_earn_more,
       round(corr(pay_gap_pct, years_gap)::numeric, 2)                 AS correlation,
       round(regr_slope(pay_gap_pct, years_gap)::numeric, 2)           AS pay_pct_per_extra_year
FROM title_gaps;
\o
