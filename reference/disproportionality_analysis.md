# Perform Disproportionality Analysis

performs disproportionality analysis and returns the results, which can
be plotted using
[`render_forest()`](https://pvverse.github.io/DiAna/reference/render_forest.md).
Look at the DiAna website for extensive tutorials to practically use the
function ([Disproportionality
Analysis](https://pvverse.github.io/DiAna/articles/Disproportionality_Analysis.html))
and to design and run disproportionality analysis based on expected
biases ([Causal
Inference](https://pvverse.github.io/DiAna/articles/Causal_inference.html)).
Contrary to
[`disproportionality_comparison()`](https://pvverse.github.io/DiAna/reference/disproportionality_comparison.md),
it calculates the association based on the Drug and Reac database, and
not based on number of reports. See
[`disproportionality_trend()`](https://pvverse.github.io/DiAna/reference/disproportionality_trend.md)
for investigating how disproportionality changed through time.

## Usage

``` r
disproportionality_analysis(
  drug_selected,
  reac_selected,
  drug_data = Drug,
  reac_data = Reac,
  meddra_level = "pt",
  drug_level = "substance",
  restriction = "none",
  minimum_cases = 3,
  frequentist_threshold = 1,
  log2_threshold = 0,
  multiple_comparison = TRUE,
  store_pids = FALSE,
  save_in_excel = FALSE,
  file_name = "disproportionality_results",
  ror_method = "woolf",
  demo_data = Demo,
  drug_role = c("PS", "SS", "I"),
  temp_drug,
  temp_reac,
  temp_demo
)
```

## Arguments

- drug_selected:

  A list of drugs for analysis. Can be a list of lists (to collapse
  terms together).

- reac_selected:

  A list of adverse events for analysis. Can be a list of lists (to
  collapse terms together).

- drug_data:

  Drug dataset. Can be set to sample_Drug for testing

- reac_data:

  Reac dataset. Can be set to sample_Reac for testing

- meddra_level:

  The desired MedDRA level for analysis (default is "pt").

- drug_level:

  The desired drug level for analysis (default is "substance").

- restriction:

  Primary IDs to consider for analysis (default is "none", which
  includes the entire population). If set to
  Demo\[!RB_duplicates_only_susp\]\$primaryid, for example, allows to
  exclude probable duplicates according to one of the deduplication
  algorithms (rule-based, less reliable than probabilistic models: see
  [sample_Demo](https://pvverse.github.io/DiAna/reference/sample_Demo.md)).
  An empty vector (e.g. from a filter that matched no reports) gives an
  error.

- minimum_cases:

  Threshold of minimum cases for identifying a signal (default is 3).

- frequentist_threshold:

  Threshold for defining the significance of the lower limit of the
  Reporting Odds Ratio (default is 1).

- log2_threshold:

  Threshold for defining the significance of the lower limit of the
  Information Component (default is 0).

- multiple_comparison:

  Logical specifying whether to perform Bonferroni correction for
  multiple testing on the ROR. Default to TRUE. Particularly important
  when running the disproportionality on many combinations.

- store_pids:

  Logical specifying whether to store primaryids recording the drug and
  primaryids recording the event as lists. Default to FALSE.

- save_in_excel:

  Whether to also save the results in an Excel file, `file_name`.
  Default `FALSE`.

- file_name:

  Name of the Excel file, used if `save_in_excel = TRUE`. The extension
  `.xlsx` is added if missing. The lists of primaryids
  (`store_pids = TRUE`) are not saved.

- ror_method:

  How the reporting odds ratio is calculated: "woolf" (default) or
  "fisher", more precise with few cases but slower. See the section
  below.

- demo_data:

  Demo dataset. Its reports, within `restriction`, make up the total.
  Defaults to `Demo`. Can be set to `sample_Demo` for testing.

- drug_role:

  Roles of the drugs to consider: primary suspect ("PS"), secondary
  suspect ("SS"), interacting ("I") and concomitant ("C"). Default to
  `c("PS", "SS", "I")`. Reports with the drug in another role still
  count in the total, as reports without the drug.

- temp_drug, temp_reac, temp_demo:

  Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.

## Value

A data.table containing disproportionality analysis results, one row per
drug-event pair, in the order given in `drug_selected` and
`reac_selected` (drugs within events). `Bonferroni` is `TRUE` if the ROR
is still significant after the correction for multiple testing
(`ROR_lower` above 1 and `p_value_bonferroni` below 0.05).

## Reporting odds ratio (ROR)

By default (`ror_method = "woolf"`) the ROR is `(a * d) / (b * c)`, with
Woolf's log-normal 95% confidence interval, as in many studies and
tools. It is calculated by
[`pvda::ror()`](https://rdrr.io/pkg/pvda/man/ror.html). If one of the
four cells is empty (e.g. no other reports of the event) the interval
cannot be calculated: the limits are `NA`, "not estimable" in the
labels, and the combination is not a signal.

With `ror_method = "fisher"` it is the conditional maximum-likelihood
estimate of Fisher's exact test
([`stats::fisher.test()`](https://rdrr.io/r/stats/fisher.test.html)),
with its exact 95% confidence interval. This is more precise with few
cases, and gives limits also when a cell is empty, but it is slower: up
to about half a second per combination for drugs and events with a
million reports.

The point estimates are nearly identical, but with few cases the exact
interval is wider, and the two can disagree on whether the lower limit
exceeds 1. For example, with 5 cases, 40 reports of the drug, 340 of the
event and 10,000 in total, the lower limit is 1.60 with Woolf's formula
and 1.25 with Fisher's.

Consider `ror_method = "fisher"` in two situations:

- with few cases, where Woolf's interval is too sensitive: it can give
  signals due to chance more often than expected;

- when every report of the event also records the drug, or every report
  of the drug also records the event: Woolf's method has no limits, and
  misses even a strong association.

The p-value used for the Bonferroni correction comes from the same
method as the interval. Estimates and limits are returned, and compared
with the thresholds, in full precision; only the labels are rounded, to
two decimals.

## Information component (IC)

The IC and its 95% credibility interval, from the exact quantiles of the
gamma distribution, are calculated by
[`pvda::ic()`](https://rdrr.io/pkg/pvda/man/ic.html).

## See also

Other disproportionality functions:
[`disproportionality_comparison()`](https://pvverse.github.io/DiAna/reference/disproportionality_comparison.md),
[`disproportionality_trend()`](https://pvverse.github.io/DiAna/reference/disproportionality_trend.md)

## Examples

``` r
disproportionality_analysis(
  drug_selected = "paracetamol",
  reac_selected = "overdose",
  drug_data = sample_Drug,
  reac_data = sample_Reac, demo_data = sample_Demo
)
#>      substance    event   D_E  D_nE     D  nD_E     E nD_nE ROR_median
#>         <fctr>    <ord> <num> <num> <num> <num> <num> <num>      <num>
#> 1: paracetamol overdose     5     9    14    10    15   976   54.22222
#>    ROR_lower ROR_upper IC_median IC_lower IC_upper                label_ROR
#>        <num>     <num>     <num>    <num>    <num>                   <char>
#> 1:  15.40723  190.8227  2.953541 1.426075 3.948288 54.22 (15.41-190.82) [5]
#>                label_IC p_value_bonferroni Bonferroni ROR_signal IC_signal
#>                  <char>              <num>     <lgcl>      <ord>     <ord>
#> 1: 2.95 (1.43-3.95) [5]       4.972145e-10       TRUE        SDR       SDR
```
