# apply the filter without eval(parse()) so that non-syntactic column names
# and typed values (Date, factor labels, logical) work
xpl_coerce_filter_value <- function(value, x) {
  value <- trimws(as.character(value))
  shiny::validate(need(length(value) == 1L, "Enter one filter value."))
  if (is.factor(x) || is.character(x)) return(value)
  if (inherits(x, "Date") || inherits(x, "POSIXt")) {
    is_date <- inherits(x, "Date")
    pattern <- if (is_date) "^[0-9]{4}-[0-9]{2}-[0-9]{2}$" else
      "^[0-9]{4}-[0-9]{2}-[0-9]{2}([ T][0-9]{2}:[0-9]{2}(:[0-9]{2}(\\.[0-9]+)?)?)?$"
    message <- if (is_date) "Enter a valid date as YYYY-MM-DD." else
      "Enter a valid date/time as YYYY-MM-DD HH:MM:SS in the column's time zone."
    shiny::validate(need(grepl(pattern, value), message))
    parsed <- tryCatch(suppressWarnings({
      if (is_date) as.Date(value, format = "%Y-%m-%d") else {
        tz <- attr(x, "tzone")
        if (is.null(tz) || !length(tz) || is.na(tz[1])) tz <- ""
        stamp <- gsub("T", " ", value, fixed = TRUE)
        fmt <- if (nchar(stamp) == 10L) "%Y-%m-%d" else
          if (nchar(stamp) == 16L) "%Y-%m-%d %H:%M" else "%Y-%m-%d %H:%M:%OS"
        as.POSIXct(stamp, format = fmt, tz = tz[1])
      }
    }), error = function(e) NA)
    # Some platforms normalize impossible dates (e.g. February 30).
    valid <- length(parsed) == 1L && !is.na(parsed) &&
      identical(format(parsed, "%Y-%m-%d"), substr(value, 1, 10))
    shiny::validate(need(valid, message))
    return(parsed)
  }
  if (is.numeric(x)) {
    num <- suppressWarnings(as.numeric(value))
    shiny::validate(need(length(num) == 1L && is.finite(num), "Please enter a numeric value."))
    return(num)
  }
  if (is.logical(x)) {
    lgl <- suppressWarnings(as.logical(value))
    shiny::validate(need(!is.na(lgl), "Please enter TRUE or FALSE."))
    return(lgl)
  }
  value
}

xpl_filter_rows <- function(data, col, op, value) {
  x <- data[[col]]
  # only the comparison operators offered in the UI; the value comes from the
  # browser, so never look up an arbitrary function name
  ops <- list("<" = `<`, ">" = `>`, "<=" = `<=`, ">=" = `>=`, "==" = `==`)
  if (!is.character(op) || length(op) != 1L || !op %in% names(ops)) {
    return(data)
  }
  v <- xpl_coerce_filter_value(value, x)
  keep <- ops[[op]](x, v)
  keep[is.na(keep)] <- FALSE
  data[keep, , drop = FALSE]
}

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
  col <- input$dplyr_filter
  op <- input$dplyr_filt_op
  if (length(col) != 1L || !col %in% names(filt_data$p)) return()
  if (length(op) != 1L || !op %in% c("<", ">", "<=", ">=", "==")) return()
  # Failed coercion leaves the previous data intact and keeps the session live.
  tryCatch({
    filtered <- xpl_filter_rows(filt_data$p, col, op, input$dplyr_filt_val)
    filt_data$p <- filtered
  }, shiny.silent.error = function(e) {
    showNotification(conditionMessage(e), type = "error")
  })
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