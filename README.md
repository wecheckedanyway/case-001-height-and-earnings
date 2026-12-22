# Do taller people earn more?
**WE CHECKED ANYWAY. · Case 001 · US NLSY97 · December 2026**

Among 4,723 earners, a 5 cm height difference corresponded to **3.86% higher annual earnings** after accounting for sex and birth year (95% interval 2.06–5.69%). The result describes an association. A separate comparison holds the sample fixed while adding education and test scores.

[Research report](REPORT.md) · [Evidence guide](EVIDENCE.md) · [Figures](results/07_figures.pdf) · [Fixed sample](results/08_fixed_sample.csv)

## Reproduce the analysis
1. Download the [NLSY97 1997–2023 archive](https://nlsinfo.org/cohort-data/nlsy97_all_1997-2023.zip) from the [official release page](https://www.nlsinfo.org/content/access-data-investigator/accessing-data-cohorts). Save it outside this repository in a writable folder. Keep it zipped.
2. Open analysis.R in RStudio and click **Source**. Choose the original survey ZIP. Base R with its bundled packages is sufficient. Tested with R 4.5.0.
3. Look beside the ZIP for Case001_results. The first run streams all 8,984 rows. Subsequent runs reuse PRIVATE_extract.rds. Delete that local cache to rebuild from scratch.
4. Check 01_sample.csv for 4,723 primary and 3,872 fixed-sample observations. The script checks selected results automatically. Compare 03_models.csv and 08_fixed_sample.csv with the committed tables.

For unattended runs set CASE001_ZIP to the absolute archive path before running Rscript analysis.R. A later source release may differ. The exact archive used here has SHA-256
`8c513e4804e5b07fce0e6b913258747dcf8707c73bb9ae54cce88dbff6d23c28`.

## Files
The results directory contains a column map (00), selection counts (01), descriptive statistics (02), regressions (03), checks (04), slope changes (05), coefficient tables (06), figures (07), fixed-sample models (08) and threshold checks (09). Figure 1 uses the available samples in table 03. Table 08 is the preferred source for comparisons across all four specifications.

Only aggregate outputs and code belong here. Keep the survey archive, cache and local session files private. No individual records are distributed. The analysis is independent of the survey producer.
