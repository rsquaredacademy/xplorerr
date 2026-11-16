# Tests for the OLS app findings H3, H4, H8, H9, H11, M1, M2, M3, M4 and the
# shared Transform step. Drive the installed app logic with shiny::testServer()
# and assert displayed values against olsrr 0.7.1 / base R.
#
# These live under inst/app-olsrr/tests-xpl so job D can wire them into
# tests/testthat (or run with testthat::test_file() from the package root).

library(shiny)
library(testthat)

# keep plot-producing app code from writing Rplots.pdf during the test run
grDevices::pdf(NULL)

app_dir <- local({
  find_root <- function(start = getwd()) {
    d <- normalizePath(start)
    repeat {
      if (file.exists(file.path(d, "DESCRIPTION"))) return(d)
      parent <- dirname(d)
      if (identical(parent, d)) stop("package root not found")
      d <- parent
    }
  }
  file.path(find_root(), "inst", "app-olsrr")
})

skip_if_not_installed("olsrr")
skip_if_not_installed("descriptr")
skip_if_not_installed("caret")

# the app's server.R attaches these; testServer() does not
library(olsrr)
library(descriptr)
library(caret)

test_that("H3: previous model uses the submitted formula, not an unsubmitted edit", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    source(file.path(app_dir, "logic/logic_regress.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(regress_fmla = "mpg ~ wt + hp", submit_regress = 1)

    shown <- d_regress()
    direct <- olsrr::ols_regress(lm(mpg ~ wt + hp, mtcars))
    expect_equal(unname(shown$betas),
                 unname(coef(lm(mpg ~ wt + hp, mtcars))),
                 tolerance = 1e-10)
    expect_equal(shown[c("rsq", "adjr", "f", "p", "aic", "sbc", "ess", "rss")],
                 direct[c("rsq", "adjr", "f", "p", "aic", "sbc", "ess", "rss")],
                 tolerance = 1e-10)
    expect_equal(unname(shown$conf_lm), unname(direct$conf_lm),
                 tolerance = 1e-10)

    # edit the formula without another Submit
    session$setInputs(regress_fmla = "mpg ~ disp")

    expect_equal(deparse(stats::formula(all_use_n())), "mpg ~ wt + hp")
    expect_equal(unname(coef(all_use_n())),
                 unname(coef(lm(mpg ~ wt + hp, mtcars))),
                 tolerance = 1e-10)
    expect_equal(unname(d_regress()$betas),
                 unname(coef(lm(mpg ~ wt + hp, mtcars))),
                 tolerance = 1e-10)
  })
})

test_that("H4: a repeated partition uses the newly requested training fraction", {
  srv <- function(input, output, session) {
    final_sample <- shiny::reactiveValues(d = descriptr::mtcarz)
    source(file.path(app_dir, "logic/logic_partition.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(button_split_yes = 1, part_train_per = .5)
    session$setInputs(submit_part_train_per = 1)

    expect_equal(nrow(final_split$train), 17)
    expect_equal(nrow(final_split$test), 15)
    expect_equal(nrow(final_split$train) + nrow(final_split$test),
                 nrow(descriptr::mtcarz))

    session$setInputs(part_train_per = .8, submit_part_train_per = 2)

    expect_equal(nrow(final_split$train), 28)
    expect_equal(nrow(final_split$test), 4)
    expect_equal(nrow(final_split$train) + nrow(final_split$test),
                 nrow(descriptr::mtcarz))
    expect_false(any(rownames(final_split$train) %in% rownames(final_split$test)))

    # returning to "no partition" clears any stale test data
    session$setInputs(button_split_no = 1)
    expect_equal(nrow(final_split$train), nrow(descriptr::mtcarz))
    expect_null(final_split$test)
  })
})

test_that("H8: filtering keeps the expected rows (current dplyr)", {
  srv <- function(input, output, session) {
    final_sel <- shiny::reactiveValues(a = mtcars)
    source(file.path(app_dir, "logic/logic_filter.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(button_filt_yes = 1)
    session$setInputs(dplyr_filter = "mpg", dplyr_filt_op = ">",
                      dplyr_filt_val = "20", submit_dply_filt = 1)

    expect_equal(nrow(filt_data$p), sum(mtcars$mpg > 20))
    expect_equal(filt_data$p$mpg, mtcars$mpg[mtcars$mpg > 20])
  })

  # a column whose name is not syntactic
  d <- mtcars
  names(d)[1] <- "miles per gallon"
  srv2 <- function(input, output, session) {
    final_sel <- shiny::reactiveValues(a = d)
    source(file.path(app_dir, "logic/logic_filter.R"), local = TRUE)
  }

  shiny::testServer(srv2, {
    session$setInputs(button_filt_yes = 1)
    session$setInputs(dplyr_filter = "miles per gallon", dplyr_filt_op = ">=",
                      dplyr_filt_val = "30", submit_dply_filt = 1)
    expect_equal(nrow(filt_data$p), sum(d[["miles per gallon"]] >= 30))
  })
})

test_that("H9: all three Bartlett modes use the supported olsrr interface", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    data <- shiny::reactive(mtcars)
    all_use_n <- function() lm(mpg ~ wt + hp, mtcars)
    session$setInputs(
      het_bp_fv = FALSE, het_f_fv = FALSE, het_score_fv = FALSE,
      bp_use_prev = FALSE, f_use_prev = FALSE, score_use_prev = FALSE,
      het_bp_rhs = FALSE, het_f_rhs = FALSE, het_score_rhs = FALSE,
      het_bp_mult = FALSE, het_bp_padj = "none", het_bp_vars = ""
    )
    source(file.path(app_dir, "logic/logic_hetero.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    # variables: mpg, hp
    session$setInputs(var_bartest = c("mpg", "hp"), submit_bartest = 1)
    got <- d_bartest()
    exp <- olsrr::ols_test_bartlett(mtcars, "mpg", "hp")
    expect_equal(got$fstat, exp$fstat, tolerance = 1e-12)
    expect_equal(got$pval, exp$pval, tolerance = 1e-12)
    expect_equal(got$df, exp$df)

    # grouped: mpg by cyl
    session$setInputs(var_bartestg1 = "mpg", var_bartestg2 = "cyl",
                      submit_bartestg = 1)
    got <- d_bartestg()
    exp <- olsrr::ols_test_bartlett(mtcars, "mpg", group_var = "cyl")
    expect_equal(got$fstat, exp$fstat, tolerance = 1e-12)
    expect_equal(got$pval, exp$pval, tolerance = 1e-12)
    expect_equal(got$df, exp$df)

    # formula: mpg ~ cyl is translated to the supported response/group call
    session$setInputs(bartest_fmla = "mpg ~ cyl", submit_bartestf = 1)
    got <- d_bartmod()
    expect_equal(got$fstat, exp$fstat, tolerance = 1e-12)
    expect_equal(got$pval, exp$pval, tolerance = 1e-12)

    # a non-grouping RHS is rejected with a validation message
    session$setInputs(bartest_fmla = "mpg ~ disp", submit_bartestf = 2)
    expect_error(d_bartmod(), "grouping variable")
  })
})

test_that("H11: added-variable plot uses olsrr::ols_plot_added_variable()", {
  recorded <- new.env(parent = emptyenv())

  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    all_use_n <- function() lm(mpg ~ disp + hp + wt, mtcars)
    # keep the plots as objects so the test can assert their data
    ols_plot_added_variable <- function(model, print_plot = TRUE) {
      olsrr::ols_plot_added_variable(model, print_plot = FALSE)
    }
    source(file.path(app_dir, "logic/logic_regdiag.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(advar_use_prev = FALSE,
                      avplot_fmla = "mpg ~ disp + hp + wt",
                      submit_avplot = 1)
    plots <- d_diag_advar()

    expect_length(plots, 3)
    expect_equal(length(olsrr::ols_plot_added_variable(
      lm(mpg ~ disp + hp + wt, mtcars), print_plot = FALSE)), 3)

    for (i in seq_along(plots)) {
      expect_equal(nrow(plots[[i]]$data), nrow(mtcars))
      expect_equal(plots[[i]]$data$x,
                   olsrr::ols_plot_added_variable(
                     lm(mpg ~ disp + hp + wt, mtcars),
                     print_plot = FALSE)[[i]]$data$x,
                   tolerance = 1e-12)
      expect_equal(plots[[i]]$data$y,
                   olsrr::ols_plot_added_variable(
                     lm(mpg ~ disp + hp + wt, mtcars),
                     print_plot = FALSE)[[i]]$data$y,
                   tolerance = 1e-12)
    }

    # previous-model branch
    session$setInputs(advar_use_prev = TRUE, submit_avplot = 2)
    expect_length(d_diag_advar(), 3)
  })
})

test_that("M1: the selectable chart is Standardized Residual Chart and it dispatches", {
  ui_lines <- readLines(file.path(app_dir, "ui/ui_inflobs2.R"))
  logic_lines <- readLines(file.path(app_dir, "logic/logic_inflobs2.R"))

  expect_true(any(grepl('"Standardized Residual Chart"', ui_lines, fixed = TRUE)))
  expect_false(any(grepl("Studentized Residual Chart", c(ui_lines, logic_lines),
                         fixed = TRUE)))

  # evaluate the exact plot-dispatch expression with counting stubs
  exprs <- parse(file.path(app_dir, "logic/logic_inflobs2.R"))
  is_out <- function(e) {
    is.call(e) && identical(e[[1]], as.name("<-")) &&
      identical(e[[2]], quote(output$inflobsplot))
  }
  idx <- which(vapply(exprs, is_out, logical(1)))
  expect_length(idx, 1)
  block <- exprs[[idx]][[3]][[2]]
  expect_identical(block[[1]], as.name("{"))

  fns <- c("result_cdbp", "result_potres", "result_cdc", "result_dfbetas",
           "result_dsrvsp", "result_dffits", "result_srvslev",
           "result_srplot", "result_srchart", "result_hadi")
  counts <- new.env(parent = emptyenv())
  env <- new.env(parent = globalenv())
  for (f in fns) {
    local({
      fn <- f
      assign(fn, function() {
        counts[[fn]] <- (if (is.null(counts[[fn]])) 0 else counts[[fn]]) + 1
        NULL
      }, envir = env)
    })
  }
  env$input <- list(inflobs_select = "Standardized Residual Chart")
  eval(block, env)

  expect_equal(counts[["result_srchart"]], 1)
  expect_null(counts[["result_srplot"]])

  # the underlying values are standardized residuals (rstandard)
  srv <- function(input, output, session) {
    all_use_n <- function() lm(mpg ~ wt + hp, mtcars)
    ols_plot_resid_stand <- function(model, print_plot = TRUE) {
      olsrr::ols_plot_resid_stand(model, print_plot = FALSE)
    }
    source(file.path(app_dir, "logic/logic_inflobs2.R"), local = TRUE)
  }
  shiny::testServer(srv, {
    session$setInputs(inflobs_select = "Standardized Residual Chart",
                      sreschart_use_prev = TRUE, submit_sreschart_plot = 1)
    k <- result_srchart()
    expect_equal(k$plot$data$sdres,
                 unname(stats::rstandard(lm(mpg ~ wt + hp, mtcars))),
                 tolerance = 1e-12)
  })
})

test_that("M2: residual-vs-regressor aligns data to the fitted rows", {
  d <- mtcars
  d$hp[3] <- NA
  captured <- new.env(parent = emptyenv())

  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    all_use_n <- function() lm(mpg ~ wt + hp, d)
    rvsr_plot_shiny <- function(model, data, variable, print_plot = TRUE) {
      captured$model <- model
      captured$data <- data
      captured$variable <- variable
      invisible(NULL)
    }
    source(file.path(app_dir, "logic/logic_regdiag.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(resreg_use_prev = FALSE, resreg_fmla = "mpg ~ wt + hp",
                      resreg_var = "drat", submit_resreg_plot = 1)
    d_resreg_mod()

    m <- lm(mpg ~ wt + hp, d)
    expect_equal(nrow(captured$data), length(stats::residuals(m)))
    expect_equal(captured$data[["drat"]], d$drat[-3])
    expect_equal(nrow(captured$data), 31)

    session$setInputs(resreg_use_prev = TRUE, submit_resreg_plot = 2)
    d_resreg_mod()
    expect_equal(nrow(captured$data), 31)
  })
})

test_that("M3: single-predictor and no-intercept models keep their variable names", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    data <- shiny::reactive(mtcars)
    all_use_n <- function() lm(mpg ~ wt, mtcars)
    session$setInputs(
      het_bp_fv = FALSE, het_f_fv = FALSE, het_score_fv = FALSE,
      bp_use_prev = FALSE, f_use_prev = FALSE, score_use_prev = FALSE,
      het_bp_rhs = FALSE, het_f_rhs = FALSE, het_score_rhs = FALSE,
      het_bp_mult = FALSE, het_bp_padj = "none", het_bp_vars = ""
    )
    source(file.path(app_dir, "logic/logic_hetero.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(submit_regress = 1)
    expect_equal(mnames(), "wt")

    session$setInputs(het_bp_fmla = "mpg ~ wt + hp", submit_het_bp = 1)
    expect_equal(bpvars(), c("wt", "hp"))

    session$setInputs(het_f_fmla = "mpg ~ wt", submit_het_f = 1)
    expect_equal(fvars(), "wt")

    session$setInputs(het_score_fmla = "mpg ~ 0 + wt + hp", submit_het_score = 1)
    expect_equal(scorevars(), c("wt", "hp"))
  })
})

test_that("M4: p-value and AIC wrappers pass Details by name", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    all_use_n <- function() lm(mpg ~ wt + hp + disp, mtcars)
    source(file.path(app_dir, "logic/logic_mselection2.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    m <- lm(mpg ~ wt + hp + disp, mtcars)

    session$setInputs(stepf_use_model = FALSE, forward_fmla = "mpg ~ wt + hp + disp",
                      forward_pent = 0.3, forward_details = FALSE, submit_forward = 1)
    expect_equal(deparse(stats::formula(forward_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_forward_p(m, p_val = 0.3, details = FALSE)$model)))

    session$setInputs(stepb_use_model = FALSE, backward_fmla = "mpg ~ wt + hp + disp",
                      backward_prem = 0.3, backward_details = FALSE,
                      submit_backward = 1)
    expect_equal(deparse(stats::formula(backward_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_backward_p(m, p_val = 0.3, details = FALSE)$model)))

    session$setInputs(step_use_prev = FALSE, stepwise_fmla = "mpg ~ wt + hp + disp",
                      stepwise_pent = 0.1, stepwise_prem = 0.3,
                      stepwise_details = FALSE, submit_stepwise = 1)
    expect_equal(deparse(stats::formula(stepwise_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_both_p(m, p_enter = 0.1, p_remove = 0.3,
                                          details = FALSE)$model)))

    session$setInputs(stepaicf_use_model = FALSE,
                      aicforward_fmla = "mpg ~ wt + hp + disp",
                      aicforward_details = FALSE, submit_aicforward = 1)
    expect_equal(deparse(stats::formula(aicforward_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_forward_aic(m, details = FALSE)$model)))

    session$setInputs(stepaicb_use_model = FALSE,
                      aicbackward_fmla = "mpg ~ wt + hp + disp",
                      aicbackward_details = FALSE, submit_aicbackward = 1)
    expect_equal(deparse(stats::formula(aicbackward_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_backward_aic(m, details = FALSE)$model)))

    session$setInputs(saicbo_use_model = FALSE, aicboth_fmla = "mpg ~ wt + hp + disp",
                      aicboth_details = FALSE, submit_aicboth = 1)
    expect_equal(deparse(stats::formula(aicboth_model()$model)),
                 deparse(stats::formula(
                   olsrr::ols_step_both_aic(m, details = FALSE)$model)))
  })
})

test_that("H1: the app returns the olsrr Holm cells (app = package)", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    data <- shiny::reactive(mtcars)
    all_use_n <- function() lm(mpg ~ wt + hp + disp, mtcars)
    session$setInputs(
      het_bp_fv = FALSE, het_f_fv = FALSE, het_score_fv = FALSE,
      bp_use_prev = FALSE, f_use_prev = FALSE, score_use_prev = FALSE,
      het_bp_rhs = TRUE, het_f_rhs = FALSE, het_score_rhs = FALSE,
      het_bp_mult = TRUE, het_bp_padj = "holm",
      het_bp_vars = c("wt", "hp", "disp")
    )
    source(file.path(app_dir, "logic/logic_hetero.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(het_bp_fmla = "mpg ~ wt + hp + disp", submit_het_bp = 1)
    got <- result_bp()
    exp <- olsrr::ols_test_breusch_pagan(
      lm(mpg ~ wt + hp + disp, mtcars),
      fitted.values = FALSE, rhs = TRUE, multiple = TRUE,
      p.adj = "holm", vars = c("wt", "hp", "disp"))
    expect_equal(got$p, exp$p, tolerance = 1e-12)
    expect_equal(got$bp, exp$bp, tolerance = 1e-12)
    expect_equal(got$df, exp$df)
  })
})

test_that("H6: the app returns the olsrr component-plus-residual plot data", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    all_use_n <- function() lm(mpg ~ wt, mtcars)
    ols_plot_comp_plus_resid <- function(model, print_plot = TRUE) {
      olsrr::ols_plot_comp_plus_resid(model, print_plot = FALSE)
    }
    source(file.path(app_dir, "logic/logic_regdiag.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(cprp_use_prev = FALSE, cprp_fmla = "mpg ~ wt",
                      submit_cprp_plot = 1)
    got <- d_cprp_mod()
    exp <- olsrr::ols_plot_comp_plus_resid(lm(mpg ~ wt, mtcars),
                                           print_plot = FALSE)
    expect_equal(length(got), length(exp))
    expect_equal(got[[1]]$data, exp[[1]]$data)
  })
})

test_that("H7: the app returns the olsrr residual histogram plot data", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    all_use_n <- function() lm(mpg ~ wt + hp + disp, mtcars)
    ols_plot_resid_hist <- function(model, print_plot = TRUE) {
      olsrr::ols_plot_resid_hist(model, print_plot = FALSE)
    }
    source(file.path(app_dir, "logic/logic_resdiagtrial.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(reshist_use_prev = FALSE,
                      reshist_fmla = "mpg ~ wt + hp + disp",
                      submit_reshist_plot = 1)
    got <- d_reshist_mod()
    exp <- olsrr::ols_plot_resid_hist(lm(mpg ~ wt + hp + disp, mtcars),
                                      print_plot = FALSE)
    expect_equal(ggplot2::ggplot_build(got)$data,
                 ggplot2::ggplot_build(exp)$data)
  })
})

test_that("shared Transform: Date conversion and space-containing names work", {
  srv <- function(input, output, session) {
    uploadata <- shiny::reactiveValues(t = data.frame(
      check.names = FALSE,
      "my date" = c("02/01/2020", "31/12/2021"),
      "my col"  = c(1, 2)
    ))
    source(file.path(app_dir, "logic/logic_transform2.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(
      n_col_1 = "my date", new_name_1 = "my date",
      data_type_1 = "Date", date_type_1 = "%d/%m/%Y",
      n_col_2 = "my col", new_name_2 = "my col", data_type_2 = "numeric",
      apply_changes = 1
    )

    out <- final()
    expect_s3_class(out[[1]], "Date")
    expect_equal(as.character(out[[1]][1]), "2020-01-02")
    expect_equal(out[[2]], c(1, 2))
    expect_equal(names(out), c("my_date", "my_col"))
  })
})
