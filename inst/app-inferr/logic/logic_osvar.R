source("xpl-helpers.R")

observe({
    updateSelectInput(session,
                      inputId = "var_osvartest",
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
            updateSelectInput(session, 'var_osvartest',
              choices = names(numdata), selected = names(numdata))
        } else if (ncol(num_data) < 1) {
             updateSelectInput(session, 'var_osvartest',
              choices = '', selected = '')
        } else {
             updateSelectInput(session, 'var_osvartest', choices = names(num_data))
        }
})

observeEvent(input$submit_part_train_per, {
    num_data <- final_split$train[, sapply(final_split$train, is.numeric)]
    if (is.null(dim(num_data))) {
            k <- final_split$train %>% map(is.numeric) %>% unlist()
            j <- names(which(k == TRUE))
            numdata <- tibble::as_tibble(num_data)
            colnames(numdata) <- j
            updateSelectInput(session, 'var_osvartest',
              choices = names(numdata), selected = names(numdata))
        } else if (ncol(num_data) < 1) {
             updateSelectInput(session, 'var_osvartest',
              choices = '', selected = '')
        } else {
             updateSelectInput(session, 'var_osvartest', choices = names(num_data))
        }
})


d_osvartest <- eventReactive(input$submit_osvartest, {
  shiny::validate(
    shiny::need(xpl_is_number(input$sd_osvartest) && input$sd_osvartest > 0,
      "Standard deviation must be a number greater than 0."),
    shiny::need(xpl_is_inside(input$osvartest_conf, 0, 1),
      "Confidence level must be between 0 and 1.")
  )
  data <- final_split$train
  xpl_os_var_test(data, input$var_osvartest, input$sd_osvartest, 
                  input$osvartest_conf, input$osvartest_type)
})

output$osvartest_out <- renderPrint({
  d_osvartest()
})
