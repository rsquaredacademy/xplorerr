# Round 4: browser-shaped inputs and values produced by the real app outputs.
skip_on_cran()

suppressPackageStartupMessages({
  library(shiny)
  library(dplyr)
  library(purrr)
  library(tibble)
  library(ggplot2)
  library(magrittr)
  library(rlang)
  library(olsrr)
  library(rfm)
  library(descriptr)
  library(highcharter)
})

fx4_run <- function(app, files, d, code, initial = list(), capture_ols = FALSE,
                    capture_helpers = character()) {
  context <- as.list(parent.frame())
  path <- xpl_app_dir(app)
  old <- setwd(path)
  on.exit(setwd(old), add = TRUE)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  srv <- function(input, output, session) {
    reserved <- c(names(formals(fx4_run)), "input", "output", "session", "context", "path", "old", "srv", "expr")
    list2env(context[setdiff(names(context), reserved)], envir = environment())
    final_split <- reactiveValues(train = d, test = NULL)
    final_sel <- reactiveValues(a = d)
    filt_data <- reactiveValues(p = d)
    uploadata <- reactiveValues(t = d)
    data <- reactive(d)
    notifications <- new.env(parent = emptyenv())
    notifications$messages <- character()
    showNotification <- function(ui, ...) {
      notifications$messages <- c(notifications$messages, as.character(ui))
      "test-notification"
    }
    if (length(initial)) do.call(session$setInputs, initial)
    if (capture_ols) {
      quiet_plot <- function(fun) { force(fun); function(model, ...) fun(model, ..., print_plot = FALSE) }
      for (fn in getNamespaceExports("olsrr")) {
        fun <- getExportedValue("olsrr", fn)
        if (is.function(fun) && "print_plot" %in% names(formals(fun))) assign(fn, quiet_plot(fun))
      }
    }
    for (f in files) {
      if (!file.exists(f)) f <- file.path("logic", f)
      source(f, local = TRUE)
    }
    # Observe the actual helper result that renderPlot draws, retaining the
    # real renderPlot/helper path (including the UI's axes and label inputs).
    drawn <- new.env(parent = emptyenv())
    wrap <- function(fn, name) { force(fn); force(name); function(...) {
      drawn$args <- list(...)
      result <- do.call(fn, drawn$args)
      drawn$plot <- result
      drawn[[name]] <- result
      result
    }}
    for (name in unique(c("ggbox1", "ggbox2", "ggline", "ggline2", "box_plotb", capture_helpers))) {
      if (exists(name, mode = "function")) assign(name, wrap(get(name), name))
    }
  }
  expr <- substitute(code)
  eval(substitute(shiny::testServer(srv, EXPR), list(EXPR = expr)))
}

fx4_message <- function(expr) {
  tryCatch({ force(expr); NA_character_ }, shiny.silent.error = conditionMessage)
}

test_that("N1 H7: drawn histogram counts and density agree with string interval controls", {
  d <- data.frame(v = c(0.5, rep(1, 10), rep(2, 10)))
  trace("hist.default", where = asNamespace("graphics"), print = FALSE,
    exit = quote({
      if (plot) .GlobalEnv$.fx4_hist_drawn <- list(hist = r, ylim = ylim)
    }))
  on.exit(untrace("hist.default", where = asNamespace("graphics")), add = TRUE)
  on.exit(rm(list = ".fx4_hist_drawn", envir = .GlobalEnv), add = TRUE)
  fx4_run("visualize", "logic_hist.R", d, {
    session$setInputs(hist_select = "v", nbins = 3, bin_opt = "Intervals",
      bin_intervals = 3, `n_bin_int 1` = 0, `n_bin_int 2` = 1,
      `n_bin_int 3` = 2, `n_bin_int 4` = 3, hist_title = "",
      hist_xlabel = "", hist_ylabel = "", hist_hideaxes = "TRUE",
      hist_showlabels = "FALSE")
    for (right in c("TRUE", "FALSE")) for (prob in c("TRUE", "FALSE")) {
      session$setInputs(hist_interval = right, hist_frequency = prob)
      ref <- graphics::hist(d$v, breaks = 0:3, right = as.logical(right), plot = FALSE)
      expected <- max(if (as.logical(prob)) ref$density else ref$counts) * 1.05
      output$hist_2
      got <- .GlobalEnv$.fx4_hist_drawn
      expect_equal(got$hist$counts, ref$counts)
      expect_equal(got$hist$density, ref$density)
      expect_equal(got$ylim, c(0, expected))
      expect_equal(ymax(), expected)
    }
  })
})

# The plot functions with print_plot = TRUE return assembled grobs. Capture
# their data with print_plot = FALSE while exercising the app's real model
# selection, Submit handlers and display output, as the sibling tests do.
fx4_plot_values <- function(x, depth = 0L) {
  if (depth > 12L) return(NULL)
  if (inherits(x, "ggplot")) return(ggplot2::ggplot_build(x)$data)
  if (is.data.frame(x) || is.atomic(x) || is.null(x)) return(x)
  if (is.list(x)) return(lapply(x, fx4_plot_values, depth = depth + 1L))
  NULL
}

test_that("N2: every OLS model tab accepts function terms in new and previous models", {
  files <- c("logic_regress.R", "logic_resdiagtrial.R", "logic_hetero.R", "logic_collin.R",
    "logic_inflobs2.R", "logic_mfit2.R", "logic_regdiag.R")
  fx4_run("olsrr", files, mtcars, {
    # All of these are checkboxes, so their real browser values are logical.
    cases <- list(
      c("respred_use_prev", "respred_fmla", "submit_respred_plot", "d_respred_mod", "ols_plot_resid_fit", "resvsplot"),
      c("resbox_use_prev", "resbox_fmla", "submit_resbox_plot", "d_resbox_mod", "ols_plot_resid_box", "resboxplot"),
      c("reshist_use_prev", "reshist_fmla", "submit_reshist_plot", "d_reshist_mod", "ols_plot_resid_hist", "reshistplot"),
      c("resqq_use_prev", "resqq_fmla", "submit_resqq_plot", "d_resqq_mod", "ols_plot_resid_qq", "resqqplot"),
      c("resnorm_use_prev", "resnorm_fmla", "submit_resnorm", "d_resnorm_mod", "ols_test_normality", "resnormtest"),
      c("colldiag_use_prev", "collin_fmla", "submit_colldiag", "result", "ols_coll_diag", "colldiag"),
      c("cdbp_use_prev", "cooksb_fmla", "submit_cooksb", "result_cdbp", "ols_plot_cooksd_bar", "inflobsplot", "Cook's D Bar Plot"),
      c("cooksc_use_prev", "cooksc_fmla", "submit_cooksc", "result_cdc", "ols_plot_cooksd_chart", "inflobsplot", "Cook's D Chart"),
      c("dfb_use_prev", "dfbetas_fmla", "submit_dfbetas", "result_dfbetas", "ols_plot_dfbetas", "inflobsplot", "DFBETAs Panel"),
      c("dfits_use_prev", "dffits_fmla", "submit_dffits", "result_dffits", "ols_plot_dffits", "inflobsplot", "DFFITS Plot"),
      c("dsresp_use_prev", "dsresp_fmla", "submit_dsresp_plot", "result_dsrvsp", "ols_plot_resid_stud_fit", "inflobsplot", "Deleted Stud Resid vs Fitted"),
      c("sreslev_use_prev", "sreslev_fmla", "submit_sreslev_plot", "result_srvslev", "ols_plot_resid_lev", "inflobsplot", "Studentized Residuals vs Leverage"),
      c("sres_use_prev", "studres_fmla", "submit_sresp_plot", "result_srplot", "ols_plot_resid_stud", "inflobsplot", "Studentized Residual Plot"),
      c("sreschart_use_prev", "sreschart_fmla", "submit_sreschart_plot", "result_srchart", "ols_plot_resid_stand", "inflobsplot", "Standardized Residual Chart"),
      c("potres_use_prev", "potres_fmla", "submit_potres_plot", "result_potres", "ols_plot_resid_pot", "inflobsplot", "Potential Residual Plot"),
      c("hadip_use_prev", "hadiplot_fmla", "submit_hadiplot", "result_hadi", "ols_plot_hadi", "inflobsplot", "Hadi Plot"),
      c("rfs_use_prev", "rfs_fmla", "submit_rfsplot", "d_rfs_mod", "ols_plot_resid_fit_spread", "mfitrfs"),
      c("corr_use_prev", "corr_fmla", "submit_corr", "d_corr_mod", "ols_correlations", "mfitcorr"),
      c("ovsp_use_prev", "ovsp_fmla", "submit_ovsplot", "d_ovsp_mod", "ols_plot_obs_fit", "mfitovfp"),
      c("lfit_use_prev", "lfit_fmla", "submit_lfit", "d_lfit_mod", "ols_pure_error_anova", "mfitlfit"),
      c("dpanel_use_prev", "dpanel_fmla", "submit_dpanel", "d_dpanel_mod", "ols_plot_diagnostics", "mfitdpanel"),
      c("cprp_use_prev", "cprp_fmla", "submit_cprp_plot", "d_cprp_mod", "ols_plot_comp_plus_resid", "cprplot"),
      c("advar_use_prev", "avplot_fmla", "submit_avplot", "d_diag_advar", "ols_plot_added_variable", "avplot")
    )
    tick <- 0
    for (fit_data in list(mtcars, mtcars[1:24, ])) {
      final_split$train <- fit_data
      for (f in c("log(mpg) ~ wt", "mpg ~ poly(disp, 2)", "mpg ~ factor(cyl)", "mpg ~ wt + factor(cyl)")) {
        tick <- tick + 1
        session$setInputs(regress_fmla = f, submit_regress = tick)
        ref <- lm(as.formula(f), fit_data)
        expect_equal(unname(d_regress()$betas), unname(coef(ref)))
        for (case in cases) for (prev in c(FALSE, TRUE)) {
          args <- setNames(list(prev, f, tick), case[1:3])
          if (length(case) == 7L) args$inflobs_select <- case[7]
          do.call(session$setInputs, args)
          if (case[4] == "d_diag_advar" && ncol(model.matrix(ref)) < 3L) {
            expect_match(fx4_message(output$avplot), "at least two predictors", fixed = TRUE)
            next
          }
          if (case[4] == "d_lfit_mod" && ncol(model.matrix(ref)) != 2L) {
            expect_match(fx4_message(output$mfitlfit), "simple linear regression with one predictor", fixed = TRUE)
            next
          }
          engine <- getExportedValue("olsrr", case[5])
          direct <- if ("print_plot" %in% names(formals(engine))) engine(ref, print_plot = FALSE) else engine(ref)
          expect_equal(fx4_plot_values(get(case[4])()), fx4_plot_values(direct), info = paste(f, case[4], prev))
          output[[case[6]]]
        }
        for (prev in c(FALSE, TRUE)) {
          session$setInputs(resreg_use_prev = prev, resreg_fmla = f, resreg_var = "wt", submit_resreg_plot = tick)
          expect_equal(fx4_plot_values(d_resreg_mod()), fx4_plot_values(olsrr::rvsr_plot_shiny(ref, fit_data, "wt")))
          output$rvsrplot
          session$setInputs(bp_use_prev = prev, het_bp_fmla = f, het_bp_fv = "TRUE", het_bp_rhs = "FALSE",
            het_bp_mult = "FALSE", het_bp_padj = "none", submit_het_bp = tick,
            f_use_prev = prev, het_f_fmla = f, het_f_fv = "TRUE", het_f_rhs = "FALSE", submit_het_f = tick,
            score_use_prev = prev, het_score_fmla = f, het_score_fv = "TRUE", het_score_rhs = "FALSE", submit_het_score = tick)
          expect_equal(result_bp(), olsrr::ols_test_breusch_pagan(ref))
          expect_equal(result_f(), olsrr::ols_test_f(ref))
          expect_equal(result_score(), olsrr::ols_test_score(ref))
        }
      }
    }
  }, initial = list(het_bp_fv = "TRUE", bp_use_prev = TRUE,
    het_f_fv = "TRUE", f_use_prev = TRUE, het_score_fv = "TRUE", score_use_prev = TRUE), capture_ols = TRUE)
})

test_that("N2: OLS regression supports transformed response, polynomial and factor terms", {
  fx4_run("olsrr", "logic_regress.R", mtcars, {
    for (f in c("log(mpg) ~ wt", "mpg ~ poly(disp, 2)", "mpg ~ factor(cyl)", "mpg ~ wt + factor(cyl)")) {
      session$setInputs(regress_fmla = f, submit_regress = (input$submit_regress %||% 0) + 1)
      ref <- lm(as.formula(f), mtcars)
      expect_equal(unname(d_regress()$betas), unname(coef(ref)))
      expect_equal(d_regress()$rsq, summary(ref)$r.squared)
      expect_equal(gsub("\\s+", " ", output$regress_out),
        gsub("\\s+", " ", paste(capture.output(olsrr::ols_regress(ref)), collapse = "\n")))
    }
  })
})

test_that("Fresh FV4: a submitted OLS function-term fit retains its training data", {
  fx4_run("olsrr", "logic_regress.R", mtcars, {
    session$setInputs(regress_fmla = "log(mpg) ~ wt", submit_regress = 1)
    ref <- lm(log(mpg) ~ wt, mtcars)
    expect_equal(unname(d_regress()$betas), unname(coef(ref)))
    final_split$train <- mtcars[1:24, ]
    session$flushReact()
    expect_equal(nobs(model()), 32L)
    expect_equal(unname(d_regress()$betas), unname(coef(ref)))
    output$regress_out
    session$setInputs(submit_regress = 2)
    expect_equal(nobs(model()), 24L)
    expect_equal(unname(d_regress()$betas), unname(coef(lm(log(mpg) ~ wt, mtcars[1:24, ]))))
  })
})

test_that("N6 NOT A BUG: formula expressions run in the user's R session", {
  .GlobalEnv$.xplfx4_formula_evaluated <- FALSE
  on.exit(rm(list = ".xplfx4_formula_evaluated", envir = .GlobalEnv), add = TRUE)
  fx4_run("olsrr", "logic_regress.R", mtcars, {
    session$setInputs(regress_fmla = "mpg ~ I({.GlobalEnv$.xplfx4_formula_evaluated <- TRUE; wt})", submit_regress = 1)
    expect_equal(unname(coef(model())), unname(coef(lm(mpg ~ wt, mtcars))))
    expect_true(.GlobalEnv$.xplfx4_formula_evaluated)
  })
})

test_that("Fresh FV1: added-variable plot validates a single-predictor model", {
  fx4_run("olsrr", "logic_regdiag.R", mtcars, {
    session$setInputs(advar_use_prev = FALSE, avplot_fmla = "mpg ~ wt", submit_avplot = 1)
    expect_identical(fx4_message(output$avplot), "The model must have at least two predictors to construct an added variable plot.")
  })
})

test_that("Fresh FV2: lack-of-fit tab validates a multiple-predictor model", {
  fx4_run("olsrr", "logic_mfit2.R", mtcars, {
    session$setInputs(lfit_use_prev = FALSE, lfit_fmla = "mpg ~ wt + hp", submit_lfit = 1)
    expect_identical(fx4_message(output$mfitlfit), "The lack-of-fit F test requires a simple linear regression with one predictor.")
  })
})

test_that("Fresh FL1: line tabs use the requested subtitle and title colour", {
  fx4_run("visualize", c("logic_gline.R", "logic_gline2.R"), descriptr::mtcarz, {
    session$setInputs(gline_select_x = "wt", gline_y = "mpg", gline_subtitle = "Visible subtitle",
      gline2_select_x = "wt", gline2_y = "mpg", gline2_group = "cyl",
      gline2_subtitle = "Grouped subtitle", gline2_title_col = "purple",
      gline2_remx = "FALSE", gline2_remy = "FALSE", gline2_text = "FALSE")
    output$gline_plot_1
    expect_identical(drawn$ggline$labels$subtitle, "Visible subtitle")
    output$gline2_plot_5
    expect_identical(drawn$ggline2$labels$subtitle, "Grouped subtitle")
    expect_identical(drawn$ggline2$theme$plot.title$colour, "purple")
  })
})

test_that("N3: box axes default to the data minimum and preserve box statistics when zoomed", {
  d <- data.frame(x = 1:6, y = c(-5, -3, 1, 2, 4, 6), g = factor(rep("a", 6)))
  for (grouped in c(FALSE, TRUE)) {
    appfile <- if (grouped) "logic_gbox2.R" else "logic_gbox.R"
    fx4_run("visualize", appfile, d, {
      if (grouped) {
        session$setInputs(gbox2_select_x = "g", gbox2_select_y = "y",
          gbox2_horiz = "FALSE", gbox2_notch = "FALSE", gbox2_fill = "blue", gbox2_col = "black",
          gbox2_jitter = "FALSE",
          gbox2y_range_min = 0, gbox2y_range_max = 6, gbox2_remx = "FALSE", gbox2_remy = "FALSE")
        expect_match(output$ui_gbox2yrange_min$html, 'value="-5"', fixed = TRUE)
        output$gbox2_plot_4
      } else {
        session$setInputs(gbox_select_x = "y", gbox_horiz = "FALSE", gbox_notch = "FALSE",
          gbox_fill = "blue", gbox_col = "black", gboxy_range_min = 0, gboxy_range_max = 6,
          gbox_jitter = "FALSE",
          gbox_remx = "FALSE", gbox_remy = "FALSE")
        expect_match(output$ui_gboxyrange_min$html, 'value="-5"', fixed = TRUE)
        output$gbox_plot_4
      }
      expect_equal(ggplot2::layer_data(drawn$plot)$middle, median(d$y))
      if (grouped) {
        session$setInputs(gbox2_horiz = "TRUE")
        output$gbox2_plot_4
      } else {
        session$setInputs(gbox_horiz = "TRUE")
        output$gbox_plot_4
      }
      expect_equal(ggplot2::layer_data(drawn$plot)$middle, median(d$y))
      expect_equal(drawn$plot$coordinates$limits$y, c(0, 6))
    })
  }
})

test_that("N3: line axes retain negative observations and use the data minimum", {
  d <- data.frame(x = 1:6, y = c(-5, -3, 1, 2, 4, 6))
  fx4_run("visualize", "logic_gline.R", d, {
    session$setInputs(gline_select_x = "x", gline_y = "y", gliney_range_min = 0,
      gliney_range_max = 6, gline_remx = "FALSE", gline_remy = "FALSE")
    expect_match(output$ui_glineyrange_min$html, 'value="-5"', fixed = TRUE)
    output$gline_plot_3
    expect_equal(ggplot2::layer_data(drawn$plot)$y, d$y)
  })
})

for (app in c("visualize", "descriptr")) {
  test_that(paste("F1 N4:", app, "rejects non-numeric filter text and preserves rows"), {
    d <- data.frame(n = c(2, 10, NA, 20))
    fx4_run(app, "logic_filter.R", d, {
      session$setInputs(button_filt_yes = 1, dplyr_filter = "n", dplyr_filt_op = ">")
      for (value in c("abc", "", "Inf")) {
        session$setInputs(dplyr_filt_val = value, submit_dply_filt = (input$submit_dply_filt %||% 0) + 1)
        expect_identical(filt_data$p, d)
        expect_identical(tail(notifications$messages, 1), "Please enter a numeric value.")
      }
      session$setInputs(dplyr_filt_val = "9", submit_dply_filt = 10)
      expect_equal(filt_data$p$n, c(10, 20))
    })
  })
  test_that(paste("F2 N4:", app, "validates malformed Dates without destroying the session"), {
    d <- data.frame(id = 1:3, dt = as.Date("2020-01-01") + 0:2)
    fx4_run(app, "logic_filter.R", d, {
      session$setInputs(button_filt_yes = 1, dplyr_filter = "dt", dplyr_filt_op = ">")
      for (value in c("abc", "01/02/2020", "2020-02-30")) {
        session$setInputs(dplyr_filt_val = value, submit_dply_filt = (input$submit_dply_filt %||% 0) + 1)
        expect_identical(filt_data$p, d)
        expect_identical(tail(notifications$messages, 1), "Enter a valid date as YYYY-MM-DD.")
      }
      session$setInputs(dplyr_filt_val = "2020-01-02", submit_dply_filt = 10)
      expect_equal(filt_data$p$id, 3L)
    })
  })
  test_that(paste("F2 N4:", app, "uses the POSIXct column time zone and validates invalid text"), {
    d <- data.frame(id = 1:3, ts = as.POSIXct("2020-01-01", tz = "America/New_York") + c(0, 3600, 7200))
    fx4_run(app, "logic_filter.R", d, {
      session$setInputs(button_filt_yes = 1, dplyr_filter = "ts", dplyr_filt_op = ">",
        dplyr_filt_val = "2020-01-01 00:30:00", submit_dply_filt = 1)
      expect_equal(filt_data$p$id, 2:3)
      session$setInputs(dplyr_filt_val = "2020-01-01 00:30:00.5", submit_dply_filt = 2)
      expect_equal(filt_data$p$id, 2:3)
      expect_length(notifications$messages, 0)
      session$setInputs(dplyr_filt_val = "bad", submit_dply_filt = 3)
      expect_equal(filt_data$p$id, 2:3)
      expect_match(tail(notifications$messages, 1), "column's time zone", fixed = TRUE)
    })
  })
}

test_that("F3 E1: ANOVA removes missing pairs before checking response and groups", {
  d <- data.frame(x = c(1, 1, 1, 1, 2), g = factor(c("a", "a", "b", "b", NA)))
  fx4_run("inferr", "logic_anova.R", d, {
    session$setInputs(var_anova1 = "x", var_anova2 = "g", submit_anova = 1)
    expect_identical(fx4_message(output$anova_out), "The response is constant, so ANOVA is not defined.")
    final_split$train <- data.frame(x = 1:3, g = factor(c("a", "a", NA)))
    session$setInputs(submit_anova = 2)
    expect_identical(fx4_message(output$anova_out), "The grouping variable must have at least two observed groups.")
  })
})

test_that("F4: RFM transaction and Customer II validate missing or unsupported dates and recover", {
  for (method in c("transaction", "customer2")) {
    d <- if (method == "transaction") rfm::rfm_data_orders[1:30, ] else rfm::rfm_data_customer[1:30, ]
    fx4_run("rfm", "logic_rfm_score.R", d, {
      if (method == "transaction") {
        date_col <- "order_date"
        session$setInputs(rfm_customer_id_t = "customer_id", rfm_order_date_t = date_col,
          rfm_revenue_t = "revenue", rfm_analysis_date_t = as.Date("2007-01-01"),
          rfm_recency_bins_t = 5, rfm_frequency_bins_t = 5, rfm_monetary_bins_t = 5)
        submit <- "submit_rfm_transaction_score"
        result <- "rfm_transaction_score_out"
      } else {
        date_col <- "most_recent_visit"
        session$setInputs(rfm_customer_id_c_2 = "customer_id", rfm_order_date_c = date_col,
          rfm_n_transactions_c_2 = "number_of_orders", rfm_total_revenue_c_2 = "revenue",
          rfm_analysis_date_c_2 = as.Date("2007-01-01"), rfm_recency_bins_c_2 = 5,
          rfm_frequency_bins_c_2 = 5, rfm_monetary_bins_c_2 = 5)
        submit <- "submit_rfm_customer_score_2"
        result <- "rfm_customer_score_out_2"
      }
      bad <- d
      bad[[date_col]][2] <- NA
      final_sel$a <- bad
      do.call(session$setInputs, setNames(list(1), submit))
      message <- "The selected date column must contain dates without missing values."
      expect_identical(fx4_message(output[[result]]), message)
      expect_identical(fx4_message(output$plot_heatmap), message)
      expect_null(rfm_final_score$a)
      tick <- 1
      for (invalid_dates in list(as.character(d[[date_col]]), as.POSIXct(d[[date_col]], tz = "UTC"))) {
        bad <- d
        bad[[date_col]] <- invalid_dates
        final_sel$a <- bad
        tick <- tick + 1
        do.call(session$setInputs, setNames(list(tick), submit))
        expect_identical(fx4_message(output[[result]]), message)
        expect_null(rfm_final_score$a)
      }
      final_sel$a <- d
      do.call(session$setInputs, setNames(list(4), submit))
      expect_equal(sum(rfm_final_score$a$rfm$amount), sum(d$revenue))
    })
  }
})

test_that("N5: invalid RFM resubmission clears score and all three plots", {
  d <- rfm::rfm_data_customer[1:30, ]
  fx4_run("rfm", c("logic_rfm_score.R", "logic_segments.R"), d, {
    session$setInputs(rfm_customer_id_c = "customer_id", rfm_n_transactions_c = "number_of_orders",
      rfm_recency_days_c = "recency_days", rfm_total_revenue_c = "revenue",
      rfm_analysis_date_c = as.Date("2007-01-01"), rfm_recency_bins_c = 5,
      rfm_frequency_bins_c = 5, rfm_monetary_bins_c = 5, submit_rfm_customer_score = 1)
    expect_equal(nrow(rfm_final_score$a$rfm), 30L)
    session$setInputs(n_segments = 1, `segment_name_ 1` = "All",
      `recency_interval_ 1` = c(1, 5), `frequency_interval_ 1` = c(1, 5),
      `monetary_interval_ 1` = c(1, 5), button_create_segments = 1)
    expect_equal(nrow(prep_segment()), 30L)
    bad <- d[1:10, ]; bad$revenue[2] <- NA; final_sel$a <- bad
    session$setInputs(submit_rfm_customer_score = 2)
    expect_null(rfm_final_score$a)
    expect_null(rfm_heatmap_generate$a)
    expect_null(rfm_barchart_generate$a)
    expect_null(rfm_histogram_generate$a)
    expect_identical(fx4_message(output$segment_size_out), "Compute an RFM score first.")
    for (out in c("plot_heatmap", "plot_barchart", "plot_histogram")) {
      expect_identical(fx4_message(output[[out]]),
        "The selected numeric RFM columns must not contain missing or infinite values.")
    }
    final_sel$a <- d[1:10, ]
    session$setInputs(submit_rfm_customer_score = 3)
    expect_equal(nrow(rfm_final_score$a$rfm), 10L)
    expect_equal(nrow(prep_segment()), 10L)
    expect_equal(sum(rfm_final_score$a$rfm$amount), sum(d$revenue[1:10]))
  })
})

test_that("F5 M2: grouped line ranges omit missing values and axes render", {
  d <- data.frame(x = 1:4, y = c(1, NA, 3, 4), g = factor(c("a", "a", "b", "b")))
  fx4_run("visualize", "logic_gline2.R", d, {
    session$setInputs(gline2_select_x = "x", gline2_y = "y", gline2_group = "g",
      gline2_remx = "FALSE", gline2_remy = "FALSE")
    expect_equal(c(yline2min(), ylinemax2()), c(1, 4))
    expect_match(output$ui_gline2yrange_min$html, 'value="1"', fixed = TRUE)
    session$setInputs(gline2y_range_min = 1, gline2y_range_max = 4)
    suppressWarnings(output$gline2_plot_3)
    expect_equal(ggplot2::layer_data(drawn$plot)$y, d$y)
  })
})

test_that("F6 M6: Levene counts observed groups only among complete pairs", {
  d <- data.frame(x = c(1, 2, NA, NA), g = factor(c("a", "a", "b", "b")))
  fx4_run("inferr", "logic_levene.R", d, {
    session$setInputs(var_levtestg1 = "x", var_levtestg2 = "g", submit_levtestg = 1)
    expect_identical(fx4_message(output$levtestg_out), "The grouping variable must have at least two observed groups.")
  })
})

test_that("F7: base grouped box custom labels correspond to the observed boxes", {
  d <- data.frame(g = factor(c("a", "a", "b", "b"), levels = c("a", "b", "c")), y = 1:4)
  fx4_run("visualize", "logic_box2.R", d, {
    session$setInputs(bbox_select_x = "g", bbox_select_y = "y", box2_create = 1)
    session$setInputs(ncolbox2 = 2, `n_box2col_ 1` = "blue", `n_box2col_ 2` = "red",
      nborbox2 = 2, `n_box2bor_ 1` = "black", `n_box2bor_ 2` = "black",
      nbox2label = n_labels(), `n_box2label_ 1` = "A", `n_box2label_ 2` = "B",
      bbox_title = "t", bbox_subtitle = "s", bbox_xlabel = "x", bbox_ylabel = "y",
      bbox_horiz = "FALSE", bbox_notch = "FALSE", bbox_range = 1.5,
      bbox_outline = "TRUE", bbox_varwidth = "FALSE")
    output$bbox_plot_3
    expect_equal(n_labels(), 2L)
    expect_equal(ncol(drawn$plot$stats), 2L)
    expect_equal(unname(drawn$plot$stats[3, ]), c(1.5, 3.5))
  })
})

test_that("F8: Plotly fit validates zero and one complete pair and recovers", {
  d <- data.frame(x = c(1, NA, NA), y = c(NA, 2, NA))
  fx4_run("visualize", "logic_scatter_prh.R", d, {
    session$setInputs(scatly_select_x = "x", scatly_select_y = "y", scatly_fit = "TRUE",
      scatly_title = "fit", scatly_xlabel = "x", scatly_ylabel = "y", scatly_text = "",
      scatly_color = "blue", scatly_opacity = 1, scatly_symbol = "circle", scatly_size = 6,
      scatly_lcol = "black", scatly_ltype = "solid", scatly_lsize = 1)
    message <- "A fitted line needs at least two complete pairs with distinct X values."
    expect_identical(fx4_message(output$scatly_plot_1), message)
    final_split$train <- data.frame(x = c(1, NA), y = c(2, 3))
    session$flushReact()
    expect_identical(fx4_message(output$scatly_plot_1), message)
    final_split$train <- data.frame(x = c(1, Inf), y = c(2, 3))
    session$flushReact()
    expect_identical(fx4_message(output$scatly_plot_1), message)
    final_split$train <- data.frame(x = c(1, 1), y = c(2, 3))
    session$flushReact()
    expect_identical(fx4_message(output$scatly_plot_1), message)
    final_split$train <- data.frame(x = 1:3, y = c(2, 5, 6))
    session$flushReact()
    got <- jsonlite::fromJSON(output$scatly_plot_1, simplifyVector = FALSE)
    expect_equal(unlist(got$x$data[[2]]$y), unname(fitted(lm(c(2, 5, 6) ~ c(1, 2, 3)))))
  })
})

test_that("Fresh FV3: Highcharter validates empty pairs and fits only when requested", {
  d <- data.frame(x = c(1, NA), y = c(NA, 2))
  fx4_run("visualize", "logic_scatter_prh.R", d, {
    session$setInputs(hiscat_select_x = "x", hiscat_select_y = "y", hiscat_fit = "FALSE",
      hiscat_title = "", hiscat_subtitle = "", hiscat_xlabel = "x", hiscat_ylabel = "y",
      hiscat_size = 4, hiscat_symbol = "circle", hiscat_color = "blue", hiscat_lcol = "red", hiscat_lsize = 1)
    expect_identical(fx4_message(output$hiscat_plot_1), "The selected variables have no complete pairs.")
    final_split$train <- data.frame(x = 1, y = 2)
    session$flushReact()
    got <- jsonlite::fromJSON(output$hiscat_plot_1, simplifyVector = FALSE)
    expect_equal(unname(unlist(got$x$hc_opts$series[[1]]$data[[1]])), c(1, 2))
    session$setInputs(hiscat_fit = "TRUE")
    expect_identical(fx4_message(output$hiscat_plot_1), "A fitted line needs at least two complete pairs with distinct X values.")
    final_split$train <- data.frame(x = c(1, Inf), y = c(2, 3))
    session$flushReact()
    expect_identical(fx4_message(output$hiscat_plot_1), "A fitted line needs at least two complete pairs with distinct X values.")
  })
})

test_that("N7: grouped line Size maps the factor selected by the real UI", {
  fx4_run("visualize", "logic_gline2.R", iris, {
    session$setInputs(gline2_select_x = "Sepal.Length", gline2_y = "Petal.Length",
      gline2_group = "Species", gline2_size = "Species")
    output$gline2_plot_2
    widths <- ggplot2::layer_data(drawn$plot)$linewidth
    expect_equal(sort(unique(widths)), c(0.5, 1.25, 2))
  })
})

test_that("N8: multi-value filter operator leaves the session and data intact", {
  fx4_run("visualize", "logic_filter.R", mtcars, {
    session$setInputs(button_filt_yes = 1, dplyr_filter = "mpg", dplyr_filt_op = c(">", "<"),
      dplyr_filt_val = "20", submit_dply_filt = 1)
    expect_identical(filt_data$p, mtcars)
    session$setInputs(dplyr_filt_op = ">", submit_dply_filt = 2)
    expect_equal(filt_data$p$mpg, mtcars$mpg[mtcars$mpg > 20])
  })
})

test_that("N9: empty Group Summary shows only the relevant validation message", {
  fx4_run("descriptr", "logic_group_summary.R", iris, {
    session$setInputs(var_group = "", var_grp_summary = "", submit_gsummary = 1)
    expect_identical(fx4_message(output$group_summary), "Select a grouping variable and numeric summary variable.")
  })
})

test_that("N9: an empty RFM ID shows only the relevant validation message", {
  fx4_run("rfm", "logic_rfm_score.R", rfm::rfm_data_customer[1:30, ], {
    session$setInputs(rfm_customer_id_c = "", rfm_n_transactions_c = "number_of_orders",
      rfm_recency_days_c = "recency_days", rfm_total_revenue_c = "revenue",
      rfm_analysis_date_c = as.Date("2007-01-01"), rfm_recency_bins_c = 5,
      rfm_frequency_bins_c = 5, rfm_monetary_bins_c = 5, submit_rfm_customer_score = 1)
    expect_identical(fx4_message(output$rfm_customer_score_out), "Select a column for every RFM field.")
  })
})

test_that("N10: all missing line Y values show validation in range controls", {
  d <- data.frame(x = 1:3, y = rep(NA_real_, 3), g = factor(c("a", "b", "b")))
  for (file in c("logic_gline.R", "logic_gline2.R")) {
    fx4_run("visualize", file, d, {
      session$setInputs(gline_select_x = "x", gline_y = "y", gline2_select_x = "x", gline2_y = "y", gline2_group = "g")
      out <- if (file == "logic_gline.R") "ui_glineyrange_max" else "ui_gline2yrange_max"
      expect_identical(fx4_message(output[[out]]), "The selected Y series have no non-missing values.")
    })
  }
})
