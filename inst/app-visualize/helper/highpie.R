highpie <- function(data, column) {
  
  da <- data %>%
    dplyr::select(dplyr::all_of(column)) %>%
    dplyr::pull(1) %>%
    as.factor() 
  
  freq <- da %>%
    table() %>%
    as.vector()
  
  labels <- da %>%
    levels()
  
  highchart() %>%
    hc_chart(type = 'pie') %>%
    hc_add_series(data = list_parse(data.frame(name = labels, y = freq)),
                  name = "Pie", colorByPoint = TRUE, 
                  type = "pie")
  
}
