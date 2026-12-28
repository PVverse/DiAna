#' Check that a dataset has the required columns
#' @noRd
check_columns <- function(dt, cols, arg) {
  if (!is.data.frame(dt)) {
    stop("`", arg, "` must be a data.frame or data.table.", call. = FALSE)
  }
  missing <- setdiff(cols, names(dt))
  if (length(missing) > 0L) {
    stop("`", arg, "` is missing column(s): ",
      paste(missing, collapse = ", "), ".",
      call. = FALSE
    )
  }
  invisible(TRUE)
}

#' Normalise a selection into a named list of term groups
#'
#' Accepts a character vector (each term is its own group) or a list whose
#' elements are character vectors (or lists) of terms to collapse, as in
#' DiAna. Unnamed groups are labelled by their first term.
#' @noRd
as_term_groups <- function(x, arg) {
  if (is.null(x) || length(x) == 0L) {
    stop("`", arg, "` must contain at least one term.", call. = FALSE)
  }
  if (is.list(x)) {
    groups <- lapply(x, function(e) unique(as.character(unlist(e))))
    nms <- names(x)
    if (is.null(nms)) nms <- rep("", length(groups))
    first <- vapply(groups, function(g) if (length(g)) g[[1]] else "", character(1))
    nms[is.na(nms) | nms == ""] <- first[is.na(nms) | nms == ""]
  } else {
    terms <- unique(as.character(x))
    groups <- as.list(terms)
    nms <- terms
  }
  empty <- lengths(groups) == 0L
  if (any(empty)) stop("`", arg, "` contains empty groups.", call. = FALSE)
  if (anyDuplicated(nms)) stop("`", arg, "` has duplicated group names.", call. = FALSE)
  names(groups) <- nms
  groups
}

#' Do the groups need their own labels?
#'
#' `selected` is the output of format_input_disproportionality(). `FALSE` if each
#' group is a single term with the name of the term, so no grouping is needed.
#' @noRd
has_custom_names <- function(selected) {
  !identical(names(selected), as.character(unlist(selected)))
}

#' Undo the numbering added by c() to the names of a group
#'
#' `c("TGA" = list("a", "b"))` has names "TGA1" and "TGA2": both become "TGA".
#' Only consecutive names numbered 1, 2, ... are changed, so names that simply
#' end in digits (e.g. "interleukin 6", "interleukin 2") are kept.
#' @noRd
undo_c_numbering <- function(nms) {
  original <- nms
  i <- 1L
  while (i < length(nms)) {
    size <- 1L
    if (grepl(".1$", original[i])) {
      stem <- sub("1$", "", original[i])
      while (i + size <= length(nms) && original[i + size] == paste0(stem, size + 1L)) {
        size <- size + 1L
      }
      if (size > 1L) {
        nms[seq(i, length.out = size)] <- stem
        message(
          "Terms named \"", original[i], "\" to \"", original[i + size - 1L],
          "\" are analyzed together as \"", stem, "\". To keep them separate, see ",
          "the details in ?format_input_disproportionality."
        )
      }
    }
    i <- i + size
  }
  nms
}

#' Unique report IDs for each term group
#' @noRd
pids_by_group <- function(ids, terms, groups) {
  terms <- as.character(terms)
  lapply(groups, function(g) unique(ids[terms %in% g]))
}

#' Intersection of two vectors of unique IDs
#' @noRd
fast_intersect <- function(a, b) a[a %in% b]

#' Counts of the 2x2 table for many pairs of drug and event at once
#' @param drug,event Groups of each pair (vectors of the same length).
#' @param drug_reports,event_reports Data tables with the columns `group` and
#'   `primaryid`, one row per report of each group. Only reports in the total.
#' @param total Total number of reports, one for all the pairs or one for each.
#' @return A data.table with one row per pair, in the order given.
#' @noRd
count_pairs <- function(drug, event, drug_reports, event_reports, total) {
  drugs <- unique(as.character(drug))
  events <- unique(as.character(event))
  d <- drug_reports[, .(primaryid, drug = match(as.character(group), drugs))]
  e <- event_reports[, .(primaryid, event = match(as.character(group), events))]
  both <- e[d, on = "primaryid", nomatch = NULL, allow.cartesian = TRUE][, .N, by = c("drug", "event")]

  pairs <- data.table(drug = match(as.character(drug), drugs), event = match(as.character(event), events))
  D <- as.numeric(tabulate(d$drug, length(drugs)))[pairs$drug]
  E <- as.numeric(tabulate(e$event, length(events)))[pairs$event]
  D_E <- as.numeric(both[pairs, on = c("drug", "event")]$N)
  D_E[is.na(D_E)] <- 0
  data.table(D_E, D_nE = D - D_E, D, nD_E = E - D_E, E, nD_nE = total - (D + E - D_E))
}

#' Workspace objects that DiAna functions use as defaults, and how to create them
#' @noRd
workspace_objects <- c(
  Drug = 'import("DRUG")', Reac = 'import("REAC")', Demo = 'import("DEMO")',
  Demo_supp = 'import("DEMO_SUPP")', Indi = 'import("INDI")', Outc = 'import("OUTC")',
  Ther = 'import("THER")', Doses = 'import("DOSES")', Drug_supp = 'import("DRUG_SUPP")',
  Drug_name = 'import("DRUG_NAME")', MedDRA = "import_MedDRA()", ATC = "import_ATC()",
  FAERS_version = 'FAERS_version <- "25Q4"',
  pids_drug = NA, pids_event = NA
)

#' Stop with a clear message when a workspace object is missing
#' @param name Name of the missing object, e.g. "Drug".
#' @param arg Argument whose default needs the object, if any.
#' @noRd
stop_missing_object <- function(name, arg = NULL) {
  how <- workspace_objects[name]
  fix <- if (is.na(how)) "" else paste0("Run `", how, "` first")
  if (!is.null(arg)) {
    fix <- paste0(fix, if (nzchar(fix)) ", or " else "", "pass `", arg, "` explicitly")
    datasets <- ls(getNamespaceInfo(asNamespace("DiAna"), "lazydata"))
    sample_name <- datasets[tolower(datasets) == tolower(paste0("sample_", name))]
    if (length(sample_name) == 1L) {
      fix <- paste0(fix, " (e.g. `", arg, " = ", sample_name, "`)")
    }
    msg <- paste0("`", arg, "` was not supplied, and its default needs `", name, "`, which was not found in your workspace.")
  } else {
    msg <- paste0("`", name, "` was not found in your workspace.")
  }
  stop(msg, " ", fix, ".", call. = FALSE)
}

#' Check that the defaults of unsupplied arguments can be found
#'
#' Several DiAna functions default to tables in the user's workspace
#' (e.g. `drug_data = Drug`). For each argument in `args` that the caller did
#' not supply, this checks that the DiAna objects its default refers to exist,
#' without evaluating the default. Call it where the argument is first used.
#' @param args Names of the arguments to check.
#' @noRd
check_workspace_defaults <- function(args) {
  env <- parent.frame()
  defaults <- formals(sys.function(sys.parent()))
  for (arg in args) {
    if (!eval(call("missing", as.name(arg)), env)) next
    needed <- intersect(all.vars(defaults[[arg]]), names(workspace_objects))
    for (name in needed) {
      if (!exists(name, envir = env)) stop_missing_object(name, arg)
    }
  }
  invisible(TRUE)
}

#' Check that an object used directly by a function exists in the workspace
#' @noRd
check_workspace_object <- function(name) {
  if (!exists(name, envir = parent.frame())) stop_missing_object(name)
  invisible(TRUE)
}

#' Root folder of the DiAna project, where data/ and external_sources/ live
#'
#' A wrapper around here::here(), so tests can point it to a temporary folder.
#' @noRd
diana_root <- function() here::here()

#' Get the MedDRA or ATC dictionary, reading the file only when needed
#'
#' Uses, in order: the table passed by the user; the table already in the
#' caller's workspace (e.g. `MedDRA` loaded with import_MedDRA()); the file in
#' external_sources/. This avoids re-reading the file on every call.
#' @param table The table passed by the user, or NULL.
#' @param name "MedDRA" or "ATC".
#' @noRd
get_dictionary <- function(table, name = c("MedDRA", "ATC")) {
  name <- match.arg(name)
  if (!is.null(table)) {
    return(table)
  }
  env <- parent.frame()
  if (exists(name, envir = env)) {
    return(get(name, envir = env))
  }
  if (name == "MedDRA") {
    import_MedDRA(env = environment())
  } else {
    import_ATC(env = environment())
  }
}

#' Reporting odds ratio from a 2x2 table, with Fisher's exact test
#'
#' The conditional maximum likelihood estimate of the odds ratio, its 95%
#' confidence interval and the two-sided p-value of Fisher's exact test.
#' @param tab A 2x2 matrix.
#' @param conf.level Confidence level of the interval.
#' @noRd
fisher_or <- function(tab, conf.level = 0.95) {
  x <- tab[1, 1]
  m <- sum(tab[, 1])
  n <- sum(tab[, 2])
  k <- sum(tab[1, ])
  lo <- max(0, k - n)
  hi <- min(k, m)
  support <- lo:hi
  logdc <- stats::dhyper(support, m, n, k, log = TRUE)
  # Noncentral hypergeometric density, for a log odds ratio `u`
  dnhyper <- function(u) {
    d <- logdc + u * support
    d <- exp(d - max(d))
    d / sum(d)
  }
  p_lower <- function(u) sum(dnhyper(u)[support <= x])
  p_upper <- function(u) sum(dnhyper(u)[support >= x])
  mean_x <- function(u) sum(support * dnhyper(u))
  # The functions are monotone in u: search from 0 (OR = 1) outwards
  solve_u <- function(f) {
    stats::uniroot(f, c(-1, 1), extendInt = "yes", tol = 1e-10, maxiter = 10000)$root
  }
  alpha <- (1 - conf.level) / 2
  est <- if (x == lo) 0 else if (x == hi) Inf else exp(solve_u(\(u) mean_x(u) - x))
  lower <- if (x == lo) 0 else exp(solve_u(\(u) p_upper(u) - alpha))
  upper <- if (x == hi) Inf else exp(solve_u(\(u) p_lower(u) - alpha))
  # Two-sided p-value as in fisher.test(): tables no more likely than the observed
  d <- exp(logdc - max(logdc))
  d <- d / sum(d)
  p <- min(1, sum(d[d <= d[x - lo + 1] * (1 + 1e-7)]))
  list(OR = est, lower = lower, upper = upper, p = p)
}

#' Reporting odds ratio for many drug-event combinations
#'
#' Fisher's exact test on the 2x2 table of each combination. The estimates are
#' not rounded.
#' @param D_E,D_nE,nD_E,nD_nE Vectors of counts: reports with drug and event,
#'   drug without event, event without drug, neither.
#' @return A list of four vectors: ROR_median, ROR_lower, ROR_upper, p_value.
#' @noRd
ror_fisher <- function(D_E, D_nE, nD_E, nD_nE) {
  res <- vapply(seq_along(D_E), function(i) {
    or <- fisher_or(matrix(c(D_E[i], nD_E[i], D_nE[i], nD_nE[i]), nrow = 2))
    c(or$OR, or$lower, or$upper, or$p)
  }, numeric(4))
  list(
    ROR_median = res[1, ],
    ROR_lower = res[2, ],
    ROR_upper = res[3, ],
    p_value = res[4, ]
  )
}

#' Reporting odds ratio with Woolf's interval, from pvda
#'
#' With an empty cell the interval cannot be calculated: limits and p-value are
#' `NA`. The p-value comes from the same log-normal approximation.
#' @inheritParams ror_fisher
#' @return A list of four vectors: ROR_median, ROR_lower, ROR_upper, p_value.
#' @noRd
ror_woolf <- function(D_E, D_nE, nD_E, nD_nE) {
  if (length(D_E) == 0L) {
    return(rep(list(numeric()), 4))
  }
  ror <- pvda::ror(D_E, D_nE, nD_E, nD_nE)
  se <- sqrt(1 / D_E + 1 / D_nE + 1 / nD_E + 1 / nD_nE)
  se[is.infinite(se)] <- NA
  list(
    ROR_median = ifelse(is.nan(ror$ror), NA_real_, ror$ror),
    ROR_lower = ifelse(is.na(se), NA_real_, ror$ror2.5),
    ROR_upper = ifelse(is.na(se), NA_real_, ror$ror97.5),
    p_value = 2 * stats::pnorm(-abs(log(ror$ror)) / se)
  )
}

#' Reporting odds ratio with the method chosen by the user
#' @noRd
ror_estimate <- function(D_E, D_nE, nD_E, nD_nE, ror_method) {
  ror <- if (ror_method == "fisher") ror_fisher else ror_woolf
  ror(D_E, D_nE, nD_E, nD_nE)
}

#' Information component for many drug-event combinations, from pvda
#'
#' @param D_E Reports with drug and event; D reports with drug; E reports
#'   with event; TOT all reports.
#' @return A list of three vectors: IC_median, IC_lower, IC_upper.
#' @noRd
ic_estimate <- function(D_E, D, E, TOT) {
  if (length(D_E) == 0L) {
    return(rep(list(numeric()), 3))
  }
  ic <- pvda::ic(obs = D_E, exp = as.numeric(D) * E / TOT)
  list(IC_median = ic$ic, IC_lower = ic$ic2.5, IC_upper = ic$ic97.5)
}

#' Anderson-Darling test, or missing if there is nothing to compare
#'
#' `ad_test()` gives a p-value of 1 if one of the samples is empty.
#' @return The test statistic and the p-value.
#' @noRd
ad_test_or_na <- function(x, y) {
  if (length(x) == 0L || length(y) == 0L) {
    return(c(NA_real_, NA_real_))
  }
  twosamples::ad_test(x, y)
}

#' Convert a column to the type of another
#'
#' If `like` is a factor, `x` becomes a factor too (ordered if `like` is), with
#' its values as levels in the order they appear; otherwise `x` becomes
#' character.
#' @noRd
as_type_of <- function(x, like) {
  x <- as.character(x)
  if (!is.factor(like)) {
    return(x)
  }
  factor(x, levels = unique(x), ordered = is.ordered(like))
}

#' Text of an estimate with its interval, rounded to two decimals
#'
#' "not estimable" where the estimate or its limits are missing, e.g. the limits
#' of the PRR with 0 cases.
#' @noRd
format_estimate <- function(median, lower, upper) {
  limits <- ifelse(is.na(lower) | is.na(upper), "not estimable", paste0(round(lower, 2), "-", round(upper, 2)))
  ifelse(is.na(median), "not estimable", paste0(round(median, 2), " (", limits, ")"))
}

#' Is the analysis restricted to a set of reports?
#'
#' `FALSE` for the default, "none" (the entire database); `TRUE` for one or more
#' report IDs. An empty restriction is an error: it usually comes from a filter
#' that matched no reports, and must not be taken as the entire database.
#' @noRd
is_restricted <- function(restriction) {
  if (identical(restriction, "none")) {
    return(FALSE)
  }
  if (all(is.na(restriction))) {
    stop("`restriction` contains no reports. Check the filter used to select them, ",
      "or use `restriction = \"none\"` to analyze the entire database.",
      call. = FALSE
    )
  }
  # e.g. "None" or "suspects"
  if (is.character(restriction) && all(is.na(suppressWarnings(as.numeric(restriction))))) {
    stop("`restriction` must be \"none\" or a vector of report IDs (primaryid).", call. = FALSE)
  }
  TRUE
}

#' Wrappers around interactive() and askYesNo(), so tests can mock them
#' @noRd
is_interactive <- function() interactive()

#' @noRd
ask_yes_no <- function(msg) utils::askYesNo(msg, default = FALSE)

#' Check that the selected terms exist in the database
#'
#' Lists the terms that were not found. In an interactive session it then asks
#' whether to stop and revise the query; otherwise it warns and continues.
#' @param selected Character vector or (nested) list of selected terms.
#' @param available Terms present in the database.
#' @param what Plural noun used in the message, e.g. "drugs" or "events".
#' @return Invisibly, the terms that were not found.
#' @noRd
check_terms_found <- function(selected, available, what) {
  not_found <- setdiff(as.character(unlist(selected)), as.character(available))
  if (length(not_found) == 0L) {
    return(invisible(character(0)))
  }
  msg <- paste0(
    "Not all the ", what, " selected were found in the database. ",
    "Check these terms for misspellings or alternative nomenclature: ",
    paste(not_found, collapse = "; "), "."
  )
  if (!is_interactive()) {
    warning(msg, call. = FALSE)
    return(invisible(not_found))
  }
  message(msg)
  if (isTRUE(ask_yes_no("Would you like to revise the query?"))) {
    stop("Revise the query and run the command again.", call. = FALSE)
  }
  invisible(not_found)
}

#' Warn about groups that match no report
#' @noRd
warn_empty <- function(pids, arg) {
  empty <- names(pids)[lengths(pids) == 0L]
  if (length(empty) > 0L) {
    warning("No reports found in `", arg, "` for: ",
      paste(empty, collapse = ", "), ".",
      call. = FALSE
    )
  }
  invisible(NULL)
}

#' Check an argument that accepts only some values
#'
#' A clear error for misspelled options, naming the argument and the values
#' accepted. The match is exact, unlike `match.arg()`.
#' @param value The value supplied by the user.
#' @param choices The values accepted.
#' @param arg Name of the argument, used in the message.
#' @noRd
check_option <- function(value, choices, arg) {
  if (length(value) == 1L && value %in% choices) {
    return(invisible(TRUE))
  }
  stop("`", arg, "` must be one of ", paste0("\"", choices, "\"", collapse = ", "),
    ", not ", paste0("\"", as.character(unlist(value)), "\"", collapse = ", "), ".",
    call. = FALSE
  )
}

#' Colors for the groups of a nested plot
#'
#' One color per group: the first seven are the original DiAna palette.
#' @param groups The column with the groups.
#' @noRd
nested_palette <- function(groups) {
  n <- max(nlevels(groups), length(unique(groups)))
  colors <- c(
    "goldenrod", "steelblue", "salmon2", "green4", "brown", "violet", "blue4",
    "turquoise3", "deeppink3", "gray40", "olivedrab3", "tan4", "purple4", "black"
  )
  if (n > length(colors)) {
    colors <- c(colors, grDevices::hcl.colors(n - length(colors), "Dark 3"))
  }
  colors[seq_len(n)]
}

#' Reports that make up the total: those in Demo, within the restriction
#'
#' Every report in the DiAna data has at least one event: if some have none, the
#' tables probably come from different data, or `reac_data` was filtered.
#' @return A vector of unique report IDs.
#' @noRd
total_reports <- function(demo_data, reac_data, restriction) {
  reports <- unique(demo_data[["primaryid"]])
  with_events <- length(unique(reac_data[["primaryid"]]))
  if (with_events != length(reports)) {
    warning("`demo_data` has ", length(reports), " reports and `reac_data` ", with_events,
      ": check that they come from the same data. The total is the reports in `demo_data`. To analyze only some reports, use `restriction`.",
      call. = FALSE
    )
  }
  if (is_restricted(restriction)) {
    reports <- reports[reports %in% restriction]
  }
  if (length(reports) == 0L) {
    stop("There are no reports to analyze: none of those in `restriction` is in `demo_data`.", call. = FALSE)
  }
  reports
}

#' Keep the drugs recorded with the chosen roles
#' @noRd
select_drug_role <- function(drug_data, drug_role) {
  for (role in drug_role) check_option(role, c("PS", "SS", "I", "C"), "drug_role")
  check_columns(drug_data, "role_cod", "drug_data")
  selected <- drug_data[drug_data$role_cod %in% drug_role]
  if (nrow(selected) == 0L) {
    stop("`drug_data` has no drugs with the roles in `drug_role`: ", paste(drug_role, collapse = ", "), ".", call. = FALSE)
  }
  selected
}

#' Path of an Excel file, given with or without the extension
#' @noRd
xlsx_path <- function(file_name, suffix = "") {
  paste0(sub("\\.xlsx$", "", file_name), suffix, ".xlsx")
}

#' Accept the old names of the arguments (e.g. `temp_drug`), with a warning
#'
#' Call it first in the function: each `temp_*` argument supplied by the user
#' is passed on to its new name, e.g. `drug_data`.
#' @noRd
use_renamed_arguments <- function() {
  env <- parent.frame()
  old <- grep("^temp_", names(formals(sys.function(sys.parent()))), value = TRUE)
  old <- old[!vapply(old, \(arg) eval(call("missing", as.name(arg)), env), logical(1))]
  if (length(old) == 0L) {
    return(invisible())
  }
  new <- paste0(sub("^temp_", "", old), "_data")
  new[old == "temp_d"] <- "drug_data"
  new[old == "temp_d_name"] <- "drug_name_data"
  for (i in seq_along(old)) assign(new[i], get(old[i], envir = env), envir = env)
  .Deprecated(msg = paste0(
    "Some arguments have a new name: use ",
    paste0("`", new, "` instead of `", old, "`", collapse = ", "), "."
  ))
}
