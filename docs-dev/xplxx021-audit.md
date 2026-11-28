# xplorerr 0.2.1 candidate — Codex audit (pkg-xplxx021)

Date: 2026-11-15. AUDIT ONLY; no package fixes or commits made.

Reviewed `task/xplorerr-021` at `0c034fd86991460fa96c91f295a497158a9ebc57`, against base `dd68d2e`. The three `(xpl021)` commits are `c19f7e8`, `d91ba8c`, and `0c034fd`. Read the shared `common-pkgrx.md` first, then the job brief, Phase A plan, builder report, full diff, tests, and relevant app code. No earlier Codex finding report is specified in the brief; the plan says the earlier scheduled xplorerr audit was cancelled. Earlier-finding reruns: not applicable, zero findings supplied.

**Verdict: do not submit this candidate yet.** The clean package check passes, but an independently driven inference tab displays incorrect significance values, and the visualizer histogram fails with current CRAN dplyr. Both defects also reproduce on the base commit; neither was introduced by these three commits. The shared 2026-11-01 rule prohibits submission with a known wrong result. This audit proposes narrow corrections, not a refactor, and makes no fixes.

## Ranked findings

### H1 — High: one-sample t tab prints the wrong significance for two alternatives

Locations: `inst/app-inferr/xpl-output.R:252` and `inst/app-inferr/xpl-output.R:273`; app caller `inst/app-inferr/logic/logic_ttest.R:69`.

Using the app's sample HSB data, select `read`, hypothesized mean 50, alpha 0.05, alternative `both`, and Submit. The actual rendered table says `t = 3.076`, `DF = 199`, **Sig = 0.9988**. `stats::t.test(hsb$read, mu = 50)` gives **p = 0.00239384890**. Choosing `greater` also displays 0.9988, instead of **0.00119692445**. This reverses the practical conclusion at alpha 0.05. The computation stores separate lower, upper, and two-sided probabilities, but both printer branches use `data$p_l`.

Confirmed in a fresh install of the HEAD tarball, in `shiny::testServer()`, with candidate engines and CRAN engines, and with the base app extracted from `git archive dd68d2e`. A separate probe parsed the numeric Sig column, rather than accepting a successful render:

| Data / null mean | Alternative | HEAD displayed | stats reference | Base displayed | Value assertion |
| --- | --- | ---: | ---: | ---: | --- |
| hsb / read / 50 | both | 0.99880 | 0.002393849 | 0.99880 | FAIL |
| hsb / read / 50 | greater | 0.99880 | 0.001196924 | 0.99880 | FAIL |
| hsb / read / 50 | less | 0.99880 | 0.998803076 | 0.99880 | pass |
| mtcars / mpg / 20 | both | 0.53360 | 0.932760641 | 0.53360 | FAIL |
| mtcars / mpg / 20 | greater | 0.53360 | 0.466380320 | 0.53360 | FAIL |
| mtcars / mpg / 20 | less | 0.53360 | 0.533619680 | 0.53360 | pass |

Suggested fix: print `data$p_u` for `greater` and `data$p` for `both`. Add value assertions on the rendered Sig column for all three alternatives, including positive and negative t statistics. Tests that inspect only the internal statistic will miss this defect. The builder's inference smoke action never reached this result.

### M1 — Medium: the visualizer histogram is broken with current CRAN dplyr

Location: `inst/app-visualize/helper/freq-cont.R:30`, called by `inst/app-visualize/logic/logic_hist.R:223`.

Loaded the actual mtcars sample (`descriptr::mtcarz`), preserved its column names and types through transformation, skipped selection/filtering, and selected `mpg` with 10 bins. Reading the histogram output fails with:

```text
`select_()` was deprecated in dplyr 0.7.0 and is now defunct.
Please use `select()` instead.
```

This reproduces with HEAD plus candidate engines, HEAD plus CRAN engines, and the base app. Installed dplyr is 1.2.1; the live CRAN source PACKAGES index also reports 1.2.1. This is an app failure, not missing headless input state. The builder report labels this action only “headless input wiring incomplete” (`docs-dev/xpl021-report.md:141`), so it missed the actual break.

Suggested fix: replace this selection with `dplyr::select(dplyr::all_of(x))`, or an equivalent narrow column extraction, and verify the histogram frequencies and nonempty plot on the sample data. No restructuring is needed.

### M2 — Medium: A1 evidence does not support the blanket smoke-test claim

Locations: `docs-dev/xpl021-report.md:10`, `docs-dev/xpl021-report.md:55`, `docs-dev/xpl021-report.md:146`, `NEWS.md:6`, and `tests/testthat/test-apps.R:6`.

The report discloses that 60/82 actions were not driven. Inspection of its preserved harness establishes additional limitations:

- Transform inputs were supplied as `new_name_1`, while the app reads `paste("new_name_", i)`, e.g. `new_name_ 1`. That loses the intended names and explains several undefined-column errors.
- The RFM orders pass never clicks `submit_rfm_transaction_score`. Reading the heatmap/bar/histogram outputs can therefore render their NULL initial state and be counted as OK without producing an RFM plot.
- Several visualizer input IDs do not match the app's controls. The inference alternative `two.tail` does not match the actual UI choices `both`, `less`, `greater`, `all`.
- The preserved smoke installation in `.xpl021-tmp/lib-cand/xplorerr` is version **0.2.0.9000**, not 0.2.1. This audit installed the actual HEAD tarball into its own library before the decisive reruns.
- The new app tests check bundled files, exported functions, and dataset presence. They do not execute any app action or assert its displayed values. All 36 package assertions pass with H1 and M1 present.

The engine-call pass is useful but cannot establish app wiring or printed-result correctness. The report's limited coverage is disclosed, but “A1: no break” and the NEWS/cran-comments smoke-test wording overstate what it establishes.

Suggested fix: complete the intended app × tab pass using the real control IDs and valid UI choices, press each action, and assert populated results and relevant values. Correct the report, NEWS, and cran-comments to reflect actual coverage and failures. This audit sampled seven tabs; it does not certify the other undriven actions.

### M3 — Medium: cran-comments gives an incorrect reverse-dependency account

Location: `cran-comments.md:38`; related unverified test-environment claims at `cran-comments.md:15`.

The draft says “The single reverse dependency, olsrr” was checked against this release. The live CRAN source package index lists **six** direct reverse dependencies when Depends/Imports/LinkingTo/Suggests are included: **blorr, descriptr, inferr, olsrr, rfm, vistributions**. Reproduced with:

```r
db <- available.packages(repos = "https://cloud.r-project.org",
                         type = "source", filters = list())
tools::package_dependencies("xplorerr", db = db, reverse = TRUE,
  which = c("Depends", "Imports", "LinkingTo", "Suggests"))
```

The checked-in revdep report is dated 2024-10-28 and compares 0.1.2 with 0.2.0; it cannot establish a check against this candidate. The builder report supplies no fresh reverse-dependency check evidence. Likewise, it provides only local Windows check output, not win-builder or Actions results for this candidate. A configured workflow is not evidence of a completed run. No remote CI services were accessed during this audit.

Suggested fix: give the correct dependency count and describe only checks actually performed, with fresh logs if claiming candidate reverse-dependency, win-builder, or CI results. Mark other environments as planned until verified.

### L1 — Low: package help retains the previous maintainer email

Location: `man/xplorerr.Rd:25`, compared with `DESCRIPTION:5`.

The shipped package overview still gives `hebbali.aravind@gmail.com`; DESCRIPTION and the release notes give `aravindhebbali@rsquaredacademy.com`. Suggested fix: refresh the generated maintainer section so installed help agrees with release metadata. This does not affect computation or the check result.

## Independent A1 sample and rerun results

Installed xplorerr 0.2.1 from this audit's clean HEAD tarball into `.xplxx021-tmp/lib`. Reused the builder's candidate engine libraries read-only, verifying the packages actually loaded: olsrr **0.7.1**, blorr **0.3.2**, rfm **0.5.1**. CRAN comparison engines were olsrr **0.7.0**, blorr **0.3.1**, rfm **0.5.0**. Other engines were descriptr **0.6.1**, inferr **0.3.3**, vistributions **0.2.1**; their versions were checked against live CRAN metadata. R was 4.6.1 on Windows 11 x64; shiny was 1.14.0.

Each decisive candidate app case ran in a separate R process with `shiny::testServer()` on the installed app directory. Loaded real sample data, supplied the app's exact dynamic field names, and ran its data pipeline and analysis action. Distribution plots use parameter inputs rather than sample data. Supplied the OLS checkbox/select state required by its unconditional observers. This was a server-level test, not a browser test.

| ID | App / tab and case rerun | Actual candidate output | Comparison / report match | Status |
| --- | --- | --- | --- | --- |
| A1-1 | Descriptive / Summary: HSB, read, Submit | Populated summary; data have 200 rows and mean read 52.23 | Builder marked undriven; actual tab works | OK |
| A1-2 | Linear regression / Regression: sample mtcars, `mpg ~ disp + hp + wt`, Submit | Printed regression; coefficients 37.105505269, -0.000937009, -0.031156551, -3.800890583 | Same coefficients on CRAN olsrr; app result equals a direct candidate engine call. Builder marked undriven | OK |
| A1-3 | Logistic regression / Regression: sample mtcars, `am ~ mpg + disp + hp`, Submit | Printed regression; coefficients -33.8128314, 1.2849763, -0.0654460, 0.1493636 | Same coefficients in CRAN comparison; app result equals a direct candidate engine call. Builder marked undriven | OK |
| A1-4 | Inference / One Sample t: HSB read, mu 50, alpha .05, both, Submit | Rendered t 3.076, df 199, **Sig .9988** | Wrong on candidate and CRAN engines and base; expected .002393849. Builder did not reach it | Still wrong — H1 |
| A1-5 | RFM / Orders score: orders sample, date 2026-11-15, 5/5/5 bins, actual Submit; also read populated heatmap | 995 × 11 score table; score sums R/F/M = **2989/2746/2979** | CRAN **2990/2746/2977**; matches builder's engine numbers. Confirmed real scoring and heatmap state | OK |
| A1-6 | Distributions / Normal probability: mean 0, sd 1, quantile 1.96, lower tail | Nonempty PNG data, 22,314 characters in src; reference probability .9750021 | Same vistributions version; agrees with reported render success | OK |
| A1-7 | Visualizer / Base histogram: actual sample, mpg, 10 bins | Error from defunct `select_()` | Same error on CRAN engines and base; actual app break missed by report | Still broken — M1 |

Totals: **7/7 apps sampled; 5 OK, 1 rendered wrong result, 1 app error**. Six actions rendered, but rendering alone is not a correctness pass. Additional probability probes: 12 comparisons across HEAD/base, with 8 mismatches and 4 matching lower-tail controls, as detailed under H1. No sampled failure was fixed during this audit.

The RFM Date-input concern in the builder's follow-ups was tested at server level with a Date value and passed; this is not a browser roundtrip certification. Its known missing `kable_styling()` dependency and other undriven tabs remain outside this sample, not cleared by it.

### Compact reproduction of the two app defects

With the candidate installed and its dependencies visible:

```r
library(xplorerr)
library(magrittr)
library(dplyr)
app <- system.file("app-inferr", package = "xplorerr")
env <- new.env()
for (f in c("xpl-format.R", "xpl-output.R", "xpl-helpers.R"))
  sys.source(file.path(app, f), envir = env)
env$xpl_os_t_test(hsb, "read", 50, .05, "both")  # Sig .9988
t.test(hsb$read, mu = 50)$p.value               # .002393849

old <- getwd()
setwd(system.file("app-visualize", package = "xplorerr"))
env2 <- new.env()
sys.source("helper/freq-cont.R", envir = env2)
try(env2$freq_cont.default(mtcars, "mpg", 10))  # select_() defunct
setwd(old)
```

These helper reproductions supplement, rather than replace, the actual app reruns above.

## A2 scope and diff review

**Pass for scope.** There are no analytical A2 fixes and no refactor. `R/launch.R` changes only RFM roxygen prose. The only app-source diff is the requested RFM home link. Existing computation, model calls, launch APIs, compiled helpers, and datasets are unchanged. Adding already-used `inferr` to Suggests is a correct dependency declaration. Testthat configuration, release metadata, ignore patterns, tests, and documentation changes are consistent with release preparation. `git diff --check dd68d2e..HEAD` passes.

No new computation regression was identified in the diff or sample. H1 and M1 are inherited defects exposed by this audit; they must not be described as newly introduced engine regressions. The no-refactor decision does not make the shared no-known-wrong-result release rule pass.

## A3 links, tone, and URL audit

**Pass.** The shinyrfm home/help pointer and course resource line are brief and factual. README.Rmd, README.md, and the pkgdown home carry the course link. Site-kit v1.2.0 was already present: template and built home load consent/sign-up assets and GA4 ID `G-2QSPEL5WM6`, and the footer provides opt-out. No stackoverflow.com URL appears in DESCRIPTION, either README, or Rd files.

Fetched every distinct HTTP(S) URL in DESCRIPTION, README.md, README.Rmd, and all Rd files with curl GET, following redirects. All **13/13** returned HTTP 200. Only public link resolution was performed for required GitHub URLs; no GitHub API, gh command, repository mutation, push, or remote CI inspection occurred.

| URL fetched | Final status / redirect |
| --- | --- |
| https://github.com/rsquaredacademy/xplorerr | 200 |
| https://xplorerr.rsquaredacademy.com/ | 200 |
| https://github.com/rsquaredacademy/xplorerr/issues | 200 |
| https://www.r-pkg.org/badges/version/xplorerr | 200 |
| https://cran.r-project.org/package=xplorerr | 200; redirects to `/web/packages/xplorerr/index.html` |
| https://github.com/rsquaredacademy/xplorerr/actions/workflows/R-CMD-check.yaml/badge.svg | 200 |
| https://github.com/rsquaredacademy/xplorerr/actions/workflows/R-CMD-check.yaml | 200 |
| https://www.rsquaredacademy.com/courses/ | 200 |
| https://www.rsquaredacademy.com/privacy-policy.html | 200; redirects to `https://www.rsquaredacademy.com/privacy/` |
| https://github.com/rsquaredacademy/shinyrfm | 200 |
| https://www.spss-tutorials.com/spss-cochran-q-test/ | 200 |
| https://nces.ed.gov/surveys/hsb/ | 200 |
| https://orcid.org/0000-0001-9220-9669 | 200 |

## Clean-archive build, tests, and CRAN check

Heavy commands were run through `bash ~/.claude/bin/heavy-slot.sh pkg-xplxx021 <cmd>`. All audit-created build/install/test scratch lived in `.xplxx021-tmp/`; existing builder scratch was read only. No user-library installations, branch changes, commits, pushes, or other-worktree changes were made.

Built from a fresh `git archive HEAD`, not from the working source tree:

```text
git archive --format=tar --output=.xplxx021-tmp/head.tar HEAD
tar -xf .xplxx021-tmp/head.tar -C .xplxx021-tmp/check/src
# inside the heavy-slot wrapper, with cwd .xplxx021-tmp/check:
R CMD build --no-build-vignettes src
R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
```

Tarball SHA256: `F0B1A7A94C0FB4F127EE99E40860793D89C85916F3C912F6A542551AE45AC971`.

The first check attempt hit inherited `LC_ALL=C.UTF-8` / `LC_CTYPE=C.UTF-8`, which Windows R cannot set; startup warnings caused DESCRIPTION checking to stop (1 error, 1 warning, 1 note). Repeated the same tarball check after setting process-local `LC_ALL`, `LC_CTYPE`, and `LANG` to supported `en_US.UTF-8`. This corrected the environment without changing the package. Final check began 2026-11-15 15:52:22 UTC:

```text
0 errors | 0 warnings | 1 NOTE
* checking CRAN incoming feasibility ... NOTE
Maintainer: 'Aravind Hebbali <aravindhebbali@rsquaredacademy.com>'
New maintainer:
  Aravind Hebbali <aravindhebbali@rsquaredacademy.com>
Old maintainer(s):
  Aravind Hebbali <hebbali.aravind@gmail.com>
* DONE
Status: 1 NOTE
```

Every remaining final check was OK, including examples, compiled code, and tests. Independently ran `NOT_CRAN=true` with `devtools::test()` on the clean archive copy: **FAIL 0, WARN 0, SKIP 0, PASS 36**. The check's installed-package tests likewise report 36 passes. The builder's local check/test counts are reproduced. They do not validate the interactive app computations.

NEWS accurately lists the link and test additions but overstates completed app smoke coverage (M2). The builder report accurately records the RFM score change, local package check counts, and lack of analytical A2 fixes; its no-break conclusion is not established. cran-comments has the correct final local check count but incorrect reverse-dependency information and unevidenced remote-environment claims (M3). The maintainer metadata is inconsistent with generated package help (L1).

The evidence above is self-contained. Cleanup limitation: automatic approval review rejected recursive removal of `.xplxx021-tmp/`, including a native PowerShell `Remove-Item -LiteralPath` command after verifying the absolute directory is inside this worktree and is not a link. Its only stated reason was “blocked by policy.” No alternative deletion mechanism was attempted after that rejection. Scratch therefore remains in the authorized `.xplxx021-tmp/` directory. This report is the only new non-scratch file; it is uncommitted. The branch and tracked package files are unchanged.

## Count by severity

**High: 1; Medium: 3; Low: 1. Total: 5 findings.**

Earlier-audit rerun totals: 0 supplied / 0 applicable. Independent app rerun table: **7 cases; 5 OK, 1 still wrong, 1 still broken; 0 fixed, 0 partly fixed**. Additional HEAD/base probability comparisons: 12, comprising 8 mismatches and 4 matching controls. URL fetches: 13/13 successful. Final package check: 0 errors, 0 warnings, maintainer NOTE only.

**any wrong result left? yes**
