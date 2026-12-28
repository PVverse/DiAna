# Retrieve Drug Names from FAERS Database

This function retrieves drug names and their occurrence percentages from
the FDA Adverse Event Reporting System (FAERS) database for one or more
drug substances.

## Usage

``` r
get_drugnames(
  drug,
  drug_data = Drug,
  drug_name_data = Drug_name,
  temp_d,
  temp_d_name
)
```

## Arguments

- drug:

  The drug substance, or a vector of substances, for which drug names
  are to be retrieved. Substances that are not in the database are
  reported with a warning.

- drug_data:

  Drug database. Can be set to sample_Drug for testing.

- drug_name_data:

  Drug_name database. Can be set to sample_Drug_Name for testing.

- temp_d, temp_d_name:

  Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.

## Value

A data table containing drug names, their number of occurrences (`N`)
and the corresponding proportion (`perc`). With more than one drug, the
first column is the `substance`, and the proportions are calculated
within each substance.

## Details

The function imports data from the "DRUG" and "DRUG_NAME" tables in the
specified quarter of the FAERS database. It calculates the total number
of occurrences for each unique drug name and orders the results in
descending order based on occurrence count. The resulting data table
includes drug names and their occurrence percentages.

## See also

[`import`](https://pvverse.github.io/DiAna/reference/import.md)

## Examples

``` r
get_drugnames("adalimumab", drug_data = sample_Drug, drug_name_data = sample_Drug_Name)
#>      drugname     N       perc
#>        <fctr> <int>      <num>
#> 1:     humira    49 0.94230769
#> 2:    imraldi     2 0.03846154
#> 3: adalimumab     1 0.01923077
get_drugnames(c("adalimumab", "infliximab"),
  drug_data = sample_Drug, drug_name_data = sample_Drug_Name
)
#>     substance   drugname     N       perc
#>        <fctr>     <fctr> <int>      <num>
#> 1: adalimumab     humira    49 0.94230769
#> 2: adalimumab    imraldi     2 0.03846154
#> 3: adalimumab adalimumab     1 0.01923077
#> 4: infliximab  inflectra    16 0.55172414
#> 5: infliximab   remicade    12 0.41379310
#> 6: infliximab infliximab     1 0.03448276
```
