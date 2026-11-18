scratch <- normalizePath('.pkg-xplfx5-tmp',winslash='/')
.libPaths(c(file.path(scratch,'lib'),file.path(Sys.getenv('TEMP'),'xplrx4cl/lib'),.libPaths()))
suppressPackageStartupMessages({library(shiny);library(testthat);library(xplorerr)})
source(file.path(scratch,'current/tests/testthat/helper-xpl.R'))
records <- list()
record <- function(tab,option,expr) {
  result <- tryCatch({force(expr);c('OK','values equal reference')},error=function(e)c('WRONG',conditionMessage(e)))
  records[[length(records)+1]] <<- data.frame(app=app,tab=tab,option=option,status=result[1],note=result[2])
}
for(app in c('olsrr','blorr','visualize')) {
  path <- file.path(scratch,'current/inst',paste0('app-',app))
  old <- setwd(path)
  for(e in parse('server.R')) if(is.call(e) && identical(e[[1]],as.name('library'))) suppressPackageStartupMessages(eval(e,globalenv()))
  srv <- function(input,output,session) {
    for(f in c('dataoptions','upload','transform2','select','filter','screen',if(app!='visualize') c('sample','partition'),'view')) source(file.path('logic',paste0('logic_',f,'.R')),local=TRUE)
  }
  grDevices::pdf(NULL)
  shiny::testServer(srv,{
    fixture <- data.frame(x=as.double(1:4),z=c('a','b','a','b'))
    dest <- file.path(scratch,'imports',app)
    dir.create(dest,recursive=TRUE,showWarnings=FALSE)
    specs <- list(
      csv=list(id=1,write=function(p)write.csv(fixture,p,row.names=FALSE),read=function(p)read.csv(p)),
      xls=list(id=2,write=function(p)file.copy(readxl::readxl_example('datasets.xls'),p),read=function(p)readxl::read_excel(p,sheet=1)),
      xlsx=list(id=2,write=function(p)file.copy(readxl::readxl_example('datasets.xlsx'),p),read=function(p)readxl::read_excel(p,sheet=1)),
      json=list(id=3,write=function(p)jsonlite::write_json(fixture,p,dataframe='rows'),read=function(p)jsonlite::fromJSON(p)),
      sas7bdat=list(id=4,write=function(p)haven::write_sas(fixture,p),read=function(p)haven::read_sas(p)),
      sav=list(id=5,write=function(p)haven::write_sav(fixture,p),read=function(p)haven::read_sav(p)),
      dta=list(id=6,write=function(p)haven::write_dta(fixture,p),read=function(p)haven::read_dta(p)),
      rds=list(id=7,write=function(p)saveRDS(fixture,p),read=function(p)readRDS(p)))
    tick <- 0
    for(ext in names(specs)) {
      tick <- tick+1
      spec <- specs[[ext]]
      p <- file.path(dest,paste0('source.',ext));spec$write(p)
      expected <- spec$read(p)
      metadata <- data.frame(name=paste0('fixture.',ext),size=file.size(p),type='application/octet-stream',datapath=p)
      args <- setNames(list(metadata),paste0('file',spec$id))
      if(ext=='xls') { q<-file.path(dest,'xls-upload');file.copy(p,q,overwrite=TRUE);args[[1]]$datapath<-q }
      if(ext=='xlsx') { q<-file.path(dest,'xlsx-upload');file.copy(p,q,overwrite=TRUE);args[[1]]$datapath<-q }
      do.call(session$setInputs,args)
      session$setInputs(header=TRUE,sep=',',quote='"',sheet_n=1,sel_data=metadata$name,submit_seldata=tick)
      record('upload',ext,expect_equal(uploadata$t,expected))
    }
    # Sample-data buttons and their actual data selection.
    session$setInputs(mtcars_data=1,use_sample_data=1)
    record('sample data','mtcars',expect_equal(uploadata$t,descriptr::mtcarz))
    session$setInputs(iris_data=1,use_sample_data=2)
    record('sample data','iris',expect_equal(uploadata$t,iris))
    for(d in list(descriptr::mtcarz,descriptr::mtcarz[32:1,])) {
      tick<-tick+1
      # Transform deliberately reconstructs the rows with sequential names.
      rownames(d) <- NULL
      uploadata$t <- d
      xpl_set_transform(session,d,app=app)
      session$setInputs(apply_changes=tick)
      record('transform',paste('retain types',tick),expect_equal(final(),d))
      session$setInputs(button_selvar_no=tick)
      record('select',paste('no subset',tick),expect_equal(final_sel$a,d))
      session$setInputs(button_filt_yes=tick,dplyr_filter='mpg',dplyr_filt_op='>',dplyr_filt_val='20',submit_dply_filt=tick)
      record('filter',paste('mpg > 20',tick),expect_equal(filt_data$p,d[d$mpg>20,]))
      session$setInputs(button_filt_no=tick)
      record('screen',paste('summary',tick),expect_equal(xpl_lines(output$screen),xpl_printed(descriptr::ds_screener(d))))
      session$setInputs(finalok=tick)
      if(app!='visualize') {
        session$setInputs(button_sample_no=tick,button_split_no=tick)
        record('sample',paste('no sample',tick),expect_equal(final_sample$d,d))
        record('partition',paste('no split',tick),expect_equal(final_split$train,d))
        session$setInputs(button_sample_yes=tick,button_samp_per=tick,samp_size_per=.5,submit_samp_per_size=tick)
        record('sample',paste('50%',tick),expect_equal(nrow(final_sample$d),16L))
        session$setInputs(button_samp_n=tick,samp_size_n=10,submit_samp_obs_size=tick)
        record('sample',paste('10 observations',tick),expect_equal(nrow(final_sample$d),10L))
        session$setInputs(button_sample_no=tick+100)
        set.seed(55);expected_index <- as.vector(caret::createDataPartition(d[[1]],p=.7,list=FALSE))
        set.seed(55);session$setInputs(button_split_yes=tick,part_train_per=.7,submit_part_train_per=tick)
        record('partition',paste('70%',tick),{expect_equal(final_split$train,d[expected_index,]);expect_equal(final_split$test,d[-expected_index,])})
      } else record('view',paste('retained rows',tick),expect_equal(final_split$train,d))
      record('view',paste('table',tick),expect_type(output$table,'character'))
    }
  })
  grDevices::dev.off()
  setwd(old)
}
res<-do.call(rbind,records)
write.csv(res,file.path(scratch,'fresh-data.csv'),row.names=FALSE)
print(table(res$status));print(res[res$status!='OK',])
