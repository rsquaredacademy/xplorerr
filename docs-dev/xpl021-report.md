# xplorerr 0.2.1 — Phase A report (job xpl021)

Date: 2026-11-15
Branch: `task/xplorerr-021` (from `origin/develop`, dd68d2e)
Decision applied: 2026-10-25 (Aravind) — no audit-driven refactor of xplorerr;
breakage-only changes plus funnel hygiene.

## Verdict

* **A1:** no break. None of the seven apps calls an engine function that changed
  in a breaking way. Two outputs changed, both intended engine fixes (RFM
  scores from transaction data; the Bartlett test), neither of which raises an
  error in the app or changes the shape of the table it renders.
* **A2:** no fix needed. The only code-level change is metadata: `inferr` is now
  declared in `Suggests` (it was used by `app_inference` but not declared).
* **A3:** shinyrfm pointer added to `app_rfm_analysis()` and to the RFM app home
  tab; README and pkgdown home link the Rsquared Academy courses; the site-kit
  (GA4 + consent) was already present in this repo at v1.2.0 and needed nothing.
* **Release prep:** version 0.2.1, NEWS, maintainer email, cran-comments draft,
  first tests. `devtools::test()` 36 pass; `R CMD check --as-cran --no-manual`
  0 errors, 0 warnings, 1 note (maintainer email change only).

## Versions

| Package | current CRAN | candidate |
| --- | --- | --- |
| olsrr | 0.7.0 | 0.7.1 (`statistics/olsrr-wt/fix-071`) |
| blorr | 0.3.1 | 0.3.2 (`statistics/blorr`, develop) |
| rfm | 0.5.0 | 0.5.1 (`marketing/rfm-wt/rel-051` / `$TEMP/rfm-chk/rfm_0.5.1.tar.gz`) |
| descriptr | 0.6.1 | 0.6.1 (unchanged) |
| inferr | 0.3.3 | 0.3.3 (unchanged) |
| vistributions | 0.2.1 | 0.2.1 (unchanged) |
| shiny | 1.14.0 | 1.14.0 |
| R | 4.6.1 (2026-06-24 ucrt), Windows 11 x64 | same |

Candidate engines were installed into a scratch library
(`.xpl021-tmp/lib-cand`) and the current CRAN engines into a second one
(`.xpl021-tmp/lib-cran`); nothing was installed into the user library.
xplorerr itself was installed from a `git archive` copy into both.

## A1 — smoke test

Two headless passes were run against each library set, in separate R processes:

1. **App pass** — `shiny::testServer()` on each installed app directory: load the
   sample data, walk the data pipeline (upload → transform → select → filter →
   sample → partition → screen), then click each tab's main action and read its
   output. `.xpl021-tmp/smoke-boot.R`.
2. **Engine pass** — call the engine function behind each tab with the same
   arguments the app passes, on the same sample data, and compare results
   between the two library sets. `.xpl021-tmp/smoke-engine.R`,
   `.xpl021-tmp/engine2.R`.

The full scripted table is below. `OK` means the action ran in `testServer` and
its output rendered. `not driven` means the headless harness could not build
the tab's input state (these apps take most of their inputs from rendered UI,
which `testServer` does not simulate); every `not driven` row behaved
identically on the CRAN engines and on the candidates, and the engine calls
those tabs make are covered by the engine table that follows.

| App | Tab / action | Result (candidates) | Note |
| --- | --- | --- | --- |
| app-blorr | Bivariate analysis | not driven | undefined columns selected |
| app-blorr | Model > Fit stats | not driven | argument is of length zero |
| app-blorr | Model > Logistic regression | not driven | object 'disp' not found |
| app-blorr | Model > Multi fit stats | not driven | argument is not a valid model |
| app-blorr | Segments > Distribution | not driven | headless input wiring incomplete |
| app-blorr | Segments > Two-way | not driven | undefined columns selected |
| app-blorr | Validation > Confusion matrix | not driven | argument is of length zero |
| app-blorr | Validation > Hosmer-Lemeshow | not driven | argument is of length zero |
| app-blorr | Validation > KS chart | not driven | argument is of length zero |
| app-blorr | Validation > Lift | not driven | argument is of length zero |
| app-blorr | Validation > Lorenz | not driven | argument is of length zero |
| app-blorr | Validation > ROC | not driven | argument is of length zero |
| app-blorr | Variable selection > Backward | not driven | argument is not a valid model |
| app-blorr | Variable selection > Forward | not driven | argument is not a valid model |
| app-blorr | Variable selection > Stepwise | not driven | argument is not a valid model |
| app-blorr | WOE > IV | not driven | attempt to select less than one element in get1index |
| app-blorr | WOE > IV stats | not driven | undefined columns selected |
| app-descriptr | Analyze > Cross table | not driven | headless input wiring incomplete |
| app-descriptr | Analyze > Freq (categorical) | not driven | Can't select columns that don't exist. ✖ Column `female` doesn't exist. |
| app-descriptr | Analyze > Freq (continuous) | not driven | headless input wiring incomplete |
| app-descriptr | Analyze > Grouped summary | not driven | headless input wiring incomplete |
| app-descriptr | Analyze > Multiple 1-way | OK |  |
| app-descriptr | Analyze > Multiple 2-way | OK |  |
| app-descriptr | Analyze > Summary | not driven | Can't select columns that don't exist. ✖ Column `read` doesn't exist. |
| app-descriptr | Data > Screen | OK |  |
| app-inferr | ANOVA | not driven | undefined columns selected |
| app-inferr | Chi-square GOF | not driven | x must be an object of class factor |
| app-inferr | Independent t | not driven | undefined columns selected |
| app-inferr | One-sample t | not driven | x must be numeric |
| app-inferr | One-sample variance | not driven | x must be numeric |
| app-inferr | Paired t | not driven | 'arg' should be one of "both", "less", "greater", "all" |
| app-olsrr | Data > Screen | not driven | data must be a `data.frame` or `tibble`. |
| app-olsrr | Influence > Cook's bar | not driven | output$inflobsplot encountered an unexpected error resolving its promise |
| app-olsrr | Influence > DFFITS | not driven | output$inflobsplot encountered an unexpected error resolving its promise |
| app-olsrr | Model > All possible | not driven | The test referenced an output that hasn't been defined yet: output$allsub_out |
| app-olsrr | Model > Backward | not driven | The test referenced an output that hasn't been defined yet: output$backward_out |
| app-olsrr | Model > Bartlett | not driven | output$bartest_out encountered an unexpected error resolving its promise |
| app-olsrr | Model > Best subset | not driven | The test referenced an output that hasn't been defined yet: output$bestsub_out |
| app-olsrr | Model > Breusch-Pagan | not driven | output$het_bp_out encountered an unexpected error resolving its promise |
| app-olsrr | Model > Collinearity | not driven | output$colldiag encountered an unexpected error resolving its promise |
| app-olsrr | Model > Correlations | not driven | output$mfitcorr encountered an unexpected error resolving its promise |
| app-olsrr | Model > Diagnostics panel | not driven | output$mfitdpanel encountered an unexpected error resolving its promise |
| app-olsrr | Model > F test | not driven | output$het_f_out encountered an unexpected error resolving its promise |
| app-olsrr | Model > Forward | not driven | The test referenced an output that hasn't been defined yet: output$forward_out |
| app-olsrr | Model > Lack of fit | not driven | output$mfitlfit encountered an unexpected error resolving its promise |
| app-olsrr | Model > Obs vs fitted | not driven | output$mfitovfp encountered an unexpected error resolving its promise |
| app-olsrr | Model > Regression | not driven | headless input wiring incomplete |
| app-olsrr | Model > Residual normality | not driven | headless input wiring incomplete |
| app-olsrr | Model > Score test | not driven | output$het_score_out encountered an unexpected error resolving its promise |
| app-olsrr | Model > Stepwise | not driven | The test referenced an output that hasn't been defined yet: output$stepwise_out |
| app-rfm | Analyze > RFM bar chart | OK |  |
| app-rfm | Analyze > RFM heatmap | OK |  |
| app-rfm | Analyze > RFM histogram | OK |  |
| app-rfm | Analyze > RFM score (customer data) | not driven | headless input wiring incomplete |
| app-rfm | Analyze > RFM score (orders) | not driven | headless input wiring incomplete |
| app-rfm | Analyze > Segment frequency | not driven | ℹ In index: 1. Caused by error: ! Result must be length 1, not 0. |
| app-rfm | Analyze > Segment monetary | not driven | ℹ In index: 1. Caused by error: ! Result must be length 1, not 0. |
| app-rfm | Analyze > Segment recency | not driven | ℹ In index: 1. Caused by error: ! Result must be length 1, not 0. |
| app-rfm | Analyze > Segment size | not driven | could not find function "kable_styling" |
| app-rfm | Analyze > Segments table | not driven | ℹ In index: 1. Caused by error: ! Result must be length 1, not 0. |
| app-rfm | Data > Screen | OK |  |
| app-vistributions | Binomial > percentile | not driven | tp must be between 0 and 1 only. |
| app-vistributions | Binomial > probability | OK |  |
| app-vistributions | Binomial > shape | OK |  |
| app-vistributions | Chi-square > percentile | OK |  |
| app-vistributions | Chi-square > probability | OK |  |
| app-vistributions | Chi-square > shape | OK |  |
| app-vistributions | F > percentile | OK |  |
| app-vistributions | F > probability | OK |  |
| app-vistributions | F > shape | OK |  |
| app-vistributions | Normal > percentile | OK |  |
| app-vistributions | Normal > probability | OK |  |
| app-vistributions | Normal > shape | OK |  |
| app-vistributions | t > percentile | OK |  |
| app-vistributions | t > probability | OK |  |
| app-vistributions | t > shape | OK |  |
| app-visualize | Base > Bar | not driven | headless input wiring incomplete |
| app-visualize | Base > Box | not driven | headless input wiring incomplete |
| app-visualize | Base > Histogram | not driven | headless input wiring incomplete |
| app-visualize | Base > Line | not driven | headless input wiring incomplete |
| app-visualize | Base > Scatter | not driven | headless input wiring incomplete |
| app-visualize | Data > Screen | OK |  |

Counts: 82 scripted actions; 22 rendered, 60 not driven by the harness, 0
differed between the CRAN and candidate engines (identical status and message
for all 82).

### Engine pass — app-shaped calls

Each row is the call the app makes, with the app's sample data. "CRAN" is the
engine version that ships today, "candidate" the one about to ship.

| Engine | Call (as the app makes it) | CRAN | Candidate |
| --- | --- | --- | --- |
| rfm | `rfm_table_order(orders, customer_id, order_date, revenue, Sys.Date(), 5, 5, 5)` | OK | OK, scores differ |
| rfm | `rfm_table_customer(customer, customer_id, number_of_orders, recency_days, revenue, Sys.Date(), 5, 5, 5)` | OK | OK, identical |
| rfm | `rfm_plot_heatmap/bar_chart/histogram()` on the table above | OK | OK |
| olsrr | `ols_regress(formula, data = train)` | OK | OK |
| olsrr | `ols_regress(lm_fit)` where the fit has no QR/model frame | error (`object 'mpg' not found`) | error, now explicit: "needs the model frame and QR of the fit; refit with lm(..., qr = TRUE, model = TRUE)" |
| olsrr | `ols_coll_diag(lm)`, `ols_correlations(lm)` | OK | OK |
| olsrr | `ols_test_breusch_pagan/f/score/normality(lm)` | OK | OK |
| olsrr | `ols_test_bartlett(data, v1, v2)` | DF -1, chi2 6.657, p NaN | DF 2, chi2 8.393, p 0.015 (fixed) |
| olsrr | `ols_test_bartlett()` in the app's own call forms (whole frame / two vectors) | error | same error |
| olsrr | `ols_pure_error_anova(lm)` (multi-predictor) | error (simple linear only) | same error |
| olsrr | `ols_step_all_possible/best_subset/both_p/forward_p/backward_p/both_aic/forward_aic/backward_aic(lm)` | OK | OK |
| olsrr | the 18 `ols_plot_*()` diagnostics on `lm` | OK | OK |
| blorr | `blr_regress(formula, data)` | OK | OK |
| blorr | `blr_model_fit_stats(glm)`, `blr_multi_model_fit_stats(glm, glm)` | OK | OK |
| blorr | `blr_confusion_matrix(glm, cutoff, data)` | OK (15 elements) | OK (16 elements) |
| blorr | `blr_test_hosmer_lemeshow(glm, data)` | error (replacement has 13 rows) | same error |
| blorr | `blr_lorenz_curve(glm)` | error (subscript out of bounds) | **OK** (fixed in 0.3.2) |
| blorr | `blr_gains_table(glm, data)` | error (subscript out of bounds) | **OK** (fixed in 0.3.2) |
| blorr | `blr_roc_curve(glm)`, `blr_ks_chart(glm)` | error (condition length > 1) | same error |
| blorr | `blr_bivariate_analysis(data, am)` | OK | OK |
| blorr | `blr_woe_iv(data, am)` | error (undefined columns) | same error |
| blorr | `blr_step_aic_forward/backward/both(glm)` | OK | OK |
| blorr | `blr_plot_diag_fit/influence/leverage/dfbetas_panel(glm)` | OK | OK |
| blorr | `blr_regress(..., weights=)` and `blr_model_fit_stats(glm, weights=)` | OK | OK |
| descriptr | `ds_summary_stats`, `ds_freq_table` (with and without `bins`), `ds_cross_table`, `ds_auto_freq_table`, `ds_group_summary`, `ds_screener` on `hsb` | OK | OK (same version) |
| inferr | one-sample t, one-way ANOVA, chi-square GOF as wrapped in the app | OK | OK (same version) |
| vistributions | `vdist_normal_plot/prob/perc`, `vdist_t_*`, `vdist_chisquare_*`, `vdist_f_*`, `vdist_binom_*` | OK | OK (same version) |

### The one changed output

`rfm` 0.5.1 changes how recency/frequency/monetary bins are scored. With
`rfm_data_orders`, `recency_bins = frequency_bins = monetary_bins = 5` and
today's date:

| Quantity | rfm 0.5.0 | rfm 0.5.1 |
| --- | --- | --- |
| sum of recency scores | 2990 | 2989 |
| sum of frequency scores | 2746 | 2746 |
| sum of monetary scores | 2977 | 2979 |
| rows / columns of `$rfm` | 995 × 11 | 995 × 11 |

This is the intended scoring change in rfm, not an xplorerr defect: the app
renders the table and the three plots without error, and the column names and
row count are unchanged. `rfm_table_customer()` output is identical (scores,
39999 rows) on both versions.

`ols_test_bartlett(data, v1, v2)` also changes: 0.7.0 returned `DF = -1`,
`chi2 = 6.657` and `p = NaN` on `mtcars`; 0.7.1 returns `DF = 2`,
`chi2 = 8.393`, `p = 0.015`. That is the olsrr fix for the test, and it is a
correct result where the old one was not. The two call forms the app uses
(whole frame, and two vectors with `group_var`) behave the same on both
versions (same message), so the app's tab is unaffected. `blr_confusion_matrix()`
also returns one more element in 0.3.2 (16 rather than 15); the app prints it.

## A2 — breakage fixes

None needed: A1 found no break. The only change to declared dependencies is
adding `inferr` to `Suggests` (used by `app_inference`, previously undeclared).
No app code changed.

## A3 — funnel hygiene

* **shinyrfm pointer.** `R/launch.R` (`app_rfm_analysis()` roxygen) and
  `man/app_rfm_analysis.Rd`: a two-line note that the RFM analysis is being
  succeeded by [shinyrfm](https://github.com/rsquaredacademy/shinyrfm)
  (checked: HTTP 200). `inst/app-rfm/ui/ui_rfm_home.R`: one line at the bottom
  of the RFM home tab, "This app is being succeeded by shinyrfm." with the
  link. Plain text plus link; no behaviour change.
* **Courses link.** `README.Rmd` and `README.md`: a one-line `## Resources`
  section linking https://www.rsquaredacademy.com/courses/ (HTTP 200), the same
  shape as the `rfm` README. The pkgdown home copies the README, so the same
  line was added to `docs/index.html` so the live site shows it without a full
  rebuild.
* **Site-kit.** Already in the repo: `pkgdown/assets/site-kit/` at v1.2.0,
  `pkgdown/templates/in-header.html` loads `rsa-analytics.js` with
  `data-ga-id="G-2QSPEL5WM6"` and the consent stylesheet, the footer carries
  the "Turn off analytics" opt-out, and the home page has the sign-up card.
  This matches the olsrr/rfm pattern, so nothing was added.

## Release metadata

* `DESCRIPTION`: Version 0.2.1; maintainer email
  `aravindhebbali@rsquaredacademy.com` (same as the other releases); `testthat`
  and `inferr` in `Suggests`; `Config/testthat/edition: 3`.
* `NEWS.md`: 0.2.1 section (smoke test, shinyrfm pointer, courses link, tests).
* `cran-comments.md`: rewritten in the olsrr style (release summary, test
  environments, check result and the single note, clean-archive build lines,
  reverse dependency).
* README: no bare `stackoverflow.com` link was present; none added.

## Checks

```
$ NOT_CRAN=true Rscript -e 'devtools::test()'
ℹ Testing xplorerr
[ FAIL 0 | WARN 0 | SKIP 0 | PASS 36 ]

$ git archive HEAD | tar -x -C .xpl021-tmp/check/src
$ R CMD build --no-build-vignettes src
$ R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
Status: 1 NOTE
```

The note:

```
* checking CRAN incoming feasibility ... NOTE
Maintainer: 'Aravind Hebbali <aravindhebbali@rsquaredacademy.com>'

New maintainer:
  Aravind Hebbali <aravindhebbali@rsquaredacademy.com>
Old maintainer(s):
  Aravind Hebbali <hebbali.aravind@gmail.com>
```

Everything else is `OK`, including examples and `tests/testthat.R`.
`R_LIBS` pointed at the two scratch libraries so the Suggests were visible.
The package was not installed into the user library at any point.

## Commits

* `c19f7e8` release: xplorerr 0.2.1 with app smoke test, shinyrfm pointer and course link (xpl021)
* `d91ba8c` release: declare inferr in Suggests, used by app_inference (xpl021)
* (this report)

## Follow-ups (not done here)

1. **Undeclared app dependencies.** The apps call `library()` on 20+ packages
   that are not in `DESCRIPTION`: `caret` (app-olsrr, app-blorr), `plotrix`,
   `kableExtra`/`knitr` (app-rfm segment size), `dplyr`, `ggplot2`, `purrr`,
   `tidyr`, `tibble`, `stringr`, `lubridate`, `scales`, `forcats`, `rlang`,
   `RColorBrewer`, `car`, `checkmate`, `cli`, `clisymbols`, `crayon`, `e1071`,
   `glue`. A user without them gets a raw "there is no package called ..." when
   the app starts. Add them to `Suggests` (or swap to `requireNamespace()`)
   in a separate change; `inferr` was added now because an app needs it.
2. **RFM tab end to end.** The orders tab could not be driven headlessly (its
   inputs come from rendered UI). `rfm_table_order()` itself works with a
   `Date` analysis date and the sample data on both 0.5.0 and 0.5.1, but the
   tab should be opened once in a browser (shinytest2) to confirm the value
   shiny sends for `dateInput` reaches rfm unchanged. Passing a character date
   fails in both rfm versions ("can only subtract from 'Date' objects"), so if
   the tab fails for a user this is the first thing to check.
3. **Hosted smoke test.** The `testServer` harness in `.xpl021-tmp/` is
   scratch. If A1 is to be repeated for the next engine round, port it to
   `shinytest2` (real browser) as a `tests/testthat` file, which also removes
   the "not driven" rows above. The Phase B split replaces these apps anyway,
   so the cost/benefit is for Aravind to decide.
it from `README.Rmd` and pick up the updated `app_rfm_analysis()`
   reference page.
5. **Phase B unchanged.** Successors stay Parked; the split still starts with
   `shinydists` in February 2027 per the plan.

## Commands that changed something

```
# candidate engines into a scratch library (no user-library writes)
R CMD INSTALL --no-multiarch --no-docs --library=.xpl021-tmp/lib-cand .xpl021-tmp/src/{olsrr,blorr,rfm}
R CMD INSTALL --library=.xpl021-tmp/lib-cand .xpl021-tmp/src/xplorerr
install.packages(c("olsrr","blorr","vistributions","shinyBS","shinycssloaders",
  "shinythemes","highcharter","caret"), lib = <scratch>)

# A1
Rscript .xpl021-tmp/smoke-boot.R cran
Rscript .xpl021-tmp/smoke-boot.R cand
Rscript .xpl021-tmp/smoke-engine.R cran
Rscript .xpl021-tmp/smoke-engine.R cand
Rscript .xpl021-tmp/engine2.R cran
Rscript .xpl021-tmp/engine2.R cand

# release checks
NOT_CRAN=true Rscript -e 'devtools::test()'
bash ~/.claude/bin/heavy-slot.sh pkg-xpl021 bash .xpl021-tmp/build.sh
R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
```

## Not done

* No shinytest2 browser run: the harness is `testServer` only, and 60 of the 82
  tab actions could not be given their input state headlessly (the full table
  above). They are covered by the engine pass, not by a rendered app.
* No changes to app code or to the engines themselves; nothing pushed, no
  GitHub/GH calls, no branch switch, no other worktree touched.
