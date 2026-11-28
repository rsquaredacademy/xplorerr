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

# blorr 0.3.2 prints the segment tables with the internal name "pred", the
# factor's integer codes instead of its levels, and the response/predictor-one
# names as the two-way headers. Build both displays from the returned object's
# own fields; the counts and event rates stay exactly blorr's values, while the
# n% / 1s% fraction columns are shown on the percentage scale their labels
# promise (blorr stores those fractions already rounded to two decimals).
segment_percent <- function(x) {
	if (all(x <= 1)) x * 100 else x
}

segdist_display <- function(x, predictor) {
	tab <- x$dist_table
	out <- data.frame(
		as.character(tab$variable),
		tab$n,
		tab[["1s"]],
		segment_percent(tab[["n%"]]),
		segment_percent(tab[["1s%"]]),
		check.names = FALSE
	)
	names(out) <- c(predictor, "n", "1s", "n%", "1s%")
	out
}

twoway_display <- function(x) {
	tab  <- x$twoway_segment
	# blorr 0.3.2 stores response, variable 1 (rows), variable 2 (columns); a
	# later blorr may drop the response name
	vars <- x$varnames
	if (length(vars) > 2) vars <- vars[2:3]
	names(dimnames(tab)) <- vars[1:2]
	tab
}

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
	cat("Event Segmentation\n\n")
	print(segdist_display(seg_dist(), as.character(input$var_segdist)),
	      row.names = FALSE)
})

output$segdist_plot <- renderPlot({
	plot(seg_dist(), title = as.character(input$var_segdist))
})

output$twowayseg_out <- renderPrint({
	print(twoway_display(twowayseg()))
})
