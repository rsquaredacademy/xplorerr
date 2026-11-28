# Run after creating .pkg-xplfx5-tmp/current from a clean archive.
scratch <- normalizePath('.pkg-xplfx5-tmp', winslash = '/')
lib <- file.path(scratch, 'lib')
dir.create(lib, showWarnings = FALSE)
.libPaths(c(lib, file.path(Sys.getenv('TEMP'), 'xplrx4cl/lib'), .libPaths()))
options(repos = c(CRAN = 'https://cloud.r-project.org'))
Sys.setenv(LC_ALL = 'C', LANG = 'C')
install.packages(c(
  file.path(Sys.getenv('TEMP'), 'vist-rel2/vistributions_0.2.2.tar.gz'),
  'F:/R/Packages/_release/olsrr_0.7.1.tar.gz'),
  lib = lib, repos = NULL, type = 'source')
stopifnot(packageVersion('olsrr') == '0.7.1',
  packageVersion('vistributions') == '0.2.2')
stopifnot(system2(file.path(R.home('bin'), 'R.exe'), c('CMD', 'INSTALL',
  paste0('--library=', shQuote(lib)),
  shQuote(file.path(scratch, 'current')))) == 0L)
