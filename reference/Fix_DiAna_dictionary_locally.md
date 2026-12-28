# Fix DiAna Dictionary Locally

This function updates the DiAna dictionary based on changes specified in
an Excel file. It imports necessary data, identifies records to be
fixed, and updates the dictionary accordingly.

## Usage

``` r
Fix_DiAna_dictionary_locally(
  changes_xlsx_name,
  drug_data = NULL,
  drug_name_data = NULL,
  temp_drug,
  temp_drug_name
)
```

## Arguments

- changes_xlsx_name:

  Path of the Excel file containing the changes, with the columns
  `drugname` (raw drug name) and `substance` (the active ingredient it
  should be translated to).

- drug_data:

  Drug dataset. Defaults to `Drug` if it is in your workspace; otherwise
  it is imported for the quarter in `FAERS_version`.

- drug_name_data:

  Drug_name dataset. Defaults to `Drug_name` if it is in your workspace;
  otherwise it is imported for the quarter in `FAERS_version`.

- temp_drug, temp_drug_name:

  Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.

## Value

A data.table with the updated Drug information.

## Details

The function performs the following steps:

- Reads the changes from the specified Excel file.

- Uses the `Drug` and `Drug_name` tables, importing them if they are not
  available.

- Identifies the records in `Drug_name` that need to be fixed based on
  the changes.

- Replaces the substance of those records in the `Drug` table.

## Examples

``` r
changes <- tempfile(fileext = ".xlsx")
writexl::write_xlsx(data.frame(drugname = "humira", substance = "adalimumab"), changes)
Drug <- Fix_DiAna_dictionary_locally(changes,
  drug_data = sample_Drug, drug_name_data = sample_Drug_Name
)
unlink(changes)
```
