# xplorerr 0.2.2

This is the fix CRAN requested on 2026-12-14: the tests failed on
r-devel-linux-x86_64-fedora-clang and r-devel-linux-x86_64-fedora-gcc
because highcharter 12.6.0 removed `list_parse2()`. It comes sooner than our
usual gap after 0.2.1 (2026-11-28) because CRAN asked for it.

The visualizer app's scatter plot and box plot helpers no longer call
`list_parse2()` and `hcboxplot()` (both removed in highcharter 12.6.0); they
build the series data in base R, so they work with highcharter 0.9.5 and
12.6.0. A box plot test is added. The only other change is to the README.

## Test environments

* local: Windows 11 x64, R 4.6.1 (2026-06-24 ucrt), with highcharter 12.6.0
  and with highcharter 0.9.5
* R-hub: gcc16 and atlas (Fedora 44, R-devel), with highcharter 12.6.0
* win-builder: R-devel

## R CMD check results

0 errors | 0 warnings | 0 notes

## Reverse dependencies

This release changes only files under `inst/app-visualize/`, the tests,
`NEWS.md` and the README; no exported functions change. The 6 reverse
dependencies (blorr, descriptr, inferr, olsrr, rfm, vistributions) were
checked for 0.2.1 on 2026-11-28 with 0 new problems.
