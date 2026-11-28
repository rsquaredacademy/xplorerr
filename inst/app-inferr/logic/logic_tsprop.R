source("xpl-helpers.R")

observe({
  updateSelectInput(session,inputId = "var_tsproptest1",
    choices = names(data()), selected = '')
  updateSelectInput(session,inputId = "var_tsproptestg1",
    choices = names(data()), selected = '')
  updateSelectInput(session,inputId = "var_tsproptest2",
    choices = names(data()), selected = '')
  updateSelectInput(session,inputId = "var_tsproptestg2",
    choices = names(data()), selected = '')
})

observeEvent(input$finalok, {
    f_data <- final_split$train[, sapply(final_split$train, is.factor)]
    if (is.null(dim(f_data))) {
        k <- final_split$train %>% map(is.factor) %>% unlist()
        j <- names(which(k == TRUE))
        fdata <- tibble::as_tibble(f_data)
        colnames(fdata) <- j
        updateSelectInput(session, inputId = "var_tsproptest1", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptest2", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptestg1", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptestg2", choices = names(fdata))
    } else {
          updateSelectInput(session, inputId = "var_tsproptest1", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptest2", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptestg1", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptestg2", choices = names(f_data))
        }
})

observeEvent(input$submit_part_train_per, {
    f_data <- final_split$train[, sapply(final_split$train, is.factor)]
    if (is.null(dim(f_data))) {
        k <- final_split$train %>% map(is.factor) %>% unlist()
        j <- names(which(k == TRUE))
        fdata <- tibble::as_tibble(f_data)
        colnames(fdata) <- j
        updateSelectInput(session, inputId = "var_tsproptest1", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptest2", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptestg1", choices = names(fdata))
        updateSelectInput(session, inputId = "var_tsproptestg2", choices = names(fdata))
    } else {
          updateSelectInput(session, inputId = "var_tsproptest1", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptest2", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptestg1", choices = names(f_data))
          updateSelectInput(session, inputId = "var_tsproptestg2", choices = names(f_data))
        }
})

d_tsproptest <- eventReactive(input$submit_tsproptest, {
  req(input$var_tsproptest1)
  req(input$var_tsproptest2)
  data <- final_split$train[, c(input$var_tsproptest1, input$var_tsproptest2)]
  xpl_ts_prop_test(data, input$var_tsproptest1, input$var_tsproptest2,
                   input$tsproptest_type)
})

d_tsproptestg <- eventReactive(input$submit_tsproptestg, {
  req(input$var_tsproptestg1)
  req(input$var_tsproptestg2)
  data <- final_split$train[, c(input$var_tsproptestg1, input$var_tsproptestg2)]
  xpl_ts_prop_grp(data, input$var_tsproptestg1, 
                  input$var_tsproptestg2,
                  input$tsproptestg_type)
})

output$tsproptest_out <- renderPrint({
    d_tsproptest()
})

output$tsproptestg_out <- renderPrint({
  d_tsproptestg()
})

tspropcalc <- eventReactive(input$submit_tspropcalc, {
  n1 <- input$n1_tspropcalc
  n2 <- input$n2_tspropcalc
  p1 <- input$prop_tspropcalc1
  p2 <- input$prop_tspropcalc2
  shiny::validate(
    shiny::need(xpl_is_whole(n1, 1) && xpl_is_whole(n2, 1),
      "Number of observations must be a whole number of at least 1."),
    shiny::need(xpl_is_number(p1) && p1 >= 0 && p1 <= 1 &&
        xpl_is_number(p2) && p2 >= 0 && p2 <= 1,
      "Proportions must be between 0 and 1."),
    shiny::need(!(p1 == p2 && p1 %in% c(0, 1)),
      "The test is undefined when both proportions are 0 or both are 1.")
  )
  xpl_ts_prop_calc(n1, n2, p1, p2, input$tspropcalc_type)
})

output$tspropcalc_out <- renderPrint({
  tspropcalc()
})
