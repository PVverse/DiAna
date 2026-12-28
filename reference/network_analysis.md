# Perform Network Analysis and Visualization

This function performs network analysis on the provided data and
generates a visualization of the network. It uses IsingFit to model the
network structure, clusters nodes using Louvain method, and visualizes
the resulting network graph.

## Usage

``` r
network_analysis(
  pids,
  entity = "reaction",
  remove_singlet = TRUE,
  remove_negative_edges = TRUE,
  file_name = paste0(project_path, "network.tiff"),
  width = 1500,
  height = 1500,
  labs_size = 1,
  min_frequency_term = 0.01,
  restriction = "none",
  reac_data = Reac,
  indi_data = Indi,
  drug_data = Drug,
  save_plot = !missing(file_name),
  drug_role = c("PS", "SS", "I", "C"),
  temp_reac,
  temp_indi,
  temp_drug
)
```

## Arguments

- pids:

  Numeric vector of unique identifiers on which the network analysis
  should be performed.

- entity:

  Character specifying the type of entity to analyze ("reaction",
  "indication", or "substance").

- remove_singlet:

  Logical indicating whether to remove singleton nodes (nodes with no
  edges). Default is TRUE.

- remove_negative_edges:

  Logical indicating whether to remove edges with negative weights.
  Default is TRUE.

- file_name:

  Character string specifying the file name (including path) to save the
  network visualization, if `save_plot = TRUE`. Default is
  "network.tiff" in `project_path`.

- width:

  Numeric specifying the width of the saved image in pixels. Default is
  1500.

- height:

  Numeric specifying the height of the saved image in pixels. Default is
  1500.

- labs_size:

  Size of labels in network visualization. Default is 1. It can be
  changed if visualization is not good.

- min_frequency_term:

  Frequency threshold for a term in the dataset to be included in the
  analysis. Default to 0.01

- restriction:

  Deprecated: use `drug_role = c("PS", "SS")` instead of
  `restriction = "suspects"`.

- reac_data:

  Reac dataset. Can be set to sample_Reac for testing

- indi_data:

  Indi dataset. Can be set to sample_Indi for testing

- drug_data:

  Drug dataset. Can be set to sample_Drug for testing

- save_plot:

  Whether the plot should also be saved as a TIFF file, `file_name`.
  Defaults to `TRUE` only if `file_name` is supplied.

- drug_role:

  Only used for substances. Roles of the drugs to consider: primary
  suspect ("PS"), secondary suspect ("SS"), interacting ("I") and
  concomitant ("C"). By default, all of them.

- temp_reac, temp_indi, temp_drug:

  Deprecated: use the arguments ending in `_data`, e.g. `reac_data`.

## Value

The network, as an igraph object, which can be drawn with
[`plot()`](https://rdrr.io/r/graphics/plot.default.html). If
`save_plot = TRUE`, the visualization is also saved as a TIFF file.

## Details

The 'IsingFit' package is needed only by this function. Install it from
CRAN with `install.packages("IsingFit")`.

## References

Fusaroli M, Raschi E, Gatti M, De Ponti F, Poluzzi E. Development of a
Network-Based Signal Detection Tool: The COVID-19 Adversome in the FDA
Adverse Event Reporting System. Front Pharmacol. 2021 Dec 8;12:740707.
doi: 10.3389/fphar.2021.740707. PMID: 34955821; PMCID: PMC8694570.

Fusaroli, M., Polizzi, S., Menestrina, L. et al. Unveiling the Burden of
Drug-Induced Impulsivity: A Network Analysis of the FDA Adverse Event
Reporting System. Drug Saf (2024).
https://doi.org/10.1007/s40264-024-01471-z

## Examples

``` r
# Perform network analysis for reactions with specified pids
if (requireNamespace("IsingFit", quietly = TRUE)) {
  net_plot <- network_analysis(
    pids = sample_Demo$primaryid,
    entity = "reaction", reac_data = sample_Reac,
    save_plot = FALSE
  )
  plot(net_plot)
}

```
