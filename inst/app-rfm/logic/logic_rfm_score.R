# validate the scoring inputs before rfm computes quantiles; an invalid
# selection must show a message instead of ending the session
xpl_rfm_check_columns <- function(data, cols, expected = 4L) {
  shiny::validate(need(is.data.frame(data) && nrow(data) > 0,
    "The data has no rows; submit a non-empty dataset."))
  shiny::validate(need(length(cols) == expected && all(!is.na(cols) & nzchar(cols)),
    "Select a column for every RFM field."))
  shiny::validate(need(all(cols %in% names(data)),
    "Select a valid column for every RFM field."))
  shiny::validate(need(!anyDuplicated(cols),
    "Select a different column for each RFM field."))
}

xpl_rfm_check_numeric <- function(data, cols) {
  ok <- vapply(cols, function(z) {
    v <- data[[z]]
    is.numeric(v) && all(is.finite(v))
  }, logical(1))
  shiny::validate(need(all(ok),
    "The selected numeric RFM columns must not contain missing or infinite values."))
}

xpl_rfm_check_analysis_date <- function(x) {
  shiny::validate(need(!is.null(x) && length(x) == 1 && !is.na(x),
    "Select an analysis date."))
}

xpl_rfm_check_dates <- function(data, col) {
  x <- data[[col]]
  # The engine subtracts these from a Date analysis date; POSIXct mixes
  # epoch seconds with days and can silently produce incorrect recencies.
  shiny::validate(need(inherits(x, "Date") &&
    all(is.finite(as.numeric(x))),
    "The selected date column must contain dates without missing values."))
}

observeEvent(input$finalok, {

		updateSelectInput(
			session,
			inputId = "rfm_customer_id_c",
			choices = names(final_sel$a),
			selected = names(final_sel$a)
		)

		updateSelectInput(
			session,
			inputId = "rfm_n_transactions_c",
			choices = names(final_sel$a),
			selected = names(final_sel$a)
		)

		updateSelectInput(
			session,
			inputId = "rfm_recency_days_c",
			choices = names(final_sel$a),
			selected = names(final_sel$a)
		)

		updateSelectInput(
			session,
			inputId = "rfm_total_revenue_c",
			choices = names(final_sel$a),
			selected = names(final_sel$a)
		)

}) 

observeEvent(input$finalok, {

	updateSelectInput(
		session,
		inputId = "rfm_customer_id_c_2",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

	updateSelectInput(
		session,
		inputId = "rfm_n_transactions_c_2",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

	updateSelectInput(
		session,
		inputId = "rfm_order_date_c",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

	updateSelectInput(
		session,
		inputId = "rfm_total_revenue_c_2",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

}) 

observeEvent(input$finalok, {

	updateSelectInput(
		session,
		inputId = "rfm_customer_id_t",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

	updateSelectInput(
		session,
		inputId = "rfm_order_date_t",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

	updateSelectInput(
		session,
		inputId = "rfm_revenue_t",
		choices = names(final_sel$a),
		selected = names(final_sel$a)
	)

}) 


comp_rfm_transaction_score <- eventReactive(input$submit_rfm_transaction_score, {

		cols <- c(input$rfm_customer_id_t, input$rfm_order_date_t, input$rfm_revenue_t)
		xpl_rfm_check_columns(final_sel$a, cols, expected = 3L)
		xpl_rfm_check_dates(final_sel$a, input$rfm_order_date_t)
		xpl_rfm_check_numeric(final_sel$a, input$rfm_revenue_t)
		xpl_rfm_check_analysis_date(input$rfm_analysis_date_t)

		rfm_table_order(data = final_sel$a, customer_id = !! sym(as.character(input$rfm_customer_id_t)),
			order_date = !! sym(as.character(input$rfm_order_date_t)), 
			revenue = !! sym(as.character(input$rfm_revenue_t)), 		
			analysis_date = input$rfm_analysis_date_t, recency_bins = input$rfm_recency_bins_t,
			frequency_bins = input$rfm_frequency_bins_t, monetary_bins = input$rfm_monetary_bins_t)

}) 

comp_rfm_customer_score <- eventReactive(input$submit_rfm_customer_score, {

		cols <- c(input$rfm_customer_id_c, input$rfm_n_transactions_c,
			input$rfm_recency_days_c, input$rfm_total_revenue_c)
		xpl_rfm_check_columns(final_sel$a, cols)
		xpl_rfm_check_numeric(final_sel$a,
			c(input$rfm_n_transactions_c, input$rfm_recency_days_c,
				input$rfm_total_revenue_c))
		xpl_rfm_check_analysis_date(input$rfm_analysis_date_c)

		rfm_table_customer(data = final_sel$a, customer_id = !! sym(as.character(input$rfm_customer_id_c)),
			n_transactions = !! sym(as.character(input$rfm_n_transactions_c)),
			recency = !! sym(as.character(input$rfm_recency_days_c)), 
			total_revenue = !! sym(as.character(input$rfm_total_revenue_c)),
			analysis_date = input$rfm_analysis_date_c, recency_bins = input$rfm_recency_bins_c,
			frequency_bins = input$rfm_frequency_bins_c, monetary_bins = input$rfm_monetary_bins_c)

}) 

comp_rfm_customer_score_2 <- eventReactive(input$submit_rfm_customer_score_2, {

		cols <- c(input$rfm_customer_id_c_2, input$rfm_n_transactions_c_2,
			input$rfm_order_date_c, input$rfm_total_revenue_c_2)
		xpl_rfm_check_columns(final_sel$a, cols)
		xpl_rfm_check_dates(final_sel$a, input$rfm_order_date_c)
		xpl_rfm_check_numeric(final_sel$a,
			c(input$rfm_n_transactions_c_2, input$rfm_total_revenue_c_2))
		xpl_rfm_check_analysis_date(input$rfm_analysis_date_c_2)

		rfm_table_customer(data = final_sel$a, customer_id = !! sym(as.character(input$rfm_customer_id_c_2)),
			n_transactions = !! sym(as.character(input$rfm_n_transactions_c_2)),
			recency = !! sym(as.character(input$rfm_order_date_c)), 
			total_revenue = !! sym(as.character(input$rfm_total_revenue_c_2)),
			analysis_date = input$rfm_analysis_date_c_2, recency_bins = input$rfm_recency_bins_c_2,
			frequency_bins = input$rfm_frequency_bins_c_2, monetary_bins = input$rfm_monetary_bins_c_2)

}) 

output$rfm_transaction_score_out <- DT::renderDT({
	comp_rfm_transaction_score() %>%
	  use_series(rfm) %>%
	  as.data.frame()

})

output$rfm_customer_score_out <- DT::renderDT({
	comp_rfm_customer_score() %>%
	  use_series(rfm) %>%
	  as.data.frame()

})

output$rfm_customer_score_out_2 <- DT::renderDT({
	comp_rfm_customer_score_2() %>%
	  use_series(rfm) %>%
	  as.data.frame()

})

# Clear the shared score and every derived plot before evaluating a new
# submission. Validation failures must not leave the previous customers shown.
rfm_final_score <- reactiveValues(a = NULL)
rfm_heatmap_generate <- reactiveValues(a = NULL)
rfm_barchart_generate <- reactiveValues(a = NULL)
rfm_histogram_generate <- reactiveValues(a = NULL)
rfm_score_message <- reactiveVal("Submit valid RFM data to view plots.")

xpl_accept_rfm_score <- function(compute) {
  rfm_final_score$a <- NULL
  rfm_heatmap_generate$a <- NULL
  rfm_barchart_generate$a <- NULL
  rfm_histogram_generate$a <- NULL
  tryCatch({
    rfm_final_score$a <- compute()
    rfm_score_message("Submit valid RFM data to view plots.")
  }, shiny.silent.error = function(e) {
    rfm_score_message(conditionMessage(e))
  })
}

observeEvent(input$submit_rfm_transaction_score, {
  xpl_accept_rfm_score(comp_rfm_transaction_score)
})
observeEvent(input$submit_rfm_customer_score, {
  xpl_accept_rfm_score(comp_rfm_customer_score)
})
observeEvent(input$submit_rfm_customer_score_2, {
  xpl_accept_rfm_score(comp_rfm_customer_score_2)
})

rfm_hist_metric <- reactive({
  metric <- input$rfm_hist_metric
  if (is.null(metric) || !metric %in% c('recency', 'frequency', 'monetary')) {
    metric <- 'recency'
  }
  metric
})

observeEvent(rfm_final_score$a, {
  rfm_heatmap_generate$a <- rfm_plot_heatmap(rfm_final_score$a)
  rfm_barchart_generate$a <- rfm_plot_bar_chart(rfm_final_score$a)
})
observeEvent(list(rfm_final_score$a, rfm_hist_metric()), {
  req(rfm_final_score$a)
  rfm_histogram_generate$a <- rfm_plot_histogram(rfm_final_score$a, metric = rfm_hist_metric())
})

output$plot_heatmap <- renderPlot({
  shiny::validate(need(!is.null(rfm_final_score$a), rfm_score_message()))
  print(rfm_heatmap_generate$a)
})
output$plot_barchart <- renderPlot({
  shiny::validate(need(!is.null(rfm_final_score$a), rfm_score_message()))
  print(rfm_barchart_generate$a)
})
output$plot_histogram <- renderPlot({
  shiny::validate(need(!is.null(rfm_final_score$a), rfm_score_message()))
  print(rfm_histogram_generate$a)
})
