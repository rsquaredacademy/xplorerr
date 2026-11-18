args <- commandArgs(TRUE)
scratch <- normalizePath('.pkg-xplfx5-tmp', winslash = '/')
.libPaths(c(file.path(scratch, 'lib'), file.path(Sys.getenv('TEMP'), 'xplrx4cl/lib'), .libPaths()))
Sys.setenv(NOT_CRAN = 'true', LC_ALL = 'C', LANG = 'C')
options(warn = 1)
mode <- if (length(args)) args[1] else 'after'
if (mode == 'install') {
  stopifnot(system2(file.path(R.home('bin'), 'R.exe'), c('CMD', 'INSTALL',
    paste0('--library=', shQuote(file.path(scratch, 'lib'))), shQuote(file.path(scratch, 'current')))) == 0L)
  quit()
}
suppressPackageStartupMessages(library(xplorerr))
copy <- if (mode == 'before') 'base' else 'current'
source_root <- Sys.getenv('XPL_TEST_SOURCE', file.path(scratch, 'current'))
app_root <- if (mode == 'before') file.path(scratch, 'base') else source_root
for (app in c('olsrr','blorr','visualize')) {
  do.call(Sys.setenv, setNames(list(file.path(app_root, 'inst', paste0('app-', app))), paste0('XPL_APP_DIR_', toupper(app))))
}
filter <- if (mode == 'full') NULL else 'app-xplfx5-findings'
r <- testthat::test_dir(file.path(source_root, 'tests/testthat'), filter = filter,
  reporter = 'summary', env = new.env(parent = asNamespace('xplorerr')),
  stop_on_failure = FALSE, stop_on_warning = FALSE)
saveRDS(r, file.path(scratch, paste0('tests-', mode, '.rds')))
df <- as.data.frame(r)
write.csv(df[setdiff(names(df), 'result')], file.path(scratch, paste0('tests-', mode, '.csv')), row.names = FALSE)
print(colSums(df[c('failed','error','warning','skipped','passed')]))
cat('sum(r$failed) =', sum(df$failed), '\nsum(r$error) =', sum(df$error), '\n')
