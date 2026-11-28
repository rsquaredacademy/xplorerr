#' @title Visualization
#' @description Launches the visualizer app.
#' @examples
#' \dontrun{
#' app_visualizer()
#' }
#' @export
#'
app_visualizer <- function() {

	check_suggests(c('descriptr', 'dplyr', 'DT', 'ggplot2', 'haven',
		'highcharter', 'jsonlite', 'lubridate', 'magrittr', 'plotly', 'plotrix',
		'purrr', 'readr', 'readxl', 'scales', 'shinyBS', 'stringr', 'tibble',
		'tidyr'))

  message('Highcharts (www.highcharts.com) is a Highsoft software product which is not free for commercial and Governmental use')
  run_xplorerr_app('app-visualize')
}

#' @title Descriptive Statistics
#' @description Launches the descriptive statistics app.
#' @examples
#' \dontrun{
#' app_descriptive()
#' }
#' @export
#'
app_descriptive <- function() {

	check_suggests(c('descriptr', 'dplyr', 'DT', 'forcats', 'ggplot2', 'haven',
		'jsonlite', 'lubridate', 'magrittr', 'readr', 'readxl', 'rlang',
		'scales', 'shinyBS', 'stringr', 'tibble'))

  run_xplorerr_app('app-descriptr')

}

#' @title Visualize distributions
#' @description Launches app for visualizing probability distributions.
#' @examples
#' \dontrun{
#' app_vistributions()
#' }
#' @export
#'
app_vistributions <- function() {

	check_suggests(c('ggplot2', 'magrittr', 'shinyBS', 'shinycssloaders',
		'tibble', 'vistributions'))

  run_xplorerr_app('app-vistributions')

}


#' @title Inferential Statistics
#' @description Launches the inferential statistics app.
#' @examples
#' \dontrun{
#' app_inference()
#' }
#' @export
#'
app_inference <- function() {

	check_suggests(c('data.table', 'descriptr', 'dplyr', 'ggplot2', 'haven', 'inferr', 'jsonlite',
		'lubridate', 'magrittr', 'purrr', 'readr', 'readxl', 'rlang', 'scales',
		'shinyBS', 'stringr', 'tibble', 'tidyr'))

  run_xplorerr_app('app-inferr')

}

#' @title Linear Regression
#' @description Launches the linear regression app.
#' @examples
#' \dontrun{
#' app_linear_regression()
#' }
#' @export
#'
app_linear_regression <- function() {

	check_suggests(c('caret', 'descriptr', 'dplyr', 'ggplot2', 'haven', 'inferr',
		'jsonlite', 'lubridate', 'magrittr', 'olsrr', 'purrr', 'readr', 'readxl',
		'scales', 'shinyBS', 'stringr', 'tibble', 'tidyr'))

  run_xplorerr_app('app-olsrr')

}

#' @title Logistic Regression
#' @description Launches the logistic regression app.
#' @examples
#' \dontrun{
#' app_logistic_regression()
#' }
#' @export
#'
app_logistic_regression <- function() {

	check_suggests(c('blorr', 'car', 'caret', 'checkmate', 'cli', 'clisymbols',
		'crayon', 'descriptr', 'dplyr', 'e1071', 'ggplot2', 'glue', 'gridExtra', 'haven',
		'jsonlite', 'lubridate', 'magrittr', 'purrr', 'readr', 'readxl', 'rlang',
		'scales', 'shinyBS', 'stringr', 'tibble', 'tidyr'))

  run_xplorerr_app('app-blorr')

}

#' @title RFM Analysis
#' @description Launches the RFM analysis app.
#'
#' The RFM analysis in xplorerr is being succeeded by
#' \href{https://github.com/rsquaredacademy/shinyrfm}{shinyrfm}, a Shiny
#' module package for RFM analysis.
#'
#' @examples
#' \dontrun{
#' app_rfm_analysis()
#' }
#' @export
#'
app_rfm_analysis <- function() {

	check_suggests(c('descriptr', 'dplyr', 'DT', 'forcats', 'ggplot2', 'haven',
		'jsonlite', 'lubridate', 'magrittr', 'purrr',
		'readr', 'readxl', 'rfm', 'rlang', 'scales', 'shinyBS',
		'shinycssloaders', 'standby', 'stringr', 'tibble'))

  run_xplorerr_app('app-rfm')

}
