xpl_factor_data <- function(data) {
  data[, vapply(data, is.factor, logical(1)), drop = FALSE]
}

xpl_update_freq_qual <- function(data) {
  f_data <- xpl_factor_data(data)
  if (ncol(f_data) < 1) {
    updateSelectInput(session, inputId = "var_table", choices = '')
  } else {
    updateSelectInput(session, inputId = "var_table", choices = names(f_data))
  }
}

observeEvent(input$finalok, {
  xpl_update_freq_qual(final_split$train)
})

observeEvent(input$submit_part_train_per, {
  xpl_update_freq_qual(final_split$train)
})

# selected data
d_freq_qual <- eventReactive(input$submit_fqual, {
	# validate(need(input$var_table != '', 'Please select a variable.'))
    data <- final_split$train[, c(input$var_table)]
    fdata <- as.data.frame(data)
    names(fdata) <- input$var_table
    fdata
})

fqual_out <- eventReactive(input$submit_fqual, {
  ki <- ds_freq_table(final_split$train, !! sym(as.character(input$var_table)))
  ki
})

f1_title <- eventReactive(input$submit_fqual, {
  h3('Frequency Table')
})

output$freq1_title <- renderUI({
  f1_title()
})

# output
output$freq_qual <- renderPrint({
  fqual_out()
})

output$qual_vert <- renderPlot({
    plot(fqual_out())
})
