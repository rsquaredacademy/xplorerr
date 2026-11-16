observe({

	updateSelectInput(session, inputId = "resp_bivar",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var_bivar",
    choices = names(final_split$train))

	updateSelectInput(session, inputId = "resp_woe",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var_woe",
    choices = names(final_split$train))

	updateSelectInput(session, inputId = "resp_woe2",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var_woe2",
    choices = names(final_split$train))

	updateSelectInput(session, inputId = "resp_segdist",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var_segdist",
    choices = names(final_split$train))

	updateSelectInput(session, inputId = "resp_2wayseg",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var1_2wayseg",
    choices = names(final_split$train))
	updateSelectInput(session, inputId = "var2_2wayseg",
    choices = names(final_split$train))

})

bivar <- eventReactive(input$submit_bivar, {
	do.call(blorr::blr_bivariate_analysis,
		c(list(data = final_split$train,
		       response = as.name(as.character(input$resp_bivar))),
		  lapply(as.character(input$var_bivar), as.name)))
})

woe_iv <- eventReactive(input$submit_woe, {
	blorr::blr_woe_iv(data = final_split$train,
		predictor = input$var_woe, response = input$resp_woe)
})

woe_iv_2 <- eventReactive(input$submit_woe2, {
	do.call(blorr::blr_woe_iv_stats,
		c(list(data = final_split$train,
		       response = as.name(as.character(input$resp_woe2))),
		  lapply(as.character(input$var_woe2), as.name)))
})

seg_dist <- eventReactive(input$submit_segdist, {
	do.call(blorr::blr_segment_dist,
		list(data      = final_split$train,
		     response  = as.name(as.character(input$resp_segdist)),
		     predictor = as.name(as.character(input$var_segdist))))
})

twowayseg <- eventReactive(input$submit_2wayseg, {
	do.call(blorr::blr_segment_twoway,
		list(data       = final_split$train,
		     response   = as.name(as.character(input$resp_2wayseg)),
		     variable_1 = as.name(as.character(input$var1_2wayseg)),
		     variable_2 = as.name(as.character(input$var2_2wayseg))))
})

output$bivar_out <- renderPrint({
	bivar()
})

output$woe_out <- renderPrint({
	woe_iv()
})

output$woe2_out <- renderPrint({
	woe_iv_2()
})

output$segdist_out <- renderPrint({
	seg_dist()
})

output$segdist_plot <- renderPlot({
	plot(seg_dist())
})

output$twowayseg_out <- renderPrint({
	twowayseg()
})
