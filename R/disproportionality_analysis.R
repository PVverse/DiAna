#' Perform Disproportionality Analysis
#'
#' performs disproportionality analysis and returns the results, which can be plotted using `render_forest()`.
#' Look at the DiAna website for extensive tutorials to practically use the function
#' ([Disproportionality Analysis](https://pvverse.github.io/DiAna/articles/Disproportionality_Analysis.html))
#' and to design and run disproportionality analysis based on expected biases
#' ([Causal Inference](https://pvverse.github.io/DiAna/articles/Causal_inference.html)).
#' Contrary to `disproportionality_comparison()`, it calculates the association based on the Drug and Reac database,
#' and not based on number of reports.
#' See `disproportionality_trend()` for investigating how disproportionality changed through time.
#'
#' @family disproportionality functions
#' @inheritParams descriptive
#' @param drug_selected A list of drugs for analysis. Can be a list of lists (to collapse terms together).
#' @param reac_selected A list of adverse events for analysis. Can be a list of lists (to collapse terms together).
#' @param meddra_level The desired MedDRA level for analysis (default is "pt").
#' @param drug_level The desired drug level for analysis (default is "substance").
#' @param restriction Primary IDs to consider for analysis (default is "none", which includes the entire population). If set to Demo\[!RB_duplicates_only_susp\]$primaryid, for example, allows to exclude probable duplicates according to one of the deduplication algorithms (rule-based, less reliable than probabilistic models: see [sample_Demo]). An empty vector (e.g. from a filter that matched no reports) gives an error.
#' @param minimum_cases Threshold of minimum cases for identifying a signal (default is 3).
#' @param log2_threshold Threshold for defining the significance of the lower limit of the Information Component (default is 0).
#' @param multiple_comparison Logical specifying whether to perform Bonferroni correction for multiple testing on the ROR. Default to TRUE. Particularly important when running the disproportionality on many combinations.
#' @param frequentist_threshold Threshold for defining the significance of the lower limit of the Reporting Odds Ratio (default is 1).
#' @param store_pids Logical specifying whether to store primaryids recording the drug and primaryids recording the event as lists. Default to FALSE.
#' @param save_in_excel Whether to also save the results in an Excel file, `file_name`. Default `FALSE`.
#' @param file_name Name of the Excel file, used if `save_in_excel = TRUE`. The extension `.xlsx` is added if missing. The lists of primaryids (`store_pids = TRUE`) are not saved.
#' @param ror_method How the reporting odds ratio is calculated: "woolf" (default) or "fisher", more precise with few cases but slower. See the section below.
#' @param temp_demo Demo dataset. Its reports, within `restriction`, make up the total. Defaults to `Demo`. Can be set to `sample_Demo` for testing.
#' @param drug_role Roles of the drugs to consider: primary suspect ("PS"), secondary suspect ("SS"), interacting ("I") and concomitant ("C"). Default to `c("PS", "SS", "I")`. Reports with the drug in another role still count in the total, as reports without the drug.
#' @return A data.table containing disproportionality analysis results, one row per drug-event pair, in the order given in `drug_selected` and `reac_selected` (drugs within events). `Bonferroni` is `TRUE` if the ROR is still significant after the correction for multiple testing (`ROR_lower` above 1 and `p_value_bonferroni` below 0.05).
#'
#' @section Reporting odds ratio (ROR):
#' By default (`ror_method = "woolf"`) the ROR is `(a * d) / (b * c)`, with
#' Woolf's log-normal 95% confidence interval, as in many studies and tools. It
#' is calculated by [pvda::ror()]. If one of the four cells is empty (e.g. no
#' other reports of the event) the interval cannot be calculated: the limits are
#' `NA`, "not estimable" in the labels, and the combination is not a signal.
#'
#' With `ror_method = "fisher"` it is the conditional maximum-likelihood estimate
#' of Fisher's exact test ([stats::fisher.test()]), with its exact 95% confidence
#' interval. This is more precise with few cases, and gives limits also when a
#' cell is empty, but it is slower: up to about half a second per combination
#' for drugs and events with a million reports.
#'
#' The point estimates are nearly identical, but with few cases the exact
#' interval is wider, and the two can disagree on whether the lower limit
#' exceeds 1. For example, with 5 cases, 40 reports of the drug, 340 of the event
#' and 10,000 in total, the lower limit is 1.60 with Woolf's formula and 1.25
#' with Fisher's.
#'
#' Consider `ror_method = "fisher"` in two situations:
#' * with few cases, where Woolf's interval is too sensitive: it can give signals
#'   due to chance more often than expected;
#' * when every report of the event also records the drug, or every report of the
#'   drug also records the event: Woolf's method has no limits, and misses even a
#'   strong association.
#'
#' The p-value used for the Bonferroni correction comes from the same method as
#' the interval. Estimates and limits are returned, and compared with the
#' thresholds, in full precision; only the labels are rounded, to two decimals.
#'
#' @section Information component (IC):
#' The IC and its 95% credibility interval, from the exact quantiles of the gamma
#' distribution, are calculated by [pvda::ic()].
#'
#' @importFrom dplyr distinct rename
#' @importFrom purrr map map2
#'
#' @export
#'
#' @examples
#' disproportionality_analysis(
#'   drug_selected = "paracetamol",
#'   reac_selected = "overdose",
#'   temp_drug = sample_Drug,
#'   temp_reac = sample_Reac, temp_demo = sample_Demo
#' )
disproportionality_analysis <- function(
  drug_selected, reac_selected,
  temp_drug = Drug, temp_reac = Reac,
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
  temp_demo = Demo,
  drug_role = c("PS", "SS", "I")
) {
  check_option(ror_method, c("woolf", "fisher"), "ror_method")
  # custom is deprecated
  if (drug_level == "custom" | meddra_level == "custom") {
    warning("the parameter custom is not needed and was deprecated for drug and reac selected to improve the accessibility of the function.")
  }

  check_workspace_defaults(c("temp_drug", "temp_reac", "temp_demo"))
  restricted <- is_restricted(restriction)
  temp_drug <- select_drug_role(temp_drug, drug_role)

  # reformat drug and reac input
  drug_selected <- format_input_disproportionality(drug_selected)
  reac_selected <- format_input_disproportionality(reac_selected)

  # warn (or ask, in interactive sessions) if any drug or reaction selected was not found
  if (meddra_level == "pt") {
    check_terms_found(reac_selected, unique(temp_reac[[meddra_level]]), "events")
  }
  if (drug_level == "substance") {
    check_terms_found(drug_selected, unique(temp_drug[[drug_level]]), paste("drugs with role", paste(drug_role, collapse = ", ")))
  }

  # restrict to specific subpopulation
  reports <- total_reports(temp_demo, temp_reac, restriction)
  if (restricted) {
    temp_drug <- temp_drug[temp_drug$primaryid %in% restriction] %>% droplevels()
    temp_reac <- temp_reac[temp_reac$primaryid %in% restriction] %>% droplevels()
  }

  # change MedDRA level if requested and possible
  if (meddra_level != "pt") {
    check_workspace_object("MedDRA")
    temp_reac <- MedDRA[, c(meddra_level, "pt"), with = FALSE][temp_reac, on = "pt"]
  }

  # consider reac groupings
  if (has_custom_names(reac_selected)) {
    df_custom <- data.table(
      custom = rep(names(reac_selected), lengths(reac_selected)),
      meddra_level = unlist(reac_selected)
    )
    colnames(df_custom) <- c("custom", meddra_level)
    temp_reac <- df_custom[temp_reac, on = meddra_level, allow.cartesian = TRUE]
    reac_selected <- names(reac_selected)
  } else {
    temp_reac <- temp_reac[, .(primaryid, custom = get(meddra_level))]
  }


  # consider drug groupings
  if (has_custom_names(drug_selected)) {
    df_custom <- data.table(
      custom = rep(names(drug_selected), lengths(drug_selected)),
      substance = unlist(drug_selected)
    )
    colnames(df_custom) <- c("custom", drug_level)
    temp_drug <- df_custom[temp_drug, on = drug_level, allow.cartesian = TRUE]
    drug_selected <- names(drug_selected)
  } else {
    temp_drug <- temp_drug[, .(primaryid, custom = get(drug_level))]
  }

  # simplify the databases
  temp_reac <- temp_reac[, c("custom", "primaryid"), with = FALSE] %>% dplyr::distinct()
  temp_drug <- temp_drug[, c("custom", "primaryid"), with = FALSE] %>% dplyr::distinct()

  # calculate disproportionality
  TOT <- length(reports)
  temp_d1 <- temp_drug[custom %in% unlist(drug_selected)]
  temp_d1 <- temp_d1[temp_d1$primaryid %in% reports, .(primaryid_substance = list(primaryid)), by = custom]
  temp_r1 <- temp_reac[custom %in% unlist(reac_selected)]
  temp_r1 <- temp_r1[temp_r1$primaryid %in% reports, .(primaryid_event = list(primaryid)), by = custom]
  colnames(temp_r1) <- c("event", "primaryid_event")
  colnames(temp_d1) <- c("substance", "primaryid_substance")
  results <- setDT(expand.grid("substance" = unlist(drug_selected), "event" = unlist(reac_selected)))
  # keep the pairs whose drug or event has no reports, with 0 cases, and the
  # order given by the user (drugs within events)
  results <- temp_d1[results, on = "substance"]
  results <- temp_r1[results, on = "event"]
  setcolorder(results, c("substance", "event", "primaryid_substance", "primaryid_event"))
  # keep the type of the columns of Drug and Reac (e.g. ordered factors)
  results[, substance := as_type_of(substance, temp_d1$substance)]
  results[, event := as_type_of(event, temp_r1$event)]
  results <- results[, D_E := as.numeric(purrr::map2(primaryid_substance, primaryid_event, \(x, y)length(intersect(x, y))))]
  results <- results[, D_nE := as.numeric(purrr::map2(primaryid_substance, primaryid_event, \(x, y)length(setdiff(x, y))))]
  results <- results[, D := D_E + D_nE]
  results <- results[, nD_E := as.numeric(purrr::map2(primaryid_event, primaryid_substance, \(x, y)length(setdiff(x, y))))]
  results <- results[, E := D_E + nD_E]
  results <- results[, nD_nE := TOT - (D_E + D_nE + nD_E)]
  results <- results[, c("ROR_median", "ROR_lower", "ROR_upper", "p_value") := ror_estimate(D_E, D_nE, nD_E, nD_nE, ror_method)]
  results <- results[, c("IC_median", "IC_lower", "IC_upper") := ic_estimate(D_E, D, E, TOT)]
  results <- results[, label_ROR := paste0(format_estimate(ROR_median, ROR_lower, ROR_upper), " [", D_E, "]")]
  results <- results[, label_IC := paste0(format_estimate(IC_median, IC_lower, IC_upper), " [", D_E, "]")]
  # correct for multiple comparisons
  results <- results[, p_value_bonferroni := pmin(1, p_value * max(1, sum(D_E >= minimum_cases)))]
  results <- results[, Bonferroni := ROR_lower > 1 & p_value_bonferroni < 0.05]
  results <- results %>% select(-p_value)
  results <- results %>% droplevels()
  results <- tailor_disproportionality_threshold(results, minimum_cases, log2_threshold, frequentist_threshold, multiple_comparison)
  if (!store_pids) {
    results <- results %>% dplyr::select(-primaryid_substance, -primaryid_event)
  }
  # save it to the excel
  if (save_in_excel) {
    # lists of primaryids (store_pids = TRUE) cannot be written to Excel
    to_write <- results[, !vapply(results, is.list, logical(1)), with = FALSE]
    writexl::write_xlsx(to_write, paste0(sub("\\.xlsx$", "", file_name), ".xlsx"))
  }
  return(results[])
}


#' Render Forest Plot
#'
#' This function generates a forest plot visualization of disproportions
#' visualizing the results of `disproportionality_analysis()`, `omega_analysis()`,
#' or any table with an estimate and its limits.
#'
#' @family visualization functions
#' @param disproportionality_df A data frame containing disproportionality metrics, e.g. generated by `disproportionality_analysis()` or `omega_analysis()`. See the details for the columns needed.
#' @param index The estimate to plot: "IC" (default), "ROR", "omega", or the name of any other estimate in `disproportionality_df`.
#' @param row Variable for the rows of the forest plot (default is "drug").
#' @param levs_row Levels for the rows of the forest plot.
#' @param facet_v Variable for vertical facetting (default is "event").
#' @param facet_h Variable for horizontal facetting (default is NA).
#' @param nested Variable indicating if nested plotting is required (default is FALSE). If nested plotting is required the name of the variable should replace FALSE.
#' @param text_size_axis Size of text in the axes (default is 15).
#' @param text_size_legend Size of text in the legend (default is 15).
#' @param text_size_strip Size of text in the axes (default is 15).
#' @param transformation Transformation for the x-axis (default is "identity").
#' @param nested_colors Vector of colors for plot elements.
#' @param custom_threshold Position of the dashed line marking no association. By default 1 for ratios ("ROR", "PRR", "RRR"), 0 for "IC" and "omega", and no line for other estimates.
#' @param dodge Position adjustment for dodging (default is 0.3).
#' @param show_legend Logical indicating whether to show the legend (default is FALSE).
#' @param legend_position Where to place the legend.
#' @param point_size Numeric defining the size of the points, between 0 and 10. Default to 0 scales the size with the log10 of the count of observed (plus 1, so that combinations with 0 or 1 case are still drawn, with the smallest points). If `disproportionality_df` has no count of cases, all points have the same size.
#' @param xcoord_lims Parameter to cut the IC axis. Defaults to NA for auto-setting. It should be in the format c(xmin,xmax)
#'
#' @details
#' For an estimate named in `index`, e.g. "omega", `disproportionality_df` needs:
#' * the estimate, in `omega_median` or `omega`;
#' * its limits, in `omega_lower` and `omega_upper`;
#' * optionally, the signals in `omega_signal`, for the colors (e.g. "not enough
#'   cases", "no SDR", "weak SDR", "SDR"); without it, all estimates have the
#'   same color;
#' * optionally, the number of cases in `D_E` (as in `disproportionality_analysis()`)
#'   or `n111` (as in `omega_analysis()`), for the size of the points.
#'
#' @return A ggplot object representing the forest plot visualization.
#'
#'
#' @export
#' @examples
#' disproportionality_df <- disproportionality_analysis(
#'   drug_selected = "paracetamol",
#'   reac_selected = "overdose",
#'   temp_drug = sample_Drug,
#'   temp_reac = sample_Reac, temp_demo = sample_Demo
#' )
#'
#' render_forest(disproportionality_df)
#'
#' # the results of omega_analysis(), one row per pair of drugs:
#' # render_forest(omega_df, index = "omega", row = "drug2", facet_v = "event")
#'
render_forest <- function(disproportionality_df,
                          index = "IC",
                          row = "substance",
                          levs_row = NA,
                          nested = FALSE,
                          show_legend = TRUE,
                          transformation = "identity",
                          custom_threshold = NA,
                          text_size_legend = 15,
                          text_size_axis = 15,
                          text_size_strip = 15,
                          dodge = .3,
                          nested_colors = NA,
                          facet_v = NA,
                          facet_h = NA,
                          legend_position = "right",
                          point_size = 0,
                          xcoord_lims = NA) {
  cols <- names(disproportionality_df)
  estimate <- intersect(c(paste0(index, "_median"), index), cols)[1]
  if (is.na(estimate) || !all(paste0(index, c("_lower", "_upper")) %in% cols)) {
    stop("`disproportionality_df` has no estimate \"", index, "\" with its limits: it needs the columns ",
      index, "_median (or ", index, "), ", index, "_lower and ", index, "_upper.",
      call. = FALSE
    )
  }
  check_columns(disproportionality_df, row, "disproportionality_df")
  if (length(levs_row) == 1) {
    levs_row <- factor(unique(disproportionality_df[[row]])) %>% droplevels()
  }
  threshold <- if (!is.na(custom_threshold)) {
    custom_threshold
  } else if (index %in% c("ROR", "PRR", "RRR")) {
    1
  } else if (index %in% c("IC", "omega")) {
    0
  } else {
    NA
  }
  disproportionality_df$median <- disproportionality_df[[estimate]]
  disproportionality_df$lower <- disproportionality_df[[paste0(index, "_lower")]]
  disproportionality_df$upper <- disproportionality_df[[paste0(index, "_upper")]]
  # colors by signal, if any
  signal_colors <- c("not enough cases" = "gray25", "no SDR" = "gray", "weak SDR" = "yellow", "SDR" = "red")
  if (paste0(index, "_signal") %in% cols) {
    disproportionality_df$color <- disproportionality_df[[paste0(index, "_signal")]]
    signals <- if (is.factor(disproportionality_df$color)) levels(disproportionality_df$color) else unique(disproportionality_df$color)
    colors <- signal_colors[signals]
    # signals with other names get other colors
    colors[is.na(colors)] <- nested_palette(signals[is.na(colors)])
    names(colors) <- signals
  } else {
    disproportionality_df$color <- index
    colors <- "black"
    # a legend with a single color says nothing (nested plots keep theirs)
    if (nested == FALSE) show_legend <- FALSE
  }
  if (nested != FALSE) {
    disproportionality_df$nested <- disproportionality_df[[nested]]
    colors <- nested_colors
    if (sum(is.na(colors) > 0)) {
      colors <- nested_palette(disproportionality_df[[nested]])
    }
  }
  cases <- intersect(c("D_E", "n111"), cols)[1]
  disproportionality_df$size_of_point <- if (point_size != 0) {
    point_size
  } else if (!is.na(cases)) {
    log10(pmax(disproportionality_df[[cases]], 1) + 1)
  } else {
    1
  }
  # without a threshold, all estimates are equally visible
  disproportionality_df$above <- if (is.na(threshold)) 1 else ifelse((disproportionality_df$lower > threshold) %in% TRUE, 1, .8)

  ggplot(
    data = disproportionality_df, aes(
      x = median, xmin = lower, xmax = upper,
      y = factor(get(row), levels = levs_row)
    )
  ) +
    {
      if (nested == FALSE) {
        geom_linerange(aes(color = color),
          linewidth = 1,
          position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested == FALSE) {
        geom_point(aes(color = color, size = size_of_point),
          position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested != FALSE) {
        geom_linerange(aes(color = nested, alpha = above),
          linewidth = 1,
          position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested != FALSE) {
        geom_point(aes(color = nested, alpha = above, size = size_of_point),
          position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (!is.na(facet_v)) facet_wrap(factor(get(facet_v)) ~ ., labeller = label_wrap_gen(width = 15), ncol = 4)
    } +
    {
      if (!is.na(facet_h)) facet_grid(rows = facet_h, labeller = label_wrap_gen(width = 25), scales = "free", space = "free", switch = "y")
    } +
    {
      if (!is.na(threshold)) geom_vline(xintercept = threshold, linetype = "dashed")
    } +
    xlab(index) +
    ylab("") +
    scale_x_continuous(trans = transformation) +
    theme_bw() +
    scale_alpha_continuous(range = c(0.4, 1), guide = "none") +
    guides(shape = guide_legend(override.aes = list(size = 5))) +
    {
      if (point_size != 0) {
        ggplot2::scale_size(limits = c(0, 10), guide = "none")
      }
    } +
    {
      if (point_size == 0) {
        scale_size_area(guide = "none")
      }
    } +
    {
      if (nested == FALSE) labs(color = "Signal")
    } +
    {
      if (nested != FALSE) labs(color = "Analysis")
    } +
    scale_color_manual(values = colors, drop = FALSE) +
    theme(
      axis.text = element_text(size = text_size_axis),
      strip.placement = "outside", strip.text.y.left = element_text(
        angle = 0,
        size = 7
      ),
      strip.text = element_text(size = text_size_strip),
      legend.position = legend_position,
      legend.justification = "left",
      legend.title = element_blank(),
      legend.text = element_text(size = text_size_legend),
    ) +
    guides(shape = guide_legend(override.aes = list(size = 5))) +
    {
      if (!is.na(xcoord_lims[[1]])) {
        ggplot2::coord_cartesian(xlim = xcoord_lims)
      }
    }
}

#' Disproportionality Analysis for Drug-Event Combinations
#'
#' This function performs a disproportionality analysis for drug-event combinations in the FAERS dataset,
#' calculating various metrics such as the Reporting Odds Ratio (ROR), Proportional Reporting Ratio (PRR),
#' Relative Reporting Ratio (RRR), and Information Component (IC).
#' Contrary to `disproportionality_analysis()`, it calculates the association based on number of reports,
#' and not based on the Drug and Reac database.
#' For a more flexible application of other disproportionality measures,
#' you can look at [this vignette](https://CRAN.R-project.org/package=pvda)
#' of the pvda R package.
#'
#'
#' @family disproportionality functions
#' @param drug_count An integer representing the number of reports for the drug of interest. Default is the length of \code{pids_drug}.
#' @param event_count An integer representing the number of reports for the event of interest. Default is the length of \code{pids_event}.
#' @param drug_event_count An integer representing the number of reports for the drug-event combination. Default is the length of the intersection of \code{pids_drug} and \code{pids_event}.
#' @param tot An integer representing the total number of reports in the dataset. Default is the number of rows in the \code{Demo} table.
#' @param print_results A logical to control whether the results should also be printed, besides being stored in the results.
#' @param ror_method How the reporting odds ratio is calculated: "woolf" (default) or "fisher", more precise with few cases but slower. See the section below.
#' @return This function prints a contingency table and several disproportionality metrics (which are also stored in a list):
#' \itemize{
#'   \item \code{ROR}: Reporting Odds Ratio with confidence intervals.
#'   \item \code{PRR}: Proportional Reporting Ratio with confidence intervals.
#'   \item \code{RRR}: Relative Reporting Ratio with confidence intervals.
#'   \item \code{IC}: Information Component with confidence intervals.
#'   \item \code{IC_gamma}: Gamma distribution-based Information Component with confidence intervals.
#' }
#' With 0 cases the limits of the PRR and RRR cannot be calculated, and are given as "not estimable".
#' @details
#' The function constructs a contingency table for the drug-event combination and computes the following metrics:
#' \describe{
#'   \item{\code{ROR}}{Reporting Odds Ratio, with the method chosen in `ror_method` (see the section below).}
#'   \item{\code{PRR}}{Proportional Reporting Ratio: The expected probability of the event is calculated on the population not having the drug of interest.}
#'   \item{\code{RRR}}{Relative Reporting Ratio: The expected probability of the event is calculated on the entire population.}
#'   \item{\code{IC}}{Information Component: A measure based on Bayesian confidence propagation neural network models. It is the log2 of the shrunk RRR.}
#'   \item{\code{IC_gamma}}{Gamma distribution-based Information Component: the same limits as `IC`, with the median of the gamma distribution as the estimate.}
#' }
#' @inheritSection disproportionality_analysis Reporting odds ratio (ROR)
#' @inheritSection disproportionality_analysis Information component (IC)
#' @importFrom stats qgamma qnorm
#' @export
#' @examples
#' # Example usage
#' disproportionality_comparison(
#'   drug_count = 100, event_count = 50,
#'   drug_event_count = 10, tot = 10000
#' )
#'
disproportionality_comparison <- function(drug_count = length(pids_drug), event_count = length(pids_event),
                                          drug_event_count = length(intersect(pids_drug, pids_event)), tot = nrow(Demo), print_results = TRUE,
                                          ror_method = "woolf") {
  check_option(ror_method, c("woolf", "fisher"), "ror_method")
  check_workspace_defaults(c("drug_count", "event_count", "drug_event_count", "tot"))
  if (any(c(drug_count, event_count, drug_event_count, tot) < 0)) {
    stop("The counts of reports cannot be negative. Please check the provided counts.")
  }
  if (drug_count < drug_event_count) {
    stop("The count of reports recording a drug cannot be lower than the count of reports recording the drug and the event. Please check the provided counts.")
  }
  if (event_count < drug_event_count) {
    stop("The count of reports recording an event cannot be lower than the count of reports recording the drug and the event. Please check the provided counts.")
  }
  if (event_count > tot | drug_count > tot | drug_event_count > tot) {
    stop("The count of total reports cannot be lower than any other provided count. Please check the provided counts.")
  }
  # reports with the drug, the event or both; as.numeric() avoids integer overflow
  drug_or_event <- as.numeric(drug_count) + event_count - drug_event_count
  if (drug_or_event > tot) {
    stop("The provided counts are impossible: ", drug_or_event, " reports would record the drug, the event or both, more than the total of ",
      tot, ". Please check the provided counts.",
      call. = FALSE
    )
  }
  tab <- as.matrix(data.table(
    E = c(drug_event_count, event_count - drug_event_count),
    nE = c(drug_count - drug_event_count, tot - event_count - (drug_count - drug_event_count))
  ))
  rownames(tab) <- c("D", "nD")
  drug_count <- as.numeric(drug_count)
  event_count <- as.numeric(event_count)
  ror <- ror_estimate(tab["D", "E"], tab["D", "nE"], tab["nD", "E"], tab["nD", "nE"], ror_method)
  ic <- ic_estimate(drug_event_count, drug_count, event_count, tot)
  prr <- pvda::prr(drug_event_count, drug_count, event_count - drug_event_count, tot - drug_count)
  gamma_lower <- log2(stats::qgamma(
    p = .025,
    shape = drug_event_count + 0.5,
    rate = ((drug_count * event_count) / tot) + 0.5
  ))
  gamma_median <- log2(stats::qgamma(
    p = .5,
    shape = drug_event_count + 0.5,
    rate = ((drug_count * event_count) / tot) + 0.5
  ))
  gamma_upper <- log2(stats::qgamma(
    p = .975,
    shape = drug_event_count + 0.5,
    rate = ((drug_count * event_count) / tot) + 0.5
  ))
  RRR_median <- drug_event_count / ((drug_count * event_count) / tot)
  RRR_lower <- (drug_event_count) / (drug_count * event_count / tot) * exp(stats::qnorm(.025) * sqrt(1 / drug_event_count - 1 / drug_count + 1 / event_count - 1 / tot))
  RRR_upper <- (drug_event_count) / (drug_count * event_count / tot) * exp(stats::qnorm(.975) * sqrt(1 / drug_event_count - 1 / drug_count + 1 / event_count - 1 / tot))
  ROR <- format_estimate(ror$ROR_median, ror$ROR_lower, ror$ROR_upper)
  PRR <- format_estimate(prr$prr, prr$prr2.5, prr$prr97.5)
  RRR <- format_estimate(RRR_median, RRR_lower, RRR_upper)
  IC <- format_estimate(ic$IC_median, ic$IC_lower, ic$IC_upper)
  IC_gamma <- paste0(round(gamma_median, 2), " (", round(gamma_lower, 2), "-", round(gamma_upper, 2), ")")
  if (print_results) {
    print(tab)
    cat("\n")
    cat("\n")
    cat(paste0("ROR = ", ROR, "\n"))
    cat(paste0("PRR = ", PRR, "\n"))
    cat(paste0("RRR = ", RRR, "\n"))
    cat(paste0("IC = ", IC, "\n"))
    cat(paste0("IC_gamma = ", IC_gamma))
  }
  results <- list("ROR" = ROR, "PRR" = PRR, "RRR" = RRR, "IC" = IC, "IC_gamma" = IC_gamma)
}


#' Disproportionality Time Trend for a Drug-Event Combination
#'
#' This function calculates the disproportionality time trend for a given drug-event combination.
#' Check `disproportionality_analysis()` for more options to address biases.
#' Its results can be visualized using `plot_disproportionality_trend()`.
#' @family disproportionality functions
#' @inheritParams descriptive
#' @inheritParams disproportionality_analysis
#' @param drug_selected Drug selected
#' @param reac_selected Event selected
#' @param temp_demo Demo dataset. Its reports, within `restriction`, make up the total. Defaults to `Demo`. Can be set to `sample_Demo` for testing. It also gives the period, except for quarters.
#' @param temp_demo_supp Data frame containing supplementary demographic data, and in particular the quarter. Defaults to `Demo_supp\[, .(primaryid, quarter)\]`.
#' @param time_granularity Character string specifying the time granularity. Options are "year", "quarter", or "month". Defaults to "year".
#' @param cumulative Logical indicating whether to calculate cumulative values. Defaults to `TRUE`.
#' @param min_2004 Logical indicating whether to start the analysis only from 2004, year of the FDA AERS first implementation. Defaults to `TRUE`.
#' @param minimum_cases Minimum number of cases for a period to count in the Bonferroni correction (default is 3): the p-values are multiplied by the number of periods with at least this many cases, or left as they are if there are none.
#'
#' @return A data frame containing the disproportionality results over time, including:
#' \item{period}{Time period. Default is 'year'. Other values are 'quarter' and 'month'. When using 'quarter' Demo_supp is required}
#' \item{TOT}{Total number of reports}
#' \item{D_E}{Number of reports with both drug and event}
#' \item{D_nE}{Number of reports with the drug but not the event}
#' \item{D}{Total number of reports with the drug}
#' \item{nD_E}{Number of reports with the event but not the drug}
#' \item{E}{Total number of reports with the event}
#' \item{nD_nE}{Number of reports with neither the drug nor the event}
#' \item{ROR_median}{Reporting odds ratio (ROR) median}
#' \item{ROR_lower}{ROR lower bound (2.5%)}
#' \item{ROR_upper}{ROR upper bound (97.5%)}
#' \item{p_value}{p-value of the ROR, from the method chosen in `ror_method`}
#' \item{p_value_bonferroni}{p-value after the Bonferroni correction}
#' \item{Bonferroni}{Logical: is the ROR still significant after the Bonferroni correction, i.e. ROR_lower above 1 and p_value_bonferroni below 0.05?}
#' \item{IC_median}{Information component (IC) median}
#' \item{IC_lower}{IC lower bound}
#' \item{IC_upper}{IC upper bound}
#' \item{label_ROR}{Formatted ROR label}
#' \item{label_IC}{Formatted IC label}
#'
#' @importFrom dplyr distinct
#' @importFrom purrr map map2
#' @details
#' The function processes the provided data to calculate the reporting odds ratio (ROR) and the information component (IC) for the specified drug-event combination over time.
#'
#' @inheritSection disproportionality_analysis Reporting odds ratio (ROR)
#' @inheritSection disproportionality_analysis Information component (IC)
#' @examples
#' drug_selected <- "paracetamol"
#' reac_selected <- "overdose"
#' result <- disproportionality_trend(drug_selected, reac_selected,
#'   temp_drug = sample_Drug, temp_reac = sample_Reac, temp_demo = sample_Demo,
#'   temp_demo_supp = sample_Demo_supp[, .(primaryid, quarter)]
#' )
#' @export
disproportionality_trend <- function(
  drug_selected, reac_selected,
  temp_drug = Drug, temp_reac = Reac,
  temp_demo = Demo, temp_demo_supp = Demo_supp[, .(primaryid, quarter)],
  meddra_level = "pt",
  drug_level = "substance",
  restriction = "none",
  time_granularity = "year",
  cumulative = TRUE,
  min_2004 = TRUE,
  minimum_cases = 3,
  ror_method = "woolf",
  drug_role = c("PS", "SS", "I")
) {
  check_option(ror_method, c("woolf", "fisher"), "ror_method")
  check_option(time_granularity, c("year", "quarter", "month"), "time_granularity")
  check_workspace_defaults(c("temp_drug", "temp_reac", "temp_demo"))
  restricted <- is_restricted(restriction)
  temp_drug <- select_drug_role(temp_drug, drug_role)
  # keep only the needed columns: this also makes a copy, so adding `period`
  # below does not modify the caller's Demo by reference
  temp_demo <- temp_demo[, .(primaryid, init_fda_dt, fda_dt)]
  total_reports(temp_demo, temp_reac, restriction)
  if (restricted) {
    temp_drug <- temp_drug[temp_drug$primaryid %in% restriction] %>% droplevels()
    temp_reac <- temp_reac[temp_reac$primaryid %in% restriction] %>% droplevels()
    temp_demo <- temp_demo[temp_demo$primaryid %in% restriction] %>% droplevels()
  }
  if (time_granularity == "year") {
    temp_demo <- temp_demo[, period := as.numeric(substr(
      ifelse(is.na(init_fda_dt),
        fda_dt, init_fda_dt
      ),
      1, 4
    ))]
    if (min_2004 == TRUE) {
      temp_demo <- temp_demo[, `:=`(period, ifelse(period < 2004, 2004, period))]
    }
  } else if (time_granularity == "quarter") {
    check_workspace_defaults("temp_demo_supp")
    # one row per report: Demo_supp has several when a report has several
    # sources (rpsr_cod). This also makes a copy, so the caller's table is not
    # modified by reference
    temp_demo <- unique(temp_demo_supp[temp_demo_supp$primaryid %in% temp_demo$primaryid, .(primaryid, period = quarter)]) %>% droplevels()
  } else if (time_granularity == "month") {
    temp_demo <- temp_demo[, period := as.numeric(substr(
      ifelse(is.na(init_fda_dt), fda_dt, init_fda_dt), 1, 6
    ))]
    if (min_2004 == TRUE) {
      temp_demo <- temp_demo[, `:=`(period, ifelse(period < 200401, 200401, period))]
    }
  }
  temp_demo <- temp_demo[, .(primaryid, period)][, .(pids = list(primaryid)), by = "period"]
  # change MedDRA level if requested and possible
  if (meddra_level != "pt") {
    check_workspace_object("MedDRA")
    temp_reac <- MedDRA[, c(meddra_level, "pt"), with = FALSE][temp_reac, on = "pt"]
  }
  temp_reac <- temp_reac[, c(meddra_level, "primaryid"), with = FALSE] %>% dplyr::distinct()
  temp_drug <- temp_drug[, c(drug_level, "primaryid"), with = FALSE] %>% dplyr::distinct()
  temp_demo <- temp_demo[, TOT := unlist(purrr::map(pids, \(x) length(x)))]
  pids_d <- unique(temp_drug[get(drug_level) %in% drug_selected]$primaryid)
  pids_r <- unique(temp_reac[get(meddra_level) %in% reac_selected]$primaryid)
  results <- temp_demo
  results <- results[, pids_drug := purrr::map(pids, \(x) intersect(pids_d, x))]
  results <- results[, pids_reac := purrr::map(pids, \(x) intersect(pids_r, x))]
  results <- results[, D_E := as.numeric(purrr::map2(pids_drug, pids_reac, \(x, y)length(intersect(x, y))))]
  results <- results[, D_nE := as.numeric(purrr::map2(pids_drug, pids_reac, \(x, y)length(setdiff(x, y))))]
  results <- results[, D := D_E + D_nE]
  results <- results[, nD_E := as.numeric(purrr::map2(pids_reac, pids_drug, \(x, y)length(setdiff(x, y))))]
  results <- results[, E := D_E + nD_E]
  results <- results[, nD_nE := TOT - (D_E + D_nE + nD_E)]
  results <- results[order(period)]
  if (cumulative == TRUE) {
    results <- results[, cum_D_E := Reduce(function(x, y) sum(x[[1]], y), D_E, accumulate = TRUE)]
    results <- results[, cum_D_nE := Reduce(function(x, y) sum(x[[1]], y), D_nE, accumulate = TRUE)]
    results <- results[, cum_D := Reduce(function(x, y) sum(x[[1]], y), D, accumulate = TRUE)]
    results <- results[, cum_nD_E := Reduce(function(x, y) sum(x[[1]], y), nD_E, accumulate = TRUE)]
    results <- results[, cum_E := Reduce(function(x, y) sum(x[[1]], y), E, accumulate = TRUE)]
    results <- results[, cum_nD_nE := Reduce(function(x, y) sum(x[[1]], y), nD_nE, accumulate = TRUE)]
    results <- results[, cum_TOT := Reduce(function(x, y) sum(x[[1]], y), TOT, accumulate = TRUE)]
    results <- results[, .(period, TOT = cum_TOT, D_E = cum_D_E, D_nE = cum_D_nE, D = cum_D, nD_E = cum_nD_E, E = cum_E, nD_nE = cum_nD_nE)]
  }
  results <- results[, c("ROR_median", "ROR_lower", "ROR_upper", "p_value") := ror_estimate(D_E, D_nE, nD_E, nD_nE, ror_method)]
  results <- results[, p_value_bonferroni := pmin(1, p_value * max(1, sum(D_E >= minimum_cases)))]
  results <- results[, Bonferroni := ROR_lower > 1 & p_value_bonferroni < 0.05]
  results <- results[, c("IC_median", "IC_lower", "IC_upper") := ic_estimate(D_E, D, E, TOT)]
  results <- results[, label_ROR := paste0(format_estimate(ROR_median, ROR_lower, ROR_upper), " [", D_E, "]")]
  results <- results[, label_IC := paste0(format_estimate(IC_median, IC_lower, IC_upper), " [", D_E, "]")]
  return(results[])
}

#' Plot Disproportionality Trend
#'
#' This function plots the disproportionality trend over time for a given metric.
#' Visualizes the results of`disproportionality_trend()`.
#'
#' @family visualization functions
#' @param disproportionality_trend_results Data frame containing the results from the `disproportionality_trend` function.
#' @param metric Character string specifying the metric to plot. Options are "IC" (information component) or "ROR" (reporting odds ratio). Defaults to "IC".
#' @param time_granularity Character string specifying the time frame. It is recommended to use the same specified in the 'disproportionality_trend' function. Default is "year". Alternatives are "quarter" and "month".
#'
#' @return A ggplot object representing the disproportionality trend plot for the specified metric.
#' @details
#' The function creates a plot to visualize the disproportionality trend of a drug-event combination over time. Depending on the selected metric, it plots either the information component (IC) or the reporting odds ratio (ROR) with corresponding confidence intervals.
#'
#' @examples
#' drug_selected <- "paracetamol"
#' reac_selected <- "overdose"
#' trend_results <- disproportionality_trend(drug_selected, reac_selected,
#'   temp_drug = sample_Drug,
#'   temp_reac = sample_Reac,
#'   temp_demo = sample_Demo,
#'   temp_demo_supp = sample_Demo_supp[
#'     , .(primaryid, quarter)
#'   ]
#' )
#' plot_disproportionality_trend(trend_results, metric = "IC")
#'
#' @export
plot_disproportionality_trend <- function(disproportionality_trend_results, metric = "IC", time_granularity = "year") {
  check_option(metric, c("IC", "ROR"), "metric")
  check_option(time_granularity, c("year", "quarter", "month"), "time_granularity")
  if (time_granularity == "month") {
    # period is year and month as yyyymm, e.g. 200401
    disproportionality_trend_results$period <- as.Date(paste0(disproportionality_trend_results$period, "01"), format = "%Y%m%d")
  }
  if (is.null(disproportionality_trend_results$nested)) {
    disproportionality_trend_results$nested <- "default"
  }

  disproportionality_trend_results$median <- disproportionality_trend_results[, get(paste0(metric, "_median"))]
  disproportionality_trend_results$lower <- disproportionality_trend_results[, get(paste0(metric, "_lower"))]
  disproportionality_trend_results$upper <- disproportionality_trend_results[, get(paste0(metric, "_upper"))]
  disproportionality_trend_results[, color := ifelse(metric == "IC" & lower > 0 | metric == "ROR" & lower > 1, "signal", "no-signal")]

  plot <- ggplot(disproportionality_trend_results)
  for (n in 1:length(unique(disproportionality_trend_results$nested))) {
    df_temp <- disproportionality_trend_results[nested == unique(disproportionality_trend_results$nested)[[n]]]
    plot <- plot +
      geom_pointrange(
        aes(
          x = period, y = median,
          ymin = lower, ymax = upper,
          fill = color, size = D_E
        ),
        fatten = ifelse(time_granularity == "month", 0.3, 1),
        show.legend = FALSE,
        data = df_temp, shape = 21
      ) +
      ylab(metric) +
      scale_fill_manual(values = c(
        `no-signal` = "gray",
        signal = "red"
      )) +
      theme(legend.title = element_blank())
  }
  plot <- plot +
    geom_line(aes(x = period, y = median, color = nested, group = nested),
      linetype = "dashed",
      data = disproportionality_trend_results
    ) +
    theme_bw() + xlab("")
  return(plot)
}
#' Format Input for Disproportionality Analysis
#'
#' This function formats the input of drug and reac selected for disproportionality analysis.
#' It ensures the input is in the correct list format and processes it
#' to meet specific structural requirements, allowing the researcher for a greater freedom in calling the function.
#'
#' @param input A list or an object that can be converted to a list (specifically, drug_selected and reac_selected).
#'
#' @details
#' Terms can be collapsed in named groups with `list("TGA" = list("aripiprazole",
#' "brexpiprazole"))` or with `c("TGA" = list("aripiprazole", "brexpiprazole"))`.
#' With `c()`, R itself renames the terms "TGA1", "TGA2", and so on. Names
#' numbered in this way (from 1, consecutive) are therefore put back in one
#' group, with a message. If they are instead separate groups, such as
#' "vitamin b1" and "vitamin b2", give each as a list:
#' `list("vitamin b1" = list("thiamine"), "vitamin b2" = list("riboflavin"))`.
#'
#' @return A formatted list of drugs or events suitable for disproportionality analysis
#' @export
#' @examples
#' input <- format_input_disproportionality(c("TGA" = list(
#'   "aripiprazole",
#'   "brexpiprazole",
#'   "cariprazine"
#' )))
#'
format_input_disproportionality <- function(input) {
  t <- input
  # factors (e.g. a column of Drug or Reac) would be matched by their integer codes
  if (is.factor(t)) {
    t <- as.character(t)
  }
  if (!is.list(t)) {
    t <- as.list(t)
  }
  # in a partly named list, the unnamed terms are named after themselves
  if (!is.null(names(t))) {
    unnamed <- which(is.na(names(t)) | names(t) == "")
    names(t)[unnamed] <- vapply(t[unnamed], \(x) as.character(unlist(x))[1], character(1))
  }
  # a flat list with names, e.g. from c("TGA" = list("a", "b"))
  if (!is.null(names(t)) && all(vapply(t, \(x) is.atomic(x) && length(x) == 1L, logical(1)))) {
    # groups in the order given, not alphabetical
    groups <- undo_c_numbering(names(t))
    t <- split(unname(t), factor(groups, levels = unique(groups)))
  }
  t1 <- t
  for (n in 1:length(t)) {
    if (is.character(t[n][[1]])) {
      t1[n] <- list(transpose(t[n]))
    }
  }
  t <- t1
  if (is.null(names(t))) {
    t <- purrr::list_flatten(t1)
    names(t) <- unlist(t)
  }
  return(t)
}


#' Tailor Disproportionality Threshold
#'
#' This function analyzes a data frame of disproportionality metrics and categorizes signals based on specified thresholds.
#' @inheritParams disproportionality_analysis
#' @param disproportionality_df A data frame containing disproportionality metrics. Generated by disproportionality_analysis.
#' @param minimum_cases An integer specifying the minimum number of cases required to consider the signal. Defaults to 3.
#' @param log2_threshold A numeric value specifying the threshold for the Information Component (IC) signal. Defaults to 0.
#' @param frequentist_threshold A numeric value specifying the threshold for the Reporting Odds Ratio (ROR) signal. Defaults to 1.
#' @param multiple_comparison A logical value indicating whether to apply multiple comparison adjustments (e.g., Bonferroni correction). Defaults to TRUE.
#'
#' @return A copy of the data frame with the columns `ROR_signal` and `IC_signal`, categorizing the signals based on the provided thresholds.
#'
#' @details
#' The function categorizes signals into four levels:
#' - "not enough cases": when the number of cases is less than `minimum_cases`.
#' - "no SDR": when the signal does not meet the specified threshold.
#' - "weak SDR": when the signal disappear under multiple comparison adjustments.
#' - "SDR": when the signal remain after multiple comparison.
#' @export
#' @examples
#' disproportionality_df <- disproportionality_analysis(
#'   drug_selected = "paracetamol",
#'   reac_selected = "headache",
#'   temp_drug = sample_Drug,
#'   temp_reac = sample_Reac, temp_demo = sample_Demo
#' )
#'
#' disproportionality_df <- tailor_disproportionality_threshold(disproportionality_df,
#'   minimum_cases = 5
#' )
tailor_disproportionality_threshold <- function(disproportionality_df, minimum_cases = 3,
                                                log2_threshold = 0, frequentist_threshold = 1,
                                                multiple_comparison = TRUE) {
  results <- data.table::copy(disproportionality_df)
  results[, ROR_signal := "not enough cases"]
  results[D_E >= minimum_cases, ROR_signal := "no SDR"]
  results[D_E >= minimum_cases & ROR_lower > frequentist_threshold & multiple_comparison == FALSE, ROR_signal := "SDR"]
  results[D_E >= minimum_cases & ROR_lower > frequentist_threshold & multiple_comparison == TRUE, ROR_signal := "weak SDR"]
  results[D_E >= minimum_cases & ROR_lower > frequentist_threshold & multiple_comparison == TRUE & Bonferroni == TRUE, ROR_signal := "SDR"]

  results <- results[, IC_signal := ifelse(D_E < minimum_cases, "not enough cases",
    ifelse(IC_lower <= log2_threshold,
      "no SDR",
      "SDR"
    )
  )]
  results <- results[, ROR_signal := factor(ROR_signal, levels = c("not enough cases", "no SDR", "weak SDR", "SDR"), ordered = TRUE)]
  results <- results[, IC_signal := factor(IC_signal, levels = c("not enough cases", "no SDR", "SDR"), ordered = TRUE)]
  results[]
}

#' Render a Forest Plot Table from Disproportionality Data
#'
#' This function takes a data frame containing disproportionality analysis results
#' and generates a forest plot table using the `forestplot` package. It highlights
#' results with lower confidence intervals greater than zero in red.
#'
#' @param disproportionality_df A `data.table` containing the following columns:
#'   - `nested`: Type of analysis (e.g., "Crude", "Adjusted")
#'   - `D_E`: Observed count
#'   - `expected`: Expected count
#'   - `IC_median`: Median Information Component
#'   - `IC_lower`: Lower bound of the 95% confidence interval
#'   - `IC_upper`: Upper bound of the 95% confidence interval
#'
#' @return A `forestplot` object representing the forest plot table.
#'
#' @details
#' The function:
#' - Formats the input data for display
#' - Highlights rows with significant IC values (lower CI > 0) in red
#' - Adds horizontal lines and zebra striping for readability
#' - Sets custom x-axis ticks and labels
#'
#' @import data.table
#' @importFrom forestplot forestplot fpDrawCircleCI fp_set_style fp_add_lines fp_add_header fp_set_zebra_style
#' @importFrom grid gpar
#'
#' @examples
#' df <- data.table(
#'   nested = c("Crude", "Adjusted"),
#'   D_E = c(10, 8),
#'   expected = c(5.5, 6.2),
#'   IC_median = c(1.2, 0.8),
#'   IC_lower = c(0.5, -0.2),
#'   IC_upper = c(1.9, 1.3)
#' )
#' render_forest_table(df)
#'
#' @export

render_forest_table <- function(disproportionality_df) {
  data <- disproportionality_df[, .(
    Analysis = nested, Observed = D_E, Expected = round(expected),
    `IC (95% CI)` = paste0(
      round(IC_median, 1),
      " (", round(IC_lower, 1),
      " ; ", round(IC_upper, 1), ")"
    ),
    mean = IC_median, lower = IC_lower, upper = IC_upper
  )]
  data <- rbind(data[Analysis == "Crude"], data[Analysis != "Crude"])
  line_before_last <- as.character(nrow(data) + 2)

  # Create color vector based on condition
  fn_list <- lapply(rbind(data[Analysis == "Crude"], data[Analysis != "Crude"])$lower, function(lwr) {
    if (lwr > 0) {
      # Red circle and red line
      function(..., clr.line, clr.marker) {
        fpDrawCircleCI(..., clr.line = "red", clr.marker = "red")
      }
    } else {
      # Default black circle and black line
      function(..., clr.line, clr.marker) {
        fpDrawCircleCI(..., clr.line = "royalblue", clr.marker = "royalblue")
      }
    }
  })
  x_min <- min(data$lower, na.rm = TRUE)
  x_max <- max(data$upper, na.rm = TRUE)
  x_ticks <- pretty(c(max(-6, x_min), min(6, x_max)), n = 5)
  table <- data |>
    forestplot(
      labeltext = c(Analysis, Observed, Expected, `IC (95% CI)`),
      clip = c(-6, 6),
      vertices = TRUE,
      boxsize = .1,
      xticks = x_ticks,
      xlab = "Information Component",
      fn.ci_norm = fn_list,
      hrzl_lines =
        stats::setNames(
          list(gpar(lwd = 2, col = "black")),
          line_before_last
        )
    ) |>
    fp_set_style(hrz_lines = "#999999") |>
    fp_add_lines(h_2 = gpar(lty = 2)) |>
    fp_add_header(
      Analysis = c("Analysis"),
      Observed = c("Observed (N)"),
      Expected = c("Expected (N)"),
      `IC (95% CI)` = c("IC (95% CI)")
    ) |>
    fp_set_zebra_style("#F5F9F9")
  return(table)
}
