bibar <- function(data, x, y, horizontal = FALSE, stacked = FALSE) {

	da <- data %>%
	  dplyr::select(dplyr::all_of(c(x, y))) %>%
	  table()

	xcat <- rownames(da)

	types <- seq_len(ncol(da))

  if (horizontal) {

    h <- highchart() %>%
		  hc_chart(type = 'bar') %>%
		  hc_xAxis(categories = xcat) 

		if (stacked) {

      h <- h %>%
        hc_plotOptions(bar = list(stacking = 'normal'))

		}

  } else {

		h <- highchart() %>%
		  hc_chart(type = 'column') %>%
		  hc_xAxis(categories = xcat) 

		if (stacked) {

      h <- h %>%
        hc_plotOptions(column = list(stacking = 'normal'))  	

		}

  }


	for (i in types) {
	  h <- h %>%
	    hc_add_series(data = as.vector(da[, i]),
	                  name = colnames(da)[i])
	}

	h

}
