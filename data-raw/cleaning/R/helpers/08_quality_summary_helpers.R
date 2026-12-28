# ------------------------------------------------------------------------------
# Helpers for 08_quality_summary.R: profile one quarter at the three stages of
# the pipeline, then look for sudden changes across quarters.
# ------------------------------------------------------------------------------

# Values that say "unknown": counted as missing at every stage, so that the FDA
# files and the cleaned data are comparable.
PLACEHOLDERS <- c(
  "", "UNKNOWN", "UNK", "NS", "U", "COUNTRY NOT SPECIFIED",
  "PRODUCT USED FOR UNKNOWN INDICATION", "DRUG USE FOR UNKNOWN INDICATION"
)

# What is profiled. raw_*: FDA files as ingested by 02; clean_*: after 03 and
# in the release. unit "reports": share of the reports of the quarter with at
# least one value; unit "drug rows": share of the rows of the drug table.
QUALITY_VARIABLES <- fread(text = "
variable;label;unit;raw_table;raw_col;clean_table;clean_col
sex;Sex;reports;DEMO;sex;DEMO;sex
age;Age;reports;DEMO;age;DEMO;age_in_days
weight;Weight;reports;DEMO;wt;DEMO;wt_in_kgs
event_date;Event date;reports;DEMO;event_dt;DEMO;event_dt
reporter_country;Reporter country;reports;DEMO;reporter_country;DEMO;reporter_country
occr_country;Occurrence country;reports;DEMO;occr_country;DEMO;occr_country
occupation;Reporter occupation;reports;DEMO;occp_cod;DEMO;occp_cod
outcome;Outcome;reports;OUTC;outc_cod;OUTC;outc_cod
indication;Indication;reports;INDI;indi_pt;INDI;indi_pt
source;Report source;reports;RPSR;rpsr_cod;RPSR;rpsr_cod
start_date;Therapy start date;reports;THER;start_dt;THER;start_dt
onset;Time to onset;reports;;;THER;time_to_onset
route;Route;drug rows;DRUG;route;DRUG_INFO;route
dose_form;Dose form;drug rows;DRUG;dose_form;DRUG_INFO;dose_form
dose_amount;Dose amount;drug rows;DRUG;dose_amt;DRUG_INFO;dose_amt
dose_frequency;Dose frequency;drug rows;DRUG;dose_freq;DRUG_INFO;dose_freq
dechallenge;Dechallenge;drug rows;DRUG;dechal;DRUG_INFO;dechal
rechallenge;Rechallenge;drug rows;DRUG;rechal;DRUG_INFO;rechal
", sep = ";")

# Coded columns of the FDA files in which appearing or disappearing values are
# searched.
CODED_COLUMNS <- list(
  DEMO = c("sex", "occp_cod", "rept_cod"),
  DRUG = c("role_cod", "dechal", "rechal"),
  OUTC = "outc_cod"
)

# TRUE where x holds a value. Distinct values are tested once: much faster.
has_value <- function(x) {
  if (!is.character(x) && !is.factor(x)) {
    return(!is.na(x))
  }
  values <- unique(as.character(x))
  empty <- values[is.na(values) | toupper(trimws(values)) %chin% PLACEHOLDERS]
  !(as.character(x) %chin% empty)
}

# Read some columns of one quarter; columns that the quarter does not have are
# left out. NULL if there is no file.
read_quarter <- function(root, table, quarter, cols) {
  path <- file.path(root, table, sprintf("%s_%s.parquet", table, quarter))
  if (!file.exists(path)) {
    return(NULL)
  }
  present <- intersect(cols, arrow::ParquetFileReader$create(path)$GetSchema()$names)
  read_parquet_dt(path, present)
}

# Everything about one quarter: completeness, volume, codes.
profile_quarter <- function(qtr, roots) {
  completeness <- list()
  tables <- list()
  for (stage in names(roots)) {
    prefix <- if (stage == "raw") "raw" else "clean"
    spec <- QUALITY_VARIABLES[, .(
      variable, unit,
      table = get(paste0(prefix, "_table")), col = get(paste0(prefix, "_col"))
    )][nzchar(table)]

    for (tbl in unique(spec$table)) {
      cols <- unique(c(
        "primaryid", spec[table == tbl, col],
        if (stage == "raw") CODED_COLUMNS[[tbl]],
        if (stage == "released" && tbl == "DEMO") {
          c("literature", "premarketing")
        }
      ))
      tables[[stage]][[tbl]] <- read_quarter(roots[[stage]], tbl, qtr, cols)
    }
    n_reports <- nrow(tables[[stage]]$DEMO)

    completeness[[stage]] <- rbindlist(lapply(seq_len(nrow(spec)), function(i) {
      s <- spec[i]
      dt <- tables[[stage]][[s$table]]
      ok <- if (s$col %in% names(dt)) has_value(dt[[s$col]]) else logical()
      data.table(
        quarter = qtr, variable = s$variable, stage = stage,
        n = if (s$unit == "reports") n_reports else nrow(dt),
        filled = if (s$table == "DEMO" || s$unit != "reports") {
          sum(ok)
        } else {
          uniqueN(dt$primaryid[ok])
        }
      )
    }))
  }
  raw <- tables$raw
  demo <- tables$released$DEMO

  # Values of the coded columns in the FDA files, and how many of the reports
  # with each value have none after the standardization
  codes <- rbindlist(lapply(names(CODED_COLUMNS), function(tbl) {
    rbindlist(lapply(intersect(CODED_COLUMNS[[tbl]], names(raw[[tbl]])), function(col) {
      value <- toupper(trimws(raw[[tbl]][[col]]))
      lost <- NA
      if (tbl == "DEMO" && col %in% names(tables$standardized$DEMO)) {
        std <- tables$standardized$DEMO
        lost <- !has_value(std[[col]][match(raw$DEMO$primaryid, std$primaryid)])
      }
      data.table(value, lost)[!is.na(value) & nzchar(value),
        .(n = .N, n_lost = sum(lost)),
        by = value
      ][, `:=`(quarter = qtr, column = col)]
    }))
  }))

  substance <- read_quarter(roots[["released"]], "DRUG", qtr, "substance")
  volume <- data.table(
    quarter = qtr,
    received = nrow(raw$DEMO), released = nrow(demo),
    premarketing = sum(demo$premarketing), literature = sum(demo$literature),
    drug_rows = nrow(substance),
    untranslated = sum(substance$substance == "drug translation not found", na.rm = TRUE)
  )

  list(completeness = rbindlist(completeness), codes = codes, volume = volume)
}

# Usual size of the changes in a series: for each element of `change`, the median
# absolute change over the `window` elements before it, or over the whole series
# when fewer than `least` are available.
usual_change <- function(change, window = 12L, least = 8L) {
  overall <- median(abs(change), na.rm = TRUE)
  vapply(seq_along(change), function(i) {
    before <- change[seq_len(i - 1L)]
    before <- tail(before[!is.na(before)], window)
    if (length(before) < least) overall else median(abs(before))
  }, numeric(1))
}

# TRUE for changes that are both large (`points`) and unusual for the series
# (`ratio` times its usual change).
is_unusual <- function(change, points, ratio) {
  !is.na(change) & abs(change) >= points & abs(change) >= ratio * usual_change(change)
}

# Unusual changes in completeness from one quarter to the next in the release,
# and the stage at which they arise. Quarters without the variable are left out.
find_jumps <- function(completeness, points, ratio) {
  wide <- dcast(
    completeness[, .(quarter, variable, stage, pct = 100 * filled / n)],
    variable + quarter ~ stage,
    value.var = "pct"
  )[released > 0]
  setorder(wide, variable, quarter)
  stages <- c("raw", "standardized", "released")
  wide[, paste0("d_", stages) := lapply(.SD, function(x) x - shift(x)), by = variable, .SDcols = stages]
  wide[, `:=`(
    before = shift(released), usual = usual_change(d_released),
    unusual = is_unusual(d_released, points, ratio)
  ), by = variable]
  jumps <- wide[unusual == TRUE]
  jumps[, origin := fcase(
    is.na(d_raw), "Not in the FDA files (computed)",
    abs(d_raw) >= abs(d_released) / 2 & sign(d_raw) == sign(d_released), "FDA files",
    abs(d_standardized - d_raw) >= abs(d_released) / 2, "Cleaning",
    default = "Reports removed"
  )]
  jumps[, .(quarter, variable,
    before = round(before, 1), after = round(released, 1),
    change = round(d_released, 1), usual = round(usual, 1), origin
  )][order(-quarter, variable)]
}

# Slow changes, which no single quarter shows: completeness in the last four
# quarters, 5 and 10 years earlier, and in the first four quarters with the
# variable. slow: a difference of at least `points` from any of them.
find_slow_changes <- function(completeness, points) {
  released <- completeness[stage == "released" & filled > 0]
  quarters <- sort(unique(completeness$quarter))
  mean_of <- function(chosen) {
    released[quarter %in% chosen, .(pct = 100 * sum(filled) / sum(n), k = .N), by = variable][k == 4L, .(variable, pct)]
  }
  at <- function(back) mean_of(tail(head(quarters, length(quarters) - back), 4L))
  first <- released[order(quarter), .(quarter = head(quarter, 4L)), by = variable]
  start <- released[first, on = .(variable, quarter)][,
    .(start = 100 * sum(filled) / sum(n), start_quarter = min(quarter)),
    by = variable
  ]
  out <- data.table(variable = QUALITY_VARIABLES$variable)
  out[at(0L), now := i.pct, on = "variable"]
  out[at(20L), years_5 := i.pct, on = "variable"]
  out[at(40L), years_10 := i.pct, on = "variable"]
  out[start, `:=`(start = i.start, start_quarter = i.start_quarter), on = "variable"]
  cols <- c("now", "years_5", "years_10", "start")
  out[, (cols) := lapply(.SD, round, 1), .SDcols = cols]
  out[, slow := pmax(
    abs(now - years_5), abs(now - years_10), abs(now - start),
    na.rm = TRUE
  ) >= points]
  out[]
}

# Codes that appear or disappear in the FDA files: at least `min_share` % of
# the values in one of two consecutive quarters, and 10 times less in the other.
find_code_changes <- function(codes, min_share) {
  codes <- copy(codes)
  codes[, share := 100 * n / sum(n), by = .(column, quarter)]
  quarters <- sort(unique(codes$quarter))
  previous <- codes[, .(
    column, value,
    quarter = quarters[match(quarter, quarters) + 1L],
    n_before = n, share_before = share
  )][!is.na(quarter)]
  both <- merge(codes, previous, by = c("column", "value", "quarter"), all = TRUE)
  for (col in c("n", "share", "n_before", "share_before")) {
    set(both, which(is.na(both[[col]])), col, 0)
  }
  # Only between quarters that both have the column
  has_column <- unique(codes[, .(column, quarter)])
  both <- both[has_column, on = .(column, quarter), nomatch = NULL]
  both <- both[unique(previous[, .(column, quarter)]), on = .(column, quarter), nomatch = NULL]
  both[
    pmax(share, share_before) >= min_share &
      pmax(share, share_before) >= 10 * pmin(share, share_before),
    .(quarter, column, value, n_before,
      n_after = n,
      change = fifelse(share > share_before, "rises", "falls"),
      pct_lost = round(100 * n_lost / n, 1)
    )
  ][order(-quarter, column, -pmax(n_before, n_after))]
}

# Replace the rows of this release in a CSV that keeps those of earlier ones.
update_release_csv <- function(dt, path, release) {
  dt <- cbind(release = release, dt)
  if (file.exists(path)) {
    old <- fread(path, colClasses = list(character = "release"))
    this_release <- release
    dt <- rbind(old[release != this_release], dt, fill = TRUE)
  }
  fwrite(dt, path)
}
