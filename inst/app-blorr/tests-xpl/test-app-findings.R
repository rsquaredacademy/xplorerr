# Tests for the logistic app findings H3, H4, H5, H8, H10, M6, the shared
# Transform step, and the app = package checks for the blorr printer findings
# M5/M7 (those two stay in blorr; the app displays the package output as-is).
#
# Drive the app logic with shiny::testServer() and assert displayed values
# against blorr develop / base R.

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
  file.path(find_root(), "inst", "app-blorr")
})

skip_if_not_installed("blorr")
skip_if_not_installed("descriptr")
skip_if_not_installed("caret")

# the app's server.R attaches these; testServer() does not
library(blorr)
library(descriptr)
library(caret)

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

test_that("M5: the app prints blorr's association table unchanged (blorr defect)", {
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = mtcars, test = NULL)
    source(file.path(app_dir, "logic/logic_regress.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(regress_fmla = "am ~ wt + hp", submit_regress = 1)
    app_out <- capture.output(print(d_regress()))
    pkg_out <- capture.output(print(blorr::blr_regress(
      glm(am ~ wt + hp, mtcars, family = binomial(link = "logit")))))
    from_assoc <- function(x) {
      x[seq(which(grepl("Association of Predicted", x, fixed = TRUE))[1],
            length(x))]
    }
    expect_identical(from_assoc(app_out), from_assoc(pkg_out))
  })
})

test_that("M7: the app prints blorr's segment tables unchanged (blorr defect)", {
  d <- as.data.frame(descriptr::mtcarz)
  srv <- function(input, output, session) {
    final_split <- shiny::reactiveValues(train = d, test = NULL)
    source(file.path(app_dir, "logic/logic_bivar.R"), local = TRUE)
  }

  shiny::testServer(srv, {
    session$setInputs(resp_segdist = "am", var_segdist = "cyl", submit_segdist = 1)
    app_out <- capture.output(print(seg_dist()))
    pkg_out <- capture.output(print(blorr::blr_segment_dist(d, am, cyl)))
    expect_identical(app_out, pkg_out)

    session$setInputs(resp_2wayseg = "am", var1_2wayseg = "cyl",
                      var2_2wayseg = "gear", submit_2wayseg = 1)
    app_out <- capture.output(print(twowayseg()))
    pkg_out <- capture.output(print(blorr::blr_segment_twoway(d, am, cyl, gear)))
    expect_identical(app_out, pkg_out)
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
