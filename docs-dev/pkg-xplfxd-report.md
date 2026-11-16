# pkg-xplfxd — xplorerr 0.2.1 fix round 1, area D: inst/app-visualize, R/, packaging, tests, release documents

Date 2026-11-16. Branch `task/xpl-fxd` from `df79783` (task/xplorerr-021 head).
Job id `pkg-xplfxd`. Read `F:/pm/notes/2026-11-15-day/briefs/pkg-xplfx-common.md`,
`common-pkgfix.md`, aud4 (`pkg-xplaud4-audit.md`), aud5 (`pkg-xplaud5-audit.md`)
and the first audit (`docs-dev/xplxx021-audit.md`).

Environment: R 4.6.1 (2026-06-24 ucrt), Windows 11, dplyr 1.2.1, tidyr 1.3.2,
ggplot2 4.0.3, plotly 4.12.1, highcharter 0.9.5, descriptr 0.6.1, shiny 1.14.0,
rfm 0.5.1, inferr 0.3.3, olsrr 0.7.1 (fix-071), blorr (develop), vistributions
0.2.1, installed into the scratch library `.pkg-xplfxd-tmp/lib` (never the user
library). Scratch `.pkg-xplfxd-tmp/` is untracked.

Commits:

| Commit | Scope |
| --- | --- |
| `d7c271b` | visualizer tabs: current dplyr/highcharter APIs (H1–H3, M1–M8, L1, L4) |
| `a18b7bd` | `check_suggests()` stops; `.onAttach()` offline (aud5 M3, M4) |
| `5bf0c52` | declared runtime dependencies, exact launcher checks (aud5 M1, M1b, L3) |
| `8babc23` | `xpl_gvar` input check / empty runs (aud4 C1, C2, C5) |
| `0c05cba` | NEWS, cran-comments, README, maintainer help, globalVariables |
| `daf8a18` | value-asserting visualizer and packaging tests (aud5 M6) |

## 1. inst/app-visualize — every finding

Before/after values below were produced by scripting the candidate files
extracted with `git archive df79783` (`.pkg-xplfxd-tmp/before/`), with the
one-line `select_`/`arrange_` shim the aud4 method used, and by the new tests
on the fixed tree.

### H1 — defunct dplyr verbs crash most tabs: FIXED

`select_()`/`arrange_()` replaced with `dplyr::select(dplyr::all_of(...))` and
`dplyr::arrange(.data[[x]])` in
`helper/{barly2,bibar,boxly1,boxly2,freq-cont,highhist,highline,highpie,histly,hscatter,piely,scatterly,unibar}.R`,
`logic/logic_line.R:165`; `filter_()` replaced with
`dplyr::filter(eval(parse_expr))`-equivalent (base `parse()` inside the data
mask) in `logic/logic_filter.R:82`. The dead `paired_data`/`paired_stats`
helpers (`helper/utils.R`, the only `group_by_`/`summarise_each`/`funs` users)
were removed.

Before (df79783, real files): `freq_cont(df,"v",3)`, `highbar(mtcarz,"cyl")`,
`bibar`, `highpie`, `highline`, `hscatter` all return
`Error: select_() was deprecated in dplyr 0.7.0 and is now defunct.` (hscatter:
`arrange_()`). `filter_("mpg > 20")` the same.
After: `freq_cont` returns counts, `highbar` 11/7/14, `bibar` two named series,
`highpie` three slices, `highline` a chart, `hscatter` points + line, Filter
keeps `mpg > 20` (14 rows). Test:
`test-app-visualizer-output.R` — all tests; testServer case asserts the Filter
step (`nrow(filt_data$p) == sum(mt$mpg > 20)`).

### H2 — highcharter pie calls a removed function: FIXED

`helper/highpie.R:17` `hc_add_series_labels_values()` replaced by
`hc_add_series(data = list_parse(data.frame(name = labels, y = freq)),
type = "pie", name = "Pie", colorByPoint = TRUE)`.
Before: `highpie(mtcarz,"cyl")` → `could not find function
"hc_add_series_labels_values"`. After: slices `4=11, 6=7, 8=14`
(equals `table(mtcarz$cyl)`). Test: "highcharter bar and pie show the table
counts".

### H3 — two-variable highcharter bar plots the wrong numbers: FIXED

`helper/bibar.R` now plots the **columns** of `table(x, y)` (`da[, i]`), names
each series with the y level (`colnames(da)[i]`), and uses the x levels as
categories.
Before (shim): series `(3,8)` and `(4,3)`, no names, categories 4/6/8 (the
cyl-8 row 12/2 is lost). After: series `am=0 (3,4,12)` and `am=1 (8,3,2)`,
named `0`,`1`, categories `4`,`6`,`8` — identical to `barly2` and to
`table(mtcarz$cyl, mtcarz$am)`. Test: "two-variable highcharter bar plots the
columns, not the rows".

### M1 — base histogram y-axis limit wrong: FIXED

New `hist_ylim(x, breaks, probability)` in `helper/histogram.R` computes
`max(counts|density) * 1.05` from `hist(..., plot = FALSE)` at the selected
breaks; `logic/logic_hist.R` `ymax` now calls it. The stray `hist()` plot is
gone.
Before: count mode mtcarz mpg, 5 bins → `max(cumulative) + 2` = **34** for a
tallest bar of 12; probability mode used Sturges breaks and clipped 12-bin bars
(0.095 limit vs 0.109 tallest). After: count **12.6**, probability
**0.1148438** (= 0.109375 × 1.05), Scott **12.6**. Test: "histogram y limit
fits the tallest bar" + testServer assertions on `ymax()`.

### M2 — `freq_cont` double counts bin edges: FIXED (copy replaced by descriptr)

`helper/freq-cont.R` no longer carries `intervals`/`freq`/`bin_size`/`percent`;
it calls the current export `descriptr::ds_freq_table(dframe, x, bins)` and maps
`$utility` onto the app's list (`breaks`, `frequency`, `cumulative`, `percent`,
`cum_percent`, `bins`, `data`, `varname`). descriptr's counts are correct, so
the brief's first option (call the export) applies. descriptr's internal
tidyselect deprecation warning is silenced for this call only (it is emitted
by descriptr's `select(!!var)` and is not about the data).
Before (shim): `freq_cont(data.frame(v=1:10),"v",3)$frequency` = **4 4 4**
(sum **12**), `cum_percent` **40 80 120**. After: **3 3 4** (sum **10**),
`cum_percent` **30 60 100**, equal to
`table(cut(1:10, c(1,4,7,10), include.lowest = TRUE))`; mtcarz mpg 5 bins equals
`table(cut(...))` and sums to 32. Test: "frequency table counts every value
once, including bin edges".

### M3 — highcharter scatter fit line does not match the points: FIXED

`helper/hscatter.R` is a numeric-axis scatter: points are
`list_parse2(da)` (x/y pairs at the observed x), the line is
`predict(fit, da)` at the same sorted x, and rows with NA in x/y are dropped
(also aud4 L3).
Before (shim): line y 386.4, 360.0, 333.6, 307.1, … at equally spaced x, while
the OLS fit at the sorted mpg is 399.6, 399.6, 349.1, 331.6, … and the points
are 472, 460, 350, … (line and points disagree); NA x crashed in `seq.default`.
After: line x equals sorted mpg, line y equals `fitted(lm(disp ~ mpg))[order(mpg)]`
to 1e-6, points equal the data, NA rows dropped without error. Test:
"highcharter scatter fit line follows the points".

### M4 — `bibar`/`barly2` x labels become NA for non-numeric x: FIXED

Both keep `rownames(table)` as character. `barly2` builds a data frame
(`data.frame(x = rownames(t), t, check.names = FALSE)`) so the counts stay
numeric instead of being coerced by `cbind` with a character column.
Before: factor/character x gives categories `NA NA` (bibar) or x = NA with
"NAs introduced by coercion" (barly2). After: categories `"x","y"`; test case
in "two-variable highcharter bar plots the columns, not the rows".

### M5 — histogram "Algorithms" default `None` errors: FIXED

`logic/logic_hist.R` `binner()` maps `Algorithms = "None"` to the Bins value
(`h()$bins`) instead of passing `"None"` to `hist(breaks=)`.
Before: `'arg' should be one of "sturges", "fd", ...`. After: ymax 12.6 and a
plot; testServer case with `alg_options = "None"`.

### M6 — Transform: Date conversion and names with spaces: FIXED

`logic/logic_transform2.R`: Date uses
`as.Date(original()[[name]], format = input[[paste0("date_type_", i)]])`; other
types use `get(paste0("as.", type))(original()[[name]])`; `str_replace` →
`str_replace_all`; `logical` added to the type choices so a logical column's
default is valid. The `new_name_` input id used `paste()` (an embedded space)
in both the UI and the reader; both now use `paste0` (the aud1 M2 harness trap).
Before: every Date conversion `unexpected SPECIAL`; `original()$my col` a parse
error; only the first space renamed. After (testServer): Date column is `Date`
with the right values, `my col` → `my_col`, numeric conversion correct. Test:
testServer "the visualizer app renders ... the sample tabs".

### M7 — German Credit sample does not exist: FIXED (button removed)

Removed the `german_data` button (`ui/ui_datasamples.R`) and its observer
(`logic/logic_upload.R`), which called `data("GermanCredit")` (caret data, not
bundled or declared) and then ended the session with `object not found`. The
other five sample buttons are unchanged.

### M8 — `highline(add_labels = TRUE)` never shows labels: FIXED

The `hc_plotOptions()` result is assigned back to `h`.
Before (shim): `plotOptions$line` absent (`labels set: FALSE`). After:
`dataLabels$enabled` is `TRUE`; test "highcharter line labels are enabled when
asked".

### L1 — deprecated calls that still work: FIXED where cheap

- `tibble::as_data_frame()` → `tibble::as_tibble()` throughout app-visualize.
- `aes_string()` → `aes(x = .data[[x]], y = .data[[y]])` (`helper/ggscatter.R`).
- external-vector `select()` → `all_of()` (`ggpie.R`, `linely.R`,
  `logic_select.R`, and the ggplot tabs' `logic_g*` files).
- `hcboxplot()` in `helper/hibox2.R` left as is: deprecated but works; the
  replacement (`data_to_boxplot`) needs NSE re-plumbing and gave a malformed
  series in a probe. Deferred, listed below.

### L2 — dead code: PARTLY FIXED / DEFERRED

`paired_data`/`paired_stats` removed. The ~300-line `helper/output.R` printer
copies are unreachable (only `print.freq_cont` uses `print_fcont`, and the app
never prints a `freq_cont` object); removing them is safe but not needed for
this patch — deferred.

### L3 — NA handling: FIXED (hscatter), rest unchanged

`hscatter` drops NA rows; `ggbar1` still draws NA as its own bar (aud4 calls
this acceptable).

### L4 — `ggpie` unused factor levels as 0%: FIXED

`table(droplevels(da[[1]]))` drops unused levels.

## 2. Copied procedures replaced by calls

| Old local code (file) | Now calls |
| --- | --- |
| `intervals`, `freq`, `bin_size`, `percent` (helper/utils.R, used by freq-cont.R) | `descriptr::ds_freq_table()` (current export) |
| `paired_data`, `paired_stats` (helper/utils.R; dead, defunct verbs) | removed (nothing called them) |
| selection/arrangement via defunct `select_`/`arrange_`/`filter_` in 15 helpers + 2 logic files | current dplyr `select(all_of())`, `arrange(.data[[x]])`, `filter(eval(parse()))` |
| `hc_add_series_labels_values()` | `highcharter::hc_add_series()` |

`descriptr` gives the right counts; the alternative (fixing the copied
`freq()`) was not needed. No sibling-package code was copied in.

## 3. Policy risks (aud5 M3, M4): FIXED

`R/utils.R`: `check_suggests(pkg)` takes one name or a vector, never calls
`menu`/`install.packages`, and stops with
`"The following packages must be installed for this functionality: <list>"`.
The `@importFrom utils install.packages menu packageVersion` roxygen line and
the matching NAMESPACE imports are gone; `utils` was dropped from `Imports`
(nothing in `R/` uses it now).

`R/zzz.R`: `.onAttach` shows one tip via `packageStartupMessage`; no
`available.packages`, no version comparison, no update prompt, no `menu`, no
`runif`. Tests: "check_suggests errors with a list and never offers to
install", ".onAttach does no network work and does not prompt".

## 4. Dependencies (aud5 M1, M1b): FIXED

DESCRIPTION Suggests now declares every non-base package any app loads
(adds car, caret, checkmate, cli, clisymbols, crayon, dplyr, DT, e1071,
forcats, glue, ggplot2, knitr, lubridate, magrittr, plotrix, purrr,
RColorBrewer, rlang, scales, stringr, tibble, tidyr; drops base `tools`).
`Depends: R (>= 3.5.0)`; `utils` dropped from Imports (nothing uses it;
`runif` is gone).

Each launcher now makes one `check_suggests(c(...))` call listing exactly the
non-base packages that app's files load (static scan of `library()`/`pkg::`;
`shiny`/`Rcpp` are Imports, always present):

| Launcher | Checked |
| --- | --- |
| `app_visualizer` | descriptr dplyr DT ggplot2 haven highcharter jsonlite lubridate magrittr plotly plotrix purrr readr readxl scales shinyBS stringr tibble tidyr |
| `app_descriptive` | descriptr dplyr DT forcats ggplot2 haven jsonlite lubridate magrittr readr readxl rlang scales shinyBS stringr tibble |
| `app_vistributions` | ggplot2 magrittr shinyBS shinycssloaders tibble vistributions |
| `app_inference` | data.table descriptr dplyr haven jsonlite lubridate magrittr purrr readr readxl rlang scales shinyBS stringr tibble tidyr |
| `app_linear_regression` | caret descriptr dplyr ggplot2 haven inferr jsonlite lubridate magrittr olsrr purrr readr readxl scales shinyBS stringr tibble tidyr |
| `app_logistic_regression` | blorr car caret checkmate cli clisymbols crayon descriptr dplyr e1071 ggplot2 glue haven jsonlite lubridate magrittr purrr readr readxl rlang scales shinyBS stringr tibble tidyr |
| `app_rfm_analysis` | descriptr dplyr forcats ggplot2 haven jsonlite knitr lubridate magrittr purrr RColorBrewer readr readxl rfm rlang scales shinyBS shinycssloaders standby stringr tibble |

`shinythemes` (demanded by all seven, used by none) and `tools` (base) removed;
`DT` added for the visualizer (it loads it), `inferr` added for the olsrr app
(its real user), `standby`/`knitr`/`RColorBrewer` added for RFM.
`kableExtra` not added (job B removes its use). Tests: "DESCRIPTION declares
every package the apps load" and "each launcher checks exactly the packages its
app loads" (both scan `inst/app-*`).

## 5. R/ launchers, Rd, README (aud5 L1, L2, L5): FIXED

- `man/xplorerr.Rd` regenerated from DESCRIPTION: maintainer email now
  `aravindhebbali@rsquaredacademy.com` (L1).
- `R/xplorerr.R`: the misleading `utils::globalVariables()` list of package
  names removed (L2); the package doc keeps `@importFrom Rcpp sourceCpp` and
  `@useDynLib xplorerr`.
- New internal `run_xplorerr_app()` checks `system.file()` for `""` and stops
  with "Could not find the <app> app. Reinstall xplorerr." (L5).
- README.md/README.Rmd and `inst/app-visualize/ui/ui_home.R`: `rbokeh` removed
  from the library list; README tagline now matches the DESCRIPTION title.

## 6. C++ (aud4 C1, C2, C5): FIXED

`src/xpl-tvar.cpp`: `xpl_gvar` stops with
`'ln' and 'ly' must have the same length` before indexing, so
`xpl_gvar(2, c(1,2))` (used to read past the end of `ln`) now errors cleanly;
roxygen params say numeric vector, not list. `src/xpl-nsign.cpp`:
`xpl_nsignC(numeric(0))` returns 0 (was 1; `rle` gives 0). `RcppExports.*` and
`man/xpl_gvar.Rd` regenerated. Test: "compiled helpers reject mismatched
input". C3 (validation of negative/fractional/huge `ln`) is not reachable with
the app's inputs and was left; C4 is an app-inferr concern.

## 7. Release documents: DONE

- `NEWS.md` 0.2.1 rewritten: states that the apps call the sibling packages,
  the crash and wrong-result fixes, the two removed policy risks, the declared
  dependencies and the tests; includes the requested placeholder section
  `## From jobs A–C` for Claude to fill at merge. The overstated "all seven
  apps smoke tested, no code change" claim is gone.
- `cran-comments.md`: six reverse dependencies (blorr, descriptr, inferr,
  olsrr, rfm, vistributions); only the local Windows clean-archive check is
  claimed; win-builder/GitHub Actions and the reverse-dependency check are
  "to be run"; the email note is the only note.
- README.md/README.Rmd updated as above.

## 8. Tests added (aud5 M6)

`tests/testthat/test-app-visualizer-output.R` (sources the app's real helpers;
`testServer()` on the installed app for the reactive parts):

| Test | Assertion | Candidate result |
| --- | --- | --- |
| frequency table counts every value once | 3,3,4 / sum 10 / cum 3,6,10; mtcarz 5 bins equals `cut()` and sums to 32 | `select_` error (shim: 4,4,4 sum 12) |
| highcharter bar and pie show table counts | 11,7,14 at 4/6/8; pie slices same | `select_` error; pie function missing |
| two-variable highcharter bar plots columns | names 0,1; data (3,4,12)/(8,3,2); cats 4,6,8; character x stays x,y | `select_` error (shim: (3,8)/(4,3), no names) |
| highcharter line labels | `plotOptions$line$dataLabels$enabled` TRUE | FALSE |
| scatter fit line follows points | points = data at sorted x, line = fitted values, NA dropped | `arrange_` error (shim: line at wrong x) |
| histogram y limit fits tallest bar | 12.6 count; density×1.05 probability; algorithms | no helper; ymax 34 |
| visualizer app renders histogram limit and sample tabs (testServer) | `ymax()` 12.6/0.1148438/Scott; Filter 14 rows; Date column + `my_col` | ymax 34 / transform error |

`tests/testthat/test-package.R`: `check_suggests` error text and no message;
`.onAttach` deparse has no network/install/menu and emits a message; compiled
helper errors; DESCRIPTION covers all app packages; each launcher's list equals
its app's loads (both fail on `df79783`).

Existing `test-apps.R` and `test-compiled-helpers.R` are kept and pass.

## 9. Checks

```text
NOT_CRAN=true devtools::test()
[ FAIL 0 | WARN 0 | SKIP 0 | PASS 93 ]
```

Clean `git archive HEAD` → `R CMD build` → `R CMD check --as-cran --no-manual`
with `_R_CHECK_FORCE_SUGGESTS_=true` and the scratch library (all Suggests
installed):

```text
* using R version 4.6.1 (2026-06-24 ucrt)
* using options '--no-manual --as-cran'
* checking tests ...
  Running 'testthat.R' [14s]
 [14s] OK
...
* checking CRAN incoming feasibility ... [34s] NOTE
Maintainer: 'Aravind Hebbali <aravindhebbali@rsquaredacademy.com>'
New maintainer:
  Aravind Hebbali <aravindhebbali@rsquaredacademy.com>
Old maintainer(s):
  Aravind Hebbali <hebbali.aravind@gmail.com>
...
* DONE

Status: 1 NOTE
```

0 errors, 0 warnings, the maintainer email NOTE only (expected, as in
cran-comments). Tarball built from a clean `git archive HEAD` copy in
`.pkg-xplfxd-tmp/build`, `_R_CHECK_FORCE_SUGGESTS_=true`, all Suggests
installed from `.pkg-xplfxd-tmp/lib`.

## 10. Deferred / not fixed

- aud4 L1 `hcboxplot()` in `helper/hibox2.R`: deprecated but works; the
  replacement needs NSE re-plumbing and produced a malformed series in a probe.
- aud4 L2: ~300-line dead printer copies in `helper/output.R`; unreachable,
  safe to delete in a later cleanup.
- aud4 C3 (validate negative/fractional/huge `ln`): not reachable from the app.
- aud5 H1 (RFM `kable_styling`) and aud5 L4 (dead files in app-olsrr/app-rfm):
  other jobs' areas; kableExtra deliberately not added.
- `inst/app-visualize` other apps' `mystyle.css` duplication etc.: not in scope.

## 11. For job D / Claude

- NEWS: fill `## From jobs A–C` with their bullets. Jobs A–C were asked to
  report the lines they want.
- Packages: my two packaging tests scan **all** `inst/app-*` folders. If jobs
  A–C add a `library()`/`pkg::` call to their app, add the package to
  DESCRIPTION Suggests and to that launcher's `check_suggests()` list in
  `R/launch.R`, or the tests will fail at merge (by design).
- If job A reports the C++ helpers unused after its change, remove `src/`,
  `LinkingTo: Rcpp`, `Imports: Rcpp`, the `@importFrom Rcpp sourceCpp` /
  `@useDynLib` tags, `R/RcppExports.R`, `man/xpl_gvar.Rd`, `man/xpl_nsignC.Rd`,
  the two exports in NAMESPACE, the `expect_error(xpl_gvar...)` block in
  `tests/testthat/test-package.R` and the `xpl_*` assertions in
  `tests/testthat/test-compiled-helpers.R`; then re-run `devtools::document()`
  and the check. Do not leave `LinkingTo: Rcpp` without `src/`.
- Before submission: run win-builder and the reverse-dependency check and
  update `cran-comments.md` (currently says "to be run").
- The RFM app still uses `kableExtra` (job B); if B does not remove it, add
  `kableExtra` to Suggests and the RFM launcher, or drop the styling.
