# pkg-xplfx4: xplorerr 0.2.1 fix round 4

Worktree `F:/R/Packages/_worktrees/xpl-fx3`, branch `task/xplorerr-fx3`.
Base: `8e13d8b`. Package source checked: `21656fa` (subsequent report/evidence
changes are excluded from the package by `.Rbuildignore`). No branch switch,
push, GitHub/gh operation, other-worktree modification or message to another
person was made. Both supplied re-audits, the original reproduction helper,
`pkg-xplrx-common.md` and its referenced common brief/memory guard were read.
The three supplied audit files remain untracked and uncommitted.

All requested High/Medium app findings are FIXED, except N6, which is NOT A
BUG under the explicitly required local-session design. All four named Lows
N7-N10 are FIXED. Formula evaluation remains intentional and is documented in
both README sources with the requested sentence.

## Finding results

Tests below are in
[`test-app-xplfx4-findings.R`](../tests/testthat/test-app-xplfx4-findings.R).
The quoted prefixes identify the tests. All use `shiny::testServer()` and the
real logic files. Select/radio values are strings; checkboxes are logical;
numeric controls are numeric and date controls use Shiny's `Date` values.

| Finding | Status | Test prefix / value asserted | Before on 8e13d8b | After |
| --- | --- | --- | --- | --- |
| Opus N1 / H7, High | FIXED | `N1 H7`: trace `hist.default` reached through `output$hist_2`; compare drawn counts, density and `ylim` with base `hist()` for both `"TRUE"`/`"FALSE"` interval and probability controls | Right-closed counts 11,10,0 drawn against maximum 10.5; density clipped at 0.5 | Maximum 11.55 for counts, 0.55 for density; both interval conventions agree with the actual bars |
| Opus N2, High | FIXED | Both `N2` tests: printed regression, coefficients, R-squared, plotted layer data and sibling statistics; four function-term formulas, 32/24-row datasets, both checkbox paths in every live model tab | Function-term regression reports that the fitting data cannot be found | `log(mpg) ~ wt`, `mpg ~ poly(disp, 2)`, `mpg ~ factor(cyl)` and `mpg ~ wt + factor(cyl)` match `lm()`/olsrr; 440 assertions in the tab matrix |
| Opus N3, High | FIXED | Both `N3` tests: real minimum-control HTML, actual box median and line values; vertical and horizontal zoom | Minimum 0, median 3 instead of 1.5; negative line values removed | Default minimum -5; median 1.5; all six line Y values retained. `coord_cartesian`/`coord_flip` zoom without changing box statistics |
| Gemini F1 / numeric part of Opus N4, High | FIXED | `F1 N4` in both apps: exact notification and unchanged data, followed by successful numeric filtering | Non-numeric text falls through to string comparison; blank input can drop the NA row | `"abc"`, `""`, `"Inf"` show `Please enter a numeric value.` and retain all original rows, including NA |
| Gemini F2 / date part of Opus N4, Medium | FIXED | `F2 N4` in both apps: malformed Date/POSIXct messages, unchanged rows, successful subsequent filter; timestamp and fractional-second comparisons in the column's time zone | Invalid dates destroy the session; non-ISO dates can become year 0001; POSIXct uses a different time zone | Strict ISO parsing with error handling; invalid values preserve data; New York timestamps filtered at local 00:30 select IDs 2,3, independently of the OS zone |
| Gemini F3 / E1 NA-group bypass, High | FIXED in app | `F3 E1`: displayed constant-response and one-observed-group messages | NA-group removal leaves a constant response but ANOVA prints NaN; a remaining single group exposes contrasts error | Complete pairs are selected first; both undefined cases validate before inferr is called |
| Gemini F4 / M4 gap, Medium | FIXED | `F4`: both Transaction Data and Customer II; NA, character and POSIXct date columns; score/output validation and successful recovery with revenue totals equal to the input | NA dates cause quantile errors/dead sessions; unsupported timestamp types can also yield wrong recencies | Date columns must contain finite `Date` values; invalid data cannot reach scoring; a valid resubmit restores the correct result |
| Gemini F5 / M2 gap, Medium | FIXED | `F5 M2`: min/max reactives, real numeric-control value and drawn line Y values | Line Chart II range is NA and the axes output fails | Bounds 1..4 on 1,NA,3,4; axes output renders and retains the correct data |
| Gemini F6 / M6 gap, Medium | FIXED | `F6 M6`: exact rendered validation | NA response removal leaves one group and exposes contrasts error | Complete pairs are selected before counting observed groups; one-group message shown |
| Gemini F7, Medium | FIXED | `F7`: custom-label output with unused level; box count and actual medians | Two labels for three boxes causes an axis-label-length error | Two observed boxes; medians 1.5,3.5; custom-label output renders |
| Gemini F8, Medium | FIXED | `F8`: real Plotly output for zero/one/invalid pairs and constant X; successful recovered fit | `lm.fit` error with zero complete pairs; invalid fit with insufficient information | Validation requires two finite pairs with distinct X; recovered fitted trace equals `lm()` (7/3,13/3,19/3 in the recovery example) |
| Opus N5, Medium | FIXED | `N5`: score and all plot caches cleared; exact plot validation; segmentation invalidation; recovery | Invalid 10-row resubmit leaves the old 30-customer plots visible | Score/heatmap/bar/histogram caches become NULL, plots validate, segments invalidate too; valid resubmit produces 10 customers and the correct revenue total |
| Opus N6, Medium | NOT A BUG | `N6 NOT A BUG`: a harmless formula expression updates a flag in the child R session and produces the expected coefficients | R formula expressions execute in the local R session | Same intentional behavior. README: “Formula boxes accept R formulas, which are evaluated in your R session.” No formula restrictions added |
| Opus N7, Low | FIXED | `N7`: actual grouped-line linewidths with `gline2_size = "Species"` | One linewidth, selection ignored | Three linewidths: 0.5,1.25,2 |
| Opus N8, Low | FIXED | `N8`: crafted multi-value operator, unchanged data, then correct ordinary filter | Session-ending length error | Length/allowlist check returns safely; next real filter selects the correct rows |
| Opus N9, Low | FIXED | Both `N9` tests: exact single validation string for empty Group Summary and RFM ID | Five unrelated lines / two lines | Sequential validation stops after the relevant message |
| Opus N10, Low | FIXED | `N10`: both line tabs' actual maximum controls | All-NA series produces -Inf/NA and warnings | Explicit non-missing-Y validation; no infinite control value |

The app guard fixes E1's user-visible failure; the separately identified
`inferr` 0.3.3 engine bug itself was not changed. Calling that engine directly
on a constant response still produces undefined ANOVA values.

## Implementation and input sweep

Every OLS `lm(input$...)` call now constructs an R formula explicitly. The
submitted main fit also retains its training data in the formula's environment,
so diagnostic calls can recover the original data after a later training-data
edit. A new Submit still refits using the current data.

An AST scan of all seven apps found **88 boolean select/radio definitions**.
After the histogram correction, **261 additional references** were explicitly
converted with `as.logical()`. A second scan found **0 unconverted references**.
The other `isTRUE()` sites were reviewed: exit handlers test a page-name
comparison, the quantile filter tests an internal logical acknowledgement,
and logistic validation receives a checkbox. They do not have the histogram's
string-input defect. Existing explicit conversions in inference/distribution
apps were retained. Disabled OLS selection code was updated consistently; it
is still disabled in the UI/server.

The two filter implementations now validate typed values before comparing
them, catch validation in the submit observer, notify the user and assign the
filtered data only after successful validation. POSIXct parsing uses the
column's `tzone`. The five-operator allowlist remains in place.

RFM scoring clears shared state before computation, catches validation without
ending the session and derives all three plots from the current accepted
score. Segments also depend on that score after their first Create request.

## Fresh pass and additional issues

The fresh pass re-drove every live analysis/chart tab of all five touched apps,
their shared data flow, and their file-import formats. It used sample data and
a second dataset: reversed mtcarz with negative mpg for descriptive/visual
charts; hsb and a mtcars-derived inference dataset; 32 and 24 mtcars rows for
OLS; and separate customer/order subsets for RFM.

| Additional case | Status and evidence | Regression test |
| --- | --- | --- |
| Added-variable diagnostic on a one-predictor model | FIXED validation: the engine requires at least two predictors; app now shows a Shiny validation message | `Fresh FV1` |
| Lack-of-fit diagnostic on multiple predictors | FIXED validation: this engine procedure is limited to simple linear regression | `Fresh FV2` |
| Highcharter scatter with insufficient pairs, including Fit Line off | FIXED: it previously fitted unconditionally; it now draws one valid point without fitting, validates empty data and validates insufficient fit pairs, including Inf | `Fresh FV3` |
| Cached transformed OLS model after training data changes without Submit | FIXED: the intermediate as.formula-only implementation lost the original data; a retained data snapshot preserves the 32-row result until Submit, then refits 24 rows | `Fresh FV4` |
| RFM POSIXct date column | FIXED as part of F4: direct engine probe produced incompatible Date/POSIXt arithmetic and wrong recencies; the app now requires Date columns | `F4` unsupported-date cases |
| Line subtitle / grouped-line title-colour wiring | FIXED: subtitle reaches ggtitle; mistyped `gline22_title_col` now reads `gline2_title_col` | `Fresh FL1` |

The complete 1,093-record tab/option ledger (781 value/validation checks and
312 additional rendering records) is
[`pkg-xplfx4-coverage.csv`](pkg-xplfx4-coverage.csv). `RENDERED` is explicitly
separate from `OK`: those rows record output rendering, with numeric checks
recorded alongside them. Rendering alone is not treated as value equality.

| App | Fresh tabs/options checked | Evidence |
| --- | --- | --- |
| OLS | Regression; five residual diagnostics; BP/F/Score; collinearity; ten influence choices; five model-fit choices; CPR/added-variable/residual-vs-regressor; both new/previous-model paths | Four formulas x two datasets; sibling statistics/layer data, actual outputs and expected applicability messages; 440 assertions |
| Inference | One/independent/paired t; one/two variance; one/two proportion data/group/calculators; binomial data/calculator; ANOVA; Levene; chi-square goodness/association; Cochran; runs; McNemar data/calculator | 114 value comparisons, 12 additional rendering records; alternatives and boolean controls use browser types |
| Descriptive | Summary, qualitative/quantitative frequency, cross table, automatic frequency/cross tables, group summary and their plots | 14 value comparisons and 6 plot rendering records across both datasets |
| RFM | All three scoring paths, heatmap, bar chart, all three histogram metrics, segments, segment-size and three median plots | 18 value comparisons and 22 rendering records; invalid/repeated submissions additionally covered by finding tests |
| Visualizer | All nine base chart families, nine ggplot families and all Plotly/Highcharter chart families; customization outputs | 126 live chart outputs per dataset (252 render records); 78 family/statistic/control checks plus 30 comparisons parsed from actual interactive widget output |
| Shared data | Transform, Select, Filter where offered, Screen, View; OLS no-sample/fraction/n and no-split/split | 48 value comparisons and 20 rendering records |
| File imports | CSV, XLS, XLSX, JSON, SAS, SPSS, Stata and RDS where offered | 39 real file-metadata/Submit probes; imported values equal their fixtures |

OLS model selection is commented out in both server/UI and is not a live tab.
Home/help text, navigation styling and arbitrary combinations of appearance
settings were not counted as statistical value comparisons. User-selected
output file destinations and interactive browser downloads were not exercised.
Exploratory harness failures (missing simulated dynamic inputs, wrong fixture
variable names or missing test-library attachments) were corrected and are not
included in the successful ledger.

All named N7-N10 Lows are fixed. One unranked Gemini observation remains:
explicitly converting malformed character text to POSIXct in the OLS/visualizer
Transform step can still expose R's ordinary parse error in an output. It does
not end the session; it is separate from the fixed typed-filter failures.
No claim is made that every possible input or cosmetic setting is exhausted.

## Tests, source check and release engines

The final 29 finding/fresh tests were also run against a clean `git archive
8e13d8b` app copy. **28/28 regression cases fail or error on the old app; N6
passes on both versions**, as required for its intentional behavior. The old
run reports 50 failed assertions and 17 test errors; multiple conditions may
occur in one case. The before/after test-case table is
[`pkg-xplfx4-tests.csv`](pkg-xplfx4-tests.csv).

Final full-suite result from the clean committed-source copy, with
`NOT_CRAN=true` and a namespace-aware test environment:

```text
 failed error warning skipped passed
      0     0      24       0   1531
sum(r$failed) = 0
sum(r$error) = 0
```

The round-4 file alone has **29 cases, 582 passed assertions, 0 failed,
0 errors** (15 recorded warnings). The other tests contribute 949 passed
assertions. The full suite therefore verifies the new guards alongside all
existing regression tests.

Full-suite warnings are recorded separately from failures/errors and from
`R CMD check` statuses. They include installed-binary R-build-version notices,
the existing glm separation notices, deliberately missing plot rows and
engine warnings for factor-model diagnostics. None is concealed by counting
only failed assertions.

The clean source build and `R CMD check --as-cran --no-manual` use `LC_ALL=C`,
`LANG=C` and `NOT_CRAN=false` for the CRAN check. Result: **0 ERROR, 0 WARNING,
1 NOTE**. The complete check log is
[`pkg-xplfx4-check.txt`](pkg-xplfx4-check.txt). Its test run was
`FAIL 0 | WARN 4 | SKIP 36 | PASS 145`; these four caught test warnings are not
`R CMD check` WARNING statuses. The only NOTE is CRAN incoming's maintainer-email change:

```text
Maintainer: 'Aravind Hebbali <aravindhebbali@rsquaredacademy.com>'
New maintainer: Aravind Hebbali <aravindhebbali@rsquaredacademy.com>
Old maintainer(s): Aravind Hebbali <hebbali.aravind@gmail.com>
```

| Engine | Version / source |
| --- | --- |
| vistributions | 0.2.2, installed from `%TEMP%/vist-rel2/vistributions_0.2.2.tar.gz`; MD5 `893bd83ff2b7e25425f2862ba9ebf869` |
| olsrr | 0.7.1, installed from `F:/R/Packages/_release/olsrr_0.7.1.tar.gz`; MD5 `c6a3db78918e67e5d3bdec09b83b99e1` |
| blorr | 0.3.2, CRAN source installation reused read-only from the disposable re-audit library |
| inferr | 0.3.3, CRAN |
| descriptr | 0.6.1, CRAN |
| rfm | 0.5.1, CRAN |

R 4.6.1/ucrt, Windows 11, shiny 1.14.0, ggplot2 4.0.3, plotly 4.12.1,
highcharter 0.9.5 and testthat 3.3.2. xplorerr and the two supplied release
engines were installed into `.pkg-xplfx4-tmp/lib`; dependency libraries were
read-only. All tests/checks ran in disposable copies. No test ran in the
working source tree.

## Commands

All scratch work used `.pkg-xplfx4-tmp/`. A Python supervisor ran each R command
through the heavy-slot wrapper with job ID `pkg-xplfx4`, a timeout, and a
one-second descendant-process memory check that kills the command above 4 GiB.
No memory or timeout limit was reached. No large-scale vistributions 0.2.1
plot was invoked. Representative exact commands, from this worktree:

```powershell
git status --short
git branch --show-current
git rev-parse HEAD
git archive --format=tar --output=.pkg-xplfx4-tmp/base.tar 8e13d8b
tar -xf .pkg-xplfx4-tmp/base.tar -C .pkg-xplfx4-tmp/base

# setup.R installs the two release tarballs into the disposable lib.
python .pkg-xplfx4-tmp/run.py setup 900 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' --vanilla setup.R

# The committed tests are copied into base/tests/testthat for the old-app run;
# XPL_APP_DIR_* points each app lookup to that disposable source copy.
python .pkg-xplfx4-tmp/run.py baseline-final2 900 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' --vanilla tests.R base xplfx4

git archive --format=tar --output=.pkg-xplfx4-tmp/release-head.tar HEAD
tar -xf .pkg-xplfx4-tmp/release-head.tar -C .pkg-xplfx4-tmp/release-head
python .pkg-xplfx4-tmp/run.py build-release 600 'C:/Program Files/R/R-4.6.1/bin/R.exe' CMD build release-head
python .pkg-xplfx4-tmp/run.py install-release 600 'C:/Program Files/R/R-4.6.1/bin/R.exe' CMD INSTALL --library=lib xplorerr_0.2.1.tar.gz
python .pkg-xplfx4-tmp/run.py check-release 2400 'C:/Program Files/R/R-4.6.1/bin/R.exe' CMD check --as-cran --no-manual --output=check-release xplorerr_0.2.1.tar.gz
python .pkg-xplfx4-tmp/run.py suite-final 1800 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' --vanilla tests.R release-head

# The supervisor invokes each command as:
# bash C:/Users/DELL/.claude/bin/heavy-slot.sh pkg-xplfx4 <R executable> <arguments>
# Working directory: .pkg-xplfx4-tmp
# R_LIBS: its lib, then the read-only CRAN re-audit dependency library

rg -n 'isTRUE\(|isFALSE\(' inst
rg -n 'lm\(input\$' inst/app-olsrr/logic
git diff --check
```

The full-suite R expression was:

```r
library(xplorerr)
Sys.setenv(NOT_CRAN = "true")
result <- testthat::test_dir("release-head/tests/testthat", reporter = "summary",
  env = new.env(parent = asNamespace("xplorerr")),
  stop_on_failure = FALSE, stop_on_warning = FALSE)
r <- as.data.frame(result)
colSums(r[c("failed", "error", "warning", "skipped", "passed")])
stopifnot(sum(r$failed) == 0, sum(r$error) == 0)
```

Fresh probe commands used the same supervised Rscript invocation with
`fresh-visualizer.R`, `interactive-values.R`, `fresh-inferr.R`,
`fresh-descriptr-rfm.R`, `fresh-data.R` and `fresh-upload.R`. Their successful
case ledgers are committed with this report.

Cleanup was attempted after recording results, but automatic approval review
rejected removal of the scratch directory with **“blocked by policy.”** The
remaining directory is exactly
`F:/R/Packages/_worktrees/xpl-fx3/.pkg-xplfx4-tmp`; its logs, disposable
libraries and build/test copies remain untracked. No other directory was
targeted. The rejected cleanup does not affect the clean-archive check or
the committed package source.

## Counts and verdict

Deduplicating overlapping audit IDs while separating numeric and date filters:
**5 High FIXED, 7 Medium FIXED, 1 Medium NOT A BUG, 4 Low FIXED** (16 FIXED,
1 NOT A BUG). All requested app High/Medium failures are handled. The fresh
findings listed above are also handled; one unranked Transform parse-error
observation remains as described above.

**Any wrong result left? No known wrong app result in the cases driven; yes
for the separately scoped, unchanged inferr constant-ANOVA engine call.**
