# App tests for inst/app-vistributions.
#
# XPL_APP_DIR_VISTRIBUTIONS points the tests at another copy of the app, e.g. the
# df79783 tree, to show that they fail before the fixes.
# plot-producing outputs must not leave Rplots.pdf behind
grDevices::pdf(NULL)


testthat::test_that("H8: the binomial percentile caption is a true statement", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  testthat::skip_if_not_installed("ggplot2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  inputs <- list(bperc_n = 10, bperc_p = 0.3, bperc_tp = 0.05,
    bperc_tail = "lower")
  p <- xpl_vist_plot(app, "logic_binom.R", inputs, "bperc_plot")
  subtitle <- p$labels$subtitle

  claims <- xpl_binom_claims(subtitle)
  testthat::expect_equal(length(claims), 2)
  for (claim in claims) {
    testthat::expect_true(xpl_binom_claim_true(claim, 10, 0.3),
      info = paste(subtitle, "| claim is false"))
  }

  # the caption must also name the correct quantile: the smallest k with
  # P(X <= k) >= tp, i.e. qbinom(0.05, 10, .3) = 1
  testthat::expect_true(any(vapply(claims, function(x) x$k == 1, logical(1))))
})

testthat::test_that("H8: the upper-tail binomial percentile caption is true", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  inputs <- list(bperc_n = 10, bperc_p = 0.3, bperc_tp = 0.05,
    bperc_tail = "upper")
  p <- xpl_vist_plot(app, "logic_binom.R", inputs, "bperc_plot")
  subtitle <- p$labels$subtitle

  for (claim in xpl_binom_claims(subtitle)) {
    testthat::expect_true(xpl_binom_claim_true(claim, 10, 0.3),
      info = subtitle)
  }
})

testthat::test_that("M11: a reversed binomial interval is refused, not negative", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  inputs <- list(bprob_n = 10, bprob_p = 0.3, bprob_tail = "interval",
    bprob_tail_1 = 3, bprob_tail_2 = 1)
  testthat::expect_error(
    xpl_vist_plot(app, "logic_binom.R", inputs, "bprob_plot"),
    "Lower must be less than or equal to Upper")

  # the normal interval stays allowed
  inputs <- list(bprob_n = 10, bprob_p = 0.3, bprob_tail = "interval",
    bprob_tail_1 = 1, bprob_tail_2 = 3)
  p <- xpl_vist_plot(app, "logic_binom.R", inputs, "bprob_plot")
  testthat::expect_s3_class(p, "ggplot")
})

testthat::test_that("M12: a chi-square df below the UI minimum is refused", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  inputs <- list(chiperc_p = 0.95, chiperc_df = 0.5, chiperc_tail = "lower")
  testthat::expect_error(
    xpl_vist_plot(app, "logic_chisq.R", inputs, "chiperc_plot"),
    "Degrees of freedom must be at least 1")

  inputs <- list(chiprob_p = 2, chiprob_df = 0.5, chiprob_tail = "lower")
  testthat::expect_error(
    xpl_vist_plot(app, "logic_chisq.R", inputs, "chiprob_plot"),
    "Degrees of freedom must be at least 1")

  # df = 1 is accepted
  inputs <- list(chiperc_p = 0.95, chiperc_df = 1, chiperc_tail = "lower")
  testthat::expect_s3_class(
    xpl_vist_plot(app, "logic_chisq.R", inputs, "chiperc_plot"), "ggplot")
})

testthat::test_that("the default inputs print the base R probability", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  cases <- list(
    list(file = "logic_norm.R", output = "nprob_plot",
      inputs = list(nprob_p = 2, nprob_m = 0, nprob_sd = 1,
        nprob_tail = "lower"),
      value = stats::pnorm(2, 0, 1)),
    list(file = "logic_t.R", output = "tprob_plot",
      inputs = list(tprob_p = 2, tprob_df = 1, tprob_tail = "lower"),
      value = stats::pt(2, 1)),
    list(file = "logic_chisq.R", output = "chiprob_plot",
      inputs = list(chiprob_p = 2, chiprob_df = 4, chiprob_tail = "lower"),
      value = stats::pchisq(2, 4)),
    list(file = "logic_f.R", output = "fprob_plot",
      inputs = list(fprob_p = 2, fprob_numdf = 4, fprob_dendf = 5,
        fprob_tail = "lower"),
      value = stats::pf(2, 4, 5)),
    list(file = "logic_binom.R", output = "bprob_plot",
      inputs = list(bprob_n = 10, bprob_p = 0.3, bprob_s = 1,
        bprob_tail = "lower"),
      value = stats::pbinom(1, 10, 0.3))
  )

  for (case in cases) {
    p <- xpl_vist_plot(app, case$file, case$inputs, case$output)
    shown <- xpl_caption_prob(p$labels$subtitle)
    # captions print a percentage to one decimal or a probability to 3 dp
    testthat::expect_lte(abs(shown - case$value), 5e-4)
  }
})

testthat::test_that("the default percentile captions are true statements", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("vistributions", "0.2.2")
  suppressPackageStartupMessages(library(shiny))

  app <- xpl_app_dir("vistributions")

  cases <- list(
    list(file = "logic_norm.R", output = "nperc_plot",
      inputs = list(nperc_p = 0.3, nperc_m = 0, nperc_sd = 1,
        nperc_tail = "lower"),
      cutoff = stats::qnorm(0.3), prob = 0.3),
    list(file = "logic_t.R", output = "tperc_plot",
      inputs = list(tperc_p = 0.3, tperc_df = 1, tperc_tail = "lower"),
      cutoff = stats::qt(0.3, 1), prob = 0.3),
    list(file = "logic_chisq.R", output = "chiperc_plot",
      inputs = list(chiperc_p = 0.3, chiperc_df = 4, chiperc_tail = "lower"),
      cutoff = stats::qchisq(0.3, 4), prob = 0.3),
    list(file = "logic_f.R", output = "fperc_plot",
      inputs = list(fperc_p = 0.3, fperc_numdf = 4, fperc_dendf = 5,
        fperc_tail = "lower"),
      cutoff = stats::qf(0.3, 4, 5), prob = 0.3)
  )

  for (case in cases) {
    p <- xpl_vist_plot(app, case$file, case$inputs, case$output)
    subtitle <- p$labels$subtitle

    shown_prob <- xpl_caption_prob(subtitle)
    testthat::expect_equal(shown_prob, case$prob, tolerance = 1e-8,
      info = subtitle)

    shown_cutoff <- as.numeric(sub(".*P\\(X < ([0-9.eE+-]+)\\).*", "\\1",
      subtitle))
    testthat::expect_true(is.finite(shown_cutoff), info = subtitle)
    # the printed cutoff must describe the printed probability
    tail_prob <- switch(case$file,
      "logic_norm.R" = stats::pnorm(shown_cutoff),
      "logic_t.R" = stats::pt(shown_cutoff, 1),
      "logic_chisq.R" = stats::pchisq(shown_cutoff, 4),
      "logic_f.R" = stats::pf(shown_cutoff, 4, 5))
    testthat::expect_equal(tail_prob, shown_prob, tolerance = 1e-3,
      info = subtitle)
  }
})

invisible(grDevices::dev.off())
