# Height and annual earnings in the United States
**WE CHECKED ANYWAY. · Empirical note 001 · 23 December 2026**

## Finding
Across 4,723 people with positive wage earnings, those 5 cm taller earned an estimated **3.86% more** when comparing people of the same recorded sex and birth year. The 95% confidence interval runs from 2.06% to 5.69%. The unadjusted estimate was 7.93%. Adding sex alone reduced it to 3.86%, with little further change from birth year.

The association is small relative to the differences between individuals. Height alone accounts for 3.07% of the sample variation in log earnings. It gives little guidance about one person's paycheck.

## Why make several comparisons?
The [2023 systematic review by Thompson, Portrait and Schoonmade](https://doi.org/10.1016/j.ehb.2023.101273) describes variation in the height premium across settings. [Case and Paxson](https://www.nber.org/papers/w12466) examine the role of cognitive skills. We use these questions to guide a descriptive analysis of one US cohort. Neither a biological mechanism nor employer discrimination can be identified here.

## Who is in the study?
The [US Bureau of Labor Statistics NLSY97](https://www.bls.gov/nls/nlsy97.htm) began with respondents born in 1980–84. We used the [1997–2023 public release](https://www.nlsinfo.org/content/access-data-investigator/accessing-data-cohorts) and its accompanying codebook. Of 8,984 original participants, 5,159 reported positive 2022 earnings. Of these, 4,726 supplied usable 2011 height components. Our primary screen retained heights from 48 to 84 inches inclusive, leaving 2,378 men and 2,345 women. Three taller reports were retained in a sensitivity check.

Annual earnings (U7150400) cover gross wages, salaries, commissions and tips from all jobs. The outcome excludes separate self-employment income. Height (T7635600 and T7635700) is self-reported in feet and inches. Negative survey codes are excluded. We treat education code 95 as ungraded. The ASVAB math/verbal percentile is age-adjusted and divided by 1,000 to restore the codebook scale. [Variable map](results/00_dictionary.csv)

Median earnings were $58,000 and mean earnings were $74,064. The raw Pearson correlation of height with dollar earnings was 0.159 overall, 0.054 among men and 0.062 among women. These correlations use dollars, whereas the main regressions use logs.

## Estimation
We regress natural log earnings on (height in centimetres − 170) / 5, a sex indicator and birth-year indicators. The coefficient b on scaled height gives 100 × (exp(b) − 1) percent difference in fitted geometric means. We transform both endpoints of the two-sided 95% interval the same way. Main estimates use unweighted OLS with HC3 heteroskedasticity-robust standard errors. The intervals condition on the observed sample and do not capture every source of survey uncertainty.

## What changes when we compare the same people?
The following regressions all use the 3,872 people with numeric education and test scores. Keeping everyone fixed prevents changes in sample composition from driving the progression.

| Cumulative controls | Difference per 5 cm | 95% interval | p |
|---|---:|---:|---:|
| None | 8.49% | 7.02 to 9.99% | <0.001 |
| Sex and birth year | 3.63% | 1.63 to 5.66% | <0.001 |
| Add highest grade completed | 2.10% | 0.29 to 3.95% | 0.0225 |
| Add ASVAB percentile | 1.26% | −0.53 to 3.07% | 0.1681 |

[Exact estimates](results/08_fixed_sample.csv). The last interval includes zero and modest positive differences. We cannot conclude that the association vanishes or that scores explain it causally. These p-values test individual coefficients rather than changes between models.

Education was measured in the 2023 round, potentially after the earnings period. Among 4,479 people with the earlier 2021-round grade, adding that measure reduced the estimate from 3.99% to 2.25%. Education and test scores may reflect childhood conditions or pathways connecting early development to later earnings.

## How stable is the finding?
[Robustness estimates](results/04_checks.csv) use the primary controls unless indicated.

| Check | n | Difference per 5 cm |
|---|---:|---:|
| Include three unusual heights | 4,726 | 3.69% |
| Median of at least two 2009–11 height reports | 4,669 | 4.24% |
| Exclude earnings outside the 1st–99th percentiles | 4,691 | 3.43% |
| Round 21 weights and paired survey clusters | 4,723 | 4.22% |

Round 21 weights with paired PSU score totals within strata address the survey design approximately. They cannot fully correct for missing earlier height reports. Among 3,636 people with positive civilian hours no greater than 168 in all 53 weekly fields, adding log mean weekly hours changed the estimate from 3.11% to 2.96%. This restricted group excludes many workers. Job 01 hourly pay showed a 1.82% association in 4,581 cases. That pay measure can refer to a different date and only one job.

## Exploratory questions
The fitted slopes were 3.61% for men and 4.16% for women. Their difference was imprecise (interaction p = 0.765). The quadratic term gave limited evidence of curvature (p = 0.134).

A continuous piecewise model with a bend at each sex's mean height estimated 7.12% below and 0.83% above the mean per 5 cm. The difference gave p = 0.0488. Moving the bend one inch lower or higher gave p = 0.0165 and 0.1086. On the fixed sample the original bend gave p = 0.157 before adding education or test scores and p = 0.433 after both. These post hoc checks treat the estimated means as fixed and make no adjustment for multiple testing. The evidence is too fragile to claim a threshold or a penalty for being short. [Checks](results/09_thresholds.csv)

## Scope
Selection into paid work, survey attrition, missing scores, self-report error, possible earnings top-coding and unmeasured background limit interpretation. These results concern positive earners from one cohort in one year. They do not measure the effect of becoming taller and cannot support worldwide conclusions.
