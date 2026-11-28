# pkg-xplfxb report — area B: `inst/app-descriptr`, `inst/app-rfm`, `inst/app-vistributions`

Worktree `F:/R/Packages/_worktrees/xpl-fxb`, branch `task/xpl-fxb` from `df79783`. Job id **pkg-xplfxb**.

Environment: R 4.6.1 (Windows), shiny 1.14.0, dplyr 1.2.1, ggplot2 4.0.3, descriptr 0.6.1,
rfm 0.5.1, **vistributions 0.2.2** (from `F:/R/Packages/_worktrees/vist-fix-022`, the fixed branch)
and **vistributions 0.2.1** (current CRAN) in a second library, DT 0.34.0, knitr 1.52.

Libraries were installed only inside `.pkg-xplfxb-tmp/lib*` (scratch, not committed); nothing was
installed into the user library. No push, no GitHub, no branch switch, no other worktree edited.

`kableExtra` was **not** added and its use was removed (M2).

## What changed, in one paragraph

The three apps now call the CRAN exports the way the exports expect: descriptr's transforms and
filters no longer build code with `eval(parse())`, the frequency/quantitative slider belongs to its
variable, the column pickers no longer rely on `purrr::map()`, rfm's "Customer Data I/II" pass
`recency` (not `recency_days`) and the segmentation tab calls `rfm_segment()` /
`rfm_segment_summary()` / `rfm_plot_median_*()` instead of the app's own copy, and the
vistributions tabs validate the app's own input domain (reversed interval, df below the UI minimum)
while every number still comes from `vdist_*()`. The one High that cannot be fixed from the app
(H8) is a 0.2.1 engine defect; the app is unchanged there and needs `vistributions (>= 0.2.2)`.

## Tests

Three test directories, testthat, no browser (`shiny::testServer()` for descriptr/rfm, sourcing the
app's own logic file with a stub `renderPlot()` for vistributions because that app has no data step
and the caption lives in the ggplot object):

* `inst/app-descriptr/tests-xpl/` — `helper-xpl.R`, `test-descriptr-app.R` (10 tests)
* `inst/app-rfm/tests-xpl/` — `helper-xpl.R`, `test-rfm-app.R` (12 tests)
* `inst/app-vistributions/tests-xpl/` — `helper-xpl.R`, `test-vistributions-app.R` (6 tests)

```
Rscript -e '.libPaths(c(".pkg-xplfxb-tmp/lib", .libPaths())); library(testthat);
  test_dir("inst/app-descriptr/tests-xpl"); test_dir("inst/app-rfm/tests-xpl");
  test_dir("inst/app-vistributions/tests-xpl")'
```

New tree + vistributions 0.2.2: **28 tests, 0 failures, 0 errors** (all three dirs, also run in one
session back to back). Warnings are only "package built under R 4.6.2" and the (intended) shiny
warning when the rfm package rejects duplicated ids inside an observer.

Before the fixes, the same files run against a `git archive` copy of `df79783`
(`XPL_APP_DIR=<old>/inst/app-*`):

| test | on df79783 |
| --- | --- |
| H5 first submit after switching | `Error: Data has no non-missing observations` (browser echo case: Total 21) |
| H5 slider filters | (same file) |
| H6 filter step | `` `filter_()` was deprecated ... now defunct `` |
| H7 one numeric column (iris) | `could not find function "map"` |
| H7 one factor column (iris) | `could not find function "map"` |
| descriptr tabs match descriptr | `could not find function "map"` |
| M1 ordered-factor default | no `selected` option in the `data_type` select |
| H4/M7 Date + name with a space | `Error in parse: <text>:1:29: unexpected symbol` |
| M4 German Credit button | `expect_false(grepl("german_data", ...))` fails |
| H1 Customer Data I | errors (audit: `` `!!enquo(var)` must select exactly one column ``) |
| H2 Customer Data II | errors |
| H2 II inputs populated | 36 failed expectations (no choices are ever sent) |
| H3 segmentation | errors (`Assigned data <chr> ... 0 rows` / `'match' requires vector arguments`) |
| H3 segment "1" precedence | errors |
| M3 median plots 1/2/10 segments | errors |
| M5 histogram metric | 4 failures (title is always "Recency  Distribution") |
| H4 transform keeps Date | `Error in parse` |
| L1 `renderDataTable` | 1 failure |
| L2 dead scatter UI file | 1 failure |
| M11 reversed interval (app) | no validation; engine prints `P(3 <= X <= 1) = -0.233` |
| M12 chi-square df < 1 (app) | no validation; engine label `P(X < 0) = 95%` |
| H8 caption at defaults | 1 failure with vistributions 0.2.1: `P(X <= 1) <= 0.05` is false (`pbinom(1,10,.3)=0.1493`) |

Two tests are regression guards that also pass on df79783 (they cannot discriminate because the old
code already called the package on that path): "duplicate customer ids are rejected" (the old
customer reactive errors for a different reason) and "bins are right closed" (the Orders tab already
worked).

## Findings

Legend: FIXED = changed in this branch; NOT FIXED = why; NOT A BUG = why.

| id | sev | status | test | fix (file:line) |
| --- | --- | --- | --- | --- |
| H1 | H | FIXED | H1: Customer Data - I scores equal `rfm_table_customer()` | `inst/app-rfm/logic/logic_rfm_score.R:105` (`recency_days` → `recency`) |
| H2 | H | FIXED | H2: Customer Data - II scores ...; H2: Customer Data II inputs are populated | `logic_rfm_score.R:116` (`recency`), `:33-63` (new `observeEvent(finalok)` for the Customer II selects) |
| H3 | H | FIXED | H3/M2: segmentation uses `rfm_segment()` ...; H3: segment "1" takes precedence | `inst/app-rfm/logic/logic_segments.R:127-150` |
| H4 | H | FIXED | H4/M7: Date columns and non-syntactic names convert (descriptr); H4: the transform converts the shipped Date columns (rfm) | `inst/app-descriptr/logic/logic_transform2.R:113-152`, `inst/app-rfm/logic/logic_transform2.R` (same file) |
| H5 | H | FIXED | H5: first submit after switching the variable uses the new range; H5: a slider value set for the current variable still filters | `inst/app-descriptr/logic/logic_freq_quant.R:41-105` |
| H6 | H | FIXED | H6: the filter step filters the data (no `filter_()`) | `inst/app-descriptr/logic/logic_filter.R:1-31, 109-122` |
| H7 | H | FIXED | H7: one numeric column (iris) ...; H7: one factor column (iris) ... | `logic_summary.R`, `logic_freq_qual.R`, `logic_freq_quant.R`, `logic_cross.R`, `logic_group_summary.R` (column pickers rewritten with `vapply(..., drop = FALSE)`) |
| H8 | H | **NOT FIXED in the app** (engine) | H8: the binomial percentile caption is a true statement | none — `vistributions` 0.2.1 defect, fixed in 0.2.2; needs `vistributions (>= 0.2.2)` in Suggests (job D). See below |
| M1 | M | FIXED | M1: the transform offers the real type ...; M1: the transform keeps ordered factors | `logic_transform2.R:3-9, 24-26` (choices add `ordered`, `logical`, `POSIXct`; default from `class()`) |
| M2 | M | FIXED | H3/M2: segmentation ... (asserts the rendered HTML table) | `logic_segments.R:152-157`, `inst/app-rfm/ui/ui_segment_size.R:19` (`renderTable`/`tableOutput`, no kableExtra) |
| M3 | M | FIXED | M3: the median plots build for 1, 2 and 10 segments | `logic_segments.R:159-178` (`rfm_plot_median_*()`) |
| M4 | M | FIXED | M4: the German Credit sample button is gone | `inst/app-descriptr/ui/ui_datasamples.R:15-33`, `logic_upload.R` (button and observer removed) |
| M5 | M | FIXED | M5: the histogram shows the selected metric | `logic_rfm_score.R:162-197`, `inst/app-rfm/ui/ui_rfm_histogram.R:14-24` (metric selector; changing it re-renders the histogram) |
| M6 | M | FIXED | covered by the two H5 tests (no NA, exact endpoints) | `logic_freq_quant.R:6-39, 47-62` (`na.rm = TRUE`, data-derived `step`) |
| M7 | M | FIXED | H4/M7: Date columns and non-syntactic names convert | `logic_transform2.R:76-90, 113-152` |
| M8 | M | NOT FIXED (engine) | — | `vistributions` 0.2.1 truncates fractional df; fixed in 0.2.2 |
| M9 | M | NOT FIXED (engine) | — | 3-decimal quantile rounding; fixed in 0.2.2 |
| M10 | M | NOT FIXED (engine) | H8 upper-tail test (caption only) | upper-tail shading; fixed in 0.2.2 |
| M11 | M | FIXED | M11: a reversed binomial interval is refused, not negative | `inst/app-vistributions/logic/logic_binom.R:9-10` |
| M12 | M | FIXED | M12: a chi-square df below the UI minimum is refused | `logic_chisq.R:2,7,12`, `logic_f.R:2-3,8-9,14-15` |
| M13 | M | NOT FIXED (engine) | — | invisible money-scale shading; fixed in 0.2.2 |
| L1 | L | FIXED | L1: the score tables use `DT::renderDT`; descriptr tests | `tibble::as_data_frame` copies removed with the H7 rewrite; `select(all_of())` in `logic_select.R:57-61` (both apps); `renderDataTable` → `DT::renderDT` in `logic_rfm_score.R`, `logic_segments.R`, `logic_view.R` |
| L2 | L | FIXED | L2: the dead scatter plot UI file is gone | deleted `inst/app-rfm/ui/ui_rfm_scatter_plot.R` |
| L3 | L | NOT FIXED (job D) | — | Suggests entries are job D's file |
| L4 | L | NOT FIXED (engine) | the two "defaults" tests pin the numbers | caption noise, `p = 0/1` errors: 0.2.2 |
| L5 | L | FIXED | H7 one factor column test asserts the message | `logic_summary.R` (dead `filter_summary` updates removed), `logic_mult1.R`, `logic_mult2.R` (message instead of silence) |

### H1 / H2 — rfm customer scores

rfm 0.5.1 renamed the argument to `recency` (it accepts a day count or the date of the latest
transaction). The app passed `recency_days`, which fell into `...`; `pull()` then had nothing to
select.

* Before: `Error in pull(., {: `!!enquo(var)` must select exactly one column.` (audit), session
  destroyed by the heatmap/bar/histogram observers that follow Submit.
* After (Customer I, sample data, 2007-01-01): 39,999 rows, `expect_equal(comp_rfm_customer_score()$rfm, rfm_table_customer(...)$rfm)` passes; the three plots build.
* After (Customer II, `most_recent_visit`): same 39,999 rows, recency 232/115/43 for the first
  three customers (equal to the customer-I numbers, as in the audit).

Second defect found while fixing H2: the Customer II tab's four select inputs
(`rfm_customer_id_c_2`, `rfm_n_transactions_c_2`, `rfm_order_date_c`, `rfm_total_revenue_c_2`) were
never populated — `logic_rfm_score.R` only had the `finalok` observer for the Customer I ids. In a
browser the tab could not be filled in at all. Added the missing observer; the test records
`session$sendInputMessage` and asserts the four choices.

### H3 / M2 / M3 — segmentation

`prep_segment()` (the copied loop) is replaced by one `rfm_segment()` call:

* before: `Assigned data <chr> must be compatible with existing data. Existing data has 995 rows. Assigned data has 0 rows`, then `'match' requires vector arguments`; after both were patched the loop was last-writer-wins.
* after (orders sample, Champions R4-5 F4-5 M4-5, Loyal 3-5, Others2 1-5): Champions 159 / Loyal 176 / Others2 660, equal to `rfm_segment()`. Segment "1" with a covering range takes all 995 (first match wins), also equal to the package.
* Segment Size now prints `rfm_segment_summary()` as an HTML table (`renderTable`/`tableOutput`); it shows 159/176/660 with orders, revenue and aov. No kableExtra.
* Median plots are `rfm_plot_median_recency/frequency/monetary()`; they build for 1, 2 and 10
  segments (before: `brewer.pal(n = 1)` → `Aesthetics must be length 1 or same as data`).

### H4 / M7 — the shared Transform step (descriptr + rfm)

```r
# before
out[[i]] <- eval(parse(text = paste0("as.", data_types()[i], "(original()$", save_names()[i], ", ", inp, ")")))
# after
out[[i]] <- as.Date(original()[[name]], format = format)           # Date
out[[i]] <- do.call(paste0('as.', type), list(original()[[name]])) # everything else
```

* before: `Error in parse(text = ...): <text>:1:32: unexpected SPECIAL` for any Date column; `unexpected symbol` for a column named `order date`.
* after: `order_date`/`most_recent_visit` come through as `Date` unchanged (asserted), a character
  `01/02/2020` column with format `%d/%m/%Y` becomes `2020-02-01`, `order id`/`order date` become
  `order_id`/`order_date` (all spaces replaced; `str_replace` replaced only the first).
* Typo'd formats `'%y/m /%d'` and `'%y-m -%d'` corrected to `'%y/%m/%d'`, `'%y-%m-%d'` (H4's
  second part).
* M1: the type select now offers `ordered`, `logical`, `POSIXct` and selects the column's own class;
  `diamonds$cut` stays an ordered factor (before: the select fell back to `numeric` and Apply turned
  cut into integer codes, after which the factor tabs lost the column).

### H5 / M6 — descriptr Frequency (quant)

The slider was reset by an `observe()` on the *submit* `eventReactive`, so the first Submit after
changing the variable rendered the previous variable's range. Now:

* the slider is updated when `input$var_freq_quant` changes (not on Submit); `xpl_update_freq_quant()`
  is shared by the two `finalok`/split observers;
* `fil_quant_data()` uses the slider only when it carries a value for the current variable
  (`slider_quant$acked`), otherwise it uses the variable's full range (`range(..., na.rm = TRUE)`),
  so a missing browser echo cannot filter with the old range;
* `step` is data-derived (`1` for whole-number columns, `range/100` otherwise) so the maximum is
  reachable, and `NA` no longer turns the range into `NA`/keeps a stale range (M6).

Before/after, mtcars, Submit `qsec`, then switch to `mpg` and Submit once (slider echo reproduced):

```
# df79783                          # this branch
| 21.2 - 22.8 | 5 | ... 21 |        | 29.2 - 33.9 | 4 | ... 32 |
| Total       | 21         |        | Total       | 32         |
```

and the whole printed table equals `descriptr::ds_freq_table(mtcarz, mpg, 5)` (first test). Without
the echo, df79783 fails with `Data has no non-missing observations`. A deliberate filter still
filters (`mpg` 15-25 equals `ds_freq_table` on the subset).

### H6 — descriptr Filter

`filter_()` is defunct. New `xpl_filter_rows()` (base subsetting, `match.fun(op)`) coerces the text
value to the column type (numeric/Date/logical/character) and drops NA comparisons. `mpg > 20`
gives 14 rows equal to `mt[mt$mpg > 20, ]`; the Summary tab then equals `ds_summary_stats()` on
that subset. Non-syntactic names work (`data[[col]]`).

### H7 — one numeric / one factor column

The one-column branches called `purrr::map()`, which the descriptr app never attached. Instead of
attaching purrr, the pickers were rewritten with `vapply(x, is.numeric/is.factor, logical(1))` and
`drop = FALSE` (also removes the deprecated `tibble::as_data_frame` copies, L1). iris with only
`Sepal.Length` and iris with only `Species` now populate every EDA tab and match the package.

### H8 — binomial percentile caption (NOT FIXED in the app)

`logic_binom.R:15-17` passes the UI values straight to `vdist_binom_perc()`, as the brief requires.
With vistributions 0.2.1 the caption at the defaults is false:

```
vdist_binom_perc(10, .3, .05, "lower")
#> P(X <= 1) <= 0.05, but P(X <= 2) > 0.05        pbinom(1,10,.3) = 0.1493
```

With vistributions 0.2.2 (`F:/R/Packages/_worktrees/vist-fix-022`, NEWS: "states the quantile
definition correctly ... upper tail shades x > k"):

```
#> P(X <= 0) < 0.05, but P(X <= 1) >= 0.05        pbinom(0) = 0.0282, pbinom(1) = 0.1493
```

The H8 test parses each `P(X <= k) op tp` claim from the subtitle and checks it against `pbinom()`;
it fails with 0.2.1 and passes with 0.2.2 (both runs done). **App-side action: none** — the fix is
the engine; the app needs `vistributions (>= 0.2.2)` (job D adds the version to Suggests) and the
release notes must say so. If the release must work on 0.2.1, H8 stays broken; the only app-side
alternative would be to copy the engine's plotting code, which the round's decision forbids.

Other vistributions engine defects hit while testing, not worked around (all 0.2.2 fixes):
M8 fractional df truncated (`vdist_t_prob(2, 2.5)` prints 90.8%, `pt(2,2.5)` = 92.13%),
M9 3-decimal quantile rounding (`vdist_normal_perc(.95, 0, .001)` labels 0.002 vs 0.001645),
M10 upper-tail shading (`vdist_binom_perc` upper shades `x >= k`, 0.1503 for tp = .05),
M13 money-scale shading, L4 caption noise (`P(X) <= 1 = ...`) and `p = 0/1` percentile errors.

### M11 / M12 — app-side input domain

* M11: `vdist_binom_prob(10, .3, c(3, 1), "interval")` printed `P(3 <= X <= 1) = -0.233`. The tab now
  validates `Lower <= Upper` first (`shiny::validate(shiny::need(...))` — qualified because
  `jsonlite::validate` masks it once jsonlite is attached).
* M12: the UI declares `min = 1` but a typed value is not clamped; `vdist_chisquare_perc(.95, .1)`
  labelled `P(X < 0) = 95%`. All three chi-square outputs and all three F outputs now validate the
  UI's own minimum (`df >= 1`, `num_df >= 1`, `den_df >= 1`).

## Copied procedures replaced (old local code → export called)

| app | old local code | now calls |
| --- | --- | --- |
| rfm | `prep_segment()` assignment loop (`logic_segments.R:127-145`, last-writer-wins, crashed) | `rfm::rfm_segment()` |
| rfm | `count(segment)` table + `kable()` + `kable_styling()` (`:156-165`) | `rfm::rfm_segment_summary()` + `renderTable` |
| rfm | three median bar charts with `brewer.pal` (`:171-238`) | `rfm::rfm_plot_median_recency/frequency/monetary()` |
| descriptr | `filter_()` string filter (`logic_filter.R:82`) | base subsetting with `match.fun(op)` / `data[[col]]` |
| descriptr + rfm | `eval(parse())` type/date conversion (`logic_transform2.R:113-133`) | `as.Date(x, format=)`, `do.call("as.<type>", ...)` |
| descriptr | `map()`/`as_data_frame()` one-column pickers (5 files) | `vapply(..., drop = FALSE)` |
| descriptr | `select(input$dplyr_selvar)` | `select(all_of(...))` |

No copied descriptr helper exists in `inst/app-descriptr` (the audit's "Copied vs called" table says
"Called, nothing copied"; confirmed by grep). The `freq_cont` copy named in the brief lives in
`inst/app-visualize/helper/freq-cont.R`, which is job D's area. The only `ds_freq_cont` reference in
my folders was the Frequency-II help link, now pointing at `ds_freq_table.html` (the deprecated
`ds_freq_cont` page).

## For job D / Claude

1. **DESCRIPTION:** `vistributions (>= 0.2.2)` in Suggests (H8 cannot be true on 0.2.1);
   `rfm (>= 0.5.1)` (the `recency` argument). The three apps now use `DT::` explicitly
   (`DT` is already declared for the rfm app; the descriptr app already used `renderDT`).
2. **NEWS (user-visible):** descriptive app — Date conversion and column names with spaces in
   Transform; the Filter step works again; Frequency-II uses the selected variable's range;
   iris/single-column data no longer crashes the EDA tabs; ordered factors stay factors; the German
   Credit sample button was removed (the data set is not available). rfm app — Customer Data I and II
   work; segmentation uses `rfm_segment()` (first match wins, segment "1" precedence), the segment
   size table renders, median plots work for any number of segments, the histogram tab offers
   recency/frequency/monetary. vistributions app — reversed binomial intervals and df below the UI
   minimum are refused with a message instead of printing a negative probability or 0.
3. **tests:** move/point `inst/app-*/tests-xpl/` into `tests/testthat/`. The helpers find the app dir
   by walking up from the test directory (or `XPL_APP_DIR`); from `tests/testthat/` set
   `XPL_APP_DIR <- system.file("app-descriptr", package = "xplorerr")` (same for the other two), or
   call `shiny::testServer(system.file(...))` directly. `inst/app-*/tests-xpl/` is copied into the
   installed package as-is, so either move the files or exclude them from `R CMD check` noise.
4. **L3 (undeclared packages)** — I did not touch DESCRIPTION; from my folders the apps need, at
   runtime: shiny, shinyBS, shinythemes, shinycssloaders, DT, dplyr, tibble, magrittr, rlang,
   purrr (rfm only), ggplot2, readxl, haven, readr, jsonlite, tools, lubridate, scales, stringr,
   forcats, and the sibling packages descriptr / rfm / vistributions. **`RColorBrewer` and `knitr`
   are no longer used by the rfm app** (the only `brewer.pal()` and `kable()` calls are gone and I
   removed the two `library()` lines from `inst/app-rfm/server.R`), so they can be dropped from
   Suggests if nothing else needs them. `kableExtra` must not be added.
5. **Release note for H8:** vistributions 0.2.2 must be on CRAN before this xplorerr release claims
   the binomial percentile is fixed; until then the caption at the defaults is false for anyone with
   0.2.1.
6. **Test-harness artefact:** running these tests with `Rscript` evaluates the plot outputs, so R
   opens its default `pdf` device and writes `Rplots.pdf` into the app directory (`inst/app-rfm/`
   while the rfm tests run). It is not part of the app; please add `inst/app-*/Rplots.pdf` (or
   `Rplots.pdf`) to `.gitignore` or run the tests with `grDevices::pdf(NULL)`. I removed the two
   copies that got caught in my commits.

## Deferred / not changed (with one line each)

* `M8`, `M9`, `M10`, `M13`, `L4` — vistributions 0.2.1 engine defects; fixed in 0.2.2, not worked
  around (per the brief).
* `L3` — DESCRIPTION/NAMESPACE: job D.
* rfm "Segment Size"/"Segmentation" require a score to be submitted first; clicking Generate
  Segments with no score still errors (`rfm_segment(NULL)`). Same as before, not in the audit;
  left alone to keep the change narrow.
* `logic_freq_quant.R`'s `submit_part_train_per` observer is inherited scaffold (the descriptr app
  has no train/test split); it now calls the same shared function and is harmless.
* The commented-out `filter_()` block at the end of `logic_filter.R` is left as a comment (code is
  dead), kept to keep the diff small.

## Commands that changed something

* `Rscript -e "install.packages(c('shinyBS','shinythemes','shinycssloaders'), lib='.pkg-xplfxb-tmp/lib')"`
* `Rscript -e "install.packages('vistributions', lib='.pkg-xplfxb-tmp/lib021')"` (0.2.1)
* `R CMD INSTALL -l .pkg-xplfxb-tmp/lib .pkg-xplfxb-tmp/vist022` (0.2.2 from `git archive`
  of `F:/R/Packages/_worktrees/vist-fix-022`)
* `git archive df79783 | tar -x -C .pkg-xplfxb-tmp/old` (before-tree for the failing-test runs)
* `Rscript .pkg-xplfxb-tmp/parsecheck.R` — all 114 R files in the three app folders parse
* the three `test_dir()` runs above, in the new tree and with `XPL_APP_DIR` pointing at the old tree

`R CMD build` / `R CMD check --as-cran` are the package-level checks owned by job D; I did not run
them because this job only edits `inst/app-*`.

## Known limits of the verification

* No browser: slider snap/echo timing is simulated (testServer does not echo `updateSliderInput`);
  the new H5 logic is correct with and without the echo, and the test covers both paths.
* The rfm DT payload cannot be read back from `testServer` (server-side processing); the tests
  assert the reactive the table displays (`comp_rfm_*()$rfm`) against the package, and the segment
  size table is asserted from its rendered HTML.
* Plot outputs are asserted through the ggplot object (captions/medians/titles), not pixels.
