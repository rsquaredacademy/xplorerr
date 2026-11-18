# Round 3 findings (pkg-xplfx3): H1-H7, M1-M7, L1-L4 and E1.
#
# Every test drives the real app logic with shiny::testServer() (or the real
# helper) and asserts the displayed number or the validation message.

skip_on_cran()

library(shiny)
library(testthat)

skip_if_not_installed("shiny")
skip_if_not_installed("ggplot2")
skip_if_not_installed("dplyr")

# the app servers attach these; testServer() does not
suppressPackageStartupMessages({
  library(dplyr)
  library(purrr)
  library(tibble)
  library(stringr)
  library(rlang)
  library(ggplot2)
  library(data.table)
  library(olsrr)
  library(blorr)
  library(rfm)
  library(descriptr)
})

# keep plot-producing app code from writing Rplots.pdf during the test run
grDevices::pdf(NULL)

fx3_srv <- function(app, files, d) {
  function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    final_sel <- shiny::reactiveValues(a = d)
    filt_data <- shiny::reactiveValues(p = d)
    uploadata <- shiny::reactiveValues(t = d)
    data <- shiny::reactive({ d })
    for (f in files) {
      path <- file.path(app, f)
      if (!file.exists(path)) path <- file.path(app, "logic", f)
      source(path, local = TRUE)
    }
  }
}

fx3_run <- function(app, files, d, code) {
  old <- setwd(app)
  on.exit(setwd(old), add = TRUE)
  expr <- substitute(code)
  eval(substitute(shiny::testServer(SRV, EXPR),
    list(SRV = fx3_srv(app, files, d), EXPR = expr)))
}

fx3_selected_choice <- function(html, id) {
  block <- xpl_select_block(html, id)
  m <- regmatches(block, regexpr('value="[^"]*" selected', block))
  if (!length(m)) return(NA_character_)
  sub('value="([^"]*)".*', "\\1", m)
}

# H1 -------------------------------------------------------------------------
test_that("H1: OLS Submit refits on the current training data", {
  skip_if_not_installed("olsrr")
  app <- xpl_app_dir("olsrr")

  fx3_run(app, "logic_regress.R", mtcars, {
    session$setInputs(regress_fmla = "mpg ~ wt + hp", submit_regress = 1)
    final_split$train <- mtcars[1:20, ]
    session$setInputs(submit_regress = 2)

    fit <- lm(mpg ~ wt + hp, mtcars[1:20, ])
    expect_equal(stats::nobs(model()), 20L)
    expect_equal(unname(stats::coef(model())), unname(stats::coef(fit)),
      tolerance = 1e-10)

    # an unsubmitted formula edit is still ignored
    session$setInputs(regress_fmla = "mpg ~ disp")
    expect_equal(deparse(stats::formula(model())), "mpg ~ wt + hp")
    expect_equal(stats::nobs(model()), 20L)
    expect_equal(unname(stats::coef(model())), unname(stats::coef(fit)),
      tolerance = 1e-10)
  })
})

# H2 -------------------------------------------------------------------------
test_that("H2: logistic Submit refits on the current training data", {
  skip_if_not_installed("blorr")
  app <- xpl_app_dir("blorr")

  fx3_run(app, "logic_regress.R", mtcars, {
    session$setInputs(regress_fmla = "am ~ wt + hp", submit_regress = 1)
    final_split$train <- mtcars[1:20, ]
    session$setInputs(submit_regress = 2)

    fit <- glm(am ~ wt + hp, mtcars[1:20, ], family = binomial())
    expect_equal(stats::nobs(model()), 20L)
    expect_equal(unname(stats::coef(model())), unname(stats::coef(fit)),
      tolerance = 1e-8)

    session$setInputs(regress_fmla = "am ~ disp")
    expect_equal(deparse(stats::formula(model())), "am ~ wt + hp")
    expect_equal(stats::nobs(model()), 20L)
  })
})

# H3 -------------------------------------------------------------------------
test_that("H3: visualizer Date filters compare dates, for every operator", {
  app <- xpl_app_dir("visualize")
  d <- data.frame(n = 1:3,
    dt = as.Date("2020-01-01") + 0:2,
    g = factor(c("a", "b", "a")))

  fx3_run(app, "logic_filter.R", d, {
    cases <- list(
      list(op = "<",  rows = 1L),
      list(op = "<=", rows = 1:2),
      list(op = "==", rows = 2L),
      list(op = ">",  rows = 3L),
      list(op = ">=", rows = 2:3)
    )
    tick <- 0L
    for (case in cases) {
      tick <- tick + 1L
      session$setInputs(button_filt_yes = tick)
      session$setInputs(dplyr_filter = "dt", dplyr_filt_op = case$op,
        dplyr_filt_val = "2020-01-02", submit_dply_filt = tick)
      expect_equal(filt_data$p$n, case$rows, info = case$op)
    }
  })
})

# H4 -------------------------------------------------------------------------
test_that("H4: visualizer factor filters accept an ordinary label", {
  app <- xpl_app_dir("visualize")
  d <- data.frame(n = 1:3, g = factor(c("a", "b", "a")))

  fx3_run(app, "logic_filter.R", d, {
    session$setInputs(button_filt_yes = 1)
    session$setInputs(dplyr_filter = "g", dplyr_filt_op = "==",
      dplyr_filt_val = "a", submit_dply_filt = 1)

    expect_equal(filt_data$p$n, c(1L, 3L))
    expect_equal(as.character(filt_data$p$g), c("a", "a"))
  })
})

# H5 -------------------------------------------------------------------------
test_that("H5: base grouped boxplot Generate works without a partition", {
  skip_if_not_installed("descriptr")
  app <- xpl_app_dir("visualize")
  d <- descriptr::mtcarz

  fx3_run(app, "logic_box2.R", d, {
    session$setInputs(finalok = 1, bbox_select_x = "cyl",
      bbox_select_y = "mpg")
    session$setInputs(box2_create = 1)

    expect_equal(n_labels(), 3L)
    expect_equal(as.numeric(tapply(as.numeric(bbox_y()), bbox_x(),
      stats::median)), c(26, 19.7, 15.2))
  })
})

# H6 -------------------------------------------------------------------------
test_that("H6: multi-line Y range includes a selected Y that is also X", {
  app <- xpl_app_dir("visualize")

  fx3_run(app, "logic_gline.R", iris, {
    session$setInputs(gline_select_x = "Sepal.Length",
      gline_y = c("Sepal.Length", "Petal.Length"))

    expect_equal(ylinemax(), max(iris$Sepal.Length, iris$Petal.Length))
  })
})

# H7 -------------------------------------------------------------------------
test_that("H7: histogram Y limit follows the interval convention", {
  app <- xpl_app_dir("visualize")
  old <- setwd(app)
  on.exit(setwd(old), add = TRUE)
  source("helper/histogram.R", local = TRUE)

  x <- c(1, rep(2, 10), rep(3, 10))
  breaks <- 0:3

  h <- hist(x, breaks, right = FALSE, plot = FALSE)
  expect_equal(h$counts, c(0L, 1L, 20L))
  expect_equal(hist_ylim(x, breaks, FALSE, right = FALSE),
    max(h$counts) * 1.05)
  expect_equal(hist_ylim(x, breaks, TRUE, right = FALSE),
    max(h$density) * 1.05)

  hv <- hist(x, breaks, right = TRUE, plot = FALSE)
  expect_equal(hist_ylim(x, breaks, FALSE, right = TRUE),
    max(hv$counts) * 1.05)
})

# E1 -------------------------------------------------------------------------
test_that("E1: a constant ANOVA response is rejected before inferr", {
  skip_if_not_installed("inferr", "0.3.3")
  app <- xpl_app_dir("inferr")
  d <- data.frame(x = rep(1, 6), g = factor(rep(c("a", "b"), each = 3)))

  fx3_run(app, c("xpl-helpers.R", "logic_anova.R"), d, {
    session$setInputs(var_anova1 = "x", var_anova2 = "g", submit_anova = 1)
    expect_error(d_anova(),
      "The response is constant, so ANOVA is not defined.")
    expect_error(output$anova_out,
      "The response is constant, so ANOVA is not defined.")
  })
})

# M1 -------------------------------------------------------------------------
test_that("M1: OLS and visualizer default Transform keep POSIXct and logical", {
  app <- xpl_app_dir("olsrr")
  d <- data.frame(
    when = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 60, NA),
    flag = c(TRUE, FALSE, NA)
  )

  fx3_run(app, "logic_transform2.R", d, {
    html <- paste(as.character(output$trans_try), collapse = "\n")
    when_type <- fx3_selected_choice(html, "data_type_1")
    flag_type <- fx3_selected_choice(html, "data_type_2")
    expect_equal(when_type, "POSIXct")
    expect_equal(flag_type, "logical")

    session$setInputs(
      n_col_1 = "when", new_name_1 = "when", data_type_1 = when_type,
      n_col_2 = "flag", new_name_2 = "flag", data_type_2 = flag_type,
      apply_changes = 1
    )
    out <- final()
    expect_s3_class(out[[1]], "POSIXct")
    expect_equal(as.numeric(out[[1]][1:2]),
      as.numeric(d$when[1:2]), tolerance = 1e-10)
    expect_equal(out[[2]], c(TRUE, FALSE, NA))
  })

  app <- xpl_app_dir("visualize")
  d <- data.frame(when = as.POSIXct("2020-01-01", tz = "UTC") + c(0, 60, NA))

  fx3_run(app, "logic_transform2.R", d, {
    html <- paste(as.character(output$trans_try), collapse = "\n")
    when_type <- fx3_selected_choice(html, "data_type_1")
    expect_equal(when_type, "POSIXct")

    session$setInputs(n_col_1 = "when", new_name_1 = "when",
      data_type_1 = when_type, apply_changes = 1)
    out <- final()
    expect_s3_class(out[[1]], "POSIXct")
    expect_equal(as.numeric(out[[1]][1:2]),
      as.numeric(d$when[1:2]), tolerance = 1e-10)
  })
})

# M2 -------------------------------------------------------------------------
test_that("M2: axis ranges ignore NA rows in the plotted columns", {
  app <- xpl_app_dir("visualize")

  d <- data.frame(x = c(1, NA, 3), y = c(2, 4, 6))
  fx3_run(app, "logic_gscatter.R", d, {
    session$setInputs(gscatter_select_x = "x", gscatter_select_y = "y")
    xmin <- paste(as.character(output$ui_gxrange_min), collapse = "\n")
    xmax <- paste(as.character(output$ui_gxrange_max), collapse = "\n")
    ymin <- paste(as.character(output$ui_gyrange_min), collapse = "\n")
    ymax <- paste(as.character(output$ui_gyrange_max), collapse = "\n")
    expect_match(xmin, 'value="1"')
    expect_match(xmax, 'value="3"')
    expect_match(ymin, 'value="2"')
    expect_match(ymax, 'value="6"')
  })

  skip_if_not_installed("descriptr")
  d <- descriptr::mtcarz
  d$mpg[2] <- NA
  fx3_run(app, "logic_gbox.R", d, {
    session$setInputs(gbox_select_x = "mpg")
    html <- paste(as.character(output$ui_gboxyrange_max), collapse = "\n")
    expect_match(html, paste0('value="', max(d$mpg, na.rm = TRUE), '"'))
  })

  fx3_run(app, "logic_gbox2.R", d, {
    session$setInputs(gbox2_select_x = "cyl", gbox2_select_y = "mpg")
    html <- paste(as.character(output$ui_gbox2yrange_max), collapse = "\n")
    expect_match(html, paste0('value="', max(d$mpg, na.rm = TRUE), '"'))
  })
})

# M3 -------------------------------------------------------------------------
test_that("M3: grouped ggplot lines map aesthetic columns, not constants", {
  app <- xpl_app_dir("visualize")
  old <- setwd(app)
  on.exit(setwd(old), add = TRUE)
  source("helper/ggline2.R", local = TRUE)

  p <- ggline2(iris, "Sepal.Length", "Petal.Length", "Species",
    cols = "Species", ltypes = "Species", sizes = 1)
  z <- ggplot2::ggplot_build(p)$data[[1]]
  expect_equal(length(unique(z$colour)), 3L)
  expect_equal(length(unique(z$linetype)), 3L)
})

# M4 -------------------------------------------------------------------------
test_that("M4: invalid RFM scores show validation, not a dead session", {
  skip_if_not_installed("rfm")
  app <- xpl_app_dir("rfm")
  d <- rfm::rfm_data_customer[1:30, ]
  d$revenue[2] <- NA

  fx3_run(app, "logic_rfm_score.R", d, {
    session$setInputs(
      rfm_customer_id_c = "customer_id",
      rfm_n_transactions_c = "number_of_orders",
      rfm_recency_days_c = "recency_days",
      rfm_total_revenue_c = "revenue",
      rfm_analysis_date_c = as.Date("2007-01-01"),
      rfm_recency_bins_c = 5, rfm_frequency_bins_c = 5,
      rfm_monetary_bins_c = 5, submit_rfm_customer_score = 1)

    expect_error(comp_rfm_customer_score(),
      "must not contain missing or infinite values")

    final_sel$a <- d[0, ]
    session$setInputs(submit_rfm_customer_score = 2)
    expect_error(comp_rfm_customer_score(),
      "The data has no rows")

    final_sel$a <- d
    session$setInputs(rfm_customer_id_c = "",
      submit_rfm_customer_score = 3)
    expect_error(comp_rfm_customer_score(),
      "Select a column for every RFM field")

    # the session is still usable with a valid submission
    final_sel$a <- rfm::rfm_data_customer[1:30, ]
    session$setInputs(rfm_customer_id_c = "customer_id",
      submit_rfm_customer_score = 4)
    got <- comp_rfm_customer_score()
    direct <- rfm::rfm_table_customer(final_sel$a,
      customer_id = customer_id, n_transactions = number_of_orders,
      recency = recency_days, total_revenue = revenue,
      analysis_date = as.Date("2007-01-01"), recency_bins = 5,
      frequency_bins = 5, monetary_bins = 5)
    expect_equal(got$rfm, direct$rfm)
  })
})

# M5 -------------------------------------------------------------------------
test_that("M5: empty Group Summary selection shows a validation message", {
  skip_if_not_installed("descriptr")
  app <- xpl_app_dir("descriptr")

  fx3_run(app, c("logic_freq_qual.R", "logic_freq_quant.R",
    "logic_group_summary.R"), iris, {
    session$setInputs(var_group = "", var_grp_summary = "",
      submit_gsummary = 1)
    expect_error(d_group_summary(),
      "Select a grouping variable and numeric summary variable.")
    expect_error(output$group_summary,
      "Select a grouping variable and numeric summary variable.")
  })
})

# M6 -------------------------------------------------------------------------
test_that("M6: grouped Levene rejects a one-level factor with a message", {
  skip_if_not_installed("inferr", "0.3.3")
  app <- xpl_app_dir("inferr")
  d <- data.frame(x = 1:6, g = factor(rep("a", 6)))

  fx3_run(app, c("xpl-helpers.R", "logic_levene.R"), d, {
    session$setInputs(var_levtestg1 = "x", var_levtestg2 = "g",
      submit_levtestg = 1)
    expect_error(d_levtestg(),
      "must have at least two observed groups")
    expect_error(output$levtestg_out,
      "must have at least two observed groups")
  })
})

# M7 -------------------------------------------------------------------------
test_that("M7: Plotly fit line uses the same complete rows as the points", {
  skip_if_not_installed("plotly")
  app <- xpl_app_dir("visualize")
  old <- setwd(app)
  on.exit(setwd(old), add = TRUE)
  source("helper/scatterly.R", local = TRUE)

  d <- mtcars
  d$mpg[2] <- NA
  p <- scatterly(d, x = "mpg", y = "disp", fit_line = TRUE)
  build <- plotly::plotly_build(p)
  modes <- vapply(build$x$data, function(tr) {
    if (is.null(tr$mode)) "" else as.character(tr$mode)
  }, character(1))
  fit_trace <- build$x$data[[which(modes == "markers+lines")[1]]]

  complete <- d[stats::complete.cases(d$mpg, d$disp), ]
  ref <- stats::fitted(stats::lm(disp ~ mpg, data = complete))
  expect_equal(length(fit_trace$x), nrow(complete))
  expect_equal(as.numeric(fit_trace$y), unname(ref), tolerance = 1e-8)
})

# L1 -------------------------------------------------------------------------
test_that("L1: line titles and axis labels use the gline inputs", {
  app <- xpl_app_dir("visualize")

  old <- setwd(app)
  on.exit(setwd(old), add = TRUE)

  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = iris, test = NULL)
    recorded <- new.env()
    source("logic/logic_gline.R", local = TRUE)
    assign("ggline", function(data, x, columns, title, sub, xlab, ylab,
      ...) {
      recorded$value <- list(title = title, sub = sub, xlab = xlab,
        ylab = ylab)
      invisible(NULL)
    }, envir = environment())
    assign("recorded", recorded, envir = environment())
  }

  shiny::testServer(srv, {
    session$setInputs(gline_select_x = "Sepal.Length",
      gline_y = "Petal.Length",
      gline_title = "Requested line title",
      gline_subtitle = "Requested line subtitle",
      gline_xlabel = "Requested x", gline_ylabel = "Requested y",
      gbox_title = "Unrelated box title",
      gbox_xlabel = "Unrelated box x", gbox_ylabel = "Unrelated box y")
    expect_error(output$gline_plot_1, NA)

    expect_equal(recorded$value$title, "Requested line title")
    expect_equal(recorded$value$sub, "Requested line subtitle")
    expect_equal(recorded$value$xlab, "Requested x")
    expect_equal(recorded$value$ylab, "Requested y")
  })
})

# L2 -------------------------------------------------------------------------
test_that("L2: Cook's D text output shows the largest diagnostic values", {
  skip_if_not_installed("olsrr")
  app <- xpl_app_dir("olsrr")

  fx3_run(app, c("logic_regress.R", "logic_inflobs2.R"), mtcars, {
    session$setInputs(regress_fmla = "mpg ~ wt + hp", submit_regress = 1,
      inflobs_select = "Cook's D Bar Plot", cdbp_use_prev = TRUE,
      submit_cooksb = 1)

    shown <- paste(as.character(output$inflobs), collapse = "\n")
    expect_match(shown, "Largest Cook's D values")
    cd <- stats::cooks.distance(model())
    top <- utils::head(sort(cd, decreasing = TRUE), 5)
    expect_match(shown, format(round(as.numeric(top[1]), 4), nsmall = 4),
      fixed = TRUE)
  })
})

# L3 -------------------------------------------------------------------------
test_that("L3: the transform helper uses each app's rename ids", {
  for (app_name in c("inferr", "descriptr", "olsrr", "blorr", "rfm",
    "visualize")) {
    app <- xpl_app_dir(app_name)

    old <- setwd(app)
    on.exit(setwd(old), add = TRUE)
    srv <- function(input, output, session) {
      uploadata <- shiny::reactiveValues(t = mtcars)
      source(file.path(app, "logic", "logic_transform2.R"), local = TRUE)
    }

    shiny::testServer(srv, {
      xpl_set_transform(session, mtcars, app = app_name)
      session$setInputs(apply_changes = 1)
      expect_equal(names(final()), names(mtcars), info = app_name)
    })
    setwd(old)
  }
})

# L4 -------------------------------------------------------------------------
test_that("L4: OLS Bartlett choices do not use deprecated tibble calls", {
  skip_if_not_installed("olsrr")
  app <- xpl_app_dir("olsrr")
  d <- data.frame(y = 1:10, g = factor(rep(c("a", "b"), 5)))

  src <- readLines(file.path(app, "logic", "logic_hetero.R"))
  expect_false(any(grepl("as_data_frame", src)))

  old <- options(lifecycle_verbosity = "warning")
  on.exit(options(old), add = TRUE)
  warnings <- testthat::capture_warnings(
    fx3_run(app, "logic_hetero.R", d, {
      session$setInputs(het_bp_fv = TRUE, bp_use_prev = FALSE,
        het_f_fv = TRUE, f_use_prev = FALSE,
        het_score_fv = TRUE, score_use_prev = FALSE,
        button_split_no = 1)
    })
  )
  expect_false(any(grepl("as_data_frame|deprecated", warnings)))
})

# L5 -------------------------------------------------------------------------
test_that("L5: the influence panel UI ends with a newline", {
  f <- system.file("app-blorr/ui/ui_diag_influence.R", package = "xplorerr")
  if (!nzchar(f)) {
    f <- file.path(xpl_app_dir("blorr"), "ui", "ui_diag_influence.R")
  }
  lines <- expect_silent(readLines(f))
  expect_true(length(lines) > 0)
})

invisible(grDevices::dev.off())
