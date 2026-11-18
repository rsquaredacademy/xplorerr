xpl_update_group_summary <- function(data) {
    fact_data <- xpl_factor_data(data)
    num_data <- xpl_numeric_data(data)

    if (ncol(fact_data) < 1) {
      updateSelectInput(session, inputId = "var_group", choices = '')
    } else {
      updateSelectInput(session, inputId = "var_group",
                      choices = names(fact_data))
    }

    if (ncol(num_data) < 1) {
        updateSelectInput(session, inputId = "var_grp_summary",
          choices = '', selected = '')
      } else {
        updateSelectInput(session, inputId = "var_grp_summary",
          choices = names(num_data), selected = names(num_data)[1])
      }
}

observeEvent(input$finalok, {
    xpl_update_group_summary(final_split$train)
})

observeEvent(input$submit_part_train_per, {
    xpl_update_group_summary(final_split$train)
})


# selected data
d_group_summary <- eventReactive(input$submit_gsummary, {
    data <- final_split$train
    group <- input$var_group
    summary <- input$var_grp_summary
    shiny::validate(need(!is.null(group) && nzchar(group) &&
      !is.null(summary) && nzchar(summary),
      "Select a grouping variable and numeric summary variable."))
    shiny::validate(need(all(c(group, summary) %in% names(data)),
      "Select a grouping variable and numeric summary variable."))
    shiny::validate(need(group != summary,
      "Select different grouping and summary variables."))
    shiny::validate(need(is.factor(data[[group]]) || is.character(data[[group]]),
      "The grouping variable must be categorical."))
    shiny::validate(need(is.numeric(data[[summary]]),
      "The summary variable must be numeric."))
    data[, c(group, summary), drop = FALSE]
})


gsummary_out <- eventReactive(input$submit_gsummary, {
  ko <- ds_group_summary(d_group_summary(),
                         !! sym(as.character(input$var_group)),
                         !! sym(as.character(input$var_grp_summary)))
  ko
})

g1_title <- eventReactive(input$submit_gsummary, {
  h3('Box Plot')
})

output$group1_title <- renderUI({
  g1_title()
})


output$group_summary <- renderPrint({
    gsummary_out()
})

output$box_group_summary <- renderPlot({
  plot(gsummary_out())
})
