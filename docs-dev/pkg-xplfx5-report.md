# pkg-xplfx5: xplorerr 0.2.1 fix round 5

Worktree: `F:/R/Packages/_worktrees/xpl-fx3`, branch `task/xplorerr-fx3`.
Base: `ccb12da`. Package-source commit: `85e8b9c`.

Read both rx5 audits, `pkg-xplrx-common.md` and its referenced common brief.
All four requested findings are fixed. Two additional visualizer defects found
in the fresh pass are fixed too. The supplied audits remain untracked and
uncommitted. No push, GitHub/gh operation, branch switch, other-worktree change
or message to another person was made.

## Requested findings

All regression cases below use the real app logic through
`shiny::testServer()`. Select/radio values are strings, including
`"TRUE"`/`"FALSE"`; checkboxes are logical and numeric controls are numeric.
The tests are in
[`test-app-xplfx5-findings.R`](../tests/testthat/test-app-xplfx5-findings.R).

| Finding | Status | Evidence and resulting behavior |
| --- | --- | --- |
| X1, High | FIXED | `hist_1` derives its upper limit from `h()$bins`, its own drawn breaks. The other six base histogram outputs draw `binner()` and correctly retain their corresponding limit. All seven outputs are checked for Bins, Intervals, Algorithms None/Sturges/Scott/FD, both interval conventions and both counts/density: 168 output/option combinations. A trace of `hist.default` records each **output separately**, including cached outputs; breaks, counts, density and `ylim = c(0, 1.05 * max(actual bar heights))` must match base R. The reported Intervals/probability example now has Variables-tab maximum 0.07875 rather than 0.05815. ggplot/Plotly/Highcharter histogram implementations have no dependency on this `binner()`/`ymax()` pair. |
| X2, High | FIXED | Every logistic `glm()` receives an explicit formula. The submitted main model retains its raw training data in the formula environment, following the OLS N2 approach. Training validation selects the retained rows actually used by the model, rather than predicting from a model frame containing only `log(age)` or `factor(housing)`. All six validation tabs use the same data-selection helper. Lorenz now also offers a real `lorenz_use_test_data` checkbox and caches its plot/data choice at Submit. Eight cases cross the two requested formulas, previous/new models and training/test validation on `blorr::bank_marketing` (3,200 training and 1,321 held-out rows). Confusion/Hosmer-Lemeshow/gains objects and printed numbers, ROC/KS plotted layer values, and Lorenz layers/Gini caption match direct blorr calls on the same model and data. Editing the training set without Submit preserves the original fit; another Submit refits 1,600 rows. |
| X3, Medium | FIXED | Residual versus regressor obtains both its available variable names and its raw observations from the previous model's retained training data. The test fits a function-term model with two omitted rows, changes current training data to a 15-row subset and then `iris`, and verifies all 30 original plotted observations and residual values against `rvsr_plot_shiny()` directly. A regressor absent from the retained data validates clearly. A subsequent model Submit uses the new training rows. |
| R1, Medium | FIXED with validation for unsupported combinations | Direct checks of the supplied **olsrr 0.7.1** release show that `mpg ~ log(disp) + factor(am)` supports a single `vars = "log(disp)"` with fitted values FALSE, including multiple TRUE. Mixed `c("log(disp)", "factor(am)1")` with multiple TRUE, and the full-RHS auxiliary model, can fail with `object 'disp' not found`. The app preserves supported calculations and converts engine failures to Shiny validation: `Breusch-Pagan could not use these variance predictors. olsrr may not support this combination of function terms; try fitted values = TRUE and RHS = FALSE. Details: ...`. Tests compare the supported statistics and printed table directly with olsrr, check the unsupported message through the real output, and recover to a successful fitted-values calculation, for previous and new models. No replacement statistical implementation was introduced. |

The existing transformed-response behavior in logistic validation is retained:
training validation can use blorr's model-frame route; unsupported explicit
test validation displays its existing explanatory validation message.

## Fresh findings and tab pass

| New finding | Severity | Before on ccb12da | Fix / regression evidence |
| --- | --- | --- | --- |
| F1: histogram annotation controls read grouped-box input IDs | Low | `hist_5`, `hist_6` and `hist_final` use `bbox_*` instead of the histogram text/margin controls; the histogram annotation is ignored or an unrelated box annotation is shown | All three outputs now read `hist_*`. The X1 matrix additionally asserts the actual annotation text and X coordinate passed by every affected output to the drawing helper. |
| F2: zero custom bar widths error | Medium | The UI permits Number of Bars = 0, but both bar families pass `width = NULL` to `barplot()`, causing `cannot replicate NULL to a non-zero length` in their customization outputs | Zero custom widths now use width 1. A separate `testServer()` regression case traces the actual `barplot.default` counts and widths through both outputs; counts match `table()` and width is 1. |

The fresh scripts are retained in
[`pkg-xplfx5-probes`](pkg-xplfx5-probes), and the detailed value/render ledger is
[`pkg-xplfx5-coverage.csv`](pkg-xplfx5-coverage.csv). `RENDERED` rows are kept
separate from `OK` value comparisons.

| App / tabs re-driven | Inputs and reference | Result |
| --- | --- | --- |
| OLS: Regression; all five residual diagnostics; collinearity; all ten influence choices; all five model-fit choices; CPR, added-variable and residual-versus-regressor | Four function-term formulas on 32/24-row data; both new/previous-model paths. The round-4 all-tab harness was re-driven with new mixed formulas `mpg ~ log(disp) + factor(am)` and `log(mpg) ~ poly(wt, 2) + factor(cyl)`, plus factor-only and mixed plain/factor models. Coefficients, tables and plotted layer data compared with olsrr/base R; expected one-predictor applicability guards checked | 440 passed assertions |
| OLS: BP/F/Score options and three Bartlett interfaces | Fitted values FALSE, RHS strings TRUE/FALSE, previous/new model, two function-term variance predictors; BP multiple TRUE/FALSE and all four p-adjustments; Bartlett variables/group/formula | 43 passed assertions; F and Score work directly, while unsupported BP combinations validate |
| Logistic: Regression, fit statistics I/II, all three selection methods, all four diagnostic tabs, bivariate, single/multiple WoE, segmentation and two-way segmentation | Both requested function-term formulas on two disjoint bank-marketing subsets; new/previous paths where offered; selection detail control `"FALSE"`; coefficients, fitted values, fit/selection statistics and returned/printed tables compared directly with blorr | 80 OK value records; no new defect |
| Logistic: all six validation tabs | Full requested formula × previous/new × training/test matrix, stale-data edits and repeated Submit; 3,200/1,321 rows | Included in the 984 new regression assertions |
| Visualizer: all 26 live chart families, including all base/ggplot customization outputs and all 15 Plotly/Highcharter outputs | `mtcarz` and reversed data with negative mpg, real UI defaults/string controls plus simulated dynamic controls; base frequencies/observations, ggplot layers, widget observations/counts, Highcharter group medians/histogram totals/line values | Main pass: 160 OK value records and 252 RENDERED records. Focused widget follow-up: 12 further value and 12 render records. No remaining CRASH/WRONG/VALIDATE record in those successful passes |
| Shared data in OLS, logistic and visualizer: upload, sample data, Transform, Select, Filter, Screen, View; OLS/logistic Sample and Partition | CSV, XLS, XLSX, JSON, SAS, SPSS, Stata and RDS imports compared with their readers; mtcars/iris sample buttons; two data orders; retained column classes; numeric filter text `"20"`; no sample, 50%, 10 rows; no split and exact seeded 70% partitions | 82 OK records |

The OLS fresh-pass log is
[`pkg-xplfx5-ols-fresh.txt`](pkg-xplfx5-ols-fresh.txt).

The primary visualizer pass renders every live chart output, including
namespace-qualified widget renderers; commented-out outputs are excluded.
Exploratory harness mistakes were resolved before the final ledgers: missing
simulated controls/state, row names deliberately reset by Transform, partial
matching of an empty Plotly trace's `yaxis` as `y`, formula-environment
comparison, and whitespace at the end of a printed table. These were not app
findings. No wrong statistical result was found in the successful fresh pass.

OLS model selection is commented out in both server and UI and is not a live
tab. Navigation/help styling, arbitrary combinations of cosmetic settings,
browser-side interaction and downloads to user-selected destinations were not
exhausted. Previously documented backlog items outside this fix remain as
described in the supplied audits; no claim is made that every possible R
formula or malformed input is supported.

## Before/after tests

The same final test file was run against clean `git archive ccb12da` app logic
and against the fixed disposable copy. **All 12 cases fail or error on
ccb12da; all 12 pass after.** The before run has 153 failed assertions and
10 test errors (one case may have both), including the additional F1/F2
checks. Its 26 warnings include expected unequal-bin area warnings and
errors exposed by the old outputs. The fixed file has **984 passed
assertions, 0 failed, 0 errors, 18 warnings, 0 skipped**. Its 18 warnings are
base R's area warning when drawing count histograms with unequal bin widths.

The per-case comparison is
[`pkg-xplfx5-tests.csv`](pkg-xplfx5-tests.csv). These tests assert values or
specific validation, not snapshots or render success alone.

Final full-suite result from the clean committed-source archive:

```text
 failed error warning skipped passed
      0     0      42       0   2515
sum(r$failed) = 0
sum(r$error) = 0
```

All 168 cases ran. The full log and per-case results are
[`pkg-xplfx5-full-tests.txt`](pkg-xplfx5-full-tests.txt) and
[`pkg-xplfx5-full-suite.csv`](pkg-xplfx5-full-suite.csv).
Warnings are recorded separately from failures/errors and package-check
statuses. They include binary R-build-version notices, existing glm
separation, deliberately omitted plot rows, engine normality-test tie notices,
and the 18 unequal-bin count-histogram area warnings in the new matrix.
The printed reporter additionally lists two file-setup warnings, outside
`test_that()`, for descriptr/caret binaries built under R 4.6.2; these are not
included in the returned table's 42-warning sum (44 printed notices in total).

## Release-engine source check

`git archive HEAD` of `85e8b9c` was extracted into the disposable check source,
then built and checked with `R CMD check --as-cran --no-manual`.
Both this check and the full-suite run use **NOT_CRAN=true**, `LC_ALL=C` and
`LANG=C`. The complete check log is
[`pkg-xplfx5-check.txt`](pkg-xplfx5-check.txt).

Result: **0 ERROR, 0 WARNING, 1 NOTE**, exit status 0. The only NOTE is CRAN
incoming's maintainer-email change:

```text
Maintainer: 'Aravind Hebbali <aravindhebbali@rsquaredacademy.com>'
New maintainer: Aravind Hebbali <aravindhebbali@rsquaredacademy.com>
Old maintainer(s): Aravind Hebbali <hebbali.aravind@gmail.com>
```

The check's own test run finished with
`[ FAIL 0 | WARN 44 | SKIP 0 | PASS 2515 ]` (13 minutes). These 44 caught test
notices, including the two setup notices described above, are not package
WARNING statuses. Report/evidence additions under `docs-dev` are excluded by
`.Rbuildignore`; the package payload remains the checked `85e8b9c` source.

| Engine | Version / provenance |
| --- | --- |
| olsrr | 0.7.1 installed into the job's temporary library from `F:/R/Packages/_release/olsrr_0.7.1.tar.gz`; MD5 `c6a3db78918e67e5d3bdec09b83b99e1` |
| vistributions | 0.2.2 installed into the same library from `%TEMP%/vist-rel2/vistributions_0.2.2.tar.gz`; MD5 `893bd83ff2b7e25425f2862ba9ebf869` |
| blorr | 0.3.2, CRAN; reused read-only from the previous disposable audit library `%TEMP%/xplrx4cl/lib` |
| inferr / descriptr / rfm | CRAN 0.3.3 / 0.6.1 / 0.5.1, read-only dependency libraries |

R 4.6.1/ucrt on Windows 11; shiny 1.14.0, ggplot2 4.0.3,
plotly 4.12.1, highcharter 0.9.5 and testthat 3.3.2.
No package was installed into the user library. Tests/checks ran only in
disposable copies, never in the working source tree.

Representative commands, from this worktree:

```powershell
git archive --format=tar --output=.pkg-xplfx5-tmp/base.tar ccb12da
git archive --format=tar --output=.pkg-xplfx5-tmp/head.tar HEAD
tar -xf .pkg-xplfx5-tmp/head.tar -C .pkg-xplfx5-tmp/check/source
$env:LC_ALL='C'; $env:LANG='C'; $env:XPL_TIMEOUT='1800'
python .pkg-xplfx5-tmp/run.py 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' .pkg-xplfx5-tmp/tests.R before
$env:XPL_TEST_SOURCE=(Resolve-Path .pkg-xplfx5-tmp/check/source).Path
python .pkg-xplfx5-tmp/run.py 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' .pkg-xplfx5-tmp/tests.R full
python .pkg-xplfx5-tmp/run.py 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' .pkg-xplfx5-tmp/check.R
```

The supervisor invokes `bash ~/.claude/bin/heavy-slot.sh pkg-xplfx5 ...`,
sets a timeout on every R invocation and polls descendants once per second,
stopping them above 4 GiB. No memory/timeout guard fired. No large-scale
vistributions 0.2.1 plot was called. Probe and verification scripts are
preserved with the report; their `.pkg-xplfx5-tmp` paths describe the
recreatable disposable environment.
To recreate it, copy the preserved scripts into `.pkg-xplfx5-tmp`, install
`psutil` there with `python -m pip install --target .pkg-xplfx5-tmp/pydeps psutil`,
prepare the archive copies and run `install-release.R` before the test scripts.

Scratch cleanup was attempted after both R processes completed. A read-only
check resolved the absolute target inside this worktree and found no reparse
points. Automatic approval review nevertheless rejected both the guarded
`Remove-Item` command and a separate literal-absolute-path removal as
**blocked by policy**, before execution. No alternate deletion mechanism was
used. The remaining scratch directory is:

```text
F:\R\Packages\_worktrees\xpl-fx3\.pkg-xplfx5-tmp
```

It contains this job's disposable base/current/check copies, temporary package
library, supervision dependencies and probe logs. The durable results and
reproduction scripts are committed under `docs-dev`.

## Count by severity and verdict

Requested findings: **2 High and 2 Medium fixed**. Fresh findings:
**1 Medium and 1 Low fixed**. Outstanding findings introduced or uncovered
in this round's successful pass: **0 High / 0 Medium / 0 Low**.

Upstream limitations remain separate: olsrr's unsupported BP combinations now
validate in the app; blorr's default function-term prediction problem is
worked around with retained raw data. The pre-existing direct-inferr
constant-response ANOVA issue remains upstream and guarded by the app.

**Any wrong result left in the exercised app paths? No.** The separately
documented upstream engine limitations and cosmetic/out-of-domain backlog are
not claimed fixed by this round.
