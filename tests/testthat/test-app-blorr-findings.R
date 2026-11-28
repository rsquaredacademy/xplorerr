# Tests for the logistic app findings H3, H4, H5, H8, H10, M6, the display
# fixes M5/M7 (blorr 0.3.2's association % and segment printers), the shared
# Transform step and its L2 type choices.
#
# Drive the app logic with shiny::testServer() and assert displayed values
# against blorr develop / base R.

library(shiny)
library(testthat)

skip_on_cran()
skip_if_not_installed("blorr")
skip_if_not_installed("descriptr")
skip_if_not_installed("caret")

app_dir <- xpl_app_dir("blorr")

# the app's server.R attaches these; testServer() does not
library(blorr)
library(descriptr)
library(caret)

# keep plot-producing app code from writing Rplots.pdf during the test run
grDevices::pdf(NULL)

test_that("H3: previous model uses the submitted formula, not an unsubmitted edit", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    source(file.path(app_dir, "logic/logic_regress.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(regress_fmla = "am ~ wt + hp", submit_regress = 1)

    shown <- d_regress()
    m <- glm(am ~ wt + hp, mtcars, family = binomial(link = "logit"))
    expect_equal(unname(shown$est), unname(coef(m)), tolerance = 1e-10)
    expect_equal(shown[c("est", "se", "zval", "pval")],
                 blorr::blr_regress(m)[c("est", "se", "zval", "pval")],
                 tolerance = 1e-10)

    # edit the formula without another Submit
    session$setInputs(regress_fmla = "am ~ mpg")

    expect_equal(deparse(stats::formula(model())), "am ~ wt + hp")
    expect_equal(unname(coef(model())), unname(coef(m)), tolerance = 1e-10)
    expect_equal(unname(d_regress()$est), unname(coef(m)), tolerance = 1e-10)

    # the displayed association cells are the direct blorr_regress output
    expect_equal(shown$blr_cord, blorr::blr_regress(m)$blr_cord)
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

    session$setInputs(part_train_per = .8, submit_part_train_per = 2)

    expect_equal(nrow(final_split$train), 28)
    expect_equal(nrow(final_split$test), 4)
    expect_false(any(rownames(final_split$train) %in% rownames(final_split$test)))

    session$setInputs(button_split_no = 1)
    expect_equal(nrow(final_split$train), nrow(descriptr::mtcarz))
    expect_null(final_split$test)
  })
})

test_that("H5: Use test data requires a nonempty test set", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    model <- function() glm(am ~ wt + hp, mtcars, family = binomial())
    source(file.path(app_dir, "logic/logic_validation.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(conf_fmla = "am ~ wt + hp", conf_use_prev = FALSE,
                      conf_use_test_data = TRUE, conf_cutoff = .5,
                      submit_conf = 1)

    err <- tryCatch(conf_result(), error = function(e) e)
    expect_s3_class(err, "shiny.silent.error")
    expect_match(conditionMessage(err), "No test data available")

    # training validation still reports the package's training numbers
    session$setInputs(conf_use_test_data = FALSE, submit_conf = 2)
    m <- glm(am ~ wt + hp, mtcars, family = binomial())
    expect_equal(conf_result()$accuracy,
                 blorr::blr_confusion_matrix(m, cutoff = .5)$accuracy,
                 tolerance = 1e-12)
  })
})

test_that("H5: a real test set is used instead of the training data", {
  d <- mtcars
  test <- d[1:10, ]
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = test)
    model <- function() glm(am ~ wt + hp, d, family = binomial())
    source(file.path(app_dir, "logic/logic_validation.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(conf_fmla = "am ~ wt + hp", conf_use_prev = FALSE,
                      conf_use_test_data = TRUE, conf_cutoff = .5,
                      submit_conf = 1)
    got <- conf_result()
    exp <- blorr::blr_confusion_matrix(
      glm(am ~ wt + hp, d, family = binomial()), cutoff = .5, data = test)
    expect_equal(sum(got$conf_matrix), 10)
    expect_equal(got$accuracy, exp$accuracy, tolerance = 1e-12)
    expect_equal(got$sensitivity, exp$sensitivity, tolerance = 1e-12)

    session$setInputs(hoslem_fmla = "am ~ wt + hp", hoslem_use_prev = FALSE,
                      hoslem_use_test_data = TRUE, submit_hoslem = 1)
    expect_equal(hoslem_result()$chisq_stat,
                 blorr::blr_test_hosmer_lemeshow(
                   glm(am ~ wt + hp, d, family = binomial()), data = test)$chisq_stat,
                 tolerance = 1e-12)

    session$setInputs(lift_fmla = "am ~ wt + hp", lift_use_prev = FALSE,
                      lift_use_test_data = TRUE, submit_lift = 1)
    expect_equal(nrow(lift_result()$gains_table),
                 nrow(blorr::blr_gains_table(
                   glm(am ~ wt + hp, d, family = binomial()), data = test)$gains_table))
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
})

test_that("H10: bivariate, multi-WoE, segment distribution and 2-way segments run", {
  d <- as.data.frame(descriptr::mtcarz)
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    source(file.path(app_dir, "logic/logic_bivar.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(resp_bivar = "am", var_bivar = c("cyl", "gear"),
                      submit_bivar = 1)
    got <- bivar()
    exp <- blorr::blr_bivariate_analysis(d, am, cyl, gear)
    expect_length(got$variable, 2)
    expect_equal(got$iv, exp$iv, tolerance = 1e-12)
    expect_equal(got$likelihood_ratio, exp$likelihood_ratio, tolerance = 1e-12)
    expect_equal(got$pval, exp$pval, tolerance = 1e-12)
    expect_equal(round(got$iv[1], 4), 1.2989)

    session$setInputs(resp_woe2 = "am", var_woe2 = c("cyl", "gear"), submit_woe2 = 1)
    woe_text <- paste(output$woe2_out, collapse = "
")
    expect_match(woe_text, "Variable: cyl", fixed = TRUE)
    expect_match(woe_text, "Variable: gear", fixed = TRUE)

    session$setInputs(resp_segdist = "am", var_segdist = "cyl", submit_segdist = 1)
    got <- seg_dist()
    exp <- blorr::blr_segment_dist(d, am, cyl)
    expect_equal(got$dist_table$n, exp$dist_table$n)
    expect_equal(got$dist_table[["1s"]], exp$dist_table[["1s"]])
    expect_equal(as.character(got$dist_table$variable),
                 as.character(exp$dist_table$variable))

    session$setInputs(resp_2wayseg = "am", var1_2wayseg = "cyl",
                      var2_2wayseg = "gear", submit_2wayseg = 1)
    got <- twowayseg()
    exp <- blorr::blr_segment_twoway(d, am, cyl, gear)
    expect_equal(unclass(got$twoway_segment), unclass(exp$twoway_segment))
  })
})

test_that("M6: transformed response validates on training and test data", {
  d <- mtcars
  d$am1 <- as.integer(d$am == 1)
  test <- d[1:10, ]
  m <- glm(I(am == 1) ~ wt + hp, d, family = binomial())

  srv_train <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    model <- function() m
    source(file.path(app_dir, "logic/logic_validation.R"), local = TRUE)
  }

  shiny::testServer(srv_train, {
    session$setInputs(conf_fmla = "I(am == 1) ~ wt + hp", conf_use_prev = FALSE,
                      conf_use_test_data = FALSE, conf_cutoff = .5,
                      submit_conf = 1)
    expect_equal(conf_result()$accuracy,
                 blorr::blr_confusion_matrix(m, cutoff = .5)$accuracy,
                 tolerance = 1e-12)

    session$setInputs(hoslem_fmla = "I(am == 1) ~ wt + hp", hoslem_use_prev = FALSE,
                      hoslem_use_test_data = FALSE, submit_hoslem = 1)
    expect_equal(hoslem_result()$chisq_stat,
                 blorr::blr_test_hosmer_lemeshow(m)$chisq_stat,
                 tolerance = 1e-12)

    session$setInputs(lift_fmla = "I(am == 1) ~ wt + hp", lift_use_prev = FALSE,
                      lift_use_test_data = FALSE, submit_lift = 1)
    expect_equal(nrow(lift_result()$gains_table),
                 nrow(blorr::blr_gains_table(m)$gains_table))
  })

  # test data + a transformed response: a clear validation message, not a
  # silent training-data result or a crash (blorr cannot look up a
  # transformed response in explicit evaluation data)
  srv_test <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = test)
    model <- function() m
    source(file.path(app_dir, "logic/logic_validation.R"), local = TRUE)
  }

  shiny::testServer(srv_test, {
    session$setInputs(conf_fmla = "I(am == 1) ~ wt + hp", conf_use_prev = FALSE,
                      conf_use_test_data = TRUE, conf_cutoff = .5,
                      submit_conf = 1)
    err <- tryCatch(conf_result(), error = function(e) e)
    expect_s3_class(err, "shiny.silent.error")
    expect_match(conditionMessage(err), "transformed response")
  })
})

test_that("M5: the association table shows the blorr proportions as percentages", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    source(file.path(app_dir, "logic/logic_regress.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(regress_fmla = "am ~ wt + hp", submit_regress = 1)

    m <- glm(am ~ wt + hp, mtcars, family = binomial(link = "logit"))
    cord <- blorr::blr_regress(m)$blr_cord
    expect_equal(cord$pairs, 247)
    expect_equal(round(cord$concordance * cord$pairs), 243)
    expect_equal(round(cord$discordance * cord$pairs), 4)

    shown <- output$regress_out
    expect_type(shown, "character")
    lines <- xpl_lines(shown)
    cell <- function(label) {
      line <- grep(label, lines, fixed = TRUE, value = TRUE)[1]
      as.numeric(sub(paste0(".*", label, "\\s+([0-9.]+).*"), "\\1", line))
    }

    # % Concordant / % Discordant are 100 x the proportions the object stores:
    # 243 of 247 pairs (98.3806%) and 4 of 247 (1.6194%)
    expect_equal(cell("% Concordant"), 98.3806, tolerance = 1e-4)
    expect_equal(cell("% Discordant"), 1.6194, tolerance = 1e-4)
    expect_equal(cell("% Tied"), 0)
    expect_equal(cell("% Concordant"), cord$concordance * 100, tolerance = 1e-4)
    expect_equal(cell("% Discordant"), cord$discordance * 100, tolerance = 1e-4)

    # the other association cells are printed unchanged
    expect_equal(cell("Pairs"), 247)
    expect_equal(cell("Somers' D"), cord$somers_d, tolerance = 1e-4)
    expect_equal(cell("Gamma"), cord$gamma, tolerance = 1e-4)
    expect_equal(cell("Tau-a"), cord$tau, tolerance = 1e-4)

    # the display does not change the fit other tabs reuse
    expect_equal(d_regress()$blr_cord, blorr::blr_regress(m)$blr_cord)
  })
})

test_that("M7: segment tables show the factor levels and the selected names", {
  d <- as.data.frame(descriptr::mtcarz)
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    source(file.path(app_dir, "logic/logic_bivar.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(resp_segdist = "am", var_segdist = "cyl", submit_segdist = 1)
    exp <- blorr::blr_segment_dist(d, am, cyl)

    lines <- xpl_lines(output$segdist_out)
    lines <- lines[nzchar(lines) & lines != "Event Segmentation"]
    expect_false(any(grepl("pred", lines)))

    # the predictor's own name heads the segment column
    expect_equal(strsplit(trimws(lines[1]), "\\s+")[[1]],
                 c("cyl", "n", "1s", "n%", "1s%"))

    body <- strsplit(trimws(lines[-1]), "\\s+")
    expect_equal(vapply(body, `[`, character(1), 1), c("4", "6", "8"))
    got <- t(vapply(body, function(x) as.numeric(x[-1]), numeric(4)))
    expect_equal(unname(got[, 1]), exp$dist_table$n)
    expect_equal(unname(got[, 2]), exp$dist_table[["1s"]])
    expect_equal(unname(got[, 1]), c(11, 7, 14))
    expect_equal(unname(got[, 2]), c(8, 3, 2))
    # n% / 1s% are the object's fractions on the percentage scale
    expect_equal(unname(got[, 3]), exp$dist_table[["n%"]] * 100, tolerance = 1e-8)
    expect_equal(unname(got[, 4]), exp$dist_table[["1s%"]] * 100, tolerance = 1e-8)

    # the plot now carries the predictor's name instead of "pred"
    p <- plot(seg_dist(), title = "cyl", print_plot = FALSE)
    expect_equal(p$labels$title, "cyl")

    session$setInputs(resp_2wayseg = "am", var1_2wayseg = "cyl",
                      var2_2wayseg = "gear", submit_2wayseg = 1)
    exp2 <- blorr::blr_segment_twoway(d, am, cyl, gear)

    lines <- xpl_lines(output$twowayseg_out)
    # top header = the second grouping variable, left header = the first
    expect_equal(trimws(lines[1]), "gear")
    head_row <- strsplit(trimws(lines[2]), "\\s+")[[1]]
    expect_equal(head_row, c("cyl", "3", "4", "5"))

    body <- strsplit(trimws(lines[-(1:2)]), "\\s+")
    expect_equal(vapply(body, `[`, character(1), 1), c("4", "6", "8"))
    got <- t(vapply(body, function(x) as.numeric(x[-1]), numeric(3)))
    expect_equal(unname(got), unname(unclass(exp2$twoway_segment)))
  })

  # a factor whose level names are not its codes
  d2 <- d
  d2$band <- factor(c("low", "mid", "high")[match(d$cyl, c(4, 6, 8))],
                    levels = c("low", "mid", "high"))
  srv2 <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d2, test = NULL)
    source(file.path(app_dir, "logic/logic_bivar.R"), local = TRUE)
  }

  shiny::testServer(srv2, {
    session$setInputs(resp_segdist = "am", var_segdist = "band", submit_segdist = 1)
    lines <- xpl_lines(output$segdist_out)
    lines <- lines[nzchar(lines) & lines != "Event Segmentation"]
    expect_equal(strsplit(trimws(lines[1]), "\\s+")[[1]][1], "band")
    expect_equal(
      vapply(strsplit(trimws(lines[-1]), "\\s+"), `[`, character(1), 1),
      c("low", "mid", "high")
    )
  })
})

test_that("L2: Transform offers and keeps logical, ordered and POSIXct columns", {
  d <- data.frame(
    flag  = c(TRUE, FALSE, TRUE),
    grade = factor(c("x", "y", "x"), levels = c("x", "y"), ordered = TRUE),
    when  = as.POSIXct(c("2020-01-01 10:00", "2020-01-02 10:00",
                         "2020-01-03 10:00"))
  )
  srv <- function(input, output, session) {
    uploadata <- shiny::reactiveValues(t = d)
    source(file.path(app_dir, "logic/logic_transform2.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    expect_true(all(c("logical", "ordered", "POSIXct") %in% xpl_data_types))
    expect_equal(xpl_default_data_type(d$flag), "logical")
    expect_equal(xpl_default_data_type(d$grade), "ordered")
    expect_equal(xpl_default_data_type(d$when), "POSIXct")

    # the UI really offers those choices (a missing choice means
    # "numeric", i.e. TRUE becomes 1)
    html <- paste(as.character(output$trans_try), collapse = "\n")
    for (type in c("logical", "ordered", "POSIXct")) {
      expect_match(html, paste0('value="', type, '"'), fixed = TRUE)
    }

    # and converting with the defaults the UI selects keeps the columns
    # instead of turning them into integer codes
    session$setInputs(
      n_col_1 = "flag", new_name_1 = "flag", data_type_1 = "logical",
      n_col_2 = "grade", new_name_2 = "grade", data_type_2 = "ordered",
      n_col_3 = "when", new_name_3 = "when", data_type_3 = "POSIXct",
      apply_changes = 1
    )
    out <- final()
    expect_identical(out$flag, d$flag)
    expect_true(is.ordered(out$grade))
    expect_equal(levels(out$grade), c("x", "y"))
    expect_s3_class(out$when, "POSIXct")
    expect_equal(as.numeric(out$when), as.numeric(d$when))
  })
})

test_that("H2: the app returns the blorr DIFDEV coordinates (app = package)", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    model <- function() glm(am ~ wt + hp, mtcars, family = binomial())
    source(file.path(app_dir, "logic/logic_residual_diagnostics.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(infl_use_prev = FALSE, infl_fmla = "am ~ wt + hp",
                      submit_infl = 1)
    k <- infl_result()
    exp <- glm(am ~ wt + hp, mtcars, family = binomial())

    expect_equal(blorr::blr_residual_diagnostics(k)$difdev,
                 blorr::blr_residual_diagnostics(exp)$difdev,
                 tolerance = 1e-12)

    app_plots <- blorr::blr_plot_diag_influence(k, print_plot = FALSE)
    pkg_plots <- blorr::blr_plot_diag_influence(exp, print_plot = FALSE)
    expect_length(app_plots, 7)
    for (nm in names(app_plots)) {
      expect_equal(ggplot2::ggplot_build(app_plots[[nm]])$data,
                   ggplot2::ggplot_build(pkg_plots[[nm]])$data)
    }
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

invisible(grDevices::dev.off())

test_that("DIFDEV panels are hidden until blorr 0.3.3 (Aravind 2026-11-16, option a)", {
  skip_on_cran()
  skip_if_not_installed("blorr")
  skip_if_not_installed("gridExtra")
  src <- file.path(xpl_app_dir("blorr"), "logic", "logic_residual_diagnostics.R")
  exprs <- parse(src)
  def <- Filter(function(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
                  identical(e[[2]], as.name("xpl_without_difdev")), exprs)
  expect_length(def, 1)
  env <- new.env()
  eval(def[[1]], env)
  m <- glm(am ~ wt + hp, data = mtcars, family = binomial())
  grDevices::pdf(NULL); on.exit(grDevices::dev.off(), add = TRUE)
  for (f in c("blr_plot_diag_influence", "blr_plot_diag_fit", "blr_plot_diag_leverage")) {
    plots <- getExportedValue("blorr", f)(m, print_plot = FALSE)
    expect_true(any(grepl("difdev", names(plots))))
    g <- env$xpl_without_difdev(plots)
    expect_s3_class(g, "gtable")
    expect_equal(length(g$grobs), sum(!grepl("difdev", names(plots))))
  }
  ui <- paste(readLines(file.path(xpl_app_dir("blorr"), "ui", "ui_diag_influence.R")), collapse = "\n")
  expect_match(ui, "available with blorr 0.3.3", fixed = TRUE)
})
