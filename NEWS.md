# xplorerr 0.2.2

This patch release fixes the visualizer app for highcharter 12.6.0, at CRAN's
request.

- The highcharts scatter plot and box plot tabs no longer call
  `list_parse2()` and `hcboxplot()`, which highcharter 12.6.0 removed. The
  series data is now built inside the app, so both tabs work with
  highcharter 0.9.5 and 12.6.0 (#58).
- The box plot shows each outlier as its own point; with highcharter 0.9.5,
  repeated outliers in a group were merged into one point.
- The README has a new quick example on customer data, with the RFM app welcome screen shown.

# xplorerr 0.2.1

This is a patch release that repairs the apps and removes two policy risks.

- Each histogram tab scales its axis from its own bins; histogram annotations
  use the histogram controls, and zero custom bar widths use the default width.
- Logistic validation accepts function-term predictors using the submitted
  model's retained training data. Lorenz validation also offers test data.
- Residual versus regressor plots retain the submitted OLS training rows.
  Unsupported Breusch-Pagan variance-predictor combinations show an actionable
  validation message.
- Corrected histogram interval controls with browser string inputs; boolean
  select and radio values are converted before they reach plotting functions.
- OLS tabs accept function terms in model formulas. Box and line axis defaults
  include negative values, and zooming retains the data used for box statistics.
- Invalid numeric/date filters, incomplete ANOVA/Levene groups, missing RFM
  dates and insufficient scatter-fit pairs now show validation messages. Invalid
  RFM resubmissions clear the previous score and plots.
- Grouped box labels omit unused levels, grouped line sizes map the selected
  factor, and all-missing line ranges show validation instead of infinite limits.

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

## App fixes by area

Inference app

- The app calls the inferr (0.3.3 or later) functions instead of carrying
  copies of the tests.
- Fixed wrong or missing results: one-sample t p-values for the `both` and
  `greater` alternatives; the one-proportion alternative; the independent-t
  difference SD and confidence intervals; the Welch p-values; the one-variance
  SD interval; the Levene and Brown-Forsythe labels, N and DF; ANOVA p-values
  (small units, strong separation, text group labels, `x` and `y` columns);
  the chi-square correction and likelihood ratio; the McNemar exact p; the
  paired correlation p; the runs-test N after ties are dropped; Cochran's Q
  for 0/1 data; the two-sided binomial result; the two-sided proportion label;
  and the decimals shown for proportion tests.
- Transform converts Date columns and columns whose names contain spaces.
  Filter works with current dplyr.

Descriptive statistics app

- Transform converts Date columns and column names with spaces, and Filter
  works again.
- Frequency (quantitative) uses the range of the selected variable.
- Single-column data such as `iris` no longer crashes the EDA tabs.
- Ordered factors stay factors.
- The German Credit sample button is gone because the data set is not
  available.

RFM app

- Customer Data I and II work.
- Segmentation uses `rfm_segment()`: the first matching segment wins.
- The segment size table renders, and the median plots work for any number of
  segments.
- The histogram tab offers recency, frequency and monetary.
- Needs rfm 0.5.1 or later.

Distributions app

- A reversed binomial interval, or degrees of freedom below the input
  minimum, now shows a message instead of a negative probability or 0.
- The binomial percentile caption is correct. This needs vistributions 0.2.2
  or later.

Visualizer app

- The ggplot2 pie tab shows the table counts again instead of crashing.
- The ggplot2 scatter "Use Variables" option maps the chosen colour, shape and
  size columns; data without a factor column draws a plain scatter instead of
  crashing, and the pie asks for a factor variable instead of crashing.
- The ggplot2 line tab draws every selected column; with two or more columns it
  no longer repeats the last column for every line.
- The histogram legend uses the X position set on the Legend tab.
- The plotly and highcharter two-variable bar tabs ask for two different
  variables instead of crashing when the same variable is chosen twice.
- The Date format list has no malformed entries, and the sample-data button
  loads the bundled HSB data even when xplorerr is not attached.

Linear and logistic regression apps

- "Use previous model" reuses the model from the last Submit, even after the
  formula box is edited.
- Partitioning honours a changed training fraction. "Use test data" now needs
  a test set instead of silently using the training data.
- The shared Filter and Transform steps work as above.
- Linear regression: Bartlett's test works in the variable, grouped and
  formula modes; the added-variable plot and the residual-versus-new-regressor
  plot work with dropped rows; single-predictor heteroskedasticity variable
  lists are filled again; "Standardized Residual Chart" can be selected.
- Logistic regression: bivariate analysis, multiple-variable WoE, segment
  distribution and two-way segmentation work; training validation works for
  transformed responses.

### Fix round 2 (after the whole-package re-audit)

* The inference app's sample data buttons (Exam, Treatment, MPG, Diamonds) no longer end the session when the app is started from xplorerr.
* The inference app's Transform step offers ordered, logical and POSIXct column types and no longer turns such columns into integer codes.
* Confidence levels, standard deviations, sample sizes, probabilities and McNemar counts in the inference app are checked before the test runs, so an invalid value shows a message instead of Inf/NaN.
* The one-sample t tab fills in the sample mean when the data is approved.
* The two-variance tabs print the two-sided p for the `all` alternative.
* The descriptr app no longer shows empty plot panels on the cross table and qualitative frequency tabs.
* The logistic regression app prints blorr's association figures as percentages (`% Concordant 98.3806` for `am ~ wt + hp` on mtcars) instead of proportions under a `%` label; every value still comes from `blr_regress()`.
* The logistic app's segment distribution and two-way segmentation tables show the factor levels, the selected predictor's name and the two grouping-variable names (not `pred` and integer level codes).
* The RFM app's Generate Segments button shows "Compute an RFM score first." instead of an error when no score exists yet.


* The logistic app's influence, fit and leverage diagnostics hide the delta deviance (DIFDEV) plots for now: blorr 0.3.2 computes DIFDEV incorrectly, and the fix arrives in blorr 0.3.3. The other blorr panels are shown unchanged.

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
