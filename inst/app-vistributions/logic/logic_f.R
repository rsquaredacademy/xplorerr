output$f_shape <- renderPlot({
  shiny::validate(shiny::need(input$f_numdf >= 1, 'Numerator degrees of freedom must be at least 1.'))
  shiny::validate(shiny::need(input$f_dendf >= 1, 'Denominator degrees of freedom must be at least 1.'))
  vdist_f_plot(input$f_numdf, input$f_dendf, as.logical(input$f_norm))
})

output$fprob_plot <- renderPlot({
  shiny::validate(shiny::need(input$fprob_numdf >= 1, 'Numerator degrees of freedom must be at least 1.'))
  shiny::validate(shiny::need(input$fprob_dendf >= 1, 'Denominator degrees of freedom must be at least 1.'))
  vdist_f_prob(input$fprob_p, input$fprob_numdf, input$fprob_dendf, input$fprob_tail)
})

output$fperc_plot <- renderPlot({
  shiny::validate(shiny::need(input$fperc_numdf >= 1, 'Numerator degrees of freedom must be at least 1.'))
  shiny::validate(shiny::need(input$fperc_dendf >= 1, 'Denominator degrees of freedom must be at least 1.'))
  vdist_f_perc(input$fperc_p, input$fperc_numdf, input$fperc_dendf, input$fperc_tail)
})
