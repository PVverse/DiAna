test_that("Time to onset analysis works", {
  expect_equal(time_to_onset_analysis("skin care", "acne",
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther
  )$Q2, 13)
  expect_equal(time_to_onset_analysis("skin care",
    list("skin affection" = list("erythema", "skin irritation", "dry skin")),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1
  )$Q1, 8)
})

test_that("The AD test compares the cases with both reference groups", {
  res <- time_to_onset_analysis("adalimumab", "drug ineffective",
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1
  )
  # only the statistic is compared: the p-value comes from random permutations
  statistic <- function(x, y) twosamples::ad_test(x, y)[[1]]
  expect_equal(res$D_event[[1]], statistic(res$D_E[[1]], res$nD_E[[1]]))
  expect_equal(res$D_drug[[1]], statistic(res$D_E[[1]], res$D_nE[[1]]))
  expect_false(isTRUE(all.equal(res$D_drug[[1]], res$D_event[[1]])))
})

test_that("Time to onset analysis accepts complex queries", {
  expect_equal(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin"), "acne" = "acne"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1
  )$Q2, c(15, 13))
})

test_that("Time to onset analysis works when the restriction parameter is specified", {
  expect_equal(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin"), "acne" = "acne"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1,
    restriction = sample_Demo[sex == "F"]$primaryid
  )$Q2, c(15, 13))
})

test_that("Time to onset analysis works when using the KS test", {
  expect_equal(suppressWarnings(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin"), "acne" = "acne"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1, test = "KS",
    restriction = sample_Demo[sex == "F"]$primaryid
  )$Q2), c(15, 13))
})

test_that("Time to onset analysis works when changing the max tto", {
  expect_equal(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin"), "acne" = "acne"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1, max_TTO = 20,
    restriction = sample_Demo[sex == "F"]$primaryid
  )$Q2, c(15, 13))
})


test_that("drug_role applies to the cases and the other reports of the drug", {
  # reports 1-4: cases (4 only as concomitant); 5-6: other reports of the drug
  # (6 only as concomitant); 7: other report of the event, with a concomitant
  drug <- data.table::data.table(
    primaryid = c(1:7, 7), drug_seq = c(rep(1, 7), 2),
    substance = c(rep("drug a", 6), "drug b", "drug c"),
    role_cod = c("PS", "SS", "I", "C", "PS", "C", "PS", "C")
  )
  reac <- data.table::data.table(primaryid = 1:7, pt = rep(c("event a", "event b", "event a"), c(4, 2, 1)))
  ther <- data.table::data.table(primaryid = c(1:7, 7), drug_seq = c(rep(1, 7), 2), time_to_onset = c(1:7, 2) * 10)
  run <- function(...) {
    time_to_onset_analysis("drug a", "event a", drug_data = drug, reac_data = reac, ther_data = ther, ...)
  }
  res <- run()
  expect_equal(res$D_E[[1]], c(10, 20, 30))
  expect_equal(res$D_nE[[1]], 50)
  expect_equal(res$nD_E[[1]], 70)
  res <- run(drug_role = c("PS", "SS", "I", "C"))
  expect_equal(res$D_E[[1]], c(10, 20, 30, 40))
  expect_equal(res$D_nE[[1]], c(50, 60))
  # always from the suspected and interacting drugs
  expect_equal(res$nD_E[[1]], 70)
  expect_error(run(drug_role = "suspect"), "`drug_role` must be one of")
})

test_that("Plot KS works", {
  expect_snapshot(t <- plot_KS(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin")),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1, max_TTO = 20,
    restriction = sample_Demo[sex == "F"]$primaryid
  )))
})

test_that("Render TTO works", {
  expect_snapshot(t <- render_tto(time_to_onset_analysis(list("potential anti-acneic" = list("skin care", "adapalene")),
    list("skin irritated" = list("erythema", "skin irritation", "dry skin")),
    drug_data = sample_Drug, reac_data = sample_Reac,
    ther_data = sample_Ther, minimum_cases = 1,
    restriction = sample_Demo[sex == "F"]$primaryid
  )))
})

test_that("render_tto() nested and faceted plots build without errors", {
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  tto <- time_to_onset_analysis(list("skin care", "adapalene"),
    list("erythema", "dry skin", "skin irritation"),
    drug_data = sample_Drug, reac_data = sample_Reac, ther_data = sample_Ther
  )
  tto2 <- rbind(data.table::copy(tto)[, analysis := "a"], data.table::copy(tto)[, analysis := "b"])
  plots <- list(
    render_tto(tto2, nested = "analysis"),
    render_tto(tto2, nested = "analysis", nested_colors = c("black", "red"), facet_h = "event"),
    render_tto(tto, facet_v = "event")
  )
  for (p in plots) {
    expect_s3_class(p, "ggplot")
    expect_no_error(ggplot2::ggplot_build(p))
  }
})

test_that("The AD test is missing when there are no other reports to compare with", {
  # drug a: only with event a; event b: only with drug b
  drug <- data.table::data.table(primaryid = 1:8, drug_seq = 1, substance = rep(c("drug a", "drug b"), each = 4), role_cod = "PS")
  reac <- data.table::data.table(primaryid = 1:8, pt = rep(c("event a", "event b"), c(6, 2)))
  ther <- data.table::data.table(primaryid = 1:8, drug_seq = 1, time_to_onset = c(1, 2, 3, 4, 50, 60, 70, 80))
  run <- function(d, r) {
    time_to_onset_analysis(d, r, drug_data = drug, reac_data = reac, ther_data = ther, minimum_cases = 1)
  }
  res <- run("drug a", "event a")
  expect_true(is.na(res$D_drug[[1]]) && is.na(res$p_drug[[1]]))
  expect_false(is.na(res$p_event[[1]]))
  res <- run("drug b", "event b")
  expect_true(is.na(res$D_event[[1]]) && is.na(res$p_event[[1]]))
  expect_false(is.na(res$p_drug[[1]]))
})

test_that("render_tto() colors by the p-values that are available", {
  df <- data.frame(substance = letters[1:5], Q2 = 2, min = 1, max = 3)
  df$p_event <- list(0.01, 0.01, 0.01, 0.5, NA)
  df$p_drug <- list(0.01, 0.5, NA, NA, NA)
  expect_equal(render_tto(df)$data$color, c("red", "orange", "orange", "gray", "gray"))
})

test_that("render_tto() colors more than 7 nested groups", {
  df <- data.frame(substance = "a", Q2 = 2, min = 1, max = 3, p_event = 0.5, p_drug = 0.5, analysis = paste("analysis", 1:10))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  colors <- ggplot2::ggplot_build(render_tto(df, nested = "analysis"))$data[[1]]$colour
  expect_length(unique(colors), 10)
  expect_false(any(is.na(colors) | colors == "grey50"))
})
