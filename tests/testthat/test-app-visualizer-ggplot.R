# values drawn by the ggplot2 tabs of the visualizer, and the visualizer's
# sample-data and Transform wiring; these fail on 4426eee (audit N1-N6)

visualizer_dir <- function() {
  xpl_app_dir("visualize")
}

with_visualizer <- function(code) {
  old <- setwd(visualizer_dir())
  on.exit(setwd(old), add = TRUE)
  force(code)
}

# the helpers attach their plotting package; silence only the environment's
# "built under a different R version" warning
source_helper <- function(file) {
  suppressWarnings(source(file))
}

# the id of an input in a rendered UI, without the "-label" id next to it
ui_input_id <- function(html, pattern) {
  id <- regmatches(html, regexpr(paste0('id="', pattern, '"'), html))
  sub('^id="(.*)"$', "\\1", id)
}

test_that("the ggplot2 pie slices are the table counts", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("dplyr")
  skip_if_not_installed("scales")
  skip_if_not_installed("descriptr")

  with_visualizer({
    source_helper("helper/ggpie.R")

    mt <- descriptr::mtcarz
    p <- ggpie(mt, "cyl")
    expect_equal(p$data$group, c("4", "6", "8"))
    expect_equal(p$data$value, c(11, 7, 14))
    expect_equal(sum(p$data$value), nrow(mt))

    hsb <- xplorerr::hsb
    p2 <- ggpie(hsb, "prog")
    expect_equal(p2$data$value, c(45, 105, 50))
    expect_equal(sum(p2$data$value), nrow(hsb))
  })
})

test_that("the ggplot2 scatter maps the selected variables", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("descriptr")

  with_visualizer({
    source_helper("helper/ggscatter.R")

    mt <- descriptr::mtcarz
    p <- gscatter(mt, "mpg", "disp", aes_var = TRUE,
      color = "cyl", shape = "am", size = "gear")
    d <- suppressWarnings(ggplot2::ggplot_build(p))$data[[1]]

    expect_equal(nrow(d), nrow(mt))
    expect_equal(length(unique(d$colour)), 3L)
    expect_equal(length(unique(d$shape)), 2L)
    expect_equal(length(unique(d$size)), 3L)

    # every row of a group carries the same value
    expect_true(all(tapply(d$colour, mt$cyl, function(z) length(unique(z))) == 1))
    expect_true(all(tapply(d$shape, mt$am, function(z) length(unique(z))) == 1))
    expect_true(all(tapply(d$size, mt$gear, function(z) length(unique(z))) == 1))
  })
})

test_that("the ggplot2 line draws every selected column", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("descriptr")

  with_visualizer({
    source_helper("helper/ggline.R")

    mt <- descriptr::mtcarz
    p <- ggline(mt, "mpg", c("disp", "hp"))
    d <- ggplot2::ggplot_build(p)$data

    # geom_line sorts the points by x
    o <- order(mt$mpg)
    expect_equal(d[[1]]$y, mt$disp[o])
    expect_equal(d[[2]]$y, mt$hp[o])
    expect_equal(d[[1]]$x, mt$mpg[o])
    expect_equal(d[[2]]$x, mt$mpg[o])
  })
})

test_that("the visualizer scatter renders without a factor column", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("highcharter")
  skip_if_not_installed("plotly")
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

  shiny::testServer(visualizer_dir(), {
    final_split$train <- data.frame(a = 1:5, b = 5:1)
    session$setInputs(gscatter_select_x = "a", gscatter_select_y = "b",
      geas = "Use Variables", gaes_color = "", gaes_shape = "",
      gaes_size = "")

    expect_equal(names(gselectedscat()), c("a", "b"))
    expect_error(output$gscatter_plot_1, NA)
    expect_error(output$gscatter_plot_2, NA)
  })
})

test_that("the visualizer pie asks for a factor variable", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("highcharter")
  skip_if_not_installed("plotly")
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

  shiny::testServer(visualizer_dir(), {
    final_split$train <- data.frame(a = 1:5, b = 5:1)
    session$setInputs(gpie_select_x = "")
    expect_error(output$gpie_plot_1, "Select a factor variable")
  })
})

test_that("the visualizer bar tabs ask for two different variables", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("highcharter")
  skip_if_not_installed("plotly")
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

  shiny::testServer(visualizer_dir(), {
    final_split$train <- descriptr::mtcarz
    session$setInputs(barly2_select_x = "cyl", barly2_select_y = "cyl",
      hibar2_select_x = "cyl", hibar2_select_y = "cyl")
    expect_error(output$barly2_plot_1, "Choose two different variables")
    expect_error(output$hibar2_plot_1, "Choose two different variables")
  })
})

test_that("the HSB sample button works without attaching xplorerr", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("descriptr")
  skip_if_not_installed("highcharter")
  skip_if_not_installed("plotly")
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

  dir <- visualizer_dir()
  pkg_env <- if ("package:xplorerr" %in% search()) {
    as.environment("package:xplorerr")
  }
  if (!is.null(pkg_env)) {
    detach("package:xplorerr", unload = FALSE)
    on.exit({
      if (!"package:xplorerr" %in% search()) {
        attach(pkg_env, name = "package:xplorerr", warn.conflicts = FALSE)
      }
    }, add = TRUE)
  }

  shiny::testServer(dir, {
    session$setInputs(hsb_data = 1)
    session$setInputs(use_sample_data = 1)
    expect_equal(nrow(uploadata$t), 200L)
    expect_identical(uploadata$t, xplorerr::hsb)
  })
})

test_that("the Transform step converts Date with the id the UI creates", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("stringr")

  for (app in c("descriptr", "inferr", "rfm", "visualize")) {
    shiny::testServer(xpl_app_dir(app), {
      uploadata$t <- data.frame(d = c("2020-01-01", "2020-02-01"),
        check.names = FALSE)
      html <- paste(as.character(output$trans_try), collapse = "\n")

      date_id <- ui_input_id(html, "date_type_[0-9 ]+")
      name_id <- ui_input_id(html, "new_name_[0-9 ]+")

      # the UI must create the id that the server reads
      expect_equal(date_id, "date_type_1")
      expect_true(grepl("%y/%m/%d", html, fixed = TRUE))
      expect_true(grepl("%y-%m-%d", html, fixed = TRUE))
      expect_false(grepl("%y/m /%d", html, fixed = TRUE))
      expect_false(grepl("%y-m -%d", html, fixed = TRUE))

      args <- list(n_col_1 = "d")
      args[[name_id]] <- "d"
      args[[date_id]] <- "%Y-%m-%d"
      args[["data_type_1"]] <- "Date"
      args[["apply_changes"]] <- 1
      do.call(session$setInputs, args)

      out <- final()
      expect_s3_class(out$d, "Date")
      expect_equal(as.character(out$d), c("2020-01-01", "2020-02-01"))
    })
  }
})
