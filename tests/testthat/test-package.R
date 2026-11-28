# packaging and policy checks: no installs from package code, no network at
# attach, and the declared dependencies match what the apps load

test_that("check_suggests errors with a list and never offers to install", {
  expect_error(check_suggests("notapkgzzz"),
               "must be installed for this functionality: notapkgzzz")
  expect_message(expect_error(check_suggests("notapkgzzz")), NA)
  expect_error(check_suggests(c("notapkgzzz", "alsonotapkgzzz")),
               "notapkgzzz, alsonotapkgzzz")
  expect_silent(expect_true(check_suggests("stats")))
})

test_that(".onAttach does no network work and does not prompt", {
  attach_body <- paste(deparse(body(getFromNamespace(".onAttach", "xplorerr"))),
                       collapse = " ")

  expect_false(grepl("available.packages", attach_body, fixed = TRUE))
  expect_false(grepl("install.packages", attach_body, fixed = TRUE))
  expect_false(grepl("update.packages", attach_body, fixed = TRUE))
  expect_false(grepl("menu(", attach_body, fixed = TRUE))
  expect_message(getFromNamespace(".onAttach", "xplorerr")(), regexp = NULL)
})

test_that("compiled helpers reject mismatched input", {
  expect_error(xpl_gvar(2, c(1, 2)), "same length")
  expect_equal(xpl_gvar(c(2, 1), c(1, 2)),
               list(c(0L, 0L), 1L))
  expect_equal(xpl_nsignC(numeric(0)), 0)
})

app_packages <- function(dir) {
  files <- list.files(dir, pattern = "\\.R$", recursive = TRUE,
                      full.names = TRUE)
  txt <- unlist(lapply(files, readLines, warn = FALSE))
  txt <- txt[!grepl("^\\s*#", txt)]
  libs <- grep("library\\(", txt, value = TRUE)
  libs <- unique(sub(".*library\\(['\"]?([A-Za-z0-9._]+)['\"]?\\).*", "\\1",
                     libs))
  nss <- grep("[A-Za-z0-9._]+::", txt, value = TRUE)
  nss <- unique(sub(".*?([A-Za-z0-9._]+)::.*", "\\1", nss))
  used <- unique(c(libs, nss))
  setdiff(used, rownames(installed.packages(priority = "base")))
}

launcher_packages <- function(fn) {
  txt <- paste(deparse(body(fn)), collapse = " ")
  call <- regmatches(txt, regexpr("check_suggests\\(c\\([^)]*\\)", txt))
  if (length(call) == 0) {
    return(character())
  }
  pkgs <- regmatches(call, gregexpr("[\"'][^\"']+[\"']", call))[[1]]
  gsub("[\"']", "", pkgs)
}

test_that("DESCRIPTION declares every package the apps load", {
  apps <- c("visualize", "descriptr", "vistributions", "inferr", "olsrr",
            "blorr", "rfm")
  used <- character()
  for (a in apps) {
    used <- c(used, app_packages(system.file(paste0("app-", a),
                                             package = "xplorerr")))
  }
  used <- setdiff(unique(used), c("xplorerr"))

  desc <- packageDescription("xplorerr")
  declared <- c(desc$Imports, desc$Depends, desc$Suggests)
  declared <- trimws(gsub("\\(.*?\\)", "", unlist(strsplit(declared, ","))))
  declared <- declared[nzchar(declared)]

  expect_setequal(setdiff(used, declared), character())
})

test_that("each launcher checks exactly the packages its app loads", {
  apps <- c("visualize", "descriptr", "vistributions", "inferr", "olsrr",
            "blorr", "rfm")
  launchers <- c("app_visualizer", "app_descriptive", "app_vistributions",
                 "app_inference", "app_linear_regression",
                 "app_logistic_regression", "app_rfm_analysis")

  for (i in seq_along(apps)) {
    dir <- system.file(paste0("app-", apps[i]), package = "xplorerr")
    used <- setdiff(app_packages(dir), c("shiny", "Rcpp", "xplorerr"))
    checked <- launcher_packages(getExportedValue("xplorerr", launchers[i]))

    expect_setequal(checked, used)
  }
})
