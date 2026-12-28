#' Reporting rates of events or substances
#'
#' counts the occurrences of reactions/indications/substance
#' for a given set of primary IDs.
#' Calculates % as the proportion of all the reports in `pids_cases`, including those
#' without a valid term (e.g. without a specified indication).
#'
#' @inheritParams descriptive
#' @param pids_cases Vector of primary IDs to consider for counting reactions.
#' @param entity Entity investigated. It can be one of the following:
#'       \itemize{
#'                \item \emph{reaction};
#'                \item \emph{indication};
#'                \item \emph{substance}.
#'                }
#' @param level The desired level for counting. For reactions and indications, a MedDRA level: "pt" (default), "hlt", "hlgt" or "soc". For substances, "substance" (default), or an ATC level: "Class1", "Class2", "Class3" or "Class4".
#'
#' @param drug_role is only used for substances. By default both suspect and concomitant drugs are included.
#'
#' @param drug_indi is only used for indications. By default the indications of all the drugs of the selected primaryids are considered, but you can specify a vector of drugs.
#' @param meddra_data MedDRA dictionary, used for the levels "hlt", "hlgt" and "soc".
#'   By default, `MedDRA` from your workspace if it is loaded, otherwise it is
#'   read with [import_MedDRA()].
#' @param atc_data ATC classification, used for the levels "Class1" to "Class4".
#'   By default, `ATC` from your workspace if it is loaded, otherwise it is
#'   read with [import_ATC()]. Only primary ATC codes are used.
#' @param temp_reac,temp_drug,temp_indi,temp_meddra,temp_atc Deprecated: use the arguments ending in `_data`, e.g. `reac_data`.
#'
#' @return A data.table containing counts and percentages of the investigated entity
#'         at the specified level and in descending order.
#'         For indications, the last row, "not specified", gives the reports without
#'         a valid indication (for the drugs in `drug_indi`, if given), if any.
#'
#' @importFrom dplyr distinct
#'
#' @export
#'
#' @examples

#' # select only reports recording paracetamol from the sample dataset,
#' # and provide the most reported events (at the pt level),
#' # drugs, and indications (at the PT level).
#' pids_cases <-
#' reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
#'  "reaction", "pt",
#'   reac_data = sample_Reac,
#'   drug_data = sample_Drug, indi_data = sample_Indi
#' )
#' reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
#'   "indication", "pt",
#'   reac_data = sample_Reac,
#'   drug_data = sample_Drug, indi_data = sample_Indi
#' )
#' reporting_rates(unique(sample_Drug[substance == "paracetamol"]$primaryid),
#'   entity = "substance",
#'   reac_data = sample_Reac, drug_data = sample_Drug,
#'   indi_data = sample_Indi
#' )
reporting_rates <- function(pids_cases, entity = "reaction", level = if (entity == "substance") "substance" else "pt", drug_role = c(
                              "PS",
                              "SS", "I", "C"
                            ), drug_indi = NA, reac_data = Reac, drug_data = Drug,
                            indi_data = Indi, meddra_data = NULL, atc_data = NULL,
                            temp_reac, temp_drug, temp_indi, temp_meddra, temp_atc) {
  use_renamed_arguments()
  check_option(entity, c("reaction", "indication", "substance"), "entity")
  check_option(level, if (entity == "substance") {
    c("substance", "Class1", "Class2", "Class3", "Class4")
  } else {
    c("pt", "hlt", "hlgt", "soc")
  }, "level")
  if (entity == "reaction") {
    check_workspace_defaults("reac_data")
    temp <- reac_data[reac_data$primaryid %in% pids_cases]
  } else if (entity == "indication") {
    check_workspace_defaults("indi_data")
    temp <- indi_data[indi_data$primaryid %in% pids_cases]
    if (sum(!is.na(drug_indi)) > 0) {
      check_workspace_defaults("drug_data")
      temp <- drug_data[temp, on = c("primaryid", "drug_seq")][substance %in%
        drug_indi]
    }
    temp <- temp[, .(primaryid, pt = indi_pt)][!pt %in%
      c(
        "product used for unknown indication", "therapeutic procedures nec",
        "therapeutic procedures and supportive care nec"
      )]
    N_unspecified <- length(setdiff(pids_cases, temp$primaryid))
  } else if (entity == "substance") {
    check_workspace_defaults("drug_data")
    temp <- dplyr::distinct(drug_data[drug_data$primaryid %in% pids_cases])[role_cod %in% drug_role][
      ,
      .(primaryid, substance)
    ]
  }
  if (level %in% c("hlt", "hlgt", "soc")) {
    meddra_data <- get_dictionary(meddra_data, "MedDRA")
    temp <- dplyr::distinct(dplyr::distinct(meddra_data[, c(
      "pt",
      level
    ), with = FALSE])[temp, on = "pt"][, c(
      "primaryid",
      level
    ), with = FALSE])
  }
  if (entity == "substance") {
    if (level %in% c(
      "Class1", "Class2", "Class3",
      "Class4"
    )) {
      atc_data <- get_dictionary(atc_data, "ATC")[code == primary_code]
      temp <- dplyr::distinct(dplyr::distinct(atc_data[, c(
        "substance",
        level
      ), with = FALSE])[temp, on = "substance", allow.cartesian = TRUE][,
        c("primaryid", level),
        with = FALSE
      ])
    }
  }
  temp <- dplyr::distinct(temp)[, .N, by = c(level)][order(-N)][
    ,
    `:=`(perc, N / length(unique(pids_cases)))
  ]
  colnames(temp) <- c(level, "N", "perc")
  temp <- temp[, `:=`(label, paste0(get(level), " (", round(perc *
    100, 2), "%) [", N, "]"))]
  temp <- temp[, .(get(level), label, N)]
  if (level != "substance") {
    temp[is.na(V1)]$label <- NA
  }
  colnames(temp) <- c(level, paste0("label_", level), paste0(
    "N_",
    level
  ))
  if (entity == "indication" && N_unspecified > 0) {
    perc <- round(N_unspecified / length(unique(pids_cases)) * 100, 2)
    temp <- rbind(temp, list("not specified", paste0("not specified (", perc, "%) [", N_unspecified, "]"), N_unspecified))
  }
  return(temp)
}

#' Generate Hierarchy of events or substances
#'
#' This function generates a hierarchy of reporting rates
#' for a specified entity and based on different MedDRA or ATC levels
#' and writes the result to a xlsx file.
#'
#' @param pids_cases Vector of primary IDs identifying the sample of interest.
#' @param entity Entity investigated. It can be one of the following:
#'       \itemize{
#'                \item \emph{reaction};
#'                \item \emph{indication};
#'                \item \emph{substance}.
#'                }
#' @param file_name Path of the XLSX file to save the hierarchy in, if `save_in_excel = TRUE`. Default "reporting_rates.xlsx" in `project_path`.
#' @param save_in_excel Whether to also save the hierarchy in an Excel file, `file_name`. Defaults to `TRUE` only if `file_name` is supplied.
#' @param drug_role If entity is substance, it is possible to specify the drug roles that should be considered
#' @inheritParams reporting_rates
#' @param ... Case tables passed on to [reporting_rates()]: `reac_data`,
#'   `indi_data` and `drug_data`. By default, `Reac`, `Indi` and `Drug` from
#'   your workspace.
#' @param temp_meddra,temp_atc Deprecated: use the arguments ending in `_data`, e.g. `meddra_data`.
#'
#' @return A data.table with the hierarchy of interest.
#'         For indications and reactions, SOCs are ordered by occurrences and, within, HLGTs, HLTs, PTs.
#'         For substances, the ATC hierarchy is followed.
#' @importFrom writexl write_xlsx
#' @export
#'
#' @examples
#' # The following examples require the MedDRA and the ATC to be available
#' pids <- sample_Demo$primaryid
#' if (file.exists(file.path(here::here(), "external_sources", "meddra.csv"))) {
#'   MedDRA <- import_MedDRA()
#'   hierarchical_rates(pids, "reaction", meddra_data = MedDRA, reac_data = sample_Reac)
#'   hierarchical_rates(pids, "indication", meddra_data = MedDRA, indi_data = sample_Indi)
#' }
#' if (file.exists(file.path(here::here(), "external_sources", "ATC_DiAna.csv"))) {
#'   ATC <- import_ATC()
#'   hierarchical_rates(pids, "substance", atc_data = ATC, drug_data = sample_Drug)
#' }
hierarchical_rates <- function(pids_cases, entity = "reaction", file_name = paste0(project_path, "reporting_rates.xlsx"), drug_role = c("PS", "SS", "I", "C"), save_in_excel = !missing(file_name),
                               meddra_data = NULL, atc_data = NULL, ...,
                               temp_meddra, temp_atc) {
  use_renamed_arguments()
  check_option(entity, c("reaction", "indication", "substance"), "entity")
  if (entity %in% c("reaction", "indication")) {
    # get MedDRA once and pass it on, so the file is read at most once
    meddra_data <- get_dictionary(meddra_data, "MedDRA")
    pts <- reporting_rates(pids_cases, entity = entity, "pt", ...)
    hlts <- reporting_rates(pids_cases, entity = entity, "hlt", meddra_data = meddra_data, ...)
    hlgts <- reporting_rates(pids_cases, entity = entity, "hlgt", meddra_data = meddra_data, ...)
    socs <- reporting_rates(pids_cases, entity = entity, "soc", meddra_data = meddra_data, ...)
    temp <- meddra_data[socs, on = "soc"][hlgts, on = "hlgt"][hlts, on = "hlt"][pts, on = "pt"]
    temp <- temp[order(-N_soc, -label_soc, -N_hlgt, -label_hlgt, -N_hlt, -label_hlt, -N_pt)][
      , .(label_soc, label_hlgt, label_hlt, label_pt)
    ]
  }
  if (entity == "substance") {
    # get the ATC once and pass it on, so the file is read at most once
    atc_data <- get_dictionary(atc_data, "ATC")[code == primary_code]
    substances <- reporting_rates(pids_cases, entity = entity, "substance", drug_role = drug_role, ...)
    Class4s <- reporting_rates(pids_cases, entity = entity, "Class4", drug_role = drug_role, atc_data = atc_data, ...)
    Class3s <- reporting_rates(pids_cases, entity = entity, "Class3", drug_role = drug_role, atc_data = atc_data, ...)
    Class2s <- reporting_rates(pids_cases, entity = entity, "Class2", drug_role = drug_role, atc_data = atc_data, ...)
    Class1s <- reporting_rates(pids_cases, entity = entity, "Class1", drug_role = drug_role, atc_data = atc_data, ...)
    temp <- atc_data[Class1s, on = "Class1"][Class2s, on = "Class2"][Class3s, on = "Class3"][Class4s, on = "Class4"][substances, on = "substance"]
    temp <- temp[order(-N_Class1, -label_Class1, -N_Class2, -label_Class2, -N_Class3, -label_Class3, -N_Class4, -label_Class4, -N_substance)][
      , .(label_Class1, label_Class2, label_Class3, label_Class4, label_substance)
    ]
  }
  if (save_in_excel) {
    writexl::write_xlsx(temp, xlsx_path(file_name))
  }
  temp
}
