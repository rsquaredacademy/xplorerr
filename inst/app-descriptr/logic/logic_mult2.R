output$mult2 <- renderPrint({
	num_data <- xpl_factor_data(final_split$train)
  # validate(need(!is.null(dim(num_data)), 'Data must have at least 3 factor variables.'))
  if (ncol(num_data) < 3) {
    cat('Data must have at least 3 factor variables.\n')
  } else {
    ds_auto_cross_table(final_split$train)  
  }
})
