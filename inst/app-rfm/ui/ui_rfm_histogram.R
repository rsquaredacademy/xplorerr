tabPanel('Histogram', value = 'tab_rfm_histogram',

	fluidPage(

		fluidRow(
      column(6, align = 'left',
        h4('Histograms'),
        p("Histograms of recency, frequency and monetary value.")
      )
    ),

    hr(),

		fluidRow(

			column(2),
			column(3, align = 'right',
				selectInput('rfm_hist_metric', 'Metric',
					choices = c('recency', 'frequency', 'monetary'),
					selected = 'recency', width = '150px')
			),
			column(5),
			column(2)

		),

		fluidRow(

			br(),
			br(),
			column(2),
			column(8, align = 'center',
				plotOutput('plot_histogram', height = '500px')
			),
			column(2)

		)

	)

)

