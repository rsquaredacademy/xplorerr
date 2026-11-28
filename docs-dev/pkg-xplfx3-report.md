# pkg-xplfx3 — xplorerr 0.2.1 fix round 3 report

Worktree `F:/R/Packages/_worktrees/xpl-fx3`, branch `task/xplorerr-fx3`, from
`def9afc`. All app findings of the Codex audit `pkg-xplrx3` were fixed. The
engine finding E1 is handled by an app guard only; inferr itself was not
changed (Claude files the upstream engine issue separately).

**Status: all app findings FIXED; 0 test failures / 0 test errors.**

## Result summary

| Finding | Status | Test (`tests/testthat/test-app-xplfx3-findings.R`) | Before | After |
| --- | --- | --- | --- | --- |
| H1 OLS stale regression | FIXED | `H1: OLS Submit refits on the current training data` | 32 observations, original 32-row coefficients after Submit on 20 rows | 20 observations, `coef(lm(mpg ~ wt + hp, mtcars[1:20,]))` = 37.4617833, -3.3362274, -0.0440072 |
| H2 logistic stale regression | FIXED | `H2: logistic Submit refits on the current training data` | 32 observations after Submit on 20 rows | 20 observations and `coef(glm(am ~ wt + hp, mtcars[1:20,], binomial))` = 374.2241603, -136.9639453, 0.3738833 (the 20-row split is separated, hence the large values; both sides use the same fresh fit) |
| H3 Date filter arithmetic | FIXED | `H3: visualizer Date filters compare dates, for every operator` | `>`/`>=` returned all 3 rows, `<`/`<=`/`==` returned 0 | all five operators select the Date rows: `<` 1, `<=` 1:2, `==` 2, `>` 3, `>=` 2:3 |
| H4 factor label crash | FIXED | `H4: visualizer factor filters accept an ordinary label` | `object 'a' not found`; mock session destroyed | rows 1 and 3, `g = a, a` |
| H5 base grouped boxplot | FIXED | `H5: base grouped boxplot Generate works without a partition` | `argument is of length zero` at `f_split$num_data > 0` | 3 boxes, medians for cyl 4/6/8 = 26, 19.7, 15.2 |
| H6 multi-line Y maximum | FIXED | `H6: multi-line Y range includes a selected Y that is also X` | automatic maximum 6.9 | 7.9 (`max(Sepal.Length, Petal.Length)`) |
| H7 histogram Y scaling | FIXED | `H7: histogram Y limit follows the interval convention` | left-closed counts 0, 1, 20 but limit 10.5; density limit 0.5 | counts 0, 1, 20 with limit 21; density limit `max(density) * 1.05` |
| E1 constant ANOVA (app guard) | FIXED in app | `E1: a constant ANOVA response is rejected before inferr` | NaN F/Sig. and misleading R-squared 0.5152 table | `The response is constant, so ANOVA is not defined.` |
| M1 Transform loses classes | FIXED | `M1: OLS and visualizer default Transform keep POSIXct and logical` | POSIXct defaulted to numeric (epoch seconds); logical to numeric in OLS | default UI type is POSIXct in both apps and logical in OLS; classes preserved |
| M2 NA breaks axis ranges | FIXED | `M2: axis ranges ignore NA rows in the plotted columns` | `min`/`max` were NA, numeric limits absent | scatter x 1..3, y 2..6; box maxima use non-missing mpg 33.9 |
| M3 grouped line aesthetics | FIXED | `M3: grouped ggplot lines map aesthetic columns, not constants` | 1 colour and 1 linetype for 3 Species | 3 colours and 3 linetypes |
| M4 invalid RFM input kills session | FIXED | `M4: invalid RFM scores show validation, not a dead session` | quantile missing-value error; empty rows `replacement has 1 row`; empty id `names` length error | validation messages for NA, empty data and empty id; a valid submission still matches `rfm::rfm_table_customer()` |
| M5 empty Group Summary | FIXED | `M5: empty Group Summary selection shows a validation message` | `undefined columns selected` | `Select a grouping variable and numeric summary variable.` |
| M6 one-level Levene | FIXED | `M6: grouped Levene rejects a one-level factor with a message` | `contrasts can be applied only to factors with 2 or more levels` | `The grouping variable must have at least two observed groups.` |
| M7 Plotly fit with NA | FIXED | `M7: Plotly fit line uses the same complete rows as the points` | `Tibble columns must have compatible sizes: y 31, x 32` | fitted trace on the 31 complete pairs, equal to `lm(disp ~ mpg)` fitted values |
| L1 line labels use boxplot inputs | FIXED | `L1: line titles and axis labels use the gline inputs` | title `Unrelated box title` | `Requested line title`, matching subtitle/x/y labels |
| L2 empty influence text | FIXED | `L2: Cook's D text output shows the largest diagnostic values` | `nchar(output$inflobs) == 0` | prints the five largest Cook's D values (top 0.4236 for mtcars `mpg ~ wt + hp`) |
| L3 helper rename ids | FIXED | `L3: the transform helper uses each app's rename ids` | `NA., NA..1, ...` for OLS/blorr/visualize | `mpg, cyl, disp, hp, drat, wt, qsec, vs, am, gear, carb` for all six data apps |
| L4 deprecated tibble calls | FIXED | `L4: OLS Bartlett choices do not use deprecated tibble calls` | `as_data_frame()` deprecation warning | `as_tibble()`; no deprecation warning |
| L5 missing final newline | FIXED | `L5: the influence panel UI ends with a newline` | `incomplete final line found` warning | `readLines()` is silent |

All tests use `shiny::testServer()` with the real app logic and input IDs, or
the real helper for the plot-scaling tests. They assert displayed values,
classes or validation messages, not just absence of an error. They fail on
`def9afc`: a targeted run against a clean `git archive def9afc` install gave
FAIL/ERROR for every finding test; L3 was additionally run with the old
committed helper (it has no `app` argument and sends space-separated rename
ids), where it errors, which is the L3 defect itself.

## Code changes

- H1/H2: `model` is now `eventReactive(input$submit_regress, ...)` and reads
  `input$regress_fmla` at submit time. The old `regress_fmla` reactiveVal was
  removed. `grep -rn 'reactiveVal(' inst/app-*` found no other app using this
  caching pattern.
- H3/H4: the visualizer filter no longer builds R code with `eval(parse())`.
  `xpl_coerce_filter_value()` coerces to Date, factor/character, numeric or
  logical and the column is compared directly; NA comparisons are dropped.
- H5: `logic_box2.R` reads the current `final_split$train` columns at Generate;
  the unreachable `f_split$num_data` partition dependency was removed.
- H6/L1: `ylinemax()` uses `input$gline_y` directly and omits NAs; line titles
  and axis labels now read the `gline_*` inputs instead of `gbox_*`.
- H7: `hist_ylim()` takes the `right` interval convention and defaults NULL to
  `TRUE`; `logic_hist.R` passes `input$hist_interval` for count and density
  limits.
- E1: `logic_anova.R` checks the observed response before
  `xpl_oneway_anova()`.
- M1: both Transform files offer the full eight types, pick the matching class
  by default, and convert POSIXct/logical/ordered explicitly.
- M2: ranges use the actually selected X/Y columns, finite values and
  `shiny::validate()` for all-missing input.
- M3: `ggline2()` maps column names with `.data[[...]]`; constant aesthetics
  remain outside `aes()`.
- M4: `logic_rfm_score.R` validates non-empty data, selected/unique columns,
  finite numeric columns and an analysis date before any engine call; plot
  observers `req()` a computed score.
- M5: Group Summary validates both names, their types and that they differ.
- M6: grouped Levene validates at least two observed groups after NA removal.
- M7: `scatterly()` fits on the complete-case x/y rows and plots those fitted
  values.
- L2: Cook's D prints its largest values; the empty text panel is not rendered
  for the plot-only procedures.
- L3: `xpl_set_transform()` gained `app`, with `xpl_transform_gap()` selecting
  the space for inferr/descriptr/rfm and no space for olsrr/blorr/visualize.
- L4: `tibble::as_data_frame()` replaced by `tibble::as_tibble()`.
- L5: trailing newline added to `ui_diag_influence.R`.

## Checks

Build from a clean `git archive HEAD` (HEAD `4a72c76`):

```text
R CMD build .                                              PASS
R CMD check --as-cran --no-manual (LC_ALL=C, LANG=C)       0 ERROR / 0 WARNING / 1 NOTE
```

The single NOTE is the known incoming maintainer-email change. The CRAN-check
test run was `FAIL 0 | WARN 8 | SKIP 35 | PASS 145`; the new file is skipped by
`skip_on_cran()` like the other app tests.

Full suite with `NOT_CRAN=true`, namespace-aware environment:

```text
failed error warning skipped passed
     0     0      13       0    949
sum(r$error) = 0, sum(r$failed) = 0
```

The 13 warnings are package build-version warnings plus four glm separation
warnings and two ggplot/plotly missing-row notices in the new tests; no test
warning is a failure.

Engines: olsrr 0.7.1 (supplied tarball, MD5 c6a3db78918e67e5d3bdec09b83b99e1),
vistributions 0.2.2 (supplied tarball, MD5 893bd83ff2b7e25425f2862ba9ebf869),
inferr 0.3.3, descriptr 0.6.1, blorr 0.3.2, rfm 0.5.1. R 4.6.1, shiny 1.14.0,
ggplot2 4.0.3, plotly 4.12.1, highcharter 0.9.5.

Commands (all builds/tests/checks in disposable copies):

```powershell
git archive HEAD | tar -x -C %TEMP%\xplfx3-check\src
R CMD build .
$env:LC_ALL='C'; $env:LANG='C'
R CMD check --as-cran --no-manual --output=../check xplorerr_0.2.1.tar.gz
Rscript -e "test_dir('tests/testthat', env=new.env(parent=asNamespace('xplorerr')))"
git archive def9afc | tar -x -C %TEMP%\xplfx3-old\src
R CMD INSTALL --library=%TEMP%\xplfx3-old\lib %TEMP%\xplfx3-old\src
```

## Fresh pass

After the fixes the full suite re-drove the app tabs (`test-app-olsrr-findings`,
`test-app-blorr-findings`, `test-app-inferr-server`, `test-app-descriptr`,
`test-app-rfm`, `test-app-visualizer-output`, `test-app-visualizer-ggplot` and
the new file), plus a separate 15-case probe of the touched functions: typed
character/logical/numeric filters with NA rows, all-NA scatter/box ranges,
empty factor box selection, grouped line mapping with and without aesthetics,
Plotly fit with NA in both columns, valid and invalid transaction scoring,
logical/ordered transforms, constant ANOVA with NA rows, Levene with one
observed group, and an empty Group Summary summary variable. All passed.

New problem found and fixed during this pass: passing the new `right`
argument through `hist_ylim()` broke the existing visualizer test when
`input$hist_interval` was unset (`if (right)` on NULL). `hist_ylim()` now
defaults NULL/zero-length `right` to `TRUE`; the existing test passes.

## Left

- E1's engine defect remains in inferr 0.3.3 (the app now hides it). Not
  changed here by instruction; the upstream issue is filed separately.
- No other wrong app result is known for the tested paths. The audit report
  `docs-dev/pkg-xplrx3-audit.md` was not committed, as instructed.
