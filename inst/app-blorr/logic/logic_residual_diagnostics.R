# TODO(blorr >= 0.3.3): restore the delta-deviance (DIFDEV) panels. blorr 0.3.2
# computes DIFDEV incorrectly (fixed on blorr develop for 0.3.3), so until xplorerr
# can require blorr >= 0.3.3 these views show every blorr panel except DIFDEV.
# No blorr maths is copied: the remaining panels are blorr's own plots.
xpl_without_difdev <- function(plots, ncol = 2) {
  keep <- plots[!grepl("difdev", names(plots))]
  gridExtra::grid.arrange(grobs = keep, ncol = ncol)
}

# influence diagnostics
infl_result <- eventReactive(input$submit_infl, {
  if (input$infl_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$infl_fmla), data = data, family = binomial(link = "logit"))
  }
  return(k)
})


output$infl_out <- renderPlot({
	xpl_without_difdev(blorr::blr_plot_diag_influence(infl_result(), print_plot = FALSE))
})

# leverage diagnostics
lev_result <- eventReactive(input$submit_lev, {
  if (input$lev_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$lev_fmla), data = data, family = binomial(link = "logit"))
  }
  return(k)
})


output$lev_out <- renderPlot({
	xpl_without_difdev(blorr::blr_plot_diag_leverage(lev_result(), print_plot = FALSE))
})

# fit diagnostics
fit_result <- eventReactive(input$submit_fit, {
  if (input$fit_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$fit_fmla), data = data, family = binomial(link = "logit"))
  }
  return(k)
})


output$fit_out <- renderPlot({
	xpl_without_difdev(blorr::blr_plot_diag_fit(fit_result(), print_plot = FALSE))
})


# fit diagnostics
dfbetas_result <- eventReactive(input$submit_dfbetas, {
  if (input$dfbetas_use_prev) {
    k <- model()
  } else {
    data <- final_split$train
    k <- glm(stats::as.formula(input$dfbetas_fmla), data = data, family = binomial(link = "logit"))
  }
  return(k)
})


output$dfbetas_out <- renderPlot({
	blorr::blr_plot_dfbetas_panel(dfbetas_result())
})