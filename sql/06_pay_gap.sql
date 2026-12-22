-- Q3. Are women and men paid the same for the same job?
-- Full-time staff with a recorded gender.

-- Women and men side by side, in three ways of grouping people. Each step
-- compares closer matches. Everything else in this file reads from here.
CREATE TABLE pay_groups AS
SELECT step, compared_within, group_name,
       count(*)                FILTER (WHERE gender = 'F')  AS women,
       count(*)                FILTER (WHERE gender = 'M')  AS men,
       avg(annual_salary)      FILTER (WHERE gender = 'F')  AS women_pay,
       avg(annual_salary)      FILTER (WHERE gender = 'M')  AS men_pay,
       var_samp(annual_salary) FILTER (WHERE gender = 'F')  AS women_variance,
       var_samp(annual_salary) FILTER (WHERE gender = 'M')  AS men_variance,
       avg(years)              FILTER (WHERE gender = 'F')
     - avg(years)              FILTER (WHERE gender = 'M')  AS years_gap
FROM staff
CROSS JOIN LATERAL (VALUES
    (1, 'Everyone',                            'all'),
    (2, 'Same job title',                      job_title),
    (3, 'Same job title and years of service', job_title || ', band ' || tenure_band)
) AS g (step, compared_within, group_name)
WHERE full_time
GROUP BY step, compared_within, group_name;

-- The gap at each step, weighted by the number of women in each group.
--
-- "low" and "high" are a 95% range: how far the gap could move by chance, given
-- how much pay varies between people in the same group. If the range includes 0,
-- the data can't tell the gap apart from no gap.
CREATE TABLE pay_gap_steps AS
WITH weighted AS (
    SELECT step, compared_within,
           count(*)                            AS groups_compared,
           sum(women)                          AS women,
           sum(men)                            AS men,
           sum(women_pay * women) / sum(women) AS women_avg,
           sum(men_pay   * women) / sum(women) AS men_avg,
           -- 1.96 standard errors of a weighted average of differences
           1.96 * sqrt(sum(women * women * (women_variance / women + men_variance / men)))
                / sum(women)                   AS margin
    FROM pay_groups
    WHERE women >= 3 AND men >= 3
    GROUP BY step, compared_within
)
SELECT step, compared_within, groups_compared, women, men,
       round(women_avg)                                       AS women_avg_salary,
       round(men_avg)                                         AS men_avg_salary_same_mix,
       round(100 * (women_avg - men_avg) / men_avg, 1)          AS women_vs_men_pct,
       round(100 * (women_avg - men_avg - margin) / men_avg, 1) AS low_pct,
       round(100 * (women_avg - men_avg + margin) / men_avg, 1) AS high_pct
FROM weighted;

\o results/05_pay_gap_steps.csv
SELECT * FROM pay_gap_steps ORDER BY step;
\o

-- Why does the overall average favour women when the same-job average doesn't?
-- This splits the gap in two (a Kitagawa decomposition):
--   jobs held:    women and men are spread differently across job titles
--   pay in a job: women and men are paid differently within a title
-- The two parts add up to the whole gap, which 08_checks.sql confirms.
CREATE TABLE pay_gap_split AS
WITH shares AS (
    SELECT women_pay, men_pay,
           women / sum(women) OVER ()  AS women_share,
           men   / sum(men)   OVER ()  AS men_share
    FROM pay_groups
    WHERE step = 2 AND women >= 3 AND men >= 3
)
SELECT sum(women_share * women_pay)                                AS women_avg_salary,
       sum(men_share * men_pay)                                    AS men_avg_salary,
       sum((women_share - men_share) * (women_pay + men_pay) / 2)  AS from_jobs_held,
       sum((women_pay - men_pay) * (women_share + men_share) / 2)  AS from_pay_in_a_job
FROM shares;

\o results/06_pay_gap_split.csv
SELECT round(women_avg_salary)                   AS women_avg_salary,
       round(men_avg_salary)                     AS men_avg_salary,
       round(women_avg_salary - men_avg_salary)  AS gap_usd,
       round(from_jobs_held)                     AS from_jobs_held_usd,
       round(from_pay_in_a_job)                  AS from_pay_in_a_job_usd
FROM pay_gap_split;
\o

-- Do gaps inside a title follow experience? Titles with 10+ women and 10+ men.
CREATE VIEW title_gaps AS
SELECT group_name AS job_title, women, men, years_gap,
       100 * (women_pay / men_pay - 1) AS pay_gap_pct
FROM pay_groups
WHERE step = 2 AND women >= 10 AND men >= 10;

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
