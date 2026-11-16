output$chisq_shape <- renderPlot({
  shiny::validate(shiny::need(input$chisq_df >= 1, 'Degrees of freedom must be at least 1.'))
  vdist_chisquare_plot(input$chisq_df, as.logical(input$chisq_norm))
})

output$chiprob_plot <- renderPlot({
  shiny::validate(shiny::need(input$chiprob_df >= 1, 'Degrees of freedom must be at least 1.'))
  vdist_chisquare_prob(input$chiprob_p, input$chiprob_df, input$chiprob_tail)
})

output$chiperc_plot <- renderPlot({
  shiny::validate(shiny::need(input$chiperc_df >= 1, 'Degrees of freedom must be at least 1.'))
  print(vdist_chisquare_perc(input$chiperc_p, input$chiperc_df, input$chiperc_tail))
})
