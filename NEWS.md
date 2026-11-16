# xplorerr 0.2.1

This is a patch release that repairs the apps and removes two policy risks.

- The apps now call the exported functions of the sibling packages (descriptr,
  inferr, olsrr, blorr, rfm and vistributions) instead of carrying copies of
  their code, and the bundled sample data is used where it is declared.
- Fixed the tabs that crashed with current CRAN dplyr: the Filter step, the
  base histogram, the single-variable line plot, and the plotly and highcharter
  tabs (two-variable bar, histogram, line, pie, box and scatter).
- Fixed wrong displayed results: the highcharter two-variable bar plot showed
  the transposed table and dropped a row; the base histogram y-axis was scaled
  to the sample size (count mode) or clipped the bars (probability mode); the
  frequency table counted values on a bin edge twice; the highcharter scatter
  fit line did not follow the points; and bar categories became `NA` for
  non-numeric variables.
- Fixed the Transform step for Date conversion and column names with spaces,
  the histogram "Algorithms" option that errored on its default, the
  highcharter pie call to a function that no longer exists, the highcharter
  line labels, and the sample-data button for a dataset that is not bundled.
- `check_suggests()` no longer offers to install packages: it stops with a
  message listing the packages that must be installed.
- `.onAttach()` does no network work and no longer prompts to update the
  package.
- Every package the apps load at run time is declared in `Suggests`, and each
  launcher checks exactly the packages its app loads.
- The package help now gives the current maintainer email, and the unused
  `rbokeh` reference is gone from the README and the app home tab.
- New tests drive the app logic and assert displayed values (histogram
  frequencies and axis limits, bar counts, transform and filter output), and
  the compiled helpers now error cleanly on mismatched input.
- `app_rfm_analysis()` and its help page point to the successor package,
  [shinyrfm](https://github.com/rsquaredacademy/shinyrfm).
- The README and the pkgdown site link to the Rsquared Academy courses.

## From jobs A–C

Placeholder: the fixes made in the other app areas are listed here at merge.

# xplorerr 0.2.0

This is a minor release to fix CRAN note.

# xplorerr 0.1.2

This is a patch release to fix CRAN note about lazy data.

# xplorerr 0.1.1

This is a patch release to fix bugs in the app.

- Check suggested packages ([#14](https://github.com/rsquaredacademy/xplorerr/issues/14))
- Screening error ([#16](https://github.com/rsquaredacademy/xplorerr/issues/16))

# xplorerr 0.1.0

First release
