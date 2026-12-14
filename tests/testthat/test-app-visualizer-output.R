# values shown by the visualizer app; these fail on the 0.2.1 candidate
# because the dplyr verbs the helpers used were defunct

visualizer_app <- function() {
  dir <- system.file("app-visualize", package = "xplorerr")
  if (!nzchar(dir)) {
    testthat::skip("app-visualize is not installed")
  }
  dir
}

with_visualizer <- function(code) {
  dir <- visualizer_app()
  old <- setwd(dir)
  on.exit(setwd(old), add = TRUE)
  force(code)
}

# helper files attach their plotting package; silence only the environment's
# "built under a different R version" warning
source_helper <- function(file) {
  suppressWarnings(source(file))
}

test_that("frequency table counts every value once, including bin edges", {
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/freq-cont.R")

    fc <- freq_cont(data.frame(v = 1:10), "v", 3)

    expect_equal(fc$frequency, c(3L, 3L, 4L))
    expect_equal(sum(fc$frequency), 10L)
    expect_equal(fc$cumulative, c(3L, 6L, 10L))
    expect_equal(fc$cum_percent, c(30, 60, 100))

    # the app's sample data, 5 bins: compare with base R
    mt <- descriptr::mtcarz
    fc2 <- freq_cont(mt, "mpg", 5)
    breaks <- fc2$breaks
    expect_equal(sum(fc2$frequency), nrow(mt))
    expect_equal(
      fc2$frequency,
      as.integer(table(cut(mt$mpg, breaks, include.lowest = TRUE)))
    )
  })
})

test_that("highcharter bar and pie show the table counts", {
  skip_if_not_installed("highcharter")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/unibar.R")
    source_helper("helper/highpie.R")

    mt <- descriptr::mtcarz

    h <- highbar(mt, "cyl")
    expect_equal(unlist(h$x$hc_opts$series[[1]]$data, use.names = FALSE),
                 c(11, 7, 14))
    expect_equal(unlist(h$x$hc_opts$xAxis$categories, use.names = FALSE),
                 c("4", "6", "8"))

    p <- highpie(mt, "cyl")
    slices <- p$x$hc_opts$series[[1]]$data
    expect_equal(vapply(slices, `[[`, "", "name"), c("4", "6", "8"))
    expect_equal(vapply(slices, `[[`, 0, "y"), c(11, 7, 14))
  })
})

test_that("two-variable highcharter bar plots the columns, not the rows", {
  skip_if_not_installed("highcharter")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/bibar.R")

    mt <- descriptr::mtcarz
    b <- bibar(mt, "cyl", "am")

    expect_equal(vapply(b$x$hc_opts$series, `[[`, "", "name"), c("0", "1"))
    expect_equal(
      lapply(b$x$hc_opts$series, function(s) unlist(s$data, use.names = FALSE)),
      list(c(3, 4, 12), c(8, 3, 2))
    )
    expect_equal(unlist(b$x$hc_opts$xAxis$categories, use.names = FALSE),
                 c("4", "6", "8"))

    # non-numeric categories stay labels
    d <- data.frame(g = c("x", "x", "y"), h = c("a", "b", "a"))
    b2 <- bibar(d, "g", "h")
    expect_equal(unlist(b2$x$hc_opts$xAxis$categories, use.names = FALSE),
                 c("x", "y"))
  })
})

test_that("highcharter line labels are enabled when asked", {
  skip_if_not_installed("highcharter")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/highline.R")

    l <- highline(descriptr::mtcarz, "mpg", c("disp", "hp"),
                  add_labels = TRUE)

    expect_true(l$x$hc_opts$plotOptions$line$dataLabels$enabled)
  })
})

test_that("highcharter scatter fit line follows the points", {
  skip_if_not_installed("highcharter")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/hscatter.R")

    mt <- descriptr::mtcarz
    s <- hscatter(mt, "mpg", "disp", fit_line = TRUE)

    expect_equal(vapply(s$x$hc_opts$series, `[[`, "", "type"),
                 c("scatter", "line"))

    ord <- order(mt$mpg)
    points <- s$x$hc_opts$series[[1]]$data
    line <- s$x$hc_opts$series[[2]]$data

    expect_equal(vapply(points, `[[`, 0, 1), mt$mpg[ord])
    expect_equal(vapply(points, `[[`, 0, 2), mt$disp[ord])
    expect_equal(vapply(line, `[[`, 0, 1), mt$mpg[ord])

    fit <- stats::lm(disp ~ mpg, data = mt)
    expect_equal(vapply(line, `[[`, 0, 2), unname(stats::fitted(fit)[ord]),
                 tolerance = 1e-6)

    # NA in x is dropped instead of crashing
    mt$mpg[2] <- NA
    expect_silent(hscatter(mt, "mpg", "disp"))
  })
})

test_that("highcharter box plot shows the box statistics and outliers per group", {
  skip_if_not_installed("highcharter")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")

  with_visualizer({
    source_helper("helper/hibox2.R")

    mt <- descriptr::mtcarz
    b <- highbox(mt, "mpg", "cyl")
    series <- b$x$hc_opts$series

    expect_equal(vapply(series, `[[`, "", "type"), c("boxplot", "scatter"))

    groups <- levels(as.factor(mt$cyl))
    boxes <- series[[1]]$data
    expect_equal(vapply(boxes, `[[`, "", "name"), groups)
    expect_equal(vapply(boxes, `[[`, 0, "x"), seq_along(groups) - 1)
    for (i in seq_along(groups)) {
      st <- grDevices::boxplot.stats(mt$mpg[mt$cyl == groups[i]])
      expect_equal(unname(unlist(boxes[[i]][c("low", "q1", "median", "q3", "high")])),
                   st$stats)
    }

    # one point per outlier, at its group's position
    out <- series[[2]]$data
    expected <- unlist(lapply(groups, function(g)
      grDevices::boxplot.stats(mt$mpg[mt$cyl == g])$out))
    expect_equal(vapply(out, `[[`, 0, "y"), expected)
    expect_equal(vapply(out, `[[`, 0, "x"),
                 match(vapply(out, `[[`, "", "name"), groups) - 1)
  })
})

test_that("histogram y limit fits the tallest bar", {
  skip_if_not_installed("descriptr")

  with_visualizer({
    source_helper("helper/histogram.R")

    mpg <- descriptr::mtcarz$mpg

    # count mode: tallest bar is 12, not the sample size
    expect_equal(hist_ylim(mpg, 5, FALSE), 12 * 1.05)

    # probability mode must not clip the bars
    top <- max(hist(mpg, breaks = 12, plot = FALSE)$density)
    expect_equal(hist_ylim(mpg, 12, TRUE), top * 1.05)
    expect_gte(hist_ylim(mpg, 12, TRUE), top)

    # algorithms resolve through hist()
    expect_equal(hist_ylim(mpg, "sturges", FALSE),
                 max(hist(mpg, breaks = "sturges", plot = FALSE)$counts) * 1.05)
  })
})

test_that("the visualizer app renders the histogram limit and the sample tabs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("dplyr")
  skip_if_not_installed("highcharter")
  skip_if_not_installed("plotly")
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("DT")
  skip_if_not_installed("haven")
  skip_if_not_installed("readr")
  skip_if_not_installed("readxl")
  skip_if_not_installed("jsonlite")
  skip_if_not_installed("plotrix")
  skip_if_not_installed("shinyBS")
  skip_if_not_installed("lubridate")
  skip_if_not_installed("scales")
  skip_if_not_installed("stringr")
  skip_if_not_installed("tibble")
  skip_if_not_installed("tidyr")
  skip_if_not_installed("purrr")
  skip_if_not_installed("magrittr")

  shiny::testServer(visualizer_app(), {
    mt <- descriptr::mtcarz
    final_split$train <- mt
    filt_data$p <- mt

    session$setInputs(hist_select = "mpg", nbins = 5, bin_opt = "Bins",
                      hist_frequency = FALSE)
    expect_equal(ymax(), 12 * 1.05)

    # "None" no longer reaches hist(breaks =)
    session$setInputs(bin_opt = "Algorithms", alg_options = "None")
    expect_equal(ymax(), 12 * 1.05)

    session$setInputs(bin_opt = "Algorithms", alg_options = "Scott")
    expect_equal(ymax(),
                 max(hist(mt$mpg, breaks = "scott", plot = FALSE)$counts) * 1.05)

    session$setInputs(bin_opt = "Bins", nbins = 12, hist_frequency = TRUE)
    expect_equal(ymax(),
                 max(hist(mt$mpg, breaks = 12, plot = FALSE)$density) * 1.05)

    # the Filter step
    session$setInputs(dplyr_filter = "mpg", dplyr_filt_op = ">",
                      dplyr_filt_val = "20", submit_dply_filt = 1)
    expect_equal(nrow(filt_data$p), sum(mt$mpg > 20))
    expect_true(all(filt_data$p$mpg > 20))

    # the Transform step: Date conversion and names with spaces
    uploadata$t <- data.frame(d = c("2020-01-01", "2020-02-01"),
                              `my col` = c("1", "2"),
                              check.names = FALSE)
    session$setInputs(
      n_col_1 = "d", new_name_1 = "d",
      data_type_1 = "Date", date_type_1 = "%Y-%m-%d",
      n_col_2 = "my col", new_name_2 = "my col", data_type_2 = "numeric",
      apply_changes = 1
    )
    out <- final()
    expect_s3_class(out$d, "Date")
    expect_equal(as.character(out$d), c("2020-01-01", "2020-02-01"))
    expect_equal(names(out), c("d", "my_col"))
    expect_equal(out$my_col, c(1, 2))
  })
})
