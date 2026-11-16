source("xpl-helpers.R")

observe({
    updateSelectInput(session,
                      inputId = "var_ttest",
                      choices = names(data()),
                      selected = '')

})

observeEvent(input$finalok, {
    num_data <- final_split$train[, sapply(final_split$train, is.numeric)]
    if (is.null(dim(num_data))) {
            k <- final_split$train %>% map(is.numeric) %>% unlist()
            j <- names(which(k == TRUE))
            numdata <- tibble::as_tibble(num_data)
            colnames(numdata) <- j
            updateSelectInput(session, inputId = "var_ttest",
              choices = names(numdata), selected = names(numdata))
            updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = mean(numdata[[1]], na.rm = TRUE))
    } else if (ncol(num_data) < 1) {
             updateSelectInput(session, inputId = "var_ttest",
              choices = '', selected = '')
             updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = '')
    } else {
             updateSelectInput(session, inputId = "var_ttest",
              choices = names(num_data))
             updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = mean(num_data[[1]], na.rm = TRUE))
    }

})

observeEvent(input$submit_part_train_per, {
    num_data <- final_split$train[, sapply(final_split$train, is.numeric)]
    if (is.null(dim(num_data))) {
            k <- final_split$train %>% map(is.numeric) %>% unlist()
            j <- names(which(k == TRUE))
            numdata <- tibble::as_tibble(num_data)
            colnames(numdata) <- j
            updateSelectInput(session, inputId = "var_ttest",
              choices = names(numdata), selected = names(numdata))
            updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = mean(numdata[[1]], na.rm = TRUE))
    } else if (ncol(num_data) < 1) {
             updateSelectInput(session, inputId = "var_ttest",
              choices = '', selected = '')
             updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = '')
    } else {
             updateSelectInput(session, inputId = "var_ttest",
              choices = names(num_data))
             updateNumericInput(session = session,
                      inputId = 'ttest_mu',
                      value = mean(num_data[[1]], na.rm = TRUE))
    }

})

d_ttest <- eventReactive(input$submit_ttest, {
  req(input$ttest_mu)
  shiny::validate(
    shiny::need(xpl_is_number(input$ttest_mu), "Mean must be a number."),
    shiny::need(xpl_is_inside(input$ttest_alpha, 0, 1),
      "Alpha must be between 0 and 1.")
  )
  data <- final_split$train
  xpl_os_t_test(data, input$var_ttest, as.numeric(input$ttest_mu), 
                input$ttest_alpha, input$ttest_type)
})


output$ttest_out <- renderPrint({
  d_ttest()
})
