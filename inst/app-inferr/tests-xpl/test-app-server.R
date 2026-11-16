# Server-level tests for inst/app-inferr ---------------------------------------
#
# These drive the real app server (server.R plus its logic files) with
# shiny::testServer(), load HSB through the app's own sample button and
# transform/select/filter/finalise steps, and assert the numbers the app
# actually shows. They cover the first audit's A1-4 (one sample t), H2
# (one-proportion alternative), H3 (two-variance variables tab), H15 (ANOVA
# text factors), the shared Transform (Date, names with spaces) and Filter
# (defunct filter_()) bugs.
#
# Run from the package root:
#   testthat::test_file("inst/app-inferr/tests-xpl/test-app-server.R")

library(testthat)
library(shiny)
library(inferr)

app_dir <- local({
  find_app_dir <- function() {
    dir <- normalizePath(getwd())
    for (i in 0:5) {
      if (file.exists(file.path(dir, "xpl-helpers.R"))) {
        return(dir)
      }
      candidate <- file.path(dir, "inst", "app-inferr")
      if (file.exists(file.path(candidate, "xpl-helpers.R"))) {
        return(normalizePath(candidate))
      }
      dir <- dirname(dir)
    }
    stop("cannot find inst/app-inferr")
  }
  find_app_dir()
})

app_server <- function(app) {
  exprs <- parse(file = file.path(app, "server.R"))
  env <- new.env(parent = globalenv())
  value <- NULL
  for (i in seq_along(exprs)) {
    value <- eval(exprs[[i]], env)
  }
  value
}

trim_tail <- function(lines) {
  while (length(lines) && !nzchar(lines[[length(lines)]])) {
    lines <- lines[-length(lines)]
  }
  lines
}

shown <- function(expr) trim_tail(capture.output(print(expr)))

# renderPrint() returns the printed lines as one string
lines_of <- function(text) {
  trim_tail(strsplit(text, "
", fixed = TRUE)[[1]])
}

# the app server sources its logic files by relative path, so the working
# directory must be the app directory while testServer() runs
skip_without_app_deps <- function() {
  needed <- c(
    "shiny", "data.table", "dplyr", "purrr", "tidyr", "tibble", "readxl",
    "readr", "jsonlite", "magrittr", "lubridate", "scales", "stringr",
    "rlang", "descriptr", "inferr"
  )
  skip_if_not(
    all(vapply(needed, requireNamespace, logical(1), quietly = TRUE)),
    "app dependencies are not installed"
  )
}

start_app <- function() {
  skip_without_app_deps()
  setwd(app_dir)
  app_server(app_dir)
}

# transform inputs: the app's own field names (note the space in "new_name_ i")
hsb_transform_inputs <- function() {
  nm <- names(hsb)
  args <- list()
  for (i in seq_along(nm)) {
    args[[paste0("data_type_", i)]] <- class(hsb[[i]])
    args[[paste("new_name_", i)]] <- nm[i]
  }
  args[[paste0("data_type_", which(nm == "prog"))]] <- "factor"
  args
}

test_that("the app shows inferr's one-sample t, proportion and variance results", {

  skip_without_app_deps()
  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    session$setInputs(hsb_data = 1)
    session$setInputs(use_sample_data = 1)
    do.call(session$setInputs, hsb_transform_inputs())
    session$setInputs(apply_changes = 1)
    session$setInputs(button_selvar_no = 1)
    session$setInputs(button_filt_no = 1)
    suppressWarnings(session$setInputs(finalok = 1))

    expect_equal(nrow(final_split$train), 200)
    expect_equal(ncol(final_split$train), 11)

    # A1-4 / H1: both, less and greater show the correct tail
    session$setInputs(var_ttest = "read", ttest_mu = 50, ttest_alpha = 0.05,
      ttest_type = "both", submit_ttest = 1)
    out <- output$ttest_out
    expect_match(out, "0.00239", fixed = TRUE)
    expect_identical(lines_of(out),
      shown(ifr_os_t_test(hsb, read, mu = 50, alternative = "both")))

    session$setInputs(ttest_type = "greater", submit_ttest = 2)
    out <- output$ttest_out
    expect_match(out, "0.0012", fixed = TRUE)
    expect_identical(lines_of(out),
      shown(ifr_os_t_test(hsb, read, mu = 50, alternative = "greater")))

    session$setInputs(ttest_type = "less", submit_ttest = 3)
    expect_identical(lines_of(output$ttest_out),
      shown(ifr_os_t_test(hsb, read, mu = 50, alternative = "less")))

    # negative t
    session$setInputs(ttest_mu = 55, ttest_type = "greater", submit_ttest = 4)
    expect_identical(lines_of(output$ttest_out),
      shown(ifr_os_t_test(hsb, read, mu = 55, alternative = "greater")))

    # H2: the data-based one-proportion tab honours the alternative
    session$setInputs(var_osproptest = "female", osproptest_prob = 0.5,
      osproptest_type = "greater", submit_osproptest = 1)
    greater <- output$osproptest_out
    expect_match(greater, "Pr(Z > z)", fixed = TRUE)
    expect_match(greater, "0.1015", fixed = TRUE)

    session$setInputs(osproptest_type = "less", submit_osproptest = 2)
    less <- output$osproptest_out
    expect_match(less, "0.8985", fixed = TRUE)

    session$setInputs(osproptest_type = "both", submit_osproptest = 3)
    both <- output$osproptest_out
    expect_match(both, "0.2031", fixed = TRUE)
    expect_false(identical(greater, less))
    expect_false(identical(greater, both))

    # H3: the two-variable variance tab no longer treats the measurement as
    # a group
    for (alt in c("less", "greater", "all")) {
      session$setInputs(var_tsvartest1 = "read", var_tsvartest2 = "write",
        tsvartest_type = alt, submit_tsvartest = 1)
      expect_identical(lines_of(output$tsvartest_out),
        shown(rlang::inject(ifr_ts_var_test(hsb[, c("read", "write")],
          read, write, alternative = alt))))
      expect_match(output$tsvartest_out, "1.1701", fixed = TRUE)
    }

    # the grouped variance tab still uses the grouping variable
    session$setInputs(var_tsvartestg1 = "read", var_tsvartestg2 = "female",
      tsvartestg_type = "all", submit_tsvartestg = 1)
    expect_identical(lines_of(output$tsvartestg_out),
      shown(rlang::inject(ifr_ts_var_test(hsb[, c("read", "female")],
        read, group_var = female, alternative = "all"))))
    expect_match(output$tsvartestg_out, "1.0913", fixed = TRUE)

    # H14 / H15: ANOVA on the factor the transform built (prog 1/2/3)
    session$setInputs(var_anova1 = "read", var_anova2 = "prog",
      submit_anova = 1)
    anova_out <- output$anova_out
    expect_match(anova_out, "4.283274e-09", fixed = TRUE)
    expect_identical(lines_of(anova_out),
      shown(ifr_oneway_anova(hsb, read, prog)))
  })
})

test_that("the app's filter step keeps the requested rows", {

  skip_without_app_deps()
  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    session$setInputs(hsb_data = 1)
    session$setInputs(use_sample_data = 1)
    do.call(session$setInputs, hsb_transform_inputs())
    session$setInputs(apply_changes = 1)
    session$setInputs(button_selvar_no = 1)
    session$setInputs(button_filt_yes = 1)
    session$setInputs(dplyr_filter = "read", dplyr_filt_op = ">",
      dplyr_filt_val = "50")
    session$setInputs(submit_dply_filt = 1)

    expect_equal(nrow(filt_data$p), sum(hsb$read > 50))
    expect_equal(nrow(filt_data$p), 99)
    expect_true(all(filt_data$p$read > 50))

    suppressWarnings(session$setInputs(finalok = 1))
    expect_equal(nrow(final_split$train), 99)

    session$setInputs(var_ttest = "read", ttest_mu = 50, ttest_alpha = 0.05,
      ttest_type = "both", submit_ttest = 1)
    expect_identical(lines_of(output$ttest_out),
      shown(ifr_os_t_test(hsb[hsb$read > 50, ], read, mu = 50)))
  })
})

test_that("the transform step converts Date and keeps names with spaces", {

  skip_without_app_deps()
  old <- setwd(app_dir)
  on.exit(setwd(old), add = TRUE)
  srv <- app_server(app_dir)

  testServer(srv, {
    uploadata$t <- data.frame(
      score = c("1", "2", "3", "5", "6", "7"),
      grp = c("a", "a", "a", "b", "b", "b"),
      `start date` = c("2020-01-02", "2020-02-03", "2020-03-04",
        "2020-04-05", "2020-05-06", "2020-06-07"),
      check.names = FALSE
    )

    session$setInputs(
      data_type_1 = "numeric", `new_name_ 1` = "score",
      data_type_2 = "factor", `new_name_ 2` = "grp",
      data_type_3 = "Date", `new_name_ 3` = "start date",
      date_type_3 = "%Y-%m-%d"
    )
    session$setInputs(apply_changes = 1)

    out <- final()
    expect_equal(out$score, c(1, 2, 3, 5, 6, 7))
    expect_s3_class(out$grp, "factor")
    expect_equal(levels(out$grp), c("a", "b"))
    expect_s3_class(out$start_date, "Date")
    expect_equal(out$start_date,
      as.Date(c("2020-01-02", "2020-02-03", "2020-03-04", "2020-04-05",
        "2020-05-06", "2020-06-07")))

    # H15: ANOVA on text-labelled groups, through the server
    session$setInputs(button_selvar_no = 1)
    session$setInputs(button_filt_no = 1)
    suppressWarnings(session$setInputs(finalok = 1))
    session$setInputs(var_anova1 = "score", var_anova2 = "grp", submit_anova = 1)

    expect_identical(lines_of(output$anova_out),
      shown(rlang::inject(ifr_oneway_anova(
        data.frame(score = c(1, 2, 3, 5, 6, 7),
          grp = factor(c("a", "a", "a", "b", "b", "b"))),
        score, grp))))
    expect_match(output$anova_out, "24", fixed = TRUE)

    session$setInputs(var_ttest = "score", ttest_mu = 4, ttest_alpha = 0.05,
      ttest_type = "both", submit_ttest = 1)
    expect_match(output$ttest_out, "Sig", fixed = TRUE)
  })
})
