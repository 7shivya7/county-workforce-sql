# Who works for the county?

[![Rebuild](https://github.com/7shivya7/county-workforce-sql/actions/workflows/rebuild.yml/badge.svg)](https://github.com/7shivya7/county-workforce-sql/actions/workflows/rebuild.yml)

A workforce analysis in PostgreSQL: where a county government could lose experience, whether women and men are paid the same for the same job, and whether staying in a job pays off. It uses the real 2016 payroll of Montgomery County, Maryland, with 9,228 employees and $677 million in salaries.

![Staff by years of service](docs/preview.png)

**Open `docs/index.html` in a browser for the full report.** A slider shows what the county would lose if everyone past a certain number of years left. At 25 years it's 1,201 people and $115 million in salaries.

## What I used

| | |
|---|---|
| Type of project | People analytics: data modelling, statistics in SQL and a one-page report |
| Languages | SQL (PostgreSQL), HTML, CSS and JavaScript for the page |
| Database | PostgreSQL. Written on version 16, needs 14 or newer |
| Tools | `psql` to run it, Git and GitHub |
| Charts | Drawn as SVG in plain JavaScript, with no chart library. Fonts come from Google Fonts |

## What I found

- **22% of staff have 20 or more years of service, and they hold 27% of the payroll.** Libraries are the most exposed department, at 34%.
- **The risk sits in supervisor jobs.** 55% of fire captains and 52% of police sergeants have 20+ years. There are fewer people with 5 to 19 years in those jobs than there are 20-year veterans.
- **There's a thin layer behind them.** Only 467 of today's staff were hired from 2009 to 2011, against 1,385 from the three years before.
- **The pay gap changes with how you measure it.** Across all full-time staff, women earn 2.8% *more* than men on average. In the same job title the difference is 0.2% less, which is too small to tell from no gap at all. With the same title and similar years of service, women earn 1.5% less, and chance alone is an unlikely explanation for that one (95% range: 0.7% to 2.2% less).
- **Inside a job title, pay mostly follows experience.** In 30 of the 38 titles with at least 10 women and 10 men, the group with more years of service is also paid more (correlation 0.72).
- **Experience pays very differently by job.** Office services coordinators with 5 to 9 years earn 5% more than new ones. For therapists it's 30%. These groups are small, from 6 to 17 people, so treat them as a hint.

![Pay gap against experience gap, by job title](docs/preview-pay.png)

## What I'd do with this

1. Start succession planning with fire captains and police sergeants, then libraries. Those two jobs have fewer experienced people than veterans.
2. Review pay at the level of job title and years of service. The overall average points the wrong way here. I'd begin with the titles furthest from the line in the chart above, such as Correctional Specialist III.
3. Look at jobs with a small experience premium, such as office services coordinator and senior IT specialist. New hires there start close to what experienced people earn. I'd check whether that makes people leave, because this file can't show it.
4. Get one more year of the file. With two years I could see who left and who was hired.

## Where each number comes from

Every number above can be looked up in a file that the SQL writes. Running the project again gives the same files.

| Finding | Result | SQL |
|---|---|---|
| Staff, salaries, 20 and 25 years of service, hiring years | `results/10_headline_numbers.csv` | `sql/09_headline_numbers.sql` |
| Libraries and other departments | `results/03_long_service_by_department.csv` | `sql/05_retirement_risk.sql` |
| Fire captains and police sergeants | `results/04_titles_at_risk.csv` | `sql/05_retirement_risk.sql` |
| Pay gap with its range | `results/05_pay_gap_steps.csv` | `sql/06_pay_gap.sql` |
| Pay gap split into causes | `results/06_pay_gap_split.csv` | `sql/06_pay_gap.sql` |
| Pay gap by job title | `results/07_pay_gap_by_title.csv` | `sql/06_pay_gap.sql` |
| Pay follows experience | `results/08_gap_and_experience.csv` | `sql/06_pay_gap.sql` |
| Pay for experience by job | `results/09_experience_premium.csv` | `sql/07_pay_for_experience.sql` |

These are patterns in one year of data. They show what goes together, not what causes what. The recommendations are judgment calls.

## How it's built

| File | What it does |
|---|---|
| `sql/01_schema.sql`, `02_load.sql` | Turn one flat file into employees, job titles and departments |
| `sql/03_model.sql` | `staff_as_of(date)`, a function that works out years of service on any day |
| `sql/04_headcount.sql` | People and payroll by department |
| `sql/05_retirement_risk.sql` | Long service by department and job title |
| `sql/06_pay_gap.sql` | The pay gap in three steps with a 95% range, then split into its causes |
| `sql/07_pay_for_experience.sql` | New against experienced pay in the same job |
| `sql/08_checks.sql` | Stops the run if anyone is lost or repeated, or the split doesn't add up |
| `sql/09_headline_numbers.sql` | Writes the totals quoted here, so they can be looked up |
| `sql/10_report_data.sql` | Writes the data for the report page |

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

### Can anyone rebuild it?

Yes. Nothing depends on my computer. **No approval or account is needed.** The county's file is already in `data/`, so a download of this repository is enough. It's a public government file, and it has no names in it.

GitHub also rebuilds the project on a clean machine after every change, with PostgreSQL 14, 16 and 18, and fails if any result comes out different. The badge at the top shows the latest run.

## Data and limits

- Source: Montgomery County's yearly employee salary file for 2016. The county publishes these as open data ([the newer years are on data.gov](https://catalog.data.gov/dataset/employee-salaries-2024)). I used the copy in [skrub-data-files](https://github.com/skrub-data/skrub-data-files), which has no names in it.
- It's one snapshot, so it only shows people who were still there. The low 2009 to 2011 numbers could mean less hiring, more people leaving, or both.
- There are no ages, so 20+ years of service stands in for being near retirement.
- The closest pay comparison covers 1,385 of the 3,061 full-time women, because it needs at least three women and three men with the same title and similar service. It doesn't account for grade, education or performance, so it isn't proof of unequal pay or of equal pay.
- 17 people have no gender recorded. They're left out of the pay gap only.

## Can this be reused?

**Yes for learning, with the notice below. Not for decisions about real people.**

- The county makes this data public under its [terms of use](https://data.montgomerycountymd.gov/terms-of-use). They ask anyone who uses the data to show a disclaimer and not to suggest that the county is involved. They don't name an open license, so check them before you republish the file or use it commercially.
- The results describe one county at the end of 2016. They can't be applied to other employers or to today, and they don't show whether anyone was treated unfairly.

The county's disclaimer, in its own words:

> The data made available here has been modified for use from its original source, which is Montgomery County, Maryland ("the County"). THE COUNTY MAKES NO REPRESENTATIONS OR WARRANTIES AS TO THE COMPLETENESS, ACCURACY, OR TIMELINESS OF ANY DATA. THE COUNTY EXPRESSLY DISCLAIMS ALL WARRANTIES, WHETHER EXPRESS OR IMPLIED, INCLUDING ANY IMPLIED WARRANTIES OF MERCHANTABILITY OR FITNESS FOR A PARTICULAR PURPOSE. THE COUNTY MAKES NO REPRESENTATION OR WARRANTY AS TO THE WEBISTE OR APPLICATION USING DATA DRAWN FROM DATA.MONTGOMERYCOUNTYMD.GOV OR FOR THE USEFULNESS OR INTEGRITY OF THE WEB SITE OR APPLICATION. The data is subject to change and possible deletion, temporarily or permanently. It is understood that the information contained in the web feed is being used at one's own risk.

This project isn't connected to or endorsed by the county.

## Credit

If you use this code or refer to it, you need to credit me and link to this repository:

> Shivya Kalra (7shivya7). *Who works for the county?* 2026. https://github.com/7shivya7/county-workforce-sql

This covers what's in this repository: the SQL, the report and the write-up. The county's data stays under the county's own terms, described above.
