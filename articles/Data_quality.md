# Data quality

This page shows how complete and consistent the DiAna data are, quarter
by quarter, in release **26Q3**. Use it to choose the study period, to
decide which variables you can rely on, and to tell a real change from a
change in the data. How the data are built is explained in [Where the
DiAna data comes
from](https://pvverse.github.io/DiAna/articles/DiAna_data.md).

Reports in the release**20,967,003**

Quarters**04Q1 to 26Q3**

Known issues**4**

## Known issues

Problems we have looked into, with what to do about them.

| Quarters | Issue | Origin | Advice |
|:---|:---|:---|:---|
| From 25Q3 | **EU countries are no longer named.** The FDA files write EU for the 27 EU countries, Norway and Iceland. The cleaning currently turns EU into a missing value. | FDA files and cleaning | Do not read the end of reports from France, Germany and the others as a real drop. For trends across 25Q3, use wider regions. |
| 25Q3 to 26Q2 | **Reporter occupation is often missing.** Present in 92% of the released reports of 25Q2, in 28% of those of 26Q2, and again in 99% of those of 26Q3. | FDA files | Avoid comparing reporter types across these quarters. Missing does not mean non-health professional. |
| From 26Q2 | **Less information on route, dose form and start date.** From 26Q1 to 26Q2, route falls from 46% to 31% of the drug rows, dose form from 32% to 18%, and therapy start date from 42% to 32% of the reports. | FDA files | Check how many of your cases have these values before an analysis by route or time to onset. |
| 13Q1 to 16Q1 | **Reporter country is missing more often in the first quarter.** In 13Q1, 14Q1, 15Q1 and 16Q1 it is missing in 16% to 25% of the released reports. Most of them, and about half in 15Q1, come from one company, which sent many reports without a country in those quarters. | FDA files | Take the sender into account when comparing countries between these quarters. |

## Completeness

Each row is a variable and each column a quarter. Click a row to compare
the FDA files with the DiAna release below. Where the two lines
separate, the difference comes from the cleaning or from the reports it
removes.

0% 100% not in the data

Variable

Values such as “unknown” count as missing. A value that is present is
not necessarily correct.

**Slow changes.** Average of the last four quarters, compared with the
same quarters 5 and 10 years earlier and with the first year of the
variable. Differences of 10 points or more are in bold.

| Variable            |   Now | 5 years earlier | 10 years earlier | First year (from) |
|:--------------------|------:|----------------:|-----------------:|------------------:|
| Sex                 | 81.0% |           86.8% |            90.1% |  **92.9%** (04Q1) |
| Age                 | 62.2% |           53.0% |            58.0% |  **72.6%** (04Q1) |
| Weight              | 17.1% |           16.0% |            20.2% |  **34.2%** (04Q1) |
| Event date          | 42.8% |           46.8% |            52.3% |  **67.9%** (04Q1) |
| Reporter country    | 88.2% |           93.8% |            89.5% |  **99.1%** (05Q3) |
| Occurrence country  | 79.6% |       **99.9%** |        **95.9%** |      87.4% (12Q4) |
| Reporter occupation | 68.7% |       **98.0%** |        **96.2%** |      75.1% (04Q1) |
| Outcome             | 54.0% |       **64.0%** |            49.5% |  **69.9%** (04Q1) |
| Indication          | 73.6% |           72.3% |            74.4% |      75.6% (04Q1) |
| Report source       |  2.9% |            3.7% |             2.4% |  **66.9%** (04Q1) |
| Therapy start date  | 37.0% |       **55.7%** |        **55.9%** |  **61.7%** (04Q1) |
| Time to onset       | 20.1% |           17.2% |            22.8% |  **50.5%** (04Q1) |
| Route               | 39.4% |       **56.9%** |        **53.9%** |      32.6% (04Q1) |
| Dose form           | 26.1% |       **44.9%** |        **39.8%** |      29.8% (12Q4) |
| Dose amount         | 39.5% |           37.6% |            41.2% |      43.3% (12Q4) |
| Dose frequency      | 22.0% |           24.8% |            28.0% |      29.8% (12Q4) |
| Dechallenge         | 20.8% |           16.9% |         **3.7%** |      21.1% (04Q1) |
| Rechallenge         |  0.9% |            1.1% |             3.5% |  **19.0%** (04Q1) |

## Reports

Older quarters shrink with every release, because newer versions of a
case replace the earlier ones.

| Why reports were removed                 |   Reports | Share of those received |
|:-----------------------------------------|----------:|------------------------:|
| Nullified by the FDA or the manufacturer |    71,110 |                    0.3% |
| Repeated primaryid                       |     5,400 |                    0.0% |
| Earlier version of the same case         | 4,156,524 |                   16.5% |
| Same manufacturer report number          |     4,991 |                    0.0% |
| No valid drug or no valid event          |    28,801 |                    0.1% |

## Drug names

Share of the drug records whose name is not yet in the DiAna dictionary.
They keep the reported name, with “drug translation not found” as
substance. Recent quarters have more, because new names still have to be
reviewed.

## Automatic checks

These are found by comparing each quarter with the previous one, and
have not all been investigated. A change in completeness is listed when
it is at least 5 points and at least 3 times the usual change of that
variable, which is the median over the previous 12 quarters.

**Unusual changes in completeness, last two years**

| Quarter | Variable | Previous quarter | This quarter | Usual change | Where it arises |
|:---|:---|---:|---:|---:|:---|
| 26Q3 | Reporter occupation | 28.2% | 98.8% | 1.5 points | FDA files |
| 26Q2 | Dose form | 32.0% | 18.2% | 1.6 points | FDA files |
| 26Q2 | Reporter occupation | 66.0% | 28.2% | 0.6 points | FDA files |
| 26Q2 | Route | 45.7% | 31.3% | 1.3 points | FDA files |
| 26Q2 | Therapy start date | 41.6% | 32.0% | 1.2 points | FDA files |
| 26Q1 | Dose form | 37.9% | 32.0% | 1.6 points | FDA files |
| 26Q1 | Reporter occupation | 80.3% | 66.0% | 0.3 points | FDA files |
| 25Q3 | Occurrence country | 94.7% | 84.9% | 1.5 points | Cleaning |
| 25Q3 | Reporter occupation | 92.3% | 82.5% | 0.2 points | FDA files |
| 25Q3 | Reporter country | 99.8% | 88.9% | 0.0 points | Cleaning |

Earlier quarters (86 changes)

| Quarter | Variable | Previous quarter | This quarter | Usual change | Where it arises |
|:---|:---|---:|---:|---:|:---|
| 23Q3 | Occurrence country | 87.5% | 82.0% | 1.2 points | FDA files |
| 23Q3 | Therapy start date | 49.8% | 44.6% | 1.0 points | FDA files |
| 22Q4 | Therapy start date | 57.4% | 48.4% | 2.0 points | FDA files |
| 22Q2 | Age | 53.2% | 63.1% | 1.8 points | FDA files |
| 22Q2 | Dose form | 47.0% | 39.3% | 2.2 points | FDA files |
| 21Q4 | Age | 59.5% | 53.3% | 1.8 points | FDA files |
| 21Q4 | Event date | 55.5% | 46.7% | 2.7 points | FDA files |
| 21Q4 | Indication | 77.1% | 71.6% | 1.5 points | FDA files |
| 21Q4 | Occurrence country | 99.9% | 92.8% | 0.0 points | FDA files |
| 21Q4 | Time to onset | 15.4% | 25.5% | 1.0 points | Not in the FDA files (computed) |
| 21Q4 | Therapy start date | 63.3% | 55.0% | 1.5 points | FDA files |
| 21Q3 | Age | 48.2% | 59.5% | 1.8 points | FDA files |
| 21Q3 | Event date | 39.7% | 55.5% | 2.7 points | FDA files |
| 21Q3 | Indication | 70.2% | 77.1% | 1.5 points | FDA files |
| 21Q3 | Reporter country | 91.0% | 96.5% | 0.4 points | FDA files |
| 21Q3 | Therapy start date | 52.6% | 63.3% | 1.5 points | FDA files |
| 21Q1 | Reporter country | 96.5% | 91.4% | 0.3 points | FDA files |
| 21Q1 | Sex | 82.8% | 88.6% | 1.7 points | FDA files |
| 20Q3 | Dose form | 40.4% | 34.2% | 1.5 points | FDA files |
| 20Q3 | Outcome | 52.8% | 63.6% | 1.9 points | FDA files |
| 20Q3 | Sex | 87.6% | 81.2% | 1.1 points | FDA files |
| 20Q1 | Dose form | 33.6% | 39.2% | 1.3 points | FDA files |
| 19Q4 | Dose amount | 46.7% | 39.2% | 1.8 points | FDA files |
| 19Q4 | Dose form | 40.8% | 33.6% | 1.2 points | FDA files |
| 19Q4 | Outcome | 52.0% | 58.5% | 1.7 points | FDA files |
| 19Q4 | Route | 56.1% | 50.3% | 1.5 points | FDA files |
| 18Q3 | Dechallenge | 32.7% | 24.6% | 1.8 points | FDA files |
| 18Q3 | Dose amount | 34.7% | 44.6% | 0.8 points | FDA files |
| 18Q3 | Dose frequency | 21.8% | 27.8% | 1.8 points | FDA files |
| 18Q3 | Sex | 84.7% | 90.1% | 1.4 points | FDA files |
| 18Q3 | Therapy start date | 47.7% | 53.6% | 1.6 points | FDA files |
| 18Q1 | Dechallenge | 26.1% | 34.6% | 1.0 points | FDA files |
| 18Q1 | Dose amount | 40.2% | 35.0% | 0.7 points | FDA files |
| 16Q4 | Dechallenge | 11.4% | 20.7% | 0.1 points | FDA files |
| 16Q3 | Dechallenge | 1.0% | 11.4% | 0.1 points | FDA files |
| 15Q4 | Event date | 46.1% | 51.6% | 1.7 points | FDA files |
| 15Q4 | Rechallenge | 77.6% | 3.8% | 1.6 points | FDA files |
| 15Q3 | Event date | 51.7% | 46.1% | 1.6 points | FDA files |
| 15Q3 | Outcome | 54.0% | 40.3% | 3.5 points | FDA files |
| 15Q3 | Weight | 23.9% | 18.5% | 1.3 points | FDA files |
| 15Q2 | Event date | 57.7% | 51.7% | 1.6 points | FDA files |
| 15Q2 | Indication | 80.0% | 74.7% | 1.3 points | FDA files |
| 15Q2 | Reporter country | 75.0% | 95.9% | 3.7 points | FDA files |
| 15Q1 | Reporter country | 93.2% | 75.0% | 2.1 points | FDA files |
| 14Q2 | Reporter country | 82.9% | 95.5% | 1.5 points | Reports removed |
| 14Q1 | Reporter country | 96.3% | 82.9% | 1.0 points | FDA files |
| 13Q2 | Dose form | 16.7% | 33.6% | 1.6 points | FDA files |
| 13Q2 | Occurrence country | 82.4% | 87.5% | 1.0 points | FDA files |
| 13Q2 | Reporter country | 83.7% | 95.6% | 0.7 points | FDA files |
| 13Q1 | Dose form | 35.7% | 16.7% | 1.6 points | FDA files |
| 13Q1 | Occurrence country | 90.7% | 82.4% | 1.0 points | FDA files |
| 13Q1 | Reporter country | 94.8% | 83.7% | 0.7 points | FDA files |
| 13Q1 | Report source | 7.0% | 16.0% | 1.8 points | FDA files |
| 12Q4 | Time to onset | 41.6% | 26.2% | 1.7 points | Not in the FDA files (computed) |
| 12Q4 | Rechallenge | 2.1% | 79.5% | 0.8 points | FDA files |
| 12Q4 | Route | 44.2% | 54.9% | 2.4 points | Cleaning |
| 12Q3 | Report source | 10.1% | 4.2% | 1.5 points | FDA files |
| 12Q2 | Route | 39.0% | 45.7% | 2.2 points | FDA files |
| 12Q2 | Therapy start date | 63.3% | 57.8% | 1.3 points | FDA files |
| 11Q1 | Age | 55.2% | 69.8% | 3.7 points | FDA files |
| 11Q1 | Sex | 75.8% | 93.2% | 1.3 points | FDA files |
| 10Q4 | Route | 35.6% | 45.6% | 2.0 points | FDA files |
| 10Q4 | Sex | 92.0% | 75.8% | 1.3 points | FDA files |
| 10Q4 | Weight | 35.7% | 23.2% | 2.7 points | FDA files |
| 10Q3 | Route | 43.7% | 35.6% | 1.8 points | FDA files |
| 09Q4 | Reporter occupation | 78.0% | 88.9% | 1.2 points | FDA files |
| 08Q4 | Age | 51.6% | 74.8% | 3.7 points | FDA files |
| 07Q4 | Age | 57.4% | 47.6% | 2.6 points | FDA files |
| 07Q4 | Event date | 62.6% | 69.8% | 2.3 points | FDA files |
| 07Q4 | Indication | 62.7% | 75.4% | 3.7 points | FDA files |
| 07Q4 | Time to onset | 46.7% | 54.7% | 2.6 points | Not in the FDA files (computed) |
| 07Q4 | Therapy start date | 57.1% | 64.4% | 2.1 points | FDA files |
| 07Q3 | Indication | 74.5% | 62.7% | 3.5 points | FDA files |
| 07Q1 | Weight | 27.4% | 36.0% | 1.7 points | FDA files |
| 06Q4 | Age | 69.0% | 61.8% | 0.8 points | FDA files |
| 06Q4 | Weight | 34.5% | 27.4% | 1.4 points | FDA files |
| 06Q3 | Weight | 41.7% | 34.5% | 1.1 points | FDA files |
| 06Q1 | Indication | 66.4% | 74.2% | 2.1 points | FDA files |
| 05Q3 | Reporter occupation | 70.3% | 78.9% | 0.5 points | FDA files |
| 05Q3 | Report source | 59.0% | 50.7% | 1.0 points | FDA files |
| 05Q2 | Report source | 48.9% | 59.0% | 1.0 points | FDA files |
| 05Q1 | Report source | 59.6% | 48.9% | 1.0 points | FDA files |
| 04Q4 | Report source | 70.1% | 59.6% | 1.0 points | FDA files |
| 04Q3 | Outcome | 76.3% | 66.3% | 3.0 points | FDA files |
| 04Q2 | Outcome | 63.0% | 76.3% | 3.0 points | FDA files |
| 04Q2 | Report source | 65.6% | 72.4% | 1.0 points | FDA files |

**Codes that suddenly become common or rare in the FDA files**

Compared by their share of the values in each quarter. The numbers are
the records with that code in the previous and in this quarter.

| Quarter | Variable | More common | Less common |
|:---|:---|:---|:---|
| 26Q3 | Reporter occupation |  | `LW` 10,747 → 3,209 |
| 20Q1 | Reporter occupation | `HP` 0 → 99,483 | `OT` 97,773 → 0 |
| 16Q3 | Dechallenge | `U` 3 → 279,227 |  |
| 15Q4 | Rechallenge |  | `D` 981,906 → 7,378 |
| 14Q3 | Sex |  | `NS` 38,090 → 0 |
| 13Q1 | Sex | `NS` 0 → 13,608 (becomes missing) |  |
| 12Q4 | Rechallenge |  | `Y` 414 → 2,806 |
| 11Q3 | Sex |  | `UNK` 2,010 → 153 |
| 11Q2 | Sex | `UNK` 24 → 2,010 (becomes missing) |  |

## How this page is made

`data-raw/cleaning/R/08_quality_summary.R` counts the values in the FDA
files, after standardization, and in the release. The counts are in
[`vignettes/articles/data_quality`](https://github.com/PVverse/DiAna/tree/main/vignettes/articles/data_quality)
and contain no report-level data. The known issues are written by hand.
To report another one, open an [issue on
GitHub](https://github.com/PVverse/DiAna/issues).
