d_cprp_mod <- eventReactive(input$submit_cprp_plot, {
  if(input$cprp_use_prev) {
    ols_plot_comp_plus_resid(all_use_n())
  } else {
    k <- lm(stats::as.formula(input$cprp_fmla), data = final_split$train)
    ols_plot_comp_plus_resid(k)
  }
})

output$cprplot <- renderPlot({
  d_cprp_mod()
})


# added variable plot
d_diag_advar <- eventReactive(input$submit_avplot, {
  if (input$advar_use_prev) {
    model <- all_use_n()
  } else {
    model <- lm(stats::as.formula(input$avplot_fmla), data = final_split$train)
  }

  shiny::validate(need(ncol(model.matrix(model)) - attr(terms(model), "intercept") >= 2L,
    "The model must have at least two predictors to construct an added variable plot."))
  ols_plot_added_variable(model)
})

output$avplot <- renderPlot({
  print(d_diag_advar())
})


observeEvent(input$button_split_no, {
    updateSelectInput(session,
                      inputId = "resreg_var",
                      choices = names(final_split$train))
})

observeEvent(input$submit_part_train_per, {
    updateSelectInput(session,
                      inputId = "resreg_var",
                      choices = names(final_split$train))
})


d_resreg_mod <- eventReactive(input$submit_resreg_plot, {
  if(input$resreg_use_prev) {
    k <- all_use_n()
  } else {
    k <- lm(stats::as.formula(input$resreg_fmla), data = final_split$train)
  }
  # align the supplied data to the rows actually used by the fit (dropped NAs)
  data <- as.data.frame(final_split$train)
  used <- match(rownames(model.frame(k)), rownames(data))
  data <- data[used, , drop = FALSE]
  rvsr_plot_shiny(k, data, as.character(input$resreg_var))
})



# d_resreg <- eventReactive(input$submit_resreg_plot, {
#   # validate(need((input$resreg_var != ''), 'Please select a variable.'))
#     data <- tibble::as_data_frame(final_split$train[, c(input$resreg_var)])
#     data
# })

output$rvsrplot <- renderPlot({
  d_resreg_mod()
})


