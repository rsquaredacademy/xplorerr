# Helpers for the xplorerr app tests (descriptr, rfm and vistributions apps).
#
# The tests drive each app with shiny::testServer() and compare the displayed
# output with a direct call of the sibling package.

xpl_app_dir <- function(name) {
  # a test can point at another copy of an app with XPL_APP_DIR_<NAME>, for
  # example XPL_APP_DIR_RFM (used to show that the tests fail on df79783)
  dir <- Sys.getenv(paste0("XPL_APP_DIR_", toupper(name)), "")
  if (nzchar(dir)) {
    return(normalizePath(dir, winslash = "/", mustWork = TRUE))
  }

  # installed package, or the source tree under devtools::load_all()
  dir <- system.file(paste0("app-", name), package = "xplorerr")
  if (nzchar(dir)) {
    return(normalizePath(dir, winslash = "/", mustWork = TRUE))
  }

  # source tree: walk up from the test directory to the package root
  d <- normalizePath(testthat::test_path(), winslash = "/", mustWork = TRUE)
  for (i in 1:6) {
    candidate <- file.path(d, "inst", paste0("app-", name))
    if (file.exists(file.path(d, "DESCRIPTION")) && dir.exists(candidate)) {
      return(candidate)
    }
    d <- dirname(d)
  }
  stop("cannot find the app directory for app-", name)
}

xpl_data_type <- function(x) {
  types <- c('numeric', 'factor', 'Date', 'character', 'integer', 'ordered', 'logical', 'POSIXct')
  hit <- intersect(class(x), types)
  if (length(hit) > 0) hit[1] else types[1]
}

# set the inputs the transform UI would create for every column
#
# `gap` is the separator in the rename ids. inferr, descriptr and rfm build
# them with paste() (new_name_ 1, with a space); olsrr, blorr and visualize
# build them with paste0() (new_name_1, no space).
xpl_transform_gap <- function(app) {
  if (app %in% c("olsrr", "blorr", "visualize")) "" else " "
}

xpl_set_transform <- function(session, data, types = NULL, new_names = NULL,
                              date_formats = NULL, gap = " ", app = NULL) {
  if (!is.null(app)) gap <- xpl_transform_gap(app)
  n <- length(data)
  if (is.null(types)) types <- vapply(data, xpl_data_type, character(1))
  if (is.null(new_names)) new_names <- names(data)

  args <- stats::setNames(as.list(types), paste0("data_type_", seq_len(n)))
  do.call(session$setInputs, args)

  args <- stats::setNames(as.list(new_names),
    paste0("new_name_", gap, seq_len(n)))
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
# uploadata -> transform -> select variables -> screen
xpl_drive_rfm <- function(session, uploadata, final, final_sel, final_split, data,
                          vars = NULL, date_formats = NULL) {
  uploadata$t <- data
  xpl_set_transform(session, data, date_formats = date_formats)
  session$setInputs(apply_changes = 1)

  session$setInputs(button_selvar_yes = 1)
  session$setInputs(dplyr_selvar = if (is.null(vars)) names(final()) else vars)
  session$setInputs(submit_dply_selvar = 1)
  session$setInputs(finalok = 1)
  invisible(NULL)
}

# the branch of an HTML select with the given input id
xpl_select_block <- function(html, id) {
  i <- regexpr(paste0('id="', id, '"'), html, fixed = TRUE)
  if (i < 0) return("")
  j <- regexpr("</select>", substring(html, i), fixed = TRUE)
  substr(html, i, i + j - 1)
}
xpl_vist_outputs <- function(app, file, inputs) {
  env <- new.env(parent = globalenv())
  env$input <- as.list(inputs)
  env$output <- list()
  env$renderPlot <- function(expr, ...) {
    e <- substitute(expr)
    pf <- parent.frame()
    function() eval(e, envir = pf)
  }
  env$print <- function(x, ...) invisible(x)

  # the app calls the vistributions exports unqualified
  for (nm in getNamespaceExports("vistributions")) {
    env[[nm]] <- getExportedValue("vistributions", nm)
  }

  sys.source(file.path(app, "logic", file), envir = env)
  env$output
}

xpl_vist_plot <- function(app, file, inputs, output_id) {
  xpl_vist_outputs(app, file, inputs)[[output_id]]()
}

# the numeric probability printed in a caption such as
# "P(X < 2) = 97.7%" or "P(X) <= 1 = 0.149" (a fraction, not a percentage)
xpl_caption_prob <- function(subtitle) {
  if (grepl("%", subtitle, fixed = TRUE)) {
    value <- sub(".*= *([0-9.eE+-]+)%.*", "\\1", subtitle)
    value <- suppressWarnings(as.numeric(value)) / 100
  } else {
    value <- sub(".*= *([0-9.eE+-]+).*", "\\1", subtitle)
    value <- suppressWarnings(as.numeric(value))
  }
  value
}

# "P(X <= 1) <= 0.05, but P(X <= 2) > 0.05" -> list of claims
xpl_binom_claims <- function(subtitle) {
  matches <- regmatches(subtitle,
    gregexpr("P\\(X (<=|>=) [0-9]+\\) [<>=]+ [0-9.eE+-]+", subtitle))[[1]]
  lapply(matches, function(x) {
    parts <- regmatches(x,
      regexec("P\\(X (<=|>=) ([0-9]+)\\) ([<>=]+) ([0-9.eE+-]+)", x))[[1]]
    list(dir = parts[2], k = as.numeric(parts[3]), op = parts[4],
      tp = as.numeric(parts[5]))
  })
}

xpl_binom_claim_true <- function(claim, n, p) {
  prob <- if (claim$dir == "<=") {
    stats::pbinom(claim$k, n, p)
  } else {
    stats::pbinom(claim$k - 1, n, p, lower.tail = FALSE)
  }
  f <- switch(claim$op,
    "<" = `<`, "<=" = `<=`, ">" = `>`, ">=" = `>=`)
  f(prob, claim$tp)
}
