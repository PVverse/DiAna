# Perform time-to-onset analysis for drug-event associations

This function conducts a time-to-onset analysis for associations between
drugs and events based on user-specified parameters.

## Usage

``` r
time_to_onset_analysis(
  drug_selected,
  reac_selected,
  drug_data = Drug,
  reac_data = Reac,
  ther_data = Ther,
  meddra_level = "pt",
  drug_level = "substance",
  restriction = "none",
  minimum_cases = 3,
  max_TTO = 365,
  test = "AD",
  drug_role = c("PS", "SS", "I"),
  temp_drug,
  temp_reac,
  temp_ther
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

  Data table containing drug data (default is Drug).

- reac_data:

  Data table containing reaction data (default is Reac).

- ther_data:

  Data table containing therapy and temporal data (default is Ther).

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

  The minimum number of cases required for the analysis (default is 3).

- max_TTO:

  The maximum time to onset considered in the analysis, in days (default
  is 365).

- test:

  The two-sample goodness of fit test to apply for TTO analysis. Choices
  are AD (Anderson-Darling test - default) and KS (Kolmogorov-Smirnov
  test).

- drug_role:

  Roles of the drugs to consider, for the cases and the other reports of
  the drug: primary suspect ("PS"), secondary suspect ("SS"),
  interacting ("I") and concomitant ("C"). Default to
  `c("PS", "SS", "I")`, always used for the other reports of the event.

- temp_drug, temp_reac, temp_ther:

  Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.

## Value

A data.table containing results of the time-to-onset analysis, including
drug-event associations, test statistics, and p-values, in the order
given in `drug_selected` and `reac_selected` (drugs within events).
`D_event` and `p_event` compare the cases with the other reports of the
event, `D_drug` and `p_drug` with the other reports of the drug. With
the AD test they are `NA` if there are no other reports to compare with,
or fewer cases than `minimum_cases`.

## Details

A report can have more than one time to onset (TTO): one for each drug,
and sometimes several for the same drug. Each report gets a single TTO:

- for the cases and the other reports of the drug, the longest TTO of
  the drug, i.e., from its first exposure;

- for the other reports of the event, the shortest among the TTOs of the
  suspected and interacting drugs (`role_cod` in `PS`, `SS` and `I`),
  each of which is its longest TTO. Concomitant drugs are not
  considered.

## Random permutations

The p-values of the AD test come from random permutations, so they
change slightly at each run. Use
[`set.seed()`](https://rdrr.io/r/base/Random.html) before the analysis
to always obtain the same values. The KS test does not use random
permutations.

## References

Van Holle, L., Zeinoun, Z., Bauchau, V. and Verstraeten, T. (2012),
Using time-to-onset for detecting safety signals in spontaneous reports
of adverse events following immunization: a proof of concept study.
Pharmacoepidemiol Drug Saf, 21: 603-610.
https://doi.org/10.1002/pds.3226

Scholl JHG, van Hunsel FPAM, Hak E, van Puijenbroek EP. Time to onset in
statistical signal detection revisited: A follow-up study in long-term
onset adverse drug reactions. Pharmacoepidemiology and Drug Safety.
2019;28:1283–9.

## See also

[`ks.test`](https://rdrr.io/r/stats/ks.test.html) for information about
the Kolmogorov-Smirnov test.

## Examples

``` r
# This is just an example of how to use the function,
# as sample_Data has only little information about time to onset.
df <- time_to_onset_analysis(
  drug_selected = "skin care",
  reac_selected = list("skin affection" = list(
    "dry skin",
    "skin burning sensation",
    "skin irritation",
    "erythema",
    "rash macular",
    "acne",
    "skin haemorrhage"
  )),
  drug_data = sample_Drug, reac_data = sample_Reac,
  ther_data = sample_Ther
)
```
