# App tests for inst/app-rfm.
#
# XPL_APP_DIR_RFM points the tests at another copy of the app, e.g. the
# df79783 tree, to show that they fail before the fixes.
# plot-producing outputs must not leave Rplots.pdf behind
grDevices::pdf(NULL)


xpl_rfm_orders_inputs <- function(session, analysis_date = as.Date("2017-01-01"),
                                  recency_bins = 5, frequency_bins = 5,
                                  monetary_bins = 5, submit = TRUE) {
  session$setInputs(
    rfm_customer_id_t = "customer_id",
    rfm_order_date_t = "order_date",
    rfm_revenue_t = "revenue",
    rfm_analysis_date_t = analysis_date,
    rfm_recency_bins_t = recency_bins,
    rfm_frequency_bins_t = frequency_bins,
    rfm_monetary_bins_t = monetary_bins
  )
  if (submit) session$setInputs(submit_rfm_transaction_score = 1)
}

testthat::test_that("H1: Customer Data - I scores equal rfm_table_customer()", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  cm <- rfm::rfm_data_customer
  date <- as.Date("2007-01-01")
  ref <- rfm::rfm_table_customer(cm, customer_id, number_of_orders,
    recency_days, revenue, date)

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, cm)

    session$setInputs(
      rfm_customer_id_c = "customer_id",
      rfm_n_transactions_c = "number_of_orders",
      rfm_recency_days_c = "recency_days",
      rfm_total_revenue_c = "revenue",
      rfm_analysis_date_c = date,
      rfm_recency_bins_c = 5,
      rfm_frequency_bins_c = 5,
      rfm_monetary_bins_c = 5,
      submit_rfm_customer_score = 1
    )

    expect_equal(comp_rfm_customer_score()$rfm, ref$rfm)
    # the downstream tabs no longer lose the session
    expect_s3_class(rfm_heatmap_generate$a, "ggplot")
    expect_s3_class(rfm_barchart_generate$a, "ggplot")
    expect_s3_class(rfm_histogram_generate$a, "ggplot")
  })
})

testthat::test_that("H2: Customer Data - II scores equal rfm_table_customer() on the date column", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  cm <- rfm::rfm_data_customer
  date <- as.Date("2007-01-01")
  ref <- rfm::rfm_table_customer(cm, customer_id, number_of_orders,
    most_recent_visit, revenue, date)

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, cm)

    session$setInputs(
      rfm_customer_id_c_2 = "customer_id",
      rfm_n_transactions_c_2 = "number_of_orders",
      rfm_order_date_c = "most_recent_visit",
      rfm_total_revenue_c_2 = "revenue",
      rfm_analysis_date_c_2 = date,
      rfm_recency_bins_c_2 = 5,
      rfm_frequency_bins_c_2 = 5,
      rfm_monetary_bins_c_2 = 5,
      submit_rfm_customer_score_2 = 1
    )

    expect_equal(comp_rfm_customer_score_2()$rfm, ref$rfm)
    expect_equal(head(comp_rfm_customer_score_2()$rfm$recency_days, 3),
      c(232, 115, 43))
  })
})

testthat::test_that("H2: Customer Data II inputs are populated from the data", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")

  app <- xpl_app_dir("rfm")
  cm <- rfm::rfm_data_customer

  shiny::testServer(app, {
    rec <- new.env(parent = emptyenv())
    rec$ids <- character()
    rec$messages <- list()
    session$sendInputMessage <- function(inputId, message) {
      rec$ids <- c(rec$ids, inputId)
      rec$messages[[inputId]] <- message
      invisible(NULL)
    }

    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, cm)

    # ui_rfm_customer_2.R has its own select ids; on df79783 nothing ever
    # sends them choices, so the customer II tab cannot be filled in
    for (id in c("rfm_customer_id_c_2", "rfm_n_transactions_c_2",
                 "rfm_order_date_c", "rfm_total_revenue_c_2")) {
      expect_true(id %in% rec$ids)
      opts <- paste(unlist(rec$messages[[id]]$options), collapse = " ")
      for (nm in names(final_sel$a)) expect_match(opts, nm, fixed = TRUE)
    }
  })
})

testthat::test_that("rfm 0.5.1 behaviour: duplicate customer ids are rejected", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  cm <- rbind(rfm::rfm_data_customer, rfm::rfm_data_customer[1, ])
  date <- as.Date("2007-01-01")

  expect_error(rfm::rfm_table_customer(cm, customer_id, number_of_orders,
    recency_days, revenue, date))

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, cm)

    session$setInputs(
      rfm_customer_id_c = "customer_id",
      rfm_n_transactions_c = "number_of_orders",
      rfm_recency_days_c = "recency_days",
      rfm_total_revenue_c = "revenue",
      rfm_analysis_date_c = date,
      rfm_recency_bins_c = 5,
      rfm_frequency_bins_c = 5,
      rfm_monetary_bins_c = 5
    )
    # the reactive is what the submit observer renders; calling it with
    # duplicated ids must error (shiny sanitises the message inside a
    # reactive, so only the error itself is asserted here)
    expect_error(comp_rfm_customer_score())
  })
})

testthat::test_that("rfm 0.5.1 behaviour: bins are right closed", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  orders <- data.frame(
    customer_id = paste0("c", 1:31),
    order_date = as.Date("2016-01-01") + 1:31,
    revenue = 1:31,
    stringsAsFactors = FALSE
  )
  date <- as.Date("2017-01-01")
  ref <- rfm::rfm_table_order(orders, customer_id, order_date, revenue, date,
    monetary_bins = 6)

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, orders)
    xpl_rfm_orders_inputs(session, date, monetary_bins = 6)

    expect_equal(comp_rfm_transaction_score()$rfm, ref$rfm)
    # 26 is the upper edge of the fifth bin: it scores 5 (right closed)
    expect_equal(ref$rfm$monetary_score[ref$rfm$amount == 26], 5)
    expect_equal(comp_rfm_transaction_score()$rfm$monetary_score[
      comp_rfm_transaction_score()$rfm$amount == 26], 5)
  })
})

testthat::test_that("H3/M2: segmentation uses rfm_segment() and shows its summary", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  od <- rfm::rfm_data_orders
  date <- as.Date("2017-01-01")
  ref_table <- rfm::rfm_table_order(od, customer_id, order_date, revenue, date)
  ref <- rfm::rfm_segment(ref_table,
    c("Champions", "Loyal", "Others2"),
    c(4, 3, 1), c(5, 5, 5),
    c(4, 3, 1), c(5, 5, 5),
    c(4, 3, 1), c(5, 5, 5))

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, od)
    xpl_rfm_orders_inputs(session, date)

    session$setInputs(n_segments = 3,
      `segment_name_ 1` = "Champions",
      `segment_name_ 2` = "Loyal",
      `segment_name_ 3` = "Others2",
      `recency_interval_ 1` = c(4, 5),
      `recency_interval_ 2` = c(3, 5),
      `recency_interval_ 3` = c(1, 5),
      `frequency_interval_ 1` = c(4, 5),
      `frequency_interval_ 2` = c(3, 5),
      `frequency_interval_ 3` = c(1, 5),
      `monetary_interval_ 1` = c(4, 5),
      `monetary_interval_ 2` = c(3, 5),
      `monetary_interval_ 3` = c(1, 5),
      button_create_segments = 1)

    expect_equal(as.data.frame(prep_segment()),
      as.data.frame(dplyr::select(ref, customer_id, segment, rfm_score,
        transaction_count, recency_days, amount)))

    expect_equal(as.integer(table(prep_segment()$segment)[
      c("Champions", "Loyal", "Others2")]), c(159L, 176L, 660L))

    summary_ref <- as.data.frame(rfm::rfm_segment_summary(ref))
    expect_equal(as.data.frame(rfm::rfm_segment_summary(prep_segment())),
      summary_ref)
    expect_equal(summary_ref$customers, c(159L, 176L, 660L))

    # the segment size table is rendered without kableExtra
    html <- paste(output$segment_size_out, collapse = "")
    expect_match(html, "<table", fixed = TRUE)
    expect_match(html, "159")
  })
})

testthat::test_that("H3: segment '1' takes precedence (first match wins)", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  od <- rfm::rfm_data_orders
  date <- as.Date("2017-01-01")
  ref <- rfm::rfm_segment(
    rfm::rfm_table_order(od, customer_id, order_date, revenue, date),
    c("One", "Two"), c(1, 4), c(5, 5), c(1, 4), c(5, 5), c(1, 4), c(5, 5))

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, od)
    xpl_rfm_orders_inputs(session, date)

    session$setInputs(n_segments = 2,
      `segment_name_ 1` = "One",
      `segment_name_ 2` = "Two",
      `recency_interval_ 1` = c(1, 5),
      `recency_interval_ 2` = c(4, 5),
      `frequency_interval_ 1` = c(1, 5),
      `frequency_interval_ 2` = c(4, 5),
      `monetary_interval_ 1` = c(1, 5),
      `monetary_interval_ 2` = c(4, 5),
      button_create_segments = 1)

    expect_equal(table(prep_segment()$segment)[["One"]] + 0L, 995L)
    expect_equal(sort(unique(prep_segment()$segment)), "One")
    expect_equal(as.data.frame(prep_segment())$segment,
      as.data.frame(ref)$segment)
  })
})

testthat::test_that("M3: the median plots build for 1, 2 and 10 segments", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  od <- rfm::rfm_data_orders
  date <- as.Date("2017-01-01")

  for (k in c(1, 2, 10)) {
    shiny::testServer(app, {
      xpl_drive_rfm(session, uploadata, final, final_sel, final_split, od)
      xpl_rfm_orders_inputs(session, date)

      seg_names <- paste0("S", seq_len(k))
      lo <- rep(1L, k)
      hi <- rep(5L, k)
      inputs <- list(n_segments = k)
      for (i in seq_len(k)) {
        inputs[[paste("segment_name_", i)]] <- seg_names[i]
        inputs[[paste("recency_interval_", i)]] <- c(lo[i], hi[i])
        inputs[[paste("frequency_interval_", i)]] <- c(lo[i], hi[i])
        inputs[[paste("monetary_interval_", i)]] <- c(lo[i], hi[i])
      }
      inputs$button_create_segments <- 1
      do.call(session$setInputs, inputs)

      expect_s3_class(rfm::rfm_plot_median_recency(prep_segment(),
        print_plot = FALSE), "ggplot")
      expect_true(!is.null(output$segment_average_recency$src))
      expect_true(!is.null(output$segment_average_frequency$src))
      expect_true(!is.null(output$segment_average_monetary$src))
    })
  }
})

testthat::test_that("M5: the histogram shows the selected metric", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")
  testthat::skip_if_not_installed("rfm", "0.5.1")

  app <- xpl_app_dir("rfm")
  od <- rfm::rfm_data_orders
  date <- as.Date("2017-01-01")

  for (metric in c("recency", "frequency", "monetary")) {
    shiny::testServer(app, {
      xpl_drive_rfm(session, uploadata, final, final_sel, final_split, od)
      session$setInputs(rfm_hist_metric = metric)
      xpl_rfm_orders_inputs(session, date)

      ref <- rfm::rfm_plot_histogram(comp_rfm_transaction_score(),
        metric = metric, print_plot = FALSE)
      expect_equal(rfm_histogram_generate$a$labels$title, ref$labels$title)
      expect_match(rfm_histogram_generate$a$labels$title, metric,
        ignore.case = TRUE)

      # changing the metric re-renders the histogram without another Submit
      session$setInputs(rfm_hist_metric = if (metric == "monetary") "recency" else "monetary")
      expect_equal(rfm_histogram_generate$a$labels$title,
        rfm_plot_histogram(comp_rfm_transaction_score(),
          metric = if (metric == "monetary") "recency" else "monetary",
          print_plot = FALSE)$labels$title)
    })
  }
})

testthat::test_that("H4: the transform converts the shipped Date columns", {
  testthat::skip_on_cran()
  testthat::skip_if_not_installed("shiny")

  app <- xpl_app_dir("rfm")
  od <- rfm::rfm_data_orders
  cm <- rfm::rfm_data_customer

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, od,
      date_formats = c(NA, "%Y-%m-%d", NA, NA, NA, NA))
    expect_true(inherits(final_split$train$order_date, "Date"))
    expect_equal(final_split$train$order_date, od$order_date)
  })

  shiny::testServer(app, {
    xpl_drive_rfm(session, uploadata, final, final_sel, final_split, cm,
      date_formats = c(NA, NA, "%Y-%m-%d", NA, NA, NA, NA, NA))
    expect_true(inherits(final_split$train$most_recent_visit, "Date"))
    expect_equal(final_split$train$most_recent_visit, cm$most_recent_visit)
  })
})

testthat::test_that("L1: the score tables use DT::renderDT (no deprecation)", {
  testthat::skip_on_cran()
  app <- xpl_app_dir("rfm")
  f <- paste(readLines(file.path(app, "logic", "logic_rfm_score.R")), collapse = "\n")
  testthat::expect_false(grepl("renderDataTable", f))
})

testthat::test_that("L2: the dead scatter plot UI file is gone", {
  testthat::skip_on_cran()
  app <- xpl_app_dir("rfm")
  testthat::expect_false(file.exists(file.path(app, "ui", "ui_rfm_scatter_plot.R")))
})

invisible(grDevices::dev.off())
