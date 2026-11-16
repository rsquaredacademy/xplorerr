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

* local: Windows 11 x64, R 4.6.1 (2026-06-24 ucrt), Rtools45

No other environment was checked for this candidate; win-builder (R-devel,
R-release) and GitHub Actions are to be run before submission.

## R CMD check results

0 errors | 0 warnings | 1 note

The single note is the CRAN incoming feasibility check recording the maintainer
email change in `DESCRIPTION`.

The check was run on a tarball built from a clean `git archive HEAD` copy:

```text
R CMD build src
R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
```

The apps are launched with `\dontrun{}` in the examples and are not started by
the check; the app tests drive the app logic with `shiny::testServer()` and
assert the displayed values.

## Reverse dependencies

CRAN lists six direct reverse dependencies: `blorr`, `descriptr`, `inferr`,
`olsrr`, `rfm` and `vistributions`. Each lists xplorerr in `Suggests` and uses
it only to launch the bundled apps, so a patch release does not change their
code paths. A reverse-dependency check against this release has not been run
yet; it is to be run before submission.
