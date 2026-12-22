-- Q4. Does staying in the job pay off?
-- Median full-time salary of people with 5-9 years against people with under 2,
-- in the same job title. A small premium means new hires come in close to
-- (or level with) people who have been there for years.
SET search_path = hr;

\o results/09_experience_premium.csv
WITH by_title AS (
    SELECT job_title,
           count(*) FILTER (WHERE years < 2)              AS new_staff,
           count(*) FILTER (WHERE years BETWEEN 5 AND 9)  AS experienced_staff,
           percentile_cont(0.5) WITHIN GROUP (ORDER BY annual_salary)
               FILTER (WHERE years < 2)                   AS new_median,
           percentile_cont(0.5) WITHIN GROUP (ORDER BY annual_salary)
               FILTER (WHERE years BETWEEN 5 AND 9)       AS experienced_median
    FROM staff
    WHERE full_time
    GROUP BY job_title
)
SELECT job_title,
       new_staff,
       experienced_staff,
       round(new_median)                                          AS new_median_salary,
       round(experienced_median)                                  AS experienced_median_salary,
       round((100 * (experienced_median / new_median - 1))::numeric, 1) AS premium_pct
FROM by_title
WHERE new_staff >= 5
  AND experienced_staff >= 5
ORDER BY premium_pct, job_title;
\o
