# one fitted model per submitted regression; every tab reuses this fit.
# bind to Submit, not to the formula value: an unsubmitted formula edit must
# be ignored, but Submit must refit even when the formula text is unchanged
# (for example after changing the training partition).
model <- eventReactive(input$submit_regress, {
  req(input$regress_fmla)
  # Keep the submitted data in the formula's environment. olsrr diagnostics
  # may inspect the previous fit after the user edits the training data.
  train_data <- final_split$train
  lm(stats::as.formula(input$regress_fmla), data = train_data)
})

d_regress <- reactive({
  ols_regress(model())
})

r1_title <- eventReactive(input$submit_regress, {
  column(12, align = 'center', h4('Regression Result'))
})

output$reg1_title <- renderUI({
  r1_title()
})

output$regress_out <- renderPrint({
    d_regress()
})


# main regression
all_use_n <- reactive({
  model()
})
