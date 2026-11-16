regress_fmla <- reactiveVal(NULL)

observeEvent(input$submit_regress, {
  regress_fmla(input$regress_fmla)
})

# one fitted model per submitted regression; every tab reuses this fit
model <- eventReactive(regress_fmla(), {
  req(regress_fmla())
  data <- final_split$train
  lm(regress_fmla(), data = data)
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
