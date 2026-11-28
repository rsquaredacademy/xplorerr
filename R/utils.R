# check that the packages an app needs are installed; never installs anything
check_suggests <- function(pkg) {

  installed <- vapply(pkg, requireNamespace, logical(1), quietly = TRUE)

  if (any(!installed)) {
    stop("The following packages must be installed for this functionality: ",
         paste(pkg[!installed], collapse = ", "),
         call. = FALSE)
  }

  invisible(TRUE)

}

# locate and run a bundled app, with a clear error if the install is broken
run_xplorerr_app <- function(app) {

  dir <- system.file(app, package = "xplorerr")

  if (!nzchar(dir)) {
    stop("Could not find the ", app, " app. Reinstall xplorerr.",
         call. = FALSE)
  }

  shiny::runApp(appDir = dir)

}
