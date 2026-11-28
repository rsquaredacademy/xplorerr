observeEvent(input$finalok, {
    num_data <- xpl_numeric_data(final_split$train)
    if (ncol(num_data) < 1) {
        updateSelectInput(session, inputId = "var_summary",
            choices = '', selected = '')
      } else {
          updateSelectInput(session, 'var_summary',
            choices = names(num_data), selected = names(num_data)[1])
      }

})


observeEvent(input$submit_part_train_per, {
    num_data <- xpl_numeric_data(final_split$train)
    if (ncol(num_data) < 1) {
        updateSelectInput(session, inputId = "var_summary",
            choices = '', selected = '')
      } else {
          updateSelectInput(session, 'var_summary',
            choices = names(num_data), selected = names(num_data)[1])
      }

})


# selected data
d_summary <- eventReactive(input$submit_summary, {
  # validate(need(input$var_summary != '', 'Please select a variable.'))
  req(input$var_summary)
  ds_summary_stats(final_split$train, !! sym(input$var_summary))
})


# output
output$summary <- renderPrint({
    # summary_stats(fil_data())
    d_summary()
})
