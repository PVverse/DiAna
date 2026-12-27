test_that("Snippets are parsed and written back unchanged", {
  lines <- c(
    "snippet lib", "\tlibrary(${1:package})",
    "snippet fun", "\t${1:name} <- function(${2:variables}) {", "\t\t${0}", "\t}"
  )
  parsed <- parse_snippets(lines)
  expect_named(parsed, c("lib", "fun"))
  expect_equal(parsed$lib, "\tlibrary(${1:package})")
  expect_equal(unlist(strsplit(format_snippets(parsed), "\n")), lines)
})

test_that("New snippets are merged into the existing ones", {
  existing <- parse_snippets(c("snippet lib", "\tlibrary(x)", "snippet mine", "\tmy_code()"))
  new <- parse_snippets(c("snippet lib", "\tlibrary(DiAna)", "snippet diana", "\tsetup_DiAna()"))
  merged <- utils::modifyList(existing, new)
  expect_named(merged, c("lib", "mine", "diana"))
  expect_equal(merged$lib, "\tlibrary(DiAna)")
  expect_equal(merged$mine, "\tmy_code()")
})

test_that("Text before the first snippet header is ignored", {
  expect_named(parse_snippets(c("# comment", "snippet a", "\tb")), "a")
  expect_equal(parse_snippets(character(0)), list())
})

test_that("Snippets are not installed in a non-interactive session", {
  local_mocked_bindings(is_interactive = function() FALSE)
  expect_error(snippets_install(), "interactively")
})

test_that("snippets_path() points to the RStudio snippets folder", {
  expect_match(snippets_path(), "r\\.snippets$")
  expect_match(snippets_path(), "snippets", fixed = TRUE)
})

packaged_snippets <- function() {
  parse_snippets(readLines(system.file("snippets", "r.snippets", package = "DiAna")))
}

test_that("The packaged snippet is valid R code and calls functions that exist", {
  snippet <- packaged_snippets()$new_FAERS_project
  code <- parse(text = snippet)
  calls <- setdiff(all.names(code), all.vars(code))
  exported <- c("import", "import_MedDRA", "import_ATC")
  expect_true(all(exported %in% calls))
  expect_true(all(exported %in% getNamespaceExports("DiAna")))
  # nothing else is called apart from base R and here::here()
  expect_true(all(setdiff(calls, c(exported, "here")) %in% ls(baseenv(), all.names = TRUE)))
  # the quarter can be downloaded
  quarter <- sub('.*FAERS_version <- "([^"]+)".*', "\\1", snippet)
  expect_true(quarter %in% names(DiAna_quarter_urls))
})

test_that("snippets_install() adds the packaged snippets and keeps the others", {
  path <- tempfile(fileext = ".snippets")
  local_mocked_bindings(
    is_interactive = function() TRUE,
    ask_yes_no = function(msg) TRUE,
    snippets_path = function() path
  )
  writeLines(c("snippet mine", "\tmy_code()"), path)
  expect_message(snippets_install(), "1 snippets? installed")
  expect_equal(parse_snippets(readLines(path)), c(list(mine = "\tmy_code()"), packaged_snippets()))
})

test_that("snippets_install() changes nothing if the user declines or has no snippets file", {
  path <- tempfile(fileext = ".snippets")
  writeLines(c("snippet mine", "\tmy_code()"), path)
  local_mocked_bindings(
    is_interactive = function() TRUE, ask_yes_no = function(msg) FALSE, snippets_path = function() path
  )
  expect_error(snippets_install(), "not installed")
  expect_equal(readLines(path), c("snippet mine", "\tmy_code()"))

  local_mocked_bindings(snippets_path = function() tempfile())
  expect_error(snippets_install(), "Edit Code Snippets")
})
