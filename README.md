# Who works for the county?

A workforce analysis in PostgreSQL: where a county government could lose experience, whether women and men are paid the same for the same job, and whether staying in a job pays off. It uses the real 2016 payroll of Montgomery County, Maryland, with 9,228 employees and $677 million in salaries.

![Staff by years of service](docs/preview.png)

**Open `docs/index.html` in a browser for the full report.** A slider shows what the county would lose if everyone past a certain number of years left. At 25 years it's 1,201 people and $115 million in salaries.

## What I found

- **22% of staff have 20 or more years of service, and they hold 27% of the payroll.** Libraries are the most exposed department, at 34%.
- **The risk sits in supervisor jobs.** 55% of fire captains and 52% of police sergeants have 20+ years. There are fewer people with 5 to 19 years in those jobs than there are 20-year veterans.
- **There's a thin layer behind them.** Only 467 of today's staff were hired from 2009 to 2011, against 1,385 from the three years before.
- **The pay gap changes with how you measure it.** Across all full-time staff, women earn 2.8% *more* than men on average. In the same job title the difference is 0.2% less, which is too small to tell from no gap at all. With the same title and similar years of service, women earn 1.5% less, and chance alone is an unlikely explanation for that one (95% range: 0.7% to 2.2% less).
- **Inside a job title, pay mostly follows experience.** In 30 of the 38 titles with at least 10 women and 10 men, the group with more years of service is also paid more (correlation 0.72).
- **Experience pays very differently by job.** Office services coordinators with 5 to 9 years earn 5% more than new ones. For therapists it's 30%.

![Pay gap against experience gap, by job title](docs/preview-pay.png)

## What I'd do with this

1. Start succession planning with fire captains and police sergeants, then libraries. Those two jobs have fewer experienced people than veterans.
2. Review pay at the level of job title and years of service. The overall average points the wrong way here. I'd begin with the titles furthest from the line in the chart above, such as Correctional Specialist III.
3. Look at jobs with a small experience premium, such as office services coordinator and senior IT specialist. If new hires start close to what experienced people earn, those people have a reason to look elsewhere.
4. Get one more year of the file. With two years I could see who left and who was hired.

## How it's built

| File | What it does |
|---|---|
| `sql/01_schema.sql`, `02_load.sql` | Turn one flat file into employees, job titles, divisions and departments |
| `sql/03_model.sql` | `staff_as_of(date)`, a function that works out years of service on any day |
| `sql/04_headcount.sql` | People and payroll by department |
| `sql/05_retirement_risk.sql` | Long service by department and job title |
| `sql/06_pay_gap.sql` | The pay gap in three steps with a 95% range, then split into its causes |
| `sql/07_pay_for_experience.sql` | New against experienced pay in the same job |
| `sql/08_checks.sql` | Stops the run if anyone is lost or repeated, or the split doesn't add up |
| `sql/09_report_data.sql` | Writes the data for the report page |

A few choices worth explaining:

- **The date is an argument.** Years of service depend on the day you count from, so using today's date would change the results on every run.
- **The pay gap is split in two.** One part comes from women and men holding different jobs, the other from different pay in the same job. This is called a Kitagawa decomposition, and the two parts add up to the whole gap. Most of it here comes from the jobs people hold ($851 of $1,171). The part inside a job is so small that it changes sign with the weighting, so I read it as close to zero.
- **Each gap comes with a range.** The query works out the standard error from the spread of salaries in each group. That separates a gap worth looking into from one that could be noise.
- **Small groups are left out.** A title needs at least three women and three men to be compared, or ten of each for the chart, so one unusual salary can't make a gap.

Techniques used: SQL functions, `LATERAL`, `percentile_cont`, `corr` and `regr_slope`, weighted averages, standard errors, window totals, JSON output.

## Run it

You need PostgreSQL 14 or newer. From the project folder:

```
createdb hr
psql -d hr -f run_all.sql
```

This rebuilds the tables, runs the checks, and rewrites `results/` and the report's data.

## Data and limits

- Source: Montgomery County's yearly employee salary file for 2016. The county publishes these as open data ([the newer years are on data.gov](https://catalog.data.gov/dataset/employee-salaries-2024)). I used the copy in [skrub-data-files](https://github.com/skrub-data/skrub-data-files), which has no names in it.
- It's one snapshot, so it only shows people who were still there. The low 2009 to 2011 numbers could mean less hiring, more people leaving, or both.
- There are no ages, so 20+ years of service stands in for being near retirement.
- The closest pay comparison covers 1,385 of the 3,061 full-time women, because it needs at least three women and three men with the same title and similar service. It doesn't account for grade, education or performance, so it isn't proof of unequal pay or of equal pay.
- 17 people have no gender recorded. They're left out of the pay gap only.
