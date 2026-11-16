library(stringr)

    # the choices the Transform tab offers; a column whose class is not listed
    # would silently be converted to numeric (TRUE -> 1), so every class the
    # apps sample or upload can carry is represented here
    xpl_data_types <- c('numeric', 'factor', 'Date', 'character', 'integer', 'ordered', 'logical', 'POSIXct')

    xpl_default_data_type <- function(x) {
        hit <- intersect(class(x), xpl_data_types)
        if (length(hit) > 0) hit[1] else xpl_data_types[1]
    }

    output$trans_try <- renderUI({
        ncol <- as.integer(ncol(uploadata$t))

        lapply(1:ncol, function(i) {
          fluidRow(
            column(3,
              selectInput(paste0("n_col_", i), label = '', width = '150px',
                choices = names(uploadata$t)[i], selected  = names(uploadata$t)[i])
            ),
            column(3,
              textInput(paste0("new_name_", i),
                          label = '',  width = '150px',
                          value = names(uploadata$t)[i])
            ),
            column(3,
              selectInput(paste0("data_type_", i),
                          label = '',  width = '150px',
                          choices = xpl_data_types,
                          selected = xpl_default_data_type(uploadata$t[[i]]))
            ),
            column(3,
              conditionalPanel(condition = paste(paste0("input.data_type_", i), "== 'Date'"),
                  column(4, br(), tags$h5('Format')),
                  column(8,
                   selectInput(paste0("date_type_", i),
                          label = '',  width = '150px',
                          choices = c('%d %m %y', '%d %m %Y', '%y %m %d', '%Y %m %d', '%d %y %m', '%d %Y %m',
                              '%m %d %y', '%m %d %Y', '%y %d %m', '%Y %d %m', '%m %y %d', '%m %Y %d',
                              '%d/%m/%y', '%d/%m/%Y', '%y/%m/%d', '%Y/%m/%d', '%d/%y/%m', '%d/%Y/%m',
                              '%m/%d/%y', '%m/%d/%Y', '%y/%d/%m', '%Y/%d/%m', '%m/%y/%d', '%m/%Y/%d',
                              '%d-%m-%y', '%d-%m-%Y', '%y-%m-%d', '%Y-%m-%d', '%d-%y-%m', '%d-%Y-%m',
                              '%m-%d-%y', '%m-%d-%Y', '%y-%d-%m', '%Y-%d-%m', '%m-%y-%d', '%m-%Y-%d'
                          ),
                          selected = '%Y %m %d')
                  )
              )
            )
          )

        })
    })

    original <- reactive({
        uploadata$t
    })

    save_names <- reactive({
        names(original())
    })

    n <- reactive({
        length(original())
    })

    data_types <- reactive({
        ncol <- as.integer(ncol(uploadata$t))

        collect <- list(lapply(1:ncol, function(i) {
            input[[paste0("data_type_", i)]]
        }))

        colors <- unlist(collect)
    })

    new_names <- reactive({
        ncol <- as.integer(ncol(uploadata$t))

        collect <- list(lapply(1:ncol, function(i) {
            input[[paste0("new_name_", i)]]
        }))

        colors <- unlist(collect)
        colnames <- str_replace_all(colors, " ", "_")
    })

    # original <- reactive({
    #     data()
    # })

    # save_names <- reactive({
    #     names(original())
    # })

    # n <- reactive({
    #     length(original())
    # })

    # data_types <- reactive({
    #     ncol <- as.integer(ncol(data()))

    #     collect <- list(lapply(1:ncol, function(i) {
    #         input[[paste0("data_type_", i)]]
    #     }))

    #     colors <- unlist(collect)
    # })

    # new_names <- reactive({
    #     ncol <- as.integer(ncol(data()))

    #     collect <- list(lapply(1:ncol, function(i) {
    #         input[[paste0("new_name_", i)]]
    #     }))

    #     colors <- unlist(collect)
    #     colnames <- str_replace(colors, " ", "_")
    # })



        copy <- eventReactive(input$apply_changes, {
        out <- list()

        for (i in seq_len(n())) {

            x    <- original()[[save_names()[i]]]
            type <- data_types()[i]

            if (is.null(type) || !type %in% xpl_data_types) {
                type <- xpl_default_data_type(x)
            }

            if (identical(type, 'Date')) {
                format <- input[[paste0('date_type_', i)]]
                if (is.null(format) || !nzchar(format)) format <- '%Y %m %d'
                out[[i]] <- as.Date(x, format = format)
            } else {
                out[[i]] <- switch(
                    type,
                    POSIXct   = as.POSIXct(x),
                    numeric   = as.numeric(x),
                    factor    = as.factor(x),
                    ordered   = as.ordered(x),
                    character = as.character(x),
                    integer   = as.integer(x),
                    logical   = as.logical(x),
                    x
                )
            }

        }
        names(out) <- new_names()
        return(out)
        })

        final <- eventReactive(input$apply_changes, {
            data.frame(copy(), stringsAsFactors = F)
        })

observeEvent(input$apply_changes, {
  updateNavbarPage(session, 'mainpage', selected = 'tab_trans')
  updateNavlistPanel(session, 'navlist_trans', 'tab_selvar')
})
