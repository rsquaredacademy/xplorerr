# Every statistical procedure in the inference app is a call to the inferr
# 0.3.3 export listed against it in the audit's "Copied versus called" table.
# The logic files keep the selected columns as character strings, while the
# exports read their column arguments with substitute(); the selection is
# therefore turned back into a bare symbol (or symbols) before the call.
# Results are printed with inferr's own print methods so that the statistic,
# degrees of freedom and p-value shown are the package's values.

xpl_show <- function(x) {
  cat(capture.output(print(x)), sep = "\n")
  invisible(x)
}

# Input checks. The numeric inputs carry min/max, but a typed value bypasses
# them, and the inferr exports then print Inf/NaN instead of refusing the
# value (inferr#99). These are used inside shiny::validate(shiny::need(...)).
xpl_is_number <- function(x) {
  is.numeric(x) && length(x) == 1L && !is.na(x)
}

xpl_is_whole <- function(x, min) {
  xpl_is_number(x) && x >= min && x == floor(x)
}

xpl_is_inside <- function(x, lower, upper) {
  xpl_is_number(x) && x > lower && x < upper
}

# one sample t test
xpl_os_t_test <- function(data, x, mu = 0, alpha = 0.05,
                          alternative = c("both", "less", "greater", "all"), ...) {

  result <- rlang::inject(
    inferr::ifr_os_t_test(
      data, !!rlang::sym(x),
      mu          = mu,
      alpha       = alpha,
      alternative = alternative,
      ...
    )
  )

  xpl_show(result)
}

# one way anova
xpl_oneway_anova <- function(data, x, y, ...) {

  result <- rlang::inject(
    inferr::ifr_oneway_anova(data, !!rlang::sym(x), !!rlang::sym(y), ...)
  )

  xpl_show(result)
}

# chi square association test
xpl_chisq_assoc_test <- function(data, x, y) {

  result <- rlang::inject(
    inferr::ifr_chisq_assoc_test(data, !!rlang::sym(x), !!rlang::sym(y))
  )

  xpl_show(result)
}

# chi square goodness of fit test
xpl_chisq_gof_test <- function(data, x, y, correct = FALSE) {

  result <- rlang::inject(
    inferr::ifr_chisq_gof_test(
      data, !!rlang::sym(x), y,
      correct = correct
    )
  )

  xpl_show(result)
}

# cochran's q test
xpl_cochran_qtest <- function(data, vars) {

  result <- rlang::inject(
    inferr::ifr_cochran_qtest(data, !!!rlang::syms(vars))
  )

  xpl_show(result)
}

# independent sample t test
xpl_ts_ind_ttest <- function(data, x, y, confint = 0.95,
                             alternative = c("both", "less", "greater", "all"), ...) {

  result <- rlang::inject(
    inferr::ifr_ts_ind_ttest(
      data, !!rlang::sym(x), !!rlang::sym(y),
      confint     = confint,
      alternative = alternative,
      ...
    )
  )

  xpl_show(result)
}

# levene test
xpl_levene_test <- function(data, variables = NULL, group_var = "NULL",
                            trim_mean = 0.1) {

  result <- if (is.null(group_var) || identical(group_var, "NULL")) {
    rlang::inject(
      inferr::ifr_levene_test(
        data, !!!rlang::syms(variables),
        trim_mean = trim_mean
      )
    )
  } else {
    rlang::inject(
      inferr::ifr_levene_test(
        data, !!rlang::sym(variables),
        group_var = !!rlang::sym(group_var),
        trim_mean = trim_mean
      )
    )
  }

  xpl_show(result)
}

# mcnemar test
xpl_mcnemar_test <- function(data, x = NULL, y = NULL) {

  result <- if (is.matrix(data) || is.table(data)) {
    inferr::ifr_mcnemar_test(data)
  } else {
    rlang::inject(
      inferr::ifr_mcnemar_test(data, !!rlang::sym(x), !!rlang::sym(y))
    )
  }

  xpl_show(result)
}

# one sample proportion test
xpl_os_prop_test <- function(data, variable = NULL, prob = 0.5, phat = 0.5,
                             alternative = c("both", "less", "greater", "all")) {

  result <- if (is.numeric(data)) {
    inferr::ifr_os_prop_test(
      data,
      prob        = prob,
      phat        = phat,
      alternative = alternative
    )
  } else {
    rlang::inject(
      inferr::ifr_os_prop_test(
        data, !!rlang::sym(variable),
        prob        = prob,
        alternative = alternative
      )
    )
  }

  xpl_show(result)
}

# one sample variance test
xpl_os_var_test <- function(data, x, sd, confint = 0.95,
                            alternative = c("both", "less", "greater", "all"), ...) {

  result <- rlang::inject(
    inferr::ifr_os_var_test(
      data, !!rlang::sym(x),
      sd          = sd,
      confint     = confint,
      alternative = alternative,
      ...
    )
  )

  xpl_show(result)
}

# paired t test
xpl_ts_paired_ttest <- function(data, x, y, confint = 0.95,
                                alternative = c("both", "less", "greater", "all")) {

  result <- rlang::inject(
    inferr::ifr_ts_paired_ttest(
      data, !!rlang::sym(x), !!rlang::sym(y),
      confint     = confint,
      alternative = alternative
    )
  )

  xpl_show(result)
}

# runs test
xpl_runs_test <- function(data, x, drop = FALSE, split = FALSE, mean = FALSE,
                          threshold = NA) {

  result <- rlang::inject(
    inferr::ifr_runs_test(
      data, !!rlang::sym(x),
      drop      = drop,
      split     = split,
      mean      = mean,
      threshold = threshold
    )
  )

  xpl_show(result)
}

# two sample proportion test
xpl_ts_prop_test <- function(data, var1, var2,
                             alternative = c("both", "less", "greater", "all"), ...) {

  result <- rlang::inject(
    inferr::ifr_ts_prop_test(
      data, !!rlang::sym(var1), !!rlang::sym(var2),
      alternative = alternative,
      ...
    )
  )

  xpl_show(result)
}

xpl_ts_prop_grp <- function(data, var, group,
                            alternative = c("both", "less", "greater", "all")) {

  result <- rlang::inject(
    inferr::ifr_ts_prop_group(
      data, !!rlang::sym(var), !!rlang::sym(group),
      alternative = alternative
    )
  )

  xpl_show(result)
}

xpl_ts_prop_calc <- function(n1, n2, p1, p2,
                             alternative = c("both", "less", "greater", "all"), ...) {

  result <- inferr::ifr_ts_prop_calc(
    n1, n2, p1, p2,
    alternative = alternative,
    ...
  )

  xpl_show(result)
}

# two sample variance test
xpl_ts_var_test <- function(data, variables = NULL, group_var = "NULL",
                            alternative = c("less", "greater", "all")) {

  result <- if (is.null(group_var) || identical(group_var, "NULL")) {
    rlang::inject(
      inferr::ifr_ts_var_test(
        data, !!!rlang::syms(variables),
        alternative = alternative
      )
    )
  } else {
    rlang::inject(
      inferr::ifr_ts_var_test(
        data, !!rlang::sym(variables),
        group_var   = !!rlang::sym(group_var),
        alternative = alternative
      )
    )
  }

  xpl_show(result)

  # the export computes the folded two-sided F p but its print method shows
  # only the two one-sided tails; show it as well (aud1 M1)
  if (identical(alternative[1], "all")) {
    cat(sprintf("\n    Two-sided test       Ha: ratio != 1\n  Pr(|F| > f) = %.4f\n",
      result$two_tail))
  }

  invisible(result)
}

# binomial test
xpl_binom_calc <- function(n, success, prob = 0.5, ...) {

  result <- inferr::ifr_binom_calc(n, success, prob = prob, ...)

  xpl_show(result)
}

xpl_binom_test <- function(data, variable, prob = 0.5) {

  result <- rlang::inject(
    inferr::ifr_binom_test(data, !!rlang::sym(variable), prob = prob)
  )

  xpl_show(result)
}
