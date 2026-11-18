# one fitted model per submitted regression; every tab reuses this fit.
# bind to Submit, not to the formula value: an unsubmitted formula edit must
# be ignored, but Submit must refit even when the formula text is unchanged
# (for example after changing the training partition).
model <- eventReactive(input$submit_regress, {
  req(input$regress_fmla)
  # Retain the submitted raw columns for prediction with function terms.
  train_data <- final_split$train
  glm(stats::as.formula(input$regress_fmla), data = train_data,
    family = binomial(link = "logit"))
})

# display the same cached fit used downstream
d_regress <- reactive({
  blr_regress(model())
})

r1_title <- eventReactive(input$submit_regress, {
  column(12, align = 'center', h4('Regression Result'))
})

output$reg1_title <- renderUI({
  r1_title()
})

# blorr 0.3.2 labels the three association cells "%" but prints the proportions
# (0.9838 where the value is 98.38%). Scale those three cells by 100 for display
# only; every number still comes from the blorr object and the other cells
# (pairs, Somers' D, gamma, tau-a, c) are printed unchanged. A later blorr that
# prints percentages itself would already exceed 1, so those values are kept.
regress_display <- function(x) {
  pct <- c("concordance", "discordance", "tied")
  value <- x$blr_cord[pct]
  if (all(unlist(value, use.names = FALSE) <= 1)) {
    x$blr_cord[pct] <- value * 100
  }
  x
}

output$regress_out <- renderPrint({
    print(regress_display(d_regress()))
})


# model fit statistics
result <- eventReactive(input$submit_mfs, {
  if (input$mfs_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$mfs_fmla), data = data, family = binomial(link = "logit"))
  }
  return(blorr::blr_model_fit_stats(k))
})

output$mfs <- renderPrint({
  result()
})


# multiple model fit statistics
mmfs_result <- eventReactive(input$submit_mmfs, {
  data <- final_split$train
  m1 <- glm(stats::as.formula(input$mmfs_fmla_1), data = data, family = binomial(link = "logit"))
  m2 <- glm(stats::as.formula(input$mmfs_fmla_2), data = data, family = binomial(link = "logit"))
  blorr::blr_multi_model_fit_stats(m1, m2)
})

output$mmfs <- renderPrint({
  mmfs_result()
})
