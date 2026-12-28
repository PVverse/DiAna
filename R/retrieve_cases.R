#' Retrieve data for specific primaryids
#'
#' This function retrieves data for a specific group of primaryids,
#' allowing for in-depth case-by-case evaluation and clinical reasoning.
#' If MedDRA is available PTs are clustered by HLGT.
#'
#' @inheritParams descriptive
#' @param pids Primaryids of interest.
#' @param file_name The name of the output xlsx file (default is "individual cases").
#' @param meddra_data the MedDRA dictionary (a data.table with columns soc, hlgt and pt), if available. Defaults to NA because MedDRA requires a subscription.
#' @param atc_data the ATC classification, as returned by import_ATC(), if available. Defaults to NA. Only the primary ATC code of each substance is used.
#' @param demo_supp_data the Demo_supp databases. Can be set to sample_Demo_Supp for testing
#' @param doses_data the Doses databases. Can be set to sample_Doses for testing
#' @param drug_supp_data the Drug_supp databases. Can be set to sample_Drug_Supp for testing
#' @param drug_name_data the Drug_name databases. Can be set to sample_Drug_Name for testing
#' @param temp_reac,temp_drug,temp_demo,temp_demo_supp,temp_outc,temp_ther,temp_doses,temp_drug_supp,temp_indi,temp_drug_name,temp_meddra,temp_atc Deprecated: use the arguments ending in `_data`, e.g. `reac_data`.
#'
#' @return A list of two data.tables with individual cases information:
#'         `general_info`, with a row per ICSR,
#'         and `drug_info`, with drug information and multiple rows per ICSR.
#'         If `save_in_excel = TRUE`, they are also saved as `file_name.xlsx`
#'         and `file_name_drug.xlsx`.
#' @importFrom dplyr select
#' @importFrom writexl write_xlsx
#' @importFrom here here
#'
#' @examples
#' pids <- unique(sample_Demo[sex == "M"]$primaryid)
#' cases <- retrieve(pids,
#'   reac_data = sample_Reac, drug_data = sample_Drug, demo_data = sample_Demo,
#'   demo_supp_data = sample_Demo_Supp, outc_data = sample_Outc,
#'   ther_data = sample_Ther, doses_data = sample_Doses,
#'   drug_supp_data = sample_Drug_Supp, indi_data = sample_Indi,
#'   drug_name_data = sample_Drug_Name
#' )
#' head(cases$general_info)
#'
#' @export
retrieve <- function(pids, file_name = "individual_cases",
                     reac_data = Reac, drug_data = Drug, demo_data = Demo,
                     demo_supp_data = Demo_supp, outc_data = Outc, ther_data = Ther,
                     doses_data = Doses, drug_supp_data = Drug_supp, indi_data = Indi,
                     drug_name_data = Drug_name, meddra_data = NA, atc_data = NA,
                     save_in_excel = !missing(file_name),
                     temp_reac, temp_drug, temp_demo, temp_demo_supp, temp_outc, temp_ther, temp_doses, temp_drug_supp, temp_indi, temp_drug_name, temp_meddra, temp_atc) {
  use_renamed_arguments()
  check_workspace_defaults(c(
    "reac_data", "drug_data", "demo_data", "demo_supp_data", "outc_data",
    "ther_data", "doses_data", "drug_supp_data", "indi_data", "drug_name_data"
  ))

  ## Reactions
  reac_data <- reac_data[reac_data$primaryid %in% pids]
  if (is.data.frame(meddra_data)) {
    reac_data <- meddra_data[reac_data, on = "pt"][order(soc)]
    reac_data <- reac_data[, .(
      pt = paste0(" (", paste0(pt, collapse = "; "), ")"),
      pt_rechallenged = paste0(
        " (",
        paste0(setdiff(unique(drug_rec_act), NA),
          collapse = "; "
        ), ")"
      )
    ),
    by = c("primaryid", "hlgt")
    ]
  } else {
    reac_data <- reac_data[, .(primaryid, pt, pt_rechallenged = drug_rec_act)]
  }
  reac_data <- reac_data[, .(
    pt = paste0(pt, collapse = "; "),
    pt_rechallenged = gsub("\\(\\);|;\\(\\)|\\(\\)",
      "",
      paste0(pt_rechallenged,
        collapse = "; "
      ),
      fixed = FALSE
    )
  ),
  by = c("primaryid")
  ]
  ## Drug
  drug_data <- drug_data[drug_data$primaryid %in% pids]
  if (is.data.frame(atc_data)) {
    atc_data <- atc_data[code == primary_code]
    drug_data <- atc_data[drug_data, on = "substance"][order(-substance)][order(-Class1)]
    t_drug1 <- drug_data[, .(substance = paste0("(", paste0(unique(substance),
      collapse = "; "
    ), ")")),
    by = c("primaryid", "Class3")
    ]
    t_drug1 <- t_drug1[, .(substance = paste0(substance, collapse = "; ")), by = "primaryid"]
  } else {
    t_drug1 <- drug_data[, .(substance = paste0(substance, collapse = "; ")), by = "primaryid"]
  }


  t <- t_drug1[reac_data, on = "primaryid"]

  ## Demo
  t <- demo_data[demo_data$primaryid %in% pids][
    , age_in_years := round(age_in_days / 365)
  ][
    t,
    on = "primaryid"
  ]
  t <- demo_supp_data[order(-rpsr_cod)][
    , .(rpsr_cod = paste0(rpsr_cod, collapse = "; ")),
    by = "primaryid"
  ][
    t,
    on = "primaryid"
  ]
  ## Outc
  t <- outc_data[order(-outc_cod)][
    , .(outc_cod = paste0(outc_cod, collapse = "; ")),
    by = "primaryid"
  ][
    t,
    on = "primaryid"
  ]

  ## Further Drug information
  t_drug2 <- drug_data[, .(substance = paste0(unique(substance), collapse = ",")),
    by = c("primaryid", "drug_seq", "role_cod")
  ]
  t_drug2 <- merge(drug_name_data[drug_name_data$primaryid %in% pids],
    t_drug2,
    by = c("primaryid", "drug_seq"), all = TRUE
  )
  t_drug2 <- ther_data[t_drug2, on = c("primaryid", "drug_seq")]
  t_drug2 <- doses_data[t_drug2, on = c("primaryid", "drug_seq")]
  t_drug2 <- drug_supp_data[t_drug2, on = c("primaryid", "drug_seq")]
  t_drug2 <- indi_data[indi_pt != "product used for unknown indication"][
    t_drug2,
    on = c("primaryid", "drug_seq")
  ]
  t_drug2 <- t_drug2[, dose := gsub("NA", "", paste0(dose_amt, " ", dose_unit, " ", dose_freq))][
    , cum_dose := gsub("NA", "", paste0(cum_dose_chr, " ", cum_dose_unit))
  ] %>%
    dplyr::select(-c(dose_amt, dose_unit, dose_freq, drug_seq, cum_dose_unit, cum_dose_chr))
  if (save_in_excel) {
    ## Save the database with general information
    writexl::write_xlsx(t, xlsx_path(file_name))
    ## Save the database with further drug information
    writexl::write_xlsx(t_drug2, xlsx_path(file_name, "_drug"))
  }
  return(list(general_info = t, drug_info = t_drug2))
}
