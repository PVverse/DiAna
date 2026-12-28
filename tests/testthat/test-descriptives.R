sample_tables <- list(
  demo_data = sample_Demo, drug_data = sample_Drug, reac_data = sample_Reac,
  indi_data = sample_Indi, outc_data = sample_Outc, ther_data = sample_Ther
)
outcome_labels <- c(
  "Death", "Life threatening", "Disability", "Required intervention",
  "Hospitalization", "Congenital anomaly", "Other serious"
)
# rows of a descriptive table, by label
row_of <- function(tab, label) as.data.frame(tab)[as.data.frame(tab)[[1]] == label, ]

test_that("Descriptive function warns", {
  expect_warning(descriptive(
    pids_cases = sample_Drug[substance == "adalimumab"]$primaryid,
    demo_data = sample_Demo, drug_data = sample_Drug, reac_data = sample_Reac,
    indi_data = sample_Indi, outc_data = sample_Outc, ther_data = sample_Ther,
    save_in_excel = FALSE
  ))
})
test_that("Descriptive function works with cases", {
  expect_equal(
    descriptive(
      pids_cases = sample_Drug[substance == "adalimumab"]$primaryid,
      demo_data = sample_Demo, drug_data = sample_Drug, reac_data = sample_Reac,
      indi_data = sample_Indi, outc_data = sample_Outc, ther_data = sample_Ther,
      save_in_excel = FALSE, drug = "adalimumab"
    )$N_cases,
    c(
      "45", NA, "29", "11", "5", NA, "4", "20", "21", NA, "25", "3",
      "3", "11", "3", NA, "0", "0", "0", "0", "3", "4", "11", "1",
      "0", "0", "0", "26", "21", "10", "11", NA, "1", "1", "1", "3",
      "1", "1", "1", "1", "35", NA, "37", "7", "0", "0", "1", "0",
      "51 (42.00-57) [21.00-69]", "26", NA, "2", "1", "1", "1", "1",
      "1", "1", "2", "1", "34", NA, "17", "13", "6", "4", "4", "1",
      NA, "24", "7", "4", "3", "3", "2", "1", "1", "2 (1.00-4) [1.00-18]",
      NA, "22", "7", "9", "7", NA, "1", "1", "1", "3", "1", "3", "1",
      "6", "4", "4", "2", "4", "3", "4", "2", "4", "1", NA, "1", "0",
      "3", "41", "62 (8.00-202) [1.00-882]", "34"
    )
  )
})
test_that("Descriptive function works with cases and RG", {
  expect_equal(
    descriptive(
      pids_cases = sample_Demo[sex == "M"]$primaryid,
      RG = sample_Demo[sex == "F"]$primaryid,
      demo_data = sample_Demo, drug_data = sample_Drug, reac_data = sample_Reac,
      indi_data = sample_Indi, outc_data = sample_Outc, ther_data = sample_Ther,
      save_in_excel = FALSE, drug = "adalimumab"
    )$N_controls[1:10],
    c("538", NA, "538", "0", NA, "39", "244", "255", NA, "254")
  )
})

test_that("Outcomes: reports without any outcome are excluded from the denominator", {
  pids <- unique(sample_Demo[sex == "F"]$primaryid)
  tab <- suppressWarnings(do.call(descriptive, c(list(pids_cases = pids, vars = "Outcome"), sample_tables)))
  outc <- unique(sample_Outc[primaryid %in% pids, .(primaryid, outc_cod)])
  n_recorded <- length(unique(outc$primaryid))

  recorded <- row_of(tab, "Seriousness recorded")
  expect_equal(as.numeric(recorded$N_cases), n_recorded)
  expect_equal(as.numeric(recorded$`%_cases`), round(100 * n_recorded / length(pids), 2))

  death <- row_of(tab, "Death")
  n_death <- length(unique(outc[outc_cod == "DE"]$primaryid))
  expect_equal(as.numeric(death$N_cases), n_death)
  expect_equal(as.numeric(death$`%_cases`), round(100 * n_death / n_recorded, 2))

  # no "Non Serious" category, and no "Unknown" rows inside the outcome block
  expect_false("Non Serious" %in% as.data.frame(tab)[[1]])
  labels <- as.data.frame(tab)[[1]]
  block <- seq(which(labels == "Seriousness recorded"), max(which(labels %in% outcome_labels)))
  expect_false("Unknown" %in% labels[block])
})

test_that("Outcomes: 'each' counts every outcome, 'most_severe' only the worst", {
  # one report with death and hospitalization, one with hospitalization only,
  # one without any outcome
  pids <- sample_Demo$primaryid[1:3]
  outc <- data.table::data.table(
    primaryid = pids[c(1, 1, 2)],
    outc_cod = factor(c("DE", "HO", "HO"), levels = levels(sample_Outc$outc_cod), ordered = TRUE)
  )
  tables <- modifyList(sample_tables, list(outc_data = outc))
  args <- list(pids_cases = pids, vars = "Outcome")

  each <- suppressWarnings(do.call(descriptive, c(args, tables)))
  expect_equal(row_of(each, "Seriousness recorded")$N_cases, "2")
  expect_equal(row_of(each, "Death")$N_cases, "1")
  expect_equal(row_of(each, "Death")$`%_cases`, "50.00")
  expect_equal(row_of(each, "Hospitalization")$N_cases, "2")
  expect_equal(row_of(each, "Hospitalization")$`%_cases`, "100.00")

  worst <- suppressWarnings(do.call(descriptive, c(args, outcome = "most_severe", tables)))
  expect_equal(row_of(worst, "Death")$N_cases, "1")
  expect_equal(row_of(worst, "Hospitalization")$N_cases, "1")
  expect_equal(row_of(worst, "Hospitalization")$`%_cases`, "50.00")
})

test_that("descriptive() does not modify the tables it receives", {
  demo <- data.table::copy(sample_Demo)
  outc <- data.table::copy(sample_Outc)
  tables <- modifyList(sample_tables, list(demo_data = demo, outc_data = outc))
  suppressWarnings(do.call(descriptive, c(list(pids_cases = sample_Demo$primaryid), tables)))
  expect_identical(demo, sample_Demo)
  expect_identical(outc, sample_Outc)
})

test_that("new_descriptive() is deprecated and gives the same table as descriptive()", {
  pids <- unique(sample_Drug[substance == "adalimumab"]$primaryid)
  expect_warning(
    old <- new_descriptive(pids, drug = "adalimumab"),
    "descriptive",
    class = "deprecatedWarning"
  )
  expect_equal(old, do.call(descriptive, c(list(pids_cases = pids, drug = "adalimumab"), sample_tables)))
})

test_that("descriptive() describes list_pids with and without a reference group", {
  pids <- sample_Demo[sex == "F"]$primaryid
  others <- sample_Demo[sex == "M"]$primaryid
  groups <- list("Group A" = c(pids[1:10], others[1:4]), "Group B" = integer(0))
  run <- function(...) suppressWarnings(do.call(descriptive, c(list(pids_cases = pids, vars = "sex", ...), sample_tables)))
  alone <- run(list_pids = groups)
  expect_equal(row_of(alone, "Group A")$N_cases, "10")
  expect_equal(row_of(alone, "Group B")$N_cases, "0")
  compared <- run(list_pids = groups, RG = others)
  label <- grep("Group A", compared[[1]])
  expect_equal(compared$N_cases[label], "10")
  expect_equal(compared$N_controls[label], "4")
  expect_error(run(list_pids = list(pids)), "must be a named list")
})

test_that("descriptive() says how many reports are both cases and non-cases", {
  pids <- sample_Demo$primaryid
  run <- function(...) {
    suppressWarnings(do.call(descriptive, c(list(pids_cases = pids[1:60], RG = pids[51:200], vars = "sex", ...), sample_tables)))
  }
  expect_message(res <- run(), "10 reports are in both")
  expect_equal(c(res$N_cases[1], res$N_controls[1]), c("60", "140"))
  # the cases are part of the reference group by design
  expect_no_message(run(method = "goodness_of_fit"))
})

test_that("descriptive() works if no report has a country or a reporter", {
  demo <- data.table::copy(sample_Demo)[1:60]
  demo[, `:=`(occr_country = NA, reporter_country = NA, occp_cod = NA)]
  tables <- sample_tables
  tables$demo_data <- demo
  alone <- suppressWarnings(do.call(descriptive, c(list(pids_cases = demo$primaryid), tables)))
  expect_equal(alone$N_cases[1], "60")
  expect_equal(row_of(alone, "country")$N_cases, "0")
  compared <- suppressWarnings(do.call(descriptive, c(list(pids_cases = demo$primaryid[1:30], RG = demo$primaryid[31:60]), tables)))
  expect_equal(compared$N_controls[1], "30")
})

test_that("descriptive() gives clear messages for wrong input", {
  run <- function(...) do.call(descriptive, c(list(...), sample_tables))
  expect_error(run(integer(0)), "no cases to describe")
  expect_error(run(c(1, 2)), "no cases to describe")
  pids <- sample_Demo$primaryid[1:50]
  expect_error(run(pids, vars = c("sex", "ages")), "unknown variables: ages")
  expect_error(run(pids, method = "independence"), "`method` must be one of")
  # no reports to compare with: not found, or all of them are cases
  expect_error(run(pids, RG = 1, vars = "sex"), "`RG` has no reports")
  expect_error(run(pids, RG = pids[1:5], vars = "sex"), "`RG` has no reports")
  # other columns of Demo can be described
  expect_no_error(run(pids, vars = c("sex", "rept_cod"), drug = "adalimumab"))
})
