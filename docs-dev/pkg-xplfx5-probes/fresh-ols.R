scratch <- normalizePath('.pkg-xplfx5-tmp',winslash='/')
.libPaths(c(file.path(scratch,'lib'),file.path(Sys.getenv('TEMP'),'xplrx4cl/lib'),.libPaths()))
Sys.setenv(NOT_CRAN='true')
suppressPackageStartupMessages({library(shiny);library(testthat);library(xplorerr);library(dplyr);library(purrr);library(tibble);library(ggplot2);library(olsrr)})
source(file.path(scratch,'current/tests/testthat/helper-xpl.R'))
Sys.setenv(XPL_APP_DIR_OLSRR=file.path(scratch,'current/inst/app-olsrr'))
exprs <- parse(file.path(scratch,'current/tests/testthat/test-app-xplfx4-findings.R'))
for(e in exprs) if(is.call(e) && identical(e[[1]],as.name('<-')) && is.call(e[[3]]) && identical(e[[3]][[1]],as.name('function'))) eval(e,globalenv())
replace_formula <- function(e) {
  if (is.character(e) && length(e)==1L) {
    if(e=='log(mpg) ~ wt') return('mpg ~ log(disp) + factor(am)')
    if(e=='mpg ~ poly(disp, 2)') return('log(mpg) ~ poly(wt, 2) + factor(cyl)')
    return(e)
  }
  if(is.call(e)) for(i in seq_along(e)) if(!is.symbol(e[[i]])) e[[i]] <- replace_formula(e[[i]])
  e
}
for(e in exprs) if(!'options' %in% commandArgs(TRUE) && is.call(e) && identical(e[[1]],as.name('test_that')) && grepl('every OLS model tab',e[[2]],fixed=TRUE)) {
  e[[2]] <- 'Fresh OLS all-tab matrix: new mixed function-term formulas'
  eval(replace_formula(e),globalenv())
}
test_that('Fresh OLS heteroskedasticity options and Bartlett paths match the engine', {
  d <- mtcars; d$cyl <- factor(d$cyl)
  fx4_run('olsrr',c('logic_regress.R','logic_hetero.R'),d,{
    f <- 'mpg ~ log(disp) + factor(am)'
    session$setInputs(regress_fmla=f,submit_regress=1)
    ref <- lm(as.formula(f),d)
    tick <- 0
    for(prev in c(FALSE,TRUE)) for(rhs in c('FALSE','TRUE')) {
      tick<-tick+1
      vars<-c('log(disp)','factor(am)1')
      session$setInputs(f_use_prev=prev,het_f_fmla=f,het_f_fv='FALSE',het_f_rhs=rhs,het_f_vars=vars,submit_het_f=tick,
        score_use_prev=prev,het_score_fmla=f,het_score_fv='FALSE',het_score_rhs=rhs,het_score_vars=vars,submit_het_score=tick)
      expect_equal(result_f(),olsrr::ols_test_f(ref,FALSE,as.logical(rhs),vars))
      expect_equal(result_score(),olsrr::ols_test_score(ref,FALSE,as.logical(rhs),vars))
      output$het_f_out;output$het_score_out
      for(mult in c('FALSE','TRUE')) for(padj in c('none','bonferroni','sidak','holm')) {
        tick<-tick+1
        session$setInputs(bp_use_prev=prev,het_bp_fmla=f,het_bp_fv='FALSE',het_bp_rhs=rhs,het_bp_mult=mult,het_bp_padj=padj,het_bp_vars=vars,submit_het_bp=tick)
        direct<-tryCatch(olsrr::ols_test_breusch_pagan(ref,FALSE,as.logical(rhs),as.logical(mult),padj,vars),error=identity)
        if(inherits(direct,'error')) expect_match(fx4_message(output$het_bp_out),'try fitted values = TRUE',fixed=TRUE) else expect_equal(result_bp(),direct)
      }
    }
    session$setInputs(var_bartest=c('mpg','disp'),submit_bartest=1,
      var_bartestg1='mpg',var_bartestg2='cyl',submit_bartestg=1,bartest_fmla='mpg ~ cyl',submit_bartestf=1)
    expect_equal(d_bartest(),olsrr::ols_test_bartlett(d,c('mpg','disp')))
    expect_equal(d_bartestg(),olsrr::ols_test_bartlett(d,'mpg',group_var='cyl'))
    expect_equal(d_bartmod(),olsrr::ols_test_bartlett(d,'mpg',group_var='cyl'))
    output$bartest_out;output$bartestg_out;output$bartestf_out
  },initial=list(het_bp_fv='TRUE',bp_use_prev=TRUE,het_f_fv='TRUE',f_use_prev=TRUE,het_score_fv='TRUE',score_use_prev=TRUE))
})
