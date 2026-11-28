# pkg-xplf2a — xplorerr 0.2.1 fix round 2, area A (inst/app-inferr + inst/app-descriptr)

Tree: `4426eee` (task/xplorerr-021-int) + the commits below. R 4.6.1, inferr 0.3.3,
descriptr 0.6.1, shiny 1.14.0, ggplot2 4.0.3, tibble 3.3.1, dplyr 1.2.1.
Spec: `F:/R/Packages/_worktrees/xpl-rxa/docs-dev/pkg-xplrxa-audit.md` (read in full),
plus aud1 M1/M4 (`F:/R/Packages/_worktrees/xpl-aud1/docs-dev/pkg-xplaud1-audit.md`) and
aud3 L5 via the re-audit.

Files touched: `inst/app-inferr/**`, `inst/app-descriptr/ui/**`,
`tests/testthat/test-app-inferr-*.R`, `tests/testthat/test-app-descriptr.R`,
`docs-dev/pkg-xplf2a-report.md`, and one line of `R/launch.R` (see "For Claude").

## Findings

| id | status | commit | test | before → after |
| --- | --- | --- | --- | --- |
| N1 (M) sample buttons crash | **FIXED** | `ab8b0ed`, `1dc7112` | `test-app-inferr-findings.R` "N1: every sample-data button…" | `Error in observe: object 'exam' not found` (exam, treatment, mpg, diamonds; mtcars/hsb fine) → all six load the same frame as `inferr::exam`, `inferr::treatment`, `ggplot2::mpg`, `ggplot2::diamonds` |
| N2 (M) inferr Transform copy | **FIXED** | `650250b` | "N2: the transform offers and keeps ordered, logical and POSIXct columns" | data type select for ordered/logical/POSIXct: `numeric`, `factor`, none, none; `final()` classes all `numeric`, `ord` = 1,2,1,2 → select `numeric`/`ordered`/`logical`/`POSIXct`, classes kept, `ord` = lo,hi,lo,hi |
| N3 (M) invalid inputs print numbers | **FIXED** | `bc571dd` | "N3: invalid confidence levels and standard deviations are refused", "N3: the two-proportion calculator refuses…", "N3: the McNemar calculator refuses…" | `sd = 0` → c = Inf; `conf = 1.5` → `[150% Conf. Interval] … NaN NaN`; tsprop `n1 = 0` → z = 0, p = 0.5; `p1 = 1.5` → z = 11.734; `p1 = NA` → `invalid 'width' argument`; `p1 = p2 = 0` → z NaN; McNemar `-1` → Kappa -Inf; all zeros → Kappa NaN, cases NaN → each now stops with a one-line message before the export is called |
| N4 (L) mean reset to NA | **FIXED** | `ed39e38` | "N4: loading data fills the one-sample mean, not NA" | `updateNumericInput('ttest_mu', value = NA)` after finalise → `20.0906` for mtcars (mean mpg, the tab's default variable) |
| N6 (L) deprecated calls | **FIXED** | `ed39e38` | "N6: the app uses as_tibble and all_of()" | 38 `tibble::as_data_frame()` calls (18 warnings on finalise) and `select(input$dplyr_selvar)` (tidyselect "external vector" warning) → 0 and `select(all_of(...))` |
| N7 (L) dead UI outputs | **FIXED** | `7d6d2f2` | `test-app-descriptr.R` "N7: every output in the descriptr UI has server code" | UI ids without server code: `qual_horiz`, `cross4_title`, `cross_mosaic_plot` → none |
| aud1 M1 (M) two-sided p missing | **FIXED** (app side) | `f817645` | "aud1 M1: the two-variance tabs show the two-sided p as well" | `all` printed `Pr(F < f) = 0.8656  Pr(F > f) = 0.1344` and no two-sided row → adds `Pr(|F| > f) = 0.2688` (= 2 × 0.1344 = `var.test` p; the export's `two_tail`, not a new calculation) |
| aud1 M4 (M) boundary inputs | **FIXED** (app side) | `bc571dd` | the three N3 tests | see N3; the inference app now validates every input the audit named |
| aud3 L5 (L) dead code / short-data messages | **FIXED** (app side) | `7d6d2f2` | the N7 test | the two dead UI outputs are gone (N7); `filter_summary` input code no longer exists in the live app; `mult1`/`mult2` already print "Data must have at least 2/3 factor variables." |
| N5 (L) engine display | **NOT FIXED** (engine) | — | — | listed only, see "Deferred / engine" |

Every new test fails on `4426eee`: run with `XPL_APP_DIR_INFERR` /
`XPL_APP_DIR_DESCRIPTR` pointing at a `git archive 4426eee` copy of the two apps,
the new file reports more failures than testthat's 10-failure cap (the visible ones
are the N1 observer error, 3 N2 failures, the N3 confidence/calculator failures and
the M1 failure) and the descriptr N7 test fails with exactly `qual_horiz`,
`cross4_title`, `cross_mosaic_plot`. The N4 and N6 failures were confirmed separately
(a 3-test scratch file: `ttest_mu` NA, `as_data_frame` present, no two-sided row).

## What changed, by finding

### N1 — sample data buttons (`inst/app-inferr/logic/logic_upload.R:152-174`)

`exam`, `treatment`, `mpg`, `diamonds` were read as unqualified names. `server.R`
attaches neither inferr nor ggplot2, so the observer stopped with "object not found"
and the session ended. Now `inferr::exam`, `inferr::treatment`, `ggplot2::mpg`,
`ggplot2::diamonds` (`mtcars`, `hsb` were fine and are unchanged).
`R/launch.R`'s `app_inference()` now also checks `ggplot2` (the audit's N1 fix;
ggplot2 was already in DESCRIPTION Suggests). See "For Claude" — that one line is in
job C's file and can be dropped if job C makes it.

The test hides the four names behind active bindings in the global environment, so an
unqualified read fails while `inferr::exam` still works; it then loads all six sample
sets through `use_sample_data` and compares each frame with its source.

### N2 — Transform copy (`inst/app-inferr/logic/logic_transform2.R`)

Copied the fixed descriptr helpers rather than re-inventing them:
`xpl_data_types` (adds `ordered`, `logical`, `POSIXct`), `xpl_default_data_type()`
(the column's own class among those types, else `numeric`), `selected =` that helper,
a `POSIXct` branch (`as.POSIXct`), a blank new name falling back to the old name,
`gsub(" ", "_")` for every space, and the two mistyped date formats
(`'%y/m /%d'`, `'%y-m -%d'`) replaced by `'%y/%m/%d'`, `'%y-%m-%d'`. The conversion
also reads `input$data_type_i` directly with the same fallback, so a stale reactive
cannot pick an old type. Net effect: diamonds' `cut`/`color`/`clarity` stay factors and
logical/POSIXct columns keep their class instead of becoming integer codes.

### N3 — app-side validation (`shiny::validate(shiny::need(...))`)

New helpers in `inst/app-inferr/xpl-helpers.R` (`xpl_is_number`, `xpl_is_whole`,
`xpl_is_inside`) and, in the tab logic:

| tab | input | rule | message |
| --- | --- | --- | --- |
| `logic_osvar.R` | `sd_osvartest` | number > 0 | "Standard deviation must be a number greater than 0." |
| `logic_osvar.R` | `osvartest_conf` | 0 < conf < 1 | "Confidence level must be between 0 and 1." |
| `logic_itest.R` | `itest_conf` | 0 < conf < 1 | same |
| `logic_ptest.R` | `ptest_conf` | 0 < conf < 1 | same |
| `logic_ttest.R` | `ttest_alpha` | 0 < alpha < 1 | "Alpha must be between 0 and 1." |
| `logic_tsprop.R` | `n1/n2_tspropcalc` | whole ≥ 1 | "Number of observations must be a whole number of at least 1." |
| `logic_tsprop.R` | `prop_tspropcalc1/2` | 0 ≤ p ≤ 1, not NA | "Proportions must be between 0 and 1." |
| `logic_tsprop.R` | both proportions | not both 0 / both 1 | "The test is undefined when both proportions are 0 or both are 1." |
| `logic_mcnemar.R` | `mc_00..mc_11` | whole ≥ 0 | "Counts must be whole numbers of at least 0." |
| `logic_mcnemar.R` | table total | > 0 | "The table must contain at least one observation." |

Always `shiny::validate(shiny::need(...))` (jsonlite masks `validate`). The binomial
and one-proportion calculators already refuse bad input in inferr 0.3.3 itself
(aud1 M4), so they were left alone. The alpha check is the same defect one control
over (`alpha = 1.5` has no critical value); say the word if it should go.

### N4 — one-sample mean (`inst/app-inferr/logic/logic_ttest.R`)

Four `updateNumericInput(value = mean(<data frame>))` calls → `mean(<x>[[1]], na.rm = TRUE)`.
The tab's default variable is the first numeric column, so the box now shows its mean
(mtcars → 20.0906). Note the box is still filled once per data load, not per selected
variable — see follow-up 1.

### N6 — deprecated calls (all `inst/app-inferr/logic/*.R`)

`tibble::as_data_frame(` → `tibble::as_tibble(` (38 places) and
`select(input$dplyr_selvar)` → `select(all_of(input$dplyr_selvar))` in `logic_select.R`.

### N7 — descriptr UI (`inst/app-descriptr/ui/ui_cross.R`, `ui_freq_qual.R`)

Removed the fourth (mosaic) plot block (`cross4_title`, `cross_mosaic_plot`) and
`qual_horiz`. The N7 test walks the live UI tree from `ui.R` through its `source()`
calls and asserts every output id has server code — the app has several `ui_*.R` files
that are not reachable from `ui.R`; those are ignored on purpose.

### aud1 M1 — two-sided F p (`inst/app-inferr/xpl-helpers.R`, `xpl_ts_var_test`)

For `alternative = "all"` the helper now prints the export's own `two_tail`:

```
    Two-sided test       Ha: ratio != 1
  Pr(|F| > f) = 0.2688
```

after the export's print (which shows only the two one-sided tails). Both
two-variance tabs go through this helper. `test-app-inferr-calls.R` and
`test-app-inferr-server.R` compared the whole text with the export's print; they now
compare the export's lines and then the extra line.

## Checks

* `NOT_CRAN=true devtools::test()` — **no failures**; my area's files run with no
  skips: `test-app-inferr-calls.R`, `test-app-inferr-findings.R` (new),
  `test-app-inferr-server.R`, `test-app-descriptr.R`. The skips left in the suite are
  the other areas' missing Suggests in this library (blorr, olsrr, vistributions,
  highcharter).
* The package's `test-package.R` was failing after N1 because
  `app_inference()`'s `check_suggests()` did not list ggplot2; fixed by the one-line
  `R/launch.R` commit (`1dc7112`).
* `git archive HEAD` → `R CMD build` → `R CMD check --as-cran --no-manual`:
  as-is it stops at the dependency step with **1 ERROR, 1 NOTE**:
  `Package required and available but unsuitable version: 'vistributions'`.
  DESCRIPTION (unchanged by me, identical at `4426eee`) says
  `vistributions (>= 0.2.2)`; CRAN still serves 0.2.1, so nothing in this tree can
  satisfy it. That is a job C/D release item, not this area.
* The same check with `_R_CHECK_FORCE_SUGGESTS_=false` (only to get past that
  pre-existing item): **0 errors, 0 warnings, 1 NOTE** — the NOTE is the maintainer
  address change ("New maintainer / Old maintainer"), the one the brief allows.
  `checking examples ... OK`, `checking tests ... OK`, compiled code OK, no
  code/documentation problems. (Under `R CMD check` the app tests skip: the whole
  suite uses `skip_on_cran()`, so `devtools::test()` with `NOT_CRAN=true` is the run
  that exercises them.)

## For Claude / job C

1. `NEWS.md`, one plain bullet per user-visible fix under 0.2.1:
   * "The inference app's sample data buttons (Exam, Treatment, MPG, Diamonds) no
     longer end the session when the app is started from xplorerr."
   * "The inference app's Transform step offers ordered, logical and POSIXct column
     types and no longer turns such columns into integer codes."
   * "Confidence levels, standard deviations, sample sizes, probabilities and McNemar
     counts in the inference app are checked before the test runs, so an invalid value
     shows a message instead of Inf/NaN."
   * "The one-sample t tab fills in the sample mean when the data is approved."
   * "The two-variance tabs print the two-sided p for the `all` alternative."
   * "The descriptr app no longer shows empty plot panels on the cross table and
     qualitative frequency tabs."
   * "The inference app uses `tibble::as_tibble()` and `tidyr::all_of()` (no
     deprecation warnings on finalise)."
2. `R/launch.R:66` — `app_inference()`'s `check_suggests()` now includes `'ggplot2'`
   (commit `1dc7112`). The audit's N1 fix requires it and `test-package.R` enforces it;
   keep it unless job C re-applies it (a one-line conflict at worst).
3. `DESCRIPTION`: `vistributions (>= 0.2.2)` cannot be satisfied from CRAN (0.2.1 is
   current). This blocks `R CMD check --as-cran` for everyone; decide whether to wait
   for the 0.2.2 release or relax to `(>= 0.2.1)`.
4. No test outside my folders was needed; the new app test file is wired into
   `tests/testthat/` and uses the shared `xpl_app_dir()`/`xpl_select_block()` helpers.

## Deferred / engine (not fixed here)

* **N5 (engine display, list only):** small-unit data prints Mean/SE/SD as 0 or one
  digit (`5e-04`); p < 5e-5 prints 0; GOF with equal expected prints
  `66.6666666666667`; Levene variables labels groups "Levels 0, 1, 2"; binomial group
  names are 0/1 instead of the level names; independent t orders groups by first
  appearance while the two-variance tab orders by level; Welch DF prints as an integer
  with no Welch CI; descriptr's `Missing` percent shows `16.66667`.
* inferr 0.3.3 still accepts the invalid inputs listed in inferr#99; the app now stops
  before calling it.

## Follow-ups (written out)

1. *One-sample t mean follows the chosen variable.* `logic_ttest.R` fills `ttest_mu`
   with the mean of the first numeric column only, on `finalok`/`submit_part_train_per`.
   Choosing `read` leaves `mean(id) = 100.5` in the box. Add
   `observeEvent(input$var_ttest, {...})` that sends
   `mean(final_split$train[[input$var_ttest]], na.rm = TRUE)` (or leave the box empty
   and require the user to type mu). Not in N4, which asks only that it not be NA.
2. *Date formats in the other apps.* The two mistyped format strings fixed here
   (`'%y/m /%d'`, `'%y-m -%d'`) are the same in `inst/app-olsrr`, `inst/app-blorr`,
   `inst/app-rfm` and `inst/app-vistributions` (round 1 fixed only the descriptr copy).
   Sweep them for consistency (job C / round 3).
3. *`logic_transform2.R` dead code.* `data_types()` is now unused in both apps (the
   conversion reads the input directly, as the fixed descriptr copy does) and the
   commented-out block below it is dead. Removing them is cosmetic; left alone to keep
   the two copies identical.
4. *`cross table tab` plots.* `descriptr::plot.ds_cross_table` has no mosaic method, so
   the removed `cross_mosaic_plot` panel could only be implemented with new code; the
   audit offered "remove or implement", and removing is the narrow fix.
5. *Other `PARTLY` item in aud3 L5 (dead code) was already gone*; only the dead UI
   outputs remained, fixed under N7.

## Commands that changed something

* `Rscript` probes in `.pkg-xplf2a-tmp/` (invalid-input displays, baseline `git archive
  4426eee` app runs) — scratch, not committed.
* `NOT_CRAN=true Rscript -e "devtools::test()"` (via `heavy-slot.sh`) and the same for
  the four area test files, plus runs with `XPL_APP_DIR_INFERR`/`XPL_APP_DIR_DESCRIPTR`
  pointing at the `4426eee` copies.
* `git archive HEAD | tar -x` → `R CMD build` → `R CMD check --as-cran --no-manual`
  (temp libs from round 1 joined on `R_LIBS`; `vistributions` 0.2.2 not on CRAN).
