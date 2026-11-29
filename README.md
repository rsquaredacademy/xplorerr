
<!-- README.md is generated from README.Rmd. Please edit that file -->

# xplorerr

<!-- badges: start -->

[![CRAN
status](https://www.r-pkg.org/badges/version/xplorerr)](https://CRAN.R-project.org/package=xplorerr)
[![R-CMD-check](https://github.com/rsquaredacademy/xplorerr/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/rsquaredacademy/xplorerr/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/rsquaredacademy/xplorerr/branch/develop/graph/badge.svg)](https://app.codecov.io/gh/rsquaredacademy/xplorerr?branch=develop)
<!-- badges: end -->

xplorerr helps analysts explore business data in Shiny apps, with tabs
for summaries, tests, regression and customer value.

## Installation

``` r
# Release version from CRAN
install.packages("xplorerr")

# Development version from GitHub
# install.packages("pak")
pak::pak("rsquaredacademy/xplorerr")
```

## Quick example

Each launcher opens a Shiny app in your browser. Upload a sales,
customer or campaign table, then work through the tabs. The first launch
asks you to install the packages it needs.

### Summarise a column

How do order values vary across stores?

``` r
app_descriptive()
```

Choose a numeric column and the app shows its count, missing values,
mean (average) and median (middle value), with other summary statistics.
The Screen tab lists missing values for every column.

### Fit a sales model

Which factors are linked to order value?

``` r
app_linear_regression()
```

The app fits a straight-line model and reports each predictor’s effect
on order value, with a p-value.

A coefficient is the change in order value for one more unit of a
predictor. A p-value is the chance of a link this strong if none
existed.

### Score customers by value

Which customers deserve the most attention?

``` r
app_rfm_analysis()
```

<figure>
<img src="inst/app-rfm/www/rfm_main.png"
alt="Illustration from the RFM app welcome screen: three groups of shoppers around a laptop with a shopping cart, some happy and carrying cash, one group unhappy." />
<figcaption aria-hidden="true">Illustration from the RFM app welcome
screen: three groups of shoppers around a laptop with a shopping cart,
some happy and carrying cash, one group unhappy.</figcaption>
</figure>

The app scores each customer on recency, frequency and monetary value:
how recently, how often and how much they bought.

Other launchers: `app_logistic_regression()`, `app_inference()`,
`app_vistributions()` and `app_visualizer()`.

## Learn more

- [Documentation site](https://xplorerr.rsquaredacademy.com)
- [NEWS](https://xplorerr.rsquaredacademy.com/news/index.html)

## Getting help and contributing

**Help:** open an
[issue](https://github.com/rsquaredacademy/xplorerr/issues) with a
minimal reproducible example, built with
[reprex](https://reprex.tidyverse.org/).

**Contributing:** read the [contributing
guide](https://github.com/rsquaredacademy/xplorerr/blob/develop/.github/CONTRIBUTING.md).

**Code of Conduct:** Please note that the xplorerr project is released
with a [Contributor Code of
Conduct](https://xplorerr.rsquaredacademy.com/CONDUCT.html). By
contributing to this project, you agree to abide by its terms.

**Citation:** run `citation("xplorerr")`. The [authors
page](https://xplorerr.rsquaredacademy.com/authors.html) lists the
package authors.

<div data-rsa-signup="" data-site="xplorerr.rsquaredacademy.com"
data-privacy-url="https://www.rsquaredacademy.com/privacy-policy.html">

</div>
