# Findings of the re-audit of inst/app-inferr (N1-N4, N6 and aud1 M1) ----------
#
# This file deliberately does not attach inferr or ggplot2: N1 is about the
# sample-data buttons working when only server.R's libraries are attached, as
# when the app is launched from xplorerr (inferr:: and ggplot2:: must be named).

skip_on_cran()
skip_if_not_installed("inferr", "0.3.3")
skip_if_not_installed("shiny")

app_dir <- xpl_app_dir("inferr")

app_server <- function(app) {
  exprs <- parse(file = file.path(app, "server.R"))
  env <- new.env(parent = globalenv())
  value <- NULL
  for (i in seq_along(exprs)) {
    value <- eval(exprs[[i]], env)
  }
  value
}

# the value the browser submits for a selectInput: the option marked selected,
# or the first option when none is marked
xpl_selected_choice <- function(html, id) {
  block <- xpl_select_block(html, id)
  m <- regmatches(block, regexpr('value="[^"]*" selected', block))
  if (!length(m)) return("numeric")
  sub('value="([^"]*)".*', "\\1", m)
}

# load a data frame through the app's own transform/select/filter/finalise.
# The arguments are promises of the testServer block, so they are forced here.
xpl_finalise <- function(session, uploadata, trans_try, data) {
  uploadata$t <- data
  html <- paste(as.character(trans_try), collapse = "")
  nm <- names(data)
  args <- list()
  for (i in seq_along(nm)) {
    args[[paste0("data_type_", i)]] <- xpl_selected_choice(
      html, paste0("data_type_", i))
    args[[paste("new_name_", i)]] <- nm[i]
  }
  if ("prog" %in% nm) {
    args[[paste0("data_type_", which(nm == "prog"))]] <- "factor"
  }
  do.call(session$setInputs, args)
  session$setInputs(apply_changes = 1)
  session$setInputs(button_selvar_no = 1)
  session$setInputs(button_filt_no = 1)
  suppressWarnings(session$setInputs(finalok = 1))
}

test_that("N1: every sample-data button loads its data without the packages attached", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  # the four names the app used unqualified. An active binding in the global
  # environment hides the package objects without touching the search path, so
  # an unqualified read fails instead of quietly finding the dataset.
  hidden <- c("exam", "treatment", "mpg", "diamonds")
  for (nm in hidden) {
    makeActiveBinding(nm, local({
      name <- nm
      function(value) {
        if (!missing(value)) stop("unexpected assignment", call. = FALSE)
        stop("the app read the unqualified `", name, "`", call. = FALSE)
      }
    }), globalenv())
  }
  on.exit(rm(list = hidden, envir = globalenv()), add = TRUE)

  testServer(srv, {
    cases <- list(
      list(input = "mtcars_data",    data = mtcars),
      list(input = "mpg_data",       data = ggplot2::mpg),
      list(input = "hsb_data",       data = hsb),
      list(input = "exam_data",      data = inferr::exam),
      list(input = "treatment_data", data = inferr::treatment),
      list(input = "diamonds_data",  data = ggplot2::diamonds)
    )

    for (case in cases) {
      args <- stats::setNames(list(1), case$input)
      do.call(session$setInputs, args)
      session$setInputs(use_sample_data = 1)
      expect_identical(uploadata$t, case$data, info = case$input)
      expect_gt(ncol(uploadata$t), 1)
    }
  })
})

test_that("N2: the transform offers and keeps ordered, logical and POSIXct columns", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  df <- data.frame(
    num  = c(1, 2, 3, 4),
    ord  = factor(c("lo", "hi", "lo", "hi"), levels = c("lo", "hi"), ordered = TRUE),
    lgl  = c(TRUE, FALSE, TRUE, FALSE),
    when = as.POSIXct("2020-01-01 10:00:00", tz = "UTC") + c(0, 60, 120, 180)
  )

  testServer(srv, {
    uploadata$t <- df
    html <- paste(as.character(output$trans_try), collapse = "")

    # what the browser shows before the user changes anything
    types <- vapply(seq_along(df), function(i) {
      xpl_selected_choice(html, paste0("data_type_", i))
    }, character(1))
    expect_equal(types, c("numeric", "ordered", "logical", "POSIXct"))

    args <- stats::setNames(as.list(types), paste0("data_type_", seq_along(df)))
    do.call(session$setInputs, args)
    args <- stats::setNames(as.list(names(df)), paste("new_name_", seq_along(df)))
    do.call(session$setInputs, args)
    session$setInputs(apply_changes = 1)

    out <- final()
    expect_identical(out$num, df$num)
    expect_true(is.ordered(out$ord))
    expect_equal(levels(out$ord), c("lo", "hi"))
    expect_equal(as.character(out$ord), as.character(df$ord))
    expect_identical(out$lgl, df$lgl)
    expect_s3_class(out$when, "POSIXct")
    expect_equal(as.numeric(out$when), as.numeric(df$when))

    # the ordered factor is still offered to the factor-only tabs
    session$setInputs(button_selvar_no = 1)
    session$setInputs(button_filt_no = 1)
    suppressWarnings(session$setInputs(finalok = 1))
    expect_true("ord" %in% names(final_split$train))
  })
})

test_that("N3: invalid confidence levels and standard deviations are refused", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    xpl_finalise(session, uploadata, output$trans_try, hsb)

    # one-sample variance: sd must be > 0, confidence level inside (0, 1)
    session$setInputs(var_osvartest = "read", sd_osvartest = 0,
      osvartest_conf = 0.95, osvartest_type = "both", submit_osvartest = 1)
    expect_error(output$osvartest_out, "greater than 0")

    session$setInputs(sd_osvartest = -1, submit_osvartest = 2)
    expect_error(output$osvartest_out, "greater than 0")

    session$setInputs(sd_osvartest = 5, osvartest_conf = 1.5, submit_osvartest = 3)
    expect_error(output$osvartest_out, "between 0 and 1")

    session$setInputs(osvartest_conf = 95, submit_osvartest = 4)
    expect_error(output$osvartest_out, "between 0 and 1")

    # a valid level still prints the export's result
    session$setInputs(osvartest_conf = 0.95, submit_osvartest = 5)
    expect_match(output$osvartest_out, "9.337", fixed = TRUE)
    expect_match(output$osvartest_out, "95%", fixed = TRUE)

    # independent t: conf = 1.5 used to error inside the engine
    session$setInputs(var_itest1 = "female", var_itest2 = "read",
      itest_conf = 1.5, itest_type = "both", submit_itest = 1)
    expect_error(output$itest_out, "between 0 and 1")

    session$setInputs(itest_conf = 0.95, submit_itest = 2)
    expect_match(output$itest_out, "Conf. Interval", fixed = TRUE)

    # paired t: conf = 1.5 printed NaN intervals with a "150%" label
    session$setInputs(var_ptest1 = "read", var_ptest2 = "write",
      ptest_conf = 1.5, ptest_type = "both", submit_ptest = 1)
    expect_error(output$ptest_out, "between 0 and 1")

    session$setInputs(ptest_conf = 0.95, submit_ptest = 2)
    expect_match(output$ptest_out, "95%", fixed = TRUE)

    # one-sample t: an alpha outside (0, 1) has no critical value
    session$setInputs(var_ttest = "read", ttest_mu = 50, ttest_alpha = 1.5,
      ttest_type = "both", submit_ttest = 1)
    expect_error(output$ttest_out, "Alpha")

    session$setInputs(ttest_alpha = 0.05, submit_ttest = 2)
    expect_match(output$ttest_out, "0.00239", fixed = TRUE)
  })
})

test_that("N3: the two-proportion calculator refuses sample sizes and probabilities", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    session$setInputs(n1_tspropcalc = 0, n2_tspropcalc = 30,
      prop_tspropcalc1 = 0.2, prop_tspropcalc2 = 0.1,
      tspropcalc_type = "greater", submit_tspropcalc = 1)
    expect_error(output$tspropcalc_out, "at least 1")

    session$setInputs(n1_tspropcalc = 25, n2_tspropcalc = NA, submit_tspropcalc = 2)
    expect_error(output$tspropcalc_out, "at least 1")

    session$setInputs(n1_tspropcalc = 25, n2_tspropcalc = 30,
      prop_tspropcalc1 = 1.5, submit_tspropcalc = 3)
    expect_error(output$tspropcalc_out, "between 0 and 1")

    session$setInputs(prop_tspropcalc1 = NA, submit_tspropcalc = 4)
    expect_error(output$tspropcalc_out, "between 0 and 1")

    session$setInputs(prop_tspropcalc1 = 0, prop_tspropcalc2 = 0,
      submit_tspropcalc = 5)
    expect_error(output$tspropcalc_out, "undefined")

    session$setInputs(prop_tspropcalc1 = 1, prop_tspropcalc2 = 1,
      submit_tspropcalc = 6)
    expect_error(output$tspropcalc_out, "undefined")

    # valid input: z and p as in stats::prop.test(correct = FALSE)
    session$setInputs(prop_tspropcalc1 = 0.2, prop_tspropcalc2 = 0.1,
      submit_tspropcalc = 7)
    out <- output$tspropcalc_out
    phat <- (25 * .2 + 30 * .1) / 55
    z <- (.2 - .1) / sqrt(phat * (1 - phat) * (1 / 25 + 1 / 30))
    expect_match(out, sprintf("%.3f", z), fixed = TRUE)
    expect_match(out, sprintf("%.3f", pnorm(z, lower.tail = FALSE)), fixed = TRUE)
  })
})

test_that("N3: the McNemar calculator refuses negative and fractional counts", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    session$setInputs(mc_00 = -1, mc_01 = 1, mc_10 = 1, mc_11 = 1,
      submit_mcnemarc = 1)
    expect_error(output$mcnemarc_out, "whole numbers")

    session$setInputs(mc_00 = 1.5, submit_mcnemarc = 2)
    expect_error(output$mcnemarc_out, "whole numbers")

    session$setInputs(mc_00 = 0, mc_01 = 0, mc_10 = 0, mc_11 = 0,
      submit_mcnemarc = 3)
    expect_error(output$mcnemarc_out, "at least one observation")

    # valid table: chi-square, p and kappa as before
    session$setInputs(mc_00 = 10, mc_01 = 2, mc_10 = 6, mc_11 = 12,
      submit_mcnemarc = 4)
    out <- output$mcnemarc_out
    expect_match(out, "McNemar", fixed = TRUE)
    expect_false(grepl("NaN", out, fixed = TRUE))
  })
})

test_that("N4: loading data fills the one-sample mean, not NA", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  # record what the app sends to updateNumericInput
  record <- new.env(parent = emptyenv())
  app_env <- environment(srv)
  app_env$updateNumericInput <- function(session, inputId, value, ...) {
    assign(inputId, value, envir = record)
  }

  testServer(srv, {
    xpl_finalise(session, uploadata, output$trans_try, mtcars)
  })

  # mtcars' first numeric column is mpg, the variable the tab selects by default
  expect_equal(get("ttest_mu", envir = record), mean(mtcars$mpg, na.rm = TRUE))
  expect_equal(get("ttest_mu", envir = record), 20.0906, tolerance = 1e-4)
})

test_that("N6: the app uses as_tibble and all_of()", {

  app <- xpl_app_dir("inferr")
  files <- list.files(file.path(app, "logic"), pattern = "[.]R$", full.names = TRUE)
  code <- unlist(lapply(files, readLines, warn = FALSE))

  expect_false(any(grepl("as_data_frame", code, fixed = TRUE)))
  expect_true(any(grepl("as_tibble", code, fixed = TRUE)))
  expect_true(any(grepl("select(all_of(input$dplyr_selvar))", code, fixed = TRUE)))
})

test_that("aud1 M1: the two-variance tabs show the two-sided p as well", {

  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  f <- var(hsb$read) / var(hsb$write)
  two_sided <- 2 * min(pf(f, 199, 199), pf(f, 199, 199, lower.tail = FALSE))

  testServer(srv, {
    xpl_finalise(session, uploadata, output$trans_try, hsb)

    session$setInputs(var_tsvartest1 = "read", var_tsvartest2 = "write",
      tsvartest_type = "all", submit_tsvartest = 1)
    out <- output$tsvartest_out
    expect_match(out, "Pr(|F| > f) = 0.2688", fixed = TRUE)
    line <- grep("Pr\\(\\|F\\| > f\\)", strsplit(out, "\n")[[1]], value = TRUE)[1]
    shown <- as.numeric(sub(".*= ", "", line))
    expect_equal(shown, round(two_sided, 4))

    # one-sided choices are unchanged
    session$setInputs(tsvartest_type = "greater", submit_tsvartest = 2)
    expect_false(grepl("Pr(|F| > f)", output$tsvartest_out, fixed = TRUE))

    # the grouped tab shows it too
    session$setInputs(var_tsvartestg1 = "read", var_tsvartestg2 = "female",
      tsvartestg_type = "all", submit_tsvartestg = 1)
    out_g <- output$tsvartestg_out
    expect_match(out_g, "Pr(|F| > f) =", fixed = TRUE)
    fg <- var(hsb$read[hsb$female == 0]) / var(hsb$read[hsb$female == 1])
    n1 <- sum(hsb$female == 0) - 1
    n2 <- sum(hsb$female == 1) - 1
    two_g <- 2 * min(pf(fg, n1, n2), pf(fg, n1, n2, lower.tail = FALSE))
    expect_match(out_g, sprintf("%.4f", two_g), fixed = TRUE)
  })
})
