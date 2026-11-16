# pkg-xplfxa: xplorerr fix round 1 — area A, `inst/app-inferr`

Job: pkg-xplfxa. Branch `task/xpl-fxa`, based on `df79783`. Area: `inst/app-inferr` only.
Spec: `docs-dev/pkg-xplaud1-audit.md` (in worktree `xpl-aud1`; all 20 H / 6 M / 1 L) and H1 of
the first audit (`docs-dev/xplxx021-audit.md`). Common rules: `F:/pm/notes/2026-11-15-day/briefs/pkg-xplfx-common.md`,
`F:/pm/notes/2026-11-01-pkg-audits/common-pkgfix.md`.

R 4.6.1 (Windows 11 x64), inferr **0.3.3** (user library, version checked), shiny 1.14.0,
dplyr 1.2.1, testthat 3.3.2. No file outside `inst/app-inferr` was modified.

## What changed

`inst/app-inferr/xpl-helpers.R` was 1818 lines of copied inferr code ending in local
printers; it is now ~330 lines of adapters that call the inferr 0.3.3 exports and print
their results with the package's own `print` methods:

```r
result <- rlang::inject(inferr::ifr_os_t_test(data, !!rlang::sym(x), mu = mu, ...))
cat(capture.output(print(result)), sep = "\n")
invisible(result)
```

The logic files hold the selected columns as character strings while the exports read
their column arguments with `substitute()`, so the names are turned back into bare
symbols with `rlang::inject()` / `!!rlang::sym()` (and `!!!rlang::syms()` for the
variadic exports `ifr_cochran_qtest`, `ifr_levene_test`, `ifr_ts_var_test`). The wrapper
returns the exported object invisibly (so tests can read the fields) while
`verbatimTextOutput` + `renderPrint` shows only the printed table (verified: `renderPrint`
does not print an invisible value).

`xpl-output.R` (1304 lines of copied printers) and `xpl-format.R` (71 lines of formatting
helpers used only by those printers) are deleted, and their `source()` lines are removed
from the 15 logic files. Every printer now comes from inferr.

### Copied versus called (old local function → export called)

| old local entry | now calls | notes |
| --- | --- | --- |
| `xpl_os_t_test`, `ttest_comp` | `inferr::ifr_os_t_test` | `mu`, `alpha`, `alternative` |
| `xpl_oneway_anova`, `anova_split/avg/calc` | `inferr::ifr_oneway_anova` | `x` numeric, `y` factor, kept as factor |
| `xpl_chisq_assoc_test`, `df_chi/efmat/pear_chsq/lr_chsq*/yates_chsq/mh_chsq/efm/pear_chi/chigf` | `inferr::ifr_chisq_assoc_test` | corrected/LR/MH/effect sizes printed |
| `xpl_chisq_gof_test`, `chi_cort/chigof` | `inferr::ifr_chisq_gof_test` | named `correct` |
| `xpl_cochran_qtest`, `cochran_comp/sums/coch/sums`, `coch_data` | `inferr::ifr_cochran_qtest` | `!!!syms(vars)`; `coch_data` deleted (it was unused) |
| `xpl_ts_ind_ttest`, `indth/data_split/indcomb/da/mean_t/sd_t/std_err/indcomp/sd_diff/se_diff/conf_int_p/indsig/df/fsig/indpool/check_x/check_level` | `inferr::ifr_ts_ind_ttest` | `confint`, `alternative` |
| `xpl_levene_test`, `lev_metric/lev_comp` | `inferr::ifr_levene_test` | variadic variables, or named `group_var` |
| `xpl_mcnemar_test`, `mcdata/mctestp/tetat/mcpval/mcpex/mcstat/mccpval/mckappa/mcserr/mcconf/prop_fact/serr/mccomp` | `inferr::ifr_mcnemar_test` | matrix/table path as the logic builds a table |
| `xpl_os_prop_test`, `prop_comp` | `inferr::ifr_os_prop_test` | data path (symbol) and numeric calculator path |
| `xpl_os_var_test`, `osvar_comp` | `inferr::ifr_os_var_test` | `sd`, `confint`, `alternative` |
| `xpl_ts_paired_ttest`, `paired_comp/paired_data/paired_stats/cor_sig/conf_int_t/samp_err` | `inferr::ifr_ts_paired_ttest` | `confint`, `alternative` |
| `xpl_runs_test`, `expruns/sdruns/nruns2`, `xpl_nsignC` | `inferr::ifr_runs_test` | `drop`, `split`, `mean`, `threshold` |
| `xpl_ts_prop_test`, `prop_comp2` | `inferr::ifr_ts_prop_test` | |
| `xpl_ts_prop_grp` | `inferr::ifr_ts_prop_group` | adapter: local `group` arg → export `group` (positional) |
| `xpl_ts_prop_calc` | `inferr::ifr_ts_prop_calc` | |
| `xpl_ts_var_test`, `var_comp/tibble_stats/tbl_stats`, `xpl_gvar` | `inferr::ifr_ts_var_test` | variadic two columns, or one column + named `group_var` |
| `xpl_binom_calc`, `binom_comp` | `inferr::ifr_binom_calc` | |
| `xpl_binom_test` | `inferr::ifr_binom_test` | keeps the second factor level as success |

Nothing the app shows lacks an export, so **no local procedure code was kept** (brief item 2).

### Logic-file wiring changes (all inside `inst/app-inferr/logic`)

* `logic_anova.R`: removed the `as.numeric(as.character(...))` conversion of the grouping
  column — the factor is passed straight to `ifr_oneway_anova` (H15).
* `logic_tsvar.R`: the variables tab now passes `variables = c(a, b)` and the grouped tab
  `variables = a, group_var = b` (H3). Before, both tabs passed two positional names, so the
  second measurement was used as a grouping variable.
* `logic_osprop.R`: the data tab now passes `variable=`, `prob=`, `alternative=` by name; the
  fourth positional argument of the old signature was `phat`, which is why every alternative
  showed the two-sided p (H2).
* `logic_transform2.R`: the Transform step no longer `eval(parse(...))`s
  `as.Date(original()$col, format)` / `as.<type>(original()$col)`; it indexes the column and
  calls `as.Date(col, format = input$date_type_i)` or `do.call(paste0("as.", type), list(col))`
  (Date conversion and names with spaces).
* `logic_filter.R`: `filter_(paste(...))` replaced by a validated comparison on the selected
  column (`<`, `>`, `<=`, `>=`, `==`), coercing the typed value to the column type for numeric
  and Date columns, and dropping rows with an `NA` comparison as `dplyr::filter()` does.

## Tests

`inst/app-inferr/tests-xpl/test-inferr-calls.R` (328 assertions) and
`inst/app-inferr/tests-xpl/test-app-server.R` (37 assertions) — **365 passed, 0 failed,
0 skipped**.

```text
$ Rscript -e 'library(testthat); testthat::test_file("inst/app-inferr/tests-xpl/test-inferr-calls.R")'
inferr-calls: (all pass)
$ Rscript -e 'library(testthat); testthat::test_file("inst/app-inferr/tests-xpl/test-app-server.R")'
app-server: (all pass)
```

* The first file sources `xpl-helpers.R` (the audit's own reproduction setup) and for every
  procedure × every alternative/option the UI offers asserts that the displayed text is
  `identical()` to `capture.output(print(<inferr export>))` — so the statistic, DF and p-value
  shown are the package's — and additionally checks the returned fields against base R/stats.
* The second file builds the real server function from `server.R` (UI libraries such as
  `shinyBS` are not installed here, so `testServer()` is run on the server function with the
  app directory as working directory), loads HSB through the app's sample button, runs the
  app's own Transform/Apply, selection, Filter and final-approval steps, and asserts the
  rendered `renderPrint` text.

Both files fail on `df79783`. Running `test-app-server.R` against a copy of the app with the
old `xpl-helpers/xpl-output/xpl-format` and the old `logic_anova/tsvar/osprop/filter/transform2`
gives **11 failed assertions and 3 errors** (H1, H2, H3; `filter_()` defunct; Date/space
transform crash). The audit's A1-4/H1 numbers before/after (`before-after.R` in scratch):

| case | HEAD d/f79783 | fixed tree | stats::t.test |
| --- | ---: | ---: | ---: |
| hsb / read / mu 50 / both | 0.9988 | 0.00239385 | 0.00239385 |
| hsb / read / mu 50 / greater | 0.9988 | 0.00119692 | 0.00119692 |
| hsb / read / mu 50 / less | 0.9988 | 0.998803 | 0.998803 |
| hsb / read / mu 55 / greater | 0.00009 | 0.999911 | 0.999911 |
| mtcars / mpg / mu 20 / both | 0.5336 | 0.932761 | 0.932761 |
| mtcars / mpg / mu 20 / greater | 0.5336 | 0.46638 | 0.46638 |

## Findings

Status: **FIXED** for all 20 H and 5 of 6 M by delegation to the exports (the audit's
"Copied versus called" recommendation); the one M item that is upstream-only is described.

### High

| ID | before (HEAD, as audited) | after (displayed) | test / evidence |
| --- | --- | --- | --- |
| H1 one-sample t wrong p for both/greater | .9988 / .9988 / .9988 (hsb read 50); .00009 for mu 55 greater; .5336 mtcars | .00239 / .99880 / .00120; .99991; .93276 | `one sample t shows inferr's p ...`; server test asserts 0.00239 / 0.0012 and identical text |
| H2 data one-proportion ignores alternative | server showed .2031 for every choice | greater .1015, less .8985, both .2031 | `one proportion uses the selected alternative`; server test |
| H3 two-variance variables tab treats 2nd measurement as group | error `invalid 'width' argument` | F = 1.1701, DF 199/199, tails .8656/.1344 | `two variance tests work through both tabs`; server test all three alternatives |
| H4 independent-t difference SD/CI | SD 2.236, CI [-6.53035, -1.46965] | SD 1.581, CI [-7.58438, -0.41562]; Welch CI also returned | `independent t ...` (pooled SD formula and both t intervals vs `t.test`) |
| H5 Welch DF rounded (inferr#89) | DF 3, p .0534 / .0267 | DF printed as `3` (inferr's value), p .0548 / .0274 = stats | see "H5" below |
| H6 one-variance SD interval dimentionally wrong | [3.8737, 10.6527] | [4.8318, 8.0127] | `one variance shows the repaired SD interval` |
| H7 categorical NA becomes failure/excess N | binom failure N 2, upper .054687; osprop N 4 p 1; GOF N 4 | failure N 1, upper .019531; osprop N 3 phat .6667; GOF N 3 | `binomial test shows the two-sided result`, `one proportion ...`, `chi square goodness of fit ...` |
| H8 incomplete observations crash | errors on every t/variance/paired/ANOVA/runs/Cochran example | all run on complete cases (os t p .01294 for the audit's NA frame; runs n 3; Cochran n 2) | same test files (NA cases in each block) |
| H9 GOF ignores FALSE; correction invents departure | binary FALSE chi .05 p .8231; 2x2 all-5s adjusted chi .2 p .6547 | chi 0 p 1; adjusted chi 0 p 1 | `chi square goodness of fit honours the correction flag`, `chi square association ...` |
| H10 association LR NaN with empty cell | NaN / NaN | 27.7259 / p 1.3978e-07 | `chi square association ...` (LR formula check) |
| H11 McNemar exact p > 1 / lost fixes | 1.375; corrected .25; no-discordance 2 | 1; 0; 1 | `mcnemar exact p is bounded ...` |
| H12 paired correlation p > 1 | 1.96 for r = -.9 | 0.0374 (cor.test .037386) | `paired t uses raw t and the corrected correlation p` |
| H13 Levene/BF reversed; retained N/DF | BF 6.4843 / Levene 5.5071 (swapped); N 32 / DF 29 with NAs | BF 5.5071 (median) / Levene 6.4843 (mean); N 29 / DF 26 | `levene test reports the three centres with retained data` |
| H14 ANOVA rounds before inference | HSB p 0; small units F NaN; singleton crash | 4.283274e-09; F 24 p .0080499; F 18.89 p .04907 | `one way anova ...` |
| H15 ANOVA caller destroys text factors | server crash | F 24 p .0080499 | server test (text-labelled factor through Transform) |
| H16 columns named x / y crash | errors | same p as renamed data | `one way anova ...`, `independent t ...` |
| H17 runs N before drop / underflow | Total Cases 200 with drop; p 0 for the 100/100 case | Total Cases 182; p 9.38e-45 | `runs test shows retained N and the normal upper tail` |
| H18 non-binary/extra-group designs accepted | race tested (.055), 3-group variance tested a/b | rejected: `variable must be a binary variable...`, `must have exactly two levels`, `exactly two variables` | `one proportion ...`, `two variance tests ...`, `mcnemar ...` |
| H19 premature rounding | small-unit data crash; mtcars .93281 | t 2.4227 p .09394; .93276 | `one sample t ...` |
| H20 Cochran 0/1 and logical code | Q = -1.2, p = 1 | Q = 6, p = .0498 | `cochran's Q handles factor, 0/1 and logical codings` |

### Medium

| ID | status and evidence |
| --- | --- |
| M1 two-sided binomial discarded | **FIXED** for the display: the binomial tab now prints `Two-sided Pr(k) <= Pr(8) = 0.007` (32/8, binom.test 0.00700037). The two-variance `all` tab still shows only the two F tails because the UI has no two-sided choice; the repaired `two_tail` field is returned by the export and the app's test asserts it (2 × min tail). |
| M2 labels | **FIXED** for two proportions: all three paths print `Pr(|Z| > |z|)` (was `Pr(|Z| < |z|)`), and phi is `NA` outside 2x2 (Cramer's V shown instead). The variance-ratio and folded-F labels are now exactly inferr 0.3.3's own print text (upstream wording, not app text); the runs printer labels the threshold groups `Cases < Test Value` / `Cases > Test Value` as the package does. |
| M3 lost raw-statistic decimals | **FIXED**: two-proportion calculator 25/30 .2/.1 greater prints **0.147** (was .148); one-proportion one-sided tails .2819/.7181 (was .2818/.7182); GOF p comes from the raw chi-square (was from a rounded statistic); the paired difference interval is returned at full precision (`conf_int_diff`, checked against `t.test`), although inferr's own printer displays the table at two decimals. |
| M4 boundary/degenerate input | **FIXED**: `success` must be an integer in 0..n, `prob` strictly inside (0, 1), constant data rejected (`data are essentially constant`), all-tie runs and no-discordance Cochran have explicit errors (all from the exports). |
| M5 unused levels / character encodings | **FIXED**: independent t drops unused grouping levels after complete cases; character two-proportion group/outcome works (homogeneous group gives .046); character two-variance groups get group names; declared unused outcome levels are preserved. |
| M6 defunct `filter_()` | **FIXED** (shared rule): the filter step keeps 99 HSB rows for `read > 50` and the t test then runs on those 99 rows (server test). |

### Low

L1 (`xpl_nsignC(numeric()) == 1`): **NOT A BUG for the app any more** — the app no longer
calls the native helper; the runs test is inferr's R implementation, which rejects fewer than
two observations. The package export still returns 1 for empty input; see "For job D".

### H5 — Welch DF (inferr#89), as instructed

inferr 0.3.3 stores `df_satterthwaite = round(<raw Satterthwaite DF>)` and prints that
rounded value (3 for the audit's fixture), but computes `sig`, `sig_l` and `sig_u` from the
**unrounded** DF (2.941176) and the Welch interval from the unrounded DF too. The app now
shows the DF the way inferr prints it (3) and the package's p-values (.0548 / .0274 / .9726),
which equal `stats::t.test(var.equal = FALSE)` on the raw DF. Because the p-value does **not**
use the rounded DF, no note was added to the app output (brief item 3). The test
`independent t shows pooled and Welch results from inferr` pins both facts: displayed
`df_satterthwaite` equals `round(t.test(...)$parameter)` and `sig`/`sig_l`/`sig_u` equal the
stats values. inferr 0.3.4 is expected to return the raw DF; when the app's inferr dependency
moves to 0.3.4 the printed DF becomes 2.9412 with no app change.

## Shared Transform / Filter copies (common rules)

* **Transform** (`logic_transform2.R`): Date conversion used an unquoted format string inside
  `eval(parse(...))` and the same parse broke on any column name containing a space. Replaced
  with direct indexing + `as.Date(col, format = <selected format>)`; other types use
  `do.call("as.<type>", list(col))`. Server test: a `"start date"` character column converts
  to `Date` under `%Y-%m-%d`, `score` becomes numeric, `grp` becomes a two-level factor.
* **Filter** (`logic_filter.R`): `filter_(paste(...))` was defunct with dplyr 1.2.1. Replaced
  with a validated comparison on the selected column (numeric/Date/character aware), dropping
  `NA` comparisons. Server test: `read > 50` → 99 rows.

## Dead copies removed

Removed: `xpl-output.R`, `xpl-format.R`, all the local computation helpers listed in the
"Copied versus called" table, `coch_data` (already unused), and the app's calls to the native
helpers `xpl_gvar` (former lines 812/1607) and `xpl_nsignC` (former line 1389).

After this change `xpl_gvar` and `xpl_nsignC` have **no caller in `inst/`**. They are still
exported by `R/RcppExports.R`, implemented in `src/xpl-tvar.cpp` / `src/xpl-nsign.cpp`, and
exercised by `tests/testthat/test-compiled-helpers.R`. I did not edit `src/`, `R/` or
`tests/`.

## Checks run

```text
# tests (source tree)
Rscript -e 'library(testthat); testthat::test_file("inst/app-inferr/tests-xpl/test-inferr-calls.R")'
  -> 328 passed, 0 failed, 0 skipped
Rscript -e 'library(testthat); testthat::test_file("inst/app-inferr/tests-xpl/test-app-server.R")'
  -> 37 passed, 0 failed, 0 skipped

# clean tarball from `git archive HEAD`, scratch lib only
R CMD build --no-build-vignettes srcroot                 -> OK, xplorerr_0.2.1.tar.gz
R CMD INSTALL --library=lib xplorerr_0.2.1.tar.gz        -> * DONE (xplorerr)
# installed app contents
logic, mystyle.css, server.R, styles.css, tests-xpl, ui, ui.R, xpl-helpers.R
# package test suite against the installed package
test_dir(tests/testthat)                                 -> 36 passed, 0 failed, 0 errors
```

The app's own R files are not package code, so `R CMD check` is job D's (it also owns
`DESCRIPTION`/`tests/`); the build and install above confirm the package still installs with
the deleted `inst/app-inferr/xpl-output.R` / `xpl-format.R` and that no code references them.

## For job D / Claude

1. **DESCRIPTION**: add `rlang` to `Suggests`. `inst/app-inferr/xpl-helpers.R` now uses
   `rlang::inject()`, `rlang::sym()` and `rlang::syms()` (the app's `server.R` already has
   `library(rlang)`; inferr is already in `Suggests`).
2. **R/launch.R**: `app_inference()` does not call `check_suggests("inferr")` (or `"rlang"`),
   although the app now requires inferr for every procedure. Add both checks; no other
   launcher change.
3. **NEWS.md** (wording for you to place under 0.2.1):
   * "The inference app now calls the inferr 0.3.3 exports instead of carrying copies of the
     tests. Wrong or missing results fixed: one-sample t p-values for `both` and `greater`
     (hsb read: 0.00239 and 0.00120, not 0.9988), the data one-proportion alternative, the
     independent-t difference SD and confidence intervals, the Welch p-values, the
     one-variance SD interval, the Levene/Brown–Forsythe labels and retained N/DF, ANOVA
     p-values (small units, strong separation, text-labelled groups, `x`/`y` columns),
     chi-square correction and likelihood ratio, McNemar exact p, the paired correlation p,
     runs N after dropping ties, Cochran's Q for 0/1 data, the two-sided binomial result, the
     two-sided proportion label and the reported decimals of proportion tests."
   * "The inference app's Transform step converts Date columns and columns whose names contain
     spaces, and its Filter step works with current dplyr."
4. **tests/testthat**: wire `inst/app-inferr/tests-xpl/test-inferr-calls.R` and
   `test-app-server.R` in (they are self-contained; they locate `inst/app-inferr` by walking up
   from the working directory and skip if the app's Suggests are unavailable). They need
   inferr 0.3.3.
5. **src/ / LinkingTo**: `xpl_gvar` and `xpl_nsignC` are now unused by the apps. If they are
   removed, update `NAMESPACE`, `R/RcppExports.R`, `src/RcppExports.cpp`,
   `tests/testthat/test-compiled-helpers.R` and `LinkingTo`/`Rcpp` in DESCRIPTION together.
   The compiled-helper tests still pass today.
6. Not fixed here (pre-existing, outside this job's findings): `logic_ttest.R` and the other
   analysis tabs call `updateNumericInput(value = mean(num_data))` where `num_data` is a
   data frame, so the mu/probability field is reset to `NA` (with a warning) after loading
   data; the user has to type the value. One line per tab.
7. Not fixed here (audit noted it as no demonstrated failure): `logic_select.R` uses
   `select(input$dplyr_selvar)` with an external vector; tidyselect warns that this is
   deprecated (works with dplyr 1.2.1). `select(all_of(input$dplyr_selvar))` would settle it.

## Follow-ups written out in full

* inferr #89 (Welch DF display): the app will show the unrounded DF automatically once inferr
  0.3.4 is installed; no app change is needed. Until then the printed Welch DF is the rounded
  value while the p-value and interval use the raw DF (documented above).
* inferr's `print_two_ttest()` still labels the folded-F pretest p as `P > F`, and
  `print_var_test()` still writes `ratio = sd(a) / (b)`; both are the package's own wording.
  If they are to change, they change in inferr, not in the app.
* The app's remaining `tibble::as_data_frame()` calls and `select()` external vector produce
  deprecation warnings only; they are listed above for a small follow-up.
