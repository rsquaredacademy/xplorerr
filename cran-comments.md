# xplorerr 0.2.1

This is a patch release. It adds no new features. It fixes the app tabs that
crashed or showed wrong numbers with current CRAN dplyr, highcharter and
plotly, and removes two CRAN policy risks: the suggested-package check no
longer offers to install packages, and the package attach no longer does
network work or prompts to update. The apps now call the sibling packages'
exported functions instead of copies of their code. The maintainer email in
`DESCRIPTION` is now `aravindhebbali@rsquaredacademy.com`, the same
maintainer, Aravind Hebbali; this is the reason for the incoming feasibility
note.

## Test environments

* local: Windows 11 x64, R 4.6.1 (2026-06-24 ucrt)
* win-builder: R-release (4.6.2), R-devel
* GitHub Actions: macOS (release), Windows (release), Ubuntu (devel, release, oldrel-1)

## R CMD check results

0 errors | 0 warnings | 1 note

The note is the CRAN incoming feasibility check recording the maintainer
email change in `DESCRIPTION` (same maintainer, Aravind Hebbali).

The apps are launched with `\dontrun{}` in the examples and are not started by
the check; the app tests drive the app logic with `shiny::testServer()` and
assert the displayed values.

## Reverse dependencies

We checked the 6 reverse dependencies (blorr, descriptr, inferr, olsrr, rfm,
vistributions) with R CMD check, comparing against this release:

* We saw 0 new problems.
* We failed to check 0 packages.
