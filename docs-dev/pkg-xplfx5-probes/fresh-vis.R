scratch <- normalizePath('.pkg-xplfx5-tmp', winslash='/')
.libPaths(c(file.path(scratch,'lib'),file.path(Sys.getenv('TEMP'),'xplrx4cl/lib'),.libPaths()))
app <- file.path(scratch,'current/inst/app-visualize')
setwd(app)
for(e in parse('server.R')) if(is.call(e) && identical(e[[1]],as.name('library'))) suppressPackageStartupMessages(eval(e,globalenv()))
grDevices::pdf(NULL)
input_calls <- c("selectInput","numericInput","textInput","checkboxInput","radioButtons","sliderInput","colourInput","selectizeInput","textAreaInput")
defaults <- list(); selectors <- character()
walk <- function(e) {
  if (!is.call(e)) return()
  fn <- sub("^.*::", "", deparse(e[[1]])[1])
  a <- as.list(e)[-1]
  if (fn %in% input_calls) {
    nm <- names(a); if (is.null(nm)) nm <- rep("", length(a))
    pos <- a[nm == ""]
    id <- if (!is.null(a$inputId)) a$inputId else pos[[1]]
    if (is.character(id)) {
      ev <- function(x) tryCatch(eval(x, baseenv()), error = function(err) NULL)
      v <- NULL
      if (fn %in% c("selectInput","radioButtons","selectizeInput")) {
        v <- ev(a$selected); ch <- ev(if (!is.null(a$choices)) a$choices else if (length(pos) >= 3) pos[[3]])
        if ((is.null(v) || identical(v, "")) && length(ch)) v <- unname(unlist(ch))[1]
        if (!is.null(v)) v <- as.character(v)
      } else if (fn == "checkboxInput") v <- if (is.null(a$value)) FALSE else ev(a$value)
      else if (fn == "sliderInput") v <- ev(a$value)
      else v <- ev(if (!is.null(a$value)) a$value else if (length(pos) >= 3) pos[[3]])
      if (!is.null(v) && length(v)) defaults[[id]] <<- v
    }
  }
  if (fn %in% c("updateSelectInput","updateSelectizeInput")) { id <- a$inputId; if (is.character(id)) selectors <<- c(selectors, id) }
  for (i in seq_along(e)) { x <- e[[i]]; if (!missing(x)) walk(x) }
}
for (f in list.files("ui", full.names = TRUE)) for (e in parse(f)) walk(e)
tabs <- c('bar','bar2','box','box2','hist','line','pie','pie3d','scatter',
  'gbar','gbar2','gbox','gbox2','ghist','gline','gline2','gscatter','gpie',
  'bar_plot_1','bar_plot_2','box_plot_1','box_plot_2','hist_prh','line_prh','pie_prh','scatter_prh')
only <- commandArgs(TRUE)
if(length(only)) tabs <- intersect(tabs,only)
base_defaults <- defaults
records <- list()
record <- function(tab, option, status, note = '') {
  records[[length(records)+1L]] <<- data.frame(app='visualize', tab=tab, option=option, status=status, note=note)
}
eq <- function(got, expected, label) {
  good <- isTRUE(all.equal(got, expected, check.attributes=FALSE))
  record(tab, paste(dataset,label), if (good) 'OK' else 'WRONG',
    if (good) 'values equal base R' else paste(capture.output(all.equal(got,expected)),collapse=' '))
}
for (dataset in c('sample','negative-reversed')) {
  d <- descriptr::mtcarz
  if (dataset != 'sample') { d <- d[nrow(d):1, ]; d$mpg <- d$mpg - 25 }
  for (tab in tabs) {
    cat(dataset, tab, '\n')
    file <- file.path('logic', paste0('logic_',tab,'.R'))
    src <- paste(grep('^\\s*#',readLines(file),invert=TRUE,value=TRUE), collapse='\n')
    ids <- unique(sub('output\\$', '', regmatches(src,gregexpr('output\\$[A-Za-z0-9_]+(?=\\s*<-\\s*([A-Za-z0-9.]+::)?(renderPlot|renderPlotly|renderHighchart))',src,perl=TRUE))[[1]]))
    vals <- modifyList(base_defaults, list(
      ubar_select='cyl', bar2_select_x='cyl', bar2_select_y='am',
      ubox_select='mpg', bbox_select_x='cyl', bbox_select_y='mpg',
      hist_select='mpg', line_select_x='wt', line_select_y='mpg',
      scatter_select_x='wt', scatter_select_y='mpg', pie_select='cyl',pie_label='cyl',pie3_select='cyl',pie3_label='cyl',
      gbar_select_x='cyl',gbar2_select_x='cyl',gbar2_select_y='am',
      gbox_select_x='mpg',gbox2_select_x='cyl',gbox2_select_y='mpg', ghist_select_x='mpg',gpie_select_x='cyl',
      gline_select_x='wt',gline_y='mpg',gline2_select_x='wt',gline2_y='mpg',gline2_group='cyl',
      gline2_col='cyl',gline2_ltype='cyl',gline2_size='cyl',
      gscatter_select_x='wt',gscatter_select_y='mpg',gaes_color='cyl',gaes_shape='am',gaes_size='hp',
      barly1_select_x='cyl',hibar1_select_x='cyl',barly2_select_x='cyl',barly2_select_y='am',hibar2_select_x='cyl',hibar2_select_y='am',
      boxly1_select_x='mpg',boxly2_select_x='cyl',boxly2_select_y='mpg',hibox_select_x='mpg',hibox2_select_x='cyl',hibox2_select_y='mpg',
      histly_select_x='mpg',hihist_select_x='mpg',linely_select_x='wt',linely_select_y='mpg',hiline_select_x='wt',hiline_select_y='mpg',
      piely_select_x='cyl',hipie_select_x='cyl',scatly_select_x='wt',scatly_select_y='mpg',hiscat_select_x='wt',hiscat_select_y='mpg',
      ncolbar=0,nborbar=0,nbarlabel=0,nbarwidth=0,ncolbar2=0,nborbar2=0,nbarlabel2=0,nbarwidth2=0,
      ncolbox2=0,nborbox2=0,nbox2label=0,ncolhist=0,nborhist=0,ncolpie=0,npielabel=0,ncolpie3=0,npie3label=0,nlabpospie3=0,
      nlines=0,extra_p='FALSE',leg_yn='FALSE',bar2_leg_yn='FALSE',bbox_leg_yn='FALSE',hist_leg_yn='FALSE',line_leg_yn='FALSE',
      nbins=5,bin_opt='Bins',bin_intervals=1,`n_bin_int 1`=min(d$mpg),`n_bin_int 2`=max(d$mpg),
      x_range_min=min(d$wt),x_range_max=max(d$wt),y_range_min=min(d$mpg),y_range_max=max(d$mpg),
      y_range_min_l=min(d$mpg),y_range_max_l=max(d$mpg),
      gx_range_min=min(d$wt),gx_range_max=max(d$wt),gy_range_min=min(d$mpg),gy_range_max=max(d$mpg),
      gboxy_range_min=min(d$mpg),gboxy_range_max=max(d$mpg),gbox2y_range_min=min(d$mpg),gbox2y_range_max=max(d$mpg),
      gliney_range_min=min(d$mpg),gliney_range_max=max(d$mpg),gline2y_range_min=min(d$mpg),gline2y_range_max=max(d$mpg),
      gbary_range_min=0,gbary_range_max=32,gbar2y_range_min=0,gbar2y_range_max=32,
      ghisty_range_min=0,ghisty_range_max=32))
    srv <- function(input,output,session) {
      final_split <- reactiveValues(train=d,test=NULL)
      filt_data <- reactiveValues(p=d)
      final_sel <- reactiveValues(a=d)
      data <- reactive(d)
      source(file,local=TRUE)
      captured <- new.env(parent=emptyenv())
      wrap <- function(fn) { force(fn); function(...) {
        p <- fn(...)
        id <- shiny::getCurrentOutputInfo()$name
        if (length(id)) captured[[id]] <- p
        p
      }}
      for (nm in c('ggbar1','ggbibar','ggbar','ggbar2','ggbox1','ggbox2','gghist','ggline','ggline2','ggpie','gscatter',
        'barly1','barly2','highbar','bibar','boxly1','boxly2','highbox','histly','highist','linely','highline','piely','highpie','scatterly','hscatter')) {
        if (exists(nm,mode='function')) assign(nm,wrap(get(nm)))
      }
    }
    tryCatch(shiny::testServer(srv, {
      do.call(session$setInputs,vals)
      session$setInputs(finalok=1,box2_create=1)
      for (id in ids) tryCatch({
        output[[id]]
        record(tab,paste(dataset,id),'RENDERED','numeric comparisons recorded separately')
      },error=function(e) record(tab,paste(dataset,id),if(inherits(e,'shiny.silent.error')) 'VALIDATE' else 'CRASH',conditionMessage(e)))
      if (tab=='bar') eq(selectedVar(),d$cyl,'selected frequency input')
      if (tab=='bar2') eq(counts_bar2(),table(d$cyl,d$am),'drawn contingency counts')
      if (tab=='box') eq(ubox_data(),d$mpg,'box observations')
      if (tab=='box2') { eq(bbox_x(),droplevels(d$cyl),'grouped box labels'); eq(bbox_y(),d$mpg,'grouped box observations') }
      if (tab=='hist') eq(h()$data,d$mpg,'histogram observations')
      if (tab=='line') { eq(selected_xl(),d$wt,'line X'); eq(selected_yl(),d$mpg,'line Y') }
      if (tab=='scatter') { eq(selected_x(),d$wt,'scatter X'); eq(selected_y(),d$mpg,'scatter Y') }
      if (tab=='pie') eq(pie_data(),table(d$cyl),'pie counts')
      if (tab=='pie3d') eq(pie3_data(),table(d$cyl),'3D pie counts')
      for (id in ls(captured)) {
        p <- captured[[id]]
        if (inherits(p,'plotly')) {
          pd <- plotly::plotly_build(p)$x$data
          y <- unlist(lapply(pd,function(x)x[['y',exact=TRUE]]),use.names=FALSE)
          if(tab %in% c('bar_plot_1','bar_plot_2')) eq(sum(y),nrow(d),paste(id,'total counts'))
          if(tab %in% c('box_plot_1','box_plot_2','hist_prh','line_prh')) eq(sort(y),sort(d$mpg),paste(id,'observations'))
          if(tab=='pie_prh') eq(sort(as.numeric(pd[[1]]$values)),sort(as.numeric(table(d$cyl))),paste(id,'slice counts'))
          if(tab=='scatter_prh') eq(sort(as.numeric(pd[[1]]$y)),sort(d$mpg),paste(id,'scatter points'))
        }
        if (inherits(p,'highchart')) {
          series <- p$x$hc_opts$series
          if(tab %in% c('box_plot_2','hist_prh','line_prh')) saveRDS(p,file.path(scratch,paste0('widget-',dataset,'-',id,'.rds')))
          if(tab %in% c('bar_plot_1','bar_plot_2','pie_prh')) {
            vals <- unlist(lapply(series,function(s)vapply(s$data,function(x)if(is.list(x)&&!is.null(x$y))x$y else if(is.numeric(x)) tail(x,1) else NA_real_,numeric(1))))
            eq(sum(vals),nrow(d),paste(id,'total counts'))
          }
          if(tab=='scatter_prh') eq(sort(vapply(series[[1]]$data,function(x)as.numeric(x[2]),numeric(1))),sort(d$mpg),paste(id,'scatter points'))
          if(tab=='line_prh') eq(as.numeric(unlist(series[[1]]$data)),d$mpg,paste(id,'line values'))
          if(tab=='hist_prh') {
            counts <- vapply(series[[1]]$data,function(x)as.numeric(x[['y',exact=TRUE]]),numeric(1))
            eq(sum(counts),nrow(d),paste(id,'histogram total'))
          }
          if(tab=='box_plot_2') {
            medians <- vapply(series[[1]]$data,function(x)as.numeric(x[['median',exact=TRUE]]),numeric(1))
            eq(medians,as.numeric(tapply(d$mpg,d$cyl,median)),paste(id,'group medians'))
          }
        }
        if (inherits(p,'ggplot')) {
          layer <- ggplot2::layer_data(p)
          if(tab=='gbox') eq(layer$middle,median(d$mpg),paste(id,'median'))
          if(tab=='gbox2') eq(layer$middle,as.numeric(tapply(d$mpg,d$cyl,median)),paste(id,'group medians'))
          if(tab=='gbar') eq(sort(layer$y),sort(as.numeric(table(d$cyl))),paste(id,'counts'))
          if(tab=='gpie') eq(sort(layer$ymax-layer$ymin),sort(as.numeric(table(d$cyl))),paste(id,'counts'))
          if(tab=='gbar2') eq(sum(layer$count),nrow(d),paste(id,'total counts'))
          if(tab=='ghist') eq(sum(layer$count),nrow(d),paste(id,'total bins'))
          if(tab %in% c('gline','gline2','gscatter')) eq(sort(layer$y),sort(d$mpg),paste(id,'Y observations'))
        }
      }
    }),error=function(e) record(tab,paste(dataset,'harness'),'CRASH',conditionMessage(e)))
  }
}
res <- do.call(rbind,records)
write.csv(res,file.path(scratch,if(length(only)) 'fresh-visualize-extra.csv' else 'fresh-visualize.csv'),row.names=FALSE)
print(table(res$status))
print(res[res$status %in% c('CRASH','WRONG','VALIDATE'),])
