output$mult1 <- renderPrint({
	num_data <- xpl_factor_data(final_split$train)
  # validate(need(!is.null(dim(num_data)), 'Data must have at least 2 factor variables.'))
  if (ncol(num_data) < 2) {
    cat('Data must have at least 2 factor variables.\n')
  } else {
    ds_auto_freq_table(final_split$train)  
  }
})
