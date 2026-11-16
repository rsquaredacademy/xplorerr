# pkg-xplf2c — xplorerr 0.2.1 fix round 2, area C (visualizer, R/, packaging)

2026-11-16. Branch `task/xpl-f2c` from `4426eee` (rounds A–D merged +
integration). Scope: `inst/app-visualize`, the shared Transform copy in every
app (M3), `tests/testthat`, `NEWS.md`, `cran-comments.md`. Job A's NEWS lines
are not in this tree; area C's lines are under "Visualizer app".

Read `F:/pm/notes/2026-11-15-day/briefs/pkg-xplf2-common.md`, its round-1
references, and `docs-dev/pkg-xplrxc-audit.md` in `xpl-rxc` in full.

## Environment

| Component | Version / source |
| --- | --- |
| R | 4.6.1 (2026-06-24 ucrt), Windows 11 x64 |
| shiny | 1.14.0 |
| ggplot2 | 4.0.3 |
| dplyr | 1.2.1 |
| highcharter | 0.9.5 (`.pkg-xplfxd-tmp/lib`) |
| blorr / olsrr | 0.3.2 / 0.7.1 (`.pkg-xplfxc-tmp/lib`) |
| vistributions | 0.2.2 (`.pkg-xplfxb-tmp/lib`; CRAN has 0.2.1) |
| other Suggests | fxd/fxb/fxc libraries and the user library, read only |

Scratch is `.pkg-xplf2c-tmp/` (untracked): old-tree copy, probe scripts, test
and check logs. Heavy commands ran through
`bash ~/.claude/bin/heavy-slot.sh pkg-xplf2c`.

## Commits

* `eb7454c` — code and tests (`Fix the visualizer ggplot2 tabs, Transform Date
  and HSB sample button (pkg-xplf2c)`).
* `4a33fe2` — `NEWS.md` and `cran-comments.md` (`Note the visualizer fixes and
  the vistributions release gate (pkg-xplf2c)`).

## Findings

`FIXED` means the displayed value now equals a hand/base-R computation. The
new tests are in `tests/testthat/test-app-visualizer-ggplot.R` (8 tests, 10
expectations fail on `4426eee`). `tests/testthat/test-package.R` now ignores
`xplorerr` itself in the launcher package scan (the visualizer calls
`xplorerr::hsb`, which is not an installable dependency).

| Finding | Status | Fix / commit | Test | Before → after |
| --- | --- | --- | --- | --- |
| H1 (N1) ggplot2 pie crashes | FIXED | `helper/ggpie.R:21-23` (`eb7454c`) | "the ggplot2 pie slices are the table counts" | `Column 1 must be named` on every dataset → `p$data$value` = 11/7/14 for `cyl`, 45/105/50 for `hsb$prog` |
| M1 (N2) "Use Variables" maps constants | FIXED | `helper/ggscatter.R:24-43` (`eb7454c`) | "the ggplot2 scatter maps the selected variables" | 1 colour / 1 shape / 1 size and legend "cyl" → 3 colours (by `cyl`), 2 shapes (by `am`), 3 sizes (by `gear`), each group constant |
| M2 (N3) multi-column line repeats the last column | FIXED | `helper/ggline.R:51-56` (`eb7454c`) | "the ggplot2 line draws every selected column" | both layers `y = hp` (205, 215, 245, …) → layer 1 `y = disp` (472, 460, 350, …), layer 2 `y = hp`, sorted by x as `geom_line` does |
| M3 (N4) Transform Date fails in the real UI | FIXED | `paste0("date_type_", i)` in `logic_transform2.R` of app-visualize, app-descriptr, app-inferr, app-rfm (`eb7454c`); format typos `%y/m /%d`→`%y/%m/%d`, `%y-m -%d`→`%y-%m-%d` in visualize/inferr | "the Transform step converts Date with the id the UI creates" (all four apps, parses the rendered UI id) | UI id `date_type_ 1` vs server `date_type_1`: descriptr/rfm returned `NA` dates, inferr/visualize errored `invalid 'format' argument` → all four return the Date `2020-01-01`, `2020-02-01` |
| M4 (N5) scatter crashes without a factor column | FIXED | `logic/logic_gscatter.R:94-99` + `helper/ggscatter.R` skip empty aesthetics (`eb7454c`) | "the visualizer scatter renders without a factor column" | `undefined columns selected` (subset `c("a","b","","","")`) → `gselectedscat()` is `a`, `b`; both scatter outputs render 5 points |
| M5 (N6) HSB button ends the session | FIXED | `logic/logic_upload.R:160` `xplorerr::hsb` (`eb7454c`) | "the HSB sample button works without attaching xplorerr" (detaches the package around `testServer`) | `Error in observe: object 'hsb' not found` (session destroyed) → 200 rows, identical to `xplorerr::hsb` |
| L1 (N7) cran-comments omits the 0.2.2 dependency | FIXED | `cran-comments.md` (`4a33fe2`) | — | now states the check holds with 0.2.2 and that CRAN 0.2.1 stops with `unsuitable version: 'vistributions'` |
| L2 (N9) histogram legend x is `NULL` | FIXED | `logic/logic_hist.R:356` `hist_leg_x` (`eb7454c`) | — (base-plot pixels are not readable; wiring checked) | `input$lhist_leg_x` (always `NULL`) → `input$hist_leg_x`, the id the Legend tab creates |
| L3 (N10) unused `src/` and `Rcpp` surface | NOT FIXED (deferred) | — | — | Removing two exported functions, `LinkingTo: Rcpp`, `Imports: Rcpp`, `man/` and `test-compiled-helpers.R` is an API change; `common-pkgfix.md` says no API change unless a fix requires one. It is not a wrong result. Recipe: delete `src/`, `R/RcppExports.R`, the two Rd files and the compiled-helper test, drop the exports and `Rcpp` fields, regenerate `NAMESPACE`. |
| L4 (N11) dead/stale files | NOT FIXED in area C (one item was not dead) | — | — | `inst/app-visualize/helper/output.R` is **live**: `helper/freq-cont.R:2` sources it and `print.freq_cont()` uses `print_fcont()`. The other listed files are in app-olsrr/app-rfm, outside this job's folders. |
| L5 (N12) Bar 2 with the same x and y crashes | FIXED | `logic/logic_bar_plot_2.R:65-78` `shiny::validate(shiny::need(...))` (`eb7454c`) | "the visualizer bar tabs ask for two different variables" | plotly `subscript out of bounds`, highcharter `argument must be coercible to non-negative integer` → "Choose two different variables." |
| L6 format-list typos | FIXED | visualize + inferr `logic_transform2.R` (`eb7454c`) | same Transform test asserts the two entries exist and the malformed ones do not | malformed `'%y/m /%d'`, `'%y-m -%d'` → `'%y/%m/%d'`, `'%y-%m-%d'` |
| L6 quartile convention (`ggbox` vs `highbox`) | NOT A BUG | — | — | ggplot2 uses quantile type 7 whiskers, highcharter uses `boxplot.stats` hinges; a documented convention difference, not a wrong value for either package. |

M6 is a release gate, not a code fix: the `vistributions (>= 0.2.2)` bound is
kept and `cran-comments.md` now says submission is blocked until 0.2.2 is
accepted and shows the CRAN 0.2.1 error.

## Tests

`tests/testthat/test-app-visualizer-ggplot.R`:

1. `the ggplot2 pie slices are the table counts`
2. `the ggplot2 scatter maps the selected variables`
3. `the ggplot2 line draws every selected column`
4. `the visualizer scatter renders without a factor column`
5. `the visualizer pie asks for a factor variable`
6. `the visualizer bar tabs ask for two different variables`
7. `the HSB sample button works without attaching xplorerr`
8. `the Transform step converts Date with the id the UI creates` (all four apps)

Before/after, same test file, `XPL_APP_DIR_*` pointed at a `git archive
4426eee` copy:

```text
# 4426eee
 1. Error   ggplot2 pie: Column 1 must be named
 2-4. Failure ggplot2 scatter: 1 colour / 1 shape / 1 size
 5. Failure ggplot2 line: layer y is hp for both lines
 6. Error   scatter without a factor: undefined columns selected
 7. Error   pie without a factor: all_of("") error
 8. Error   bar 2 same variable: subscript out of bounds
 9. Error   HSB: object 'hsb' not found
10. Failure Transform: UI id is "date_type_ 1", dates are NA / format error
# this tree
[ FAIL 0 | WARN 4 | SKIP 0 | PASS 52 ]
```

The 4 warnings are the environment's "package built under R 4.6.2" only.

`NOT_CRAN=true devtools::test()` on the whole suite: no failures, no skips
(warnings are the environment's "package built under R 4.6.2" only).

## Check

Clean `git archive HEAD` copy, `R CMD build`, then
`R CMD check --as-cran --no-manual` with vistributions 0.2.2 on the library
path and `_R_CHECK_CRAN_INCOMING_REMOTE_=false` (network check off):

```text
Status: OK
[ FAIL 0 | WARN 4 | SKIP 0 | PASS 770 ]
```

0 errors, 0 warnings, 0 notes. The 4 test warnings are "package built under R
4.6.2". With the remote incoming check on, the only note is the maintainer
email change in `DESCRIPTION` (as in the audit's run 1); the check was not
re-run with network because it previously timed out. With CRAN's
vistributions 0.2.1 the check stops with the version ERROR quoted in
`cran-comments.md` (M6).

## For Claude / job A

* Area C NEWS lines are under "Visualizer app" in `NEWS.md`; job A adds its
  own lines at merge (none were added here).
* Same bare `hsb` remains in `inst/app-inferr/logic/logic_upload.R:165` and
  `inst/app-descriptr/logic/logic_upload.R:145`; both should become
  `xplorerr::hsb` in area A (descriptr currently works only because the app
  attaches descriptr, which also exports `hsb`).
* Job C fixed the shared Transform copy in app-descriptr, app-inferr and
  app-rfm as M3 instructs; app-blorr and app-olsrr already used
  `paste0("date_type_", i)` and were left alone.
* `test-package.R` now excludes `xplorerr` from the launcher package scan;
  without that, `xplorerr::hsb` is reported as an unchecked dependency.

## Commands that changed files

```text
git archive 4426eee | tar -x -C .pkg-xplf2c-tmp/old
XPL_APP_DIR_*=.pkg-xplf2c-tmp/old/inst ... devtools::test(filter='app-visualizer-ggplot')
NOT_CRAN=true devtools::test()
git archive HEAD | tar -x -C .pkg-xplf2c-tmp/check/xplorerr
R CMD build xplorerr
R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
```