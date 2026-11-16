# pkg-xplf2b — xplorerr fix round 2, area B: `inst/app-blorr` display fixes (M5, M7) + area B Lows

2026-11-16. Branch `task/xpl-f2b` from `task/xplorerr-021-int` (4426eee).
Commits: `62c97be` (code + tests), this report.
Scope: `inst/app-blorr/` and `tests/testthat/test-app-blorr-findings.R` only. No
DESCRIPTION/NAMESPACE/R/man/NEWS change (job C owns those); NEWS lines are under
"For Claude" below.

Decision applied (Aravind, 2026-11-16, option c): blorr 0.3.2's printers show two
wrong labels; until blorr 0.3.3 ships, the logistic app formats these two outputs
itself. **Display only** — every number printed still comes from blorr's returned
object; no blorr maths is copied. Engine items (blorr H2 DIFDEV, olsrr items) are
untouched; the existing H2 test still pins "app == package".

## Findings

### M5 — association table labelled percentages but printed proportions: FIXED

`inst/app-blorr/logic/logic_regress.R`. Convention chosen: **×100 with the `%`
label blorr already prints** (the same convention is applied to the segment
`n%`/`1s%` columns, see M7).

`regress_display()` copies the `blr_regress` object and multiplies only the three
cells blorr labels "%" (`blr_cord$concordance`, `$discordance`, `$tied`) by 100;
`output$regress_out` prints that copy, so the cached fit other tabs reuse
(`d_regress()`) is unchanged. Pairs, Somers' D, gamma, tau-a and c are printed
exactly as blorr returns them. A "values above 1 are already percentages" guard
means a future blorr that fixes its own printer would not be double-scaled.

`am ~ wt + hp` on mtcars, displayed association block:

| cell | 4426eee (before) | now |
| --- | ---: | ---: |
| % Concordant | 0.9838 | **98.3806** |
| % Discordant | 0.0162 | **1.6194** |
| % Tied | 0.0000 | 0.0000 |
| Pairs | 247 | 247 |
| Somers' D / Gamma / Tau-a / c | .9676 / .9676 / .4819 / .9838 | unchanged |

Pair counts check out: `round(0.983805668 * 247) = 243` concordant and
`round(0.016194332 * 247) = 4` discordant, 243 + 4 = 247 pairs.

Test: `M5: the association table shows the blorr proportions as percentages` —
parses the rendered text (`output$regress_out`) and asserts 98.3806 / 1.6194 / 0 /
247, that the cells equal `blr_cord$concordance * 100` etc., that Somers' D,
gamma and tau-a are unchanged, and that `d_regress()$blr_cord` is not mutated.
On 4426eee it fails with `cell("% Concordant")` = 1.0 (the parser reads the
"0.9838" column) and `cell("% Discordant")` = 0.0.

### M7 — segment printers lose factor levels and use wrong headers: FIXED

`inst/app-blorr/logic/logic_bivar.R`. `segdist_display()` and `twoway_display()`
build the two displayed objects from `dist_table` / `twoway_segment` /
`varnames`; `output$segdist_out`, `output$twowayseg_out` and `output$segdist_plot`
use them.

* segment distribution: first column headed by the **selected predictor's name**
  (`input$var_segdist`), not blorr's internal `"pred"`; rows are
  `as.character(dist_table$variable)`, i.e. the factor **levels** 4/6/8 instead of
  blorr's printed codes 1/2/3; `n` and `1s` are blorr's counts; `n%` and `1s%` are
  blorr's fractions ×100 (percentage convention, M5). Text before/after for
  `blr_segment_dist(mtcarz, am, cyl)`:

```
4426eee                       now
  pred    n  1s   n%   1s%      cyl   n  1s  n%  1s%
   1     11   8   0.34  0.73       4  11   8  34   73
   2      7   3   0.22  0.43       6   7   3  22   43
   3     14   2   0.44  0.14       8  14   2  44   14
```

  (blorr stores those two fractions already rounded to two decimals — 0.34, not
  0.34375 — so the percentages are integers; no precision is invented by the app.)
* two-way: `names(dimnames(tab)) <- varnames[2:3]` yields top header **gear**,
  left header **cyl** for `blr_segment_twoway(mtcarz, am, cyl, gear)`; before the
  top was `cyl` and the left `am`. Cell values and level labels are blorr's.
* segment plot: `plot(seg_dist(), title = <predictor>)` replaces blorr's default
  title `"pred"`.

Tests (`M7: segment tables show the factor levels and the selected names`) parse
both rendered outputs: header row `cyl n 1s n% 1s%`, rows 4/6/8 with n = 11/7/14
and 1s = 8/3/2, n%/1s% equal to `dist_table[["n%"]] * 100`; top header `gear`,
left `cyl` with columns 3/4/5 and the full 3×3 table equal to
`twoway_segment`; the plot title; plus a factor whose levels are `low/mid/high`
to show the levels (not codes) are printed. On 4426eee it fails ("pred" present,
header `Event Segmentation`, rows 1/2/3, error on the 5-token row, wrong headers).

### L2 (rxb) — Transform tab lacks logical / ordered / POSIXct: FIXED in this app's copy

`inst/app-blorr/logic/logic_transform2.R` carried the same scaffold the rxb audit
lists for olsrr (`choices = c('numeric','factor','Date','character','integer')`,
`selected = class(...)`), so a logical column defaulted to numeric (TRUE → 1), an
ordered factor offered a length-2 `class()` as `selected`, and a POSIXct column
became seconds. The blorr copy now has the same `xpl_data_types` /
`xpl_default_data_type()` mapping as the fixed descriptr copy, handles all eight
types in the conversion (`Date`, `POSIXct`, numeric, factor, ordered, character,
integer, logical), defaults a missing/unknown type from the column class, and
defaults the Date format to `%Y %m %d` when the select is empty.

Test: `L2: Transform offers and keeps logical, ordered and POSIXct columns` —
checks the choices, the class-matched default for each column, that the rendered
`output$trans_try` HTML offers `value="logical"/"ordered"/"POSIXct"`, and that
`final()` keeps a logical column identical, an ordered factor ordered, and a
POSIXct column with the same instants. On 4426eee: `Error: object
'xpl_data_types' not found` (and, before that, the UI offered only five types).

### Other area B Lows — not this job's files

| id | where | status |
| --- | --- | --- |
| L1 | rfm `logic/logic_segments.R` | NOT FIXED — `inst/app-rfm`, outside this job's edit scope. Follow-up below. |
| L3 | olsrr `logic/logic_hetero.R:34-58,70-86`, `ui/ui_hetero.R:40-56` | NOT FIXED — `inst/app-olsrr`, outside scope. Follow-up below. |
| L4 | olsrr `logic/logic_inflobs2.R:674-700` + blank verbatim box | NOT FIXED — `inst/app-olsrr`, outside scope. Follow-up below. |
| L5 | olsrr `logic/logic_hetero.R:232,251,269,288` (`tibble::as_data_frame`) | NOT FIXED — `inst/app-olsrr`; no `as_data_frame`/`filter_` call exists in `inst/app-blorr` (grep). |
| L6 | `tests/testthat/helper-xpl.R::xpl_set_transform` uses `new_name_ <i>` | NOT FIXED — shared test helper used only by the descriptr/rfm drivers (whose UIs use the space). The blorr UI id is `new_name_<i>`; my new L2 test sets that id directly. Fix belongs to whoever owns the shared helper. |
| L7 | DESCRIPTION `vistributions (>= 0.2.2)` not on CRAN | Release gate (job C / release), not app code. |

## Verification

Test file `tests/testthat/test-app-blorr-findings.R`, 12 tests / 94
expectations, all pass; the three new/rewritten tests fail on 4426eee (7 failures
+ 2 errors) when `XPL_APP_DIR_BLORR` points at a `git archive 4426eee` copy of
`inst/app-blorr`.

```
# whole suite (no failures, no skips)
R_LIBS=".../xpl-fxc/.pkg-xplfxc-tmp/lib;.../xpl-fxb/.pkg-xplfxb-tmp/lib;.../xpl-fxd/.pkg-xplfxd-tmp/lib" \
  NOT_CRAN=true Rscript -e 'devtools::test(reporter = "summary")'
# -> all files pass, DONE; only "package was built under R 4.6.2" warnings

# clean archive build + check
git archive HEAD | tar -x -C .pkg-xplf2b-tmp/build
R CMD build --no-build-vignettes --no-manual .
R CMD check --as-cran --no-manual --no-build-vignettes xplorerr_0.2.1.tar.gz
# -> Status: 1 NOTE   (CRAN incoming feasibility: maintainer e-mail change only)
#    checking tests ... [187s] OK
```

The check log is kept in scratch at `.pkg-xplf2b-tmp/00check-original.log`
(untracked), together with a `git archive 4426eee` copy of `inst/app-blorr`
(`.pkg-xplf2b-tmp/app-orig`) for the before/after test run.

Note on libraries: the two installed blorr 0.3.2 copies differ. The one in
`xpl-fxd/.pkg-xplfxd-tmp/lib` is the older `blr_reg_comp()` implementation and
crashes on any glm whose formula has a NULL environment
(`new.env(parent = environment(form))` — this hits the app's string formula
`glm("am ~ wt + hp", ...)`); the `xpl-fxc` copy is the current develop build and
is the one the package tests run against. My findings were re-checked on both; the
M5/M7 defects are present in `xpl-fxc` too.

## For Claude

NEWS.md lines for this area (job C adds them):

```
* The logistic regression app now prints blorr's association figures as
  percentages (`% Concordant 98.3806` for `am ~ wt + hp` on mtcars) instead of
  proportions under a `%` label; every value still comes from `blr_regress()`
  and this can be dropped when blorr 0.3.3 is required.

* The logistic app's segment distribution and two-way segmentation tables show
  the factor levels, the selected predictor's name and the two grouping-variable
  names (not `pred` and integer level codes); the segment distribution plot is
  titled with the predictor and the `n%` / `1s%` columns are shown as percentages.

* The logistic app's Transform tab offers `logical`, `ordered` and `POSIXct` data
  types, so those columns are no longer silently converted to integer codes.
```

Follow-ups written out in full (other files, not done here):

1. **rxb L1 (rfm)**: in `inst/app-rfm/logic/logic_segments.R`, `prep_segment()`
   calls `rfm_segment(rfm_final_score$a, ...)` before any score exists. Add
   `shiny::validate(shiny::need(!is.null(rfm_final_score$a), "Compute an RFM score first."))`
   at the top (never `req()` alone if the message matters), and a test that
   submits Generate Segments before a score.
2. **rxb L3 (olsrr)**: in `inst/app-olsrr/ui/ui_hetero.R:40-56` make "fitted
   values" and "RHS" mutually exclusive (or add a note that RHS wins, with the
   observed chi-square 1.0927 vs 0.7455), since the engine silently ignores
   `fv` when `rhs = TRUE`.
3. **rxb L4 (olsrr)**: `inst/app-olsrr/logic/logic_inflobs2.R:674-700` — the
   `renderPrint` box under each influence plot is blank (a ggplot prints
   nothing) and Hadi/potential-residual have no branch; print the outlier rows of
   `p$data` or remove the box.
4. **rxb L5 (olsrr)**: replace `tibble::as_data_frame()` with `as_tibble()` at
   `inst/app-olsrr/logic/logic_hetero.R:232,251,269,288`.
5. **rxb L6 (tests)**: `tests/testthat/helper-xpl.R::xpl_set_transform()` sets
   `new_name_ <i>` (with a space). Give it an `id_style`/`name_id` argument (or
   set both `new_name_<i>` and `new_name_ <i>`), so a whole-server olsrr/blorr
   driver gets names instead of NULL.
6. **blorr engine**: M5/M7 should still be fixed in blorr (print percentages,
   keep the predictor name, character-convert the levels, two-way headers from
   the two grouping variables) and the app-side formatting here removed when
   blorr 0.3.3 is the declared minimum; H2 DIFDEV is unchanged and still wrong in
   blorr develop.
