# Disproportionality Time Trend for a Drug-Event Combination

This function calculates the disproportionality time trend for a given
drug-event combination. Check
[`disproportionality_analysis()`](https://pvverse.github.io/DiAna/reference/disproportionality_analysis.md)
for more options to address biases. Its results can be visualized using
[`plot_disproportionality_trend()`](https://pvverse.github.io/DiAna/reference/plot_disproportionality_trend.md).

## Usage

``` r
disproportionality_trend(
  drug_selected,
  reac_selected,
  drug_data = Drug,
  reac_data = Reac,
  demo_data = Demo,
  demo_supp_data = Demo_supp[, .(primaryid, quarter)],
  meddra_level = "pt",
  drug_level = "substance",
  restriction = "none",
  time_granularity = "year",
  cumulative = TRUE,
  min_2004 = TRUE,
  minimum_cases = 3,
  ror_method = "woolf",
  drug_role = c("PS", "SS", "I"),
  temp_drug,
  temp_reac,
  temp_demo,
  temp_demo_supp
)
```

## Arguments

- drug_selected:

  Drug selected

- reac_selected:

  Event selected

- drug_data:

  Drug dataset. Can be set to sample_Drug for testing

- reac_data:

  Reac dataset. Can be set to sample_Reac for testing

- demo_data:

  Demo dataset. Its reports, within `restriction`, make up the total.
  Defaults to `Demo`. Can be set to `sample_Demo` for testing. It also
  gives the period, except for quarters.

- demo_supp_data:

  Data frame containing supplementary demographic data, and in
  particular the quarter. Defaults to
  `Demo_supp\[, .(primaryid, quarter)\]`.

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

- time_granularity:

  Character string specifying the time granularity. Options are "year",
  "quarter", or "month". Defaults to "year".

- cumulative:

  Logical indicating whether to calculate cumulative values. Defaults to
  `TRUE`.

- min_2004:

  Logical indicating whether to start the analysis only from 2004, year
  of the FDA AERS first implementation. Defaults to `TRUE`.

- minimum_cases:

  Minimum number of cases for a period to count in the Bonferroni
  correction (default is 3): the p-values are multiplied by the number
  of periods with at least this many cases, or left as they are if there
  are none.

- ror_method:

  How the reporting odds ratio is calculated: "woolf" (default) or
  "fisher", more precise with few cases but slower. See the section
  below.

- drug_role:

  Roles of the drugs to consider: primary suspect ("PS"), secondary
  suspect ("SS"), interacting ("I") and concomitant ("C"). Default to
  `c("PS", "SS", "I")`. Reports with the drug in another role still
  count in the total, as reports without the drug.

- temp_drug, temp_reac, temp_demo, temp_demo_supp:

  Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.

## Value

A data frame containing the disproportionality results over time,
including:

- period:

  Time period. Default is 'year'. Other values are 'quarter' and
  'month'. When using 'quarter' Demo_supp is required

- TOT:

  Total number of reports

- D_E:

  Number of reports with both drug and event

- D_nE:

  Number of reports with the drug but not the event

- D:

  Total number of reports with the drug

- nD_E:

  Number of reports with the event but not the drug

- E:

  Total number of reports with the event

- nD_nE:

  Number of reports with neither the drug nor the event

- ROR_median:

  Reporting odds ratio (ROR) median

- ROR_lower:

  ROR lower bound (2.5%)

- ROR_upper:

  ROR upper bound (97.5%)

- p_value:

  p-value of the ROR, from the method chosen in `ror_method`

- p_value_bonferroni:

  p-value after the Bonferroni correction

- Bonferroni:

  Logical: is the ROR still significant after the Bonferroni correction,
  i.e. ROR_lower above 1 and p_value_bonferroni below 0.05?

- IC_median:

  Information component (IC) median

- IC_lower:

  IC lower bound

- IC_upper:

  IC upper bound

- label_ROR:

  Formatted ROR label

- label_IC:

  Formatted IC label

## Details

The function processes the provided data to calculate the reporting odds
ratio (ROR) and the information component (IC) for the specified
drug-event combination over time.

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
[`disproportionality_analysis()`](https://pvverse.github.io/DiAna/reference/disproportionality_analysis.md),
[`disproportionality_comparison()`](https://pvverse.github.io/DiAna/reference/disproportionality_comparison.md)

## Examples

``` r
drug_selected <- "paracetamol"
reac_selected <- "overdose"
result <- disproportionality_trend(drug_selected, reac_selected,
  drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo,
  demo_supp_data = sample_Demo_supp[, .(primaryid, quarter)]
)
```
