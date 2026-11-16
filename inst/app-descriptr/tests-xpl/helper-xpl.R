# Helpers for the xplorerr app tests.
#
# The tests drive the app with shiny::testServer() and compare the displayed
# output with a direct call of descriptr. Set XPL_APP_DIR to run the same tests
# against another copy of the app (used to show that they fail on df79783).

xpl_app_dir <- function() {
  dir <- Sys.getenv("XPL_APP_DIR", "")
  if (nzchar(dir)) {
    return(normalizePath(dir, winslash = "/", mustWork = TRUE))
  }

  # the tests live in <app>/tests-xpl; walk up until the app root is found so
  # the tests also work when several test directories run in one session
  for (start in c(getwd(), testthat::test_path())) {
    d <- tryCatch(normalizePath(start, winslash = "/", mustWork = TRUE),
      error = function(e) NA_character_)
    if (is.na(d)) next
    for (i in 1:6) {
      if (file.exists(file.path(d, "server.R")) &&
          dir.exists(file.path(d, "logic"))) {
        return(d)
      }
      d <- dirname(d)
    }
  }
  stop("cannot find the app directory; set XPL_APP_DIR")
}

xpl_data_type <- function(x) {
  types <- c('numeric', 'factor', 'Date', 'character', 'integer', 'ordered', 'logical', 'POSIXct')
  hit <- intersect(class(x), types)
  if (length(hit) > 0) hit[1] else types[1]
}

# set the inputs the transform UI would create for every column
xpl_set_transform <- function(session, data, types = NULL, new_names = NULL,
                              date_formats = NULL) {
  n <- length(data)
  if (is.null(types)) types <- vapply(data, xpl_data_type, character(1))
  if (is.null(new_names)) new_names <- names(data)

  args <- stats::setNames(as.list(types), paste0("data_type_", seq_len(n)))
  do.call(session$setInputs, args)

  # the UI ids keep the space: new_name_ 1, new_name_ 2, ...
  args <- stats::setNames(as.list(new_names), paste("new_name_", seq_len(n)))
  do.call(session$setInputs, args)

  if (!is.null(date_formats)) {
    args <- stats::setNames(as.list(date_formats), paste0("date_type_", seq_len(n)))
    args <- args[!vapply(args, is.null, logical(1))]
    do.call(session$setInputs, args)
  }

  invisible(NULL)
}

# uploadata -> transform -> select variables -> filter -> screen -> EDA
xpl_drive_descriptr <- function(session, uploadata, final, final_sel, filt_data,
                                final_split, data, vars = NULL, filter = NULL,
                                types = NULL, new_names = NULL,
                                date_formats = NULL) {
  uploadata$t <- data
  xpl_set_transform(session, data, types = types, new_names = new_names,
    date_formats = date_formats)
  session$setInputs(apply_changes = 1)

  session$setInputs(button_selvar_yes = 1)
  session$setInputs(dplyr_selvar = if (is.null(vars)) names(final()) else vars)
  session$setInputs(submit_dply_selvar = 1)

  if (is.null(filter)) {
    session$setInputs(button_filt_no = 1)
  } else {
    session$setInputs(button_filt_yes = 1)
    session$setInputs(dplyr_filter = filter$col,
      dplyr_filt_op = filter$op, dplyr_filt_val = filter$value)
    session$setInputs(submit_dply_filt = 1)
  }

  session$setInputs(finalok = 1)
  invisible(NULL)
}

xpl_lines <- function(x) {
  out <- strsplit(paste(x, collapse = "\n"), "\n", fixed = TRUE)[[1]]
  out <- sub("[[:space:]]+$", "", out)
  while (length(out) && (!nzchar(out[length(out)]) || out[length(out)] == "NULL")) {
    out <- out[-length(out)]
  }
  out
}

# capture what the app would print: descriptr's summary/frequency functions
# print the table and return NULL, others return an object with a print method
xpl_printed <- function(expr) {
  xpl_lines(capture.output(expr))
}
