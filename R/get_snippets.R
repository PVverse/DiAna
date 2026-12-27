#' Install the RStudio snippets of DiAna
#'
#' Adds the snippets included in DiAna to your RStudio R snippets. It works
#' offline. After running it, write `new_FAERS_project` in an R script and
#' RStudio completes it with the structure of a new project.
#'
#' The snippets are merged into your existing R snippets file: snippets with
#' the same name are replaced, all the others are kept. The function asks
#' before changing the file, and runs only in interactive sessions.
#'
#' @return Invisibly, the path of the updated snippets file. This function is called for its side effects, which include installing RStudio snippets.
#' @examples
#' \dontrun{
#' # This example modifies the RStudio snippets of the user, after asking.
#' # It should not be run at the check.
#' snippets_install()
#' }
#' @export
snippets_install <- function() {
  if (!is_interactive()) {
    stop("snippets_install() modifies your RStudio snippets and can only be run interactively.",
      call. = FALSE
    )
  }
  path <- snippets_path()
  if (!file.exists(path)) {
    stop("The RStudio snippets file ", path, " was not found. ",
      "Open Tools > Edit Code Snippets in RStudio, save the R snippets once, and run this function again.",
      call. = FALSE
    )
  }
  if (!isTRUE(ask_yes_no(paste0(
    "This command will add the DiAna snippets to ", path, ".",
    "\nExisting snippets with the same name will be replaced.",
    "\nDo you want to continue?"
  )))) {
    stop("The snippets were not installed.", call. = FALSE)
  }
  new <- parse_snippets(readLines(system.file("snippets", "r.snippets", package = "DiAna"), warn = FALSE))
  snippets <- utils::modifyList(parse_snippets(readLines(path, warn = FALSE)), new)
  writeLines(format_snippets(snippets), path)
  message(length(new), " snippets installed in ", path, ".")
  invisible(path)
}

#' Location of the user's RStudio R snippets file
#' @noRd
snippets_path <- function() {
  if (.Platform$OS.type == "windows") {
    dir <- file.path(Sys.getenv("APPDATA"), "RStudio", "snippets")
  } else {
    dir <- file.path(path.expand("~"), ".config", "rstudio", "snippets")
  }
  file.path(dir, "r.snippets")
}

#' Parse the lines of a .snippets file into a named list of snippet bodies
#' @noRd
parse_snippets <- function(lines) {
  is_header <- grepl("^snippet ", lines)
  group <- cumsum(is_header)
  keep <- group > 0
  if (!any(keep)) {
    return(list())
  }
  bodies <- lapply(split(lines[keep], group[keep]), function(x) paste(x[-1], collapse = "\n"))
  names(bodies) <- sub("^snippet ", "", lines[is_header])
  bodies
}

#' Turn a named list of snippet bodies back into the text of a .snippets file
#' @noRd
format_snippets <- function(snippets) {
  paste0("snippet ", names(snippets), "\n", unlist(snippets, use.names = FALSE))
}
