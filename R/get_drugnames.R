#' Retrieve Drug Names from FAERS Database
#'
#' This function retrieves drug names and their occurrence percentages from the FDA Adverse Event Reporting System (FAERS) database for one or more drug substances.
#'
#' @param drug The drug substance, or a vector of substances, for which drug names are to be retrieved. Substances that are not in the database are reported with a warning.
#' @param drug_data Drug database. Can be set to sample_Drug for testing.
#' @param drug_name_data Drug_name database. Can be set to sample_Drug_Name for testing.
#' @param temp_d,temp_d_name Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.
#'
#' @return A data table containing drug names, their number of occurrences (`N`) and the corresponding proportion (`perc`).
#'   With more than one drug, the first column is the `substance`, and the proportions are calculated within each substance.
#'
#' @details
#' The function imports data from the "DRUG" and "DRUG_NAME" tables in the specified quarter of the FAERS database. It calculates the total number of occurrences for each unique drug name and orders the results in descending order based on occurrence count. The resulting data table includes drug names and their occurrence percentages.
#'
#' @seealso \code{\link{import}}
#'
#' @examples
#' get_drugnames("adalimumab", drug_data = sample_Drug, drug_name_data = sample_Drug_Name)
#' get_drugnames(c("adalimumab", "infliximab"),
#'   drug_data = sample_Drug, drug_name_data = sample_Drug_Name
#' )
#' @export
get_drugnames <- function(drug, drug_data = Drug, drug_name_data = Drug_name,
                          temp_d, temp_d_name) {
  use_renamed_arguments()
  check_workspace_defaults(c("drug_data", "drug_name_data"))
  drug <- unique(as.character(unlist(drug)))
  check_terms_found(drug, unique(drug_data$substance), "drugs")
  t <- drug_data[substance %in% drug]
  t <- drug_name_data[t, on = c("primaryid", "drug_seq")]
  if (length(drug) == 1L) {
    t <- t[, .N, by = "drugname"][order(-N)][, perc := N / sum(N)]
  } else {
    # drugs in the order given by the user
    t <- t[, .N, by = c("substance", "drugname")][order(match(substance, drug), -N)]
    t[, perc := N / sum(N), by = "substance"]
  }
  t[]
}

#' Fix DiAna Dictionary Locally
#'
#' This function updates the DiAna dictionary based on changes specified in an Excel file. It imports necessary data, identifies records to be fixed, and updates the dictionary accordingly.
#'
#' @param changes_xlsx_name Path of the Excel file containing the changes, with
#'   the columns `drugname` (raw drug name) and `substance` (the active
#'   ingredient it should be translated to).
#' @param drug_data Drug dataset. Defaults to `Drug` if it is in your
#'   workspace; otherwise it is imported for the quarter in `FAERS_version`.
#' @param drug_name_data Drug_name dataset. Defaults to `Drug_name` if it is in
#'   your workspace; otherwise it is imported for the quarter in `FAERS_version`.
#' @param temp_drug,temp_drug_name Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.
#' @return A data.table with the updated Drug information.
#' @details
#' The function performs the following steps:
#' \itemize{
#'   \item Reads the changes from the specified Excel file.
#'   \item Uses the `Drug` and `Drug_name` tables, importing them if they are not available.
#'   \item Identifies the records in `Drug_name` that need to be fixed based on the changes.
#'   \item Replaces the substance of those records in the `Drug` table.
#' }
#' @importFrom readxl read_xlsx
#' @importFrom dplyr distinct
#' @examples
#' changes <- tempfile(fileext = ".xlsx")
#' writexl::write_xlsx(data.frame(drugname = "humira", substance = "adalimumab"), changes)
#' Drug <- Fix_DiAna_dictionary_locally(changes,
#'   drug_data = sample_Drug, drug_name_data = sample_Drug_Name
#' )
#' unlink(changes)
#' @export
Fix_DiAna_dictionary_locally <- function(changes_xlsx_name,
                                         drug_data = NULL,
                                         drug_name_data = NULL,
                                         temp_drug, temp_drug_name) {
  use_renamed_arguments()
  changes <- setDT(readxl::read_xlsx(changes_xlsx_name))
  check_columns(changes, c("drugname", "substance"), "changes_xlsx_name")
  if (is.null(drug_name_data)) {
    drug_name_data <- if (exists("Drug_name")) get("Drug_name") else import_from_FAERS_version("DRUG_NAME")
  }
  if (is.null(drug_data)) {
    drug_data <- if (exists("Drug")) get("Drug") else import_from_FAERS_version("DRUG")
  }
  tobefixed <- drug_name_data[drugname %in% changes$drugname]
  tobefixed <- changes[tobefixed, on = "drugname"]
  tobefixed <- dplyr::distinct(drug_data[, .(primaryid, drug_seq, role_cod)])[tobefixed, on = c("primaryid", "drug_seq")]
  tobefixed <- tobefixed[, .(primaryid, drug_seq, substance, role_cod)]
  # drop the old records of the fixed drugs (anti-join), then add the corrected ones
  kept <- drug_data[!tobefixed, on = c("primaryid", "drug_seq")]
  rbindlist(list(kept, tobefixed), use.names = TRUE, fill = TRUE)
}

#' Import a table for the quarter in FAERS_version, without assigning it
#' @noRd
import_from_FAERS_version <- function(df_name) {
  check_workspace_object("FAERS_version")
  import(df_name, quarter = get("FAERS_version"), save_in_environment = FALSE)
}
