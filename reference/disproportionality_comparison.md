# Disproportionality Analysis for Drug-Event Combinations

This function performs a disproportionality analysis for drug-event
combinations in the FAERS dataset, calculating various metrics such as
the Reporting Odds Ratio (ROR), Proportional Reporting Ratio (PRR),
Relative Reporting Ratio (RRR), and Information Component (IC). Contrary
to
[`disproportionality_analysis()`](https://pvverse.github.io/DiAna/reference/disproportionality_analysis.md),
it calculates the association based on number of reports, and not based
on the Drug and Reac database. For a more flexible application of other
disproportionality measures, you can look at [this
vignette](https://CRAN.R-project.org/package=pvda) of the pvda R
package.

## Usage

``` r
disproportionality_comparison(
  drug_count = length(pids_drug),
  event_count = length(pids_event),
  drug_event_count = length(intersect(pids_drug, pids_event)),
  tot = nrow(Demo),
  print_results = TRUE,
  ror_method = "woolf"
)
```

## Arguments

- drug_count:

  An integer representing the number of reports for the drug of
  interest. Default is the length of `pids_drug`.

- event_count:

  An integer representing the number of reports for the event of
  interest. Default is the length of `pids_event`.

- drug_event_count:

  An integer representing the number of reports for the drug-event
  combination. Default is the length of the intersection of `pids_drug`
  and `pids_event`.

- tot:

  An integer representing the total number of reports in the dataset.
  Default is the number of rows in the `Demo` table.

- print_results:

  A logical to control whether the results should also be printed,
  besides being stored in the results.

- ror_method:

  How the reporting odds ratio is calculated: "woolf" (default) or
  "fisher", more precise with few cases but slower. See the section
  below.

## Value

This function prints a contingency table and several disproportionality
metrics (which are also stored in a list):

- `ROR`: Reporting Odds Ratio with confidence intervals.

- `PRR`: Proportional Reporting Ratio with confidence intervals.

- `RRR`: Relative Reporting Ratio with confidence intervals.

- `IC`: Information Component with confidence intervals.

- `IC_gamma`: Gamma distribution-based Information Component with
  confidence intervals.

With 0 cases the limits of the PRR and RRR cannot be calculated, and are
given as "not estimable".

## Details

The function constructs a contingency table for the drug-event
combination and computes the following metrics:

- `ROR`:

  Reporting Odds Ratio, with the method chosen in `ror_method` (see the
  section below).

- `PRR`:

  Proportional Reporting Ratio: The expected probability of the event is
  calculated on the population not having the drug of interest.

- `RRR`:

  Relative Reporting Ratio: The expected probability of the event is
  calculated on the entire population.

- `IC`:

  Information Component: A measure based on Bayesian confidence
  propagation neural network models. It is the log2 of the shrunk RRR.

- `IC_gamma`:

  Gamma distribution-based Information Component: the same limits as
  `IC`, with the median of the gamma distribution as the estimate.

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
[`disproportionality_trend()`](https://pvverse.github.io/DiAna/reference/disproportionality_trend.md)

## Examples

``` r
# Example usage
disproportionality_comparison(
  drug_count = 100, event_count = 50,
  drug_event_count = 10, tot = 10000
)
#>     E   nE
#> D  10   90
#> nD 40 9860
#> 
#> 
#> ROR = 27.39 (13.29-56.46)
#> PRR = 24.75 (12.74-48.1)
#> RRR = 20 (10.44-38.3)
#> IC = 3.39 (2.36-4.15)
#> IC_gamma = 3.35 (2.36-4.15)
```
