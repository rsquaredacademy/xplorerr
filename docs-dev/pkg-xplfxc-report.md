# pkg-xplfxc — olsrr + blorr apps, fix round 1 (area C)

2026-11-16. Branch `task/xpl-fxc` from `df79783`. Scope: `inst/app-olsrr`,
`inst/app-blorr` only. Job D owns `DESCRIPTION`, `NAMESPACE`, `R/`, `man/`,
`tests/`, `NEWS.md`, `cran-comments.md` and `README*`; nothing outside the two
app folders is changed here.

Read `F:/pm/notes/2026-11-15-day/briefs/pkg-xplfx-common.md`,
`F:/pm/notes/2026-11-01-pkg-audits/common-pkgfix.md` and
`F:/R/Packages/_worktrees/xpl-aud2/docs-dev/pkg-xplaud2-audit.md`.

## Environment

| Component | Version / commit |
| --- | --- |
| xplorerr | this tree (`df79783` + these commits) |
| R | 4.6.1 (2026-06-24 ucrt), Windows 11 x64 |
| shiny | 1.14.0 |
| dplyr | 1.2.1 |
| olsrr | 0.7.1, `F:/R/Packages/statistics/olsrr-wt/fix-071` (`9f4464f`) installed into `.pkg-xplfxc-tmp/lib` |
| blorr | 0.3.2, `git archive origin/develop` (`d2632ea`) installed into `.pkg-xplfxc-tmp/lib` |
| other | descriptr 0.6.1, caret 7.1-0, ggplot2 4.0.3 |

All installs and checks went to the scratch library `.pkg-xplfxc-tmp/lib`,
never the user library. Heavy commands ran through
`bash ~/.claude/bin/heavy-slot.sh pkg-xplfxc ...`.

## Findings

`FIXED` means the app now matches a direct olsrr/blorr call on the same model
and data. H1, H2, H6, H7 and the two printer findings M5/M7 live in the engine
and are not worked around here (see “Not fixed”).

| Finding | Status | Files changed | Test |
| --- | --- | --- | --- |
| H3 OLS “Use previous model” fits an unsubmitted formula | FIXED | `app-olsrr/logic/logic_regress.R:1-33` | OLS “H3: previous model uses the submitted formula…” |
| H3 logistic, same | FIXED | `app-blorr/logic/logic_regress.R:1-16` | blorr “H3: previous model uses the submitted formula…” |
| H4 repartition ignores the new fraction | FIXED | `app-olsrr/logic/logic_partition.R:52-72`; `app-blorr/logic/logic_partition.R:52-72` | “H4: a repeated partition uses the newly requested training fraction” (both apps) |
| H5 “Use test data” with no split uses training data | FIXED | `app-blorr/logic/logic_validation.R:1-44` + each validation call; `logic_partition.R:69-72` clears stale test data | “H5: Use test data requires a nonempty test set”; “H5: a real test set is used instead of the training data” |
| H6 component-plus-residual | NOT FIXED HERE (engine, as instructed) | — | “H6: the app returns the olsrr component-plus-residual plot data” (app = olsrr) |
| H7 residual histogram | NOT FIXED HERE (engine, as instructed) | — | “H7: the app returns the olsrr residual histogram plot data” (app = olsrr) |
| H8 `filter_()` is defunct | FIXED | `app-olsrr/logic/logic_filter.R:79-110`; `app-blorr/logic/logic_filter.R:79-110` | “H8: filtering keeps the expected rows (current dplyr)” (both apps) |
| H9 Bartlett modes use an unsupported convention | FIXED | `app-olsrr/logic/logic_hetero.R:300-340` | “H9: all three Bartlett modes use the supported olsrr interface” |
| H10 logistic NSE calls | FIXED | `app-blorr/logic/logic_bivar.R:32-62` | “H10: bivariate, multi-WoE, segment distribution and 2-way segments run” |
| H11 copied added-variable code calls removed helpers | FIXED | `app-olsrr/logic/logic_regdiag.R:15-25` | “H11: added-variable plot uses olsrr::ols_plot_added_variable()” |
| H1 Holm Breusch–Pagan | NOT FIXED HERE (olsrr engine, as instructed) | — | “H1: the app returns the olsrr Holm cells (app = package)”; app already forwards `multiple`/`p.adj` |
| H2 blorr DIFDEV | NOT FIXED HERE (blorr engine, as instructed) | — | “H2: the app returns the blorr DIFDEV coordinates (app = package)”; public calls unchanged |
| M1 residual-chart dispatch label | FIXED | `app-olsrr/ui/ui_inflobs2.R:9`; `app-olsrr/logic/logic_inflobs2.R:90,188,282,385,539,563,667,696` | “M1: the selectable chart is Standardized Residual Chart and it dispatches” |
| M2 residual-vs-regressor row alignment | FIXED | `app-olsrr/logic/logic_regdiag.R:45-55` | “M2: residual-vs-regressor aligns data to the fitted rows” |
| M3 single-predictor hetero variable choices | FIXED | `app-olsrr/logic/logic_hetero.R:7-31,88-92,148-152` | “M3: single-predictor and no-intercept models keep their variable names” |
| M4 selection wrappers pass Details positionally | FIXED | `app-olsrr/logic/logic_mselection2.R:753-758,789-794,826-831,863-866,898-901,934-937` | “M4: p-value and AIC wrappers pass Details by name” |
| M5 association proportions labelled `%` | NOT FIXED HERE (blorr printer; see follow-up) | — | “M5: the app prints blorr's association table unchanged (blorr defect)” (app = blorr) |
| M6 transformed-response validation | FIXED for training data; test data with a transformed response now gets a clear message (blorr limitation) | `app-blorr/logic/logic_validation.R:1-28` and its callers | “M6: transformed response validates on training and test data” |
| M7 segment printers lose labels | NOT FIXED HERE (blorr printer; see follow-up) | — | “M7: the app prints blorr's segment tables unchanged (blorr defect)” (app = blorr) |
| shared Transform: Date + non-syntactic names | FIXED | `app-olsrr/logic/logic_transform2.R:9,13,27,67-76,113-134`; same in `app-blorr` | “shared Transform: Date conversion and space-containing names work” (both apps) |

### H3 — one fit per submitted regression

Both apps now capture the submitted formula in a `reactiveVal` on Submit and
build exactly one fit from it; the printed regression result and every
downstream “previous model” tab read that same fit (`ols_regress(model())` for
OLS, `blr_regress(model())` for logistic). Editing the formula box without
another Submit no longer changes the reused model.

Before/after (audit reproduction):

```
# OLS: Submit mpg ~ wt + hp, display, then edit to mpg ~ disp (no Submit)
before: formula(all_use_n()) = mpg ~ disp;  coef 29.59985476, -0.04121512
after : formula(all_use_n()) = mpg ~ wt + hp; coef 37.22727012, -3.87783074, -0.03177295
        (same as the displayed ols_regress fit)

# logistic: Submit am ~ wt + hp, display, then edit to am ~ mpg
before: formula(model()) = am ~ mpg
after : formula(model()) = am ~ wt + hp; est 18.8662987, -8.0834752, 0.0362556
        (= glm/ blr_regress)
```

### H4 — repartition

`trainpart` is now an `eventReactive()` on `submit_part_train_per`, and the
observer computes one index vector used for both subsets, so a fraction change
is honoured. `button_split_no` also clears `final_split$test` (H5 stale-test
rule).

```
before: .5 -> 17 train; change to .8 -> 17 train (expected 28)
after : .5 -> 17 train / 15 test; .8 -> 28 train / 4 test
```

### H5 — test data

A shared `validation_data()` helper requires a nonempty `final_split$test`
before any test-data branch; otherwise the tab shows a validation message
(“No test data available…”). Training branches now call blorr without `data`,
i.e. the package's stored fitted rows. With a 10-row held-out set, the
confusion matrix total is 10 (not 32), and HL / gains values equal the direct
`blorr::…(model, data = test)` calls.

```
before: no split + Use test data -> n = 32, accuracy .9375 (training result)
after : no split + Use test data -> shiny validation “No test data available…”
        real 10-row test set      -> n = 10, values = direct blorr call
```

### H8 — Filter

Both copies replace defunct `filter_()` with column extraction and the selected
operator (`<`, `>`, `<=`, `>=`, `==`); the value is coerced to numeric for
numeric columns and to character otherwise, `NA` comparisons are dropped, and a
non-numeric value for a numeric column produces a notification instead of a
crash. Non-syntactic column names use `[[`.

```
before: dplyr::filter_() defunct -> observer error destroys the module session
after : mpg > 20 -> 14 rows = sum(mtcars$mpg > 20)
        “miles per gallon” >= 30 -> 4 rows (mtcars mpg >= 30)
```

### H9 — Bartlett

The three modes now use the supported public interface:
`ols_test_bartlett(data, "mpg", "hp")`;
`ols_test_bartlett(data, "mpg", group_var = "cyl")`; and the formula mode is
translated to `response ~ group` column arguments with validation (RHS must be
a single column with at least two observations in at least two groups). An
arbitrary regression formula such as `mpg ~ disp` is rejected with a message,
not passed as an `lm`.

```
variables mpg, hp : chi-square 106.5374, df 1, p 5.62e-25 (both app and package)
grouped mpg by cyl: chi-square 8.393396, df 2, p 0.01504518 (both)
formula mpg ~ cyl : same 8.393396 / df 2 / p 0.01504518
before: “Please specify at least two variables.” / “subscript out of bounds”
```

### H10 — logistic NSE calls

The four affected reactives build calls containing the selected column symbols
(`do.call()` with `as.name()`; no `!!sym()`), so the base-`substitute()` APIs
receive names. Single-variable WoE is unchanged (it already accepted strings).

```
bivariate am ~ cyl, gear : IV 1.2989 / 3.6782, LR 9.294805 / 27.9534,
                           p 0.009598 / 8.51e-07  (= direct call)
segment distribution     : n 11, 7, 14; 1s 8, 3, 2 (= direct call)
two-way am by cyl x gear : table equal to direct blr_segment_twoway()
before: “undefined columns selected”; segment tab stopped on `!!sym(...)`
```

### H11 — added-variable plot

Both copied branches (previous model and entered formula) are replaced with
`ols_plot_added_variable(model)`. The private `olsrr:::advarx` / `advary` calls
and the unattached `grid.arrange` are gone.

```
before: object 'advarx' not found
after : 3 plots for mpg ~ disp + hp + wt; every plot has 32 rows and its x/y
        data equals olsrr::ols_plot_added_variable(..., print_plot = FALSE)
```

### M1 — standardized residual chart

The selectable value and all dispatch branches now use **Standardized Residual
Chart**; the dispatcher calls `result_srchart()` once for that value (verified
by evaluating the installed `output$inflobsplot` expression with counting
stubs) and never `result_srplot()`. Its plotted values equal
`rstandard(lm(...))`.

### M2 — residual vs new regressor

The data frame handed to `rvsr_plot_shiny()` is reduced to the rows used by the
fit (`match(rownames(model.frame(model)), rownames(data))`).

```
d <- mtcars; d$hp[3] <- NA; lm(mpg ~ wt + hp, d)
before: arguments imply differing number of rows: 32, 31
after : 31 aligned (drat, residual) pairs, drat equals d$drat[-3]
```

### M3 — heteroskedasticity variable choices

`mm_names()` keeps matrix dimensions (`drop = FALSE`) and drops the intercept
column only when the model actually has one. Single-predictor and no-intercept
models now keep their real predictor names (`"wt"`; `c("wt", "hp")`) for the
BP, F and score variable selectors.

### M4 — selection wrappers

All six wrappers pass `p_enter`/`p_remove`/`p_val` and `details` by name.
Source-driving the forward p wrapper with Details FALSE now gives
`mpg ~ wt + hp` (AIC history 166.0294, 156.6523) instead of
`mpg ~ FALSE + wt + disp` (248.8070, 235.8363). The same named-argument pattern
is applied to the backward/both p wrappers and the three AIC wrappers. This tab
is still disabled in `server.R`/`ui_mlr.R`; it is source-tested only.

### M6 — transformed response

Training validation calls the package defaults (no explicit data), so
`I(am == 1) ~ wt + hp` now works:

```
before: confusion “no such index at level 1”; HL “condition has length > 1”;
        gains/ROC/KS “differing number of rows: 0, 32”
after : accuracy 0.9375; HL chi-square 4.951742, df 8, p 0.7627213;
        10-row gains table — all equal to blorr's default training calls
```

For an explicit test set with a transformed response, blorr looks the response
up with `as.character(formula(model)[[2]])`, which yields a length-2 character
vector for a call, so the request is rejected with a clear validation message
rather than silently using training data. Simple-name responses work on test
data and match `blr_* (model, data = test)`.

### Engine-owned findings still wrong in the reference packages

For H1, H2, H6 and H7 the app keeps calling the public functions, so the
displayed values equal a direct package call even where the engine value is
wrong. The tests assert app = package (not package = truth):

- OLS H1: `result_bp()` with `rhs = TRUE, multiple = TRUE, p.adj = "holm"`
  equals `olsrr::ols_test_breusch_pagan()` for the same model (including the
  currently wrong Holm cell).
- OLS H6: the one-predictor component-plus-residual plot data equals
  `olsrr::ols_plot_comp_plus_resid(..., print_plot = FALSE)`.
- OLS H7: the histogram plot data (bars and curve) equals
  `olsrr::ols_plot_resid_hist(..., print_plot = FALSE)`.
- blorr H2: `blr_residual_diagnostics()$difdev` and all seven influence-plot
  data sets equal the direct `blr_plot_diag_influence()` output.

## Copied procedures replaced

| Old local code | Replacement |
| --- | --- |
| `app-olsrr/logic/logic_regdiag.R:18-68`, both branches: `olsrr:::advarx` / `advary`, local `ggplot` assembly and `grid.arrange` | `olsrr::ols_plot_added_variable(fitted_model)` |
| `app-olsrr/logic/logic_regress.R`: separate `lm(input$regress_fmla)` in `all_use_n()` | one `lm` in `model()`, `ols_regress(model())` for display |
| `app-blorr/logic/logic_regress.R`: `blr_regress(formula, data)` plus a separate `glm` | one `glm` in `model()`, `blr_regress(model())` for display |

No other copied analytical routine remains in these two folders; the remaining
tabs call exported olsrr/blorr functions (the audit's inventory already lists
them as calls, not copies).

## For job D / Claude

1. **Wire the tests.** They are in
   `inst/app-olsrr/tests-xpl/test-app-findings.R` and
   `inst/app-blorr/tests-xpl/test-app-findings.R`. Move/copy them to
   `tests/testthat/` (or source them from there). They locate the app by walking
   up from the working directory to `DESCRIPTION`, use `shiny::testServer()`,
   and `skip_if_not_installed()` for olsrr/blorr/descriptr/caret. Run with the
   reference libraries installed:
   `Rscript -e 'testthat::test_file("inst/app-olsrr/tests-xpl/test-app-findings.R")'`
   (likewise for blorr).
2. **NEWS.md** (one bullet per user-visible fix, under 0.2.1):
   - “Use previous model” in the OLS and logistic apps now reuses the model from
     the last Submit, even after editing the formula box.
   - Partitioning again honours a changed training fraction; “Use test data”
     now requires a test set instead of silently using the training data.
   - The shared Filter step works with current dplyr, and Transform converts
     Date columns and handles column names with spaces.
   - Bartlett’s variable, grouped and formula modes work in the OLS app.
   - Bivariate analysis, multiple-variable WoE, segment distribution and
     two-way segmentation work in the logistic app.
   - The OLS added-variable plot and the residual-versus-new-regressor plot
     (with dropped rows) work; single-predictor heteroskedasticity variable
     lists are populated again.
   - The influence tab’s “Standardized Residual Chart” is selectable and
     dispatches; the disabled selection wrappers pass `details` correctly.
   - Training validation works for transformed responses in the logistic app.
3. **M5/M7 are blorr printer fixes**, not app fixes (the app now displays the
   package object unchanged; tests assert app output equals the package
   printer). Suggested blorr patch:
   - `R/blr-output.R:116-128`: either drop `%` from the concordant/discordant/
     tied labels or print `100 * x$blr_cord[[2:4]]`. Update the blorr printer
     tests that expect proportions.
   - `R/blr-bivariate-analysis.R:281`: `var_name <- pred` (currently
     `names(dist_table)[1]`, which is the renamed internal `pred`).
   - `R/blr-output.R:249`: `c1 <- c(x$var_name, as.character(dtable[[rnames[1]]]))`.
   - `R/blr-output.R:502,508`: use the grouping-variable names:
     `cnames <- c(x$varnames[2], colnames(...))`, `vname <- x$varnames[3]`
     (for `varnames = c(response, variable_1, variable_2)`).
   - Segment table `n%`/`1s%` columns are fractions; rename them to explicit
     proportions (and update `plot.blr_segment_dist` / `secondary_axis_scale_comp`
     which index those names) or keep the names and print a proportion label.
4. **M6 engine follow-up:** `blr_confusion_matrix.default` and
   `blr_test_hosmer_lemeshow` use `as.character(formula(model)[[2]])`; use
   `deparse()` (and `blr_gains_table`'s `names(model$model)[1]` is already a
   single string). After that the app can accept a transformed response with a
   test set; today it shows a validation message.
5. **H1/H2/H6/H7:** untouched here; the apps keep calling the public functions,
   so the package fixes flow through without app changes. Once the sibling
   fixes are in, rerun the app tests in this branch to confirm app = package.

## Checks

Both test files, current tree:

```
app-findings: ............................................
app-findings: ..............................................
══ DONE ════════════════════════════════════════════════════
```

(0 failures, 0 errors; the only warning is that descriptr was built under
R 4.6.2.)

Same tests against a clean `git archive df79783` (with the test files copied in)
fail on every fixed finding:

```
app-olsrr: 10 failures/errors (reporter cap) — H3, H4, H8, H9, H11, M1, …
app-blorr: 10 failures/errors (reporter cap) — H3, H4, H5, H8, H10, M6, …
```

Full-app load smoke test (both app dirs, `shiny::testServer(app_dir, {})`):

```
== inst/app-olsrr
RESULT: ok
== inst/app-blorr
RESULT: ok
```

No `R CMD check` was run here: this branch changes only `inst/app-*` (job D owns
the package metadata/check). The app tests above are the numerical check.

## Commands run (that changed something)

```
Rscript -e 'install.packages(c("caret","shinyBS","shinycssloaders","shinythemes"), lib=".pkg-xplfxc-tmp/lib", repos="https://cloud.r-project.org", Ncpus=4)'
R CMD INSTALL --library=.pkg-xplfxc-tmp/lib /f/R/Packages/statistics/olsrr-wt/fix-071
git archive origin/develop | tar -x -C .pkg-xplfxc-tmp/blorr-src   # blorr, no checkout
R CMD INSTALL --library=.pkg-xplfxc-tmp/lib .pkg-xplfxc-tmp/blorr-src
Rscript -e 'testthat::test_file("inst/app-olsrr/tests-xpl/test-app-findings.R")'
Rscript -e 'testthat::test_file("inst/app-blorr/tests-xpl/test-app-findings.R")'
git archive df79783 | tar -x -C .pkg-xplfxc-tmp/old   # before-fix test evidence
```

## Not fixed / deferred

- **H1** (Holm Breusch–Pagan) and **H6/H7** are the olsrr engine fixes named
  in the brief; the app already forwards the public arguments and was not
  changed. **H2** (blorr DIFDEV) is the blorr engine fix; the app calls remain
  unchanged.
- **M5** (association table proportions under `%` labels) and **M7** (segment
  distribution/two-way printer labels) are in blorr's printers. Fixing them in
  the app would make the app diverge from a direct blorr call and would be a
  second printer, which the audit and the common rules exclude. The app now
  prints the package object unchanged; the exact blorr patch is in “For job D /
  Claude”.
- **M6 with test data and a transformed response** shows a validation message
  because blorr cannot look up a transformed response in explicit evaluation
  data; fixing that requires the blorr `deparse()` change above. Training
  validation is fixed and numerically checked.
- The disabled selection tab (`logic_mselection2.R`) remains disabled; M4 only
  makes the shipped wrappers correct if it is re-enabled. Its all-subsets plot
  handler / best-subsets plot-title wiring omissions noted by the audit were
  left as-is (dormant code, no UI).
- `shiny::renderDataTable` deprecation and `tibble::as_data_frame` deprecation
  in the heteroskedasticity file are warnings, not wrong results; not changed.
