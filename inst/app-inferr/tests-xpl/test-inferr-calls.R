# Tests for inst/app-inferr (inference app) -----------------------------------
#
# Every procedure in xpl-helpers.R must be the inferr 0.3.3 export named in
# the audit's "Copied versus called" table, and the text the app shows must be
# that export's result. Values are additionally checked against base R/stats
# wherever stats provides the same test. The one-sample t case is the first
# audit's A1-4 / H1 case (hsb read, mu = 50) and mtcars mpg, mu = 20.
#
# Run from the package root:
#   testthat::test_file("inst/app-inferr/tests-xpl/test-inferr-calls.R")

library(testthat)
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

helpers <- new.env(parent = globalenv())
sys.source(file.path(app_dir, "xpl-helpers.R"), helpers)

# run a wrapper and keep both the displayed text and the returned result
xpl <- function(name, ...) {
  text <- NULL
  result <- NULL
  text <- capture.output(result <- do.call(get(name, helpers), list(...)))
  list(text = text, result = result)
}

shown <- function(expr) capture.output(print(expr))

d <- data.frame(
  val = c(1, 2, 3, 4, 6, 8),
  v2  = c(2, 1, 5, 4, 7, 9),
  grp = factor(rep(c("a", "b"), each = 3))
)

test_that("one sample t shows inferr's p for every alternative and both signs", {

  cases <- list(
    list(data = hsb,   var = "read", mu = 50),
    list(data = hsb,   var = "read", mu = 55),
    list(data = mtcars, var = "mpg", mu = 20)
  )

  for (case in cases) {
    for (alt in c("both", "less", "greater", "all")) {

      x <- xpl("xpl_os_t_test", case$data, case$var, case$mu, 0.05, alt)

      # displayed text is exactly inferr's own result
      ref <- rlang::inject(
        ifr_os_t_test(case$data, !!rlang::sym(case$var),
          mu = case$mu, alternative = alt)
      )
      expect_identical(x$text, shown(ref))

      # and the three tails agree with stats::t.test()
      obs <- case$data[[case$var]]
      expect_equal(x$result$p,   t.test(obs, mu = case$mu)$p.value,         tolerance = 1e-9)
      expect_equal(x$result$p_l, t.test(obs, mu = case$mu,
        alternative = "less")$p.value,                                      tolerance = 1e-9)
      expect_equal(x$result$p_u, t.test(obs, mu = case$mu,
        alternative = "greater")$p.value,                                   tolerance = 1e-9)
      expect_equal(x$result$df, length(obs) - 1)
      expect_equal(x$result$test_stat, round(t.test(obs, mu = case$mu)$statistic, 3),
        ignore_attr = TRUE)
    }
  }

  # the two audit cases, at the precision the app prints
  both <- xpl("xpl_os_t_test", hsb, "read", 50, 0.05, "both")
  expect_true(any(grepl("0.00239", both$text)))
  greater <- xpl("xpl_os_t_test", hsb, "read", 50, 0.05, "greater")
  expect_true(any(grepl("0.0012", greater$text)))
  expect_false(identical(both$text, greater$text))

  mpg_both <- xpl("xpl_os_t_test", mtcars, "mpg", 20, 0.05, "both")
  expect_true(any(grepl("0.93276", mpg_both$text)))

  # negative t: greater tail is the large probability
  neg <- xpl("xpl_os_t_test", hsb, "read", 55, 0.05, "greater")
  expect_equal(neg$result$p_u, t.test(hsb$read, mu = 55,
    alternative = "greater")$p.value, tolerance = 1e-9)
  expect_true(neg$result$p_u > 0.99)

  # H19: unit invariance and H8/M4: NA and constant data
  small <- xpl("xpl_os_t_test", data.frame(v = c(1, 2, 4, 8) * 1e-9), "v", 0, 0.05, "both")
  expect_equal(small$result$p, t.test(c(1, 2, 4, 8) * 1e-9)$p.value, tolerance = 1e-9)

  z <- data.frame(v = c(1, 2, 4, 8, NA))
  na <- xpl("xpl_os_t_test", z, "v", 0, 0.05, "both")
  expect_equal(na$result$p, t.test(c(1, 2, 4, 8))$p.value, tolerance = 1e-9)

  expect_error(xpl("xpl_os_t_test", data.frame(v = rep(1, 4)), "v", 0), "constant")
})

test_that("one way anova shows inferr's F and p on ordinary and awkward data", {

  x <- xpl("xpl_oneway_anova", hsb, "read", "prog")
  ref <- rlang::inject(ifr_oneway_anova(hsb, read, prog))
  expect_identical(x$text, shown(ref))

  fit <- anova(lm(read ~ factor(prog), data = hsb))
  expect_equal(x$result$fstat, round(fit$`F value`[1], 3))
  expect_equal(x$result$pval, fit$`Pr(>F)`[1], tolerance = 1e-12)

  # H14: p is not rounded to zero on strong separation
  strong <- data.frame(
    val = c(1, 2, 3, 4, 5, 6, 100, 200, 300, 400, 500, 600),
    grp = factor(rep(c("a", "b"), each = 6))
  )
  s <- xpl("xpl_oneway_anova", strong, "val", "grp")
  fit_s <- anova(lm(val ~ grp, data = strong))
  expect_equal(s$result$pval, fit_s$`Pr(>F)`[1], tolerance = 1e-12)
  expect_gt(s$result$pval, 0)
  expect_lt(s$result$pval, 0.01)

  # H14: small units and a singleton group
  small <- data.frame(
    val = c(1, 2, 3, 5, 6, 7) * 0.001,
    grp = factor(rep(c("a", "b"), each = 3))
  )
  sm <- xpl("xpl_oneway_anova", small, "val", "grp")
  fit_sm <- anova(lm(val ~ grp, data = small))
  expect_equal(sm$result$fstat, round(fit_sm$`F value`[1], 3))
  expect_equal(sm$result$pval, fit_sm$`Pr(>F)`[1], tolerance = 1e-12)

  one <- data.frame(val = c(1, 2, 4, 10), grp = factor(c("a", "a", "a", "b")))
  o <- xpl("xpl_oneway_anova", one, "val", "grp")
  fit_o <- anova(lm(val ~ grp, data = one))
  expect_equal(o$result$fstat, round(fit_o$`F value`[1], 3))
  expect_equal(o$result$pval, fit_o$`Pr(>F)`[1], tolerance = 1e-12)

  # H15: text-labelled factor groups and H16: columns named x / y
  text_grp <- data.frame(val = c(1, 2, 3, 5, 6, 7), grp = factor(rep(c("a", "b"), each = 3)))
  tg <- xpl("xpl_oneway_anova", text_grp, "val", "grp")
  expect_equal(tg$result$pval, anova(lm(val ~ grp, data = text_grp))$`Pr(>F)`[1],
    tolerance = 1e-12)

  xy <- text_grp
  names(xy) <- c("x", "y")
  xy_res <- xpl("xpl_oneway_anova", xy, "x", "y")
  expect_equal(xy_res$result$pval, tg$result$pval)

  # H8: NA rows are dropped
  na_data <- text_grp
  na_data$val[1] <- NA
  na_res <- xpl("xpl_oneway_anova", na_data, "val", "grp")
  expect_equal(na_res$result$obs, 5)
  expect_equal(na_res$result$pval,
    anova(lm(val ~ grp, data = na_data))$`Pr(>F)`[1], tolerance = 1e-12)
})

test_that("chi square association matches stats and keeps the effect sizes", {

  x <- xpl("xpl_chisq_assoc_test", hsb, "female", "ses")
  ref <- rlang::inject(ifr_chisq_assoc_test(hsb, female, ses))
  expect_identical(x$text, shown(ref))

  tab <- table(hsb$female, hsb$ses)
  expect_equal(x$result$chisquare, round(chisq.test(tab, correct = FALSE)$statistic, 4),
    ignore_attr = TRUE)
  expect_equal(x$result$pval_chisquare,
    round(chisq.test(tab, correct = FALSE)$p.value, 4), ignore_attr = TRUE)
  expect_equal(x$result$df, (nrow(tab) - 1) * (ncol(tab) - 1))
  expect_true(is.na(x$result$phi_coefficient)) # M2: phi is 2x2 only

  # 2 x 2: Yates correction is clipped, no invented departure
  z <- data.frame(
    a = factor(rep(c("0", "1"), each = 10)),
    b = factor(rep(rep(c("0", "1"), each = 5), 2))
  )
  y <- xpl("xpl_chisq_assoc_test", z, "a", "b")
  expect_equal(y$result$chisquare, 0)
  expect_equal(y$result$pval_chisquare, 1)
  expect_equal(y$result$chisquare_adjusted, 0)
  expect_equal(y$result$pval_chisquare_adjusted, 1)

  # H10: empty cell gives a finite likelihood ratio
  empty <- data.frame(
    a = factor(c(rep(0, 10), rep(1, 10))),
    b = factor(rep(0:1, each = 10))
  )
  em <- xpl("xpl_chisq_assoc_test", empty, "a", "b")
  m <- table(empty$a, empty$b)
  expected <- outer(rowSums(m), colSums(m)) / sum(m)
  lr <- 2 * sum(ifelse(m > 0, m * log(m / expected), 0))
  expect_true(is.finite(em$result$chisquare_lr))
  expect_equal(em$result$chisquare_lr, round(lr, 4), ignore_attr = TRUE)
  expect_equal(em$result$pval_chisquare_lr,
    round(pchisq(lr, (nrow(m) - 1) * (ncol(m) - 1), lower.tail = FALSE), 4),
    ignore_attr = TRUE)
})

test_that("chi square goodness of fit honours the correction flag", {

  z <- data.frame(v = factor(rep(c("a", "b"), each = 10)))

  # H9: binary data without correction
  off <- xpl("xpl_chisq_gof_test", z, "v", c(10, 10), FALSE)
  chisq <- chisq.test(c(10, 10), p = c(.5, .5))
  expect_equal(off$result$pvalue, round(chisq$p.value, 4))
  expect_equal(off$result$chisquare, 0)

  # corrected: clipped residual formula
  on <- xpl("xpl_chisq_gof_test", z, "v", c(10, 10), TRUE)
  expect_equal(on$result$chisquare, 0)
  expect_equal(on$result$pvalue, 1)
  expect_equal(as.numeric(on$result$std_residuals), c(0, 0))

  # H7: NA is not counted as a level
  na_z <- data.frame(v = factor(c("a", "b", "b", NA)))
  na <- xpl("xpl_chisq_gof_test", na_z, "v", c(.5, .5), FALSE)
  expect_equal(na$result$sample_size, 3)

  ref <- rlang::inject(ifr_chisq_gof_test(hsb, race, c(20, 20, 20, 140)))
  expect_identical(xpl("xpl_chisq_gof_test", hsb, "race", c(20, 20, 20, 140), FALSE)$text,
    shown(ref))
})

test_that("cochran's Q handles factor, 0/1 and logical codings", {

  x <- xpl("xpl_cochran_qtest", exam, c("exam1", "exam2", "exam3"))
  ref <- rlang::inject(ifr_cochran_qtest(exam, exam1, exam2, exam3))
  expect_identical(x$text, shown(ref))
  expect_equal(x$result$q, 4.75)
  expect_equal(x$result$pvalue, 0.093)

  # H20: numeric 0/1 coding
  z <- data.frame(a = c(0, 0, 0, 0), b = c(0, 1, 1, 1), c = c(0, 1, 1, 1))
  q <- xpl("xpl_cochran_qtest", z, names(z))
  m <- as.matrix(z)
  k <- ncol(z)
  expect_equal(q$result$q, (k - 1) * (k * sum(colSums(m)^2) - sum(m)^2) /
    (k * sum(m) - sum(rowSums(m)^2)))
  expect_equal(q$result$pvalue, round(pchisq(q$result$q, k - 1, lower.tail = FALSE), 4))

  # J8: NA rows are dropped; factors map by declared level
  zf <- data.frame(
    a = factor(c("n", "y", "y", NA)),
    b = factor(c("n", "n", "y", "y")),
    c = factor(c("n", "y", "y", "y"))
  )
  f <- xpl("xpl_cochran_qtest", zf, names(zf))
  expect_equal(f$result$n, 3)
  expect_true(f$result$q >= 0)
})

test_that("independent t shows pooled and Welch results from inferr", {

  for (alt in c("both", "less", "greater", "all")) {
    x <- xpl("xpl_ts_ind_ttest", d, "grp", "val", 0.95, alt)
    ref <- rlang::inject(ifr_ts_ind_ttest(d, grp, val, alternative = alt))
    expect_identical(x$text, shown(ref))

    pooled <- t.test(val ~ grp, data = d, var.equal = TRUE)
    welch  <- t.test(val ~ grp, data = d, var.equal = FALSE)

    expect_equal(x$result$t_pooled, round(pooled$statistic, 4), ignore_attr = TRUE)
    expect_equal(x$result$df_pooled, pooled$parameter, ignore_attr = TRUE)
    expect_equal(x$result$sig_pooled, round(pooled$p.value, 4), ignore_attr = TRUE)
    expect_equal(x$result$t_satterthwaite, round(welch$statistic, 4), ignore_attr = TRUE)

    # H5: inferr 0.3.3 prints the rounded Welch DF but computes the p-value
    # from the unrounded DF, which is what stats reports
    expect_equal(x$result$df_satterthwaite, round(welch$parameter), ignore_attr = TRUE)
    expect_equal(x$result$sig, round(welch$p.value, 4), ignore_attr = TRUE)
    expect_equal(x$result$sig_l,
      round(t.test(val ~ grp, data = d, var.equal = FALSE,
        alternative = "less")$p.value, 4), ignore_attr = TRUE)
    expect_equal(x$result$sig_u,
      round(t.test(val ~ grp, data = d, var.equal = FALSE,
        alternative = "greater")$p.value, 4), ignore_attr = TRUE)

    # H4: pooled difference SD and interval
    expect_equal(x$result$sd_dif,
      round(sqrt(((3 - 1) * var(d$val[d$grp == "a"]) +
        (3 - 1) * var(d$val[d$grp == "b"])) / 4), 3))
    expect_equal(x$result$conf_diff, round(pooled$conf.int, 5), ignore_attr = TRUE)
    expect_equal(x$result$conf_diff_satterthwaite, round(welch$conf.int, 5),
      ignore_attr = TRUE)
  }

  # both signs: the reversed group order gives the positive t. The factor
  # levels are declared in the data's group order because inferr orders its
  # rows by appearance while stats::t.test() uses the factor levels; with
  # matching orders the two agree on which tail is which.
  rev_d <- data.frame(val = d$val,
    grp = factor(rep(c("b", "a"), each = 3), levels = c("b", "a")))
  for (alt in c("both", "less", "greater")) {
    r <- xpl("xpl_ts_ind_ttest", rev_d, "grp", "val", 0.95, alt)
    welch <- t.test(val ~ grp, data = rev_d, var.equal = FALSE)
    expect_identical(r$text, shown(rlang::inject(
      ifr_ts_ind_ttest(rev_d, grp, val, alternative = alt)
    )))
    expect_equal(r$result$t_satterthwaite, round(welch$statistic, 4),
      ignore_attr = TRUE)
    expect_equal(r$result$sig, round(welch$p.value, 4), ignore_attr = TRUE)
    expect_equal(r$result$sig_l,
      round(t.test(val ~ grp, data = rev_d, var.equal = FALSE,
        alternative = "less")$p.value, 4), ignore_attr = TRUE)
    expect_equal(r$result$sig_u,
      round(t.test(val ~ grp, data = rev_d, var.equal = FALSE,
        alternative = "greater")$p.value, 4), ignore_attr = TRUE)
  }

  # H19: group statistics are not rounded before the test
  female <- hsb[hsb$female == 1, ]
  x <- xpl("xpl_ts_ind_ttest", hsb, "female", "read")
  expect_equal(x$result$t_pooled,
    round(t.test(read ~ female, data = hsb, var.equal = TRUE)$statistic, 4),
    ignore_attr = TRUE)

  # M5: unused grouping level after filtering
  z <- d
  z$grp <- factor(z$grp, levels = c("a", "b", "unused"))
  m <- xpl("xpl_ts_ind_ttest", z, "grp", "val")
  expect_equal(m$result$sig_pooled,
    round(t.test(val ~ grp, data = z, var.equal = TRUE)$p.value, 4), ignore_attr = TRUE)

  # H8: NA rows are dropped pairwise
  na_d <- d
  na_d$val[1] <- NA
  n <- xpl("xpl_ts_ind_ttest", na_d, "grp", "val")
  expect_equal(n$result$sig,
    round(t.test(val ~ grp, data = na_d, var.equal = FALSE)$p.value, 4),
    ignore_attr = TRUE)

  # H16: an outcome column named y
  xy <- data.frame(grp = d$grp, y = d$val)
  y_res <- xpl("xpl_ts_ind_ttest", xy, "grp", "y")
  expect_equal(y_res$result$t_pooled,
    round(t.test(val ~ grp, data = d, var.equal = TRUE)$statistic, 4),
    ignore_attr = TRUE)
})

test_that("levene test reports the three centres with retained data", {

  z <- mtcars
  z$cyl <- factor(z$cyl)

  x <- xpl("xpl_levene_test", z[, c("mpg", "cyl")], "mpg", group_var = "cyl")
  ref <- rlang::inject(ifr_levene_test(z[, c("mpg", "cyl")], mpg, group_var = cyl))
  expect_identical(x$text, shown(ref))

  zm <- abs(z$mpg - ave(z$mpg, z$cyl, FUN = mean))
  zd <- abs(z$mpg - ave(z$mpg, z$cyl, FUN = median))
  expect_equal(x$result$lev, round(anova(lm(zm ~ z$cyl))$`F value`[1], 4))
  expect_equal(x$result$bf, round(anova(lm(zd ~ z$cyl))$`F value`[1], 4))
  expect_equal(x$result$p_lev, round(anova(lm(zm ~ z$cyl))$`Pr(>F)`[1], 4))
  expect_equal(x$result$n_df, 2)
  expect_equal(x$result$d_df, 29)

  # two variables: columns are stacked, one factor per column
  v <- xpl("xpl_levene_test", hsb[, c("read", "write")], variables = c("read", "write"))
  expect_equal(v$result$n, 400)
  expect_equal(v$result$n_df, 1)
  expect_equal(v$result$d_df, 398)

  # H13: NA rows are not retained in N / DF
  na_z <- z
  na_z$mpg[1:2] <- NA
  na_z$cyl[3] <- NA
  n <- xpl("xpl_levene_test", na_z[, c("mpg", "cyl")], "mpg", group_var = "cyl")
  expect_equal(n$result$n, 29)
  expect_equal(n$result$d_df, 26)
})

test_that("mcnemar exact p is bounded and the matrix shape is checked", {

  m <- matrix(c(10, 2, 2, 10), 2)
  x <- xpl("xpl_mcnemar_test", m)
  ref <- ifr_mcnemar_test(m)
  expect_identical(x$text, shown(ref))
  expect_equal(x$result$exactp, 1)
  expect_equal(x$result$statistic, 0)
  expect_equal(x$result$pvalue, 1)

  # H11: exact p never exceeds one, and no discordance is handled
  mm <- matrix(c(8, 1, 3, 8), 2)
  y <- xpl("xpl_mcnemar_test", mm)
  expect_lte(y$result$exactp, 1)
  expect_equal(y$result$exactp, round(binom.test(c(mm[2], mm[3]))$p.value, 4),
    ignore_attr = TRUE)

  dg <- diag(10, 2)
  dg_res <- xpl("xpl_mcnemar_test", dg)
  expect_equal(dg_res$result$exactp, 1)
  expect_equal(dg_res$result$statistic, 0)

  # H18: a non 2 x 2 table is rejected through the data-frame path
  bad <- data.frame(a = factor(rep(c("a", "b", "c"), each = 4)),
                    b = factor(rep(c("a", "b"), 6)))
  expect_error(xpl("xpl_mcnemar_test", bad, "a", "b"), "two levels")
})

test_that("one proportion uses the selected alternative", {

  for (alt in c("both", "less", "greater", "all")) {
    x <- xpl("xpl_os_prop_test", hsb, variable = "female", prob = .5, alternative = alt)
    ref <- rlang::inject(ifr_os_prop_test(hsb, female, prob = .5, alternative = alt))
    expect_identical(x$text, shown(ref))

    phat <- mean(hsb$female == 1)
    z <- (phat - .5) / sqrt(.5 * .5 / length(hsb$female))
    expect_equal(x$result$z, round(z, 4))
    if (alt == "both") {
      expect_equal(unname(x$result$sig[1]), round(2 * pnorm(abs(z), lower.tail = FALSE), 4))
    } else if (alt == "less") {
      expect_equal(unname(x$result$sig), round(pnorm(z), 4))
    } else if (alt == "greater") {
      expect_equal(unname(x$result$sig), round(pnorm(z, lower.tail = FALSE), 4))
    } else {
      expect_equal(unname(x$result$sig),
        c(round(2 * pnorm(abs(z), lower.tail = FALSE), 4),
          round(pnorm(z), 4), round(pnorm(z, lower.tail = FALSE), 4)))
    }
  }

  # H2: the data path no longer ignores the alternative
  greater <- xpl("xpl_os_prop_test", hsb, variable = "female", prob = .5, alternative = "greater")
  expect_equal(unname(greater$result$sig), round(1 - pnorm(1.2728), 4), tolerance = 2e-5)

  # calculator path
  calc <- xpl("xpl_os_prop_test", 100, prob = .5, phat = .6, alternative = "both")
  expect_equal(calc$result$z, 2)
  expect_equal(unname(calc$result$sig), 0.0455)

  # H7 / H18: NA is dropped, non-binary is rejected
  z <- data.frame(out = factor(c("no", "yes", "yes", NA)))
  na <- xpl("xpl_os_prop_test", z, variable = "out")
  expect_equal(na$result$n, 3)
  expect_equal(na$result$phat, .6667)
  expect_error(xpl("xpl_os_prop_test", hsb, variable = "race"), "binary")

  # M4: an undefined null probability is rejected
  expect_error(xpl("xpl_os_prop_test", 100, prob = 0, phat = .5), "between 0 and 1")
})

test_that("one variance shows the repaired SD interval", {

  x <- xpl("xpl_os_var_test", mtcars, "mpg", 5, .95, "both")
  ref <- rlang::inject(ifr_os_var_test(mtcars, mpg, 5, alternative = "both"))
  expect_identical(x$text, shown(ref))

  n <- length(mtcars$mpg)
  ci <- sqrt((n - 1) * var(mtcars$mpg) / qchisq(c(.975, .025), n - 1))
  expect_equal(x$result$c_lwr, round(ci[1], 4))
  expect_equal(x$result$c_upr, round(ci[2], 4))
  expect_equal(x$result$chi, round((n - 1) * (sd(mtcars$mpg) / 5)^2, 4))

  for (alt in c("less", "greater", "all")) {
    y <- xpl("xpl_os_var_test", mtcars, "mpg", 5, .95, alt)
    expect_identical(y$text, shown(rlang::inject(
      ifr_os_var_test(mtcars, mpg, 5, alternative = alt)
    )))
  }

  # H8
  z <- mtcars
  z$mpg[1] <- NA
  na <- xpl("xpl_os_var_test", z, "mpg", 5)
  expect_equal(na$result$n, 31)
})

test_that("paired t uses raw t and the corrected correlation p", {

  for (alt in c("both", "less", "greater", "all")) {
    x <- xpl("xpl_ts_paired_ttest", d, "val", "v2", .95, alt)
    ref <- rlang::inject(ifr_ts_paired_ttest(d, val, v2, alternative = alt))
    expect_identical(x$text, shown(ref))

    fit <- t.test(d$val, d$v2, paired = TRUE)
    expect_equal(x$result$tstat, round(fit$statistic, 4), ignore_attr = TRUE)
    expect_equal(x$result$df, fit$parameter, ignore_attr = TRUE)
    expect_equal(x$result$p_two_tail, fit$p.value, tolerance = 1e-9)
    expect_equal(x$result$conf_int_diff, fit$conf.int, tolerance = 1e-9,
      ignore_attr = TRUE)
  }

  # H12: negative correlation, p from the upper tail on the raw r
  z <- data.frame(aa = 1:5, bb = c(5, 4, 2, 3, 1))
  neg <- xpl("xpl_ts_paired_ttest", z, "aa", "bb")
  expect_equal(neg$result$corsig, round(cor.test(z$aa, z$bb)$p.value, 4))
  expect_lte(neg$result$corsig, 1)

  # H8: incomplete pairs are dropped
  na_d <- d
  na_d$v2[1] <- NA
  na <- xpl("xpl_ts_paired_ttest", na_d, "val", "v2")
  expect_equal(na$result$Obs, 5)
})

test_that("runs test shows retained N and the normal upper tail", {

  x <- xpl("xpl_runs_test", hsb, "read", FALSE, FALSE, FALSE, NA)
  ref <- rlang::inject(ifr_runs_test(hsb, read))
  expect_identical(x$text, shown(ref))

  # H17: N after dropping ties to the threshold
  drop <- xpl("xpl_runs_test", hsb, "read", TRUE, FALSE, FALSE, NA)
  expect_equal(drop$result$n, sum(hsb$read != median(hsb$read)))
  expect_equal(drop$result$n, 182)

  # H17: tiny tail is representable
  z <- data.frame(v = c(rep(-1, 100), rep(1, 100)))
  tiny <- xpl("xpl_runs_test", z, "v", FALSE, FALSE, FALSE, 0)
  expect_equal(tiny$result$p, 2 * pnorm(14.0360250783475, lower.tail = FALSE),
    tolerance = 1e-6)

  # every UI control combination runs
  for (dr in c(FALSE, TRUE)) {
    for (sp in c(FALSE, TRUE)) {
      for (mn in c(FALSE, TRUE)) {
        if (dr && mn) next
        r <- xpl("xpl_runs_test", hsb, "read", dr, sp, mn, NA)
        expect_equal(r$result$n, if (dr) 182 else 200)
        expect_true(is.finite(r$result$z))
      }
    }
  }

  # H8: NA values are dropped
  na_runs <- xpl("xpl_runs_test", data.frame(v = c(1, 2, NA, 4)), "v")
  expect_equal(na_runs$result$n, 3)
})

test_that("two proportion tests label the two-sided tail and use raw z", {

  for (alt in c("both", "less", "greater", "all")) {
    x <- xpl("xpl_ts_prop_test", hsb[, c("female", "schtyp")], "female", "schtyp", alt)
    ref <- rlang::inject(ifr_ts_prop_test(hsb[, c("female", "schtyp")],
      female, schtyp, alternative = alt))
    expect_identical(x$text, shown(ref))
  }

  # calculator: M3 boundary case must not double-round
  calc <- xpl("xpl_ts_prop_calc", 25, 30, .2, .1, "greater")
  phat <- (25 * .2 + 30 * .1) / 55
  z <- (.2 - .1) / sqrt(phat * (1 - phat) * (1 / 25 + 1 / 30))
  expect_equal(calc$result$z, round(z, 3))
  expect_equal(unname(calc$result$sig), round(pnorm(z, lower.tail = FALSE), 3))
  expect_equal(unname(calc$result$sig), 0.147)

  # grouped: M5 homogeneous factor outcome and unused levels
  g <- data.frame(out = factor(c("no", "no", "yes", "yes")),
                  grp = factor(c("a", "a", "b", "b")))
  grp <- xpl("xpl_ts_prop_grp", g, "out", "grp", "both")
  expect_equal(unname(grp$result$sig), 0.046)
  expect_equal(unname(grp$result$sig), round(2 * pnorm(-2, lower.tail = TRUE), 3))

  # H7: NA rows are dropped independently for the two variables
  z <- data.frame(a = factor(c("no", "yes", "yes", NA)),
                  b = factor(c("no", "no", NA, "yes")))
  na <- xpl("xpl_ts_prop_test", z, "a", "b")
  expect_equal(na$result$n1, 3)
  expect_equal(na$result$n2, 3)
})

test_that("two variance tests work through both tabs", {

  for (alt in c("less", "greater", "all")) {
    x <- xpl("xpl_ts_var_test", hsb[, c("read", "write")],
      variables = c("read", "write"), alternative = alt)
    ref <- rlang::inject(ifr_ts_var_test(hsb[, c("read", "write")],
      read, write, alternative = alt))
    expect_identical(x$text, shown(ref))
    expect_equal(x$result$f, round(var(hsb$read) / var(hsb$write), 4))
  }

  fit <- var.test(hsb$read, hsb$write)
  x <- xpl("xpl_ts_var_test", hsb[, c("read", "write")],
    variables = c("read", "write"), alternative = "all")
  expect_equal(x$result$n1, fit$parameter[1], ignore_attr = TRUE)
  expect_equal(x$result$n2, fit$parameter[2], ignore_attr = TRUE)
  f <- var(hsb$read) / var(hsb$write)
  expect_equal(x$result$lower, round(pf(1.17006355266, 199, 199), 4))
  expect_equal(x$result$upper, round(pf(1.17006355266, 199, 199,
    lower.tail = FALSE), 4))
  expect_equal(x$result$two_tail, 2 * min(x$result$lower, x$result$upper),
    tolerance = 1e-4)

  # grouped tab
  g <- xpl("xpl_ts_var_test", d, variables = "val", group_var = "grp", alternative = "all")
  ref_g <- rlang::inject(ifr_ts_var_test(d, val, group_var = grp, alternative = "all"))
  expect_identical(g$text, shown(ref_g))
  fg <- var(d$val[d$grp == "a"]) / var(d$val[d$grp == "b"])
  expect_equal(g$result$lower, round(pf(fg, 2, 2), 4))
  expect_equal(2 * min(g$result$lower, g$result$upper), round(g$result$two_tail, 4),
    tolerance = 1e-4)

  # H18: extra groups and extra columns are rejected
  many <- data.frame(val = c(1, 2, 3, 4, 6, 8), grp = factor(rep(c("a", "b", "c"), each = 2)))
  expect_error(xpl("xpl_ts_var_test", many, variables = "val", group_var = "grp"),
    "two levels")
  expect_error(xpl("xpl_ts_var_test", mtcars[, c("mpg", "disp", "hp")],
    variables = c("mpg", "disp", "hp")), "exactly two")
})

test_that("binomial test shows the two-sided result", {

  x <- xpl("xpl_binom_calc", 32, 8, .5)
  ref <- ifr_binom_calc(32, 8, .5)
  expect_identical(x$text, shown(ref))
  expect_equal(x$result$two_tail, binom.test(8, 32, .5)$p.value, tolerance = 1e-6)

  # M1: the two-sided value is displayed
  expect_true(any(grepl("Two-sided", x$text)))
  expect_true(any(grepl("0.007", x$text)))

  # H7: NA is not an observed failure
  z <- data.frame(out = factor(c(rep("yes", 8), "no", NA), levels = c("no", "yes")))
  d_binom <- xpl("xpl_binom_test", z, "out")
  expect_equal(d_binom$result$n, 9)
  expect_equal(d_binom$result$k, 8)
  expect_equal(d_binom$result$pval_upper, round(pbinom(7, 9, .5, lower.tail = FALSE), 6))

  # M4: fractional counts are rejected
  expect_error(xpl("xpl_binom_calc", 4, 1.5), "integer")
})

test_that("alpha and confidence controls reach the export", {

  for (a in c(0.01, 0.05, 0.10)) {
    x <- xpl("xpl_os_t_test", hsb, "read", 50, a, "both")
    expect_identical(x$text, shown(rlang::inject(
      ifr_os_t_test(hsb, read, mu = 50, alpha = a)
    )))
    expect_equal(x$result$conf, 1 - a)
  }

  for (conf in c(0.90, 0.95, 0.99)) {
    x <- xpl("xpl_ts_ind_ttest", d, "grp", "val", conf, "both")
    expect_identical(x$text, shown(rlang::inject(
      ifr_ts_ind_ttest(d, grp, val, confint = conf)
    )))
    expect_equal(x$result$confint, conf)

    y <- xpl("xpl_ts_paired_ttest", d, "val", "v2", conf, "both")
    expect_identical(y$text, shown(rlang::inject(
      ifr_ts_paired_ttest(d, val, v2, confint = conf)
    )))

    z <- xpl("xpl_os_var_test", mtcars, "mpg", 5, conf, "both")
    expect_identical(z$text, shown(rlang::inject(
      ifr_os_var_test(mtcars, mpg, 5, confint = conf)
    )))
  }
})
