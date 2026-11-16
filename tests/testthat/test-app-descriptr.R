# App tests for inst/app-descriptr.
#
# XPL_APP_DIR_DESCRIPTR points the tests at another copy of the app, e.g. the
# df79783 tree, to show that they fail before the fixes.
# plot-producing outputs must not leave Rplots.pdf behind
grDevices::pdf(NULL)


testthat::test_that("H5: first submit after switching the variable uses the new range", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")
  mt <- descriptr::mtcarz

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, mt)

    # submit qsec first: the slider now belongs to qsec (14.5 - 22.9)
    session$setInputs(var_freq_quant = "qsec", bins = 5, submit_fquant = 1)
    expect_match(output$freq_quant, "Variable: qsec", fixed = TRUE)

    # switch to mpg and submit once: must use the whole mpg range
    session$setInputs(var_freq_quant = "mpg")
    session$setInputs(submit_fquant = 1)

    expect_equal(xpl_lines(output$freq_quant),
      xpl_printed(descriptr::ds_freq_table(mt, mpg, 5)))
  })
})

testthat::test_that("H5: a slider value set for the current variable still filters", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")
  mt <- descriptr::mtcarz
  sub <- mt[mt$mpg >= 15 & mt$mpg <= 25, ]

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, mt)

    session$setInputs(var_freq_quant = "mpg")
    session$setInputs(filter_quant = c(15, 25))
    session$setInputs(bins = 5, submit_fquant = 1)

    expect_equal(xpl_lines(output$freq_quant),
      xpl_printed(descriptr::ds_freq_table(sub, mpg, 5)))
  })
})

testthat::test_that("H6: the filter step filters the data (no filter_())", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")
  mt <- descriptr::mtcarz
  sub <- mt[mt$mpg > 20, ]

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, mt,
      filter = list(col = "mpg", op = ">", value = "20"))

    expect_equal(nrow(final_split$train), nrow(sub))
    expect_equal(final_split$train$mpg, sub$mpg)

    session$setInputs(var_summary = "mpg", submit_summary = 1)
    expect_equal(xpl_lines(output$summary),
      xpl_printed(descriptr::ds_summary_stats(sub, mpg)))
  })
})

testthat::test_that("H7: one numeric column (iris) does not crash the EDA tabs", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, iris,
      vars = "Sepal.Length")

    expect_equal(ncol(final_split$train), 1)

    session$setInputs(var_summary = "Sepal.Length", submit_summary = 1)
    expect_equal(xpl_lines(output$summary),
      xpl_printed(descriptr::ds_summary_stats(iris["Sepal.Length"], Sepal.Length)))

    session$setInputs(var_freq_quant = "Sepal.Length", bins = 5,
      submit_fquant = 1)
    expect_equal(xpl_lines(output$freq_quant),
      xpl_printed(descriptr::ds_freq_table(iris["Sepal.Length"], Sepal.Length, 5)))
  })
})

testthat::test_that("H7: one factor column (iris) does not crash the EDA tabs", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, iris, vars = "Species")

    expect_equal(ncol(final_split$train), 1)

    session$setInputs(var_table = "Species", submit_fqual = 1)
    expect_equal(xpl_lines(output$freq_qual),
      xpl_printed(descriptr::ds_freq_table(iris["Species"], Species)))

    session$setInputs(submit_gsummary = 1)
    expect_equal(xpl_lines(output$mult1),
      "Data must have at least 2 factor variables.")
  })
})

testthat::test_that("descriptr tabs match descriptr on mtcars and iris", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("descriptr")

  app <- xpl_app_dir("descriptr")
  mt <- descriptr::mtcarz

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, mt)

    session$setInputs(var_table = "cyl", submit_fqual = 1)
    expect_equal(xpl_lines(output$freq_qual),
      xpl_printed(descriptr::ds_freq_table(mt, cyl)))

    session$setInputs(var1_cross = "cyl", var2_cross = "vs", submit_cross = 1)
    expect_equal(xpl_lines(output$cross),
      xpl_printed(descriptr::ds_cross_table(mt, cyl, vs)))

    session$setInputs(var_group = "cyl", var_grp_summary = "mpg",
      submit_gsummary = 1)
    expect_equal(xpl_lines(output$group_summary),
      xpl_printed(descriptr::ds_group_summary(mt, cyl, mpg)))
  })

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, iris)

    session$setInputs(var_table = "Species", submit_fqual = 1)
    expect_equal(xpl_lines(output$freq_qual),
      xpl_printed(descriptr::ds_freq_table(iris, Species)))
  })
})

testthat::test_that("M1: the transform offers the real type for ordered/logical columns", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")

  app <- xpl_app_dir("descriptr")
  dm <- ggplot2::diamonds[1:20, ]

  shiny::testServer(app, {
    uploadata$t <- dm
    html <- paste(as.character(output$trans_try), collapse = "")

    # data_type_3 belongs to cut, an ordered factor: the browser shows the
    # first choice when the default is not one of the choices (that was
    # numeric on df79783)
    i <- regexpr('id="data_type_3"', html, fixed = TRUE)
    j <- regexpr("</select>", substring(html, i), fixed = TRUE)
    block <- substr(html, i, i + j - 1)
    expect_match(block, 'value="ordered" selected', fixed = TRUE)
  })
})

testthat::test_that("M1: the transform keeps ordered factors as factors", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")

  app <- xpl_app_dir("descriptr")
  dm <- ggplot2::diamonds[1:20, ]

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, dm)

    expect_true(is.factor(final_split$train$cut))
    expect_equal(levels(final_split$train$cut), levels(dm$cut))
    expect_equal(as.character(final_split$train$cut), as.character(dm$cut))
  })
})

testthat::test_that("H4/M7: Date columns and non-syntactic names convert", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")

  app <- xpl_app_dir("descriptr")
  df <- data.frame(
    "order id" = 1:3,
    "order date" = c("01/02/2020", "02/03/2020", "03/04/2020"),
    check.names = FALSE, stringsAsFactors = FALSE
  )

  shiny::testServer(app, {
    xpl_drive_descriptr(session, uploadata, final, final_sel, filt_data,
      final_split, df,
      types = c("integer", "Date"),
      new_names = c("order id", "order date"),
      date_formats = c(NA, "%d/%m/%Y"))

    expect_equal(names(final_split$train), c("order_id", "order_date"))
    expect_true(inherits(final_split$train$order_date, "Date"))
    expect_equal(final_split$train$order_date,
      as.Date(df[["order date"]], format = "%d/%m/%Y"))
  })
})

testthat::test_that("N7: every output in the descriptr UI has server code", {
  testthat::skip_on_cran()
  app <- xpl_app_dir("descriptr")

  # the live UI tree: ui.R plus the files it reaches through source()
  walk_ui <- function(file) {
    out <- character()
    pending <- file
    while (length(pending)) {
      f <- pending[1]
      pending <- pending[-1]
      p <- file.path(app, f)
      if (f %in% out || !file.exists(p)) next
      out <- c(out, f)
      lines <- readLines(p, warn = FALSE)
      m <- unlist(regmatches(lines, gregexpr("source\\('([^']+)'", lines)))
      pending <- c(pending, sub("source\\('([^']+)'.*", "\\1", m))
    }
    out
  }
  ui_files <- walk_ui("ui.R")
  ui <- paste(unlist(lapply(file.path(app, ui_files), readLines, warn = FALSE)),
    collapse = "\n")
  pattern <- "(plot|verbatimText|text|ui|dataTable|table|html|image)Output\\(['\"]([^'\"]+)['\"]"
  found <- regmatches(ui, gregexpr(pattern, ui))[[1]]
  ids <- unique(sub(".*Output\\(['\"]([^'\"]+)['\"].*", "\\1", found))

  code <- unlist(lapply(c(
    list.files(file.path(app, "logic"), full.names = TRUE),
    file.path(app, "server.R")), readLines, warn = FALSE))
  defined <- unique(sub(".*output\\$([A-Za-z0-9_.]+).*", "\\1",
    grep("output\\$", code, value = TRUE)))

  # empty panels: cross4_title, cross_mosaic_plot and qual_horiz had none
  testthat::expect_equal(setdiff(ids, defined), character(0))
})

testthat::test_that("M4: the German Credit sample button is gone", {
  testthat::skip_on_cran()
  app <- xpl_app_dir("descriptr")
  ui <- paste(readLines(file.path(app, "ui", "ui_datasamples.R")), collapse = "\n")
  testthat::expect_false(grepl("german_data", ui))
})

invisible(grDevices::dev.off())
