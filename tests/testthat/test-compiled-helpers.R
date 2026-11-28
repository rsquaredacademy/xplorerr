test_that("xpl_nsignC counts sign changes", {
  expect_equal(xpl_nsignC(c(1, 1, 2, 3, 3)), 3)
  expect_equal(xpl_nsignC(c(-1, 1, -1, 1)), 4)
  expect_equal(xpl_nsignC(5), 1)
})

test_that("xpl_gvar repeats each index the requested number of times", {
  expect_equal(xpl_gvar(c(2, 3), c(1, 2)), list(c(0, 0), c(1, 1, 1)))
})
