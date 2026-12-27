test_that("Get_drugnames works", {
  expect_equal(
    as.character(get_drugnames("adalimumab", sample_Drug, sample_Drug_Name)$drugname),
    c("humira", "imraldi", "adalimumab")
  )
})

test_that("get_drugnames() accepts several drugs", {
  drugs <- c("infliximab", "adalimumab")
  res <- get_drugnames(drugs, sample_Drug, sample_Drug_Name)
  expect_named(res, c("substance", "drugname", "N", "perc"))
  expect_equal(unique(as.character(res$substance)), drugs)
  expect_equal(res[, sum(perc), by = "substance"]$V1, c(1, 1))
  one <- get_drugnames("adalimumab", sample_Drug, sample_Drug_Name)
  expect_equal(as.data.frame(res[substance == "adalimumab", .(drugname, N, perc)]), as.data.frame(one))
})

test_that("get_drugnames() warns about drugs that are not found", {
  local_mocked_bindings(is_interactive = function() FALSE)
  expect_warning(res <- get_drugnames("adalimumabb", sample_Drug, sample_Drug_Name), "adalimumabb")
  expect_equal(nrow(res), 0)
  expect_warning(get_drugnames(c("adalimumab", "infliximabb"), sample_Drug, sample_Drug_Name), "infliximabb")
})
