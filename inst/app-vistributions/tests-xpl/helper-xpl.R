# Helpers for the xplorerr app tests.
#
# The vistributions app has no data step: each tab calls one vistributions
# export. The tests source the app's own logic file with a stub renderPlot()
# that returns a function for the output, so the ggplot and its caption can be
# read without a browser. Set XPL_APP_DIR to run the tests against another copy
# of the app (used to show that they fail on df79783).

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
