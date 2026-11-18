# Validation data for the blorr procedures.
# Training validation uses the retained raw fitted rows, including columns
# referenced by function terms; test validation requires a nonempty set.
# blorr's explicit-data path cannot look up a transformed response, so test
# validation rejects that case instead of falling back to training data.
validation_data <- function(model, use_test) {

  if (!isTRUE(use_test)) {
    # Keep blorr's model-frame path for transformed responses, which its
    # explicit-data interface cannot address. Ordinary responses need raw
    # predictors, since predict() re-evaluates log(), factor(), etc.
    if (!is.name(formula(model)[[2]])) return(NULL)
    train <- as.data.frame(eval(model$call$data, environment(formula(model))))
    used <- match(rownames(model.frame(model)), rownames(train))
    return(train[used, , drop = FALSE])
  }

  test <- final_split$test

  shiny::validate(need(!is.null(test) && nrow(test) > 0,
    'No test data available. Partition the data and click Partition before selecting "Use test data".'))

  namu <- formula(model)[[2]]
  resp_name <- deparse(namu)

  if (!resp_name %in% names(test)) {
    # blorr's explicit-data path looks the response up with as.character() on
    # the response call, which cannot address a transformed response
    shiny::validate(need(is.name(namu),
      'Test-data validation is not available for a transformed response. Use training data or refit with a simple response variable.'))
    test[[resp_name]] <- eval(namu, test, environment(formula(model)))
  }

  test
}

conf_result <- eventReactive(input$submit_conf, {
  
  if (input$conf_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$conf_fmla), data = data, family = binomial(link = "logit"))
  }

  out <- blr_confusion_matrix(k, cutoff = input$conf_cutoff,
    data = validation_data(k, input$conf_use_test_data))

  return(out)
  
})

confusion_title <- eventReactive(input$submit_conf, {
  column(12, align = 'center', h4('Confusion Matrix & Model Performance Measures'))
})

output$conf_title <- renderUI({
  confusion_title()
})


output$conf_out <- renderPrint({
  conf_result()
})


# hosmer lemeshow test
hoslem_result <- eventReactive(input$submit_hoslem, {

  if (input$hoslem_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$hoslem_fmla), data = data, family = binomial(link = "logit"))
  }

  out <- blr_test_hosmer_lemeshow(k,
    data = validation_data(k, input$hoslem_use_test_data))

  return(out)

})

output$hoslem_out <- renderPrint({
  hoslem_result()
})

# gains chart and roc curve
lift_result <- eventReactive(input$submit_lift, {

  if (input$lift_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$lift_fmla), data = data, family = binomial(link = "logit"))
  }

  out <- blr_gains_table(k, data = validation_data(k, input$lift_use_test_data))

  return(out)

})

gains_title <- eventReactive(input$submit_lift, {
  column(12, align = 'center', h4('Gains Table & Lift Chart'))
})

output$lift_title <- renderUI({
  gains_title()
})

output$gains_table_out <- renderPrint({
  lift_result()
})

output$lift_out <- renderPlot({
	plot(lift_result())
})

# ROC curve
roc_result <- eventReactive(input$submit_roc, {

  if (input$roc_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$roc_fmla), data = data, family = binomial(link = "logit"))
  }

  out <- blr_gains_table(k, data = validation_data(k, input$roc_use_test_data))

  return(out)

})


output$roc_out <- renderPlot({
	blr_roc_curve(roc_result())
})

# KS chart
ks_result <- eventReactive(input$submit_ks, {

  if (input$ks_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$ks_fmla), data = data, family = binomial(link = "logit"))
  }

  out <- blr_gains_table(k, data = validation_data(k, input$ks_use_test_data))

  return(out)

})


output$ks_out <- renderPlot({
	blr_ks_chart(ks_result())
})


# lorenz curve
lorenz_result <- eventReactive(input$submit_lorenz, {

  if (input$lorenz_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$lorenz_fmla), data = data, family = binomial(link = "logit"))
  }

  blorr::blr_lorenz_curve(k,
    data = validation_data(k, input$lorenz_use_test_data), print_plot = FALSE)

})

output$lorenz_out <- renderPlot({
  print(lorenz_result())
})
