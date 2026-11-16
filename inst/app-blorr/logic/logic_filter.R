filt_ui <- eventReactive(input$button_filt_yes, {

	fluidRow(

		column(12, align = 'center',
					selectInput(
						inputId = 'dplyr_filter',
						label = 'Filter:',
						choices = '',
						selected = '',
						width = '120px'
					)
				),

				column(12, align = 'center',
					selectInput(
						inputId = 'dplyr_filt_op',
						label = 'Select Operator',
						choices = c('<', '>', '<=', '>=', '=='),
						selected = '',
						width = '120px'
					)
				),

				column(12, align = 'center',
					textInput(
						inputId = 'dplyr_filt_val',
						label = 'Value',
						value = '20',
						width = '120px'
					)
				),

		column(12, align = 'center',
	        br(),
	        br(),
	        actionButton(inputId = 'submit_dply_filt', label = 'Filter', width = '120px', icon = icon('check')),
	        bsTooltip("submit_dply_filt", "Click here to filter data.",
	                      "bottom", options = list(container = "body"))
	      )
	)	

})

output$filt_render <- renderUI(
	filt_ui()
)

observeEvent(input$button_filt_yes, {
	updateSelectInput(
  	session,
    inputId = "dplyr_filter",
    choices = names(final_sel$a),
    selected = names(final_sel$a)
  )
})

observeEvent(input$submit_dply_selvar, {
	updateSelectInput(
  	session,
    inputId = "dplyr_filter",
    choices = names(finalsel()),
    selected = names(finalsel())
  )
})



filt_data <- reactiveValues(p = NULL)

observeEvent(input$submit_dply_selvar, {
  filt_data$p <- final_sel$a
})

observeEvent(input$button_filt_yes, {
  filt_data$p <- final_sel$a
})

observeEvent(input$submit_dply_filt, {

  data <- filt_data$p
  var  <- input$dplyr_filter
  op   <- input$dplyr_filt_op
  val  <- input$dplyr_filt_val

  req(var %in% names(data))

  x <- data[[var]]

  if (is.numeric(x)) {
    val <- suppressWarnings(as.numeric(val))
    if (is.na(val)) {
      showNotification('Please enter a numeric value.', type = 'error')
      return()
    }
  } else {
    val <- as.character(val)
  }

  keep <- switch(op,
    '<'  = x <  val,
    '>'  = x >  val,
    '<=' = x <= val,
    '>=' = x >= val,
    '==' = x == val,
    rep(TRUE, length(x))
  )

  keep[is.na(keep)] <- FALSE
  filt_data$p <- data[keep, , drop = FALSE]

})

observeEvent(input$button_filt_no, {
	filt_data$p <- final_sel$a
})

observeEvent(input$button_filt_no, {
	updateNavbarPage(session, 'mainpage', selected = 'tab_scr')
  updateNavlistPanel(session, 'navlist_trans', 'tab_screen')
})


filttrans <- eventReactive(input$button_filt_yes, {
	
	fluidRow(
			            	
		column(6, align = 'left',
			actionButton(inputId='filt2dvarsel', label="Select Variables", icon = icon("long-arrow-left"))
		),

		column(6, align = 'right',
			actionButton(inputId='filt2screen', label="Screen Data", icon = icon("long-arrow-right"))
		)

	)

})

output$filt_trans <- renderUI({
	filttrans()
})

observeEvent(input$filt2dvarsel, {
  updateNavbarPage(session, 'mainpage', selected = 'tab_trans')
  updateNavlistPanel(session, 'navlist_trans', 'tab_selvar')
})

observeEvent(input$filt2screen, {
  updateNavbarPage(session, 'mainpage', selected = 'tab_scr')
  updateNavlistPanel(session, 'navlist_trans', 'tab_screen')
})


# filtered <- eventReactive(input$submit_dply_filt, {
#   k <- final_sel() %>%
#     filter_(paste(input$dplyr_filter, input$dplyr_filt_op, input$dplyr_filt_val))
#   k
#   # k <- filter_(final_sel(), paste(input$dplyr_filter, input$dplyr_filt_op, input$dplyr_filt_val))
#   # k
# })