test_that("Basic disproportionality on numbers work", {
  t <- disproportionality_comparison(100, 50, 3, 20000, print_results = FALSE, ror_method = "fisher")
  expect_equal(t$ROR, "13.06 (2.56-41.68)")
  expect_equal(t$PRR, "12.7 (4.02-40.14)")
  expect_equal(t$RRR, "12 (3.81-37.84)")
  expect_equal(t$IC, "2.22 (0.17-3.42)")
  expect_equal(t$IC_gamma, "2.08 (0.17-3.42)")
})

test_that("Errors in input to disproportionality comparison are correctly identified", {
  expect_error(disproportionality_comparison(100, 50, 1000, 20000), "The count of reports recording a drug cannot be lower than the count of reports recording the drug and the event. Please check the provided counts.")
  expect_error(disproportionality_comparison(10000, 50, 1000, 20000), "The count of reports recording an event cannot be lower than the count of reports recording the drug and the event. Please check the provided counts.")
  expect_error(disproportionality_comparison(100000, 50, 10, 20000), "The count of total reports cannot be lower than any other provided count. Please check the provided counts.")
})

test_that("Disproportionality on databases works on lists", {
  expect_equal(disproportionality_analysis("paracetamol", "nausea", sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, "1.57 (0.18-6.64) [2]")
  expect_equal(disproportionality_analysis(list("paracetamol", "infliximab"), "nausea", sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, c("1.57 (0.18-6.64) [2]", "0 (0-12.89) [0]"))
  expect_equal(disproportionality_analysis(list("paracetamol", "infliximab"), list("nausea", "injection site pain"), sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, c("1.57 (0.18-6.64) [2]", "0 (0-12.89) [0]", "0 (0-7.56) [0]", "0 (0-33.63) [0]"))
})
test_that("Disproportionality on databases works on lists of lists", {
  expect_equal(disproportionality_analysis(list("TNF-alpha inhibitors" = list("infliximab", "etanercept", "adalimumab")), list("nausea", "injection site pain"), sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, c("1.33 (0.25-4.53) [3]", "12.85 (3.19-54.44) [6]"))
  expect_equal(disproportionality_analysis(list("infliximab", "etanercept", "adalimumab"), list("malaise" = list("nausea", "vomiting", "abdominal discomfort", "malaise")), sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, c("2.8 (0.3-13.29) [2]", "1.31 (0.25-4.36) [3]", "1.97 (0.58-5.26) [5]"))
  expect_equal(disproportionality_analysis(list("TNF-alpha inhibitors" = list("infliximab", "etanercept", "adalimumab")), list("malaise" = list("nausea", "vomiting", "abdominal discomfort", "malaise")), sample_Drug, sample_Reac, demo_data = sample_Demo, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR, c("1.55 (0.61-3.42) [8]"))
})

test_that("Disproportionality on databases works with heterogeneous input in drug (and reac) selected", {
  t1 <- disproportionality_analysis(list("TNF-alpha inhibitors" = list("adalimumab", "etanercept", "infliximab"), "analgesics" = list("morphine", "paracetamol")), list("nausea", "injection site pain"), sample_Drug, sample_Reac, demo_data = sample_Demo)
  t2 <- disproportionality_analysis(list("adalimumab", "etanercept", "infliximab"), list("nausea", "injection site pain"), sample_Drug, sample_Reac, demo_data = sample_Demo)
  expect_equal(
    suppressMessages(disproportionality_analysis(drug_selected = c("TNF-alpha inhibitors" = list("adalimumab", "etanercept", "infliximab"), "analgesics" = list("morphine", "paracetamol")), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)),
    t1
  )
  expect_equal(
    suppressMessages(disproportionality_analysis(drug_selected = c("TNF-alpha inhibitors" = list("adalimumab", "etanercept", "infliximab"), "analgesics" = c("morphine", "paracetamol")), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)),
    t1
  )
  expect_equal(
    suppressMessages(disproportionality_analysis(drug_selected = c("TNF-alpha inhibitors" = c("adalimumab", "etanercept", "infliximab"), "analgesics" = list("morphine", "paracetamol")), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)),
    t1
  )
  expect_equal(
    suppressMessages(disproportionality_analysis(drug_selected = c("TNF-alpha inhibitors" = list("adalimumab", "etanercept", "infliximab"), "analgesics" = c("morphine", "paracetamol")), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)),
    t1
  )
  expect_equal(
    disproportionality_analysis(drug_selected = list("TNF-alpha inhibitors" = c("adalimumab", "etanercept", "infliximab"), "analgesics" = c("morphine", "paracetamol")), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo),
    t1
  )
  expect_equal(
    disproportionality_analysis(drug_selected = c("adalimumab", "etanercept", "infliximab"), reac_selected = list("nausea", "injection site pain"), drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo),
    t2
  )
})


test_that("Disproportionality trend works", {
  expect_equal(
    disproportionality_trend("adalimumab", "injection site pain", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C"))$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-962) [0]",
      "0 (0-149.61) [0]", "0 (0-118.09) [0]", "0 (0-44.13) [0]", "0 (0-48.96) [0]",
      "6 (0.11-78.2) [1]", "3.1 (0.07-27.04) [1]", "2.78 (0.06-22.81) [1]",
      "5.18 (0.52-27.54) [2]", "5.14 (0.51-27.07) [2]", "5.59 (0.56-29.37) [2]",
      "5.53 (0.56-28.91) [2]", "4.87 (0.5-24.59) [2]"
    )
  )
})

test_that("Disproportionality trend works with customized queries", {
  expect_equal(
    disproportionality_trend(list("adalimumab", "etanercept", "infliximab"), "injection site pain",
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C")
    )$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (0.22-Inf) [1]",
      "Inf (1.57-Inf) [2]", "Inf (1.32-Inf) [2]", "Inf (2.9-Inf) [3]",
      "Inf (3.06-Inf) [3]", "Inf (4.86-Inf) [4]", "9.94 (1.64-69.5) [4]",
      "13.45 (2.55-88.59) [5]", "13.33 (3.07-65.86) [6]", "13.98 (3.23-68.91) [6]",
      "15.53 (3.6-76.45) [6]", "16 (3.71-78.66) [6]", "12.85 (3.19-54.44) [6]"
    )
  )
  expect_equal(
    disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
      list("injection site pain", "injection site reaction", "injection site discomfort"),
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp, ror_method = "fisher", drug_role = c("PS", "SS", "I", "C")
    )$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (1.1-Inf) [2]", "Inf (1.28-Inf) [2]",
      "Inf (1.51-Inf) [2]", "Inf (1.61-Inf) [2]", "Inf (1.91-Inf) [2]",
      "Inf (3.86-Inf) [3]", "Inf (5.95-Inf) [4]", "Inf (4.89-Inf) [4]",
      "Inf (8.87-Inf) [6]", "Inf (9.24-Inf) [6]", "Inf (11.16-Inf) [7]",
      "18.26 (4.03-112.45) [7]", "22.51 (5.23-135.12) [8]", "20.88 (5.64-95.39) [9]",
      "21.81 (5.91-99.36) [9]", "19.34 (5.65-75.41) [9]", "19.88 (5.82-77.39) [9]",
      "16.63 (5.14-58.29) [9]"
    )
  )
})

test_that("Disproportionality trend works also in a incidental way", {
  expect_equal(
    disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
      list("injection site pain", "injection site reaction", "injection site discomfort"),
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
      cumulative = FALSE, ror_method = "fisher"
    )$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (0.6-Inf) [2]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (0.16-Inf) [1]",
      "Inf (0.17-Inf) [1]", "0 (0-Inf) [0]", "Inf (1.25-Inf) [2]",
      "0 (0-Inf) [0]", "Inf (0.17-Inf) [1]", "0 (0-18.33) [0]", "Inf (0.33-Inf) [1]",
      "23.24 (0.26-2115.95) [1]", "0 (0-Inf) [0]", "0 (0-1417) [0]",
      "0 (0-Inf) [0]", "0 (0-585) [0]"
    )
  )
})

test_that("Quarterly, monthly and yearly trends have the same final cumulative counts", {
  last_counts <- function(granularity, restriction) {
    res <- disproportionality_trend("oxycodone", "overdose",
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo,
      demo_supp_data = sample_Demo_Supp[, .(primaryid, quarter)],
      restriction = restriction, time_granularity = granularity
    )
    unlist(res[.N, .(TOT, D_E, D, E, nD_nE)])
  }
  males <- sample_Demo[sex == "M"]$primaryid
  for (restriction in list("none", males)) {
    by_year <- last_counts("year", restriction)
    expect_equal(by_year[["TOT"]], if (length(restriction) > 1) length(males) else nrow(sample_Demo))
    expect_equal(last_counts("quarter", restriction), by_year)
    expect_equal(last_counts("month", restriction), by_year)
  }
})

test_that("Quarterly trends do not modify the table passed as demo_supp_data", {
  supp <- data.table::copy(sample_Demo_Supp)
  disproportionality_trend("oxycodone", "overdose",
    drug_data = sample_Drug, reac_data = sample_Reac,
    demo_data = sample_Demo, demo_supp_data = supp, time_granularity = "quarter"
  )
  expect_equal(names(supp), names(sample_Demo_Supp))
})

test_that("Disproportionality trend works also using quarters and months", {
  expect_equal(
    disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
      list("injection site pain", "injection site reaction", "injection site discomfort"),
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
      time_granularity = "quarter", ror_method = "fisher", drug_role = c("PS", "SS", "I", "C")
    )$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (1.35-Inf) [2]",
      "Inf (1.52-Inf) [2]", "Inf (1.57-Inf) [2]", "Inf (1.78-Inf) [2]",
      "Inf (1.52-Inf) [2]", "Inf (1.62-Inf) [2]", "Inf (1.76-Inf) [2]",
      "Inf (1.6-Inf) [2]", "Inf (1.75-Inf) [2]", "Inf (1.81-Inf) [2]",
      "Inf (1.98-Inf) [2]", "Inf (1.89-Inf) [2]", "Inf (1.8-Inf) [2]",
      "Inf (1.71-Inf) [2]", "Inf (1.79-Inf) [2]", "Inf (1.99-Inf) [2]",
      "Inf (2.11-Inf) [2]", "Inf (2-Inf) [2]", "Inf (2.05-Inf) [2]",
      "Inf (2.18-Inf) [2]", "Inf (4.09-Inf) [3]", "Inf (6.36-Inf) [4]",
      "Inf (6.71-Inf) [4]", "Inf (6.15-Inf) [4]", "Inf (6.46-Inf) [4]",
      "Inf (5.66-Inf) [4]", "Inf (5.68-Inf) [4]", "Inf (5.12-Inf) [4]",
      "Inf (4.9-Inf) [4]", "Inf (6.11-Inf) [5]", "Inf (6.11-Inf) [5]",
      "Inf (6.36-Inf) [5]", "Inf (8.56-Inf) [6]", "Inf (8.21-Inf) [6]",
      "Inf (8.39-Inf) [6]", "Inf (9.09-Inf) [6]", "Inf (9.07-Inf) [6]",
      "Inf (11-Inf) [7]", "Inf (11.44-Inf) [7]", "Inf (11.23-Inf) [7]",
      "Inf (10.9-Inf) [7]", "55.33 (6.88-2542.55) [7]",
      "55.36 (6.89-2541.82) [7]", "57.79 (7.2-2653.14) [7]",
      "26.8 (4.95-270.46) [7]", "17.8 (3.93-109.55) [7]",
      "18.24 (4.03-112.19) [7]", "19.35 (4.28-119.03) [7]",
      "22.44 (5.21-134.77) [8]", "25.84 (6.24-152.25) [9]",
      "20.23 (5.45-92.55) [9]", "20.9 (5.64-95.57) [9]",
      "21.06 (5.69-96.27) [9]", "20.89 (5.65-95.38) [9]",
      "21.28 (5.75-97.09) [9]", "21.62 (5.85-98.6) [9]",
      "21.56 (5.84-98.24) [9]", "21.94 (5.95-99.93) [9]",
      "22.73 (6.16-103.49) [9]", "23.47 (6.37-106.82) [9]",
      "19.19 (5.61-74.85) [9]", "19.3 (5.64-75.22) [9]",
      "19.47 (5.69-75.85) [9]", "19.88 (5.82-77.44) [9]",
      "19.81 (5.8-77.13) [9]", "16.63 (5.14-58.29) [9]"
    )
  )
  expect_equal(
    disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
      list("injection site pain", "injection site reaction", "injection site discomfort"),
      drug_data = sample_Drug, reac_data = sample_Reac,
      demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
      time_granularity = "month", ror_method = "fisher", drug_role = c("PS", "SS", "I", "C")
    )$label_ROR,
    c(
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]", "0 (0-Inf) [0]",
      "0 (0-Inf) [0]", "0 (0-Inf) [0]", "Inf (1.1-Inf) [2]", "Inf (1.17-Inf) [2]",
      "Inf (1.24-Inf) [2]", "Inf (1.27-Inf) [2]", "Inf (1.31-Inf) [2]",
      "Inf (1.45-Inf) [2]", "Inf (1.25-Inf) [2]", "Inf (1.28-Inf) [2]",
      "Inf (1.31-Inf) [2]", "Inf (1.34-Inf) [2]", "Inf (1.37-Inf) [2]",
      "Inf (1.4-Inf) [2]", "Inf (1.43-Inf) [2]", "Inf (1.48-Inf) [2]",
      "Inf (1.54-Inf) [2]", "Inf (1.6-Inf) [2]", "Inf (1.38-Inf) [2]",
      "Inf (1.41-Inf) [2]", "Inf (1.46-Inf) [2]", "Inf (1.51-Inf) [2]",
      "Inf (1.54-Inf) [2]", "Inf (1.56-Inf) [2]", "Inf (1.66-Inf) [2]",
      "Inf (1.69-Inf) [2]", "Inf (1.71-Inf) [2]", "Inf (1.74-Inf) [2]",
      "Inf (1.84-Inf) [2]", "Inf (1.67-Inf) [2]", "Inf (1.76-Inf) [2]",
      "Inf (1.61-Inf) [2]", "Inf (1.67-Inf) [2]", "Inf (1.54-Inf) [2]",
      "Inf (1.56-Inf) [2]", "Inf (1.62-Inf) [2]", "Inf (1.71-Inf) [2]",
      "Inf (1.72-Inf) [2]", "Inf (1.8-Inf) [2]", "Inf (1.83-Inf) [2]",
      "Inf (1.85-Inf) [2]", "Inf (1.91-Inf) [2]", "Inf (1.79-Inf) [2]",
      "Inf (1.8-Inf) [2]", "Inf (1.82-Inf) [2]", "Inf (1.85-Inf) [2]",
      "Inf (1.89-Inf) [2]", "Inf (1.9-Inf) [2]", "Inf (1.92-Inf) [2]",
      "Inf (2-Inf) [2]", "Inf (4.02-Inf) [3]", "Inf (3.61-Inf) [3]",
      "Inf (3.86-Inf) [3]", "Inf (3.72-Inf) [3]", "Inf (5.96-Inf) [4]",
      "Inf (6.08-Inf) [4]", "Inf (6.25-Inf) [4]", "Inf (6.33-Inf) [4]",
      "Inf (6.41-Inf) [4]", "Inf (6.11-Inf) [4]", "Inf (5.95-Inf) [4]",
      "Inf (6.03-Inf) [4]", "Inf (5.74-Inf) [4]", "Inf (5.88-Inf) [4]",
      "Inf (5.95-Inf) [4]", "Inf (5.85-Inf) [4]", "Inf (5.5-Inf) [4]",
      "Inf (5.37-Inf) [4]", "Inf (5.51-Inf) [4]", "Inf (5.39-Inf) [4]",
      "Inf (5.42-Inf) [4]", "Inf (5.53-Inf) [4]", "Inf (5.56-Inf) [4]",
      "Inf (5.16-Inf) [4]", "Inf (4.95-Inf) [4]", "Inf (4.85-Inf) [4]",
      "Inf (4.89-Inf) [4]", "Inf (5.01-Inf) [4]", "Inf (5.1-Inf) [4]",
      "Inf (6.36-Inf) [5]", "Inf (6.44-Inf) [5]", "Inf (6.55-Inf) [5]",
      "Inf (6.44-Inf) [5]", "Inf (6.55-Inf) [5]", "Inf (6.63-Inf) [5]",
      "Inf (6.71-Inf) [5]", "Inf (6.79-Inf) [5]", "Inf (8.73-Inf) [6]",
      "Inf (8.87-Inf) [6]", "Inf (8.97-Inf) [6]", "Inf (8.91-Inf) [6]",
      "Inf (8.59-Inf) [6]", "Inf (8.55-Inf) [6]", "Inf (8.48-Inf) [6]",
      "Inf (8.6-Inf) [6]", "Inf (8.66-Inf) [6]", "Inf (8.94-Inf) [6]",
      "Inf (9.24-Inf) [6]", "Inf (9.42-Inf) [6]", "Inf (9.54-Inf) [6]",
      "Inf (9.24-Inf) [6]", "Inf (8.93-Inf) [6]", "Inf (11.1-Inf) [7]",
      "Inf (11.27-Inf) [7]", "Inf (11.54-Inf) [7]", "Inf (11.67-Inf) [7]",
      "Inf (11.93-Inf) [7]", "Inf (11.99-Inf) [7]", "Inf (11.75-Inf) [7]",
      "Inf (11.51-Inf) [7]", "Inf (11.42-Inf) [7]", "Inf (11.27-Inf) [7]",
      "Inf (11.16-Inf) [7]", "Inf (11.03-Inf) [7]", "55.61 (6.92-2555.42) [7]",
      "56.17 (6.99-2581.17) [7]", "55.48 (6.91-2548.48) [7]", "28.63 (5.26-289.83) [7]",
      "28.35 (5.21-286.83) [7]", "28.62 (5.26-289.56) [7]", "28.48 (5.24-287.96) [7]",
      "28.94 (5.33-292.65) [7]", "18.88 (4.16-116.42) [7]", "18.37 (4.05-113.22) [7]",
      "18.26 (4.03-112.45) [7]", "17.8 (3.93-109.55) [7]", "17.96 (3.97-110.51) [7]",
      "18.11 (4-111.47) [7]", "18.39 (4.06-113.15) [7]", "18.43 (4.08-113.37) [7]",
      "18.66 (4.13-114.78) [7]", "18.97 (4.2-116.67) [7]", "19.32 (4.27-118.79) [7]",
      "19.46 (4.31-119.6) [7]", "22.13 (5.14-132.83) [8]", "22.3 (5.18-133.85) [8]",
      "22.51 (5.23-135.12) [8]", "22.81 (5.3-136.9) [8]", "25.67 (6.2-151.19) [9]",
      "26.09 (6.3-153.68) [9]", "19.91 (5.37-91.05) [9]", "20.3 (5.48-92.83) [9]",
      "20.44 (5.51-93.47) [9]", "20.44 (5.52-93.42) [9]", "20.68 (5.58-94.53) [9]",
      "20.75 (5.6-94.84) [9]", "20.57 (5.55-93.99) [9]", "20.71 (5.59-94.61) [9]",
      "20.88 (5.64-95.39) [9]", "20.94 (5.66-95.62) [9]", "20.79 (5.62-94.93) [9]",
      "20.69 (5.59-94.4) [9]", "20.62 (5.58-94.05) [9]", "21.04 (5.69-95.96) [9]",
      "20.9 (5.66-95.29) [9]", "21.25 (5.75-96.88) [9]", "21.44 (5.8-97.75) [9]",
      "21.57 (5.84-98.33) [9]", "21.88 (5.92-99.78) [9]", "22.17 (6-101.08) [9]",
      "21.81 (5.91-99.36) [9]", "21.69 (5.88-98.82) [9]", "22.09 (5.99-100.62) [9]",
      "22.24 (6.03-101.31) [9]", "22.52 (6.1-102.56) [9]", "22.55 (6.11-102.67) [9]",
      "22.94 (6.22-104.44) [9]", "23.27 (6.31-105.95) [9]", "23.51 (6.38-107.05) [9]",
      "23.62 (6.41-107.49) [9]", "23.89 (6.48-108.71) [9]", "19.22 (5.62-74.94) [9]",
      "19.34 (5.65-75.41) [9]", "19.2 (5.61-74.85) [9]", "19.3 (5.64-75.22) [9]",
      "19.48 (5.7-75.95) [9]", "19.33 (5.65-75.31) [9]", "19.53 (5.71-76.12) [9]",
      "19.77 (5.78-77.02) [9]", "19.98 (5.84-77.83) [9]", "19.93 (5.83-77.62) [9]",
      "20.02 (5.86-77.98) [9]", "20.2 (5.91-78.69) [9]", "19.83 (5.81-77.21) [9]",
      "19.88 (5.82-77.39) [9]", "16.41 (5.07-57.51) [9]", "16.52 (5.11-57.9) [9]",
      "16.63 (5.14-58.29) [9]"
    )
  )
})

test_that("Render forest works as usual", {
  expect_snapshot(t <- render_forest(disproportionality_analysis("paracetamol", "nausea", sample_Drug, sample_Reac, demo_data = sample_Demo)))
})

test_that("Plot disproportionality trend works as usual", {
  expect_snapshot(t <- plot_disproportionality_trend(disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
    list("injection site pain", "injection site reaction", "injection site discomfort"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
    time_granularity = "quarter"
  )))
  expect_snapshot(t <- plot_disproportionality_trend(disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
    list("injection site pain", "injection site reaction", "injection site discomfort"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
    time_granularity = "month"
  ), time_granularity = "month"))
  expect_snapshot(t <- plot_disproportionality_trend(disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
    list("injection site pain", "injection site reaction", "injection site discomfort"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
    time_granularity = "quarter"
  ), metric = "ROR", time_granularity = "quarter"))
  expect_snapshot(t <- plot_disproportionality_trend(disproportionality_trend(list("adalimumab", "etanercept", "infliximab"),
    list("injection site pain", "injection site reaction", "injection site discomfort"),
    drug_data = sample_Drug, reac_data = sample_Reac,
    demo_data = sample_Demo, demo_supp_data = sample_Demo_Supp,
    time_granularity = "month"
  ), metric = "ROR", time_granularity = "month"))
})

test_that("disproportionality_analysis() accepts factors, e.g. a column of Drug", {
  drugs <- factor(c("paracetamol", "ibuprofen"))
  expect_equal(
    disproportionality_analysis(drugs, "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo),
    disproportionality_analysis(c("paracetamol", "ibuprofen"), "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
  )
})

test_that("ROR and IC helpers match the scalar formulas", {
  tab <- matrix(c(5, 10, 45, 940), nrow = 2)
  ft <- stats::fisher.test(tab)
  ror <- ror_fisher(D_E = 5, D_nE = 45, nD_E = 10, nD_nE = 940)
  expect_equal(ror$ROR_median, unname(ft$estimate), tolerance = 1e-4)
  expect_equal(ror$ROR_lower, ft$conf.int[1], tolerance = 1e-3)
  expect_equal(ror$p_value, ft$p.value)
  ic <- ic_estimate(D_E = 5, D = 50, E = 15, TOT = 1000)
  expect_equal(ic$IC_median, log2(5.5 / (50 * 15 / 1000 + .5)))
  expect_equal(ic$IC_lower, log2(stats::qgamma(.025, 5.5, rate = 50 * 15 / 1000 + .5)))
})

test_that("render_forest_table() draws the forest table", {
  df <- data.table::data.table(
    nested = c("Crude", "Adjusted"), D_E = c(10, 8), expected = c(5.5, 6.2),
    IC_median = c(1.2, 0.8), IC_lower = c(0.5, -0.2), IC_upper = c(1.9, 1.3)
  )
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  expect_s3_class(render_forest_table(df), "gforge_forestplot")
})

test_that("render_forest() options build without errors", {
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  res <- disproportionality_analysis(c("paracetamol", "ibuprofen"), c("overdose", "nausea"),
    drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo
  )
  males <- disproportionality_analysis(c("paracetamol", "ibuprofen"), c("overdose", "nausea"),
    drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo, restriction = sample_Demo[sex == "M"]$primaryid
  )
  both <- rbind(res[, analysis := "all"], males[, analysis := "males"])
  plots <- list(
    render_forest(res, index = "ROR"),
    render_forest(res, custom_threshold = 0.5, point_size = 3, xcoord_lims = c(-2, 5), legend_position = "bottom"),
    render_forest(both, nested = "analysis", facet_v = "event"),
    render_forest(both, nested = "analysis", nested_colors = c("black", "red"), facet_h = "event")
  )
  for (p in plots) {
    expect_s3_class(p, "ggplot")
    expect_no_error(ggplot2::ggplot_build(p))
  }
})

test_that("Groups whose names end in digits are not merged", {
  format_quietly <- function(x) suppressMessages(format_input_disproportionality(x))
  expect_silent(res <- format_input_disproportionality(list("interleukin 6" = "a", "interleukin 2" = "b")))
  expect_setequal(names(res), c("interleukin 6", "interleukin 2"))
  expect_equal(unlist(res[["interleukin 6"]]), "a")
  # not numbered from 1, or not consecutive
  expect_length(format_quietly(c("cohort2" = "a", "cohort3" = "b")), 2)
  expect_length(format_quietly(c("cohort1" = "a", "cohort3" = "b")), 2)
  expect_named(format_quietly(c("covid-19" = "a")), "covid-19")
  # separate groups numbered from 1, given as lists
  expect_silent(res <- format_input_disproportionality(list("vitamin b1" = list("a"), "vitamin b2" = list("b"))))
  expect_named(res, c("vitamin b1", "vitamin b2"))
})

test_that("The names given by c() to the terms of a group are put back together", {
  expect_message(
    res <- format_input_disproportionality(c("TGA" = list("a", "b"), "SGA" = "c")),
    "\"TGA1\" to \"TGA2\" are analyzed together as \"TGA\""
  )
  expect_equal(lapply(res, unlist)[c("TGA", "SGA")], list(TGA = c("a", "b"), SGA = "c"))
  # the group name itself ends in a digit, or the group has 10 terms or more
  res <- suppressMessages(format_input_disproportionality(c("interleukin 6" = list("a", "b"), "x" = as.list(letters[1:12]))))
  expect_setequal(names(res), c("interleukin 6", "x"))
  expect_equal(unlist(res$x), letters[1:12])
})

test_that("Groups whose names end in digits are analyzed separately", {
  run <- function(drugs) {
    disproportionality_analysis(drugs, "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
  }
  res <- run(list("group 6" = list("oxycodone", "morphine"), "group 2" = list("paracetamol", "ibuprofen")))
  expect_setequal(as.character(res$substance), c("group 6", "group 2"))
  res <- run(list("drug 6" = "oxycodone", "drug 2" = "paracetamol"))
  expect_setequal(as.character(res$substance), c("drug 6", "drug 2"))
})

test_that("Names given to single drugs and events are kept", {
  run <- function(drugs, events) {
    res <- disproportionality_analysis(drugs, events, drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
    res[order(as.character(substance), as.character(event))]
  }
  named <- run(
    list("Drug A" = "oxycodone", "Drug B" = "paracetamol"),
    list("Event A" = "overdose", "Event B" = "pain")
  )
  terms <- run(c("oxycodone", "paracetamol"), c("overdose", "pain"))
  expect_equal(as.character(named$substance), rep(c("Drug A", "Drug B"), each = 2))
  expect_equal(as.character(named$event), rep(c("Event A", "Event B"), 2))
  # only the labels change
  expect_equal(named[, -c("substance", "event")], terms[, -c("substance", "event")])
  expect_equal(as.character(terms$substance), rep(c("oxycodone", "paracetamol"), each = 2))
})

test_that("Unnamed terms of a partly named list are not merged", {
  run <- function(drugs) {
    res <- disproportionality_analysis(drugs, "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
    stats::setNames(res$D_E, as.character(res$substance))
  }
  alone <- run(c("oxycodone", "paracetamol", "morphine"))
  res <- run(list("oxycodone", "paracetamol", "Opioid" = "morphine"))
  expect_setequal(names(res), c("oxycodone", "paracetamol", "Opioid"))
  expect_equal(res[["oxycodone"]], alone[["oxycodone"]])
  expect_equal(res[["paracetamol"]], alone[["paracetamol"]])
  expect_equal(res[["Opioid"]], alone[["morphine"]])
  # with a group of several terms
  res <- run(list("oxycodone", "Other" = list("morphine", "paracetamol")))
  expect_setequal(names(res), c("oxycodone", "Other"))
})

test_that("Signals use the limits in full precision, and only the labels are rounded", {
  # reports with drug and event, drug, event, and in total
  analyze <- function(D_E, D, E, TOT) {
    disproportionality_analysis("drug a", "event a",
      drug_data = data.table::data.table(primaryid = 1:TOT, substance = rep(c("drug a", "other"), c(D, TOT - D)), role_cod = "PS"),
      reac_data = data.table::data.table(
        primaryid = 1:TOT,
        pt = rep(c("event a", "other", "event a", "other"), c(D_E, D - D_E, E - D_E, TOT - D - E + D_E))
      ),
      demo_data = data.table::data.table(primaryid = 1:TOT)
    )
  }
  # IC lower limit 0.0002
  res <- analyze(4, 50, 170, 10000)
  expect_true(res$IC_lower > 0 && res$IC_lower < 0.005)
  expect_equal(as.character(res$IC_signal), "SDR")
  expect_equal(res$label_IC, "1.74 (0-2.82) [4]")
  # ROR lower limit 1.0005
  res <- analyze(4, 30, 510, 10000)
  expect_true(res$ROR_lower > 1 && res$ROR_lower < 1.005)
  expect_equal(as.character(res$ROR_signal), "SDR")
  expect_equal(res$label_ROR, "2.88 (1-8.28) [4]")
})

test_that("Trends work with the other MedDRA levels", {
  had_meddra <- exists("MedDRA", envir = globalenv(), inherits = FALSE)
  skip_if(had_meddra)
  events <- c("overdose", "pain")
  meddra <- unique(sample_Reac[, .(pt = as.character(pt))])[, soc := ifelse(pt %in% events, "soc a", "soc b")]
  assign("MedDRA", meddra, envir = globalenv())
  on.exit(rm("MedDRA", envir = globalenv()), add = TRUE)
  run <- function(...) {
    disproportionality_trend("oxycodone", ...,
      drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo
    )
  }
  # the SOC is the same as its events taken together
  expect_equal(run("soc a", meddra_level = "soc"), run(events))
  rm("MedDRA", envir = globalenv())
  on.exit()
  expect_error(run("soc a", meddra_level = "soc"), "`MedDRA` was not found")
})

test_that("Results are saved in an Excel file with extension .xlsx", {
  folder <- tempfile()
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  run <- function(name, ...) {
    disproportionality_analysis("oxycodone", "overdose",
      drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo,
      save_in_excel = TRUE, file_name = file.path(folder, name), ...
    )
  }
  run("a")
  run("b.xlsx")
  res <- run("c", store_pids = TRUE)
  expect_setequal(list.files(folder), c("a.xlsx", "b.xlsx", "c.xlsx"))
  expect_length(res$primaryid_event[[1]], res$E)
  saved <- readxl::read_xlsx(file.path(folder, "c.xlsx"))
  expect_equal(saved$D_E, res$D_E)
  expect_false("primaryid_event" %in% names(saved))
})

test_that("render_forest() sizes the points by the number of cases", {
  df <- disproportionality_analysis("paracetamol", c("overdose", "nausea", "headache"),
    drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo
  )
  df$D_E <- c(1, 100, 0)
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  sizes <- function(p) {
    points <- Filter(\(d) "size" %in% names(d), ggplot2::ggplot_build(p)$data)[[1]]
    points$size[order(points$y)]
  }
  rows <- as.character(df$event)
  p <- render_forest(df, row = "event", levs_row = rows)
  s <- sizes(p)
  expect_gt(s[2], s[1])
  expect_equal(s[1], s[3])
  # points with 0 or 1 case are still visible
  expect_true(all(s > 0.5))
  # a fixed size applies to all the points
  expect_length(unique(sizes(render_forest(df, row = "event", levs_row = rows, point_size = 3))), 1)
})

test_that("render_forest() colors more than 7 nested groups", {
  df <- disproportionality_analysis("paracetamol", "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
  df <- data.table::rbindlist(lapply(1:10, \(i) data.table::copy(df)[, analysis := paste("analysis", i)]))
  pdf(NULL)
  on.exit(dev.off(), add = TRUE)
  colors <- ggplot2::ggplot_build(render_forest(df, nested = "analysis"))$data[[1]]$colour
  expect_length(unique(colors), 10)
  expect_false(any(is.na(colors) | colors == "grey50"))
})

test_that("Results print the first time their name is typed", {
  prints <- function(code) {
    script <- tempfile(fileext = ".R")
    on.exit(unlink(script))
    writeLines(c(paste("x <-", code), "x"), script)
    out <- utils::capture.output(source(script, local = new.env(parent = environment()), print.eval = TRUE))
    length(out) > 0L
  }
  expect_true(prints('disproportionality_analysis("paracetamol", "overdose", sample_Drug, sample_Reac, demo_data = sample_Demo, store_pids = TRUE)'))
  expect_true(prints('disproportionality_trend("paracetamol", "overdose", sample_Drug, sample_Reac, sample_Demo)'))
  expect_true(prints('time_to_onset_analysis("skin care", "acne", sample_Drug, sample_Reac, sample_Ther)'))
  expect_true(prints('get_drugnames("adalimumab", sample_Drug, sample_Drug_Name)'))
})

test_that("tailor_disproportionality_threshold() returns a new table and keeps the original", {
  df <- disproportionality_analysis("paracetamol", "overdose", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
  original <- data.table::copy(df)
  tailored <- tailor_disproportionality_threshold(df, minimum_cases = 100)
  expect_visible(tailor_disproportionality_threshold(df, minimum_cases = 100))
  expect_equal(as.character(tailored$IC_signal), "not enough cases")
  expect_equal(df, original)
})

test_that("disproportionality_comparison() rejects impossible counts", {
  expect_error(disproportionality_comparison(900, 900, 10, 1000), "impossible: 1790 reports")
  expect_error(disproportionality_comparison(-1, 50, 0, 1000), "negative")
  # all the reports have the drug, the event or both: possible
  expect_no_error(disproportionality_comparison(600, 500, 100, 1000, print_results = FALSE))
})

test_that("disproportionality_comparison() has no NaN limits with 0 cases", {
  res <- disproportionality_comparison(100, 50, 0, 10000, print_results = FALSE)
  expect_equal(res$PRR, "0 (not estimable)")
  expect_equal(res$RRR, "0 (not estimable)")
  expect_false(any(grepl("NaN", unlist(res))))
})

test_that("disproportionality_trend() has an argument for the minimum number of cases", {
  run <- function(...) {
    disproportionality_trend("paracetamol", "overdose", sample_Drug, sample_Reac, sample_Demo, ...)
  }
  default <- run()
  expect_equal(default, run(minimum_cases = 3))
  one <- run(minimum_cases = 1)
  expect_gt(sum(one$D_E >= 1), sum(one$D_E >= 3))
  expect_equal(one$p_value_bonferroni, pmin(1, one$p_value * sum(one$D_E >= 1)))
  expect_equal(one$Bonferroni, one$ROR_lower > 1 & one$p_value_bonferroni < 0.05)
  # no period with enough cases: no correction
  none <- run(minimum_cases = 1000)
  expect_equal(none$p_value_bonferroni, none$p_value)
})

test_that("Misspelled options give a clear error", {
  trend <- function(...) disproportionality_trend("paracetamol", "overdose", sample_Drug, sample_Reac, sample_Demo, ...)
  expect_error(trend(time_granularity = "years"), "`time_granularity` must be one of")
  expect_error(plot_disproportionality_trend(trend(), metric = "ic"), "`metric` must be one of")
  df <- disproportionality_analysis("paracetamol", "overdose", sample_Drug, sample_Reac, demo_data = sample_Demo)
  expect_error(render_forest(df, index = "ror"), "no estimate \"ror\" with its limits")
  tto <- function(...) time_to_onset_analysis("skin care", "acne", sample_Drug, sample_Reac, sample_Ther, ...)
  expect_error(tto(test = "ad"), "`test` must be one of")
  expect_error(plot_KS(tto(), RG = "drugs"), "`RG` must be one of")
  pids <- sample_Demo$primaryid
  expect_error(reporting_rates(pids, "reactions", reac_data = sample_Reac), "`entity` must be one of")
  expect_error(reporting_rates(pids, "reaction", "PT", reac_data = sample_Reac), "`level` must be one of")
  expect_error(hierarchical_rates(pids, "drug"), "`entity` must be one of")
})

test_that("The ROR is Woolf's by default, and Fisher's on request", {
  res <- disproportionality_comparison(40, 340, 5, 10000, print_results = FALSE)
  expect_equal(res$ROR, "4.1 (1.6-10.54)")
  expect_equal(res$IC, "1.56 (0.04-2.56)")
  fisher <- disproportionality_comparison(40, 340, 5, 10000, print_results = FALSE, ror_method = "fisher")
  expect_match(fisher$ROR, "(1.25-", fixed = TRUE)
  expect_equal(fisher$IC, res$IC)

  a <- ror_woolf(5, 45, 10, 940)
  se <- sqrt(1 / 5 + 1 / 45 + 1 / 10 + 1 / 940)
  expect_equal(a$ROR_lower, exp(log(5 * 940 / (45 * 10)) - stats::qnorm(.975) * se))
  # the p-value agrees with the interval
  at_limit <- 2 * stats::pnorm(-(log(a$ROR_median) - log(a$ROR_lower)) / se)
  expect_equal(at_limit, 0.05)

  run <- function(...) disproportionality_analysis("paracetamol", "nausea", sample_Drug, sample_Reac, demo_data = sample_Demo, ...)
  expect_equal(run(), run(ror_method = "woolf"))
  expect_error(run(ror_method = "Fisher"), "`ror_method` must be one of")
})

test_that("The total is the reports in demo_data, in every function", {
  males <- sample_Demo[sex == "M"]
  cols <- c("D_E", "D_nE", "nD_E", "nD_nE")
  analyze <- function(...) disproportionality_analysis("paracetamol", "pain", sample_Drug, sample_Reac, drug_role = "C", ...)[, ..cols]
  for (restriction in list("none", males$primaryid)) {
    analysis <- analyze(demo_data = sample_Demo, restriction = restriction)
    for (granularity in c("year", "quarter")) {
      trend <- disproportionality_trend("paracetamol", "pain", sample_Drug, sample_Reac, sample_Demo, sample_Demo_Supp,
        drug_role = "C", restriction = restriction, time_granularity = granularity
      )
      expect_equal(trend[.N, ..cols], analysis)
    }
  }
  # reports out of demo_data are not counted
  expect_equal(sum(analysis), nrow(males))
  expect_warning(smaller <- analyze(demo_data = males), "`demo_data` has [0-9]+ reports and `reac_data` 1000")
  expect_equal(smaller, analysis)
  expect_error(analyze(demo_data = sample_Demo, restriction = 1), "no reports to analyze")
  # demo_data from other data
  larger <- data.table::data.table(primaryid = c(sample_Demo$primaryid, 1:10))
  expect_warning(analyze(demo_data = larger), "`demo_data` has 1010 reports and `reac_data` 1000")
})

test_that("drug_role selects the roles of the drugs", {
  run <- function(...) disproportionality_analysis("paracetamol", "nausea", reac_data = sample_Reac, demo_data = sample_Demo, ...)
  expect_equal(run(sample_Drug), run(sample_Drug[role_cod != "C"], drug_role = c("PS", "SS", "I", "C")))
  expect_error(run(sample_Drug, drug_role = "suspect"), "`drug_role` must be one of")
})
