#' Perform time-to-onset analysis for drug-event associations
#'
#' This function conducts a time-to-onset analysis for associations between drugs and events based on user-specified parameters.
#' @param drug_selected A list of drugs for analysis. Can be a list of lists (to collapse terms together).
#' @param reac_selected A list of adverse events for analysis. Can be a list of lists (to collapse terms together).
#' @param drug_data Data table containing drug data (default is Drug).
#' @param reac_data Data table containing reaction data (default is Reac).
#' @param ther_data Data table containing therapy and temporal data (default is Ther).
#' @param meddra_level The desired MedDRA level for analysis (default is "pt").
#' @param drug_level The desired drug level for analysis (default is "substance").
#' @param restriction Primary IDs to consider for analysis (default is "none", which includes the entire population). If set to Demo\[!RB_duplicates_only_susp\]$primaryid, for example, allows to exclude probable duplicates according to one of the deduplication algorithms (rule-based, less reliable than probabilistic models: see [sample_Demo]). An empty vector (e.g. from a filter that matched no reports) gives an error.
#' @param minimum_cases The minimum number of cases required for the analysis (default is 3).
#' @param max_TTO The maximum time to onset considered in the analysis, in days (default is 365).
#' @param test The two-sample goodness of fit test to apply for TTO analysis. Choices are AD (Anderson-Darling test - default) and KS (Kolmogorov-Smirnov test).
#' @param drug_role Roles of the drugs to consider, for the cases and the other reports of the drug: primary suspect ("PS"), secondary suspect ("SS"), interacting ("I") and concomitant ("C"). Default to `c("PS", "SS", "I")`, always used for the other reports of the event.
#' @param temp_drug,temp_reac,temp_ther Deprecated: use the arguments ending in `_data`, e.g. `drug_data`.
#'
#' @return A data.table containing results of the time-to-onset analysis, including drug-event associations, test statistics, and p-values, in the order given in `drug_selected` and `reac_selected` (drugs within events).
#'   `D_event` and `p_event` compare the cases with the other reports of the event, `D_drug` and `p_drug` with the other reports of the drug.
#'   With the AD test they are `NA` if there are no other reports to compare with, or fewer cases than `minimum_cases`.
#'
#' @section Random permutations:
#' The p-values of the AD test come from random permutations, so they change
#' slightly at each run. Use [set.seed()] before the analysis to always obtain
#' the same values. The KS test does not use random permutations.
#'
#' @details
#' A report can have more than one time to onset (TTO): one for each drug, and
#' sometimes several for the same drug. Each report gets a single TTO:
#' * for the cases and the other reports of the drug, the longest TTO of the
#'   drug, i.e., from its first exposure;
#' * for the other reports of the event, the shortest among the TTOs of the
#'   suspected and interacting drugs (`role_cod` in `PS`, `SS` and `I`), each of
#'   which is its longest TTO. Concomitant drugs are not considered.
#'
#' @importFrom dplyr distinct
#' @importFrom stats ks.test
#' @importFrom twosamples ad_test
#' @examples
#' # This is just an example of how to use the function,
#' # as sample_Data has only little information about time to onset.
#' df <- time_to_onset_analysis(
#'   drug_selected = "skin care",
#'   reac_selected = list("skin affection" = list(
#'     "dry skin",
#'     "skin burning sensation",
#'     "skin irritation",
#'     "erythema",
#'     "rash macular",
#'     "acne",
#'     "skin haemorrhage"
#'   )),
#'   drug_data = sample_Drug, reac_data = sample_Reac,
#'   ther_data = sample_Ther
#' )
#'
#' @seealso
#' \code{\link{ks.test}} for information about the Kolmogorov-Smirnov test.
#'
#' @references
#' Van Holle, L., Zeinoun, Z., Bauchau, V. and Verstraeten, T. (2012), Using time-to-onset for detecting safety signals in spontaneous reports of adverse events following immunization: a proof of concept study. Pharmacoepidemiol Drug Saf, 21: 603-610. https://doi.org/10.1002/pds.3226
#'
#' Scholl JHG, van Hunsel FPAM, Hak E, van Puijenbroek EP. Time to onset in statistical signal detection revisited: A follow-up study in long-term onset adverse drug reactions. Pharmacoepidemiology and Drug Safety. 2019;28:1283–9.
#'
#' @export
time_to_onset_analysis <- function(
  drug_selected, reac_selected,
  drug_data = Drug, reac_data = Reac,
  ther_data = Ther,
  meddra_level = "pt",
  drug_level = "substance",
  restriction = "none",
  minimum_cases = 3,
  max_TTO = 365,
  test = "AD",
  drug_role = c("PS", "SS", "I"),
  temp_drug, temp_reac, temp_ther
) {
  use_renamed_arguments()
  check_option(test, c("AD", "KS"), "test")
  check_workspace_defaults(c("drug_data", "reac_data", "ther_data"))
  restricted <- is_restricted(restriction)
  all_drugs <- drug_data
  drug_data <- select_drug_role(drug_data, drug_role)

  # reformat drug and reac input
  drug_selected <- format_input_disproportionality(drug_selected)
  reac_selected <- format_input_disproportionality(reac_selected)

  # print warning if any drug or reaction selected was not found
  check_terms_found(drug_selected, unique(drug_data[[drug_level]]), paste("drugs with role", paste(drug_role, collapse = ", ")))
  check_terms_found(reac_selected, unique(reac_data[[meddra_level]]), "events")
  if (restricted) {
    drug_data <- drug_data[drug_data$primaryid %in% restriction] %>% droplevels()
    reac_data <- reac_data[reac_data$primaryid %in% restriction] %>% droplevels()
  }
  ##
  ther_data <- ther_data[, .(primaryid, drug_seq, time_to_onset)][
    !is.na(time_to_onset) & time_to_onset >= 0 & time_to_onset <= max_TTO
  ]

  # TTO of each report for the other reports of the event: each suspected or
  # interacting drug takes its longest TTO (from first exposure), and the
  # report takes the shortest of these (the drug started last)
  tto_report <- ther_data[
    all_drugs[role_cod %in% c("PS", "SS", "I"), c("primaryid", "drug_seq", drug_level), with = FALSE],
    on = c("primaryid", "drug_seq"), nomatch = NULL
  ][
    , .(time_to_onset = max(time_to_onset)),
    by = c("primaryid", drug_level)
  ][
    , .(time_to_onset = min(time_to_onset)),
    by = "primaryid"
  ]

  if (meddra_level != "pt") {
    check_workspace_object("MedDRA")
    reac_data <- MedDRA[, c(meddra_level, "pt"), with = FALSE][reac_data, on = "pt"]
  }

  # consider reac groupings
  df_custom <- data.table(
    custom = rep(names(reac_selected), lengths(reac_selected)),
    meddra_level = unlist(reac_selected)
  )
  colnames(df_custom) <- c("custom", meddra_level)
  reac_data <- df_custom[reac_data, on = meddra_level, allow.cartesian = TRUE]
  reac_selected <- names(reac_selected)

  # consider drug groupings
  df_custom <- data.table(
    custom = rep(names(drug_selected), lengths(drug_selected)),
    substance = unlist(drug_selected)
  )
  colnames(df_custom) <- c("custom", drug_level)
  drug_data <- df_custom[drug_data, on = drug_level, allow.cartesian = TRUE]
  drug_selected <- names(drug_selected)

  drug_data <- ther_data[
    drug_data[, c("primaryid", "custom", "drug_seq")],
    on = c("primaryid", "drug_seq")
  ][
    !is.na(time_to_onset)
  ]
  reac_data <- tto_report[
    reac_data[, c("primaryid", "custom"), with = FALSE],
    on = "primaryid"
  ][
    # the cases do not need a suspected or interacting drug
    !is.na(time_to_onset) | primaryid %in% drug_data$primaryid
  ]

  #
  drug_data <- drug_data[, c("custom", "primaryid", "time_to_onset"), with = FALSE] %>% dplyr::distinct()
  drug_data <- drug_data[, .(time_to_onset = max(time_to_onset)), by = c("custom", "primaryid")]
  reac_data <- reac_data[, c("custom", "primaryid", "time_to_onset"), with = FALSE] %>% dplyr::distinct()
  reac_data <- reac_data[, .(time_to_onset = min(time_to_onset)), by = c("custom", "primaryid")]
  temp_drug1 <- drug_data[custom %in% drug_selected][, .(primaryid_substance = list(primaryid), ttos = list(time_to_onset)), by = "custom"]
  temp_reac1 <- reac_data[custom %in% reac_selected][, .(primaryid_event = list(primaryid), ttos = list(time_to_onset)), by = "custom"]
  colnames(temp_reac1) <- c("event", "primaryid_event", "ttos_event")
  colnames(temp_drug1) <- c("substance", "primaryid_substance", "ttos_drug")
  results <- setDT(expand.grid("substance" = unlist(drug_selected), "event" = unlist(reac_selected)))
  # in the order given by the user (drugs within events)
  results <- temp_drug1[results, on = "substance"]
  results <- temp_reac1[results, on = "event"]
  setcolorder(results, c("substance", "event", "primaryid_substance", "ttos_drug", "primaryid_event", "ttos_event"))
  results[, substance := as_type_of(substance, temp_drug1$substance)]
  results[, event := as_type_of(event, temp_reac1$event)]
  results <- results[, D_E := map2(primaryid_substance, primaryid_event, \(x, y) x %in% y)]
  results <- results[, D_E := map2(ttos_drug, D_E, \(x, y) x[y])]
  results <- results[, D_nE := map2(primaryid_substance, primaryid_event, \(x, y) !x %in% y)]
  results <- results[, D_nE := map2(ttos_drug, D_nE, \(x, y) x[y])]
  results <- results[, nD_E := map2(primaryid_event, primaryid_substance, \(x, y) !x %in% y)]
  results <- results[, nD_E := map2(ttos_event, nD_E, \(x, y) x[y & !is.na(x)])]

  #### Perform test
  if (test == "AD") {
    results <- results[lengths(D_E) > 0]
    results <- results[, ad_event := map2(D_E, nD_E, ad_test_or_na)]
    results <- results[, ad_drug := map2(D_E, D_nE, ad_test_or_na)]
    results <- results[, index := .I]
    results <- results[, D_event := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ad_event[[x]][[1]], NA))]
    results <- results[, p_event := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ad_event[[x]][[2]], NA))]
    results <- results[, D_drug := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ad_drug[[x]][[1]], NA))]
    results <- results[, p_drug := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ad_drug[[x]][[2]], NA))]
    results <- results[, n_cases_with_tto := lengths(D_E)]
    results <- results[, summary := map2(index, D_E, \(x, y) list(summary(unlist(y))))]
    results <- results[, min := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[1]])]
    results <- results[, Q1 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[2]])] ## TO DO
    results <- results[, Q2 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[3]])]
    results <- results[, mean := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[4]])]
    results <- results[, Q3 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[5]])]
    results <- results[, max := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[6]])]
  }

  if (test == "KS") {
    results <- results[lengths(D_E) > 0]
    results <- results[lengths(nD_E) > 0]
    results <- results[, ks_event := map2(D_E, nD_E, \(x, y) stats::ks.test(unlist(x), unlist(y),
      alternative = "two.sided", exact = FALSE
    ))]
    results <- results[lengths(D_nE) > 0]
    results <- results[, ks_drug := map2(D_E, D_nE, \(x, y) stats::ks.test(unlist(x), unlist(y),
      alternative = "two.sided", exact = FALSE
    ))]
    results <- results[, index := .I]
    results <- results[, D_event := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ks_event[[x]][[1]], NA))]
    results <- results[, p_event := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ks_event[[x]][[2]], NA))]
    results <- results[, D_drug := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ks_drug[[x]][[1]], NA))]
    results <- results[, p_drug := purrr::map2_dbl(index, D_E, \(x, y) ifelse(length(unlist(y)) >= minimum_cases, ks_drug[[x]][[2]], NA))]
    results <- results[, n_cases_with_tto := lengths(D_E)]
    results <- results[, summary := map2(index, D_E, \(x, y) list(summary(unlist(y))))]
    results <- results[, min := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[1]])]
    results <- results[, Q1 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[2]])] ## TO DO
    results <- results[, Q2 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[3]])]
    results <- results[, mean := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[4]])]
    results <- results[, Q3 := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[5]])]
    results <- results[, max := purrr::map2_dbl(index, D_E, \(x, y) summary(unlist(y))[[6]])]
  }
  return(results[])
}

#' Plot Kolmogorov-Smirnov (KS) plot
#'
#' This function generates a KS plot for comparing two distributions using the
#' Kolmogorov-Smirnov statistic.
#'
#' @param results_tto_analysis The results of the time-to-event analysis.
#' @param RG Specifies whether the drug-event combination of interest should be compared with other reports of the "drug" or of the "event".
#'
#' @return A ggplot object representing the KS plot.
#'
#' @importFrom stats ecdf
#' @details
#' The function takes the results of a time-to-event analysis and compares
#' two distributions based on the specified type of data (drug or event).
#' It uses the ggplot2 package to create a KS plot, highlighting the points
#' of greatest distance between the cumulative distribution functions (CDFs)
#' of the two groups.
#'
#' @examples
#' df <- time_to_onset_analysis(
#'   drug_selected = "skin care",
#'   reac_selected = list("skin affection" = list(
#'     "dry skin",
#'     "skin burning sensation",
#'     "skin irritation",
#'     "erythema",
#'     "rash macular",
#'     "acne",
#'     "skin haemorrhage"
#'   )),
#'   drug_data = sample_Drug, reac_data = sample_Reac,
#'   ther_data = sample_Ther
#' )
#' plot_KS(df, RG = "event")
#'
#' @export
plot_KS <- function(results_tto_analysis, RG = "drug") {
  check_option(RG, c("drug", "event"), "RG")
  # simulate two distributions - your data goes here!
  sample1 <- unlist(results_tto_analysis$D_E)
  if (RG == "drug") {
    sample2 <- unlist(results_tto_analysis$D_nE)
  } else if (RG == "event") {
    sample2 <- unlist(results_tto_analysis$nD_E)
  }
  group <- c(rep("Cases", length(sample1)), rep("RG", length(sample2)))
  dat <- data.frame(KSD = c(sample1, sample2), group = group)
  # create ECDF of data
  cdf1 <- stats::ecdf(sample1)
  cdf2 <- stats::ecdf(sample2)
  # find min and max statistics to draw line between points of greatest distance
  minMax <- seq(min(sample1, sample2), max(sample1, sample2), length.out = length(sample1))
  x0 <- minMax[which(abs(cdf1(minMax) - cdf2(minMax)) == max(abs(cdf1(minMax) - cdf2(minMax))))]
  y0 <- cdf1(x0)
  y1 <- cdf2(x0)

  ks_plot <- ggplot(dat, aes(x = KSD, group = group, color = group)) +
    stat_ecdf(linewidth = 1) +
    theme_bw(base_size = 28) +
    theme(legend.position = "top") +
    xlab("days") +
    ylab("cumulative distribution") +
    # geom_line(size=1) +
    geom_segment(aes(x = x0[1], y = y0[1], xend = x0[1], yend = y1[1]),
      linetype = "dashed", color = "red"
    ) +
    geom_point(aes(x = x0[1], y = y0[1]), color = "red", size = 8) +
    geom_point(aes(x = x0[1], y = y1[1]), color = "red", size = 8) +
    theme(legend.title = element_blank())
  ks_plot
}


#' TTO Render Forest Plot
#'
#' This function generates a forest plot visualization of time to onset analysis
#'
#' @param df Data.table containing the data for rendering the forest plot.
#' @param row Variable for the rows of the forest plot (default is "substance").
#' @param levs_row Levels for the rows of the forest plot.
#' @param facet_v Variable for vertical facetting (default is "NA", it could be set to e.g., "event").
#' @param facet_h Variable for horizontal facetting (default is NA).
#' @param nested Variable indicating if nested plotting is required (default is FALSE). If nested plotting is required the name of the variable should replace FALSE.
#' @param text_size_legend Size of text in the legend (default is 15).
#' @param transformation Transformation for the x-axis (default is "identity").
#' @param nested_colors Vector of colors for plot elements.
#' @param dodge Position adjustment for dodging (default is 0.3).
#' @param show_legend Logical indicating whether to show the legend (default is FALSE).
#'
#' @return A ggplot object representing the forest plot visualization.
#'
#' @examples
#' df <- time_to_onset_analysis(
#'   drug_selected = "skin care",
#'   reac_selected = list("skin affection" = list(
#'     "dry skin",
#'     "skin burning sensation",
#'     "skin irritation",
#'     "erythema",
#'     "rash macular",
#'     "acne",
#'     "skin haemorrhage"
#'   )),
#'   drug_data = sample_Drug, reac_data = sample_Reac,
#'   ther_data = sample_Ther
#' )
#' render_tto(df)
#'
#' @export

render_tto <- function(df,
                       row = "substance",
                       levs_row = NA,
                       nested = FALSE,
                       show_legend = TRUE,
                       transformation = "log10",
                       text_size_legend = 15,
                       dodge = .3,
                       nested_colors = NA,
                       facet_v = NA,
                       facet_h = NA) {
  if (length(levs_row) == 1) {
    levs_row <- factor(unique(df[[row]])) %>% droplevels()
  }
  colors <- c("gray", "orange", "red")

  df$median <- as.numeric(df$Q2)
  df$lower <- as.numeric(df$min)
  df$upper <- as.numeric(df$max)
  # a missing p-value (nothing to compare with, or too few cases) is not significant
  n_significant <- (as.numeric(df$p_event) <= 0.05) %in% TRUE + (as.numeric(df$p_drug) <= 0.05) %in% TRUE
  df$color <- c("gray", "orange", "red")[n_significant + 1]

  if (nested != FALSE) {
    df$nested <- df[[nested]]
    colors <- nested_colors
    if (all(is.na(colors))) {
      colors <- nested_palette(df[[nested]])
    }
  }

  ggplot(
    data = df, aes(
      x = median, xmin = lower, xmax = upper,
      y = factor(get(row), levels = levs_row)
    )
  ) +
    {
      if (nested == FALSE) {
        geom_linerange(aes(col = color),
          linewidth = 1, position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested == FALSE) {
        geom_point(aes(col = color),
          position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested != FALSE) {
        geom_linerange(aes(color = nested),
          linewidth = 1, position = position_dodge(dodge), show.legend = show_legend,
          alpha = 0.7
        )
      }
    } +
    {
      if (nested != FALSE) {
        geom_point(aes(color = nested),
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
      if (!is.na(facet_h) & !is.na(facet_v)) facet_grid(factor(get(facet_h)) ~ factor(get(facet_v)), labeller = label_wrap_gen(width = 15), scales = "free", space = "free", switch = "y")
    } +
    xlab("TTO (days)") +
    ylab("") +
    scale_x_continuous(trans = transformation) +
    # nested plots are coloured by group, with a legend to tell the groups apart;
    # otherwise by the significance of the tests (red, orange, gray)
    scale_color_manual(values = if (nested != FALSE) colors else c(red = "red", orange = "orange", gray = "gray")) +
    theme_bw() +
    scale_size_area(guide = "none") +
    guides(
      shape = guide_legend(override.aes = list(size = 5)),
      col = if (nested != FALSE && show_legend) "legend" else "none"
    )
}
