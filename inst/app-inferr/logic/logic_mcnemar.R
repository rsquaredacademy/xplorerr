source("xpl-helpers.R")

observe({
    updateSelectInput(session, 'var_mcnemar1', choices = names(data()))
    updateSelectInput(session, 'var_mcnemar2', choices = names(data()))
})

observeEvent(input$finalok, {
    f_data <- final_split$train[, sapply(final_split$train, is.factor)]
    if (is.null(dim(f_data))) {
        k <- final_split$train %>% map(is.factor) %>% unlist()
        j <- names(which(k == TRUE))
        fdata <- tibble::as_tibble(f_data)
        colnames(fdata) <- j
        updateSelectInput(session, 'var_mcnemar1', choices = names(fdata))
    		updateSelectInput(session, 'var_mcnemar2', choices = names(fdata))
    } else {
          updateSelectInput(session, 'var_mcnemar1', choices = names(f_data))
    			updateSelectInput(session, 'var_mcnemar2', choices = names(f_data))
    }
})


observeEvent(input$submit_part_train_per, {
    f_data <- final_split$train[, sapply(final_split$train, is.factor)]
    if (is.null(dim(f_data))) {
        k <- final_split$train %>% map(is.factor) %>% unlist()
        j <- names(which(k == TRUE))
        fdata <- tibble::as_tibble(f_data)
        colnames(fdata) <- j
        updateSelectInput(session, 'var_mcnemar1', choices = names(fdata))
        updateSelectInput(session, 'var_mcnemar2', choices = names(fdata))
    } else {
          updateSelectInput(session, 'var_mcnemar1', choices = names(f_data))
          updateSelectInput(session, 'var_mcnemar2', choices = names(f_data))
    }
})

d_mcnemar <- eventReactive(input$submit_mcnemar, {
  req(input$var_mcnemar1)
  req(input$var_mcnemar2)
  data <- final_split$train[, c(input$var_mcnemar1, input$var_mcnemar2)]
  k <- table(data[, 1], data[, 2])
  xpl_mcnemar_test(k)
})

output$mcnemar_out <- renderPrint({
  d_mcnemar()
})

result2 <- eventReactive(input$submit_mcnemarc, {
  counts <- c(input$mc_00, input$mc_10, input$mc_01, input$mc_11)
  shiny::validate(
    shiny::need(length(counts) == 4L &&
        all(vapply(counts, xpl_is_whole, logical(1), min = 0)),
      "Counts must be whole numbers of at least 0."),
    shiny::need(sum(counts) > 0,
      "The table must contain at least one observation.")
  )
  k <- matrix(c(input$mc_00, input$mc_10, input$mc_01, input$mc_11), nrow = 2)
  xpl_mcnemar_test(k)
})

output$mcnemarc_out <- renderPrint({
  result2()
})
