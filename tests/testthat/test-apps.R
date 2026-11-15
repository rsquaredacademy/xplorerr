apps <- c(
  "app-descriptr", "app-inferr", "app-olsrr", "app-blorr",
  "app-rfm", "app-vistributions", "app-visualize"
)

test_that("all seven apps ship with a ui and a server", {
  for (app in apps) {
    dir <- system.file(app, package = "xplorerr")
    expect_true(nzchar(dir), info = app)
    expect_true(file.exists(file.path(dir, "ui.R")), info = app)
    expect_true(file.exists(file.path(dir, "server.R")), info = app)
  }
})

test_that("the launchers are exported", {
  fns <- c(
    "app_descriptive", "app_inference", "app_linear_regression",
    "app_logistic_regression", "app_rfm_analysis", "app_vistributions",
    "app_visualizer"
  )
  for (fn in fns) expect_true(is.function(get(fn)), info = fn)
})

test_that("the bundled data sets are available", {
  expect_equal(nrow(hsb), 200)
  expect_true(all(c("read", "write", "math") %in% names(hsb)))
  expect_true(is.data.frame(exam))
  expect_true(is.data.frame(treatment))
})
