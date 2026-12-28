#' Perform Network Analysis and Visualization
#'
#' This function performs network analysis on the provided data and generates a visualization of the network. It uses IsingFit to model the network structure, clusters nodes using Louvain method, and visualizes the resulting network graph.
#'
#' The 'IsingFit' package is needed only by this function.
#' Install it from CRAN with `install.packages("IsingFit")`.
#'
#' @inheritParams descriptive
#' @param pids Numeric vector of unique identifiers on which the network analysis should be performed.
#' @param entity Character specifying the type of entity to analyze ("reaction", "indication", or "substance").
#' @param remove_singlet Logical indicating whether to remove singleton nodes (nodes with no edges). Default is TRUE.
#' @param remove_negative_edges Logical indicating whether to remove edges with negative weights. Default is TRUE.
#' @param file_name Character string specifying the file name (including path) to save the network visualization, if `save_plot = TRUE`. Default is "network.tiff" in `project_path`.
#' @param width Numeric specifying the width of the saved image in pixels. Default is 1500.
#' @param height Numeric specifying the height of the saved image in pixels. Default is 1500.
#' @param labs_size Size of labels in network visualization. Default is 1. It can be changed if visualization is not good.
#' @param min_frequency_term Frequency threshold for a term in the dataset to be included in the analysis. Default to 0.01
#' @param restriction Deprecated: use `drug_role = c("PS", "SS")` instead of `restriction = "suspects"`.
#' @param drug_role Only used for substances. Roles of the drugs to consider: primary suspect ("PS"), secondary suspect ("SS"), interacting ("I") and concomitant ("C"). By default, all of them.
#' @param save_plot Whether the plot should also be saved as a TIFF file, `file_name`. Defaults to `TRUE` only if `file_name` is supplied.
#' @param temp_reac,temp_indi,temp_drug Deprecated: use the arguments ending in `_data`, e.g. `reac_data`.

#' @return The network, as an igraph object, which can be drawn with `plot()`. If `save_plot = TRUE`, the visualization is also saved as a TIFF file.
#'
#' @importFrom dplyr distinct left_join select
#' @importFrom igraph cluster_louvain graph_from_adjacency_matrix delete.vertices delete.edges degree layout_nicely set_vertex_attr simplify membership V E
#' @importFrom tidyr pivot_wider
#' @importFrom ggplot2 labs
#' @importFrom grDevices dev.off tiff
#'
#' @examples
#' # Perform network analysis for reactions with specified pids
#' if (requireNamespace("IsingFit", quietly = TRUE)) {
#'   net_plot <- network_analysis(
#'     pids = sample_Demo$primaryid,
#'     entity = "reaction", reac_data = sample_Reac,
#'     save_plot = FALSE
#'   )
#'   plot(net_plot)
#' }
#'
#' @references
#' Fusaroli M, Raschi E, Gatti M, De Ponti F, Poluzzi E. Development of a Network-Based Signal Detection Tool: The COVID-19 Adversome in the FDA Adverse Event Reporting System. Front Pharmacol. 2021 Dec 8;12:740707. doi: 10.3389/fphar.2021.740707. PMID: 34955821; PMCID: PMC8694570.
#'
#' Fusaroli, M., Polizzi, S., Menestrina, L. et al. Unveiling the Burden of Drug-Induced Impulsivity: A Network Analysis of the FDA Adverse Event Reporting System. Drug Saf (2024). https://doi.org/10.1007/s40264-024-01471-z
#'
#' @export
network_analysis <- function(pids, entity = "reaction", remove_singlet = TRUE,
                             remove_negative_edges = TRUE,
                             file_name = paste0(project_path, "network.tiff"), width = 1500, height = 1500,
                             labs_size = 1, min_frequency_term = 0.01, restriction = "none", reac_data = Reac, indi_data = Indi, drug_data = Drug,
                             save_plot = !missing(file_name),
                             drug_role = c("PS", "SS", "I", "C"),
                             temp_reac, temp_indi, temp_drug) {
  use_renamed_arguments()
  check_option(entity, c("reaction", "indication", "substance"), "entity")
  check_option(restriction, c("none", "suspects"), "restriction")
  if (restriction == "suspects" && entity != "substance") {
    warning("`restriction = \"suspects\"` is ignored: it applies only to `entity = \"substance\"`.", call. = FALSE)
  } else if (restriction == "suspects") {
    .Deprecated(msg = "`restriction = \"suspects\"` is deprecated: use `drug_role = c(\"PS\", \"SS\")`.")
    drug_role <- c("PS", "SS")
  }
  if (!requireNamespace("IsingFit", quietly = TRUE)) {
    stop("network_analysis() requires the 'IsingFit' package. Install it with ",
      "install.packages(\"IsingFit\").",
      call. = FALSE
    )
  }
  if (entity == "reaction") {
    check_workspace_defaults("reac_data")
    entity_var <- "pt"
    df <- reac_data[reac_data$primaryid %in% pids, .(primaryid, pt)]
  } else if (entity == "indication") {
    check_workspace_defaults("indi_data")
    entity_var <- "indi_pt"
    df <- indi_data[indi_data$primaryid %in% pids, .(primaryid, indi_pt)]
  } else if (entity == "substance") {
    check_workspace_defaults("drug_data")
    entity_var <- "substance"
    df <- select_drug_role(drug_data, drug_role)
    df <- df[df$primaryid %in% pids, .(primaryid, substance)]
  }
  df <- dplyr::distinct(df)
  df_N <- df[, .N, by = entity_var]
  df <- df[!get(entity_var) %in% df_N[N <= length(unique(df$primaryid)) * min_frequency_term | N >= length(unique(df$primaryid)) - 1][[entity_var]]]
  df <- df[!is.na(get(entity_var))]
  n_reports <- length(unique(df$primaryid))
  n_terms <- length(unique(df[[entity_var]]))
  too_few <- paste0(
    "The network cannot be estimated: after applying `min_frequency_term`, there are ",
    n_reports, " reports and ", n_terms, " terms, too few or too rarely repeated. ",
    "Use more reports, or change `min_frequency_term`."
  )
  if (n_terms < 2) stop(too_few, call. = FALSE)
  binary_data <- df
  binary_data$value <- 1
  if (entity == "reaction") {
    binary_data <- binary_data %>% pivot_wider(
      names_from = pt,
      values_from = value
    )
  } else if (entity == "indication") {
    binary_data <- binary_data %>% pivot_wider(
      names_from = indi_pt,
      values_from = value
    )
  } else if (entity == "substance") {
    binary_data <- binary_data %>% pivot_wider(
      names_from = substance,
      values_from = value
    )
  }

  row_names <- binary_data$primaryid
  binary_data <- binary_data %>%
    dplyr::select(-primaryid) %>%
    as.matrix()
  rownames(binary_data) <- row_names
  binary_data[is.na(binary_data[, ])] <- 0
  g1 <- tryCatch(
    suppressWarnings(IsingFit::IsingFit(binary_data, plot = FALSE, progressbar = FALSE)),
    error = function(e) {
      stop(too_few, " (IsingFit: ", conditionMessage(e), ")", call. = FALSE)
    }
  )
  G_igraph <- igraph::graph_from_adjacency_matrix(g1$weiadj, mode = "undirected", weighted = TRUE)
  if (remove_singlet) {
    G_igraph <- igraph::delete_vertices(igraph::simplify(G_igraph), igraph::degree(G_igraph) == 0)
  }
  if (remove_negative_edges) {
    G_igraph <- igraph::delete_edges(G_igraph, which(E(G_igraph)$weight < 0))
  }
  L0 <- igraph::layout_nicely(G_igraph)
  comm_lv <- igraph::cluster_louvain(G_igraph)
  t <- as.numeric(names(table(igraph::membership(comm_lv))[table(igraph::membership(comm_lv)) == 1]))
  cols <- comm_lv$membership
  cols[cols %in% t] <- 100
  G_igraph <- igraph::set_vertex_attr(G_igraph, "color", value = cols)
  G_igraph <- igraph::set_vertex_attr(G_igraph, "group", value = factor(cols))

  if (entity == "reaction") {
    labs1 <- df[, .N, by = "pt"][order(-N)][, .(s = pt, s2 = N)]
  } else if (entity == "indication") {
    labs1 <- df[, .N, by = "indi_pt"][order(-N)][, .(s = indi_pt, s2 = N)]
  } else if (entity == "substance") {
    labs1 <- df[, .N, by = "substance"][order(-N)][, .(s = substance, s2 = N)]
  }

  # labs1 <- df[, .N, by = "pt"][order(-N)][, .(s = pt, s2 = N)]
  labs <- data.table(s = V(G_igraph)$name)
  labs <- dplyr::left_join(labs, labs1, by = "s")
  labs[is.na(s2)]$s2 <- 0
  G_igraph <- igraph::set_vertex_attr(G_igraph, "size", value = log(labs$s2))
  G_igraph <- igraph::set_vertex_attr(G_igraph, "label", value = labs$s)

  igraph::V(G_igraph)$label.cex <- labs_size
  if (save_plot) {
    grDevices::tiff(file_name, width = width, height = height, res = 300)
    plot(comm_lv, G_igraph,
      layout = L0, label = labs$s, vertex.label.dist = .4, # Distance between the label and the vertex
      vertex.label.degree = pi / 2
    )
    grDevices::dev.off()
  }
  return(G_igraph)
}
