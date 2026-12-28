# Generate Descriptive Statistics for a Sample

This function generates descriptive statistics for a sample of reports
(cases), optionally compared with a reference group (non-cases), and can
save the results to an Excel file.

## Usage

``` r
descriptive(
  pids_cases,
  RG = NULL,
  drug = NULL,
  save_in_excel = !missing(file_name),
  file_name = "Descriptives.xlsx",
  vars = c("sex", "Submission", "Reporter", "age_range", "Outcome", "country",
    "continent", "age_in_years", "wt_in_kgs", "Reactions", "Indications", "Substances",
    "num_Substances", "year", "role_cod", "time_to_onset"),
  list_pids = list(),
  method = "independence_test",
  outcome = c("each", "most_severe"),
  demo_data = Demo,
  drug_data = Drug,
  reac_data = Reac,
  indi_data = Indi,
  outc_data = Outc,
  ther_data = Ther,
  temp_demo,
  temp_drug,
  temp_reac,
  temp_indi,
  temp_outc,
  temp_ther
)
```

## Arguments

- pids_cases:

  A vector of primary IDs for cases.

- RG:

  A vector of primary IDs: reference group. Default is NULL.

- drug:

  A vector of drug names. Default is NULL.

- save_in_excel:

  Whether to also save the results in an Excel file, `file_name`.
  Defaults to `TRUE` only if `file_name` is supplied.

- file_name:

  The name of the Excel file to save the results. Default is
  "Descriptives.xlsx". It only works if save_in_excel is TRUE.

- vars:

  A character vector of variable names to include in the analysis.
  Besides the default ones, it can include other columns of `demo_data`,
  including ones created by the user.

- list_pids:

  A named list of vectors with primary IDs for custom groups whose
  distribution should be described, with or without a reference group.
  The names are the labels of the groups. Default is an empty list.

- method:

  What the cases are compared with, if `RG` is given:
  `"independence_test"` (default) compares them with the reports in `RG`
  that are not cases; `"goodness_of_fit"` compares them with the reports
  in `RG` and the cases taken together. The tests are the same: see the
  section "Tests".

- outcome:

  How to describe the seriousness outcomes, when `"Outcome"` is in
  `vars`:

  - `"each"` (default): one row per outcome (Death, Life threatening,
    Disability, Required intervention, Hospitalization, Congenital
    anomaly, Other serious). A report with several outcomes counts in
    each of them, so the percentages do not add up to 100%.

  - `"most_severe"`: one row per report, with its most severe outcome,
    in the order listed above.

  See the section "Outcomes" for the denominator.

- demo_data:

  Demo dataset. Defaults to Demo. Can be set to sample_Demo for testing

- drug_data:

  Drug dataset. Can be set to sample_Drug for testing

- reac_data:

  Reac dataset. Can be set to sample_Reac for testing

- indi_data:

  Indi dataset. Can be set to sample_Indi for testing

- outc_data:

  Outc dataset. Can be set to sample_Outc for testing

- ther_data:

  Ther dataset. Can be set to sample_Ther for testing

- temp_demo, temp_drug, temp_reac, temp_indi, temp_outc, temp_ther:

  Deprecated: use the arguments ending in `_data`, e.g. `demo_data`.

## Value

The descriptive statistics as a table (a tibble), with counts and
percentages for cases and, if `RG` is given, for non-cases with
p-values. If `save_in_excel = TRUE`, the table is also saved to
`file_name`.

## Outcomes

A FAERS report records seriousness outcomes only when the reporter
provides them. A report without any recorded outcome is **not** known to
be non-serious: the information is simply missing, and nothing can be
said about the seriousness of that report. For this reason, the
percentages of the outcomes use as denominator only the reports with at
least one recorded outcome. The others are given in the rows "Unknown".

## Reporters

If `demo_data` has several rows per report, one for each reporter (e.g.
in VigiBase), each type of reporter counts once per report. The
percentages of `Reporter`, given at the end of the table, are out of the
reports with a known reporter, so they can add up to more than 100%. Its
p-value compares the reporters. The other variables count each report
once, from its first row.

## Tests

If `RG` is given, categorical variables are compared with Fisher's exact
test
([`stats::fisher.test()`](https://rdrr.io/r/stats/fisher.test.html)) and
continuous variables with the Wilcoxon rank-sum test
([`stats::wilcox.test()`](https://rdrr.io/r/stats/wilcox.test.html)).
P-values are corrected for multiple testing with Holm's method. Reports
in both `pids_cases` and `RG` are counted only as cases, unless
`method = "goodness_of_fit"`.

For variables with more than two categories, the p-value of Fisher's
test comes from random simulations, so it changes slightly at each run.
Use [`set.seed()`](https://rdrr.io/r/base/Random.html) before the
function to always obtain the same values.

## Examples

``` r
pids_cases <- unique(sample_Demo[sex == "M"]$primaryid)
RG <- unique(sample_Demo[sex == "F"]$primaryid)

# Generate descriptive statistics for cases
descriptive(
  pids_cases = pids_cases,
  demo_data = sample_Demo, drug_data = sample_Drug,
  reac_data = sample_Reac, indi_data = sample_Indi,
  outc_data = sample_Outc, ther_data = sample_Ther
)
#> A report can have several outcomes: each percentage is out of the reports with at least one outcome, and together they can exceed 100%.
#> Warning: Variables role_cod and time_to_onset not considered. If you want to include them please provide the drug investigated
#> # A tibble: 118 × 3
#>    `**Characteristic**` N_cases `%_cases`
#>    <chr>                <chr>   <chr>    
#>  1 N                    355     ""       
#>  2 sex                  NA       NA      
#>  3 Male                 355     "100.00" 
#>  4 Submission           NA       NA      
#>  5 Direct               24      "6.76"   
#>  6 Expedited            181     "50.99"  
#>  7 Periodic             150     "42.25"  
#>  8 age_range            NA       NA      
#>  9 Neonate (<28d)       0       "0.00"   
#> 10 Infant (28d-23m)     2       "0.95"   
#> # ℹ 108 more rows

# Generate descriptive statistics for cases and non-cases,
# describing only the most severe outcome of each report
descriptive(
  pids_cases = pids_cases, RG = RG, outcome = "most_severe",
  demo_data = sample_Demo, drug_data = sample_Drug,
  reac_data = sample_Reac, indi_data = sample_Indi,
  outc_data = sample_Outc, ther_data = sample_Ther
)
#> Warning: Variables role_cod and time_to_onset not considered. If you want to include them please provide the drug investigated
#> # A tibble: 131 × 7
#>    `**Characteristic**` N_cases `%_cases` N_controls `%_controls` `**p-value**`
#>    <chr>                <chr>   <chr>     <chr>      <chr>        <chr>        
#>  1 N                    355     ""        538        ""           ""           
#>  2 __sex__              NA       NA       NA          NA          "<0.001"     
#>  3 Female               0       "0.00"    538        "100.00"      NA          
#>  4 Male                 355     "100.00"  0          "0.00"        NA          
#>  5 __Submission__       NA       NA       NA          NA          "0.251"      
#>  6 Direct               24      "6.76"    39         "7.25"        NA          
#>  7 Expedited            181     "50.99"   244        "45.35"       NA          
#>  8 Periodic             150     "42.25"   255        "47.40"       NA          
#>  9 __age_range__        NA       NA       NA          NA          "0.031"      
#> 10 Neonate (<28d)       0       "0.00"    1          "0.28"        NA          
#> # ℹ 121 more rows
#> # ℹ 1 more variable: `**q-value**` <chr>
```
