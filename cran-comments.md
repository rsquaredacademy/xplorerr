# xplorerr 0.2.1

This is a patch release. It adds no new features and changes no computation. It
smoke tests all seven apps against the current engine versions (descriptr,
inferr, olsrr, blorr, rfm, vistributions), points `app_rfm_analysis()` to its
successor package `shinyrfm`, links the README and the pkgdown site to the
Rsquared Academy courses, and adds the first tests (the compiled helpers and
the presence of the bundled apps). The maintainer email in `DESCRIPTION` is
now `aravindhebbali@rsquaredacademy.com`, the same maintainer, Aravind Hebbali;
this is the reason for the incoming feasibility note.

## Test environments

* local: Windows 11 x64, R 4.6.1 (2026-06-24 ucrt), Rtools45
* win-builder: R-devel and R-release
* GitHub Actions: ubuntu-latest (devel, release, oldrel-1), windows-latest
  (release), macos-latest (release)

## R CMD check results

0 errors | 0 warnings | 1 note

The single note is the CRAN incoming feasibility check recording the maintainer
email change in `DESCRIPTION`.

The check was run on a tarball built from a clean `git archive HEAD` copy:

```text
R CMD build src
R CMD check --as-cran --no-manual xplorerr_0.2.1.tar.gz
```

The apps are launched with `\dontrun{}` in the examples and are not started by
the check; the app smoke test is described in `docs-dev/xpl021-report.md`.

## Reverse dependencies

The single reverse dependency, `olsrr`, lists xplorerr in `Suggests` and only
uses it to launch the bundled apps; it was checked against this release and
shows no new problems.
