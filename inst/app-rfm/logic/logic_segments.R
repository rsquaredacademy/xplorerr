library(purrr)
library(ggplot2)

output$segment_prep <- renderUI({

	ncol <- as.integer(input$n_segments)

	lapply(1:ncol, function(i) {

    fluidRow(

      column(3,
        textInput(paste("segment_name_", i),
        label = '',  width = '150px',
        value = "")
      ),
      column(3,
        sliderInput(paste("recency_interval_", i),
          label = '', min = 1, max = 5, value = c(2, 4), step = 1)
      ),
      column(3,
        sliderInput(paste("frequency_interval_", i),
          label = '', min = 1, max = 5, value = c(2, 4), step = 1)
      ),
      column(3,
        sliderInput(paste("monetary_interval_", i),
          label = '', min = 1, max = 5, value = c(2, 4), step = 1)
      )
    )

  })

})

segment_names <- reactive({

  ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("segment_name_", i)]]
  }))

  unlist(collect)

})

recency_lower <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("recency_interval_", i)]]
  }))

  collect[[1]] %>%
    map_int(1)

})

recency_upper <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("recency_interval_", i)]]
  }))

  collect[[1]] %>%
    map_int(2)

})

frequency_lower <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("frequency_interval_", i)]]
  }))

  collect[[1]] %>%
    map_int(1)

})

frequency_upper <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("frequency_interval_", i)]]
  }))

  collect[[1]] %>%
    map_int(2)

})

monetary_lower <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {
    input[[paste("monetary_interval_", i)]]
  }))

  collect[[1]] %>%
    map_int(1)

})

monetary_upper <- reactive({

	ncol <- as.integer(input$n_segments)

  collect <- list(lapply(1:ncol, function(i) {

    input[[paste("monetary_interval_", i)]]
  }))

  collect[[1]] %>%

    map_int(2)

})

prep_segment <- eventReactive(list(input$button_create_segments, rfm_final_score$a), {

  req(input$button_create_segments)

	shiny::validate(shiny::need(!is.null(rfm_final_score$a), "Compute an RFM score first."))

	rfm_segment(
		rfm_final_score$a,
		segment_names(),
		recency_lower(),
		recency_upper(),
		frequency_lower(),
		frequency_upper(),
		monetary_lower(),
		monetary_upper()
	) %>%
	  select(
	    customer_id, segment, rfm_score, transaction_count, recency_days,
	    amount

	  )

})

output$segment_out <- DT::renderDT({
	prep_segment()
})

output$segment_size_out <- renderTable({

	rfm_segment_summary(prep_segment())

})

output$segment_average_recency <- renderPlot({

	rfm_plot_median_recency(prep_segment(), print_plot = FALSE)

})

output$segment_average_frequency <- renderPlot({

	rfm_plot_median_frequency(prep_segment(), print_plot = FALSE)

})

output$segment_average_monetary <- renderPlot({

	rfm_plot_median_monetary(prep_segment(), print_plot = FALSE)

})
