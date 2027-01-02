# Lab: Poisson Regression on Bike Rentals

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 9:22:39 (UTC)

------------------------------------------------------------------------

# Configuring R

Functions from these packages will be used throughout this document:

Show R code

``` downlit
library(conflicted) # check for conflicting function definitions
# printr is not loaded here: it inserts help-file output into markdown output
library(rmarkdown) # Convert R Markdown documents into a variety of formats.
library(pander) # format tables for markdown
library(ggplot2) # graphics
library(ggfortify) # help with graphics
library(dplyr) # manipulate data
library(tibble) # `tibble`s extend `data.frame`s
library(magrittr) # `%>%` and other additional piping tools
library(haven) # import Stata files
library(knitr) # format R output for markdown
library(tidyr) # Tools to help to create tidy data
library(plotly) # interactive graphics
library(dobson) # datasets from Dobson and Barnett 2018
library(parameters) # format model output tables for markdown
library(haven) # import Stata files
library(latex2exp) # use LaTeX in R code (for figures and tables)
library(fs) # filesystem path manipulations
library(survival) # survival analysis
library(survminer) # survival analysis graphics
library(KMsurv) # datasets from Klein and Moeschberger
library(parameters) # format model output tables for
library(webshot2) # convert interactive content to static for pdf
library(forcats) # functions for categorical variables ("factors")
library(stringr) # functions for dealing with strings
library(lubridate) # functions for dealing with dates and times
# Summarizes key information about statistical objects in tidy tibbles
library(broom)
# Provides suite of functions to work with regression model
# `broom::tidy()` tibbles
library(broom.helpers)
```

Here are some R settings I use in this document:

Show R code

``` downlit
rm(list = ls()) # delete any data that's already loaded into R

conflicts_prefer(dplyr::filter)
ggplot2::theme_set(
  ggplot2::theme_bw() +
    # ggplot2::labs(col = "") +
    ggplot2::theme(
      legend.position = "bottom",
      text = ggplot2::element_text(size = 12, family = "serif")
    )
)

knitr::opts_chunk$set(message = FALSE)
# print symbols such as Greek letters in PDF plots
if (knitr::is_latex_output()) knitr::opts_chunk$set(dev = "cairo_pdf")
options(digits = 6)

# In the PDF, `webshot2` screenshots each interactive `plotly` figure
# in headless Chrome.
# The 3D traces (`scatter3d` and `surface`) need WebGL,
# and the build machine has no GPU,
# so without these flags the screenshot shows
# "WebGL is not supported by your browser" in place of the plot.
# The flags let Chrome draw WebGL with the software renderer.
if (knitr::is_latex_output()) {
  default_args <- chromote::default_chrome_args()
  chrome_args <- c(
    default_args,
    "--use-gl=angle",
    "--use-angle=swiftshader",
    "--enable-unsafe-swiftshader"
  )
  chromote::set_chrome_args(chrome_args)
}

panderOptions("big.mark", ",")
pander::panderOptions("table.emphasize.rownames", FALSE)
pander::panderOptions("table.split.table", Inf)
# use the `filter()` function from dplyr() by default
conflicts_prefer(dplyr::filter)
legend_text_size <- 9
run_graphs <- TRUE
```

This lab fits a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) to the number of bikes rented in each hour, and compares it with a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression).

# 1 The data

The `Bikeshare` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `ISLR2` R package hold the number of bikes rented from a bike-sharing program in Washington, D.C., in each of 8,645 hours [\[1, Sec. 4.6.2\]](#ref-james2021islr2e). The exercises use these variables:

- `bikers`: the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), the number of bikes rented in that hour.
- `temp`: the temperature, scaled to run from $0$ to $1$.
- `workingday`: `1` on a working day and `0` otherwise.
- `weathersit`: the weather, one of `clear`, `cloudy/misty`, `light rain/snow`, and `heavy rain/snow`.

## R

Show R code

``` downlit
bikeshare <- tibble::as_tibble(ISLR2::Bikeshare)
# The first rows of the four columns that the exercises use.
bikeshare |>
  dplyr::select(bikers, temp, workingday, weathersit) |>
  head()
```

## Python

The Python code on this page is shown but not run, because this site is rendered without Python. It needs the packages `ISLP`, `matplotlib`, `numpy`, and `statsmodels`.

Show R code

``` python
# Not run: the rme render has no Python environment.
from ISLP import load_data

bikeshare = load_data("Bikeshare")
# The first rows of the four columns that the exercises use.
bikeshare[["bikers", "temp", "workingday", "weathersit"]].head(6)
```

The exercises follow the [Poisson regression](../chapters/count-regression.llms.md#def-poisson-reg) part of the book’s Chapter 4 lab [\[1, Sec. 4.7.7\]](#ref-james2021islr2e). Each solution shows the code in R and in Python. The `R` tab uses the tidyverse. Where R code without the tidyverse is not the same, an `R (base)` tab follows it.

# 2 Summaries and plots of the data

> **NOTE:**
>
> **Exercise 2.1 (The average hourly count of bike rentals)**
>
> The [`Bikeshare` data](#sec-bikeshare-lab) give the number of bikes rented in each of many hours, as `bikers`. A first look at a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) starts with its typical size.
>
> > **TIP:**
> >
> > [`mean()`](https://rdrr.io/r/base/mean.html) in R and the pandas `.mean()` method in Python compute a [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> Compute the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of `bikers`.

> **NOTE:**
>
> *Solution 2.1*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # The sample mean of the hourly counts, from the data loaded above.
> bikers_mean <- mean(bikeshare$bikers)
> round(bikers_mean, 2)
> #> [1] 143.79
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # The sample mean of the hourly counts, from the data loaded above.
> bikers_mean = bikeshare["bikers"].mean()
> bikers_mean.round(2)
> ```
>
> The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of `bikers` is 143.8 bikes per hour. A [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) with no [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) would [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) hourly [count](https://morrison-lab.github.io/sds/data.html#def-count) by this sample mean.

> **NOTE:**
>
> **Exercise 2.2 (The weather with the most rentals)**
>
> The [`Bikeshare` data](#sec-bikeshare-lab) record the weather of each hour as `weathersit`, and the number of bikes rented in that hour as `bikers`. A [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) whose groups have very different [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is a promising one for a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model).
>
> > **TIP:**
> >
> > [`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html) and [`dplyr::summarise()`](https://dplyr.tidyverse.org/reference/summarise.html) in R, [`tapply()`](https://rdrr.io/r/base/tapply.html) in R without the tidyverse, and the `.groupby()` method of a pandas data frame in Python, compute a [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) within each group.
>
> Which value of `weathersit` has the largest [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of `bikers`?

> **NOTE:**
>
> *Solution 2.2*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # The sample mean of the hourly count for each weather, largest first.
> bikers_by_weather <- bikeshare |>
>   dplyr::group_by(weathersit) |>
>   dplyr::summarise(mean_bikers = mean(bikers)) |>
>   dplyr::arrange(dplyr::desc(mean_bikers))
> bikers_by_weather
> ```
>
> ## R (base)
>
> Show R code
>
> ``` downlit
> # The sample mean of the hourly count for each weather, largest first.
> bikers_by_weather_base <- tapply(
>   bikeshare$bikers,
>   bikeshare$weathersit,
>   mean
> )
> bikers_by_weather_base <- sort(bikers_by_weather_base, decreasing = TRUE)
> round(bikers_by_weather_base, 1)
> #>           clear    cloudy/misty light rain/snow heavy rain/snow 
> #>           155.0           135.5            86.4            36.0
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # The sample mean of the hourly count for each weather, largest first.
> weather_means = bikeshare.groupby("weathersit")["bikers"].mean()
> bikers_by_weather = weather_means.sort_values(ascending=False)
> bikers_by_weather.round(1)
> ```
>
> The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of `bikers` is largest for clear hours, at 155 bikes. It is smallest for heavy rain/snow, at 36 bikes, but the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have only one hour of that weather. The next smallest, for light rain/snow hours, is 86.4 bikes. Both of these sample means are far below the largest one, so `weathersit` is a promising [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

> **NOTE:**
>
> **Exercise 2.3 (A histogram of the hourly count)**
>
> The [`Bikeshare` data](#sec-bikeshare-lab) give the number of bikes rented in each of many hours, as `bikers`. A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) shows the shape of the whole set of [counts](https://morrison-lab.github.io/sds/data.html#def-count).
>
> > **TIP:**
> >
> > [`ggplot2::geom_histogram()`](https://ggplot2.tidyverse.org/reference/geom_histogram.html) in R, [`hist()`](https://rdrr.io/r/graphics/hist.html) in R without the tidyverse, and `ax.hist()` from matplotlib in Python draw a [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram).
>
> Draw a [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of `bikers`.

> **NOTE:**
>
> *Solution 2.3*.
>
> ## R
>
> Show R code
>
> ``` downlit
> hours_label <- "Number of hours"
> rentals_label <- "Bikes rented in the hour"
> bikeshare |>
>   ggplot2::ggplot() +
>   ggplot2::aes(x = bikers) +
>   ggplot2::geom_histogram(bins = 30) + # check-unexplained-choices: allow
>   ggplot2::labs(
>     x = rentals_label,
>     y = hours_label
>   )
> ```
>
> [![Histogram of the number of bikes rented per hour. The tallest bars are at the smallest counts, and the bars shrink steadily toward a long thin tail that reaches the largest counts.](poisson-regression-lab_files/figure-html/unnamed-chunk-11-1.png)](poisson-regression-lab_files/figure-html/unnamed-chunk-11-1.png)
>
> ## R (base)
>
> Show R code
>
> ``` downlit
> # 30 bars of the same width, from the smallest count to the largest.
> hours_label <- "Number of hours"
> rentals_label <- "Bikes rented in the hour"
> bikers_range <- range(bikeshare$bikers)
> bikers_breaks <- seq(
>   bikers_range[1],
>   bikers_range[2],
>   length.out = 31 # check-unexplained-choices: allow
> )
> hist(
>   bikeshare$bikers,
>   breaks = bikers_breaks, # check-unexplained-choices: allow
>   main = NULL,
>   xlab = rentals_label,
>   ylab = hours_label
> )
> ```
>
> [![Histogram of the number of bikes rented per hour. The tallest bars are at the smallest counts, and the bars shrink steadily toward a long thin tail that reaches the largest counts.](poisson-regression-lab_files/figure-html/unnamed-chunk-12-1.png)](poisson-regression-lab_files/figure-html/unnamed-chunk-12-1.png)
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> import matplotlib.pyplot as plt
>
> fig, ax = plt.subplots(figsize=(6, 4), layout="constrained")
> ax.hist(bikeshare["bikers"], bins=30)  # check-unexplained-choices: allow
> ax.set_xlabel("Bikes rented in the hour")
> ax.set_ylabel("Number of hours")
> plt.show()
> ```
>
> I chose 30 bars, which is about 288 hours per bar. Far fewer bars would hide the long right tail inside a few wide bars, and far more would leave most bars with only a few hours, so the outline would look ragged.
>
> The [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) is right-skewed: the [sample median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) of `bikers` is 109, below its [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of 143.8. [Counts](https://morrison-lab.github.io/sds/data.html#def-count) cannot be negative, and nothing caps them, which is the situation that a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) is built for.

> **NOTE:**
>
> **Exercise 2.4 (Rentals against temperature)**
>
> The [`Bikeshare` data](#sec-bikeshare-lab) record the scaled temperature of each hour as `temp`, and the number of bikes rented in that hour as `bikers`. A [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) shows how the [counts](https://morrison-lab.github.io/sds/data.html#def-count) change with a numerical [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).
>
> > **TIP:**
> >
> > [`ggplot2::geom_point()`](https://ggplot2.tidyverse.org/reference/geom_point.html) in R, [`plot()`](https://rdrr.io/r/graphics/plot.default.html) in R without the tidyverse, and `ax.scatter()` from matplotlib in Python draw a [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot).
>
> Draw a [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) of `bikers` against `temp`.

> **NOTE:**
>
> *Solution 2.4*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # Small, faint points, because thousands of hours overlap.
> temperature_label <- "Temperature (scaled to 0 to 1)"
> rentals_label <- "Bikes rented in the hour"
> bikeshare |>
>   ggplot2::ggplot() +
>   ggplot2::aes(
>     x = temp,
>     y = bikers
>   ) +
>   ggplot2::geom_point(
>     size = 0.5,
>     alpha = 0.3
>   ) +
>   ggplot2::labs(
>     x = temperature_label,
>     y = rentals_label
>   )
> ```
>
> [![Scatterplot of the number of bikes rented in an hour against the temperature. The points drift upward from left to right, and the points spread more at warm temperatures than at cold ones.](poisson-regression-lab_files/figure-html/unnamed-chunk-15-1.png)](poisson-regression-lab_files/figure-html/unnamed-chunk-15-1.png)
>
> ## R (base)
>
> Show R code
>
> ``` downlit
> # Small, faint points, because thousands of hours overlap.
> temperature_label <- "Temperature (scaled to 0 to 1)"
> rentals_label <- "Bikes rented in the hour"
> faint_black <- grDevices::adjustcolor("black", alpha.f = 0.3)
> plot(
>   bikeshare$temp,
>   bikeshare$bikers,
>   pch = 16,
>   cex = 0.3,
>   col = faint_black,
>   xlab = temperature_label,
>   ylab = rentals_label
> )
> ```
>
> [![Scatterplot of the number of bikes rented in an hour against the temperature. The points drift upward from left to right, and the points spread more at warm temperatures than at cold ones.](poisson-regression-lab_files/figure-html/unnamed-chunk-16-1.png)](poisson-regression-lab_files/figure-html/unnamed-chunk-16-1.png)
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # Small, faint points, because thousands of hours overlap.
> fig, ax = plt.subplots(figsize=(6, 4), layout="constrained")
> ax.scatter(bikeshare["temp"], bikeshare["bikers"], s=4, alpha=0.3)
> ax.set_xlabel("Temperature (scaled to 0 to 1)")
> ax.set_ylabel("Bikes rented in the hour")
> plt.show()
> ```
>
> The [counts](https://morrison-lab.github.io/sds/data.html#def-count) rise with the temperature, with [sample correlation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-pearson-r) 0.45. The spread of the counts grows with their size. A [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) allows for that growth, because the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) variable is the same as its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

# 3 Fit and use the model

> **NOTE:**
>
> **Exercise 3.1 (Fit a Poisson regression to bike rentals)**
>
> The [`Bikeshare` data](#sec-bikeshare-lab) give the number of bikes rented in each of many hours. Each [count](https://morrison-lab.github.io/sds/data.html#def-count) covers one hour, so every count has the same [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure). Consider a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) of the hourly count `bikers` on the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) `temp`, `workingday`, and `weathersit`, with `clear` as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) of `weathersit`.
>
> > **TIP:**
> >
> > In R, [`glm()`](https://rdrr.io/r/stats/glm.html) with `family = "poisson"` [fits](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the model. In Python, the `statsmodels` function `smf.glm()` fits it with `family=sm.families.Poisson()`. Both code `weathersit` as one [dummy variable](https://morrison-lab.github.io/sds/data.html#def-dummy-variable) for each [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) except the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level).
>
> [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of each [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in the model.

> **NOTE:**
>
> *Solution 3.1*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # `clear` is the first level of weathersit,
> # so glm() uses it as the reference level.
> # Poisson regression of the hourly count on the three covariates.
> poisson_fit <- glm(
>   bikers ~ temp + workingday + weathersit,
>   family = "poisson",
>   data = bikeshare
> )
> pois_coef <- coef(poisson_fit)
> poisson_fit |>
>   parameters::parameters() |>
>   parameters::print_md()
> ```
>
> > **NOTE:**
> >
> > | Parameter | Log-Mean | SE | 95% CI | z | p |
> > |:---|:--:|:--:|:--:|:--:|:--:|
> > | (Intercept) | 3.89 | 3.23e-03 | (3.88, 3.89) | 1202.49 | \< .001 |
> > | temp | 2.13 | 4.79e-03 | (2.12, 2.14) | 444.59 | \< .001 |
> > | workingday | -8.89e-03 | 1.94e-03 | (-0.01, -5.08e-03) | -4.57 | \< .001 |
> > | weathersit (cloudy/misty) | -0.04 | 2.13e-03 | (-0.05, -0.04) | -19.81 | \< .001 |
> > | weathersit (light rain/snow) | -0.43 | 4.02e-03 | (-0.44, -0.42) | -107.41 | \< .001 |
> > | weathersit (heavy rain/snow) | -0.76 | 0.17 | (-1.11, -0.45) | -4.57 | \< .001 |
> >
> > Table 3.1: Poisson regression of the hourly number of bikes rented on temperature, working day, and weather
>
> ## R (base)
>
> Show R code
>
> ``` downlit
> # `clear` is the first level of weathersit,
> # so glm() uses it as the reference level.
> # Poisson regression of the hourly count on the three covariates.
> pois_base <- glm(
>   bikers ~ temp + workingday + weathersit,
>   family = "poisson",
>   data = bikeshare
> )
> pois_base_summary <- summary(pois_base)
> round(pois_base_summary$coefficients, 3)
> #>                           Estimate Std. Error  z value Pr(>|z|)
> #> (Intercept)                  3.885      0.003 1202.490        0
> #> temp                         2.129      0.005  444.587        0
> #> workingday                  -0.009      0.002   -4.574        0
> #> weathersitcloudy/misty      -0.042      0.002  -19.805        0
> #> weathersitlight rain/snow   -0.432      0.004 -107.412        0
> #> weathersitheavy rain/snow   -0.761      0.167   -4.566        0
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> import statsmodels.api as sm
> import statsmodels.formula.api as smf
>
> poisson_family = sm.families.Poisson()
> # Poisson regression of the hourly count on the three covariates,
> # with `clear` as the reference level of weathersit.
> poisson_fit = smf.glm(
>     "bikers ~ temp + workingday + C(weathersit, Treatment('clear'))",
>     data=bikeshare,
>     family=poisson_family,
> ).fit()
> poisson_fit.params.round(3)
> ```
>
> [Table 3.1](#tbl-bikeshare-fit) shows the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate). The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of `temp` is 2.13, a positive number, so the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) of the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) rises with the temperature.
>
> The [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) in the table are far too small, because they assume that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of each [count](https://morrison-lab.github.io/sds/data.html#def-count) equals its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation). [The estimated dispersion](../chapters/overdispersion-excess-zeros.llms.md#def-pearson-dispersion) is 95 instead of 1. [Quasipoisson regression](../chapters/overdispersion-excess-zeros.llms.md#def-quasipoisson) multiplies each standard error by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of that number, 9.7. For `workingday`, this correction moves the [z-statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) from -4.6 to -0.5. So the small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of `workingday` in the table is not [evidence](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) that rentals depend on whether the day is a working day.

> **NOTE:**
>
> **Exercise 3.2 (Interpret the temperature coefficient)**
>
> Use the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) of [Exercise 3.1](#exr-bikeshare-fit). Consider two hours with the same `workingday` and `weathersit`, one with `temp` $0.1$ higher than the other.
>
> > **TIP:**
> >
> > The [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) of [Exercise 3.1](#exr-bikeshare-fit) has no [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) or transformations involving `temp`, so [Theorem: Rate ratios in Poisson regression](../chapters/count-regression.llms.md#thm-poisson-rate-ratio) applies.
>
> [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) comparing the warmer hour with the cooler one.

> **NOTE:**
>
> *Solution 3.2*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # The rate ratio for a 0.1 rise in temp is exp(0.1 * coefficient of temp).
> rate_ratio <- exp(0.1 * pois_coef[["temp"]])
> round(rate_ratio, 3)
> #> [1] 1.237
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> import numpy as np
>
> # The rate ratio for a 0.1 rise in temp is exp(0.1 * coefficient of temp).
> rate_ratio = np.exp(0.1 * poisson_fit.params["temp"])
> rate_ratio.round(3)
> ```
>
> In [Theorem: Rate ratios in Poisson regression](../chapters/count-regression.llms.md#thm-poisson-rate-ratio), the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two values of `temp` is $0.1$, so the [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) is ${\operatorname{exp}\mathopen{}\left\{0.1 \beta_{\text{temp}}\right\}\mathclose{}}$, and its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is ${\operatorname{exp}\mathopen{}\left\{0.1 \hat{\beta}_{\text{temp}}\right\}\mathclose{}}$. That estimate is 1.24, so the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) of the warmer hour is about 1.24 times that of the cooler hour.

> **NOTE:**
>
> **Exercise 3.3 (Compare with linear regression)**
>
> Consider a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of `bikers` on the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) as the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) of [Exercise 3.1](#exr-bikeshare-fit). A [count](https://morrison-lab.github.io/sds/data.html#def-count) is never negative.
>
> > **TIP:**
> >
> > [`lm()`](https://rdrr.io/r/stats/lm.html) in R and `smf.ols()` in Python [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression). [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) in R returns the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of a model, and the `fittedvalues` attribute of a `statsmodels` fit holds them in Python.
>
> Count the hours with a negative [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) under each of the two [fitted models](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).

> **NOTE:**
>
> *Solution 3.3*.
>
> ## R
>
> Show R code
>
> ``` downlit
> # Linear regression on the same covariates as the Poisson model.
> linear_fit <- lm(bikers ~ temp + workingday + weathersit, data = bikeshare)
>
> # Count the hours whose fitted value is below zero, for each model.
> fitted_linear <- fitted(linear_fit)
> fitted_poisson <- fitted(poisson_fit)
> n_negative_linear <- sum(fitted_linear < 0)
> n_negative_poisson <- sum(fitted_poisson < 0)
> c(
>   linear = n_negative_linear,
>   poisson = n_negative_poisson
> )
> #>  linear poisson 
> #>      20       0
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # Linear regression on the same covariates as the Poisson model.
> linear_fit = smf.ols(
>     "bikers ~ temp + workingday + C(weathersit, Treatment('clear'))",
>     data=bikeshare,
> ).fit()
>
> # Count the hours whose fitted value is below zero, for each model.
> n_negative_linear = (linear_fit.fittedvalues < 0).sum()
> n_negative_poisson = (poisson_fit.fittedvalues < 0).sum()
> {"linear": n_negative_linear, "poisson": n_negative_poisson}
> ```
>
> The [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) gives a negative [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) for 20 hours, which is impossible for the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a [count](https://morrison-lab.github.io/sds/data.html#def-count).
>
> The [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) gives no negative fitted value, because its [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function), and the exponential function takes only positive values.

Back to top

## References

\[1\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).
