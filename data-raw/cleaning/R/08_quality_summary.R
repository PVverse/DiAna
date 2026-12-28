# ------------------------------------------------------------------------------
# Script: 08_quality_summary.R
# Purpose:
#   Summarize the quality of the data across all quarters, for the "Data
#   quality" page of the website. 07 compares two productions; this script shows
#   every quarter at three stages, so that a change can be traced to the FDA
#   files, to the cleaning, or to the removal of reports.
#
# Usage (from the root of the DiAna package, after 05):
#   Rscript data-raw/cleaning/R/08_quality_summary.R
#
# Inputs:
#   - data_stage/, data_clean/, data_master/   (raw, standardized, released)
#   - data_master/finalize_counts.csv          (reports removed, by reason)
#
# Outputs (in vignettes/articles/data_quality/, tracked in git; only counts, no
# report-level data):
#   - completeness.csv   values present per variable, quarter and stage; keeps
#                        the rows of earlier releases
#   - volume.csv         reports received and released, and drug names not translated, per quarter
#   - removed.csv        reports removed, by reason
#   - jumps.csv          unusual changes in completeness, with their origin
#   - slow_changes.csv   completeness now, 5 and 10 years ago, and at the start
#   - code_changes.csv   codes that appear or disappear in the FDA files
#   known_issues.csv, in the same folder, is written by hand.
# ------------------------------------------------------------------------------

suppressPackageStartupMessages({
  library(data.table)
  library(arrow)
})

# ------------------------------- configuration ------------------------------- #

source(file.path("data-raw", "cleaning", "R", "helpers", "config.R"))
source(file.path(HELPERS_DIR, "utils.R"))
source(file.path(HELPERS_DIR, "08_quality_summary_helpers.R"))

QUALITY_DIR <- file.path("vignettes", "articles", "data_quality")

min_jump <- 5 # change between two quarters: at least so many points...
min_ratio <- 3 # ...and so many times the usual change of that series
min_slow <- 10 # change over 5 years, 10 years or since the start (points)
min_code_share <- 0.5 # share of a code that appears or disappears (%)
n_workers <- max(1L, min(5L, parallel::detectCores() - 2L)) # about 1 GB each

# ------------------------------- main ---------------------------------------- #

dir_create_safe(QUALITY_DIR)
roots <- c(raw = STAGE_ROOT, standardized = CLEAN_ROOT, released = MASTER_ROOT)
found <- lapply(roots, function(root) {
  sort(sub(".*_(.*)\\.parquet$", "\\1", list.files(file.path(root, "DEMO"), "\\.parquet$")))
})
quarters <- found$released
if (!length(quarters)) fail("No released quarters in %s. Run 04 and 05 first.", MASTER_ROOT)
if (!identical(found$raw, quarters) || !identical(found$standardized, quarters)) {
  fail("data_stage, data_clean and data_master do not have the same quarters.")
}
release <- max(quarters)

message(sprintf("Profiling %d quarters, with %d workers...", length(quarters), n_workers))
cluster <- parallel::makeCluster(n_workers)
invisible(parallel::clusterCall(cluster, function(files) {
  suppressPackageStartupMessages({
    library(data.table)
    library(arrow)
  })
  setDTthreads(1L)
  arrow::set_cpu_count(1L)
  options(arrow.use_altrep = FALSE)
  for (file in files) source(file)
  NULL
}, file.path(HELPERS_DIR, c("utils.R", "08_quality_summary_helpers.R"))))
profiles <- tryCatch(
  parallel::parLapplyLB(cluster, rev(quarters), function(q, roots) profile_quarter(q, roots), roots = roots),
  finally = parallel::stopCluster(cluster)
)
part <- function(name) rbindlist(lapply(profiles, `[[`, name))[order(quarter)]

completeness <- part("completeness")
if (completeness[, any(filled > n)]) fail("More values than rows: check QUALITY_VARIABLES.")
update_release_csv(completeness, file.path(QUALITY_DIR, "completeness.csv"), release)
fwrite(QUALITY_VARIABLES[, .(variable, label, unit)], file.path(QUALITY_DIR, "variables.csv"))
fwrite(part("volume"), file.path(QUALITY_DIR, "volume.csv"))
jumps <- find_jumps(completeness, min_jump, min_ratio)
fwrite(jumps, file.path(QUALITY_DIR, "jumps.csv"))
fwrite(find_slow_changes(completeness, min_slow), file.path(QUALITY_DIR, "slow_changes.csv"))

code_changes <- find_code_changes(part("codes"), min_code_share)
fwrite(code_changes, file.path(QUALITY_DIR, "code_changes.csv"))

# Reports removed: 04 counts what is left after each step
left <- fread(file.path(MASTER_ROOT, "finalize_counts.csv"))
left <- setNames(left$n_rows, left$step)[c(
  "demo_loaded", "after_deleted_caseids", "after_latest_primaryid",
  "after_latest_caseid", "after_mfr_dedup", "final_demo_rows"
)]
if (left[["final_demo_rows"]] != part("volume")[, sum(released)]) {
  fail("finalize_counts.csv does not match data_master: run 04 and 05 again.")
}
fwrite(data.table(
  reason = c(
    "Nullified by the FDA or the manufacturer", "Repeated primaryid",
    "Earlier version of the same case", "Same manufacturer report number",
    "No valid drug or no valid event"
  ),
  n = -diff(unname(left))
), file.path(QUALITY_DIR, "removed.csv"))

message(sprintf("%d unusual changes in completeness, %d code changes.", nrow(jumps), nrow(code_changes)))
message("Done. Now review known_issues.csv in ", QUALITY_DIR)
