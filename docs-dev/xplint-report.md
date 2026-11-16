# pkg-xplint: integration of fix rounds A-D (branch task/xplorerr-021-int)

## Files changed

- Tests: seven app suites moved from `inst/app-*/tests-xpl/` to `tests/testthat/`:
  `test-app-inferr-calls.R`, `test-app-inferr-server.R`, `test-app-olsrr-findings.R`,
  `test-app-blorr-findings.R`, `test-app-descriptr.R`, `test-app-rfm.R`,
  `test-app-vistributions.R`. One merged `helper-xpl.R` (the three old helpers; `xpl_app_dir(name)`
  uses `XPL_APP_DIR_<NAME>`, then `system.file("app-<name>", package = "xplorerr")`, then the
  source tree `inst/app-<name>`). The empty `tests-xpl` folders are gone.
- Every suite starts with `skip_on_cran()` (file level, or inside each `test_that()` for the
  descriptr, rfm and vistributions files) and `skip_if_not_installed()` with minimum versions
  (inferr 0.3.3, rfm 0.5.1, vistributions 0.2.2). Plots go to `pdf(NULL)` (closed at the end of the file).
- `DESCRIPTION`: `inferr (>= 0.3.3)`, `rfm (>= 0.5.1)`, `vistributions (>= 0.2.2)`; removed `knitr` and
  `RColorBrewer` (round B: no longer used). `rlang` and `caret` were already in Suggests.
- `R/launch.R`: `app_inference()` checks `inferr`; `app_rfm_analysis()` checks `DT`, no longer checks
  `knitr`/`RColorBrewer`. The olsrr and blorr launchers already check `caret`.
- `NEWS.md` 0.2.1: placeholder replaced by "App fixes by area" (inference, descriptive, RFM,
  distributions, regression apps), from the A, B and C reports. Round D's text is unchanged.
- `R/zzz.R`: `.onAttach` shows one fixed message, no `sample()`.
- `src/` kept (`xpl_gvar`, `xpl_nsignC`).
- Not in the brief: `inst/app-olsrr/logic/logic_hetero.R` (4 calls) and
  `inst/app-blorr/logic/logic_validation.R` (2 calls) now use `shiny::validate()`. The apps
  attach jsonlite after shiny, so the bare `validate()` was `jsonlite::validate()` and failed on
  valid input (the Bartlett test failed under `R CMD check`). Reported as a finding below.

## Tests (`NOT_CRAN=true devtools::test()`, libraries: fxc, fxb, fxd libs, read-only)

| File | Expectations | Failed | Skipped |
|---|---|---|---|
| test-app-blorr-findings.R | 55 | 0 | 0 |
| test-app-descriptr.R | 26 | 0 | 0 |
| test-app-inferr-calls.R | 328 | 0 | 0 |
| test-app-inferr-server.R | 37 | 0 | 0 |
| test-app-olsrr-findings.R | 70 | 0 | 0 |
| test-app-rfm.R | 83 | 0 | 0 |
| test-app-vistributions.R | 28 | 0 | 0 |
| test-app-visualizer-output.R | 35 | 0 | 0 |
| test-apps.R | 32 | 0 | 0 |
| test-compiled-helpers.R | 4 | 0 | 0 |
| test-package.R | 22 | 0 | 0 |
| total | 720 | 0 | 0 |

Warnings: 2 in test-app-descriptr.R, and one "package 'descriptr' was built under R 4.6.2" warning
at `library(descriptr)` in the olsrr/blorr suites (environment only).

## Check

Clean `git archive` build, `NOT_CRAN=true R CMD check --as-cran --no-manual` (tests ran):
`Status: 1 NOTE` (maintainer change: new maintainer aravindhebbali@rsquaredacademy.com, old
hebbali.aravind@gmail.com). 0 errors, 0 warnings. testthat in check: `[ FAIL 0 | WARN 3 | SKIP 0 | PASS 718 ]`.
Run with `_R_CHECK_FORCE_SUGGESTS_=false`, though every Suggests package was installed.

## Not done / limits

- `vistributions (>= 0.2.2)` is not on CRAN yet (verified only with the local 0.2.2 build from
  `vist-fix-022`). The release cannot be submitted until 0.2.2 is on CRAN.
- The suites attach packages (`library(olsrr)`, `library(blorr)`, `library(caret)`) at file level,
  as before; they now share one R session, so masking between olsrr/blorr is possible but no
  test failed because of it.
- win-builder and the reverse-dependency check were not run.

## Follow-ups

1. Release gate: vistributions 0.2.2 must be on CRAN before xplorerr 0.2.1 is submitted (the
   DESCRIPTION bound and the H8 binomial caption fix depend on it).
2. Run win-builder and the reverse-dependency check, then update `cran-comments.md` ("to be run").
3. `logic_ttest.R` and the other inference tabs call `updateNumericInput(value = mean(num_data))`
   where `num_data` is a data frame, so mu/probability resets to NA after loading data (round A,
   not fixed).
4. `logic_select.R` in the inference app uses `select(input$dplyr_selvar)` with an external vector
   (tidyselect deprecation warning); `all_of()` would settle it (round A, not fixed).
5. blorr printer fixes M5/M7 and the `deparse()` fix for transformed responses with a test set
   (round C hand-off item 3 and 4) belong in blorr, not in this package.
6. inferr 0.3.4 (Welch DF unrounded): no app change needed once installed.
7. Rfm "Generate Segments" with no score submitted still errors (`rfm_segment(NULL)`; round B,
   not fixed).
8. Other apps may still call unqualified functions masked by jsonlite (only `validate()` was
   found and fixed); worth a grep when the next fix round starts.
