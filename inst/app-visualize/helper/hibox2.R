library(highcharter)

highbox <- function(data, y, x, col = 'blue',
                    xax_title = '', xax_title_align = 'center',
                    xax_title_col = 'black', title = '',
                    xax_title_ftype = 'italic', xax_title_fsize = '18px',
                    yax_title = '', yax_title_col = 'black', 
                    yax_title_ftype = 'italic', yax_title_fsize = '18px',
                    title_align = 'center', title_col = 'black', 
                    title_ftype = 'italic', title_size = '12px',
                    sub = '', sub_align = 'center', sub_col = 'black', 
                    sub_ftype = 'italic', sub_size = '12px') {
  
  da <- data %>%
    dplyr::select(dplyr::all_of(c(y, x)))
  
  colnames(da) <- c('y', 'x')
  
  h <- hc_box_series(da$y, da$x, col)
  
  h <- h %>%
    
    hc_xAxis(categories = levels(as.factor(da$x)),
             title = list(text = xax_title,
                          align = xax_title_align,
                          style = list(color = xax_title_col,
                                       fontWeight = xax_title_ftype,
                                       fontSize = xax_title_fsize))) %>%
    
    hc_yAxis(
             title = list(text = yax_title,
                          style = list(color = yax_title_col,
                                       fontWeight = yax_title_ftype,
                                       fontSize = yax_title_fsize)),
             opposite = FALSE) %>%
    
    hc_title(text = title,
             align = title_align,
             style = list(color = title_col,
                          fontWeight = title_ftype,
                          fontSize = title_size)) %>%
    
    hc_subtitle(text = sub,
                align = sub_align,
                style = list(color = sub_col,
                             fontWeight = sub_ftype,
                             fontSize = sub_size))
  
  h
  
}

# one box per group from grDevices::boxplot.stats() (the statistics
# highcharter's hcboxplot() used) plus one outlier point per value, built here
# because hcboxplot() is gone in highcharter 12.6.0 and data_to_boxplot()
# changed its arguments between versions
hc_box_series <- function(y, g, col) {
  g <- as.factor(g)
  groups <- levels(g)
  stats <- lapply(groups, function(lev) grDevices::boxplot.stats(y[!is.na(g) & g == lev]))

  boxes <- Map(function(lev, i, st) {
    s <- st$stats
    list(name = lev, x = i - 1, low = s[1], q1 = s[2], median = s[3],
         q3 = s[4], high = s[5])
  }, groups, seq_along(groups), stats)

  outliers <- unlist(Map(function(lev, i, st) {
    lapply(st$out, function(v) list(name = lev, x = i - 1, y = v))
  }, groups, seq_along(groups), stats), recursive = FALSE)

  h <- highchart() %>%
    hc_chart(type = "bar") %>%
    hc_xAxis(type = "category") %>%
    hc_plotOptions(series = list(marker = list(symbol = "circle"),
                                 showInLegend = FALSE)) %>%
    hc_add_series(type = "boxplot", data = unname(boxes), color = col,
                  id = "box")

  if (length(outliers) > 0) {
    h <- h %>%
      hc_add_series(type = "scatter", data = unname(outliers), color = col,
                    linkedTo = "box")
  }

  h
}
