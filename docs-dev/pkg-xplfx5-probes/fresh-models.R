scratch <- normalizePath('.pkg-xplfx5-tmp',winslash='/')
.libPaths(c(file.path(scratch,'lib'),file.path(Sys.getenv('TEMP'),'xplrx4cl/lib'),.libPaths()))
Sys.setenv(NOT_CRAN='true')
suppressPackageStartupMessages({library(shiny);library(testthat);library(xplorerr);library(dplyr);library(purrr);library(tibble);library(ggplot2);library(blorr);library(olsrr)})
source(file.path(scratch,'current/tests/testthat/helper-xpl.R'))
# Reuse only the harness/value-extraction definitions, not their test cases.
for(n in c('xplfx5','xplfx4')) {
  p <- file.path(scratch,paste0('current/tests/testthat/test-app-',n,'-findings.R'))
  for(e in parse(p)) if(is.call(e) && identical(e[[1]],as.name('<-')) && is.call(e[[3]]) && identical(e[[3]][[1]],as.name('function'))) eval(e,globalenv())
}
for(app in c('olsrr','blorr','visualize')) do.call(Sys.setenv,setNames(list(file.path(scratch,'current/inst',paste0('app-',app))),paste0('XPL_APP_DIR_',toupper(app))))
records <- list()
record <- function(tab,option,expr) {
  result <- tryCatch({force(expr);c('OK','values equal direct engine')},error=function(e)c('WRONG',conditionMessage(e)))
  records[[length(records)+1]] <<- data.frame(app='blorr',tab=tab,option=option,status=result[1],note=result[2])
}
for(d in list(blorr::bank_marketing[1:350,],blorr::bank_marketing[351:700,])) {
  for(f in c('y ~ log(age) + duration','y ~ age + factor(housing)')) {
    fx5_run('blorr',c('logic_regress.R','logic_bivar.R','logic_varsel.R','logic_residual_diagnostics.R'),d,{
      session$setInputs(regress_fmla=f,submit_regress=1)
      ref <- glm(as.formula(f),d,family=binomial())
      record('regression',f,{
        expect_equal(coef(model()),coef(ref))
        expect_equal(d_regress()$est,blorr::blr_regress(ref)$est)
        expect_type(output$regress_out,'character')
      })
      for(prev in c(FALSE,TRUE)) {
        session$setInputs(mfs_use_prev=prev,mfs_fmla=f,submit_mfs=as.integer(prev)+1)
        record('model fit',paste(f,prev),{
          expect_equal(result(),blorr::blr_model_fit_stats(ref))
          expect_equal(trimws(fx5_text(output$mfs)),trimws(fx5_text(capture.output(print(blorr::blr_model_fit_stats(ref))))))
        })
        for(prefix in c('infl','lev','fit','dfbetas')) {
          args <- setNames(list(prev,f,as.integer(prev)+1),c(paste0(prefix,'_use_prev'),paste0(prefix,'_fmla'),paste0('submit_',prefix)))
          do.call(session$setInputs,args)
          record('diagnostics',paste(f,prefix,prev),{
            expect_equal(coef(get(paste0(prefix,'_result'))()),coef(ref))
            expect_equal(fitted(get(paste0(prefix,'_result'))()),fitted(ref))
            expect_type(output[[paste0(prefix,'_out')]],'list')
          })
        }
      }
      session$setInputs(mmfs_fmla_1='y ~ log(age)',mmfs_fmla_2=f,submit_mmfs=1)
      record('multiple model fit',f,{
        direct <- blorr::blr_multi_model_fit_stats(glm(y~log(age),d,family=binomial()),ref)
        expect_equal(mmfs_result(),direct)
        expect_type(output$mmfs,'character')
      })
      for(method in c('be','fe','se')) {
        args <- setNames(list(f,'FALSE',1),c(paste0('varsel_',method,'_fmla'),paste0('trace_varsel_',method),paste0('submit_varsel_',method)))
        do.call(session$setInputs,args)
        engine <- getExportedValue('blorr',switch(method,be='blr_step_aic_backward',fe='blr_step_aic_forward',se='blr_step_aic_both'))
        record('variable selection',paste(f,method),{
          direct <- engine(ref,details=FALSE)
          got <- get(paste0('model_',method))()
          # Compare numeric selection results, without walking the different
          # formula environments (the app environment contains Shiny inputs).
          numeric_values <- function(x) {
            if (inherits(x,'glm')) return(coef(x))
            if (is.numeric(x)) return(x)
            if (is.list(x) && !inherits(x,'formula')) return(lapply(x,numeric_values))
            NULL
          }
          expect_equal(numeric_values(got),numeric_values(direct))
          expect_type(output[[paste0('regress_varsel_',method)]],'character')
        })
      }
      session$setInputs(resp_bivar='y',var_bivar='housing',submit_bivar=1,
        resp_woe='y',var_woe='housing',submit_woe=1,
        resp_woe2='y',var_woe2=c('housing','loan'),submit_woe2=1,
        resp_segdist='y',var_segdist='housing',submit_segdist=1,
        resp_2wayseg='y',var1_2wayseg='housing',var2_2wayseg='loan',submit_2wayseg=1)
      record('bivariate',f,{expect_equal(bivar()$iv,blorr::blr_bivariate_analysis(d,y,housing)$iv);output$bivar_out})
      record('WoE',f,{expect_equal(woe_iv(),blorr::blr_woe_iv(d,'housing','y'));output$woe_out})
      record('multiple WoE',f,{expect_equal(woe_iv_2(),blorr::blr_woe_iv_stats(d,y,housing,loan));output$woe2_out})
      record('segmentation',f,{expect_equal(seg_dist(),blorr::blr_segment_dist(d,y,housing));output$segdist_out;output$segdist_plot})
      record('two-way segmentation',f,{expect_equal(twowayseg(),blorr::blr_segment_twoway(d,y,housing,loan));output$twowayseg_out})
    })
  }
}
res <- do.call(rbind,records)
write.csv(res,file.path(scratch,'fresh-blorr.csv'),row.names=FALSE)
print(table(res$status));print(res[res$status!='OK',])
