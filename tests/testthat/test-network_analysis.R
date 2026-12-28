test_that("Network analysis works on reactions", {
  skip_if_not_installed("IsingFit")
  expect_equal(E(network_analysis(
    pids = sample_Demo[sex == "F"]$primaryid,
    entity = "reaction", temp_reac = sample_Reac,
    temp_indi = sample_Indi, temp_drug = sample_Drug,
    save_plot = FALSE
  ))$weight, c(2.52108598380101, 3.96094742934548))
})

test_that("Network analysis works on indications", {
  skip_if_not_installed("IsingFit")
  expect_equal(E(network_analysis(
    pids = sample_Demo[sex == "F"]$primaryid,
    entity = "indication", temp_reac = sample_Reac,
    temp_indi = sample_Indi, temp_drug = sample_Drug,
    save_plot = FALSE
  ))$weight, 2.80527125282867)
})

test_that("Network analysis drops rare and near-universal terms (min_frequency_term)", {
  skip_if_not_installed("IsingFit")
  pids <- sample_Demo[sex == "F"]$primaryid
  df <- unique(sample_Reac[primaryid %in% pids, .(primaryid, pt)])
  n_pids <- length(unique(df$primaryid))
  counts <- df[, .N, by = "pt"]
  kept_terms <- counts[N > n_pids * 0.01 & N < n_pids - 1]$pt

  g <- network_analysis(
    pids = pids, entity = "reaction", temp_reac = sample_Reac,
    remove_singlet = FALSE, save_plot = FALSE
  )
  expect_setequal(V(g)$name, kept_terms)
  expect_lt(length(V(g)), nrow(counts))
})

test_that("Network analysis works on suspected substances and saves the plot when asked", {
  skip_if_not_installed("IsingFit")
  file <- tempfile(fileext = ".tiff")
  g <- network_analysis(
    pids = sample_Demo$primaryid, entity = "substance", drug_role = c("PS", "SS"),
    temp_drug = sample_Drug, file_name = file
  )
  expect_s3_class(g, "igraph")
  expect_true(file.exists(file))
  expect_gt(file.size(file), 0)

  # the deprecated argument gives the same network
  expect_warning(
    old <- network_analysis(
      pids = sample_Demo$primaryid, entity = "substance", restriction = "suspects",
      temp_drug = sample_Drug
    ),
    "deprecated",
    class = "deprecatedWarning"
  )
  expect_equal(V(old)$name, V(g)$name)
  expect_equal(E(old)$weight, E(g)$weight)
})

test_that("network_analysis() gives clear errors", {
  run <- function(pids = sample_Demo$primaryid, ...) {
    network_analysis(pids, ..., temp_reac = sample_Reac, temp_drug = sample_Drug, temp_indi = sample_Indi)
  }
  expect_error(run(entity = "drug"), "`entity` must be one of")
  expect_error(run(entity = "substance", restriction = "suspect"), "`restriction` must be one of")
  skip_if_not_installed("IsingFit")
  # no reports, and too few reports
  expect_error(run(integer(0)), "0 reports and 0 terms")
  expect_error(run(sample_Demo$primaryid[1:3]), "The network cannot be estimated")
  expect_warning(run(restriction = "suspects"), "is ignored")
})

test_that("network_analysis() explains how to install IsingFit when it is missing", {
  local_mocked_bindings(requireNamespace = function(...) FALSE, .package = "base")
  expect_error(network_analysis(1, temp_reac = sample_Reac), "install.packages(\"IsingFit\")", fixed = TRUE)
})
