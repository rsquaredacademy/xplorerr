xpl_numeric_data <- function(data) {
  data[, vapply(data, is.numeric, logical(1)), drop = FALSE]
}

xpl_slider_step <- function(rng) {
  d <- diff(rng)
  if (!all(is.finite(rng)) || !is.finite(d) || d <= 0) {
    1
  } else if (all(rng == round(rng))) {
    1
  } else {
    d / 100
  }
}

xpl_update_freq_quant <- function(data) {
  num_data <- xpl_numeric_data(data)
  if (ncol(num_data) < 1) {
    updateSelectInput(session, inputId = "var_freq_quant",
      choices = '', selected = '')
  } else {
    updateSelectInput(session, 'var_freq_quant',
      choices = names(num_data), selected = names(num_data)[1])
    rng <- range(num_data[[1]], na.rm = TRUE)
    if (!all(is.finite(rng))) rng <- c(0, 1)
    updateSliderInput(session = session,
      inputId = 'filter_quant',
      min = rng[1],
      max = rng[2],
      step = xpl_slider_step(rng),
      value = rng
    )
  }
}

observeEvent(input$finalok, {
  xpl_update_freq_quant(final_split$train)
})

observeEvent(input$submit_part_train_per, {
  xpl_update_freq_quant(final_split$train)
})

# selected data

# the slider belongs to the selected variable: reset it when the variable
# changes (not when submit is clicked) so that submit never uses the previous
# variable's range
slider_quant <- reactiveValues(var = NULL, acked = FALSE)

observeEvent(input$var_freq_quant, {
  req(final_split$train, nzchar(input$var_freq_quant))
  x <- final_split$train[[input$var_freq_quant]]
  rng <- range(x, na.rm = TRUE)
  if (!all(is.finite(rng))) rng <- c(0, 1)
  updateSliderInput(session = session,
    inputId = 'filter_quant',
    min = rng[1],
    max = rng[2],
    step = xpl_slider_step(rng),
    value = rng
  )
  slider_quant$var <- input$var_freq_quant
  slider_quant$acked <- FALSE
}, ignoreNULL = TRUE)

observeEvent(input$filter_quant, {
  slider_quant$acked <- TRUE
}, ignoreInit = TRUE)

# filters
fil_quant_data <- reactive({
  req(final_split$train, input$var_freq_quant)

  x <- final_split$train[[input$var_freq_quant]]
  rng <- range(x, na.rm = TRUE)
  if (!all(is.finite(rng))) rng <- c(0, 1)

  min_data <- rng[1]
  max_data <- rng[2]

  # use the slider only once it carries a value for the current variable;
  # otherwise submit would filter with the previous variable's range
  if (isTRUE(slider_quant$acked) && identical(slider_quant$var, input$var_freq_quant)) {
    s <- input$filter_quant
    if (length(s) == 2 && all(is.finite(s))) {
      min_data <- max(rng[1], s[1])
      max_data <- min(rng[2], s[2])
    }
  }

  f_data <- x[x >= min_data & x <= max_data]
  fdata <- as.data.frame(f_data)
  names(fdata) <- as.character(input$var_freq_quant)
  fdata
})

fquant_out <- eventReactive(input$submit_fquant, {
  req(final_split$train, input$var_freq_quant)
  ko <- ds_freq_table(fil_quant_data(),
                     !! sym(as.character(input$var_freq_quant)),
                     input$bins)
  ko
})

f2_title <- eventReactive(input$submit_fquant, {
  h3('Histogram')
})

output$freq2_title <- renderUI({
  f2_title()
})


output$freq_quant <- renderPrint({
  fquant_out()
})

output$hist_freq_quant <- renderPlot({
	plot(fquant_out())
})
