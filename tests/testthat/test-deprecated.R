test_that("hierarchycal_rates() warns and passes its arguments to hierarchical_rates()", {
  local_mocked_bindings(hierarchical_rates = function(...) list(...))
  expect_warning(
    res <- hierarchycal_rates(1:3, entity = "indication", file_name = "x.xlsx"),
    "hierarchical_rates",
    class = "deprecatedWarning"
  )
  expect_equal(res, list(1:3, entity = "indication", file_name = "x.xlsx"))
})

test_that("hierarchycal_rates() keeps file_name missing when it is not given", {
  # hierarchical_rates() writes a file only if file_name is supplied, so the
  # wrapper must not turn a missing file_name into a supplied one
  local_mocked_bindings(hierarchical_rates = function(pids_cases, entity, file_name) missing(file_name))
  expect_true(suppressWarnings(hierarchycal_rates(1:3, entity = "reaction")))
})

test_that("the old names of the table arguments still work, with a warning", {
  new <- disproportionality_analysis("paracetamol", "pain", drug_data = sample_Drug, reac_data = sample_Reac, demo_data = sample_Demo)
  expect_warning(
    old <- disproportionality_analysis("paracetamol", "pain", temp_drug = sample_Drug, temp_reac = sample_Reac, temp_demo = sample_Demo),
    "`drug_data` instead of `temp_drug`, `reac_data` instead of `temp_reac`",
    class = "deprecatedWarning"
  )
  expect_equal(old, new)

  expect_warning(old <- get_drugnames("adalimumab", temp_d = sample_Drug, temp_d_name = sample_Drug_Name), "`drug_name_data` instead of `temp_d_name`")
  expect_equal(old, get_drugnames("adalimumab", sample_Drug, sample_Drug_Name))
})

test_that("every old argument has its new name in the same function", {
  for (f in getNamespaceExports("DiAna")) {
    args <- names(formals(getExportedValue("DiAna", f)))
    old <- setdiff(grep("^temp_", args, value = TRUE), c("temp_d", "temp_d_name"))
    expect_true(all(sub("^temp_(.*)", "\\1_data", old) %in% args), label = f)
  }
})
