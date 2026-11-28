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


observe({
  if (isTRUE(input$resreg_use_prev)) {
    # a submitted formula that fails to fit must not end the session (rx6 Y1)
    k <- tryCatch(all_use_n(), error = function(e) NULL)
    req(k)
    data <- eval(k$call$data, environment(formula(k)))
  } else {
    data <- final_split$train
  }
  choices <- names(data)
  selected <- input$resreg_var
  if (!length(selected) || !selected %in% choices) selected <- choices[1]
  updateSelectInput(session, "resreg_var", choices = choices, selected = selected)
})


d_resreg_mod <- eventReactive(input$submit_resreg_plot, {
  if(input$resreg_use_prev) {
    k <- all_use_n()
    data <- eval(k$call$data, environment(formula(k)))
  } else {
    data <- final_split$train
    k <- lm(stats::as.formula(input$resreg_fmla), data = data)
  }
  shiny::validate(need(input$resreg_var %in% names(data),
    "Select a regressor from the model's retained training data."))
  # align the supplied data to the rows actually used by the fit (dropped NAs)
  data <- as.data.frame(data)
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


