# Generalized Additive Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 18:05:28 (UTC)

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

# 1 Motivation: beyond the linear predictor

Adapted from James et al. [\[1, Ch. 7\]](#ref-james2021islr2e) and Wood [\[2, Ch. 1\]](#ref-wood2017generalized).

So far, most [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) in this book have assumed that each [continuous predictor](https://morrison-lab.github.io/sds/data.html#def-continuous-var) enters the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) through a single [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

$${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}} = \beta_0 + \beta_1 x_1 + \beta_2 x_2 + \cdots + \beta_p x_p \tag{1.1}$$

In such a model, the effect of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is monotone, that is, it has the same direction at all of its values:

- **If** $\beta_j > 0$, raising $x_j$ always increases the linear predictor.
- **If** $\beta_j < 0$, raising $x_j$ always decreases the linear predictor.
- **If** $\beta_j = 0$, $x_j$ has no effect.

[Example 1.1](#exm-age-mortality), [Example 1.2](#exm-bmi-mortality), and [Example 1.3](#exm-temperature-mortality) show [exposures](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that do not behave that way.

> **NOTE:**
>
> **Example 1.1 (Age and all-cause mortality)** All-cause mortality is U-shaped in age [\[3\]](#ref-me4). [Figure 1.1](#fig-age-mortality) draws the [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) for US females in 2004. They fall from birth to about age 10, stay below 1 death per 1,000 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) until the mid-30s, and then rise steeply through old age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > us_females <- survival::survexp.us[, "female", "2004"]
> > us_mortality <- tibble::tibble(
> >   age = 0:109,
> >   deaths_per_1000 = us_females * 365.25 * 1000
> > )
> > us_mortality |>
> >   dplyr::filter(age <= 100) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = age, y = deaths_per_1000) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::scale_y_log10() +
> >   ggplot2::labs(
> >     x = "Age (years)",
> >     y = "Deaths per 1,000 person-years"
> >   )
> > ```
> >
> > [![One curve of yearly deaths per 1,000 people against age, on a log scale. It falls from about 6 at age 0 to about 0.1 at age 10, climbs back to about 6 near age 57, and passes 100 before age 90.](generalized-additive-models_files/figure-revealjs/age-mortality-plot-1.png)](generalized-additive-models_files/figure-revealjs/age-mortality-plot-1.png "Figure 1.1: All-cause mortality rates by age for US females in 2004, with a logarithmic vertical axis, from the survexp.us table in the survival package.")
> >
> > Figure 1.1: All-cause mortality [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) by age for US females in 2004, with a [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) vertical axis, from the `survexp.us` table in the `survival` package.
>
> A model that is linear in age gives the falling part and the rising part the same [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), so it misrepresents the mortality rate at both ends.

> **NOTE:**
>
> **Example 1.2 (BMI and mortality)**
>
> Curves of mortality against body mass index (BMI) are J-shaped or U-shaped: very low and very high BMI both carry excess [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). In a meta-analysis of cohort studies, the lowest risk was at a BMI of 23 to 24 kg/m$^2$ among people who never smoked, and at 20 to 22 kg/m$^2$ in the studies of never smokers that followed them for at least 20 years [\[4\]](#ref-aune2016bmi).
>
> A straight line cannot fall and then rise. A [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) can, but it is equally steep on both sides of its [minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum), so it misses that a J-shaped curve is steeper on one side.

> **NOTE:**
>
> **Example 1.3 (Outdoor temperature and daily mortality)**
>
> Studies of daily deaths and daily temperature show a smooth nonlinear relationship: both very cold and very hot days raise mortality in the short term, with an optimum temperature in between. In a study of 384 locations in 13 countries, the optimum was near the 60th percentile of the local temperatures in tropical areas and near the 80th to 90th percentile in temperate areas [\[5\]](#ref-gasparrini2015mortality). No single linear term can describe such a curve.

In all three examples, the relationship between the exposure and mortality is smooth but not monotone. We need a [regression framework](../chapters/Intro-to-GLMs.llms.md#def-regression-model) that lets the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) depend on a continuous predictor through an arbitrary [smooth function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function). The framework should keep the [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function), [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik), and inference of a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm).

**Generalized additive models** (GAMs) provide exactly this. A GAM starts from the linear predictor in [Equation 1.1](#eq-gam-motivation-glm), which is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of one term per predictor:

$${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}} = \beta_0 + \sum_{j=1}^{p} \beta_j x_j \tag{1.2}$$

It replaces each term $\beta_j x_j$ with a smooth function $f_j$ of that predictor:

$${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}} = \beta_0 + \sum_{j=1}^{p} f_j(x_j) \tag{1.3}$$

Each $f_j$ is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) nonparametrically from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The linear predictor remains additive across predictors (so each predictor’s contribution is still interpretable on its own), but the shape of each $f_j$ is no longer constrained to be linear.

The rest of this chapter builds up to GAMs in stages:

1.  **Polynomial regression** and **step functions** — the simplest ways to introduce nonlinearity, useful but limited.
2.  **Basis functions** — the general framework that polynomial and step expansions both fit into, and the route to splines.
3.  **[Regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline)** and **[smoothing splines](#def-smoothing-spline)** — the smooth terms in `mgcv` are versions of these [\[6\]](#ref-wood2026mgcv).
4.  **Local regression (LOESS)** — an alternative smoother family.
5.  **GAMs** — sums of smooth functions, which `mgcv` fits by penalized likelihood with automatic smoothness selection.

We’ll fit GAMs in R using the `mgcv` package [\[2\]](#ref-wood2017generalized), which implements the modern penalized-regression approach with automatic smoothness selection via REML or GCV.

# 2 Polynomial regression

Adapted from James et al. [\[1, pp. 290–292\]](#ref-james2021islr2e).

The simplest way to allow a nonlinear effect of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ is to extend the [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) by including [powers](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of $X$ as additional predictors.

> **NOTE:**
>
> **Definition 2.1 (Polynomial regression)**
>
> For a [continuous predictor](https://morrison-lab.github.io/sds/data.html#def-continuous-var) $X$ and an [integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers) $d \ge 1$, the **polynomial regression model** of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) $d$ is a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) whose [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) are the first $d$ [powers](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of $X$ [\[1, Sec. 7.1\]](#ref-james2021islr2e), [\[7\]](#ref-wikipedia_polynomial_regression):
>
> $$y_{i}= \beta_0 + \beta_1 x_{i}+ \beta_2 x_{i}^2 + \cdots + \beta_d x_{i}^d + \varepsilon_i \tag{2.1}$$
>
> The [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) terms are $\varepsilon_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$.

> **NOTE:**
>
> **Example 2.1 (Quadratic fit to a U-shaped exposure)**
>
> Let $X$ be body mass index (BMI), and let $Y= 1$ if a person dies. A model for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logit-fn) of death can use a [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) 2:
>
> $${\operatorname{logit}\mathopen{}\left\{{{\Pr\mathopen{}\left(Y= 1 \mid X= x\right)\mathclose{}}}\right\}\mathclose{}} = \beta_0 + \beta_1 x+ \beta_2 x^2 \tag{2.2}$$
>
> If $\beta_2 > 0$, this curve is a [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola) that opens upward, which is a U-shape. The curve is lowest where the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is zero:
>
> $$\begin{aligned}
> \beta_1 + 2 \beta_2 x&= 0
> && \text{(set the derivative to zero)}
> \\
> 2 \beta_2 x&= -\beta_1
> && \text{(subtract } \beta_1 \text{ from both sides)}
> \\
> x&= -\frac{\beta_1}{2 \beta_2}
> && \text{(divide both sides by } 2 \beta_2 \text{)}
> \end{aligned}
> \tag{2.3}$$
>
> So the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of death is lowest at a BMI of $-\beta_1 / (2 \beta_2)$.
>
> A [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) is the lowest-degree polynomial that can fall and then rise, so it is a natural model to try after a straight line.

> **NOTE:**
>
> *Remark 2.1* (Polynomial regression is linear in the coefficients). [Polynomial regression](#def-polynomial-regression) is still a [*linear* regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) in the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0, \ldots, \beta_d$. The nonlinearity is in the transformations $x_{i}^k$ of the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), which we choose ahead of time, not in the relationship between the coefficients and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). So everything we know about [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimate), inference, and [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) for [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) applies directly, including [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error), and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 2.1 Limitations of polynomial regression

[Polynomials](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) are convenient but have four limitations:

- **Global behavior:** each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_k$ changes the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) at every value of $X$. A polynomial of high [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) “can become overly flexible and can take on some very strange shapes”, especially near the two ends of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, p. 290\]](#ref-james2021islr2e).
- **One degree for every value of** $X$: a relationship can change direction often in one region and seldom in another. A polynomial of low degree misses some of the changes in the first region, and a polynomial of high degree can add false ones in the second.
- **Unstable choice of degree:** one more degree changes every fitted value. [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) can choose very different degrees in similar [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), as [Example 2.3](#exm-polynomial-degree-bootstrap) shows.
- **Unreliable [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) outside the data:** as $\mathopen{}\left|x\right|\mathclose{}$ grows, the term of highest degree grows faster than every other term. In a model of degree 4, the prediction grows or falls like $x^4$. [Example 2.2](#exm-polynomial-extrapolation) shows the effect on two predictions.

> **NOTE:**
>
> **Example 2.2 (Polynomials that agree inside the data can disagree outside them)** We fit [polynomial regression models](#def-polynomial-regression) of six [degrees](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) to serum cholesterol against age in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), where every man is between 39 and 59 years old. We then [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the mean cholesterol at age 50 and at age 65:
>
> Show R code
>
> ``` downlit
> fit_age_polynomial <- function(degree) {
>   lm(chol ~ poly(age, degree), data = wcgs)
> }
> polynomial_degrees <- c(1, 2, 3, 4, 6, 10)
> polynomial_fits <- purrr::map(polynomial_degrees, fit_age_polynomial)
>
> age_inside_and_outside <- c(50, 65)
> two_ages <- data.frame(age = age_inside_and_outside)
> predict_two_ages <- function(fit) {
>   two_predictions <- predict(fit, two_ages)
>   names(two_predictions) <- c("Age 50", "Age 65")
>   two_predictions
> }
> polynomial_predictions <- polynomial_fits |>
>   purrr::map(predict_two_ages) |>
>   purrr::reduce(rbind)
> rownames(polynomial_predictions) <- paste("Degree", polynomial_degrees)
> round(polynomial_predictions)
> #>           Age 50 Age 65
> #> Degree 1     229    240
> #> Degree 2     230    231
> #> Degree 3     231    207
> #> Degree 4     231    217
> #> Degree 6     231    783
> #> Degree 10    233  71718
> ```
>
> - **Inside the data, at age 50:** the six [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) are within 5 mg/dL of each other.
> - **Outside the data, at age 65:** the first four predictions run from 207 to 240 mg/dL, and the predictions of degrees 6 and 10 are larger than the cholesterol of every man in the data.
>
> The [AICs](https://morrison-lab.github.io/sds/model-validation.html#def-aic) of the six models [differ by](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) less than 5, so in this example the fit inside the data does not warn us about the predictions outside them.
>
> [Figure 2.1](#fig-polynomial-extrapolation) shows the six curves.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_values <- seq(39, 65, length.out = 261)
> > age_grid <- data.frame(age = age_values)
> > curve_of_degree <- function(fit, degree) {
> >   age_grid |>
> >     dplyr::mutate(chol = predict(fit, age_grid), degree = factor(degree))
> > }
> > polynomial_curves <- purrr::map2(
> >   polynomial_fits,
> >   polynomial_degrees,
> >   curve_of_degree
> > ) |>
> >   purrr::list_rbind()
> > chol_limits <- c(200, 300)
> > ggplot(polynomial_curves) +
> >   aes(x = age, y = chol, color = degree, linetype = degree) +
> >   annotate(
> >     "rect",
> >     xmin = 39,
> >     xmax = 59,
> >     ymin = -Inf,
> >     ymax = Inf,
> >     alpha = 0.15
> >   ) +
> >   geom_line(linewidth = 1) +
> >   coord_cartesian(ylim = chol_limits) +
> >   labs(
> >     x = "Age (years)",
> >     y = "Mean cholesterol (mg/dL)",
> >     color = "Degree",
> >     linetype = "Degree"
> >   )
> > ```
> >
> > [![Six curves of mean cholesterol against age, with the range of the data, 39 to 59 years, shaded. Inside the shaded range all six curves stay between about 215 and 237 mg/dL, and degree 10 has the most bends. After age 59 they separate: degree 1 keeps rising, degree 2 stays level, degrees 3 and 4 fall, and degrees 6 and 10 leave the top of the plot before age 62.](generalized-additive-models_files/figure-revealjs/polynomial-extrapolation-curves-1.png)](generalized-additive-models_files/figure-revealjs/polynomial-extrapolation-curves-1.png "Figure 2.1: Estimated mean serum cholesterol against age, for polynomials of six degrees. The shaded region holds every age in the data.")
> >
> > Figure 2.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) serum cholesterol against age, for [polynomials](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) of six [degrees](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree). The shaded region holds every age in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Example 2.3 (AIC chooses many different degrees across bootstrap samples)**
>
> We draw 200 [bootstrap samples](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample) of the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). In each one, we fit [polynomials](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) 1 to 8 to serum cholesterol against age, and choose the degree with the smallest [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic):
>
> Show R code
>
> ``` downlit
> n_bootstrap <- 200
> candidate_degrees <- 1:8
> n_men <- nrow(wcgs)
> best_degree <- function(sample_index) {
>   chosen_rows <- sample.int(n_men, replace = TRUE)
>   bootstrap_data <- wcgs[chosen_rows, ]
>   aic_of_degree <- function(degree) {
>     lm(chol ~ poly(age, degree), data = bootstrap_data) |> AIC()
>   }
>   candidate_degrees |>
>     purrr::map_dbl(aic_of_degree) |>
>     which.min()
> }
> set.seed(204)
> chosen_degrees <- seq_len(n_bootstrap) |>
>   purrr::map_int(best_degree) |>
>   factor(levels = candidate_degrees)
> table(chosen_degrees)
> #> chosen_degrees
> #>  1  2  3  4  5  6  7  8 
> #> 35 22 29  3  7 12 59 33
> ```
>
> Every degree is chosen at least once, and no degree is chosen in half of the bootstrap samples.

Polynomials that pass through every [point](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) also oscillate near the ends of the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), when the degree is high and the points are equally spaced. This behavior is called Runge’s phenomenon [\[8\]](#ref-wikipedia_runge_phenomenon).

“Generally speaking, it is unusual to use $d$ greater than 3 or 4” for the degree $d$ [\[1, p. 290\]](#ref-james2021islr2e). [Regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) often work better than [polynomial regression](#def-polynomial-regression), because they become more flexible through more [knots](#def-knot) instead of a higher degree [\[1, p. 300\]](#ref-james2021islr2e).

## 2.2 Polynomial regression in R

In R, polynomial regression is fit by including `poly(x, degree)` in the formula:

Show R code

``` downlit
# Serum cholesterol (mg/dL) against age in the WCGS cohort.
# Naive polynomial: raw powers age, age^2, age^3
lm(chol ~ age + I(age^2) + I(age^3), data = wcgs)
#> 
#> Call:
#> lm(formula = chol ~ age + I(age^2) + I(age^3), data = wcgs)
#> 
#> Coefficients:
#> (Intercept)          age     I(age^2)     I(age^3)  
#>   856.39147    -42.76757      0.94123     -0.00672

# Orthogonal polynomial: same fitted values, better-conditioned design
lm(chol ~ poly(age, 3), data = wcgs)
#> 
#> Call:
#> lm(formula = chol ~ poly(age, 3), data = wcgs)
#> 
#> Coefficients:
#>   (Intercept)  poly(age, 3)1  poly(age, 3)2  poly(age, 3)3  
#>         226.2          221.5          -51.4          -59.8
```

The two parameterizations produce identical fitted values $\hat{y}_i$ and identical hypothesis tests of “is the polynomial nonzero”, but differ in the interpretation of individual $\hat{\beta}_k$ coefficients:

- `x + I(x^2) + I(x^3)` uses **raw powers**. Coefficients are tightly correlated (the columns of the design matrix are not orthogonal), so the individual $t$-statistic on $\hat{\beta}_2$, say, is hard to interpret on its own.
- `poly(x, 3)` uses an **orthogonal basis** that decorrelates the columns. In a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with no other [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), the $t$-statistic of each coefficient now tests whether that [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) improves the fit, given the terms of [lower](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) degree.

For prediction (the fitted curve), both parameterizations are equivalent — but the orthogonal form has better numerical conditioning and is the default we recommend.

# 3 Step functions

Adapted from James et al. [\[1, pp. 292–294\]](#ref-james2021islr2e).

**Step functions** are the opposite extreme from polynomials: instead of letting the response depend smoothly on $X$, they cut the range of $X$ into bins and fit a separate constant within each bin. The fit is piecewise-constant — a staircase rather than a curve.

> **NOTE:**
>
> **Definition 3.1 (Cutpoint)**
>
> A **cutpoint** is a value $c$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ at which the [range of](https://morrison-lab.github.io/pds/random-variables.html#def-range) $X$ is cut into separate [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) [\[9\]](#ref-wiktionary_cutpoint).

> **NOTE:**
>
> **Example 3.1 (Two cutpoints on BMI)** For body mass index (BMI) in $\text{kg}/\text{m}^2$, take the two [cutpoints](#def-cutpoint) $c_1 = 25$ and $c_2 = 30$. These cutpoints cut the BMI axis into three [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin): BMI up to 25, BMI above 25 up to 30, and BMI above 30. A BMI of exactly 25 falls in the first bin, because each bin includes its upper cutpoint, where it has one.

> **NOTE:**
>
> **Definition 3.2 (Bin indicator)**
>
> Take $K$ [cutpoints](#def-cutpoint) $c_1, c_2, \ldots, c_K$ in increasing order in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. They produce $K+1$ [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin): $(-\infty, c_1]$, $(c_1, c_2]$, …, $(c_K, \infty)$. Let $c_0 = -\infty$ and $c_{K+1} = \infty$. For each $k$ from 1 to $K+1$, the **bin indicator** of bin $k$ is the [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) that equals 1 when $X$ is in that bin, and 0 otherwise [\[1, pp. 292–293\]](#ref-james2021islr2e):
>
> $$C_k(X) \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(X\in (c_{k-1}, c_k]\right)\mathclose{}} \tag{3.1}$$

> **NOTE:**
>
> **Example 3.2 (Bin indicators for BMI)** The [cutpoints](#def-cutpoint) 25 and 30 of [Example 3.1](#exm-cutpoint) produce three [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) of BMI, so there are three [bin indicators](#def-bin-indicator). [Figure 3.1](#fig-bin-indicator) [graphs](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) each one as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of BMI. At a BMI of 27, the second [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is 1 and the other two are 0. The vertical axis has breaks only at 0 and 1, because an indicator takes no other value.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bmi_bins <- tibble::tribble(
> >   ~bin, ~lower, ~upper,
> >   1, 15, 25,
> >   2, 25, 30,
> >   3, 30, 40
> > )
> > bmi_indicators <- data.frame(indicator = 1:3)
> > bmi_segments <- dplyr::cross_join(bmi_bins, bmi_indicators)
> > bmi_segments$value <- as.integer(bmi_segments$bin == bmi_segments$indicator)
> > bmi_segments$panel <- paste("Bin", bmi_segments$indicator)
> > ggplot(bmi_segments) +
> >   aes(x = lower, xend = upper, y = value, yend = value) +
> >   geom_segment(linewidth = 1.2) +
> >   facet_wrap(vars(panel), ncol = 1) +
> >   scale_y_continuous(breaks = 0:1) +
> >   labs(x = "BMI (kg/m²)", y = "Bin indicator")
> > ```
> >
> > [![Three stacked panels graph the three bin indicators against BMI from 15 to 40. The first is 1 up to a BMI of 25 and 0 after it. The second is 1 between 25 and 30 and 0 elsewhere. The third is 0 up to 30 and 1 after it. At every BMI, one of the three is 1.](generalized-additive-models_files/figure-revealjs/bin-indicator-plot-1.png)](generalized-additive-models_files/figure-revealjs/bin-indicator-plot-1.png "Figure 3.1: The three bin indicators for the BMI cutpoints 25 and 30")
> >
> > Figure 3.1: The three [bin indicators](#def-bin-indicator) for the BMI [cutpoints](#def-cutpoint) 25 and 30

> **NOTE:**
>
> **Theorem 3.1 (The bin indicators sum to 1)** For every value of $X$, the $K+1$ [bin indicators](#def-bin-indicator) [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 1:
>
> $$\sum_{k=1}^{K+1} C_k(X) = 1 \tag{3.2}$$

> **NOTE:**
>
> *Proof*. The [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) of [Definition 3.2](#def-bin-indicator) do not overlap, and together they hold every number. So $X$ is in exactly one bin. Call it bin $j$. By [Definition 3.2](#def-bin-indicator), the [bin indicator](#def-bin-indicator) of bin $j$ is 1 and every other bin indicator is 0. Then:
>
> $$\begin{aligned}
> \sum_{k=1}^{K+1} C_k(X)
> &= C_j(X) + \sum_{k \ne j} C_k(X)
> \\ &\quad \text{(separate the term for bin } j \text{)}
> \\ &= 1 + \sum_{k \ne j} 0
> \\ &\quad \text{(substitute the value of each indicator)}
> \\ &= 1
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{3.3}$$

> **NOTE:**
>
> **Example 3.3 (Adding the BMI indicators)**
>
> At a BMI of 27, the three [bin indicators](#def-bin-indicator) in [Example 3.2](#exm-bin-indicator) are 0, 1, and 0. They [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 1, as [Theorem 3.1](#thm-bin-indicator-sum) says.

> **NOTE:**
>
> **Definition 3.3 (Step-function regression)**
>
> A **step-function regression** model is a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) whose [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are the [bin indicators](#def-bin-indicator) of one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), except the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of one [bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin), which is the [reference category](https://morrison-lab.github.io/sds/data.html#def-reference-level) [\[1, p. 293\]](#ref-james2021islr2e). With bin 1 as the reference category, the model is:
>
> $$y_{i}= \beta_0 + \beta_2 C_2(x_{i}) + \beta_3 C_3(x_{i}) + \cdots + \beta_{K+1} C_{K+1}(x_{i}) + \varepsilon_i \tag{3.4}$$

One [bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) is left out because of [Theorem 3.1](#thm-bin-indicator-sum). All $K+1$ [bin indicators](#def-bin-indicator) together with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) would be [linearly dependent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent).

The model has $K$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for the bins, one for each bin except the reference bin, plus the intercept term.

- **Intercept term:** $\beta_0$ is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [response](../chapters/Intro-to-GLMs.llms.md#def-outcome) in the reference bin.
- **Bin coefficients:** for $k \ge 2$, $\beta_k$ is the expected response in bin $k$ minus the expected response in the reference bin.

> **NOTE:**
>
> **Example 3.4 (BMI categories as a step function)** Step-function regression is the regression-modeling equivalent of categorizing a continuous predictor. The familiar “age groups” or “BMI categories” used in many epidemiology tables are exactly this: cut the continuous predictor into bins, then enter the bin indicators as regressors. For example, WHO BMI categories — underweight ($< 18.5$), normal weight ($18.5$–$24.9$), overweight ($25$–$29.9$), and obese ($\ge 30$) — use $K = 3$ cutpoints producing four bin indicators, with three slope parameters estimating the mean response contrast between each non-reference category and the reference (here, normal weight).

## 3.1 Strengths

- **Interpretable on the original scale.** Each $\beta_k$ is just “mean response in bin $k$ minus mean response in the reference bin,” with the same units as the outcome (or on the link scale for a GLM). Easy to put in a table.
- **Any pattern from bin to bin.** The [fitted curve](../chapters/Linear-models-overview.llms.md#def-fitted-value) can have any height in each bin [\[10, p. 115\]](#ref-vittinghoff2e), so the [means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the bins do not have to follow a line or keep rising. Within a bin, the model does assume a shape: one constant mean.
- **Extreme values of** $X$ have a local effect. An [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with an extreme $x$ changes only the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of its own outermost [bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin).
- **Familiar categories.** Step functions are easy to understand, especially when the bins are defined by familiar clinical [cutpoints](#def-cutpoint) [\[10, p. 115\]](#ref-vittinghoff2e).

## 3.2 Limitations

- **Discontinuous fit.** [Step functions](#def-step-function-regression) can’t represent a smooth relationship. The fit jumps at each [cutpoint](#def-cutpoint), which is unrealistic for a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [\[10, p. 115\]](#ref-vittinghoff2e).
- **Bin choice is arbitrary.** Different cutpoints produce different fits. Choosing the cutpoint that gives the strongest association in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) leads to serious [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) [\[11\]](#ref-royston2006dichotomizing) and to many [false positives](https://morrison-lab.github.io/sds/classification.html#def-false-positive) ([Example 3.5](#exm-cutpoint-from-data)).
- **Power loss.** Within each bin, a [step function](#def-step-function-regression) ignores the value of $X$, so it wastes the information about where in the bin each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) falls. Cutting a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) into only two groups can lose considerable [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) [\[11\]](#ref-royston2006dichotomizing).
- **Effective parameter count.** A step function with $K$ cutpoints uses $K$ parameters beyond the intercept. For a meaningful fit, $K$ has to be large enough to resolve the underlying shape — but every extra cutpoint adds a parameter to estimate.

Step functions are most useful when bin boundaries are **substantively meaningful** (e.g. clinical BMI categories) and the goal is to communicate effects in those familiar categories rather than to estimate a smooth dose-response curve. When the predictor has no natural breakpoints, a step function can miss a trend inside a bin [\[1, p. 294\]](#ref-james2021islr2e).

> **NOTE:**
>
> **Example 3.5 (A cutpoint chosen from the data finds associations that are not there)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 1000 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of 200 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) each. In half of them, the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) does not depend on the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x$. In the other half, it rises by 0.2 for each unit of $x$. Both $x$ and the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) have [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 1. We [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) for an association in three ways:
>
> - **Line**: the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) on $x$.
> - **[Median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) split**: the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) between the observations above and below the median of $x$.
> - **Best split**: the same [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference), with the [cutpoint](#def-cutpoint) that gives the smallest [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) out of the nine [deciles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) of $x$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > n_per_split_set <- 200
> > decile_levels <- seq(0.1, 0.9, by = 0.1)
> >
> > split_p_value <- function(cutpoint, x, y) {
> >   above <- x > cutpoint
> >   t.test(y[above], y[!above], var.equal = TRUE)$p.value
> > }
> >
> > test_one_set <- function(slope) {
> >   x <- rnorm(n_per_split_set)
> >   noise <- rnorm(n_per_split_set)
> >   y <- slope * x + noise
> >   deciles <- quantile(x, decile_levels)
> >   p_deciles <- purrr::map_dbl(deciles, split_p_value, x = x, y = y)
> >   line_test <- cor.test(x, y)
> >   p_line <- line_test$p.value
> >   p_median <- p_deciles[["50%"]]
> >   p_best <- min(p_deciles)
> >   tibble::tibble(
> >     slope = slope,
> >     Line = p_line,
> >     `Median split` = p_median,
> >     `Best split` = p_best
> >   )
> > }
> >
> > set.seed(3)
> > slope_values <- c(0, 0.2)
> > true_slopes <- rep(slope_values, each = 500)
> > split_tests <- true_slopes |>
> >   purrr::map(test_one_set) |>
> >   dplyr::bind_rows() |>
> >   tidyr::pivot_longer(
> >     cols = tidyselect::matches("Line|split"),
> >     names_to = "Test",
> >     values_to = "p_value"
> >   ) |>
> >   dplyr::summarize(
> >     .by = c(slope, Test),
> >     percent_significant = 100 * mean(p_value < 0.05)
> >   ) |>
> >   tidyr::pivot_wider(names_from = slope, values_from = percent_significant) |>
> >   dplyr::rename(`No association` = `0`, `Association` = `0.2`)
> > knitr::kable(split_tests, digits = 1)
> > ```
> >
> > | Test         | No association | Association |
> > |:-------------|---------------:|------------:|
> > | Line         |            6.2 |        80.0 |
> > | Median split |            6.0 |        58.8 |
> > | Best split   |           25.4 |        88.4 |
> >
> > Table 3.1: [Percent](https://morrison-lab.github.io/mds/algebra-basics.html#def-percent) of simulated [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) less than 0.05, for three [tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of an association between an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) and a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors)
>
> [Table 3.1](#tbl-cutpoint-from-data) shows two problems:
>
> - **Splitting at the median misses associations**: when there is an association, the line finds it in 80% of the data sets, and the median split in only 59%.
> - **Searching for the best split adds [false positives](https://morrison-lab.github.io/sds/classification.html#def-false-positive)**: when there is no association, the best split still reports one in 25% of the data sets, although each of its nine tests alone would report a false positive in only 5%. The best split also reports the most associations when there is one, but we cannot tell those reports from its false positives.

## 3.3 Step functions in R

The base-R function [`cut()`](https://rdrr.io/r/base/cut.html) produces a factor coding the bins:

Show R code

``` downlit
# Clinical (WHO) BMI categories.
# right = FALSE puts each cutpoint in the upper bin: a BMI of 25 is overweight.
wcgs$bmi_cat <- cut(wcgs$bmi, breaks = c(-Inf, 18.5, 25, 30, Inf),
                    labels = c("underweight", "normal", "overweight", "obese"),
                    right = FALSE)
table(wcgs$bmi_cat)
#> 
#> underweight      normal  overweight       obese 
#>          23        1829        1210          79
# Make normal weight the reference category.
wcgs$bmi_cat <- relevel(wcgs$bmi_cat, ref = "normal")
lm(chol ~ bmi_cat, data = wcgs)
#> 
#> Call:
#> lm(formula = chol ~ bmi_cat, data = wcgs)
#> 
#> Coefficients:
#>        (Intercept)  bmi_catunderweight   bmi_catoverweight        bmi_catobese  
#>            224.805               1.021               3.690               0.208
```

Like the WHO categories, these bins include the cutpoint on their left. The bins in [Definition 3.2](#def-bin-indicator) include the cutpoint on their right instead.

The factor is automatically expanded into $K$ contrast indicators by `model.matrix`, with the first level as the reference. Without [`relevel()`](https://rdrr.io/r/stats/relevel.html), the reference would be the underweight category, which has only 23 men. The fitted coefficients are the contrasts relative to that reference category.

# 4 Basis functions

Adapted from James et al. [\[1, pp. 294–295\]](#ref-james2021islr2e) and Wood [\[2, Ch. 4\]](#ref-wood2017generalized).

Polynomial regression and step-function regression look very different, but they share a common structure: both replace $X$ with a fixed set of **transformations** of $X$, then fit a linear regression in those transformations. This shared structure is the **basis function** framework, and it’s the foundation for splines.

> **NOTE:**
>
> **Definition 4.1 (Basis expansion)**
>
> A **basis expansion** of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ is a list of $K$ [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of $X$ that are chosen ahead of time [\[1, Sec. 7.3\]](#ref-james2021islr2e), [\[2, Sec. 4.2.1\]](#ref-wood2017generalized):
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{b}}\vphantom{b}}(X) \stackrel{\text{def}}{=}\mathopen{}\left(b_1(X), \ldots, b_K(X)\right)\mathclose{} \tag{4.1}$$
>
> Each $b_k$ is a [basis function](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function).

> **NOTE:**
>
> **Example 4.1 (Polynomial regression as a basis expansion)**
>
> [Polynomial regression](#def-polynomial-regression) of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) $d$ uses the first $d$ [powers](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) as its [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function):
>
> $$b_k(X) \stackrel{\text{def}}{=}X^k, \quad k \in {\mathopen{}\left\{1, \ldots, d\right\}\mathclose{}} \tag{4.2}$$

> **NOTE:**
>
> **Definition 4.2 (Basis-expansion regression model)**
>
> A **basis-expansion regression model** is a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) that replaces a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ with the [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) in a [basis expansion](#def-basis-expansion) of $X$ [\[1, Sec. 7.3\]](#ref-james2021islr2e):
>
> $$y_{i}= \beta_0 + \beta_1 b_1(x_{i}) + \beta_2 b_2(x_{i}) + \cdots + \beta_K b_K(x_{i}) + \varepsilon_i \tag{4.3}$$

> **NOTE:**
>
> **Example 4.2 (A quadratic model for cholesterol by age)**
>
> Suppose that $X$ is age in years and $Y$ is cholesterol in mg/dL. Suppose also that the [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) are those of [Example 4.1](#exm-basis-polynomial) with $d = 2$: $b_1(X) = X$ and $b_2(X) = X^2$. The [basis-expansion regression model](#def-basis-expansion-model) is
>
> $$y_{i}= \beta_0 + \beta_1 x_{i}+ \beta_2 x_{i}^2 + \varepsilon_i \tag{4.4}$$
>
> The mean of this model is a curve in age, but it is still linear in the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0$, $\beta_1$, and $\beta_2$.

> **NOTE:**
>
> *Remark 4.1* (How a basis-expansion model is fit). In a [basis expansion](#def-basis-expansion), $b_1(\cdot), \ldots, b_K(\cdot)$ are chosen ahead of time. The [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_k$ are [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) (or, more generally, by maximum likelihood for a GLM with link $g({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}) = \beta_0 + \sum_{k=1}^{K} \beta_k b_k(X)$).

> **NOTE:**
>
> **Example 4.3 (Step-function regression as a basis expansion)**
>
> For step-function regression with cutpoints $c_1 < \cdots < c_K$ ([Definition 3.3](#def-step-function-regression)), the basis functions are the bin indicators
>
> $$b_k(X) = {\mathbb{1}\mathopen{}\left(X\in (c_k, c_{k+1}]\right)\mathclose{}}, \quad k = 1, \ldots, K, \tag{4.5}$$
>
> where $c_{K+1} = \infty$, so $b_k$ is the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $C_{k+1}$ of [Definition 3.2](#def-bin-indicator). The first bin is the [reference category](https://morrison-lab.github.io/sds/data.html#def-reference-level), so it has no basis function. If it had one, the $K + 1$ indicators would [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 1 for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), which would duplicate the [column of the design matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) for the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept).

## 4.1 Why the basis-function abstraction matters

Once we see polynomial and step-function regression as instances of the same template, we can ask: *which other basis functions might be worth trying?* Two answers turn out to be especially useful:

- **[Truncated power basis functions](https://morrison-lab.github.io/lds/chapters/splines.html#def-truncated-power-basis)** — $b_k(X) = {{\mathopen{}\left(X- \xi_k\right)\mathclose{}}_{+}}^d$ for chosen [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) $\xi_k$. These give the **regression spline** family, which enforces piecewise-polynomial structure with continuity and smoothness constraints at the knots (developed in the next section).
- **[B-spline basis functions](#def-b-spline-basis)** — a numerically well-conditioned alternative basis that spans the same space of piecewise polynomials as the truncated power basis, but with locally supported basis functions (each $b_k$ is nonzero only on a small region of the $x$-axis).

Both of these are still **linear** in the coefficients, so all of the GLM machinery — likelihood, standard errors, Wald tests, AIC, etc. — applies unchanged. The only thing that changes is the design matrix: each row $i$ of the design matrix has entries $1, b_1(x_i), \ldots, b_K(x_i)$ instead of $1, x_i$.

## 4.2 The general estimation recipe

For a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [response](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ and a [basis expansion](#def-basis-expansion) $b_1(\cdot), \ldots, b_K(\cdot)$:

1.  **Build the design matrix.** Construct the $n\times (K+1)$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix)

    $$\mathbf{B} = \begin{bmatrix}
    1 & b_1(x_1) & \cdots & b_K(x_1) \\
    1 & b_1(x_2) & \cdots & b_K(x_2) \\
    \vdots & \vdots & \ddots & \vdots \\
    1 & b_1(x_{n}) & \cdots & b_K(x_{n})
    \end{bmatrix}
    \tag{4.6}$$

2.  **Fit by least squares (or MLE for a GLM).** The [OLS estimator](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B}\right)\mathclose{}}^{-1} {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ minimizes the residual sum of squares — exactly the linear regression machinery from earlier chapters, just with a different design matrix.

3.  **Plot the fitted curve.** For a dense grid of $x$ values, compute $\hat{y}(x) = \hat{\beta}_0 + \sum_{k=1}^{K} \hat{\beta}_k b_k(x)$ and plot. [Standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) and pointwise [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) come from the usual [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) [formulas](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) applied to $\mathbf{B}$.

The remaining design decision is **which basis functions to use** — and that choice is what distinguishes regression splines from smoothing splines from local regression from GAMs.

# 5 Regression splines

Adapted from James et al. [\[1, pp. 295–301\]](#ref-james2021islr2e) and Wood [\[2, Ch. 5\]](#ref-wood2017generalized).

A [regression spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) is a [piecewise polynomial](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-piecewise-polynomial) that’s constrained to be smooth at the [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot), where the pieces meet. The result is much more flexible than a single global polynomial but much smoother than a step function.

## 5.1 Piecewise polynomials and knots

> **NOTE:**
>
> **Definition 5.1 (Knot)**
>
> A **knot** is a value $\xi$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ at which the form of a [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) regression function is allowed to change [\[12\]](#ref-wiktionary_knot).

> **NOTE:**
>
> **Example 5.1 (Two knots on age)** For the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) age in years, take the two [knots](#def-knot) $\xi_1 = 40$ and $\xi_2 = 60$. These knots divide the age axis into three intervals: ages up to 40, ages above 40 up to 60, and ages above 60. A [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) function can change its form at age 40 and at age 60.

> **NOTE:**
>
> **Definition 5.2 (Piecewise polynomial)**
>
> Choose [knots](#def-knot) $\xi_1 < \xi_2 < \cdots < \xi_K$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of $X$. A **piecewise polynomial of degree** $d$ with knots $\xi_1, \ldots, \xi_K$ is a function that is a polynomial of degree $d$ on each of the intervals $(-\infty, \xi_1], (\xi_1, \xi_2], \ldots, (\xi_K, \infty)$ — but the polynomials in different intervals can have different coefficients.

> **NOTE:**
>
> **Example 5.2 (Unconstrained piecewise polynomial parameter count)** Without any continuity constraint, an unconstrained piecewise polynomial has $(K+1)(d+1)$ free coefficients ($d+1$ per piece, $K+1$ pieces) and can have **jumps and corners** at every knot — basically $K+1$ independent polynomial fits glued side by side. That’s almost always *too* flexible.

## 5.2 Continuity and smoothness constraints

Splines limit the flexibility of piecewise polynomials by imposing **smoothness constraints** at the knots. Between knots, each piece is a polynomial, which is already smooth, so the knots are the only places where a constraint is needed.

> **NOTE:**
>
> **Definition 5.3 (Spline)**
>
> A **spline of degree** $d$ with [knots](#def-knot) $\xi_1, \ldots, \xi_K$ is a [piecewise polynomial of degree](#def-piecewise-polynomial) $d$ that is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) and whose first $d - 1$ [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) are also continuous [\[13\]](#ref-wikipedia_spline_mathematics).

> **NOTE:**
>
> **Example 5.3 (Effective parameter count for a cubic spline)** Each continuity constraint removes one degree of freedom. A piecewise-cubic ($d = 3$) with $K$ knots has $(K+1) \cdot 4 = 4K + 4$ unconstrained parameters. Requiring continuity of the function and its first two derivatives at each of the $K$ knots imposes $3K$ constraints, leaving $4K + 4 - 3K = K + 4$ effective parameters.

The usual choice is $d = 3$, which gives a [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline). Cubic splines are popular because “most human eyes cannot detect the discontinuity at the knots” [\[1, p. 297\]](#ref-james2021islr2e). That discontinuity is in the third [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative).

## 5.3 Truncated power basis

One concrete way to construct a degree-$d$ spline with knots $\xi_1, \ldots, \xi_K$ is the [truncated power basis](https://morrison-lab.github.io/lds/chapters/splines.html#def-truncated-power-basis):

$$\beta_0 + \beta_1 X+ \beta_2 X^2 + \cdots + \beta_d X^d
+ \sum_{k=1}^{K} \beta_{d+k} {{\mathopen{}\left(X- \xi_k\right)\mathclose{}}_{+}}^d \tag{5.1}$$

Here ${{\mathopen{}\left(u\right)\mathclose{}}_{+}}$ is the larger of $u$ and 0. The first $d+1$ terms are a global [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial). Each truncated-power term ${{\mathopen{}\left(X- \xi_k\right)\mathclose{}}_{+}}^d$ adds a “kink” of order $d$ that turns on at knot $\xi_k$. The basis has $K + d + 1$ columns — one for the intercept, $d$ for the global polynomial, and $K$ for the knot-activated terms — matching the $K + 4$ effective parameters of a cubic spline (when $d = 3$).

> **NOTE:**
>
> **Theorem 5.1 (A truncated power function is a spline)**
>
> Let $d$ be a [positive integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers), and let $\xi$ be a [knot](#def-knot). The [truncated power function](https://morrison-lab.github.io/lds/chapters/splines.html#def-truncated-power-basis) in [Equation 5.2](#eq-truncated-power-function) is a [spline of degree](#def-spline) $d$ with knot $\xi$ [\[1, Sec. 7.4\]](#ref-james2021islr2e), [\[2, Sec. 4.2\]](#ref-wood2017generalized):
>
> $$h(x) \stackrel{\text{def}}{=}{{\mathopen{}\left(x- \xi\right)\mathclose{}}_{+}}^d \tag{5.2}$$

> **NOTE:**
>
> *Proof*. First, we find the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of $h$ away from the [knot](#def-knot). Left of the knot, $h(x) = 0$, so every derivative is 0. Right of the knot, $h(x) = (x- \xi)^d$. Its [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) order $j$, for $j \in {\mathopen{}\left\{0, \ldots, d\right\}\mathclose{}}$, is:
>
> $$\begin{aligned}
> h^{(j)}(x)
> &= d (d-1) \cdots (d - j + 1) (x- \xi)^{d - j}
> \\ &\quad \text{(power rule, applied } j \text{ times)}
> \\
> &= \frac{{{d}!}}{{{(d - j)}!}} (x- \xi)^{d - j}
> \\ &\quad \text{(write the product as a ratio of factorials)}
> \end{aligned}
> \tag{5.3}$$
>
> Next, we show by [induction](https://morrison-lab.github.io/mcs/chapters/induction.html#def-proof-by-induction) that $h^{(j)}(\xi) = 0$ for every $j \in {\mathopen{}\left\{0, \ldots, d - 1\right\}\mathclose{}}$. For $j = 0$, $h(\xi) = 0$. Suppose that $h^{(j)}(\xi) = 0$ for some $j \le d - 2$. The [difference quotient](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-difference-quotient) of $h^{(j)}$ from $\xi$ to $\xi + t$ is 0 for $t < 0$. For $t > 0$, it is:
>
> $$\begin{aligned}
> \frac{h^{(j)}(\xi + t) - h^{(j)}(\xi)}{t}
> &= \frac{h^{(j)}(\xi + t)}{t}
> \\ &\quad \text{(substitute } h^{(j)}(\xi) = 0 \text{)}
> \\
> &= \frac{1}{t} \cdot \frac{{{d}!}}{{{(d - j)}!}} t^{d - j}
> \\ &\quad \text{(substitute the derivative right of the knot)}
> \\
> &= \frac{{{d}!}}{{{(d - j)}!}} t^{d - j - 1}
> \\ &\quad \text{(subtract the exponents)}
> \end{aligned}
> \tag{5.4}$$
>
> The [exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) $d - j - 1$ is at least 1, so this [difference quotient](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-difference-quotient) goes to 0 as $t$ goes to 0. Both [one-sided limits](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-one-sided-limit) are 0, so the derivative of order $j + 1$ at the knot is 0 too:
>
> $$h^{(j + 1)}(\xi) = 0 \tag{5.5}$$
>
> Finally, we compare each derivative of order $j \le d - 1$ on the two sides of the knot. Left of the knot, it is 0. Right of the knot, the exponent $d - j$ in [Equation 5.3](#eq-truncated-power-derivative-right) is at least 1, so the derivative goes to 0 as $x$ goes to $\xi$. Both [limits](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) equal $h^{(j)}(\xi) = 0$, so $h^{(j)}$ is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) $\xi$.
>
> On each side of $\xi$, $h$ is a [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) at most $d$. So $h$ is a [piecewise polynomial of degree](#def-piecewise-polynomial) $d$ whose derivatives through order $d - 1$ are [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous). Such a function is a [spline of degree](#def-spline) $d$.
>
> The derivative of order $d$ is not continuous at the knot. Left of the knot, it is 0. Right of the knot, [Equation 5.3](#eq-truncated-power-derivative-right) with $j = d$ gives a constant:
>
> $$h^{(d)}(x) = {{d}!} \tag{5.6}$$
>
> So the derivative of order $d$ jumps from 0 to ${{d}!}$ at $\xi$.

> **NOTE:**
>
> **Corollary 5.1 (A polynomial plus truncated power functions is a spline)** Let $d$ be a [positive integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers), and let $\xi_1, \ldots, \xi_K$ be [knots](#def-knot). According to [Theorem 5.1](#thm-truncated-power-spline), every [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the form in [Equation 5.7](#eq-truncated-power-sum) is a [spline of degree](#def-spline) $d$ with those knots [\[1, Sec. 7.4\]](#ref-james2021islr2e), [\[2, Sec. 4.2\]](#ref-wood2017generalized):
>
> $$s(x) \stackrel{\text{def}}{=}\beta_0 + \beta_1 x+ \cdots + \beta_d x^d + \sum_{k=1}^{K} \beta_{d+k} {{\mathopen{}\left(x- \xi_k\right)\mathclose{}}_{+}}^d \tag{5.7}$$

> **NOTE:**
>
> *Proof*. The [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) $\beta_0 + \beta_1 x+ \cdots + \beta_d x^d$ has [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of every order. According to [Theorem 5.1](#thm-truncated-power-spline), each term $\beta_{d+k} {{\mathopen{}\left(x- \xi_k\right)\mathclose{}}_{+}}^d$ has continuous derivatives through order $d - 1$. A [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) whose derivatives through order $d - 1$ are continuous also has continuous derivatives through that order.
>
> Between consecutive [knots](#def-knot), every term is a polynomial of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) at most $d$, and so is their sum. So $s$ is a [piecewise polynomial of degree](#def-piecewise-polynomial) $d$ whose derivatives through order $d - 1$ are continuous. Such a function is a [spline of degree](#def-spline) $d$.

> **NOTE:**
>
> **Example 5.4 (A cubic spline with one knot)** Take [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) 3, one [knot](#def-knot) at $\xi = 2$, and
>
> $$s(x) \stackrel{\text{def}}{=}1 + x+ 0.5 {{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3. \tag{5.8}$$
>
> [Corollary 5.1](#cor-truncated-power-sum) shows that $s$ is a [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline). [Table 5.1](#tbl-truncated-power-spline) gives each [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the truncated term $0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3$ on each side of the knot, and [Figure 5.1](#fig-truncated-power-spline) draws $s$. Right of the knot, the derivative of order $j$ is:
>
> $$\frac{0.5 \cdot {{3}!}}{{{(3 - j)}!}} (x- 2)^{3 - j} \tag{5.9}$$
>
> > **NOTE:**
> >
> > | Order | Left of the [knot](#def-knot) | Right of the knot | [Right-hand limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-right-hand-limit) at the knot |
> > |:--:|:--:|:--:|:--:|
> > | 0 | 0 | $0.5(x- 2)^3$ | 0 |
> > | 1 | 0 | $1.5(x- 2)^2$ | 0 |
> > | 2 | 0 | $3(x- 2)$ | 0 |
> > | 3 | 0 | $3$ | 3 |
> >
> > Table 5.1: [Derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of $0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3$ on each side of its [knot](#def-knot) at 2, with their [right-hand limits](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-right-hand-limit) there. Order 0 is the term itself.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cubic_example <- function(x) {
> >   1 + x + 0.5 * pmax(x - 2, 0)^3
> > }
> > ggplot2::ggplot() +
> >   ggplot2::geom_abline(intercept = 1, slope = 1, linetype = "dashed") +
> >   ggplot2::geom_vline(xintercept = 2, linetype = "dotted") +
> >   ggplot2::geom_function(fun = cubic_example, linewidth = 1) +
> >   ggplot2::xlim(0, 4) +
> >   ggplot2::labs(x = "Covariate x", y = "Spline s(x)")
> > ```
> >
> > [![A straight line up to x = 2 that then curves smoothly upward. A dashed line continues the straight line past x = 2. A dotted vertical line marks the knot at x = 2.](generalized-additive-models_files/figure-revealjs/truncated-power-spline-plot-1.png)](generalized-additive-models_files/figure-revealjs/truncated-power-spline-plot-1.png "Figure 5.1: The cubic spline s(x) = 1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3 (solid), which leaves the line 1 + x (dashed) at its knot (dotted).")
> >
> > Figure 5.1: The [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline) $s(x) = 1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3$ (solid), which leaves the line $1 + x$ (dashed) at its [knot](#def-knot) (dotted).
>
> The function and its first two derivatives agree on both sides of the knot, but the third derivative jumps from 0 to $0.5 \cdot {{3}!} = 3$. At $x= 3$:
>
> $$\begin{aligned}
> s(3) &= 1 + 3 + 0.5 {{\mathopen{}\left(3 - 2\right)\mathclose{}}_{+}}^3
> && \text{(substitute)}
> \\ &= 1 + 3 + 0.5 \cdot 1
> && \text{(cube)}
> \\ &= 1 + 3 + 0.5
> && \text{(multiply)}
> \\ &= 4.5
> && \text{(add)}
> \end{aligned}
> \tag{5.10}$$
>
> At $x= 1$ the truncated term is 0, so $s(1) = 2$.

> **NOTE:**
>
> **Example 5.5 (A truncated square breaks smoothness (counterexample))** Replacing the truncated cubic in [Example 5.4](#exm-truncated-power-spline) with a truncated square gives
>
> $$u(x) \stackrel{\text{def}}{=}1 + x+ 0.5 {{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^2. \tag{5.11}$$
>
> The function $u$ is [piecewise cubic](#def-piecewise-polynomial), since each piece has [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) at most 3, but it is not a [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline). Its [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) is zero to the left of the [knot](#def-knot) and one to the right, so the second derivative jumps at the knot, as [Figure 5.2](#fig-truncated-power-not-spline) shows. [Definition 5.3](#def-spline) requires the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of a cubic spline to be [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) through order 2.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > second_derivatives <- tibble::tribble(
> >   ~term, ~side, ~x, ~value,
> >   "Truncated cubic", "left", 0, 0,
> >   "Truncated cubic", "left", 2, 0,
> >   "Truncated cubic", "right", 2, 0,
> >   "Truncated cubic", "right", 3, 3,
> >   "Truncated square", "left", 0, 0,
> >   "Truncated square", "left", 2, 0,
> >   "Truncated square", "right", 2, 1,
> >   "Truncated square", "right", 3, 1
> > )
> > ggplot2::ggplot(second_derivatives) +
> >   ggplot2::aes(x = x, y = value, group = side) +
> >   ggplot2::geom_vline(xintercept = 2, linetype = "dotted") +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::facet_wrap(ggplot2::vars(term)) +
> >   ggplot2::labs(x = "Covariate x", y = "Second derivative")
> > ```
> >
> > [![Two panels of second derivatives against x, with a knot at x = 2. In the truncated cubic panel, the curve is 0 up to the knot, then rises in a straight line from 0. In the truncated square panel, it is 0 up to the knot, then jumps to 1 and stays there.](generalized-additive-models_files/figure-revealjs/truncated-power-not-spline-plot-1.png)](generalized-additive-models_files/figure-revealjs/truncated-power-not-spline-plot-1.png "Figure 5.2: Second derivatives of 1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3 (left panel) and 1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^2 (right panel). The dotted line marks the knot.")
> >
> > Figure 5.2: [Second derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of $1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^3$ (left panel) and $1 + x+ 0.5{{\mathopen{}\left(x- 2\right)\mathclose{}}_{+}}^2$ (right panel). The dotted line marks the [knot](#def-knot).

The truncated power basis is conceptually clean — every basis function has an obvious geometric meaning — but **numerically poorly conditioned** when knots are close together or far from zero. The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathbf{B}}^{\top} \mathbf{B}$ can be nearly singular, so [OLS estimates](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) are unstable. For numerical work, another basis for the same [splines](#def-spline) is the standard choice.

> **NOTE:**
>
> **Definition 5.4 (B-spline basis)** Take a [spline](#def-spline) whose [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) is $d$. List its [knots](#def-knot) in increasing order, with $d + 1$ copies of each boundary knot at the ends, and call the list $t_1, t_2, \ldots$. The **B-spline basis** of degree $d$ is the set of [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) $B_{k,d}$ that this recursion builds [\[14\]](#ref-wikipedia_b_spline):
>
> $$\begin{aligned}
> B_{k,d}(x)
> &\stackrel{\text{def}}{=}\frac{x- t_k}{t_{k+d} - t_k} B_{k,d-1}(x)
> \\ &\quad + \frac{t_{k+d+1} - x}{t_{k+d+1} - t_{k+1}} B_{k+1,d-1}(x)
> \end{aligned}
> \tag{5.12}$$
>
> The recursion starts from $B_{k,0}(x)$, which is 1 for $x\in [t_k, t_{k+1})$ and 0 elsewhere. If the recursion divides by 0, take that [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) to be 0.

> **NOTE:**
>
> **Example 5.6 (Two ways to build the same spline of age)** The ages in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) run from 39 to 59. We build two [bases](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) for a [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline) of age with [knots](#def-knot) at 45, 50, and 55: the [truncated power basis](https://morrison-lab.github.io/lds/chapters/splines.html#def-truncated-power-basis) and the [B-spline basis](#def-b-spline-basis). Each one has $K + d + 1 = 3 + 3 + 1 = 7$ [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > basis_knots <- c(45, 50, 55)
> > age_grid <- seq(39, 59, by = 0.1)
> >
> > make_truncated_power <- function(age) {
> >   polynomial <- outer(age, 0:3, `^`)
> >   past_knot <- outer(age, basis_knots, `-`)
> >   past_knot[past_knot < 0] <- 0
> >   cbind(polynomial, past_knot^3)
> > }
> >
> > make_b_spline <- function(age) {
> >   splines::bs(age, knots = basis_knots, intercept = TRUE)
> > }
> >
> > basis_curves <- function(basis, name) {
> >   largest <- apply(basis, 2, max)
> >   scaled <- sweep(basis, 2, largest, "/")
> >   column_index <- col(scaled)
> >   column <- as.vector(column_index)
> >   value <- as.vector(scaled)
> >   data.frame(
> >     age = age_grid,
> >     value = value,
> >     column = column,
> >     name = name
> >   )
> > }
> >
> > grid_truncated <- make_truncated_power(age_grid)
> > grid_b_spline <- make_b_spline(age_grid)
> > curves_truncated <- basis_curves(grid_truncated, "Truncated power basis")
> > curves_b_spline <- basis_curves(grid_b_spline, "B-spline basis")
> > curves <- rbind(curves_truncated, curves_b_spline)
> > basis_names <- unique(curves$name)
> > curves$name <- factor(curves$name, levels = basis_names)
> >
> > ggplot(curves) +
> >   aes(x = age, y = value, group = column) +
> >   geom_vline(xintercept = basis_knots, linetype = "dotted") +
> >   geom_line(color = "#0072B2", linewidth = 0.8) +
> >   facet_wrap(~name) +
> >   labs(x = "Age (years)", y = "Basis function (largest value = 1)")
> > ```
> >
> > [![Two panels of seven curves against age from 39 to 59 years, with dotted vertical lines at ages 45, 50, and 55. In the truncated power panel, one curve is flat at 1, three rise slowly across all ages and nearly overlap, and three are 0 until ages 45, 50, and 55 and then climb to 1. In the B-spline panel, the curves are seven separate humps whose peaks are spread from age 39 to age 59.](generalized-additive-models_files/figure-revealjs/b-spline-basis-functions-1.png)](generalized-additive-models_files/figure-revealjs/b-spline-basis-functions-1.png "Figure 5.3: The seven basis functions of each basis for a cubic spline of age. The dotted lines mark the knots. Each curve is divided by its largest value, so that all of them fit on one axis.")
> >
> > Figure 5.3: The seven [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) of each [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) for a [cubic spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-cubic-spline) of age. The dotted lines mark the [knots](#def-knot). Each curve is divided by its largest value, so that all of them fit on one axis.
>
> In [Figure 5.3](#fig-b-spline-basis), several [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) in the left panel have nearly the same shape. Each one in the right panel is a hump that is 0 away from its own [knots](#def-knot), so no two of them look alike.
>
> The [condition number](https://morrison-lab.github.io/lds/chapters/linear-regression-rank.html#def-condition-number) of a [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) shows how close it comes to being singular. Its smallest possible value is 1. When it is large, rounding in the computer’s arithmetic can change the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ a lot:
>
> Show R code
>
> ``` downlit
> design_truncated <- make_truncated_power(wcgs$age)
> design_b_spline <- make_b_spline(wcgs$age)
> condition_truncated <- kappa(design_truncated, exact = TRUE)
> condition_b_spline <- kappa(design_b_spline, exact = TRUE)
> condition_numbers <- c(
>   truncated_power = condition_truncated,
>   b_spline = condition_b_spline
> )
> signif(condition_numbers, 2)
> #> truncated_power        b_spline 
> #>         7.1e+08         5.7e+00
> ```
>
> Both bases describe the same [splines](#def-spline), so they give the same [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of cholesterol, up to rounding:
>
> Show R code
>
> ``` downlit
> fit_truncated <- lm(wcgs$chol ~ design_truncated - 1)
> fit_b_spline <- lm(wcgs$chol ~ design_b_spline - 1)
> fit_gap <- fitted(fit_truncated) - fitted(fit_b_spline)
> absolute_gap <- abs(fit_gap)
> largest_gap <- max(absolute_gap)
> signif(largest_gap, 1)
> #> [1] 3e-10
> ```

R’s [`splines::bs()`](https://rdrr.io/r/splines/bs.html) returns a [B-spline basis](#def-b-spline-basis).

## 5.4 Natural cubic splines

[Splines](#def-spline) “can have high [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance)” at very small or very large values of the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[1, p. 298\]](#ref-james2021islr2e). Past the last [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), no [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold the [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) pieces in place. We can reduce this variance by requiring straight lines in the tails.

> **NOTE:**
>
> **Definition 5.5 (Natural cubic spline)**
>
> A **[natural cubic spline](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-natural-spline)** with [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) $\xi_1, \ldots, \xi_K$ is a [cubic spline](#def-spline) that is a straight line below $\xi_1$ and a straight line above $\xi_K$, so its [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) $f''$ is 0 there [\[1, p. 298\]](#ref-james2021islr2e), [\[15\]](#ref-wikipedia_natural_cubic_spline):
>
> $$f''(x) = 0 \quad \text{for } x\notin [\xi_1, \xi_K] \tag{5.13}$$

> **NOTE:**
>
> **Example 5.7 (Two splines beyond the ages in the WCGS data)** Men aged 39 to 59 took part in the Western Collaborative Group Study (WCGS). [Figure 5.4](#fig-natural-cubic-spline) shows a [cubic spline](#def-spline) and a [natural cubic spline](#def-natural-cubic-spline) of cholesterol on age, both drawn from age 30 to age 70. Both [splines](#def-spline) have [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) at ages 45, 50, and 55. The natural spline has two more knots, at 39 and 59. They are the smallest and largest ages in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > inner_knots <- c(45, 50, 55)
> > fit_cubic <- lm(
> >   chol ~ bs(age, knots = inner_knots, Boundary.knots = c(30, 70)),
> >   data = wcgs
> > )
> > fit_natural <- lm(chol ~ ns(age, knots = inner_knots), data = wcgs)
> > wide_ages <- data.frame(age = seq(30, 70, by = 0.25))
> > spline_tails <- rbind(
> >   data.frame(
> >     wide_ages,
> >     predict(fit_cubic, wide_ages, interval = "confidence"),
> >     spline = "Cubic spline"
> >   ),
> >   data.frame(
> >     wide_ages,
> >     predict(fit_natural, wide_ages, interval = "confidence"),
> >     spline = "Natural cubic spline"
> >   )
> > )
> > ggplot(spline_tails) +
> >   aes(x = age, y = fit) +
> >   annotate(
> >     "rect", xmin = 39, xmax = 59, ymin = -Inf, ymax = Inf,
> >     fill = "gray85"
> >   ) +
> >   geom_ribbon(aes(ymin = lwr, ymax = upr), fill = "#0072B2", alpha = 0.25) +
> >   geom_line(color = "#0072B2", linewidth = 0.9) +
> >   facet_wrap(~spline) +
> >   coord_cartesian(ylim = c(100, 400)) +
> >   labs(x = "Age (years)", y = "Mean cholesterol (mg/dL)")
> > ```
> >
> > [![Two panels of mean cholesterol against age from 30 to 70 years, each with a curve and a confidence band. Between ages 39 and 59 the two curves are nearly the same, close to 225 mg/dL, with narrow bands. Past age 59 the cubic spline climbs steeply and its band widens until it leaves the panel, and before age 39 its band also widens quickly. At age 30 the cubic curve has dropped to about 190 mg/dL. The natural cubic spline stays nearly flat on both sides, and its band widens slowly. A gray region marks ages 39 to 59.](generalized-additive-models_files/figure-revealjs/natural-cubic-spline-tails-1.png)](generalized-additive-models_files/figure-revealjs/natural-cubic-spline-tails-1.png "Figure 5.4: A cubic spline swings away beyond the data, and a natural cubic spline continues in a straight line. The gray region holds the ages in the data. The vertical axis stops at 400 mg/dL, so part of the cubic spline and its band is cut off. The blue bands are 95% confidence bands.")
> >
> > Figure 5.4: A [cubic spline](#def-spline) swings away beyond the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and a [natural cubic spline](#def-natural-cubic-spline) continues in a straight line. The gray region holds the ages in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The vertical axis stops at 400 mg/dL, so part of the cubic spline and its band is cut off. The blue bands are 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

Each of the two outer pieces of a [natural cubic spline](#def-natural-cubic-spline) has no [quadratic or cubic term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial). These four constraints reduce the effective parameter count from $K + 4$, for a cubic spline with $K$ knots, to $K$, for a natural cubic spline with the same $K$ knots, $\xi_1, \ldots, \xi_K$. In R, [`ns()`](https://rdrr.io/r/splines/ns.html) adds two boundary knots to the ones it is given, by default at the smallest and largest [observed values](https://morrison-lab.github.io/pds/random-variables.html#def-realization). So the natural [spline](#def-spline) in [Example 5.7](#exm-natural-cubic-spline) has $K = 5$ knots (39, 45, 50, 55, and 59) and 5 [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), counting the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The cubic spline in that example has only the $K = 3$ inner knots, and it has $3 + 4 = 7$ coefficients. Between the outermost knots, the function is still a cubic spline. The constraints change the [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit there too, so the curve is not the same as the unconstrained one. Because of the straight lines, “natural splines generally produce more stable [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at the boundaries” [\[1, p. 298\]](#ref-james2021islr2e), as [Figure 5.4](#fig-natural-cubic-spline) shows.

R provides natural cubic splines via [`splines::ns()`](https://rdrr.io/r/splines/ns.html). For routine work, we recommend natural cubic splines over unconstrained cubic splines, because of their smaller variance near the ends of the data.

## 5.5 Knot placement

A spline fit depends on three choices:

1.  **Number of knots** $K$. More knots make the curve more flexible, and make [overfitting](../chapters/predictor-selection.llms.md#def-overfitting) more likely. We can choose $K$ by [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) [\[1, p. 299\]](#ref-james2021islr2e).
2.  **Location of knots** $\xi_1, \ldots, \xi_K$. A common choice is to place the knots at equally spaced [sample quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) [\[1, p. 298\]](#ref-james2021islr2e). For example, $K = 4$ knots go at the 20th, 40th, 60th, and 80th percentiles. Then each piece holds about the same share of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Another option is to place more knots where the curve seems to change quickly.
3.  **Boundary handling** (cubic vs natural cubic).

By setting `df` in [`ns()`](https://rdrr.io/r/splines/ns.html) or [`bs()`](https://rdrr.io/r/splines/bs.html), we choose the number of [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function). R then computes the number of inner knots from it, and places them at [sample quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile).

> **NOTE:**
>
> **Example 5.8 (Quantile knots in the WCGS data follow the ages of the men)**
>
> A [natural cubic spline](#def-natural-cubic-spline) with `df = 4` has three inner [knots](#def-knot). We compare the knots that [`ns()`](https://rdrr.io/r/splines/ns.html) chooses with three equally spaced ones, and [count](https://morrison-lab.github.io/sds/data.html#def-count) the men in each of the four pieces:
>
> Show R code
>
> ``` downlit
> quantile_knots <- splines::ns(wcgs$age, df = 4) |>
>   attr("knots") |>
>   as.numeric()
> age_range <- range(wcgs$age)
> all_equal_knots <- seq(age_range[1], age_range[2], length.out = 5)
> equal_knots <- all_equal_knots[2:4]
>
> count_men_per_piece <- function(inner_knots) {
>   knots_passed <- findInterval(wcgs$age, inner_knots)
>   table(piece = knots_passed + 1)
> }
> quantile_knots
> #> [1] 42 45 50
> count_men_per_piece(quantile_knots)
> #> piece
> #>   1   2   3   4 
> #> 773 668 800 900
> equal_knots
> #> [1] 44 49 54
> count_men_per_piece(equal_knots)
> #> piece
> #>    1    2    3    4 
> #> 1207  900  609  425
> ```
>
> - **[Quantile](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) knots:** the largest piece has 1.3 times as many men as the smallest.
> - **Equally spaced knots:** the largest piece has 2.8 times as many men as the smallest.

## 5.6 Regression splines in R

Show R code

``` downlit
library(splines)

# Natural cubic spline with 4 degrees of freedom
# (knots auto-placed at quantiles)
m_ns <- lm(chol ~ ns(age, df = 4), data = wcgs)

# Cubic B-spline basis with 6 degrees of freedom
m_bs <- lm(chol ~ bs(age, df = 6), data = wcgs)

# In a GLM, just substitute glm() and a family
m_glm <- glm(chd ~ ns(age, df = 4),
             data = wcgs, family = binomial())
```

Both [`ns()`](https://rdrr.io/r/splines/ns.html) and [`bs()`](https://rdrr.io/r/splines/bs.html) return numeric matrices that slot directly into [`lm()`](https://rdrr.io/r/stats/lm.html)/[`glm()`](https://rdrr.io/r/stats/glm.html) formulas. The `df` argument is the **exact** degrees of freedom (basis dimension), in contrast to the `k` argument of [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html) introduced later in this chapter, which is an **upper bound** that REML penalization can reduce to the actual effective degrees of freedom. With `splines::ns(df = 4)` you always get 4 df; with `mgcv::s(x, k = 20)` you might end up with EDF 3 or EDF 15 depending on the data.

The fitted curve and pointwise CIs come from [`predict()`](https://rdrr.io/r/stats/predict.html) with `se.fit = TRUE` in the usual way:

Show R code

``` downlit
grid  <- data.frame(age = seq(min(wcgs$age), max(wcgs$age), length.out = 200))
pred  <- predict(m_ns, newdata = grid, se.fit = TRUE)
grid$fit   <- pred$fit
grid$lower <- pred$fit - 1.96 * pred$se.fit
grid$upper <- pred$fit + 1.96 * pred$se.fit
```

# 6 Smoothing splines

Adapted from James et al. [\[1, pp. 301–304\]](#ref-james2021islr2e) and Wood [\[2, Ch. 5–6\]](#ref-wood2017generalized).

Regression splines force the modeler to make several choices — basis type, number of knots, knot locations — that affect the result. [Smoothing splines](#def-smoothing-spline) sidestep that decision tree by taking a different route: they place a [knot](#def-knot) at every distinct value $x_{i}$ of the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), and then *penalize wiggliness* to prevent [overfitting](https://morrison-lab.github.io/lds/chapters/bias-variance.html#def-overfitting).

## 6.1 The penalized fit

> **NOTE:**
>
> **Definition 6.1 (Smoothing spline)**
>
> A **smoothing spline** with smoothing parameter $\lambda\in [0, \infty)$ is the [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) $g$, among those that have a [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative), that minimizes a penalized [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) [\[1, Sec. 7.5.1\]](#ref-james2021islr2e), [\[16\]](#ref-wikipedia_smoothing_spline):
>
> $$\hat{g}_\lambda\stackrel{\text{def}}{=}\arg \min_g \mathopen{}\left\{
> \underbrace{\sum_{i=1}^n{\mathopen{}\left(y_{i} - g(x_{i})\right)\mathclose{}}^2}_{\text{fit to data}}
> {} + \lambda\, \underbrace{\int_{t=-\infty}^{\infty} {\mathopen{}\left(g''(t)\right)\mathclose{}}^{2} \, dt}_{\text{penalty on wiggliness}}
> \right\}\mathclose{} \tag{6.1}$$
>
> - The first term rewards close fit to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
> - The second term penalizes a large second derivative $g''(t)$, that is, a fast change in [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).

> **NOTE:**
>
> **Example 6.1 (In the motorcycle data, a larger smoothing parameter moves the fit from interpolation to a straight line)** A study measured the acceleration of a dummy’s head in a simulated motorcycle crash [\[2, p. 383\]](#ref-wood2017generalized). Its measurements are the `mcycle` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `MASS` package [\[17\]](#ref-venables2002modern). We fit a [smoothing spline](#def-smoothing-spline) of these measurements on time with three values of $\lambda$. [Generalized cross-validation (GCV)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) chooses the middle one. The option `all.knots = TRUE` puts a [knot](#def-knot) at every distinct time:
>
> Show R code
>
> ``` downlit
> impact <- MASS::mcycle
> gcv_fit <- smooth.spline(
>   impact$times,
>   impact$accel,
>   all.knots = TRUE
> )
> fit_impact <- function(lambda) {
>   smooth.spline(
>     impact$times,
>     impact$accel,
>     lambda = lambda,
>     all.knots = TRUE
>   )
> }
> lambda_values <- c(1e-10, gcv_fit$lambda, 10)
> choice_names <- c("Very small", "Chosen by GCV", "Very large")
> impact_fits <- tibble::tibble(
>   choice = choice_names,
>   lambda = lambda_values
> ) |>
>   dplyr::mutate(
>     fit = purrr::map(lambda, fit_impact),
>     edf = purrr::map_dbl(fit, "df")
>   )
> impact_fits |> dplyr::select(choice, lambda, edf)
> ```
>
> `edf` is the [effective degrees of freedom](#def-effective-degrees-of-freedom). `lambda` is the internal version of $\lambda$ that [`smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html) uses, and it depends on the measured times. [Figure 6.1](#fig-smoothing-spline-parameter) shows the three curves:
>
> - **Very small** $\lambda$: the curve jumps up and down from one time to the next. Some times have several measurements, and the curve passes within 1.8 g of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) at each of the 94 distinct times.
> - $\lambda$ chosen by GCV: the curve falls and then rises, without following single measurements.
> - **Very large** $\lambda$: the curve is almost the [least-squares line](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), and misses the fall and the rise. The largest gap between the two is 0.7 g.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > impact_range <- range(impact$times)
> > impact_times <- seq(impact_range[1], impact_range[2], length.out = 500)
> > predict_impact <- function(fit) {
> >   curve <- predict(fit, impact_times)
> >   tibble::tibble(times = curve$x, accel = curve$y)
> > }
> > impact_curves <- impact_fits |>
> >   dplyr::transmute(
> >     choice = factor(choice, levels = choice_names),
> >     curve = purrr::map(fit, predict_impact)
> >   ) |>
> >   tidyr::unnest(cols = curve)
> > ggplot(impact) +
> >   aes(x = times, y = accel) +
> >   geom_point(alpha = 0.4) +
> >   geom_line(data = impact_curves, color = "blue", linewidth = 0.8) +
> >   facet_wrap(ggplot2::vars(choice), ncol = 1) +
> >   labs(
> >     x = "Time after impact (milliseconds)",
> >     y = "Head acceleration (g)"
> >   )
> > ```
> >
> > [![Three scatterplots of head acceleration against time after impact, one above the other, each with a fitted curve. With a very small smoothing parameter the curve jumps up and down between measurements. With the parameter chosen by GCV it stays near 0 until about 13 milliseconds, falls to about -115 near 21 milliseconds, and rises above 30 near 32 milliseconds. With a very large parameter it is a straight line from about -50 to about 10.](generalized-additive-models_files/figure-revealjs/smoothing-parameter-curves-1.png)](generalized-additive-models_files/figure-revealjs/smoothing-parameter-curves-1.png "Figure 6.1: Head acceleration in the mcycle data,  with a smoothing spline of time for three sizes of the smoothing parameter.")
> >
> > Figure 6.1: Head acceleration in the `mcycle` data, with a [smoothing spline](#def-smoothing-spline) of time for three sizes of the [smoothing parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter).
>
> [`smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html) chooses $\lambda$ by GCV, unless we set `cv = TRUE`, which uses [leave-one-out cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-loocv). In `mgcv`, `gam(y ~ s(x), method = "REML")` chooses $\lambda$ by [restricted maximum likelihood](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml).

> **NOTE:**
>
> *Remark 6.1* (Effect of the smoothing parameter). The trade-off is controlled by $\lambda$:
>
> - $\lambda\to 0$: if the $x_{i}$ are all different, the function passes through every [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) ($g(x_{i}) = y_{i}$). No penalty for wiggling — pure interpolation, badly overfits.
> - $\lambda\to \infty$: the integrated squared second derivative is forced to zero, so $g$ is a straight line. Maximum smoothness — reduces to ordinary linear regression.
> - Intermediate $\lambda$: a smooth nonparametric fit.

> **NOTE:**
>
> *Remark 6.2* (The smoothing spline is a natural cubic spline). A foundational [result](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-result) is that the [minimizer](https://morrison-lab.github.io/mds/algebra-basics.html#def-global-minimizer) is always a **[natural cubic spline](#def-natural-cubic-spline) with [knots](#def-knot) at every unique** $x_i$ [\[1, p. 302\]](#ref-james2021islr2e), [\[2, p. 198\]](#ref-wood2017generalized). So even though the problem is defined over all twice-differentiable functions, the answer lives in a finite-dimensional space we can compute with.

## 6.2 The penalized least-squares solution

> **NOTE:**
>
> **Definition 6.2 (Penalized residual sum of squares)**
>
> The **penalized residual sum of squares** (**PRSS**) of a [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of a [basis expansion](#def-basis-expansion) plus $\lambda$ times a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ [\[2, p. 168\]](#ref-wood2017generalized):
>
> $$\text{PRSS}_\lambda(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \stackrel{\text{def}}{=}{\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\rVert\mathclose{}}^2 + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{6.2}$$
>
> - $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ is the $n\times 1$ [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector).
> - $\mathbf{B}$ is the $n\times q$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) whose [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) holds the values of the $q$ [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function).
> - $\mathbf{P}$ is a $q \times q$ penalty matrix that [is positive semidefinite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite).
> - $\lambda\in [0, \infty)$ is the smoothing [parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter).

> **NOTE:**
>
> **Theorem 6.1 (Penalized least squares has a closed-form solution)** Suppose that the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}$ has an [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse). Then exactly one [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ [minimizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) the [penalized residual sum of squares](#def-penalized-rss) [\[2, p. 168\]](#ref-wood2017generalized), [\[18, Sec. 5.4\]](#ref-hastie2009esl2e):
>
> $$\underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda}_{q \times 1}
> = \underbrace{{\mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}\right)\mathclose{}}^{-1}}_{q \times q} \;
> \underbrace{{\mathbf{B}}^{\top}}_{q \times n} \; % <!-- check-macro-expansions: allow: this row shows the dimensions of each factor -->
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}_{n\times 1}
> \tag{6.3}$$

> **NOTE:**
>
> *Proof*. First, we [expand](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-expand-product) the [penalized residual sum of squares](#def-penalized-rss):
>
> $$\begin{aligned}
> \text{PRSS}_\lambda(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(a squared length is a dot product)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{B}}^{\top} \mathbf{B} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(distribute the product)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{B}}^{\top} \mathbf{B} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \text{ is a scalar, so it equals its transpose)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{B}}^{\top} \mathbf{B} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(add the two equal terms)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(factor the quadratic terms)}
> \end{aligned}
> \tag{6.4}$$
>
> Let $\mathbf{A} = {\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}$, which is a $q \times q$ [symmetric matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix). Next, we find the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) from two [theorems](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem): [Corollary 1 in Jacobians and Derivative Rules (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-deriv-lincom-tp) for the [linear](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) term and [Corollary 2 in Jacobians and Derivative Rules (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-quadratic-form-symmetric) for the [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form).
>
> $$\begin{aligned}
> \underbrace{\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \text{PRSS}_\lambda(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}_{q \times 1}
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left(-2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(gradient of a sum)}
> \\
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left(-2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -2 \, {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(gradient of a linear term)}
> \\
> &= -2 \, {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + 2 \mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(gradient of a symmetric quadratic form)}
> \end{aligned}
> \tag{6.5}$$
>
> A [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) makes this gradient zero:
>
> $$\begin{aligned}
> -2 \, {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + 2 \mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}&= \mathbf{0}_{q \times 1}
> \\ &\quad \text{(set the gradient to zero)}
> \\
> 2 \mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}&= 2 \, {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(add } 2 \, {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \text{ to both sides)}
> \\
> \mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}&= {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(divide both sides by 2)}
> \\
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}&= {\mathbf{A}^{-1}} {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(multiply both sides on the left by } {\mathbf{A}^{-1}} \text{)}
> \end{aligned}
> \tag{6.6}$$
>
> So the only stationary point is $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ in [Equation 6.3](#eq-penalized-least-squares).
>
> Finally, we show that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ is the only [minimizer](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum). The [Hessian matrix](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) is the [derivative of](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-row-vector-derivative) the gradient in [Equation 6.5](#eq-penalized-rss-gradient), which is $2 \mathbf{A}$ at every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. For every $q \times 1$ [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}$:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathopen{}\left(2 \mathbf{A}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> &= 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> \\ &\quad \text{(move the constant to the front)}
> \\
> &= 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> \\ &\quad \text{(definition of } \mathbf{A} \text{)}
> \\
> &= 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} {\mathbf{B}}^{\top} \mathbf{B} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} + 2 \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> \\ &\quad \text{(distribute the product)}
> \\
> &= 2 {\mathopen{}\left\lVert\mathbf{B}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right\rVert\mathclose{}}^2 + 2 \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> \\ &\quad \text{(a dot product with itself is a squared length)}
> \\
> &\ge 0
> \\ &\quad \text{(} \mathbf{P} \text{ is positive semidefinite and } \lambda\ge 0 \text{)}
> \end{aligned}
> \tag{6.7}$$
>
> According to [Theorem 2 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-hessian), the penalized residual sum of squares is therefore a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. According to [Corollary 2 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ is a minimizer. According to [Theorem 2 in Optimality Conditions in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-optimality.html#thm-first-order-condition), every minimizer is a stationary point. Because $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ is the only stationary point, it is the only minimizer.

> **NOTE:**
>
> **Example 6.2 (Penalizing the slope of a three-point fit)**
>
> Suppose that a [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> - $x_1 = -1$ and $y_1 = 1$
> - $x_2 = 0$ and $y_2 = 0$
> - $x_3 = 1$ and $y_3 = 2$
>
> Use the [basis expansion](#def-basis-expansion) with $b_0(x) = 1$ and $b_1(x) = x$. The [penalty matrix](#def-penalized-rss) $\mathbf{P} = \begin{bmatrix}0 & 0 \\ 0 & 1\end{bmatrix}$ penalizes only the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).
>
> The solution in [Theorem 6.1](#thm-penalized-least-squares) uses two products:
>
> $$\begin{aligned}
> {\mathbf{B}}^{\top} \mathbf{B}
> &= \begin{bmatrix}n& \sum_{i=1}^nx_{i}\\ \sum_{i=1}^nx_{i}& \sum_{i=1}^nx_{i}^2\end{bmatrix}
> && \text{(multiply rows by columns)}
> \\ &= \begin{bmatrix}3 & 0 \\ 0 & 2\end{bmatrix}
> && \text{(} -1 + 0 + 1 = 0,\ 1 + 0 + 1 = 2\text{)}
> \\ {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> &= \begin{bmatrix}\sum_{i=1}^ny_{i}\\ \sum_{i=1}^nx_{i}y_{i}\end{bmatrix}
> && \text{(multiply rows by columns)}
> \\ &= \begin{bmatrix}3 \\ 1\end{bmatrix}
> && \text{(} 1 + 0 + 2 = 3,\ -1 + 0 + 2 = 1\text{)}
> \end{aligned}
> \tag{6.8}$$
>
> Then ${\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P} = \begin{bmatrix}3 & 0 \\ 0 & 2 + \lambda\end{bmatrix}$. This matrix is diagonal, so its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is diagonal too:
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda
> &= \begin{bmatrix}1/3 & 0 \\ 0 & 1/(2 + \lambda)\end{bmatrix} \begin{bmatrix}3 \\ 1\end{bmatrix}
> && \text{(invert the diagonal matrix)}
> \\ &= \begin{bmatrix}1 \\ 1/(2 + \lambda)\end{bmatrix}
> && \text{(multiply)}
> \end{aligned}
> \tag{6.9}$$
>
> - With $\lambda= 0$, the slope is $1/2 = 0.5$: the ordinary least-squares slope.
> - With $\lambda= 2$, the slope shrinks to $1/4 = 0.25$.
> - As $\lambda\to \infty$, the slope shrinks to 0, and the fit is the constant ${\bar{y}}= 1$.
>
> The intercept stays at 1 because the penalty does not involve it.

> **NOTE:**
>
> *Remark 6.3* (A smoothing spline minimizes a penalized residual sum of squares). [Theorem 6.1](#thm-penalized-least-squares) applies to the [smoothing spline](#def-smoothing-spline), because [Remark 6.2](#rem-smoothing-spline-natural-cubic) says that the smoothing spline is a [natural cubic spline](#def-natural-cubic-spline):
>
> - The curve is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of $q$ [basis functions](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function):
>
>   $$g(x) = \sum_{k=1}^{q} \beta_k \, b_k(x) \tag{6.10}$$
>
> - The smoothing penalty is a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
>   $$\int_{t=-\infty}^{\infty} {\mathopen{}\left(g''(t)\right)\mathclose{}}^{2} \, dt = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{6.11}$$
>
> - The [penalty matrix](#def-penalized-rss) has these entries:
>
>   $$P_{jk} = \int_{t=-\infty}^{\infty} b_j''(t) \, b_k''(t) \, dt \tag{6.12}$$

> **NOTE:**
>
> **Definition 6.3 (Smoother matrix)**
>
> The **smoother matrix** of a [penalized least squares](#thm-penalized-least-squares) fit is this [product](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-matrix-mult) of [matrices](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) [\[2, p. 168\]](#ref-wood2017generalized):
>
> $$\underbrace{\mathbf{S}_\lambda}_{n\times n}
> \stackrel{\text{def}}{=}\underbrace{\mathbf{B}}_{n\times q} \;
> \underbrace{{\mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}\right)\mathclose{}}^{-1}}_{q \times q} \;
> \underbrace{{\mathbf{B}}^{\top}}_{q \times n} % <!-- check-macro-expansions: allow: this row shows the dimensions of each factor -->
> \tag{6.13}$$

> **NOTE:**
>
> **Corollary 6.1 (The fitted values of penalized least squares are the smoother matrix times the outcomes)** Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}} = \mathbf{B}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of a [penalized least squares](#thm-penalized-least-squares) fit. The fitted values are the [smoother matrix](#def-smoother-matrix) times the [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector):
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}} = \mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \tag{6.14}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}
> &= \mathbf{B}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda
> \\ &\quad \text{(fitted values of a basis expansion)}
> \\
> &= \mathbf{B} {\mathopen{}\left({\mathbf{B}}^{\top} \mathbf{B} + \lambda\mathbf{P}\right)\mathclose{}}^{-1} {\mathbf{B}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(substitute the solution for } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda\text{)}
> \\
> &= \mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(definition of the smoother matrix)}
> \end{aligned}
> \tag{6.15}$$

> **NOTE:**
>
> **Example 6.3 (Smoother matrix of the three-point fit)**
>
> In [Example 6.2](#exm-penalized-least-squares) with $\lambda= 2$, the [smoother matrix](#def-smoother-matrix) is:
>
> $$\begin{aligned}
> \mathbf{S}_2
> &= \begin{bmatrix}1 & -1 \\ 1 & 0 \\ 1 & 1\end{bmatrix} \begin{bmatrix}1/3 & 0 \\ 0 & 1/4\end{bmatrix} \begin{bmatrix}1 & 1 & 1 \\ -1 & 0 & 1\end{bmatrix}
> \\ &\quad \text{(substitute into the definition)}
> \\
> &= \frac{1}{12} \begin{bmatrix}7 & 4 & 1 \\ 4 & 4 & 4 \\ 1 & 4 & 7\end{bmatrix}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{6.16}$$
>
> According to [Corollary 6.1](#cor-penalized-fitted-values), the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are:
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}
> &= \frac{1}{12} \begin{bmatrix}7 & 4 & 1 \\ 4 & 4 & 4 \\ 1 & 4 & 7\end{bmatrix} \begin{bmatrix}1 \\ 0 \\ 2\end{bmatrix}
> \\ &\quad \text{(substitute the outcomes)}
> \\
> &= \begin{bmatrix}0.75 \\ 1 \\ 1.25\end{bmatrix}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{6.17}$$
>
> They lie on the line $1 + x/ 4$, which has the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) that [Example 6.2](#exm-penalized-least-squares) found.

## 6.3 Effective degrees of freedom

According to [Corollary 6.1](#cor-penalized-fitted-values), the [smoothing spline](#def-smoothing-spline) fit is $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}} = \mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$. The [smoother matrix](#def-smoother-matrix) $\mathbf{S}_\lambda$ depends on $\lambda$ and the values $x_{i}$. Because the function is penalized rather than projected onto a low-dimensional subspace, the usual “number of parameters” count doesn’t apply.

The standard replacement is the **effective degrees of freedom** (EDF):

> **NOTE:**
>
> **Definition 6.4 (Effective degrees of freedom)**
>
> The **effective degrees of freedom** of a [smoothing spline](#def-smoothing-spline) with smoothing parameter $\lambda$ are the [trace](https://morrison-lab.github.io/lads/linear-algebra-trace.html#def-trace) of the [smoother matrix](#def-smoother-matrix) $\mathbf{S}_\lambda$ of the fit [\[1, p. 303\]](#ref-james2021islr2e), [\[19\]](#ref-wikipedia_degrees_of_freedom):
>
> $${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{tr}\mathopen{}\left(\mathbf{S}_\lambda\right)\mathclose{}} \tag{6.18}$$

> **NOTE:**
>
> **Example 6.4 (Effective degrees of freedom of the three-point fit)**
>
> In [Example 6.2](#exm-penalized-least-squares), the [smoother matrix](#def-smoother-matrix) has entries
>
> $$\begin{aligned}
> (\mathbf{S}_\lambda)_{ij}
> &= \begin{bmatrix}1 & x_i\end{bmatrix} \begin{bmatrix}1/3 & 0 \\ 0 & 1/(2 + \lambda)\end{bmatrix} \begin{bmatrix}1 \\ x_j\end{bmatrix}
> \\ &\quad \text{(row } i \text{ of } \mathbf{B}\text{, then column } j \text{ of } {\mathbf{B}}^{\top}\text{)}
> \\ &= \frac{1}{3} + \frac{x_ix_j}{2 + \lambda}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{6.19}$$
>
> so its trace is
>
> $$\begin{aligned}
> {\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}}
> &= {\sum_{i=1}^{3} \mathopen{}\left(\frac{1}{3} + \frac{x_i^2}{2 + \lambda}\right)\mathclose{}}
> && \text{(sum the diagonal entries)}
> \\ &= 1 + \frac{\sum_{i=1}^{3} x_i^2}{2 + \lambda}
> && \text{(sum each term separately)}
> \\ &= 1 + \frac{2}{2 + \lambda}
> && \text{(} \textstyle\sum_{i=1}^{3} x_i^2 = 2\text{)}
> \end{aligned}
> \tag{6.20}$$
>
> - With $\lambda= 0$, ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} = 2$: an unpenalized line has two [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter).
> - With $\lambda= 2$, ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} = 1.5$: the penalized [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) counts as half a parameter.
> - As $\lambda\to \infty$, ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} \to 1$: only the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) remains.

> **NOTE:**
>
> **Theorem 6.2 (The effective degrees of freedom add up the partial derivatives of the fitted values)** Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}} = \mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ be the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) in [Corollary 6.1](#cor-penalized-fitted-values), with a value of $\lambda$ that does not depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$. Then the [effective degrees of freedom](#def-effective-degrees-of-freedom) are
>
> $${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} = \sum_{i=1}^n\frac{\partial}{\partial y_{i}} \hat{y}_i \tag{6.21}$$

> **NOTE:**
>
> *Proof*. Each [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) is one entry of $\mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$, so its [partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) with respect to its own [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is
>
> $$\begin{aligned}
> \frac{\partial}{\partial y_{i}} \hat{y}_i
> &= \frac{\partial}{\partial y_{i}} \sum_{j=1}^{n} (\mathbf{S}_\lambda)_{ij} y_j
> && \text{(entry } i \text{ of } \mathbf{S}_\lambda\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\text{)}
> \\ &= \sum_{j=1}^{n} (\mathbf{S}_\lambda)_{ij} \frac{\partial}{\partial y_{i}} y_j
> && \text{(} \mathbf{S}_\lambda\text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\text{)}
> \\ &= (\mathbf{S}_\lambda)_{ii}
> && \text{(only the term } j = i \text{ depends on } y_{i}\text{)}
> \end{aligned}
> \tag{6.22}$$
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the partial derivatives in [Equation 6.22](#eq-edf-sensitivity-one) is the [effective degrees of freedom](#def-effective-degrees-of-freedom) ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}}$:
>
> $$\begin{aligned}
> \sum_{i=1}^n\frac{\partial}{\partial y_{i}} \hat{y}_i
> &= \sum_{i=1}^n(\mathbf{S}_\lambda)_{ii}
> && \text{(each partial derivative)}
> \\ &= {\operatorname{tr}\mathopen{}\left(\mathbf{S}_\lambda\right)\mathclose{}}
> && \text{(definition of the trace)}
> \\ &= {\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}}
> && \text{(definition of } {\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{6.23}$$

> **NOTE:**
>
> **Example 6.5 (Partial derivatives of the three-point fit)**
>
> In [Example 6.4](#exm-effective-degrees-of-freedom), take $\lambda= 2$. The smoother [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) then has [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) $1/3 + x_{i}^2/4$. The [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) of the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) in their own [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are these entries:
>
> - $7/12$ at $x= -1$,
> - $1/3$ at $x= 0$,
> - $7/12$ at $x= 1$.
>
> If the first outcome goes up by 1, its fitted value goes up by $7/12$. By [Theorem 6.2](#thm-edf-sensitivity), the three partial derivatives add up to the [effective degrees of freedom](#def-effective-degrees-of-freedom):
>
> $${\operatorname{EDF}\mathopen{}\left(2\right)\mathclose{}} = \frac{7}{12} + \frac{1}{3} + \frac{7}{12} \tag{6.24}$$
>
> So ${\operatorname{EDF}\mathopen{}\left(2\right)\mathclose{}} = 1.5$, the value in [Example 6.4](#exm-effective-degrees-of-freedom).

> **NOTE:**
>
> *Remark 6.4* (Range of the effective degrees of freedom).
>
> The EDF interpolates smoothly between two endpoints. For the **full smoothing-spline model** (intercept + smooth term), EDF ranges from:
>
> - ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} \approx 2$ when $\lambda$ is large (model is essentially linear, i.e. 2 parameters: intercept + slope).
> - ${\operatorname{EDF}\mathopen{}\left(\lambda\right)\mathclose{}} \approx n$ when $\lambda\to 0$ (the model interpolates every [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space)), if the $x_{i}$ are all different. With repeated values, the largest possible EDF is the number of distinct $x_{i}$.
>
> When reading [`mgcv::summary.gam()`](https://rdrr.io/pkg/mgcv/man/summary.gam.html) output later in this chapter, the column labeled `edf` reports a **per-smooth EDF that excludes the global model intercept**, so a smooth that has been penalized down to a straight line shows up as EDF $\approx 1$ — *not* 2. The two conventions agree about the whole model. The summary lists the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) outside the per-smooth column. An EDF of 1 in [`summary()`](https://rdrr.io/r/base/summary.html) output therefore tells us that “this smooth has collapsed to a line”, and a larger EDF tells us that the smooth is a more flexible fit.

## 6.4 Choosing $\lambda$ automatically

We describe three methods that pick $\lambda$ from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):

- **[Leave-one-out cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-loocv)**, which [needs only one fit per value of](../chapters/automated-predictor-selection.llms.md#thm-penalized-leave-one-out) $\lambda$ [\[1, p. 303\]](#ref-james2021islr2e).
- **[Generalized cross-validation (GCV)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv)**, which replaces the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) of each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in the leave-one-out [formula](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) with the average leverage [\[2, p. 171\]](#ref-wood2017generalized).
- **[Restricted maximum likelihood (REML)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml)**, which treats the penalty as arising from a normal-prior [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) and selects $\lambda$ by [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik). REML is “more resistant to occasional severe over-fitting” than GCV [\[2, p. 267\]](#ref-wood2017generalized). It is not the default in [`mgcv::gam()`](https://rdrr.io/pkg/mgcv/man/gam.html), which uses `method = "GCV.Cp"`, so pass `method = "REML"` to use it.

In [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html), we set only the dimension of the [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis), `k`. That dimension caps the [effective degrees of freedom](#def-effective-degrees-of-freedom), and the selected $\lambda$ sets how many of them the smooth uses.

## 6.5 Smoothing splines vs regression splines

[Table 6.1](#tbl-spline-comparison) compares the two kinds of [spline](#def-spline).

> **NOTE:**
>
> | Aspect | Regression spline | Smoothing spline |
> |:---|:---|:---|
> | [Knot](#def-knot) [count](https://morrison-lab.github.io/sds/data.html#def-count) | Modeler picks $K$ (small) | One per distinct $x_{i}$ (at most $n$) |
> | Knot placement | Modeler or [quantile](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) rule | Every distinct $x_{i}$ |
> | Smoothness control | Number of knots | Penalty parameter $\lambda$ |
> | Overfitting risk | Choose $K$ too large | Choose $\lambda$ too small |
> | Inference | Standard linear-model output | Bayesian / EDF-based |
> | Software default | `splines::ns(df = ...)` | `mgcv::s(...)`, [`smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html) |
>
> Table 6.1: How [regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) and [smoothing splines](#def-smoothing-spline) choose their knots and control their smoothness.

What the table says about inference describes the software it names, not the [bases](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) themselves. [Regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) fit via [`splines::ns()`](https://rdrr.io/r/splines/ns.html) + [`lm()`](https://rdrr.io/r/stats/lm.html) / [`glm()`](https://rdrr.io/r/stats/glm.html) use the usual machinery of a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form). [Smoothing splines](#def-smoothing-spline) fit via [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html) + [`mgcv::gam()`](https://rdrr.io/pkg/mgcv/man/gam.html) use [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) [credible intervals](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval). A regression spline fit through [`mgcv::gam()`](https://rdrr.io/pkg/mgcv/man/gam.html) with a fixed penalty (`sp = 0`) gets the Bayesian intervals too — the table is about software defaults, not the underlying bases.

Both approaches fit [cubic splines](#def-spline). How close their curves are depends on the `df` of the regression spline, as [Example 6.6](#exm-spline-comparison-df) shows. They choose from different sets of [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function), though: a regression spline has knots at a few places, and a smoothing spline has a knot at every distinct $x_{i}$. The practical difference is who picks the smoothness:

- **Regression splines**: the modeler picks `df` (or `k`), then OLS picks the best fit at that complexity.
- **Smoothing splines**: the basis is intentionally over-large, and the smoothness parameter is data-adaptive.

> **NOTE:**
>
> **Example 6.6 (In the motorcycle data, a regression spline matches a smoothing spline only when `df` is large enough)**
>
> A study measured the acceleration of a dummy’s head in a simulated motorcycle crash [\[2, p. 383\]](#ref-wood2017generalized). Its measurements are the `mcycle` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `MASS` package [\[17\]](#ref-venables2002modern). We fit two [regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), and one [smoothing spline](#def-smoothing-spline), and compute the largest gap between each regression spline and the smoothing spline:
>
> Show R code
>
> ``` downlit
> crash <- MASS::mcycle
> smoothing_fit <- smooth.spline(crash$times, crash$accel)
> crash_range <- range(crash$times)
> crash_times <- seq(crash_range[1], crash_range[2], length.out = 200)
> crash_grid <- tibble::tibble(times = crash_times)
> smoothing_curve <- predict(smoothing_fit, crash_times)$y
>
> regression_curve <- function(df) {
>   fit <- lm(accel ~ splines::ns(times, df = df), data = crash)
>   predict(fit, crash_grid)
> }
> gap_from_smoothing <- function(curve) {
>   gaps <- abs(curve - smoothing_curve)
>   max(gaps)
> }
> df_values <- c(4, 10)
> spline_gaps <- tibble::tibble(df = df_values) |>
>   dplyr::mutate(
>     curve = purrr::map(df, regression_curve),
>     gap = purrr::map_dbl(curve, gap_from_smoothing)
>   )
> spline_gaps |> dplyr::select(df, gap)
> ```
>
> The smoothing spline uses 12.2 [effective degrees of freedom](#def-effective-degrees-of-freedom), which [generalized cross-validation](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) selected.
>
> - **`df = 4`:** the regression spline misses the lowest values ([Figure 6.2](#fig-spline-comparison-df)). Its largest gap from the smoothing spline is 51 g.
> - **`df = 10`:** the two curves are close. The largest gap is 8 g.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > smoothing_rows <- crash_grid |>
> >   dplyr::mutate(accel = smoothing_curve, curve = "Smoothing spline")
> > regression_rows <- spline_gaps |>
> >   dplyr::transmute(
> >     curve_name = paste("Regression spline, df =", df),
> >     accel = curve,
> >     times = purrr::map(df, \(any_df) crash_times)
> >   ) |>
> >   tidyr::unnest(cols = -curve_name) |>
> >   dplyr::rename(curve = curve_name)
> > curve_rows <- dplyr::bind_rows(smoothing_rows, regression_rows)
> > ggplot(crash) +
> >   aes(x = times, y = accel) +
> >   geom_point(alpha = 0.4) +
> >   geom_line(
> >     aes(color = curve, linetype = curve),
> >     data = curve_rows,
> >     linewidth = 1
> >   ) +
> >   labs(
> >     x = "Time after impact (milliseconds)",
> >     y = "Head acceleration (g)",
> >     color = NULL,
> >     linetype = NULL
> >   )
> > ```
> >
> > [![Scatterplot of head acceleration against time after impact, with three curves. The smoothing spline and the regression spline with 10 degrees of freedom almost coincide: they stay near 0 until about 13 milliseconds, fall to about -120 near 21 milliseconds, and rise to between 35 and 40 near 32 milliseconds. The regression spline with 4 degrees of freedom starts near 22, falls only to about -67, and rises to about 31 near 41 milliseconds.](generalized-additive-models_files/figure-revealjs/spline-comparison-curves-1.png)](generalized-additive-models_files/figure-revealjs/spline-comparison-curves-1.png "Figure 6.2: Head acceleration in the mcycle data,  with a smoothing spline and two regression splines of time.")
> >
> > Figure 6.2: Head acceleration in the `mcycle` data, with a [smoothing spline](#def-smoothing-spline) and two [regression splines](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) of time.

A smooth from [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html) is a compromise between the two. It has the penalty of a smoothing spline, but its basis is smaller: the default basis has “far fewer [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) than there are data to smooth” ([`mgcv` manual, `smooth.terms`](https://cran.r-project.org/web/packages/mgcv/mgcv.pdf)). If `k` is large enough, the penalty controls the smoothness, so the fit is close to that of a smoothing spline. This chapter calls both of them smoothing splines.

For routine work, we recommend smoothing splines from [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html), with the smoothness chosen by [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml). Then we do not have to choose the number of knots, and the model summary reports the [effective degrees of freedom](#def-effective-degrees-of-freedom) of each smooth.

## 6.6 Smoothing splines in R

Base R has [`smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html), but for any nontrivial use we’ll go through `mgcv`:

Show R code

``` downlit
library(mgcv)

# Univariate smoother, REML smoothness selection
m_ss <- gam(chol ~ s(age, k = 20, bs = "tp"),
            data = wcgs, method = "REML")

# Same idea inside a GLM
m_ss_logistic <- gam(chd ~ s(age, k = 20, bs = "tp"),
                     data = wcgs, family = binomial(),
                     method = "REML")

summary(m_ss)  # reports EDF of the s(age) term
#> 
#> Family: gaussian 
#> Link function: identity 
#> 
#> Formula:
#> chol ~ s(age, k = 20, bs = "tp")
#> 
#> Parametric coefficients:
#>             Estimate Std. Error t value Pr(>|t|)    
#> (Intercept)   226.24       0.76     298   <2e-16 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Approximate significance of smooth terms:
#>        edf Ref.df    F p-value    
#> s(age) 1.6   1.99 13.6 1.2e-06 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> R-sq.(adj) =  0.0085   Deviance explained = 0.901%
#> -REML =  16239  Scale est. = 1814.6    n = 3141
```

[Figure 6.3](#fig-smoothing-spline-age) plots the smooth of age from `m_ss`.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot(
>   m_ss,
>   scheme = 1,
>   xlab = "Age (years)",
>   ylab = "Smooth of age (mg/dL)"
> )
> ```
>
> [![Smooth of age in the cholesterol model, from age 39 to 59, with a shaded band. The curve rises from about -6 at age 39 to about 8 at age 59, and is less steep after age 52. The band is widest at the oldest ages.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-13-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-13-1.png "Figure 6.3: Estimated smooth of age in the model of cholesterol. The smooth has mean zero over the data, and the band extends two standard errors to each side.")
>
> Figure 6.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooth of age in the model of cholesterol. The smooth has mean zero over the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and the band extends two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) to each side.

We’ll return to [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html) in [Chapter 10](#sec-gam-fitting) — the same [`s()`](https://rdrr.io/pkg/mgcv/man/s.html) syntax extends to multi-predictor additive models with no additional machinery.

# 7 Local regression

Adapted from James et al. [\[1, pp. 304–306\]](#ref-james2021islr2e).

**Local regression**, also called **LOESS** (LOcally Estimated Scatterplot Smoothing) or **LOWESS**, takes yet another approach to nonlinear regression: instead of fitting a single global model with flexible basis functions, it fits **many local models**, one for each point on the $x$-axis where we want a prediction.

## 7.1 The local fit

> **NOTE:**
>
> **Definition 7.1 (Tricube kernel)**
>
> The **tricube kernel** is the function that gives weight 1 to $u = 0$, less weight to a $u$ with a larger [absolute value](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) $\mathopen{}\left|u\right|\mathclose{}$, and weight 0 once $\mathopen{}\left|u\right|\mathclose{}$ reaches 1 [\[20\]](#ref-wikipedia_local_regression):
>
> $$K(u) \stackrel{\text{def}}{=}(1 - \mathopen{}\left|u\right|\mathclose{}^3)^3 {\mathbb{1}\mathopen{}\left(\mathopen{}\left|u\right|\mathclose{} \le 1\right)\mathclose{}} \tag{7.1}$$

> **NOTE:**
>
> **Example 7.1 (Weights from the tricube kernel)** Here are three weights from the [tricube kernel](#def-tricube-kernel):
>
> $$\begin{aligned}
> K(0) &= (1 - 0)^3 = 1
> \\
> K(0.5) &= (1 - 0.125)^3 \approx 0.67
> \\
> K(2) &= 0
> && \text{(because } \mathopen{}\left|2\right|\mathclose{} > 1 \text{)}
> \end{aligned}
> \tag{7.2}$$
>
> [Figure 7.1](#fig-tricube-kernel) shows the weight for every $u$ from $-2$ to 2.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tricube <- function(u) {
> >   inside <- abs(u) <= 1
> >   inside * (1 - abs(u)^3)^3
> > }
> > u_grid <- seq(-2, 2, by = 0.01)
> > tricube_curve <- data.frame(u = u_grid)
> > tricube_curve$weight <- tricube(tricube_curve$u)
> > u_dots <- c(0, 0.5, 2)
> > tricube_dots <- data.frame(u = u_dots)
> > tricube_dots$weight <- tricube(tricube_dots$u)
> >
> > ggplot(tricube_curve) +
> >   aes(x = u, y = weight) +
> >   geom_line(color = "#0072B2", linewidth = 0.8) +
> >   geom_point(data = tricube_dots, size = 3) +
> >   labs(x = "Kernel input, u", y = "Weight K(u)")
> > ```
> >
> > [![The tricube kernel weight against u, for u from -2 to 2. The curve is 0 up to -1, rises to a flat top of 1 at 0, and falls back to 0 at 1, where it stays. Dots mark a weight of 1 at 0, about 0.67 at 0.5, and 0 at 2.](generalized-additive-models_files/figure-revealjs/tricube-kernel-1.png)](generalized-additive-models_files/figure-revealjs/tricube-kernel-1.png "Figure 7.1: The tricube kernel K(u). The dots are the three values in Equation 7.2.")
> >
> > Figure 7.1: The [tricube kernel](#def-tricube-kernel) $K(u)$. The dots are the three values in [Equation 7.2](#eq-tricube-values).

> **NOTE:**
>
> **Definition 7.2 (Local regression estimate at** $x_0$)
>
> To [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the regression function $f(x_0)$ at a value $x_0$ of the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$:
>
> 1.  Choose a bandwidth $s \in (0, 1]$, also called the [span](https://morrison-lab.github.io/lds/chapters/non-parametric-models.html#def-span). Take the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) $s$ of the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in the [training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) with $x_{i}$ closest to $x_0$. These observations are the local neighborhood. Let $h$ be the largest $\mathopen{}\left|x_{i}- x_0\right|\mathclose{}$ among them.
> 2.  Weight each observation, with higher weight for values closer to $x_0$ and zero weight for values outside the neighborhood. The standard choice is the [tricube kernel](#def-tricube-kernel) $K$, which gives the weight $w_i = K\mathopen{}\left((x_{i}- x_0)/h\right)\mathclose{}$.
> 3.  Fit a [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) of low [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) $d$ (constant, linear, or [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial)) by weighted [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), using those weights.
>
> The **local regression estimate** at $x_0$ is the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) there, which is the constant term $\hat{a}_0$ of that polynomial [\[20\]](#ref-wikipedia_local_regression):
>
> $$\hat{f}(x_0) \stackrel{\text{def}}{=}\hat{a}_0,
> \qquad
> (\hat{a}_0, \ldots, \hat{a}_d) = \arg \min_{a_0, \ldots, a_d}
> \sum_{i=1}^nw_i {\mathopen{}\left(y_{i} - \sum_{j=0}^{d} a_j (x_{i}- x_0)^j\right)\mathclose{}}^2
> \tag{7.3}$$

> **NOTE:**
>
> **Example 7.2 (LOESS fit on age–cholesterol)** To smooth the relationship between age and total cholesterol in the WCGS data using LOESS with a span of 0.5:
>
> Show R code
>
> ``` downlit
> m_loess <- loess(chol ~ age, data = wcgs, span = 0.5)
> ```
>
> At age 50, the local neighborhood is the 50% of observations with ages closest to 50. Each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in that window is weighted by the [tricube kernel](#def-tricube-kernel) — down-weighted as its age moves away from 50, with zero weight outside the window. By default, [`loess()`](https://rdrr.io/r/stats/loess.html) fits a [quadratic polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) (`degree = 2`). So the predicted cholesterol at age 50 is the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) from a weighted [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) regression on age and its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) over that neighborhood, as [Figure 7.2](#fig-local-regression) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > distance <- abs(wcgs$age - 50)
> > half_width <- sort(distance)[floor(0.5 * nrow(wcgs))]
> > wcgs$kernel_weight <- pmax(1 - (distance / half_width)^3, 0)^3
> > fit_local <- lm(chol ~ age + I(age^2), data = wcgs, weights = kernel_weight)
> > window_fit <- data.frame(
> >   age = seq(50 - half_width, 50 + half_width, length.out = 100)
> > )
> > window_fit$chol <- predict(fit_local, window_fit)
> > loess_curve <- data.frame(age = seq(39, 59, by = 0.1))
> > loess_curve$chol <- predict(m_loess, loess_curve)
> > fit_at_target <- data.frame(age = 50)
> > fit_at_target$chol <- predict(fit_local, fit_at_target)
> > stopifnot(abs(fit_at_target$chol - predict(m_loess, fit_at_target)) < 0.5)
> > mean_by_age <- aggregate(
> >   cbind(chol, kernel_weight) ~ age,
> >   data = wcgs, FUN = mean
> > )
> > ggplot(mean_by_age) +
> >   aes(x = age, y = chol) +
> >   geom_point(aes(size = kernel_weight), color = "gray50") +
> >   geom_line(data = loess_curve, linetype = "dashed") +
> >   geom_line(data = window_fit, color = "#D55E00", linewidth = 1.2) +
> >   geom_point(data = fit_at_target, color = "#D55E00", size = 4, shape = 18) +
> >   scale_size_continuous(range = c(0.5, 5)) +
> >   labs(
> >     x = "Age (years)", y = "Cholesterol (mg/dL)",
> >     size = "Kernel weight at age 50"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Mean cholesterol against age from 39 to 59 years, one gray dot per age. The dots are largest near age 50 and shrink to the smallest size at ages 44 and 56. A solid orange parabola runs from age 44 to age 56 and peaks near age 53. A dashed curve for the whole age range meets the parabola at age 50, where a diamond marks the prediction of about 232 mg/dL.](generalized-additive-models_files/figure-revealjs/local-regression-at-50-1.png)](generalized-additive-models_files/figure-revealjs/local-regression-at-50-1.png "Figure 7.2: LOESS predicts cholesterol at age 50 from a curve fit to the nearby ages. Each dot is the mean cholesterol at one age. The solid curve is the local fit for age 50, and the diamond is its value there. The dashed curve joins the LOESS predictions at all the ages.")
> >
> > Figure 7.2: LOESS [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) cholesterol at age 50 from a curve fit to the nearby ages. Each dot is the mean cholesterol at one age. The solid curve is the local fit for age 50, and the diamond is its value there. The dashed curve joins the LOESS [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) at all the ages.

> **NOTE:**
>
> *Remark 7.1* (From local fits to a fitted curve). To get the entire fitted curve, repeat for a dense grid of $x_0$ values and connect the resulting predictions.

> **NOTE:**
>
> **Theorem 7.1 (A local constant fit is a kernel-weighted average)** Suppose that the [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) in [Definition 7.2](#def-local-regression) is a constant $a$, of [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) 0. Let $w_i$ be the [tricube kernel](#def-tricube-kernel) weight of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ at the value $x_0$, and suppose that the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the weights is positive ($\sum_{i=1}^nw_i> 0$). The [local regression estimate at](#def-local-regression) $x_0$, $\hat{f}(x_0)$, is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[18, Sec. 6.1\]](#ref-hastie2009esl2e):
>
> $$\hat{f}(x_0) = \frac{\sum_{i=1}^nw_iy_i}{\sum_{i=1}^nw_i}
> \tag{7.4}$$

> **NOTE:**
>
> *Proof*. Let $Q(a)$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [weighted sum](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-sum) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) that [Equation 7.3](#eq-local-regression) [minimizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) over the constant $a$:
>
> $$Q(a) = \sum_{i=1}^nw_i{\mathopen{}\left(y_i - a\right)\mathclose{}}^2
> \tag{7.5}$$
>
> First, we take the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $Q'(a)$:
>
> $$\begin{aligned}
> Q'(a)
> &= \sum_{i=1}^nw_i\cdot 2 {\mathopen{}\left(y_i - a\right)\mathclose{}} \cdot (-1)
> && \text{(chain rule, term by term)}
> \\ &= \sum_{i=1}^n(-2 w_i) {\mathopen{}\left(y_i - a\right)\mathclose{}}
> && \text{(multiply the constants)}
> \\ &= \sum_{i=1}^n\mathopen{}\left(-2 w_iy_i+ 2 a w_i\right)\mathclose{}
> && \text{(distribute)}
> \\ &= -2 \sum_{i=1}^nw_iy_i+ 2 a \sum_{i=1}^nw_i
> && \text{(sum each term separately)}
> \end{aligned}
> \tag{7.6}$$
>
> Next, we solve $Q'(a) = 0$:
>
> $$\begin{aligned}
> -2 \sum_{i=1}^nw_iy_i+ 2 a \sum_{i=1}^nw_i&= 0
> && \text{(set the derivative to zero)}
> \\ 2 a \sum_{i=1}^nw_i&= 2 \sum_{i=1}^nw_iy_i
> && \text{(add } 2 \textstyle\sum_{i=1}^nw_iy_i\text{ to both sides)}
> \\ a &= \frac{\sum_{i=1}^nw_iy_i}{\sum_{i=1}^nw_i}
> && \text{(divide by } 2 \textstyle\sum_{i=1}^nw_i> 0\text{)}
> \end{aligned}
> \tag{7.7}$$
>
> Finally, the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) $Q''(a)$ is positive for every $a$:
>
> $$Q''(a) = 2 \sum_{i=1}^nw_i> 0
> \tag{7.8}$$
>
> According to the [second-derivative test for convexity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-hessian), $Q$ is a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function). [Every stationary point of a convex function minimizes it](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary), so the solution in [Equation 7.7](#eq-local-constant-minimizer) minimizes $Q(a)$.

> **NOTE:**
>
> **Example 7.3 (A tricube-weighted average)** Suppose we want the [local regression estimate at](#def-local-regression) zero, from a neighborhood of five hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) whose farthest members are one unit away. [Table 7.1](#tbl-local-constant) lists their [tricube kernel](#def-tricube-kernel) weights $w_i= K(x_i- 0)$.
>
> > **NOTE:**
> >
> > | $x_i$  | $y_i$ | $w_i= (1 - \mathopen{}\left|x_i\right|\mathclose{}^3)^3$ |
> > |:------:|:-----:|:--------------------------------------------------------:|
> > |  $-1$  |  10   |                     $(1 - 1)^3 = 0$                      |
> > | $-0.5$ |   2   |              $(1 - 0.125)^3 \approx 0.6699$              |
> > |  $0$   |   3   |                     $(1 - 0)^3 = 1$                      |
> > | $0.5$  |   7   |              $(1 - 0.125)^3 \approx 0.6699$              |
> > |  $1$   |  10   |                     $(1 - 1)^3 = 0$                      |
> >
> > Table 7.1: Five hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and their [tricube kernel](#def-tricube-kernel) weights for an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at zero.
>
> [Theorem 7.1](#thm-local-constant) gives the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \hat{f}(0)
> &= \frac{0 \cdot 10 + 0.6699 \cdot 2 + 1 \cdot 3 + 0.6699 \cdot 7 + 0 \cdot 10}
> {0 + 0.6699 + 1 + 0.6699 + 0}
> && \text{(substitute)}
> \\ &\approx \frac{0 + 1.3398 + 3 + 4.6893 + 0}{0 + 0.6699 + 1 + 0.6699 + 0}
> && \text{(multiply)}
> \\ &= \frac{9.0291}{2.3398}
> && \text{(add)}
> \\ &\approx 3.859
> && \text{(divide)}
> \end{aligned}
> \tag{7.9}$$
>
> [Figure 7.3](#fig-local-constant) shows the estimate beside the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of all five [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), $32/5 = 6.4$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > local_example <- tibble::tribble(
> >   ~x, ~y,
> >   -1, 10,
> >   -0.5, 2,
> >   0, 3,
> >   0.5, 7,
> >   1, 10
> > ) |>
> >   dplyr::mutate(w = (1 - abs(x)^3)^3)
> > local_fit <- weighted.mean(local_example$y, local_example$w)
> > local_mean <- mean(local_example$y)
> > zero_weight <- dplyr::filter(local_example, w == 0)
> > local_example |>
> >   dplyr::filter(w > 0) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = x, y = y) +
> >   ggplot2::geom_hline(yintercept = local_mean, linetype = "dashed") +
> >   ggplot2::geom_point(ggplot2::aes(size = w)) +
> >   ggplot2::geom_point(data = zero_weight, shape = 4, size = 3) +
> >   ggplot2::annotate(
> >     "point", x = 0, y = local_fit, shape = 18, size = 5, color = "#D55E00"
> >   ) +
> >   ggplot2::scale_size_area(max_size = 6) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(x = "Covariate x", y = "Outcome y", size = "Weight")
> > ```
> >
> > [![Five dots, larger for a larger weight. The largest is at x = 0, and the two at x = -1 and x = 1 are crosses. A diamond at x = 0 marks the fit, at 3.9. A dashed horizontal line at 6.4 marks the mean of all five outcomes.](generalized-additive-models_files/figure-revealjs/local-constant-plot-1.png)](generalized-additive-models_files/figure-revealjs/local-constant-plot-1.png "Figure 7.3: The local regression estimate at zero (diamond). Each dot is an observation with a larger area for a larger weight, and each cross is one with weight zero. The dashed line marks the unweighted sample mean.")
> >
> > Figure 7.3: The [local regression estimate at](#def-local-regression) zero (diamond). Each dot is an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with a larger area for a larger weight, and each cross is one with weight zero. The dashed line marks the unweighted [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> The two observations one unit away get zero weight, so their large outcomes do not affect the fit. The observation at zero gets more weight than those half a unit away.

## 7.2 Strengths

- **Conceptually simple.** No basis functions, no penalty matrices. The idea is to “fit a line or a [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola) through the nearby [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space), and call that the curve at this $x$.”
- **Each part of the curve follows the nearby [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).** The fit at $x$ gives zero weight to every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) outside the neighborhood of $x$ [\[1, p. 306\]](#ref-james2021islr2e).
- **Robust to [outliers](../chapters/linear-model-diagnostics.llms.md#def-lm-outlier), if asked.** With `family = "symmetric"`, [`loess()`](https://rdrr.io/r/stats/loess.html) iteratively down-weights [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with large [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted). The default, `family = "gaussian"`, does not.

## 7.3 Limitations

- **No global model.** A [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) at a new $x$ needs a new weighted [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit, and so needs the whole [training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) [\[1, p. 305\]](#ref-james2021islr2e). No small set of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) describes the curve, and [`summary()`](https://rdrr.io/r/base/summary.html) of a [`loess()`](https://rdrr.io/r/stats/loess.html) fit does not [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) whether the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is associated with the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).
- **Hard to extend to many predictors.** With more predictors, a neighborhood that holds the same share of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) covers more of the [range of](https://morrison-lab.github.io/mds/algebra-sums.html#def-range-of-variable) each one. For example, suppose that the data are spread evenly over a cube with one side per predictor. A smaller cube that holds 10% of the data has sides that cover 10% of the [range](https://morrison-lab.github.io/mds/algebra-sums.html#def-range-of-variable) for 1 predictor, 46% for 3 predictors, and 63% for 5. Local regression can perform poorly when the number of [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) is much larger than 3 or 4, because few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are close to the point of interest [\[1, p. 306\]](#ref-james2021islr2e).
- **Bandwidth selection.** Like the [smoothing parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ of a [smoothing spline](#def-smoothing-spline), the [span](https://morrison-lab.github.io/lds/chapters/non-parametric-models.html#def-span) $s$ sets the [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility) of the fit. We can choose it by [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) or set it directly [\[1, pp. 305–306\]](#ref-james2021islr2e). [`loess()`](https://rdrr.io/r/stats/loess.html) does not choose it: the default is `span = 0.75`.

## 7.4 Local regression in R

[Figure 7.4](#fig-loess-cholesterol-age) adds a LOESS curve to a [scatter plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) of the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # loess() and predict() give the numbers;
> # in a plot, ggplot2 can fit the same curve.
> m_loess <- loess(chol ~ age, data = wcgs, span = 0.5)
> ages <- data.frame(age = 39:59)
> ages$fit <- predict(m_loess, newdata = ages)
>
> ggplot(wcgs) +
>   aes(x = age, y = chol) +
>   geom_point(alpha = 0.2) +
>   geom_smooth(method = "loess", formula = y ~ x, span = 0.5) +
>   labs(x = "Age (years)", y = "Cholesterol (mg/dL)")
> ```
>
> [![Scatter plot of cholesterol against age, from 39 to 59 years, with a LOESS curve. Most cholesterol values are between 120 and 350 mg/dL at every age. The curve is nearly level: it rises from about 221 at age 39 to about 233 near age 52.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-15-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-15-1.png "Figure 7.4: Cholesterol against age in the WCGS data, with a LOESS curve that uses the nearest half of the data at each age, and its 95% confidence band.")
>
> Figure 7.4: Cholesterol against age in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with a LOESS curve that uses the nearest half of the data at each age, and its 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

For most modeling work in this chapter we’ll prefer the smoothing-spline approach via [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html), which produces a global fit with full inferential machinery. We use LOESS as a diagnostic smoother: we draw it over a [scatter plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) to check whether a parametric fit misses a curve.

# 8 Method comparison on a shared synthetic dataset

This section illustrates the methods of [Chapter 2](#sec-polynomial-regression) through [Chapter 7](#sec-local-regression) on a shared synthetic dataset, so the strengths and failure modes can be compared side-by-side.

We generate $n = 200$ noisy [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) from a smooth nonlinear [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function)

$$f(x) = {\sin\mathopen{}\left(x\right)\mathclose{}} + 0.3 {\sin\mathopen{}\left(3 x\right)\mathclose{}}, \quad x\in [0, 2\pi] \tag{8.1}$$

with additive [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) noise ($\sigma= 0.4$). The truth is bumpy enough to show how the methods differ.

We fit seven models. We chose 5 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) with equal [counts](https://morrison-lab.github.io/sds/data.html#def-count) for the step function, so that each bin mean is an [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of 40 observations. To compare a stiff curve with a flexible one, we gave the natural [cubic spline](#def-spline) 6 [degrees of freedom](#def-effective-degrees-of-freedom) and the [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) twice as many (not counting the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept)). [Figure 8.1](#fig-method-comparison-overlay) shows the fits with their 95% bands.

Show R code

``` downlit
# Natural cubic spline, 6 df: interior knots at quantiles of x.
# Step function: 5 bins with equal counts. The outer breaks are the limits
# of x, so that every grid point falls in a bin.
breaks <- quantile(demo_data$x, probs = seq(0, 1, length.out = 6))
breaks[c(1L, length(breaks))] <- x_lim

fits <- list(
  "Linear" = lm(y ~ x, data = demo_data),
  "Quadratic" = lm(y ~ poly(x, 2), data = demo_data),
  "Degree-12 polynomial" = lm(y ~ poly(x, 12), data = demo_data),
  "Step function (5 bins)" = lm(
    y ~ cut(x, breaks = breaks, include.lowest = TRUE), data = demo_data
  ),
  "Natural cubic spline (6 df)" = lm(
    y ~ splines::ns(x, df = 6), data = demo_data
  ),
  "Smoothing spline (REML)" = mgcv::gam(
    y ~ s(x, bs = "tp", k = 20), data = demo_data, method = "REML"
  ),
  "LOESS (span = 0.5)" = loess(y ~ x, data = demo_data, span = 0.5)
)
stopifnot(fits[["Smoothing spline (REML)"]]$converged)
bands <- do.call(rbind, Map(predict_band, fits, names(fits)))
bands$method <- factor(bands$method, levels = names(fits))
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(bands) +
>   aes(x = x) +
>   geom_point(
>     data = demo_data, aes(y = y),
>     alpha = 0.3, size = 0.8
>   ) +
>   geom_ribbon(aes(ymin = lower, ymax = upper), fill = "#D55E00", alpha = 0.3) +
>   geom_line(aes(y = truth, color = "Truth"), linewidth = 0.8) +
>   geom_line(aes(y = fit, color = "Fitted curve"), linewidth = 0.8) +
>   facet_wrap(~method, ncol = 2) +
>   scale_color_manual(
>     name = NULL,
>     values = c("Truth" = "black", "Fitted curve" = "#D55E00")
>   ) +
>   labs(x = "Predictor, x", y = "Response, y") +
>   theme(legend.position = "bottom")
> ```
>
> [![Seven panels, one per method. Each shows the same scattered dots, the true curve in black, and a fitted curve with a band in orange. The true curve has two humps up to about x = 3 and two dips after it. The straight line and the quadratic slope down through the middle and miss the humps. The degree-12 polynomial follows the curve but wiggles, and its band widens sharply at both ends. The step function has flat pieces with two large jumps. The natural cubic spline misses the rise at the left end and the rise at the right end. The smoothing spline follows the curve closely, and LOESS follows it with flatter humps.](generalized-additive-models_files/figure-revealjs/method-comparison-plot-1.png)](generalized-additive-models_files/figure-revealjs/method-comparison-plot-1.png "Figure 8.1: Seven ways to fit the same 200 observations differ most where the true curve bends. The dots are the observations, and the shaded regions are 95% pointwise confidence bands for the mean.")
>
> Figure 8.1: Seven ways to fit the same 200 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) differ most where the true curve bends. The dots are the observations, and the shaded regions are 95% pointwise [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the mean.

To put a number on each fit, we use the [root mean squared error](https://morrison-lab.github.io/sds/model-validation.html#def-prediction-rmse) (RMSE) over $m = 400$ equally spaced values $x_1, \ldots, x_m$ from the smallest to the largest [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of $x$:

$$\operatorname{RMSE}= \sqrt{\frac{1}{m}\sum_{j=1}^{m} {\mathopen{}\left(\hat{f}(x_j) - f(x_j)\right)\mathclose{}}^2} \tag{8.2}$$

Here the RMSE compares each fit with the true curve, which we know because we simulated the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). [Table 8.1](#tbl-method-comparison) reports it, with the share of those values at which the band contains the true curve.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> comparison <- do.call(rbind, lapply(split(bands, bands$method), function(b) {
>   data.frame(
>     method = as.character(b$method[1]),
>     rmse = sqrt(mean((b$fit - b$truth)^2)),
>     coverage = mean(b$lower <= b$truth & b$truth <= b$upper)
>   )
> }))
> knitr::kable(
>   transform(comparison, coverage = 100 * coverage),
>   digits = c(0, 2, 0), row.names = FALSE,
>   col.names = c("Method", "RMSE", "Truth inside band (%)")
> )
> ```
>
> | Method                      | RMSE | Truth inside band (%) |
> |:----------------------------|-----:|----------------------:|
> | Linear                      | 0.41 |                    12 |
> | Quadratic                   | 0.41 |                    16 |
> | Degree-12 polynomial        | 0.14 |                    88 |
> | Step function (5 bins)      | 0.29 |                    57 |
> | Natural cubic spline (6 df) | 0.20 |                    51 |
> | Smoothing spline (REML)     | 0.11 |                    91 |
> | LOESS (span = 0.5)          | 0.15 |                    73 |
>
> Table 8.1: The [smoothing spline](#def-smoothing-spline) has the smallest RMSE on this dataset, and the straight line and the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) have the largest.

## 8.1 Takeaways

- **A band is only as good as the shape of its curve.** The band around the straight line is narrow, yet it contains the truth at only 12% of the values. A pointwise [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) describes the variability of the [fitted curve](../chapters/Linear-models-overview.llms.md#def-fitted-value). It says nothing about the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) from choosing too stiff a shape.
- **Too few [degrees of freedom](#def-effective-degrees-of-freedom) leave bias, in [splines](#def-spline) too.** The natural [cubic spline](#def-spline) with 6 degrees of freedom is too stiff for this curve. It misses the bends near both ends, and its RMSE (0.20) is larger than that of the degree-12 [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) (0.14).
- **High-degree polynomials are least certain at the ends.** At the smallest [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of $x$, the band of the degree-12 polynomial is 4.3 times as wide as it is at $x= \pi$. For the [smoothing spline](#def-smoothing-spline), that [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is 2.2. This polynomial does well here because 200 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) cover the whole [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval). Polynomials beyond [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) 3 or 4 can take strange shapes near the ends [\[1, p. 290\]](#ref-james2021islr2e), and sparser [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) would make those shapes worse.
- **A REML-selected [smoothing spline](#def-smoothing-spline) doesn’t require a degrees-of-freedom choice.** The `df = 6` for the natural cubic spline was a modeler choice. The REML smoothing spline picked its own smoothness from the data. It uses 9.2 [effective degrees of freedom](#def-effective-degrees-of-freedom) without the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), and it has the smallest RMSE here.
- **LOESS follows the same broad shape as the smoothing spline.** With this [span](https://morrison-lab.github.io/lds/chapters/non-parametric-models.html#def-span) it flattens the humps, so its RMSE is larger (0.15). In practice, the two methods differ most in how a model can grow. [`loess()`](https://rdrr.io/r/stats/loess.html) accepts at most four [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) ([R manual, `loess`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/loess.html)) and has no way to add other terms. A spline is one more set of [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) in a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model).
- **Step functions are for categorization, not smoothing.** The 5-bin step function follows the broad shape but jumps at each cutpoint. In epidemiologic data where [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) have substantive meaning (clinical BMI categories, age groups), the interpretability benefit can outweigh what is lost within each bin.

# 9 Generalized additive models

Adapted from James et al. [\[1, pp. 306–311\]](#ref-james2021islr2e) and Wood [\[2, Ch. 4–7\]](#ref-wood2017generalized).

We’re now ready to assemble the [generalized additive model](#def-gam). It gives each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) its own smoother, such as a [regression spline](#sec-regression-splines), a [smoothing spline](#sec-smoothing-splines), or a [local regression](#sec-local-regression), and adds the smoothers together to form the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

## 9.1 The GAM formulation

> **NOTE:**
>
> **Definition 9.1 (Generalized additive model)**
>
> Let $Y$ be an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) whose [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) comes from an [exponential family](https://morrison-lab.github.io/sds/exponential-families.html#def-exponential-family) ([Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial), [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson), etc.), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= (X_1, \ldots, X_p)$ be [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). A **generalized additive model** (GAM) specifies [\[21\]](#ref-wikipedia_generalized_additive_model):
>
> $${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}} = \beta_0 + f_1(x_1) + f_2(x_2) + \cdots + f_p(x_p) \tag{9.1}$$
>
> - $g$ is a [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) as in a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm): the identity for Gaussian, the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) for binary, and the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) for Poisson.
> - Each $f_j$ is a smooth function of predictor $j$, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
> - $\beta_0$ is an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), sometimes absorbed into one of the $f_j$ by a centering constraint.

> **NOTE:**
>
> **Example 9.1 (GAM for CHD risk)**
>
> Take three [continuous predictors](https://morrison-lab.github.io/sds/data.html#def-continuous-var) of coronary heart disease (CHD) from the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set): age, systolic blood pressure, and cholesterol. A [GAM](#def-gam) for CHD with a [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn) is:
>
> $$\begin{aligned}
> &{\operatorname{logit}\mathopen{}\left\{{{\Pr\mathopen{}\left(\text{chd69} = 1 \mid\text{age}, \text{sbp}, \text{chol}\right)\mathclose{}}}\right\}\mathclose{}}
> \\ &= \beta_0 + f_1(\text{age}) + f_2(\text{sbp}) + f_3(\text{chol})
> \end{aligned}
> \tag{9.2}$$
>
> Each $f_j$ is a [smoothing spline](#def-smoothing-spline) whose [smoothing parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) is chosen by [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml). We can plot the three curves separately. The first curve, for example, shows whether the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logit-fn) of CHD rise linearly with age.

> **NOTE:**
>
> *Remark 9.1* (What counts as a smooth function). A “smooth function” in practice means a regression spline, [smoothing spline](#def-smoothing-spline), or other smoother — anything that is a [basis expansion](#def-basis-expansion) in one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), with the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_{jk}$ [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) jointly across all predictors:
>
> $$f_j(x_j) = \sum_{k=1}^{K_j} \beta_{jk} b_{jk}(x_j) \tag{9.3}$$

The model class includes ordinary linear regression as a special case (every $f_j$ is just $\beta_j x_j$) and ordinary GLMs as another special case (same — every $f_j$ linear, with the right link function). The point of the GAM extension is to let *some* $f_j$ be nonlinear while keeping the predictor contributions additive.

## 9.2 What the additive structure gives you

The additive structure makes [GAMs](#def-gam) less flexible than a fully nonparametric model, which allows arbitrary [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) among [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors):

$${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}} = f(x_1, x_2, \ldots, x_p) \tag{9.4}$$

In return, GAMs gain:

- **Interpretability per predictor.** Each $f_j$ can be plotted on its own axis as the predicted shift in the linear predictor as $X_j$ varies, holding the other predictors fixed. The same partial-effect intuition that makes linear-model coefficients useful carries over.
- **Avoidance of the curse of dimensionality.** If $m$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) cover the values of one predictor well enough to fit a smooth, then covering the combinations of $p$ predictors as densely takes about $m^p$ observations. Additivity is a structural assumption that makes the problem tractable even with several predictors.
- **Direct extension of GLM workflow.** The link function $g$, exponential-family likelihood, residual diagnostics, and AIC comparisons all work essentially unchanged — GAMs are GLMs in spline coordinates.

## 9.3 Adding interactions and tensor smooths

The strict-additivity restriction can be relaxed in these ways:

- **Predictor-by-factor interactions.** A smooth that varies by category — e.g. an age effect that’s different for Type A and Type B behavior patterns (`dibpat`) — is fit via `s(age, by = dibpat)` in `mgcv`. This term gives each level its own smooth: $f_A(\text{age}) \cdot {\mathbb{1}\mathopen{}\left(\text{dibpat} = \text{Type A}\right)\mathclose{}} + f_B(\text{age}) \cdot {\mathbb{1}\mathopen{}\left(\text{dibpat} = \text{Type B}\right)\mathclose{}}$. When `dibpat` is a factor, this syntax requires an accompanying parametric main effect for identifiability (each level’s smooth is centered to have mean zero over all the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the level-specific [intercept terms](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) have to come from somewhere else). The correct idiom is:

  Show R code
  ``` downlit
  gam(chol ~ dibpat + s(age, by = dibpat), data = wcgs, method = "REML")
  #> 
  #> Family: gaussian 
  #> Link function: identity 
  #> 
  #> Formula:
  #> chol ~ dibpat + s(age, by = dibpat)
  #> 
  #> Estimated degrees of freedom:
  #> 1.02 1.03  total = 4.05 
  #> 
  #> REML score: 16231.9
  ```

  The result is still additive in the *factors*, but allows separate smooth shapes within each level.

- **Tensor-product smooths.** A genuine two-dimensional smooth surface in two continuous predictors — e.g. $f(\text{age}, \text{bmi})$ — fit via `te(age, bmi)` in `mgcv`. Each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) has its own smoothing penalty, so the fit does not change when we change the units of a predictor [\[2, p. 187\]](#ref-wood2017generalized). We recommend [`te()`](https://rdrr.io/pkg/mgcv/man/te.html) for predictors with different units, such as age in years and BMI in $\text{kg}/\text{m}^2$.

- **Isotropic smooths.** The term `s(age, bmi)` also fits a surface, but with one penalty for both predictors. It “tries to achieve the same smoothness per unit change” in both of them [\[2, p. 238\]](#ref-wood2017generalized), so the fit depends on their units, as [Example 9.2](#exm-tensor-smooth-units) shows. Isotropic smooths are often used for spatial data [\[2, p. 237\]](#ref-wood2017generalized). We recommend them only when both predictors have the same units.

We recommend starting with the additive model, and adding a tensor-product smooth when the interaction between two continuous predictors is part of the scientific question. Examples are models of air pollution by location and time, and of mortality by age and calendar year.

> **NOTE:**
>
> **Example 9.2 (In the WCGS data, the units of age change an isotropic smooth but not a tensor-product smooth)**
>
> We fit a surface for cholesterol by age and BMI in two ways, with age in years, in months, and in decades, and compare the [effective degrees of freedom](#def-effective-degrees-of-freedom) (EDF):
>
> Show R code
>
> ``` downlit
> ages_by_unit <- list(
>   years = wcgs$age,
>   months = wcgs$age * 12,
>   decades = wcgs$age / 10
> )
>
> fit_surface <- function(age_in_unit, formula) {
>   wcgs_in_unit <- wcgs |> dplyr::mutate(age = age_in_unit)
>   mgcv::gam(formula, data = wcgs_in_unit, method = "REML")
> }
>
> isotropic <- chol ~ s(age, bmi)
> tensor <- chol ~ te(age, bmi)
> fits_isotropic <- purrr::map(ages_by_unit, fit_surface, isotropic)
> fits_tensor <- purrr::map(ages_by_unit, fit_surface, tensor)
>
> total_edf <- function(fit) sum(fit$edf)
> edf_isotropic <- purrr::map_dbl(fits_isotropic, total_edf)
> edf_tensor <- purrr::map_dbl(fits_tensor, total_edf)
>
> rbind("s(age, bmi)" = edf_isotropic, "te(age, bmi)" = edf_tensor) |>
>   round(1)
> #>              years months decades
> #> s(age, bmi)    7.5    3.9     6.9
> #> te(age, bmi)   6.2    6.2     6.2
> ```
>
> - **Tensor-product smooth:** the three fits are the same.
> - **Isotropic smooth:** the EDF depends on the units, and the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) cholesterol of one man changes by 11.4 mg/dL when age is in months instead of years.

## 9.4 Modeling more than the mean

A GAM describes how the mean of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) depends on the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). The spread of the outcome can depend on them too.

> **NOTE:**
>
> **Definition 9.2 (Distributional regression model, GAMLSS)** Let the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, given the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, have a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with $K$ parameters, $\theta_1, \ldots, \theta_K$. A **distributional regression model** gives each parameter $\theta_k$ its own [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) $g_k$, its own [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $\beta_{0k}$, and its own [smooth function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function) $f_{jk}$ of each predictor $x_j$:
>
> $$g_k(\theta_k(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})) = \beta_{0k} + \sum_{j=1}^pf_{jk}(x_j) \tag{9.5}$$
>
> The model is also called a **generalized additive model for location, scale, and shape** (GAMLSS) [\[22\]](#ref-rigby2005gamlss).

> **NOTE:**
>
> **Example 9.3 (Blood pressure varies more among older men)** In the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), older men have higher systolic blood pressure on average, and their blood pressures are also more spread out. We compare two [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) models: one with the same [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) at every age, and one with a [smooth function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function) of age for the mean and another for the standard deviation. The [`gaulss()`](https://rdrr.io/pkg/mgcv/man/gaulss.html) family in `mgcv` fits the second model from a list. The first `formula` in the list is for the mean, and the second is for the standard deviation.
>
> Show R code
>
> ``` downlit
> sbp_constant <- gam(sbp ~ s(age), data = wcgs, method = "REML")
> sbp_spread <- gam(
>   list(sbp ~ s(age), ~ s(age)),
>   family = gaulss(), data = wcgs, method = "REML"
> )
> AIC(sbp_constant, sbp_spread)
> ```
>
> The second model has the smaller [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic).
>
> Show R code
>
> ``` downlit
> ages <- data.frame(age = 39:59)
> sbp_spread_fit <- predict(sbp_spread, ages, type = "response")
> # gaulss() predicts the reciprocal of the standard deviation
> sbp_spread_sd <- 1 / sbp_spread_fit[, 2]
> oldest <- nrow(ages)
> prob_high_sbp <- function(mean, sd) {
>   pnorm(160, mean = mean, sd = sd, lower.tail = FALSE)
> }
> ```
>
> Its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) standard deviation rises from 11.9 mm Hg at age 39 to 17.5 mm Hg at age 59 ([Figure 9.1](#fig-gam-sbp-distributional)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > constant_fit <- predict(sbp_constant, ages, se.fit = TRUE)
> > constant_df <- df.residual(sbp_constant)
> > spread_fit <- predict(sbp_spread, ages, se.fit = TRUE)
> > # gaulss() models log(standard deviation - 0.01)
> > spread_sd <- function(z) {
> >   exp(spread_fit$fit[, 2] + z * spread_fit$se.fit[, 2]) + 0.01
> > }
> > z <- qnorm(0.975)
> > sbp_quantities <- c("Mean", "Standard deviation")
> > sbp_curves <- data.frame(
> >   age = rep(ages$age, 4),
> >   value = c(
> >     constant_fit$fit,
> >     rep(sqrt(sbp_constant$sig2), nrow(ages)),
> >     spread_fit$fit[, 1],
> >     spread_sd(0)
> >   ),
> >   lower = c(
> >     constant_fit$fit - z * constant_fit$se.fit,
> >     rep(
> >       sqrt(sbp_constant$sig2 * constant_df / qchisq(0.975, constant_df)),
> >       nrow(ages)
> >     ),
> >     spread_fit$fit[, 1] - z * spread_fit$se.fit[, 1],
> >     spread_sd(-z)
> >   ),
> >   upper = c(
> >     constant_fit$fit + z * constant_fit$se.fit,
> >     rep(
> >       sqrt(sbp_constant$sig2 * constant_df / qchisq(0.025, constant_df)),
> >       nrow(ages)
> >     ),
> >     spread_fit$fit[, 1] + z * spread_fit$se.fit[, 1],
> >     spread_sd(z)
> >   ),
> >   quantity = rep(rep(sbp_quantities, each = nrow(ages)), 2),
> >   model = rep(
> >     c("Constant standard deviation", "Standard deviation varies with age"),
> >     each = 2 * nrow(ages)
> >   )
> > )
> > sbp_by_age <- data.frame(
> >   age = rep(ages$age, 2),
> >   value = c(
> >     tapply(wcgs$sbp, wcgs$age, mean),
> >     tapply(wcgs$sbp, wcgs$age, sd)
> >   ),
> >   quantity = rep(sbp_quantities, each = nrow(ages))
> > )
> > ggplot(sbp_curves) +
> >   aes(x = age, y = value) +
> >   geom_point(data = sbp_by_age, color = "gray50") +
> >   geom_ribbon(
> >     aes(ymin = lower, ymax = upper, fill = model),
> >     alpha = 0.25
> >   ) +
> >   geom_line(aes(color = model, linetype = model), linewidth = 1) +
> >   facet_wrap(~quantity, scales = "free_y") +
> >   labs(
> >     x = "Age (years)",
> >     y = "Systolic blood pressure (mm Hg)",
> >     color = "",
> >     fill = "",
> >     linetype = ""
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels against age from 39 to 59 years. In the left panel, the mean systolic blood pressure rises from about 125 to 134 mm Hg, and the curves of the two models nearly coincide. In the right panel, the standard deviation in the second model rises from about 12 to 17.5 mm Hg, through the middle of the scattered sample values, while the first model is flat at 14.8 mm Hg. In the left panel, the confidence bands of the two models overlap at every age. In the right panel, the bands overlap only near age 45.](generalized-additive-models_files/figure-revealjs/gam-sbp-mean-sd-1.png)](generalized-additive-models_files/figure-revealjs/gam-sbp-mean-sd-1.png "Figure 9.1: Mean and standard deviation of systolic blood pressure by age, in two normal models. Each dot is the sample value for one year of age. The shaded bands are 95% confidence bands.")
> >
> > Figure 9.1: Mean and [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of systolic blood pressure by age, in two [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) models. Each dot is the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) value for one year of age. The shaded bands are 95% [confidence](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) bands.
>
> The two models give nearly the same mean at every age, but they disagree about high blood pressures. At age 59, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a blood pressure over 160 mm Hg is 0.039 with a constant [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), and 0.069 with a standard deviation that varies with age.

> **NOTE:**
>
> *Remark 9.2* (More distributions with `gamlss2`). A [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model has a mean and a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), but no parameter for skewness. In the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), blood pressures among men of the same age are skewed to the right, so a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with a skewness parameter could fit them better.
>
> The [`gamlss2`](https://gamlss-dev.github.io/gamlss2/) package fits [distributional regression models](#def-distributional-regression) with many families, and it accepts every smooth term from `mgcv`. In a model `formula`, `|` separates the parameters. The model in [Example 9.3](#exm-distributional-sbp) becomes:
>
> Show R code
>
> ``` downlit
> library(gamlss2)
> library(distributions3)
> gamlss2(sbp ~ s(age) | s(age), data = wcgs, family = Normal)
> ```
>
> As of December 2026, the package is not on CRAN. Its [website](https://gamlss-dev.github.io/gamlss2/#installation) explains how to install it. Merder et al. [\[23\]](#ref-merder2026gamlss) review the methods.

# 10 Fitting GAMs in R

Adapted from Wood [\[2, Ch. 6\]](#ref-wood2017generalized).

The standard tool for fitting GAMs in R is the `mgcv` package [\[2\]](#ref-wood2017generalized). We’ll use [`mgcv::gam()`](https://rdrr.io/pkg/mgcv/man/gam.html), which fits GAMs by **penalized likelihood** with automatic smoothness selection via REML or GCV.

## 10.1 The `gam()` call

The basic syntax mirrors [`lm()`](https://rdrr.io/r/stats/lm.html)/[`glm()`](https://rdrr.io/r/stats/glm.html), with smoothers introduced by [`s()`](https://rdrr.io/pkg/mgcv/man/s.html):

Show R code

``` downlit
library(mgcv)

m <- gam(
  chd ~ s(age) + s(bmi) + dibpat + s(chol, k = 10),
  data = wcgs,
  family = binomial(),
  method = "REML"
)
```

Reading the formula:

- `s(age)`, `s(bmi)`, `s(chol, k = 10)` are **smooth terms**. Each introduces a basis expansion plus a smoothness penalty. The default [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) (`bs = "tp"`) is a thin-plate [regression spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline). Of the bases in `mgcv`, it usually gives the smallest [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse), but it takes longer to set up than the others [\[6\]](#ref-wood2026mgcv),`smooth.terms`. `k = 10` requests a basis of dimension 10. The basis dimension only caps the [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility) of the curve. The smoothness penalty sets the flexibility below that cap, so the choice of `k` matters little when `k` is large enough [\[2, p. 243\]](#ref-wood2017generalized).
- `dibpat` (behavior pattern, Type A or B) is a **parametric term**, treated exactly as in a GLM.

You can mix smooth and parametric terms freely. Parametric terms contribute conventional regression coefficients (with $t$/$z$ statistics in the model summary); smooth terms contribute fitted curves with effective-degrees-of-freedom summaries.

## 10.2 Useful `s()` arguments

[Table 10.1](#tbl-s-arguments) describes six settings of [`s()`](https://rdrr.io/pkg/mgcv/man/s.html), and gives a reason to change each one.

> **NOTE:**
>
> | Argument | What it controls | When to change from default |
> |:---|:---|:---|
> | `bs` | [basis](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) type; the default is `"tp"`, a thin plate [regression spline](https://morrison-lab.github.io/lds/chapters/splines.html#def-regression-spline) | when the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is large: `"cr"` is faster to set up; when the two ends of the curve must match, as for day of the year: `"cc"` |
> | `k` | basis dimension (max EDF + 1) | when [`gam.check()`](https://rdrr.io/pkg/mgcv/man/gam.check.html) gives a small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) and an EDF close to its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) |
> | `by` | a factor, for one smooth per [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var), or a numeric variable that multiplies the smooth | when each group needs its own curve; when the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) changes smoothly with another |
> | `id` | label for sharing smoothness across smooths | when two or more smooths should share a single $\lambda$, e.g. `s(x1, id = 1) + s(x2, id = 1)` |
> | `m` | which [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [penalty](https://morrison-lab.github.io/sds/constructing-estimators.html#def-penalty) uses; for one predictor, `"tp"` uses the [second](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) | when a large penalty should give a shape other than a straight line, such as a constant for `m = 1` |
> | `pc` | place where the smooth must equal 0 | when you need the smooth to pass through 0 at a chosen $x$ |
>
> Table 10.1: Arguments of the function [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html), which adds a smooth term to a [GAM](#def-gam) [\[6\]](#ref-wood2026mgcv).

## 10.3 Smoothness selection: REML vs GCV

[`mgcv::gam()`](https://rdrr.io/pkg/mgcv/man/gam.html) picks the smoothness parameter(s) $\lambda$ automatically by optimizing one of:

- **[REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml)** (restricted maximum likelihood). Treats the penalty as arising from a [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) on the [spline](#def-spline) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[2, pp. 172–173\]](#ref-wood2017generalized), and selects $\lambda$ by the restricted [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik), which [integrates](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) all the coefficients out of the likelihood [\[2, p. 83\]](#ref-wood2017generalized). Not the default: [`gam()`](https://rdrr.io/pkg/mgcv/man/gam.html) defaults to `method = "GCV.Cp"`, so you have to pass `method = "REML"` explicitly (as in the examples in this section). The [`mgcv` change log](https://cran.r-project.org/web/packages/mgcv/ChangeLog) says that REML will become the default.
- **ML** ([marginal likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood)). Integrates out only the penalized coefficients, and [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) over the others. [Maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) tends to underestimate variances like the variance of the prior, so ML usually gives smoother curves than REML [\[2, p. 264\]](#ref-wood2017generalized).
- **`GCV.Cp`**. The default. It stands for two criteria [\[2, p. 185\]](#ref-wood2017generalized):
  - [GCV (generalized cross-validation)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv), when the [dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) is unknown, as in a normal model.
  - UBRE (unbiased risk [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator)), when the dispersion parameter is known, as in a [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) or [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg). This criterion is the same as [Mallows’](https://morrison-lab.github.io/sds/model-validation.html#def-mallows-cp) $C_p$ [\[2, p. 255\]](#ref-wood2017generalized).

GCV and REML have opposite strengths [\[2, p. 266\]](#ref-wood2017generalized):

- In finite samples, GCV is more likely than REML to select a much wigglier smooth than the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) justify.
- As the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) grows, GCV reaches a smaller [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) than REML.

> **NOTE:**
>
> **Example 10.1 (In the WCGS data, the default method gives a wigglier curve than REML)** The [GAM](#def-gam) `m` was [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) with [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml). We fit the same model with ML and with the default method, and compare the [effective degrees of freedom](#def-effective-degrees-of-freedom) of the three smooths. The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is binary, so the default method is UBRE.
>
> Show R code
>
> ``` downlit
> m_ml <- update(m, method = "ML")
> m_default <- update(m, method = "GCV.Cp")
>
> smooth_edf <- function(fit) {
>   fit_summary <- summary(fit)
>   fit_summary$s.table[, "edf"]
> }
> fits <- list(REML = m, ML = m_ml, "GCV.Cp" = m_default)
> three_edfs <- numeric(3)
> edf_by_method <- vapply(fits, smooth_edf, three_edfs)
> t(edf_by_method) |> round(2)
> #>        s(age) s(bmi) s(chol)
> #> REML     1.00      1    1.82
> #> ML       1.00      1    1.00
> #> GCV.Cp   4.12      1    1.61
> ```
>
> With REML and ML, the smooth of age is a straight line. With UBRE, it uses 4.1 effective degrees of freedom, and the curve falls, rises, flattens, and rises again ([Figure 10.1](#fig-gam-smoothness-age)). At every age, the straight line from REML lies inside the band around the UBRE curve, so these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) do not show that the bends are more than [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ages <- seq(39, 59, by = 0.25)
> > # The smooth of age is the same whatever the other predictors are
> > other_predictors <- c("bmi", "chol", "dibpat")
> > one_man <- wcgs[1, other_predictors]
> > age_grid <- tidyr::expand_grid(age = ages, one_man)
> > age_smooth <- function(fit, method) {
> >   smooth <- predict(
> >     fit,
> >     age_grid,
> >     type = "terms",
> >     terms = "s(age)",
> >     se.fit = TRUE
> >   )
> >   data.frame(
> >     age = age_grid$age,
> >     effect = smooth$fit[, 1],
> >     se = smooth$se.fit[, 1],
> >     method = method
> >   )
> > }
> > age_smooth_reml <- age_smooth(m, "REML")
> > age_smooth_default <- age_smooth(m_default, "GCV.Cp (UBRE)")
> > rbind(age_smooth_reml, age_smooth_default) |>
> >   ggplot() +
> >   aes(x = age, y = effect) +
> >   geom_ribbon(
> >     aes(ymin = effect - 2 * se, ymax = effect + 2 * se),
> >     alpha = 0.25
> >   ) +
> >   geom_line(linewidth = 1) +
> >   facet_wrap(~method) +
> >   labs(x = "Age (years)", y = "s(age), on the log-odds scale")
> > ```
> >
> > [![Two panels of the smooth of age from 39 to 59 years, with shaded bands. With the default method, the curve falls until about age 42, rises until about age 50, is flat until about age 55, and then rises again to about 0.85. With REML, it is a straight line from about -0.47 to about 0.82.](generalized-additive-models_files/figure-revealjs/gam-smoothness-age-curves-1.png)](generalized-additive-models_files/figure-revealjs/gam-smoothness-age-curves-1.png "Figure 10.1: Estimated smooth of age in the same GAM, with the smoothing parameters selected by two methods. Each band extends two standard errors to each side.")
> >
> > Figure 10.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooth of age in the same [GAM](#def-gam), with the [smoothing parameters](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) selected by two methods. Each band extends two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) to each side.

> **NOTE:**
>
> **Example 10.2 (In simulated noise, GCV sometimes chooses a wiggly curve and REML rarely does)** We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 300 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of 100 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) each, where the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) does not depend on the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x$ at all. We fit a smooth to each one with [GCV](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) and with [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml), and compute the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the fits with more than 4 [effective degrees of freedom](#def-effective-degrees-of-freedom) (EDF):
>
> Show R code
>
> ``` downlit
> n_noise_sets <- 300
> x_noise <- seq(0, 1, length.out = 100)
> set.seed(1)
> simulate_noise <- function(set_number) {
>   y_noise <- rnorm(100)
>   tibble::tibble(x = x_noise, y = y_noise)
> }
> noise_sets <- purrr::map(1:n_noise_sets, simulate_noise)
>
> fit_noise <- function(noise_set, method) {
>   mgcv::gam(y ~ s(x), data = noise_set, method = method)
> }
> # the EDF of the smooth, without the intercept
> smooth_edf_noise <- function(fit) sum(fit$edf) - 1
>
> fits_gcv <- purrr::map(noise_sets, fit_noise, method = "GCV.Cp")
> fits_reml <- purrr::map(noise_sets, fit_noise, method = "REML")
> edf_gcv <- purrr::map_dbl(fits_gcv, smooth_edf_noise)
> edf_reml <- purrr::map_dbl(fits_reml, smooth_edf_noise)
>
> share_above_4 <- function(edf) mean(edf > 4)
> share_wiggly <- list(GCV = edf_gcv, REML = edf_reml) |>
>   purrr::map_dbl(share_above_4)
> round(share_wiggly, 3)
> #>   GCV  REML 
> #> 0.083 0.010
> ```
>
> The true curve is a horizontal line, so an EDF of about 1 is enough, which is the smallest EDF that this smooth can have. GCV went above 4 in 8% of the data sets, and REML in 1%. [Figure 10.2](#fig-gcv-overfits-noise) shows the data set in which GCV [overfits](../chapters/predictor-selection.llms.md#def-overfitting) most.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > worst_set <- which.max(edf_gcv)
> > estimated_curves <- c("GCV", "REML")
> > worst_curves <- noise_sets[[worst_set]] |>
> >   dplyr::mutate(
> >     GCV = fitted(fits_gcv[[worst_set]]),
> >     REML = fitted(fits_reml[[worst_set]])
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = dplyr::all_of(estimated_curves),
> >     names_to = "method",
> >     values_to = "curve"
> >   )
> >
> > ggplot2::ggplot(worst_curves) +
> >   ggplot2::aes(x = x) +
> >   ggplot2::geom_point(
> >     data = noise_sets[[worst_set]],
> >     ggplot2::aes(y = y),
> >     alpha = 0.4
> >   ) +
> >   ggplot2::geom_hline(yintercept = 0, linetype = "dotted") +
> >   ggplot2::geom_line(
> >     ggplot2::aes(y = curve, color = method, linetype = method),
> >     linewidth = 1
> >   ) +
> >   ggplot2::labs(
> >     x = "Predictor, x",
> >     y = "Outcome, y",
> >     color = "Method",
> >     linetype = "Method"
> >   )
> > ```
> >
> > [![Scatterplot of 100 points with no trend. The curve from GCV rises and falls many times. The line from REML is nearly flat, close to the true horizontal line at zero.](generalized-additive-models_files/figure-revealjs/plot-gcv-overfits-noise-1.png)](generalized-additive-models_files/figure-revealjs/plot-gcv-overfits-noise-1.png "Figure 10.2: The simulated data set in which GCV chooses the largest EDF, with the curves from GCV and REML. The dotted line is the true mean, 0.")
> >
> > Figure 10.2: The simulated [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in which [GCV](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) chooses the largest EDF, with the curves from GCV and [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml). The dotted line is the true mean, 0.

**Recommendation: use `method = "REML"`** for routine work. To compare a GAM with a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm), use [`AIC()`](https://rdrr.io/r/stats/AIC.html) on the two fits, with no refit. Set `select = TRUE` if you also want the GAM to be able to drop a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Without it, the ordinary wiggliness penalty can only shrink a smooth down to a straight line, never to identically zero, because the penalty of every straight line is already 0 [\[2, p. 214\]](#ref-wood2017generalized). `select = TRUE` adds an extra [null-space](https://morrison-lab.github.io/lads/linear-algebra-column-null-space.html#def-null-space) penalty to each smooth, which penalizes only the lines that the wiggliness penalty leaves alone. It can shrink an *entire* smooth term to zero, so the choice of the [smoothing parameters](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) also selects the predictors [\[2, p. 315\]](#ref-wood2017generalized).

> **NOTE:**
>
> **Example 10.3 (In the WCGS data, the extra penalty removes diastolic blood pressure from a model with systolic blood pressure)**
>
> We add smooths of systolic (`sbp`) and diastolic (`dbp`) blood pressure to the [GAM](#def-gam) `m`, with and without the extra penalty, and compare the [effective degrees of freedom](#def-effective-degrees-of-freedom) of the smooths:
>
> Show R code
>
> ``` downlit
> m_bp <- update(m, . ~ . + s(sbp) + s(dbp))
> m_bp_select <- update(m_bp, select = TRUE)
>
> bp_fits <- list("select = FALSE" = m_bp, "select = TRUE" = m_bp_select)
> five_edfs <- numeric(5)
> # smooth_edf() is defined in the example that compares REML, ML, and GCV.Cp
> bp_edf <- vapply(bp_fits, smooth_edf, five_edfs)
> round(bp_edf, 2)
> #>         select = FALSE select = TRUE
> #> s(age)            1.00          2.20
> #> s(bmi)            1.00          0.51
> #> s(chol)           1.66          1.54
> #> s(sbp)            1.00          0.97
> #> s(dbp)            1.03          0.00
> stopifnot(
>   "the text says that the smooth of dbp is zero" =
>     bp_edf["s(dbp)", "select = TRUE"] < 0.01,
>   "the text says that the smooth of bmi has an EDF between 0 and 1" =
>     bp_edf["s(bmi)", "select = TRUE"] < 0.9
> )
> ```
>
> Without the extra penalty, the smooth of diastolic pressure is almost a straight line. With it, the smooth of diastolic pressure is zero for every man, so the model no longer uses that [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). The smooth of BMI has an effective degrees of freedom between 0 and 1: the extra penalty shrinks its line toward zero but keeps it.

## 10.4 Checking the fit

After fitting, run [`gam.check()`](https://rdrr.io/pkg/mgcv/man/gam.check.html) to verify:

Show R code

``` downlit
gam.check(m)
#> 
#> Method: REML   Optimizer: outer newton
#> full convergence after 7 iterations.
#> Gradient range [-0.000404069,-1.352e-05]
#> (score 821.975 & scale 1).
#> Hessian positive definite, eigenvalue range [1.35192e-05,0.220195].
#> Model rank =  29 / 29 
#> 
#> Basis dimension (k) checking results. Low p-value (k-index<1) may
#> indicate that k is too low, especially if edf is close to k'.
#> 
#>           k'  edf k-index p-value  
#> s(age)  9.00 1.00    0.94   0.555  
#> s(bmi)  9.00 1.00    0.91   0.045 *
#> s(chol) 9.00 1.82    0.92   0.045 *
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
```

It also draws the four plots in [Figure 10.3](#fig-gam-check).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> gam.check(m)
> ```
>
> [![Four diagnostic plots. In the QQ plot of the deviance residuals, the points are close to the reference line except near its middle. The residuals against the linear predictor form two separate curves, one for each value of the outcome. The histogram of the residuals has a tall group of bars below 0 and a short group near 2. The plot of the outcome against the fitted values has two rows, at 0 and 1.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-21-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-21-1.png "Figure 10.3: Diagnostic plots from gam.check() for the logistic GAM m. The outcome is binary, so its residuals form two groups.")
>
> Figure 10.3: Diagnostic plots from [`gam.check()`](https://rdrr.io/pkg/mgcv/man/gam.check.html) for the [logistic](../chapters/logistic-regression.llms.md#def-logistic-regression) GAM `m`. The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is binary, so its [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) form two groups.

Output includes:

- A convergence diagnostic. The REML or GCV optimization should converge to a [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point), and here [`gam.check()`](https://rdrr.io/pkg/mgcv/man/gam.check.html) reports “full convergence”.
- **Basis-dimension check** (`k'`, `edf`, `k-index`, `p-value`) for each smooth.
  - `k'` is the largest `edf` that the [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) allows. If `edf` is close to `k'`, the smooth is hitting its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) allowed [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility).
  - `k-index` divides an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) from the [differences](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between neighboring [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) by the residual variance itself [\[6\]](#ref-wood2026mgcv),`gam.check`. A value below 1 suggests that neighboring residuals are alike, so the smooth may have missed a pattern.
  - `p-value` compares `k-index` with its values after the residuals are shuffled [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice).
  - If the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is small and `edf` is close to `k'`, increase `k` and refit. [Correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) residuals or a wrong model for the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) can also make the p-value small, even with a large enough basis [\[2, p. 243\]](#ref-wood2017generalized).
- **Residual diagnostics**: QQ plot, residuals vs. linear predictor, histogram of residuals, observed vs. fitted. We read them as we read the same plots for a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm).

> **NOTE:**
>
> **Example 10.4 (In the motorcycle data, a basis of dimension 5 is too small)**
>
> A study measured the acceleration of a dummy’s head in a simulated motorcycle crash [\[2, p. 383\]](#ref-wood2017generalized). Its measurements are the `mcycle` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `MASS` package [\[17\]](#ref-venables2002modern). We fit one smooth of time with three values of `k`, and run the basis-dimension check on each fit:
>
> Show R code
>
> ``` downlit
> motorcycle <- MASS::mcycle
> fit_with_k <- function(k) {
>   gam(accel ~ s(times, k = k), data = motorcycle, method = "REML")
> }
> basis_dimensions <- c(5, 10, 20)
> motorcycle_fits <- purrr::map(basis_dimensions, fit_with_k)
>
> set.seed(204)
> basis_checks <- motorcycle_fits |>
>   purrr::map(k.check) |>
>   purrr::reduce(rbind)
> rownames(basis_checks) <- paste("k =", basis_dimensions)
> round(basis_checks, 2)
> #>        k'   edf k-index p-value
> #> k = 5   4  3.79    0.40    0.00
> #> k = 10  9  8.62    1.15    0.94
> #> k = 20 19 12.18    1.17    0.96
> ```
>
> - **k = 5:** the [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) is too small. The EDF is close to its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum), the `k-index` is far below 1, and its [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is small.
> - **k = 10:** the p-value is large, but the EDF is still close to its maximum.
> - **k = 20:** the EDF is well below its maximum, so the penalty, not the basis, sets the [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility).
>
> In [Figure 10.4](#fig-gam-basis-dimension), the curve with `k = 5` misses both the values near 0 just after the impact and the lowest values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > time_range <- range(motorcycle$times)
> > time_values <- seq(time_range[1], time_range[2], length.out = 200)
> > time_grid <- data.frame(
> >   times = time_values
> > )
> > curve_with_k <- function(fit, k) {
> >   time_grid |>
> >     dplyr::mutate(accel = predict(fit, time_grid), k = factor(k))
> > }
> > motorcycle_curves <- purrr::map2(
> >   motorcycle_fits,
> >   basis_dimensions,
> >   curve_with_k
> > ) |>
> >   purrr::list_rbind()
> > ggplot(motorcycle) +
> >   aes(x = times, y = accel) +
> >   geom_point(alpha = 0.4) +
> >   geom_line(
> >     aes(color = k, linetype = k),
> >     data = motorcycle_curves,
> >     linewidth = 1
> >   ) +
> >   labs(
> >     x = "Time after impact (milliseconds)",
> >     y = "Head acceleration (g)",
> >     color = "k",
> >     linetype = "k"
> >   )
> > ```
> >
> > [![Scatterplot of head acceleration against time after impact, with three curves. The curve for k = 5 starts near 37, falls to about -60 near 19 milliseconds, and rises to about 21. The curves for k = 10 and k = 20 almost coincide: they stay near 0 until about 13 milliseconds, fall to about -120 near 21 milliseconds, rise to about 37 near 32 milliseconds, and return to near 0.](generalized-additive-models_files/figure-revealjs/gam-basis-dimension-curves-1.png)](generalized-additive-models_files/figure-revealjs/gam-basis-dimension-curves-1.png "Figure 10.4: Head acceleration in the mcycle data,  with the fitted smooth of time for three basis dimensions.")
> >
> > Figure 10.4: Head acceleration in the `mcycle` data, with the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooth of time for three [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) dimensions.

## 10.5 Plotting smooths

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot(m, pages = 1, scheme = 1)
> ```
>
> [![Three plots of partial effects with shaded bands. The smooths of age and BMI are straight, rising lines. The smooth of cholesterol rises from about -1.8 at 103 mg/dL to about 1.9 at 414 mg/dL, and is slightly less steep at high values.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-22-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-22-1.png "Figure 10.5: Estimated smooths of age, BMI, and cholesterol in the GAM m, on the log-odds scale. Each smooth has mean zero over the data, and its band extends two standard errors to each side.")
>
> Figure 10.5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooths of age, BMI, and cholesterol in the GAM `m`, on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds). Each smooth has mean zero over the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and its band extends two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) to each side.

[Figure 10.5](#fig-gam-smooths) has one partial-effect plot for each smooth term, with a 2-SE pointwise [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The y-axis is on the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) scale by default, not on the [response](../chapters/Intro-to-GLMs.llms.md#def-outcome) scale. Each curve is centered to mean zero, so it shows how far the smooth moves ${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}}$ above its mean.

For a publication-quality plot on the response scale, use `predict(m, type = "response", se.fit = TRUE)` on a grid of $x$ values with the other [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) held at typical values.

# 11 Inference and model selection

Adapted from Wood [\[2, pp. 293–315\]](#ref-wood2017generalized).

GAM output from [`summary()`](https://rdrr.io/r/base/summary.html) looks similar to GLM output but has a few quirks driven by the penalized fit. Here’s what to read off it.

## 11.1 Reading `summary(gam_fit)`

A `summary.gam` object splits the report into two sections:

### 11.1.1 Parametric coefficients

These are the non-smooth terms in the formula — intercept, categorical predictors, terms entered as `x` rather than `s(x)`. Their output is identical to a GLM:

Show R code

``` downlit
# Fit a logistic GAM with one parametric term (dibpat) and two smooths,
# then pull the two summary tables out of the summary.gam object.
m_inf <- gam(chd ~ dibpat + s(age) + s(bmi),
             family = binomial(), data = wcgs, method = "REML")
sm_inf <- summary(m_inf)
sm_inf$p.table  # parametric coefficients
#>               Estimate Std. Error   z value     Pr(>|z|)
#> (Intercept)  -2.971461   0.117513 -25.28618 4.53331e-141
#> dibpatType A  0.781729   0.141714   5.51626  3.46292e-08
```

Read these exactly as you would GLM coefficients.

### 11.1.2 Smooth terms

Show R code

``` downlit
sm_inf$s.table  # smooth terms
#>            edf  Ref.df  Chi.sq    p-value
#> s(age) 1.00156 1.00312 36.3980 0.00000000
#> s(bmi) 1.29791 1.54685 10.8353 0.00641275
```

Each column reports:

- **`edf`** — effective degrees of freedom of the smooth, as defined in [Definition 6.4](#def-effective-degrees-of-freedom). An EDF of 1.0 means the smooth has been penalized down to a straight line; higher values mean more wiggliness.
- **`Ref.df`** — a reference degrees of freedom used in constructing the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value).
- **`Chi.sq`** — the test statistic for “is this smooth different from zero?”.
- **`p-value`** — an *approximate* p-value for that null. The test statistic doesn’t have an exact $\chi^2$ [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), so `mgcv` uses an approximation [\[24\]](#ref-wood2013pvalues). The approximation treats $\lambda$ as known, although $\lambda$ was selected from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the p-value may be somewhat too low when $\lambda$ is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) poorly ([`mgcv` manual, `summary.gam`](https://cran.r-project.org/web/packages/mgcv/mgcv.pdf)).

### 11.1.3 Adjusted $R^2$ and deviance explained

> **NOTE:**
>
> **Definition 11.1 (Deviance explained)** Let $D$ be the [residual deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of a model, and let $D_0$ be the [null deviance](../chapters/linear-models-fit-and-selection.llms.md#def-null-deviance) for the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The **deviance explained** by the model is the share of the null deviance that the model removes [\[25\]](#ref-wiktionary_deviance), [\[26\]](#ref-wiktionary_explained):
>
> $$\text{deviance explained} \stackrel{\text{def}}{=}\frac{D_0 - D}{D_0} \tag{11.1}$$

> **NOTE:**
>
> **Example 11.1 (Deviance explained by a GAM for coronary heart disease)**
>
> A [logistic](../chapters/logistic-regression.llms.md#def-logistic-regression) GAM for coronary heart disease with `dibpat`, `s(age)`, and `s(bmi)` has [null deviance](../chapters/linear-models-fit-and-selection.llms.md#def-null-deviance) 1774.2 and [residual deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) 1687.1. By [Equation 11.1](#eq-deviance-explained), the [deviance explained](#def-deviance-explained) is:
>
> $$\begin{aligned}
> \frac{D_0 - D}{D_0}
> &= \frac{1774.2 - 1687.1}{1774.2}
> && \text{(substitute)}
> \\ &= \frac{87.1}{1774.2}
> && \text{(subtract)}
> \\ &\approx 0.049
> && \text{(divide)}
> \end{aligned}
> \tag{11.2}$$
>
> So the model explains about 4.9% of the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance).

The summary reports both an [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ and the [deviance explained](#def-deviance-explained) (the [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) analog of $R^2$). For [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) that aren’t [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), use the deviance explained.

## 11.2 Confidence bands for smooth terms

The pointwise CIs that [`plot.gam()`](https://rdrr.io/pkg/mgcv/man/plot.gam.html) draws come from the [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) [posterior distribution](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) of the [spline](#def-spline) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[2, p. 293\]](#ref-wood2017generalized). They have the property:

- They are **roughly the right Bayesian credible intervals** for the smooth at each point.
- They are **roughly the right frequentist confidence bands** “across the function” — i.e. averaged over $x$, the band has approximately 95% [coverage](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) of the true [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) [\[2, p. 294\]](#ref-wood2017generalized).
- They are not pointwise frequentist CIs in the strict sense. At any single $x$, coverage can be greater or less than 95%. [Example 11.2](#exm-gam-band-coverage) shows both.

> **NOTE:**
>
> **Example 11.2 (Coverage of a 95% band, by simulation)** We choose a [true mean function](https://morrison-lab.github.io/lds/chapters/first-model.html#def-true-mean-function): a straight line plus a hill centered at $x= 0.5$. We then [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 300 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of 200 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) each, with [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise). In each data set, we [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) a [GAM](#def-gam) and check whether its 95% band contains the true mean at each $x$. [Figure 11.1](#fig-gam-band-coverage) shows the true mean and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coverage probability](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) at each $x$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(1)
> > n_obs <- 200
> > n_sims <- 300
> > band_x <- (seq_len(n_obs) - 0.5) / n_obs
> > band_truth <- band_x + 2 * exp(-60 * (band_x - 0.5)^2)
> > z_band <- qnorm(0.975)
> > covers_truth <- function(sim) {
> >   band_noise <- rnorm(n_obs, sd = 0.5)
> >   band_data <- data.frame(x = band_x, y = band_truth + band_noise)
> >   band_fit <- gam(y ~ s(x, k = 20), data = band_data, method = "REML")
> >   band_pred <- predict(band_fit, se.fit = TRUE)
> >   band_error <- abs(band_pred$fit - band_truth)
> >   band_error <= z_band * band_pred$se.fit
> > }
> > sims <- seq_len(n_sims)
> > hit_type <- logical(n_obs)
> > band_hits <- vapply(sims, covers_truth, FUN.VALUE = hit_type)
> > band_coverage <- rowMeans(band_hits)
> > truth_panel <- data.frame(
> >   x = band_x, value = band_truth, panel = "True mean"
> > )
> > coverage_panel <- data.frame(
> >   x = band_x, value = band_coverage, panel = "Coverage probability"
> > )
> > band_panels <- rbind(truth_panel, coverage_panel)
> > panel_names <- c("True mean", "Coverage probability")
> > band_panels$panel <- factor(band_panels$panel, levels = panel_names)
> > target_panel <- factor("Coverage probability", levels = panel_names)
> > target_line <- data.frame(target = 0.95, panel = target_panel)
> > ggplot(band_panels) +
> >   aes(x = x, y = value) +
> >   geom_hline(
> >     data = target_line,
> >     aes(yintercept = target),
> >     linetype = "dashed"
> >   ) +
> >   geom_line(color = "#0072B2") +
> >   facet_wrap(vars(panel), ncol = 1, scales = "free_y") +
> >   labs(x = "Predictor x", y = "Value")
> > ```
> >
> > [![Two panels against x. The upper panel is a rising line with a hill in the middle. The lower panel is the coverage of the band. It stays near 0.97 except near the hill, where it drops.](generalized-additive-models_files/figure-revealjs/gam-band-coverage-1.png)](generalized-additive-models_files/figure-revealjs/gam-band-coverage-1.png "Figure 11.1: True mean and estimated coverage probability of a 95% band for a GAM, with a dashed line at 0.95")
> >
> > Figure 11.1: True [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coverage probability](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) of a 95% band for a [GAM](#def-gam), with a dashed line at 0.95
>
> Averaged over $x$, the [coverage probability](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) is 0.96, close to 0.95. At a single $x$, it goes from 0.89 to 0.99. It is least near the top of the hill, at $x= 0.49$.

We recommend these bands for routine plots, with a caption saying that the 95% coverage is an average over $x$. If you need something stricter (e.g. simultaneous bands valid across the entire $x$-range), posterior simulation from the spline coefficients gives the right answer: [`gratia::smooth_samples()`](https://gavinsimpson.github.io/gratia/reference/smooth_samples.html) (gratia \>= 0.9) returns draws of the smooth from the posterior on the spline coefficients (equivalently, you can roll your own via [`mgcv::rmvn()`](https://rdrr.io/pkg/mgcv/man/rmvn.html) with the fitted `Vp`). Wood [\[2, p. 300\]](#ref-wood2017generalized) describes the method: draw several thousand curves from the posterior distribution, and then widen the band by one factor until it contains a specified share of the whole curves. Note that `simulate(m_gam)` is a *different* tool — it returns simulated [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), with the coefficients held at their [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), not smooth-coefficient draws, so it’s appropriate for predictive checks but not for constructing simultaneous bands on the smooth.

## 11.3 Comparing models

Two GAMs can be compared in the usual ways:

- **AIC**: `AIC(m1, m2)`. Lower is better. The [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) penalty uses the [effective degrees of freedom](#def-effective-degrees-of-freedom) of each model. This penalty ignores that the [smoothing parameters](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) were [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate), so the AIC selects the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) too often. `mgcv` corrects the penalty when the models are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml) or ML, but not when they are fitted by [GCV](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) [\[6\]](#ref-wood2026mgcv),`logLik.gam`.
- **Likelihood-ratio test**: `anova(m1, m2, test = "Chisq")`. The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is only approximate, and in [simulations](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) it is usually slightly too low [\[6\]](#ref-wood2026mgcv),`anova.gam`.
- **Plots of the smooths**: `gratia::compare_smooths(m1, m2)` evaluates the same smooth in both models, and [`gratia::draw()`](https://gavinsimpson.github.io/gratia/reference/draw.html) plots the two curves together. These plots show where the two models disagree, which neither the AIC nor the p-value does.

## 11.4 When to prefer a GLM over a GAM

A [GAM](#def-gam) with a smooth of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) can fit every straight line that a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) can fit, and curves too. That extra [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility) has drawbacks:

- **Communication.** A linear effect is easier to describe in a table of coefficients than a curve.
- **Accuracy.** When the true curve is a straight line, the EDF is often close to 1, but in some [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) the smooth bends to follow the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise). Its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are then farther from the true [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) than those of a GLM, as [Example 11.3](#exm-cost-of-smooth) shows.

> **NOTE:**
>
> **Example 11.3 (A smooth estimates a straight line less accurately than a linear model does)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 300 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of 30 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) each, where the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is exactly $2 x$ and the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) has [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 1. To each one we fit a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), and a smooth by [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml):
>
> Show R code
>
> ``` downlit
> n_line_sets <- 300
> x_line <- seq(0, 1, length.out = 30)
> mean_line <- 2 * x_line
> set.seed(2)
> compare_on_new_data <- function(set_number) {
>   noise_line <- rnorm(30)
>   line_set <- tibble::tibble(x = x_line, y = mean_line + noise_line)
>   fit_lm <- lm(y ~ x, data = line_set)
>   fit_gam <- mgcv::gam(y ~ s(x), data = line_set, method = "REML")
>   stopifnot("a smooth did not converge" = fit_gam$converged)
>   lm_table <- summary(fit_lm)$coefficients
>   gam_table <- summary(fit_gam)$s.table
>   error_lm <- mean((fitted(fit_lm) - mean_line)^2)
>   error_gam <- mean((fitted(fit_gam) - mean_line)^2)
>   p_lm <- lm_table["x", "Pr(>|t|)"]
>   p_gam <- gam_table["s(x)", "p-value"]
>   tibble::tribble(
>     ~model, ~error, ~p_value,
>     "line", error_lm, p_lm,
>     "smooth", error_gam, p_gam
>   )
> }
> cost_of_smooth <- purrr::map(1:n_line_sets, compare_on_new_data) |>
>   dplyr::bind_rows() |>
>   dplyr::summarize(
>     .by = model,
>     mean_squared_error = mean(error),
>     share_significant = mean(p_value < 0.05)
>   )
> cost_of_smooth
> ```
>
> In the output, `mean_squared_error` is the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) minus the true mean. It is 34% larger for the smooth, because in some data sets the smooth bends to follow the noise.
>
> `share_significant` is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the data sets where the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for $x$ is less than 0.05. Here the two models are nearly equal: 89% for the line and 88% for the smooth.

We recommend this workflow:

1.  Plot the data + a LOESS smoother for an initial scatterplot diagnostic.
2.  Fit a GAM with `s(x)` for every continuous predictor where nonlinearity is plausible.
3.  Read the EDF. If it is close to 1, the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooth is nearly a straight line, so drop [`s()`](https://rdrr.io/pkg/mgcv/man/s.html) and refit as a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) for parsimony.
4.  If the EDF is clearly larger than 1 and the shape of the curve matters for your question, report the GAM with a curve plot.

# 12 Worked example

We’ll fit a logistic GAM to the Western Collaborative Group Study (WCGS) data [\[27\]](#ref-rosenman1975coronary), the coronary-heart-disease cohort introduced in the [logistic regression chapter](../chapters/logistic-regression.llms.md). The outcome is incident coronary heart disease (`chd69`); the continuous risk factors we smooth are age (`age`), body mass index (`bmi`), serum cholesterol (`chol`), and systolic blood pressure (`sbp`) — predictors whose effect on CHD risk need not be linear on the log-odds scale.

## Setup

Show R code

``` downlit
library(mgcv)        # gam(), s()
library(ggplot2)
library(gratia)      # tidy plots for gam fits (optional)

# WCGS ships with this repository (cleaned once in the chapter setup):
wcgs <- readRDS(here::here("inst/extdata/wcgs.rds"))

# Binary 0/1 outcome, and drop the one known cholesterol outlier (645):
wcgs <- subset(wcgs, !is.na(chol) & chol < 645)
wcgs$chd <- as.integer(wcgs$chd69 == "Yes")
```

## Linear baseline

Start with an ordinary logistic GLM as a baseline:

Show R code

``` downlit
m_lin <- glm(
  chd ~ age + bmi + chol + sbp,
  family = binomial(), data = wcgs
)
summary(m_lin)
#> 
#> Call:
#> glm(formula = chd ~ age + bmi + chol + sbp, family = binomial(), 
#>     data = wcgs)
#> 
#> Coefficients:
#>              Estimate Std. Error z value Pr(>|z|)    
#> (Intercept) -11.56086    0.95245  -12.14  < 2e-16 ***
#> age           0.06160    0.01181    5.21  1.8e-07 ***
#> bmi           0.03905    0.02628    1.49     0.14    
#> chol          0.01146    0.00151    7.61  2.8e-14 ***
#> sbp           0.01942    0.00404    4.81  1.5e-06 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> (Dispersion parameter for binomial family taken to be 1)
#> 
#>     Null deviance: 1774.2  on 3140  degrees of freedom
#> Residual deviance: 1635.5  on 3136  degrees of freedom
#> AIC: 1645
#> 
#> Number of Fisher Scoring iterations: 5
```

Each coefficient is a single log-odds increment per unit of the predictor — one slope for the entire range of age, BMI, cholesterol, and blood pressure. That’s a strong assumption: it forces risk to climb at a constant rate across the whole range of each exposure.

## GAM with smooth terms

Now refit with a smooth on each continuous predictor:

Show R code

``` downlit
m_gam <- gam(
  chd ~ s(age) + s(bmi) + s(chol) + s(sbp),
  family = binomial(),
  data = wcgs,
  method = "REML"
)
summary(m_gam)
#> 
#> Family: binomial 
#> Link function: logit 
#> 
#> Formula:
#> chd ~ s(age) + s(bmi) + s(chol) + s(sbp)
#> 
#> Parametric coefficients:
#>             Estimate Std. Error z value Pr(>|z|)    
#> (Intercept)  -2.6693     0.0792   -33.7   <2e-16 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Approximate significance of smooth terms:
#>          edf Ref.df Chi.sq p-value    
#> s(age)  1.00   1.00  26.55 5.8e-07 ***
#> s(bmi)  1.00   1.00   2.18    0.14    
#> s(chol) 1.61   2.02  56.48 < 2e-16 ***
#> s(sbp)  1.00   1.00  22.83 1.7e-06 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> R-sq.(adj) =  0.0444   Deviance explained =  7.9%
#> -REML = 826.74  Scale est. = 1         n = 3141
```

The summary reports an effective degrees of freedom (EDF) for each smooth. A smooth whose EDF stays close to 1 has collapsed to a straight line, while an EDF well above 1 tells us that the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooth bends.

Here the smooths of age, BMI, and blood pressure all have an EDF of 1.0, so the linear baseline already captures them. Only cholesterol shows any curvature, and its EDF is 1.6.

## Reading the EDFs

The EDF says how much [flexibility](https://morrison-lab.github.io/sds/model-validation.html#def-flexibility) the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooth uses. It does not say how strongly the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) depends on the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), or how many times the curve bends.

- **EDF close to 1:** the fitted smooth is close to a straight line, so a linear term gives nearly the same fit. The true relationship may still be curved, because a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) that is too small can hide a curve (see [Example 12.1](#exm-gam-edf-sample-size)).
- **EDF well above 1:** the fitted smooth bends. Look at its plot to see the shape, because the EDF of the same true curve grows with the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).
- **EDF close to its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum), `k'`:** the [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) may be too small. Run [`gam.check()`](https://rdrr.io/pkg/mgcv/man/gam.check.html). A low [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) “may indicate that k is too low, especially if edf is close to k’” [\[2, p. 330\]](#ref-wood2017generalized).

> **NOTE:**
>
> **Example 12.1 (The EDF of a parabola grows with the sample size)** We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) whose mean is always the same [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola), ${\mathopen{}\left(x- 0.5\right)\mathclose{}}^{2}$, with a [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of 0.3. We use three [sample sizes](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), fit a smooth to each of 20 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of each size, and compare the EDFs:
>
> Show R code
>
> ``` downlit
> simulate_parabola <- function(n) {
>   x <- seq_len(n) / n
>   noise <- rnorm(n, sd = 0.3)
>   data.frame(x = x, y = (x - 0.5)^2 + noise)
> }
> fit_parabola <- function(n) {
>   parabola_data <- simulate_parabola(n)
>   gam(y ~ s(x), data = parabola_data, method = "REML")
> }
> smooth_edf <- function(fit) {
>   fit_summary <- summary(fit)
>   fit_summary$s.table[, "edf"]
> }
>
> n_simulations <- 20
> sample_sizes <- c(50, 500, 5000)
> all_sizes <- rep(sample_sizes, each = n_simulations)
> set.seed(204)
> parabola_fits <- tibble::tibble(n = all_sizes) |>
>   dplyr::mutate(
>     fit = purrr::map(n, fit_parabola),
>     edf = purrr::map_dbl(fit, smooth_edf)
>   )
> parabola_edfs <- parabola_fits |>
>   dplyr::summarize(
>     lowest = min(edf),
>     median = median(edf),
>     highest = max(edf),
>     .by = n
>   )
> parabola_edfs
> ```
>
> - **With 50 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):** some of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooths are straight lines, although the true mean is curved.
> - **With 5,000 observations:** the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) EDF is 5.2, although a parabola bends only one way.
>
> [Figure 12.1](#fig-gam-edf-sample-size) shows the first fit for each sample size. The first smooth with 50 observations is nearly a straight line, while the other two follow the parabola.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > x_values <- seq(0, 1, length.out = 200)
> > x_grid <- data.frame(x = x_values)
> > curve_of_fit <- function(fit, n) {
> >   curve_name <- paste("Fitted, n =", n)
> >   x_grid |>
> >     dplyr::mutate(y = predict(fit, x_grid), curve = curve_name)
> > }
> > first_fits <- parabola_fits |>
> >   dplyr::slice_head(n = 1, by = n)
> > fitted_curves <- purrr::map2(first_fits$fit, first_fits$n, curve_of_fit) |>
> >   purrr::list_rbind()
> > true_curve <- x_grid |>
> >   dplyr::mutate(y = (x - 0.5)^2, curve = "True mean")
> > fitted_names <- paste("Fitted, n =", sample_sizes)
> > curve_names <- c(fitted_names, "True mean")
> > dplyr::bind_rows(fitted_curves, true_curve) |>
> >   dplyr::mutate(curve = factor(curve, levels = curve_names)) |>
> >   ggplot() +
> >   aes(x = x, y = y, color = curve, linetype = curve) +
> >   geom_line(linewidth = 1) +
> >   labs(x = "Predictor, x", y = "Mean outcome", color = NULL, linetype = NULL)
> > ```
> >
> > [![Four curves against x from 0 to 1. The true mean is a parabola that falls from 0.25 to 0 at x = 0.5 and rises to 0.25. The fit with n = 50 is a rising straight line. The fits with n = 500 and n = 5000 follow the parabola, the last one most closely.](generalized-additive-models_files/figure-revealjs/gam-edf-sample-size-curves-1.png)](generalized-additive-models_files/figure-revealjs/gam-edf-sample-size-curves-1.png "Figure 12.1: The true mean of the simulated outcome, and the first fitted smooth for each sample size.")
> >
> > Figure 12.1: The true [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the simulated [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and the first [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) smooth for each [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).

In our model for coronary heart disease, each smooth has a maximum EDF of 9, and none of the EDFs is close to 9. Raising `k` from 10 to 20 for cholesterol barely changes the EDF of its smooth:

Show R code

``` downlit
m_gam2 <- gam(
  chd ~ s(age) + s(bmi) + s(chol, k = 20) + s(sbp),
  family = binomial(),
  data = wcgs,
  method = "REML"
)
edf_gam2 <- summary(m_gam2)$s.table[, "edf"]
chol_edfs <- c(
  "k = 10" = edf_gam[["s(chol)"]],
  "k = 20" = edf_gam2[["s(chol)"]]
)
round(chol_edfs, 2)
#> k = 10 k = 20 
#>   1.61   1.62
```

## Plotting partial-effect curves

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot(m_gam, pages = 1, scheme = 1, seWithMean = TRUE)
> ```
>
> [![Four plots of partial effects with shaded bands. The smooths of age, BMI, and systolic blood pressure are straight, rising lines, and the band for BMI includes zero throughout. The smooth of cholesterol rises from about -1.6 at 103 mg/dL to about 1.9 at 414 mg/dL, and is slightly less steep at high values.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-30-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-30-1.png "Figure 12.2: Estimated smooths in the GAM for heart disease, drawn with plot().")
>
> Figure 12.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooths in the GAM for heart disease, drawn with [`plot()`](https://rdrr.io/r/graphics/plot.default.html).

[Figure 12.2](#fig-gam-partial-effects) has one panel per smooth. Each panel shows the partial effect on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds) with a 2-SE band. Each smooth is centered to have mean zero. By default, the band shows only the uncertainty about the centered smooth. `seWithMean = TRUE` adds the uncertainty about the overall mean, which brings the coverage of the band closer to 95% ([`mgcv` manual, `plot.gam`](https://cran.r-project.org/web/packages/mgcv/mgcv.pdf)).

For a cleaner ggplot rendering, use [`gratia::draw()`](https://gavinsimpson.github.io/gratia/reference/draw.html), as in [Figure 12.3](#fig-gam-partial-effects-gratia):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> gratia::draw(m_gam)
> ```
>
> [![Four plots of partial effects with shaded bands, each on its own vertical scale. The smooths of age, BMI, and systolic blood pressure are straight, rising lines. The smooth of cholesterol also rises, and is slightly less steep at high values.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-31-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-31-1.png "Figure 12.3: Estimated smooths in the GAM for heart disease, drawn with gratia::draw().")
>
> Figure 12.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooths in the GAM for heart disease, drawn with [`gratia::draw()`](https://gavinsimpson.github.io/gratia/reference/draw.html).

## Translating to the response scale

Partial-effect plots are on the **link scale** (log-odds for binary). To plot predicted probability against a single predictor — here cholesterol, the predictor with the clearest curvature — hold the others at typical values, build the Wald CI on the **link** scale, then back-transform with [`plogis()`](https://rdrr.io/r/stats/Logistic.html):

[Figure 12.4](#fig-gam-chol-probability) shows the result.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> chol_ends <- range(wcgs$chol)
> chol_grid <- seq(chol_ends[1], chol_ends[2], length.out = 200)
> held_fixed <- c("age", "bmi", "sbp")
> typical_values <- lapply(wcgs[held_fixed], median)
> grid <- data.frame(chol = chol_grid, typical_values)
> pred <- predict(m_gam, newdata = grid,
>                 type = "link", se.fit = TRUE)
> grid$prob  <- plogis(pred$fit)
> grid$lower <- plogis(pred$fit - 1.96 * pred$se.fit)
> grid$upper <- plogis(pred$fit + 1.96 * pred$se.fit)
>
> ggplot(grid) +
>   aes(x = chol, y = prob) +
>   geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.2) +
>   geom_line() +
>   labs(
>     x = "Serum cholesterol (mg/dL)",
>     y = "Predicted probability of CHD"
>   ) +
>   theme_minimal()
> ```
>
> [![Predicted probability of heart disease against cholesterol, with a shaded band. The curve rises from about 0.01 at 103 mg/dL to 0.04 at 200, 0.12 at 300, and 0.27 at 400. The band is narrow up to 300 mg/dL and much wider at higher values: at 400, it extends from about 0.15 to 0.44.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-32-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-32-1.png "Figure 12.4: Predicted probability of coronary heart disease against cholesterol, with a 95% confidence band. Age, BMI, and blood pressure are held at their sample medians.")
>
> Figure 12.4: [Predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of coronary heart disease against cholesterol, with a 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Age, BMI, and blood pressure are held at their [sample medians](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median).

We compute the CI on the link scale and back-transform because the delta-method SE on `type = "response"` doesn’t respect the \[0, 1\] boundary — Wald intervals built from it can extend outside (0, 1) near the tails of the curve and have non-symmetric coverage. Working on the link scale and applying the monotone [`plogis()`](https://rdrr.io/r/stats/Logistic.html) transformation keeps the interval inside (0, 1) by construction. It also makes the interval asymmetric near a boundary: the side toward 0 or 1 is shorter than the side toward the middle.

## Comparing GLM and GAM

Show R code

``` downlit
# AIC() uses the binomial log-likelihood at the fitted coefficients,
# for the GLM and for the GAM, so no refit is needed.
aic_chd <- AIC(m_lin, m_gam)
aic_chd
```

The two [AICs](https://morrison-lab.github.io/sds/model-validation.html#def-aic) differ by only 0.6, and the [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm)’s is the smaller. When most smooths have an EDF near 1, as three of the four do here, the GLM is the parsimonious choice. The GAM earns its extra complexity only when one or more smooths show clear curvature and the curve plots reveal a substantively interesting shape. If they do, the GAM is the better report.

Make this comparison with AIC, not with the REML *criterion*. [`glm()`](https://rdrr.io/r/stats/glm.html) reports no REML score, and in general REML scores are not comparable between models with different unpenalized terms. The AIC that `mgcv` reports does not use that score ([`mgcv` manual, `logLik.gam`](https://cran.r-project.org/web/packages/mgcv/mgcv.pdf)).

## Reporting in a manuscript

A typical methods-section sentence is:

> Continuous predictors were modeled using thin-plate regression splines (the default basis for [`mgcv::s()`](https://rdrr.io/pkg/mgcv/man/s.html)) via penalized restricted maximum likelihood (`mgcv` *version*, R *version*; Wood [\[2\]](#ref-wood2017generalized)). The number of basis functions per predictor was set to 10 and reduced by penalization to the effective degrees of freedom shown in Table X.

Replace *version* with the actual versions you used — these can drift between drafts.

Pair this with a table giving each smooth’s EDF and approximate p-value, plus a figure of the partial-effect curves on the link scale (with the response-scale plot of the predictor of primary interest as a supplementary figure).

# 13 Lab: Non-linear modeling

## Setup

Lab adapted from James et al. [\[1, pp. 311–321\]](#ref-james2021islr2e) and James et al. [\[28, Sec. 7.8\]](#ref-james2023islp).

## R

Show R code

``` downlit
library(ISLR2)
library(splines)
library(mgcv)
library(ggplot2)
library(boot)
data(Wage)
head(Wage[, c("age", "wage", "education", "year")])
```

## Python

The Python blocks in this lab are shown but not run when the book is rendered, because the render has no Python environment; run them locally. The smoothing-spline and GAM sections also require `pygam`, which is not part of the standard ISLP/sklearn ecosystem — install with `pip install pygam` before running those blocks.

Show R code

``` python
# Not run: the rme render has no Python environment.
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from ISLP import load_data
from sklearn.preprocessing import PolynomialFeatures
from sklearn.linear_model import LinearRegression, LogisticRegression
import statsmodels.api as sm
from patsy import dmatrix
Wage = load_data("Wage")
print(Wage[["age","wage","education","year"]].head())
```

## Polynomial regression

Fit degree-1 through degree-5 polynomials, then use ANOVA to select degree [\[1, p. 314\]](#ref-james2021islr2e).

## R

Show R code

``` downlit
fit1 <- lm(wage ~ poly(age, 1), data = Wage)
fit2 <- lm(wage ~ poly(age, 2), data = Wage)
fit3 <- lm(wage ~ poly(age, 3), data = Wage)
fit4 <- lm(wage ~ poly(age, 4), data = Wage)
fit5 <- lm(wage ~ poly(age, 5), data = Wage)
anova(fit1, fit2, fit3, fit4, fit5)
```

The ANOVA p-values suggest degree 3 or 4 is adequate.

[Figure 13.1](#fig-lab-polynomial) shows the degree-4 fit.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> age_ends <- range(Wage$age)
> age_grid <- seq(age_ends[1], age_ends[2], length.out = 200)
> grid_df <- data.frame(age = age_grid)
> pred <- predict(fit4, newdata = grid_df, se.fit = TRUE)
> df_pred <- data.frame(
>   age = age_grid,
>   fit = pred$fit,
>   lo  = pred$fit - 2 * pred$se.fit,
>   hi  = pred$fit + 2 * pred$se.fit
> )
> ggplot(Wage) +
>   aes(x = age, y = wage) +
>   geom_point(alpha = 0.2, size = 0.8) +
>   geom_ribbon(data = df_pred, aes(y = fit, ymin = lo, ymax = hi),
>               alpha = 0.3, fill = "steelblue") +
>   geom_line(data = df_pred, aes(y = fit), colour = "steelblue", linewidth = 1) +
>   labs(x = "Age (years)", y = "Wage (thousands of dollars)")
> ```
>
> [![Scatter plot of wage against age, from 18 to 80 years, with the degree-4 polynomial curve. The curve rises from about 52 thousand dollars at age 18 to about 120 thousand near age 50, then falls to about 82 thousand at age 80. The band is narrow in middle age and widest at age 80.](generalized-additive-models_files/figure-revealjs/lab-poly-plot-r-1.png)](generalized-additive-models_files/figure-revealjs/lab-poly-plot-r-1.png "Figure 13.1: Degree-4 polynomial regression of wage on age, with a band of two standard errors on each side.")
>
> Figure 13.1: Degree-4 [polynomial regression](#def-polynomial-regression) of wage on age, with a band of two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) on each side.

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
from scipy import stats
results = {}
for deg in range(1, 6):
    X = np.column_stack([Wage["age"] ** k for k in range(1, deg + 1)])
    X = sm.add_constant(X)
    results[deg] = sm.OLS(Wage["wage"], X).fit()

# F-tests between consecutive nested models. compare_f_test() is
# called on the *unrestricted* (more flexible) model and given the
# restricted model as the argument.
for d in range(1, 5):
    f, p, df_diff = results[d + 1].compare_f_test(results[d])
    print(f"Degree {d} vs {d+1}: F={f:.3f}, p={p:.4f}")
```

Show R code

``` python
# Not run: the rme render has no Python environment.
age_grid = np.linspace(Wage["age"].min(), Wage["age"].max(), 200)
X_grid = sm.add_constant(np.column_stack([age_grid ** k for k in range(1, 5)]))
pred4 = results[4].get_prediction(X_grid)
pred_df = pred4.summary_frame(alpha=0.05)

plt.figure(figsize=(7, 4))
plt.scatter(Wage["age"], Wage["wage"], alpha=0.15, s=8)
plt.plot(age_grid, pred_df["mean"], color="steelblue", linewidth=2)
plt.fill_between(age_grid, pred_df["mean_ci_lower"], pred_df["mean_ci_upper"],
                 alpha=0.3, color="steelblue")
plt.title("Degree-4 polynomial fit"); plt.xlabel("Age"); plt.ylabel("Wage")
plt.tight_layout(); plt.show()
```

## Step functions

Cut `age` into four [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) and fit a piecewise-constant model [\[1, p. 316\]](#ref-james2021islr2e).

## R

Show R code

``` downlit
Wage$age_cut <- cut(Wage$age, 4)
fit_step <- lm(wage ~ age_cut, data = Wage)
summary(fit_step)$coef
#>                    Estimate Std. Error  t value    Pr(>|t|)
#> (Intercept)        94.15839    1.47607 63.78997 0.00000e+00
#> age_cut(33.5,49]   24.05349    1.82943 13.14807 1.98232e-38
#> age_cut(49,64.5]   23.66456    2.06796 11.44344 1.04075e-29
#> age_cut(64.5,80.1]  7.64059    4.98742  1.53197 1.25635e-01
```

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
Wage["age_cut"] = pd.cut(Wage["age"], bins=4)
step_dummies = pd.get_dummies(Wage["age_cut"], drop_first=True).astype(float)
X_step = sm.add_constant(step_dummies)
fit_step = sm.OLS(Wage["wage"], X_step).fit()
print(fit_step.summary().tables[1])
```

## Regression splines

Fit a [cubic B-spline](#def-spline) with [knots](#def-knot) at ages 25, 40, and 60, and a [natural cubic spline](#def-natural-cubic-spline) with the same knots [\[1, p. 317\]](#ref-james2021islr2e).

## R

[Figure 13.2](#fig-lab-regression-splines) shows the two fits.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # Redefine age_grid so the splines section runs in isolation
> # (it's also defined in the poly-plot chunk).
> age_ends <- range(Wage$age)
> age_grid <- seq(age_ends[1], age_ends[2], length.out = 200)
> grid_df <- data.frame(age = age_grid)
> knots <- c(25, 40, 60)
> fit_bs <- lm(wage ~ bs(age, knots = knots), data = Wage)
> fit_ns <- lm(wage ~ ns(age, knots = knots), data = Wage)
>
> spline_band <- function(fit, type) {
>   pred <- predict(fit, newdata = grid_df, se.fit = TRUE)
>   data.frame(
>     grid_df,
>     type = type,
>     fit = pred$fit,
>     lo  = pred$fit - 2 * pred$se.fit,
>     hi  = pred$fit + 2 * pred$se.fit
>   )
> }
> df_bs <- spline_band(fit_bs, "B-spline")
> df_ns <- spline_band(fit_ns, "Natural spline")
> df_sp <- rbind(df_bs, df_ns)
>
> ggplot(Wage) +
>   aes(x = age, y = wage) +
>   geom_point(alpha = 0.15, size = 0.6) +
>   geom_ribbon(
>     data = df_sp,
>     aes(y = fit, ymin = lo, ymax = hi, fill = type),
>     alpha = 0.25
>   ) +
>   geom_line(data = df_sp, aes(y = fit, colour = type), linewidth = 1) +
>   labs(
>     x = "Age (years)",
>     y = "Wage (thousands of dollars)",
>     colour = NULL,
>     fill = NULL
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Scatter plot of wage against age, from 18 to 80 years, with two fitted curves that almost coincide between ages 25 and 65. Both rise from under 65 thousand dollars at age 18 to about 120 thousand near age 50. At age 80, the B-spline curve falls to about 77 thousand and the natural spline to about 93 thousand, and the B-spline band is wider.](generalized-additive-models_files/figure-revealjs/lab-splines-r-1.png)](generalized-additive-models_files/figure-revealjs/lab-splines-r-1.png "Figure 13.2: Cubic B-spline and natural cubic spline fits of wage on age, with knots at ages 25, 40, and 60. Each band extends two standard errors to each side.")
>
> Figure 13.2: [Cubic B-spline](#def-spline) and [natural cubic spline](#def-natural-cubic-spline) fits of wage on age, with [knots](#def-knot) at ages 25, 40, and 60. Each band extends two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) to each side.

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
bs_mat = dmatrix("bs(age, knots=(25,40,60), include_intercept=False)",
                 {"age": Wage["age"]}, return_type="dataframe")
ns_mat = dmatrix("cr(age, knots=(25,40,60))",
                 {"age": Wage["age"]}, return_type="dataframe")

fit_bs_py = sm.OLS(Wage["wage"], bs_mat).fit()
fit_ns_py = sm.OLS(Wage["wage"], ns_mat).fit()

bs_grid = dmatrix("bs(age, knots=(25,40,60), include_intercept=False)",
                  {"age": age_grid}, return_type="dataframe")
ns_grid = dmatrix("cr(age, knots=(25,40,60))",
                  {"age": age_grid}, return_type="dataframe")

plt.figure(figsize=(7, 4))
plt.scatter(Wage["age"], Wage["wage"], alpha=0.15, s=6)
plt.plot(age_grid, fit_bs_py.predict(bs_grid), label="B-spline", linewidth=2)
plt.plot(age_grid, fit_ns_py.predict(ns_grid), label="Natural spline", linewidth=2)
plt.legend(); plt.xlabel("Age"); plt.ylabel("Wage")
plt.tight_layout(); plt.show()
```

## Smoothing splines and local regression

A [smoothing spline](#def-smoothing-spline) selects the [penalty parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ by [generalized cross-validation (GCV)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv). LOESS uses a local [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) fit [\[1, pp. 302–306\]](#ref-james2021islr2e).

## R

[`smooth.spline()`](https://rdrr.io/r/stats/smooth.spline.html) doesn’t return [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE), but we can compute them. If the penalty stays the same, each [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) is a weighted [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the wages:

$$\hat{g}(x) = \sum_{i=1}^nw_i(x) \, y_i
\tag{13.1}$$

If the wages are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, then the standard error of the fitted value is:

$${\operatorname{se}\mathopen{}\left(\hat{g}(x)\right)\mathclose{}} = \sigma\sqrt{\sum_{i=1}^nw_i(x)^2}
\tag{13.2}$$

To find each $w_i(x)$, we refit the [spline](#def-spline) to an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) that is 1 at one age and 0 at every other age.

Show R code

``` downlit
fit_ss_16 <- smooth.spline(Wage$age, Wage$wage, df = 16)
fit_ss_gcv <- smooth.spline(Wage$age, Wage$wage, cv = FALSE)  # GCV
fit_lo <- loess(wage ~ age, data = Wage, span = 0.2)

age_seq <- seq(min(Wage$age), max(Wage$age), length.out = 200)
n_by_age <- table(Wage$age)

spline_se <- function(fit) {
  # Column j: the total weight of all the wages at the j-th age
  total_weights <- vapply(
    as.numeric(names(n_by_age)),
    function(a) {
      at_a <- as.numeric(Wage$age == a)
      predict(smooth.spline(Wage$age, at_a, lambda = fit$lambda), age_seq)$y
    },
    numeric(length(age_seq))
  )
  # People of the same age have equal weights
  sum_sq_weights <- drop(total_weights^2 %*% (1 / as.numeric(n_by_age)))
  residuals <- Wage$wage - predict(fit, Wage$age)$y
  sigma2 <- sum(residuals^2) / (nrow(Wage) - fit$df)
  sqrt(sigma2 * sum_sq_weights)
}

pred_lo <- predict(fit_lo, data.frame(age = age_seq), se = TRUE)
smoothers <- c(
  "Spline, df = 16",
  paste0("Spline, GCV (df = ", round(fit_ss_gcv$df, 1), ")"),
  "LOESS, span = 0.2"
)
df_sm <- data.frame(
  age = rep(age_seq, 3),
  fit = c(
    predict(fit_ss_16, age_seq)$y,
    predict(fit_ss_gcv, age_seq)$y,
    pred_lo$fit
  ),
  se = c(spline_se(fit_ss_16), spline_se(fit_ss_gcv), pred_lo$se.fit),
  type = rep(factor(smoothers, levels = smoothers), each = length(age_seq))
)
```

[Figure 13.3](#fig-lab-smoothers) shows the three curves.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(df_sm) +
>   aes(x = age, y = fit) +
>   geom_ribbon(
>     aes(ymin = fit - 2 * se, ymax = fit + 2 * se),
>     alpha = 0.3, fill = "steelblue"
>   ) +
>   geom_line(color = "steelblue", linewidth = 0.8) +
>   facet_wrap(~type) +
>   labs(x = "Age (years)", y = "Wage (thousands of dollars)")
> ```
>
> [![Three panels of estimated mean wage against age from 18 to 80 years, one for each smoother. Each curve rises from about 60 thousand dollars at age 18 to about 120 thousand dollars in middle age, then falls to about 85 to 90 thousand dollars at age 80. The spline chosen by GCV is the smoothest and has the narrowest band. The spline with 16 degrees of freedom and the LOESS curve have small bumps in middle age. All three bands are widest at the oldest ages.](generalized-additive-models_files/figure-revealjs/lab-smooth-plot-r-1.png)](generalized-additive-models_files/figure-revealjs/lab-smooth-plot-r-1.png "Figure 13.3: Estimated mean wage by age from three smoothers, with bands of two standard errors on each side. The bands treat the amount of smoothing as known in advance.")
>
> Figure 13.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean wage by age from three smoothers, with bands of two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) on each side. The bands treat the amount of smoothing as known in advance.

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
from pygam import LinearGAM, s as gam_s
from statsmodels.nonparametric.smoothers_lowess import lowess

# Smoothing spline via pyGAM
gam_smooth = LinearGAM(gam_s(0, n_splines=25)).gridsearch(
    Wage[["age"]].values, Wage["wage"].values)
XX = gam_smooth.generate_X_grid(term=0, n=200)
pdep, confi = gam_smooth.partial_dependence(term=0, X=XX, width=0.95)

# LOESS
lo_fit = lowess(Wage["wage"], Wage["age"], frac=0.2)

fig, axes = plt.subplots(1, 2, figsize=(12, 4))
axes[0].scatter(Wage["age"], Wage["wage"], alpha=0.15, s=6)
axes[0].plot(XX.ravel(), pdep, color="steelblue", linewidth=2, label="Smoothing spline (GCV)")
axes[0].fill_between(XX.ravel(), confi[:,0], confi[:,1], alpha=0.3)
axes[0].set_xlabel("Age"); axes[0].set_ylabel("Wage"); axes[0].legend()

axes[1].scatter(Wage["age"], Wage["wage"], alpha=0.15, s=6)
axes[1].plot(lo_fit[:,0], lo_fit[:,1], color="tomato", linewidth=2, label="LOESS span=0.2")
axes[1].set_xlabel("Age"); axes[1].set_ylabel("Wage"); axes[1].legend()
plt.tight_layout(); plt.show()
```

## GAMs: continuous outcome

Fit three GAMs for `wage` on the `Wage` data and compare them with [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic). The book’s lab [\[1, p. 319\]](#ref-james2021islr2e) uses the `gam` package, with [smoothing splines](#def-smoothing-spline) `s(year, 4)` and `s(age, 5)` of 4 and 5 degrees of freedom. It compares, using [`anova()`](https://rdrr.io/r/stats/anova.html), a model without `year`, a model with `year` entering as a straight line, and a model with `year` smooth. This lab uses `mgcv` instead, so the smooths `s(year, k = 4)` and `s(age, k = 5)` have basis dimension 4 and 5, which is not the same as 4 and 5 degrees of freedom, and `mgcv` chooses the amount of smoothing itself. It uses the `mgcv` default `method = "GCV.Cp"` for smoothness selection. For new analyses, we recommend `method = "REML"` (see [Chapter 6](#sec-smoothing-splines) and [Chapter 10](#sec-gam-fitting)). In the Python tab, `pygam`’s `n_splines = 4` and `n_splines = 5` are likewise basis sizes, not degrees of freedom, and `gridsearch()` chooses the smoothing penalties.

## R

Show R code

``` downlit
gam1 <- gam(wage ~ s(year, k = 4) + s(age, k = 5) + education,
            data = Wage)
gam2 <- gam(wage ~ year + s(age, k = 5) + education,
            data = Wage)
gam3 <- gam(wage ~ s(year, k = 4) + poly(age, 4) + education,
            data = Wage)

AIC(gam1, gam2, gam3)
```

Show R code

``` downlit

# Book's question: does year belong, and does it need a smooth?
gam0 <- gam(wage ~ s(age, k = 5) + education, data = Wage)
anova(gam0, gam2, gam1, test = "F")
```

[Figure 13.4](#fig-lab-gam-continuous) shows the two smooths of `gam1`.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> par(mfrow = c(1, 2))
> plot(gam1, scheme = 1, seWithMean = TRUE)
> ```
>
> [![Two panels of partial effects on wage, with bands. The effect of year rises in nearly a straight line, from about 3 thousand dollars below average in 2003 to about 4 thousand above in 2009. The effect of age rises from about 37 thousand dollars below average at age 18 to about 7 thousand above near age 47, then falls to about 14 thousand below at age 80, where the band is widest.](generalized-additive-models_files/figure-revealjs/lab-gam-plot-r-1.png)](generalized-additive-models_files/figure-revealjs/lab-gam-plot-r-1.png "Figure 13.4: Partial effects of year and age on wage, in thousands of dollars, in the model gam1, which also adjusts for education. The shaded bands are two standard errors on each side.")
>
> Figure 13.4: Partial effects of year and age on wage, in thousands of dollars, in the model `gam1`, which also adjusts for education. The shaded bands are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) on each side.

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
from pygam import LinearGAM, s as gam_s, f as gam_f

edu_codes = Wage["education"].cat.codes.values
X_gam = np.column_stack([Wage["year"].values,
                         Wage["age"].values,
                         edu_codes])
y_gam = Wage["wage"].values

gam_py = LinearGAM(
    gam_s(0, n_splines=4) + gam_s(1, n_splines=5) + gam_f(2)
).gridsearch(X_gam, y_gam)

print("AIC:", gam_py.statistics_["AIC"])

fig, axes = plt.subplots(1, 3, figsize=(14, 4))
titles = ["year", "age", "education"]
for i, ax in enumerate(axes):
    XX = gam_py.generate_X_grid(term=i)
    pdep, confi = gam_py.partial_dependence(term=i, X=XX, width=0.95)
    ax.plot(XX[:, i], pdep, linewidth=2)
    ax.fill_between(XX[:, i], confi[:,0], confi[:,1], alpha=0.3)
    ax.set_xlabel(titles[i]); ax.set_ylabel("Partial effect")
plt.tight_layout(); plt.show()
```

## GAMs: binary outcome

Predict whether a worker earns more than \$250k using a logistic GAM. Like the book’s lab, we leave out the workers who did not finish high school, because none of them earns that much. The book keeps `year` as a straight line in this model. Here `year` is smooth, as in the continuous-outcome GAMs.

## R

Show R code

``` downlit
Wage$high <- factor(ifelse(Wage$wage > 250, "High", "Low"),
                    levels = c("Low", "High"))

fit_logit_gam <- gam(
  high ~ s(year, k = 4) + s(age, k = 5) + education,
  family = binomial,
  data = Wage,
  subset = (education != "1. < HS Grad")
)
stopifnot(fit_logit_gam$converged)
summary(fit_logit_gam)
#> 
#> Family: binomial 
#> Link function: logit 
#> 
#> Formula:
#> high ~ s(year, k = 4) + s(age, k = 5) + education
#> 
#> Parametric coefficients:
#>                             Estimate Std. Error z value Pr(>|z|)    
#> (Intercept)                   -5.621      0.485  -11.58  < 2e-16 ***
#> education3. Some College       0.788      0.589    1.34  0.18078    
#> education4. College Grad       1.822      0.499    3.65  0.00026 ***
#> education5. Advanced Degree    2.992      0.476    6.28  3.3e-10 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Approximate significance of smooth terms:
#>          edf Ref.df Chi.sq p-value  
#> s(year) 1.00   1.00   0.14   0.704  
#> s(age)  3.71   3.95   9.41   0.049 *
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> R-sq.(adj) =  0.0494   Deviance explained = 15.7%
#> UBRE = -0.77287  Scale est. = 1         n = 2732
```

[Figure 13.5](#fig-lab-gam-binary) shows the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) for a worker whose education ended with high school. We calculate each curve and its band in [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds), then apply the [inverse logit](../chapters/binary-outcome-associations.llms.md#def-expit), [`plogis()`](https://rdrr.io/r/stats/Logistic.html).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # Vary one predictor and hold the other at its median.
> high_wage_curve <- function(variable, data) {
>   new <- data.frame(
>     year = rep(median(data$year), 200),
>     age = median(data$age),
>     education = "2. HS Grad"
>   )
>   new[[variable]] <- seq(
>     min(data[[variable]]), max(data[[variable]]), length.out = 200
>   )
>   pred <- predict(fit_logit_gam, new, type = "link", se.fit = TRUE)
>   data.frame(
>     variable = variable,
>     value = new[[variable]],
>     probability = plogis(pred$fit),
>     lower = plogis(pred$fit - 1.96 * pred$se.fit),
>     upper = plogis(pred$fit + 1.96 * pred$se.fit)
>   )
> }
> high_wage <- rbind(
>   high_wage_curve("year", Wage),
>   high_wage_curve("age", Wage)
> )
> ggplot(high_wage) +
>   aes(x = value, y = probability) +
>   geom_ribbon(aes(ymin = lower, ymax = upper), alpha = 0.2) +
>   geom_line() +
>   facet_wrap(~variable, scales = "free_x") +
>   labs(x = NULL, y = "Probability of a wage over $250k")
> ```
>
> [![Two panels of the estimated probability of a wage over \$250k, with bands. Against age, the curve is near 0 at age 18, stays between 0.6 and 0.9 percent from about age 38 to age 65, and is near 0 again at age 80, where the band reaches above 7 percent. Against year, from 2003 to 2009, the curve is almost flat near 0.7 percent, inside a band from about 0.3 to 2 percent.](generalized-additive-models_files/figure-revealjs/lab-gam-logistic-plot-r-1.png)](generalized-additive-models_files/figure-revealjs/lab-gam-logistic-plot-r-1.png "Figure 13.5: Estimated probability of earning more than $250k, for a worker whose education ended with high school. In each panel, the other predictor is at its median: 42 years of age, or the year 2006. The shaded bands are 95% pointwise confidence bands.")
>
> Figure 13.5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of earning more than \$250k, for a worker whose education ended with high school. In each panel, the other [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is at its [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median): 42 years of age, or the year 2006. The shaded bands are 95% pointwise [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## Python

Show R code

``` python
# Not run: the rme render has no Python environment.
from pygam import LogisticGAM, s as gam_s, f as gam_f
from scipy.special import expit

mask = Wage["education"] != "1. < HS Grad"
W2 = Wage[mask].copy()
W2["high"] = (W2["wage"] > 250).astype(int)
# drop the unused level so the codes run from 0, as pygam's factor term expects:
edu2 = W2["education"].cat.remove_unused_categories().cat.codes.values

X_log = np.column_stack([W2["year"].values,
                          W2["age"].values,
                          edu2])
y_log = W2["high"].values

gam_log = LogisticGAM(
    gam_s(0, n_splines=4) + gam_s(1, n_splines=5) + gam_f(2)
).gridsearch(X_log, y_log)

print("Training accuracy:", (gam_log.predict(X_log) == y_log).mean())

# pygam's partial effects are on the log-odds scale and leave out the intercept
# (the last coefficient), so add it back before applying the inverse logit:
intercept = gam_log.coef_[-1]

fig, axes = plt.subplots(1, 3, figsize=(14, 4))
titles = ["year", "age", "education"]
for i, ax in enumerate(axes):
    XX = gam_log.generate_X_grid(term=i)
    pdep, confi = gam_log.partial_dependence(term=i, X=XX, width=0.95)
    ax.plot(XX[:, i], expit(pdep + intercept), linewidth=2)
    ax.fill_between(XX[:, i],
                    expit(confi[:, 0] + intercept),
                    expit(confi[:, 1] + intercept),
                    alpha=0.3)
    ax.set_xlabel(titles[i]); ax.set_ylabel("P(wage > 250k)")
plt.tight_layout(); plt.show()
```

# 14 Exercises

## 14.1 Conceptual exercises

Exercises adapted from James et al. [\[1, pp. 321–322\]](#ref-james2021islr2e) and Hastie et al. [\[18, Sec. 9.1\]](#ref-hastie2009esl2e).

### 14.1.1 Piecewise polynomial continuity (ISLRv2 Conceptual 1)

> **NOTE:**
>
> **Exercise 14.1** A cubic polynomial with one interior knot at $\xi$ uses the truncated power basis:
>
> $$f(X) = \beta_0 + \beta_1 X+ \beta_2 X^2 + \beta_3 X^3 + \beta_4 (X-\xi)_+^3  \tag{14.1}$$
>
> Here $(u)_+ = \max(u,0)$ is the positive part of $u$.
>
> Express $f(X)$ as two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial), $f_1(X)$ for $X< \xi$ and $f_2(X)$ for $X\ge \xi$.

> **NOTE:**
>
> *Solution 14.1*.
>
> For $X< \xi$, the positive part is zero. Substituting that value into [Equation 14.1](#eq-spline-truncated-basis) leaves the [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) $f_1$:
>
> $$\begin{aligned}
> f_1(X)
> &= \beta_0 + \beta_1 X+ \beta_2 X^2 + \beta_3 X^3 + \beta_4 \cdot 0^3
> \\ &\quad \text{(for } X< \xi \text{, } (X-\xi)_+ = 0 \text{)} \\
> &= \beta_0 + \beta_1 X+ \beta_2 X^2 + \beta_3 X^3
> \\ &\quad \text{(} 0^3 = 0 \text{, so the last term drops out)}
> \end{aligned}
> \tag{14.2}$$
>
> For $X\ge \xi$, the positive part is $X- \xi$. Substituting that value into [Equation 14.1](#eq-spline-truncated-basis) adds one cubic term to $f_1$:
>
> $$\begin{aligned}
> f_2(X)
> &= \beta_0 + \beta_1 X+ \beta_2 X^2 + \beta_3 X^3 + \beta_4 (X-\xi)^3
> \\ &\quad \text{(for } X\ge \xi \text{, } (X-\xi)_+ = X-\xi \text{)} \\
> &= f_1(X) + \beta_4 (X-\xi)^3
> \\ &\quad \text{(the first four terms are } f_1(X) \text{)}
> \end{aligned}
> \tag{14.3}$$

> **NOTE:**
>
> **Exercise 14.2** Use the truncated power basis and the two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) $f_1$ and $f_2$ from [Exercise 14.1](#exr-spline-continuity).
>
> Show that $f_1$ and $f_2$ take the same value at the knot $\xi$.

> **NOTE:**
>
> *Solution 14.2*.
>
> Evaluate the difference between the two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) at the knot:
>
> $$\begin{aligned}
> f_2(\xi) - f_1(\xi)
> &= \beta_4 (\xi-\xi)^3
> && \text{(} f_2 = f_1 + \beta_4 (X-\xi)^3 \text{ at } X= \xi \text{)} \\
> &= \beta_4 \cdot 0^3
> && \text{(} \xi - \xi = 0 \text{)} \\
> &= 0
> && \text{(} 0^3 = 0 \text{)}
> \end{aligned}
> \tag{14.4}$$
>
> Adding $f_1(\xi)$ to both sides of [Equation 14.4](#eq-spline-continuity-value-diff) gives $f_2(\xi) = f_1(\xi)$. The function $f$ is therefore [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) the knot.

> **NOTE:**
>
> **Exercise 14.3** Use the truncated power basis and the two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) $f_1$ and $f_2$ from [Exercise 14.1](#exr-spline-continuity).
>
> Show that the first [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of $f_1$ and $f_2$ agree at the knot $\xi$.

> **NOTE:**
>
> *Solution 14.3*.
>
> Differentiate $f_2(X) = f_1(X) + \beta_4 (X-\xi)^3$ term by term, then evaluate the difference at the knot:
>
> $$\begin{aligned}
> f_2^{\prime}(X)
> &= f_1^{\prime}(X) + \beta_4 \cdot 3 (X-\xi)^2
> \\ &\quad \text{(power rule applied to } (X-\xi)^3 \text{)} \\
> f_2^{\prime}(\xi) - f_1^{\prime}(\xi)
> &= 3 \beta_4 (\xi-\xi)^2
> \\ &\quad \text{(subtract } f_1^{\prime}(\xi) \text{ and set } X= \xi \text{)} \\
> &= 3 \beta_4 \cdot 0^2
> \\ &\quad \text{(} \xi - \xi = 0 \text{)} \\
> &= 0
> \\ &\quad \text{(} 0^2 = 0 \text{)}
> \end{aligned}
> \tag{14.5}$$
>
> Adding $f_1^{\prime}(\xi)$ to both sides of [Equation 14.5](#eq-spline-continuity-first-derivative-diff) gives $f_2^{\prime}(\xi) = f_1^{\prime}(\xi)$.

> **NOTE:**
>
> **Exercise 14.4** Use the truncated power basis and the two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) $f_1$ and $f_2$ from [Exercise 14.1](#exr-spline-continuity).
>
> Show that the [second derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of $f_1$ and $f_2$ agree at the knot $\xi$.

> **NOTE:**
>
> *Solution 14.4*.
>
> Differentiate $f_2^{\prime}(X) = f_1^{\prime}(X) + 3 \beta_4 (X-\xi)^2$ term by term, then evaluate the difference at the knot:
>
> $$\begin{aligned}
> f_2^{\prime\prime}(X)
> &= f_1^{\prime\prime}(X) + 3 \beta_4 \cdot 2 (X-\xi)
> \\ &\quad \text{(power rule applied to } (X-\xi)^2 \text{)} \\
> &= f_1^{\prime\prime}(X) + 6 \beta_4 (X-\xi)
> \\ &\quad \text{(} 3 \cdot 2 = 6 \text{)} \\
> f_2^{\prime\prime}(\xi) - f_1^{\prime\prime}(\xi)
> &= 6 \beta_4 (\xi-\xi)
> \\ &\quad \text{(subtract } f_1^{\prime\prime}(\xi) \text{ and set } X= \xi \text{)} \\
> &= 6 \beta_4 \cdot 0
> \\ &\quad \text{(} \xi - \xi = 0 \text{)} \\
> &= 0
> \\ &\quad \text{(anything times zero is zero)}
> \end{aligned}
> \tag{14.6}$$
>
> Adding $f_1^{\prime\prime}(\xi)$ to both sides of [Equation 14.6](#eq-spline-continuity-second-derivative-diff) gives $f_2^{\prime\prime}(\xi) = f_1^{\prime\prime}(\xi)$.

> **NOTE:**
>
> **Exercise 14.5** Use the truncated power basis and the two [cubics](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) $f_1$ and $f_2$ from [Exercise 14.1](#exr-spline-continuity).
>
> State the highest order of [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) that is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) the knot $\xi$, by comparing the third derivatives of $f_1$ and $f_2$.

> **NOTE:**
>
> *Solution 14.5*. Differentiate $f_2^{\prime\prime}(X) = f_1^{\prime\prime}(X) + 6 \beta_4 (X-\xi)$ and $f_1^{\prime\prime}(X)$ once more:
>
> $$\begin{aligned}
> f_1^{\prime\prime\prime}(X)
> &= 6 \beta_3
> \\ &\quad \text{(the third derivative of } \beta_3 X^3 \text{; lower powers vanish)} \\
> f_2^{\prime\prime\prime}(X)
> &= f_1^{\prime\prime\prime}(X) + 6 \beta_4
> \\ &\quad \text{(derivative of } 6 \beta_4 (X-\xi) \text{)} \\
> &= 6 \beta_3 + 6 \beta_4
> \\ &\quad \text{(substitute } f_1^{\prime\prime\prime} = 6 \beta_3 \text{)} \\
> f_2^{\prime\prime\prime}(\xi) - f_1^{\prime\prime\prime}(\xi)
> &= 6 \beta_4
> \\ &\quad \text{(subtract } 6 \beta_3 \text{)}
> \end{aligned}
> \tag{14.7}$$
>
> The difference in [Equation 14.7](#eq-spline-continuity-third-derivative-diff) is nonzero whenever $\beta_4 \ne 0$. So the third [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) jumps at the knot. The function and its first and [second derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) are [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) the knot. Therefore the truncated power basis gives a cubic spline, which is continuous with continuous first and second derivatives and a jump in the third derivative at each knot.

### 14.1.2 Smoothing spline penalty behavior (ISLRv2 Conceptual 2)

> **NOTE:**
>
> **Exercise 14.6** The [smoothing spline](#def-smoothing-spline) minimizes the penalized [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss):
>
> $$\hat{g} = \arg \min_g \mathopen{}\left\{\sum_{i=1}^n{\mathopen{}\left(y_{i} - g(x_{i})\right)\mathclose{}}^2 + \lambda\int_{t=-\infty}^{\infty} {\mathopen{}\left(g^{\prime\prime}(t)\right)\mathclose{}}^{2} \, dt\right\}\mathclose{} \tag{14.8}$$
>
> Here $\lambda\ge 0$ is the penalty weight, and $g^{\prime\prime}$ is the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of $g$.
>
> Determine the limiting form of $\hat{g}$ as $\lambda\to \infty$.

> **NOTE:**
>
> *Solution 14.6*. As $\lambda\to \infty$, the roughness penalty in [Equation 14.8](#eq-smoothing-spline-objective) dominates the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). The penalty is zero only when $g^{\prime\prime}(t) = 0$ for all $t$. The only functions with a zero [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) everywhere are [linear functions](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function), $g(x) = a + b x$. So $\hat{g}$ converges to the ordinary least-squares line.

> **NOTE:**
>
> **Exercise 14.7** Use the [smoothing spline](#def-smoothing-spline) in [Equation 14.8](#eq-smoothing-spline-objective), defined in [Exercise 14.6](#exr-smoothing-penalty).
>
> Determine the limiting form of $\hat{g}$ as $\lambda\to 0$.

> **NOTE:**
>
> *Solution 14.7*. As $\lambda\to 0$, the roughness penalty in [Equation 14.8](#eq-smoothing-spline-objective) vanishes. Only the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is left to minimize. That sum is smallest when $g(x_i) = y_i$ for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). So $\hat{g}$ becomes a function that interpolates every training point.

> **NOTE:**
>
> **Exercise 14.8** Use the [smoothing spline](#def-smoothing-spline) in [Equation 14.8](#eq-smoothing-spline-objective), defined in [Exercise 14.6](#exr-smoothing-penalty).
>
> Determine the training [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of $\hat{g}$ as $\lambda\to 0$.

> **NOTE:**
>
> *Solution 14.8*. As $\lambda\to 0$, the [spline](#def-spline) interpolates every training point, so $\hat{g}(x_i) = y_i$ for each $i$. Each residual is then zero:
>
> $$\begin{aligned}
> \operatorname{RSS}
> &= \sum_{i=1}^n{\mathopen{}\left(y_i - \hat{g}\mathopen{}\left(x_i\right)\mathclose{}\right)\mathclose{}}^{2}
> \\ &\quad \text{(definition of the training residual sum of squares)}
> \\
> &= \sum_{i=1}^n0^2
> \\ &\quad \text{(each residual is zero under interpolation)}
> \\
> &= \sum_{i=1}^n0
> \\ &\quad \text{(square of zero)}
> \\
> &= 0
> \\ &\quad \text{(a sum of zeros is zero)}
> \end{aligned}
> \tag{14.9}$$
>
> So the training [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is zero, which is the overfit extreme.

> **NOTE:**
>
> **Theorem 14.1 (Smoothing spline with an infinite penalty is the least-squares line)** Let $(x_1, y_1), \ldots, (x_n, y_n)$ be data with at least two distinct values of $x_i$. For $\lambda\ge 0$, let $\hat{g}_\lambda$ be the [smoothing spline](#def-smoothing-spline) that minimizes
>
> $$\sum_{i=1}^n{\mathopen{}\left(y_{i} - g(x_{i})\right)\mathclose{}}^2 + \lambda\int_{t=-\infty}^{\infty} {\mathopen{}\left(g^{\prime\prime}(t)\right)\mathclose{}}^{2} \, dt
> \tag{14.10}$$
>
> As $\lambda\to \infty$, $\hat{g}_\lambda$ converges to the ordinary least-squares line $g(x) = a + bx$.

> **NOTE:**
>
> *Proof*. Write $\operatorname{RSS}(g) \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(y_{i} - g(x_{i})\right)\mathclose{}}^2$ and $\text{Rough}(g) \stackrel{\text{def}}{=}\int_{t=-\infty}^{\infty} g^{\prime\prime}(t)^2 \, dt$, and let $g_{\text{line}}$ be the [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line, which is unique because at least two of the $x_{i}$ are different. A line has $\text{Rough}(g_{\text{line}}) = 0$. For every $\lambda> 0$:
>
> $$\begin{aligned}
> \operatorname{RSS}(\hat{g}_\lambda) + \lambda\text{Rough}(\hat{g}_\lambda)
> &\le \operatorname{RSS}(g_{\text{line}}) + \lambda\text{Rough}(g_{\text{line}})
> \\ &\quad \text{(} \hat{g}_\lambda\text{ is the minimizer)}
> \\ &= \operatorname{RSS}(g_{\text{line}})
> \\ &\quad \text{(} \text{Rough}(g_{\text{line}}) = 0 \text{)}
> \end{aligned}
> \tag{14.11}$$
>
> Neither term on the left is negative, so each is at most $\operatorname{RSS}(g_{\text{line}})$. Therefore $\operatorname{RSS}(\hat{g}_\lambda) \le \operatorname{RSS}(g_{\text{line}})$, and $\text{Rough}(\hat{g}_\lambda) \le \operatorname{RSS}(g_{\text{line}}) / \lambda$, which goes to 0 as $\lambda\to \infty$.
>
> By [Remark 6.2](#rem-smoothing-spline-natural-cubic), each $\hat{g}_\lambda$ is a [natural cubic spline](#def-natural-cubic-spline) with [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) at the distinct $x_{i}$. At any $x$, $\hat{g}_\lambda(x)$ is a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of the values of $\hat{g}_\lambda$ at the knots. Therefore, when those values [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence), the whole curve converges. The [bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) on $\operatorname{RSS}(\hat{g}_\lambda)$ keeps those values in a [bounded](https://morrison-lab.github.io/mds/algebra-convexity.html#def-bounded) set. So every [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of penalties that goes to $\infty$ has a subsequence along which $\hat{g}_\lambda$ [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to some natural cubic spline $g^*$.
>
> $\text{Rough}$ and $\operatorname{RSS}$ are [quadratic polynomials](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) in the values at the knots, so they are [continuous functions](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) of those values, and therefore $\text{Rough}(g^*) = 0$ and $\operatorname{RSS}(g^*) \le \operatorname{RSS}(g_{\text{line}})$. The first fact makes $g^*$ a line, and the second makes it the least-squares line, $g_{\text{line}}$. Every such subsequence has the same [limit](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit), so $\hat{g}_\lambda$ itself converges to $g_{\text{line}}$.

> **NOTE:**
>
> **Example 14.1 (A heavily penalized smoothing spline matches the least-squares line)** In the built-in `cars` data, the code below fits a smoothing spline of stopping distance on speed with a very large penalty, and compares its fitted values with those of the least-squares line:
>
> Show R code
>
> ``` downlit
> cars_lm <- lm(dist ~ speed, data = cars)
> cars_big_lambda <- smooth.spline(cars$speed, cars$dist, lambda = 1e6)
> max_gap <- max(abs(predict(cars_big_lambda, cars$speed)$y - fitted(cars_lm)))
> ```
>
> The largest gap between the two sets of fitted values is 0.00067, which is negligible next to stopping distances measured in feet, as [Theorem 14.1](#thm-smoothing-spline-large-penalty) says.

> **NOTE:**
>
> **Theorem 14.2 (Smoothing spline with no penalty interpolates the training data)** Let $(x_1, y_1), \ldots, (x_n, y_n)$ be data with distinct values $x_i$, and let $\hat{g}_\lambda$ be the smoothing spline of [Theorem 14.1](#thm-smoothing-spline-large-penalty). As $\lambda\to 0$, $\hat{g}_\lambda$ approaches a function that interpolates every training point, $g(x_i) = y_i$ for all $i$, so the training residual sum of squares $\sum_{i=1}^n(y_i - \hat{g}_\lambda(x_i))^2$ approaches $0$.

> **NOTE:**
>
> *Proof*. This proof combines the solutions to [Exercise 14.7](#exr-smoothing-penalty-zero) and [Exercise 14.8](#exr-smoothing-penalty-training-rss). Write $\operatorname{RSS}(g) \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(y_{i} - g(x_{i})\right)\mathclose{}}^2$ and $\text{Rough}(g) \stackrel{\text{def}}{=}\int_{t=-\infty}^{\infty} g^{\prime\prime}(t)^2 \, dt$. Let $g_0$ be the [natural cubic spline](#def-natural-cubic-spline) that has its [knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) at the $x_{i}$ and passes through every [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space). There is such a [spline](#def-spline) because the $x_{i}$ are distinct, and its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is 0. For every $\lambda> 0$:
>
> $$\begin{aligned}
> \operatorname{RSS}(\hat{g}_\lambda)
> &\le \operatorname{RSS}(\hat{g}_\lambda) + \lambda\text{Rough}(\hat{g}_\lambda)
> && \text{(the penalty is not negative)}
> \\ &\le \operatorname{RSS}(g_0) + \lambda\text{Rough}(g_0)
> && \text{(} \hat{g}_\lambda\text{ is the minimizer)}
> \\ &= \lambda\text{Rough}(g_0)
> && \text{(} \operatorname{RSS}(g_0) = 0 \text{)}
> \end{aligned}
> \tag{14.12}$$
>
> The number $\text{Rough}(g_0)$ does not depend on $\lambda$, so $\operatorname{RSS}(\hat{g}_\lambda) \to 0$ as $\lambda\to 0$. Every squared [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) then goes to 0 too, so $\hat{g}_\lambda(x_{i}) \to y_{i}$ for every $i$. By [Remark 6.2](#rem-smoothing-spline-natural-cubic), $\hat{g}_\lambda$ is a natural cubic spline with knots at the $x_{i}$. At any $x$, $\hat{g}_\lambda(x)$ is a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of the values of $\hat{g}_\lambda$ at the knots. Those values approach the $y_{i}$, which are the values of $g_0$, so $\hat{g}_\lambda$ approaches $g_0$.

> **NOTE:**
>
> **Example 14.2 (A barely penalized smoothing spline interpolates the data)** The code below simulates 20 noisy observations of a sine curve at distinct values of $x$, fits a smoothing spline with a tiny penalty, and computes its training residual sum of squares:
>
> Show R code
>
> ``` downlit
> set.seed(1)
> sim_x <- sort(runif(20))
> sim_y <- sin(2 * pi * sim_x) + rnorm(20, sd = 0.3)
> sim_small_lambda <- smooth.spline(sim_x, sim_y, lambda = 1e-12)
> sim_rss <- sum((sim_y - predict(sim_small_lambda, sim_x)$y)^2)
> ```
>
> The training residual sum of squares is 8.1e-11, which is essentially 0 even though the data have noise standard deviation 0.3, as [Theorem 14.2](#thm-smoothing-spline-zero-penalty) says.

## 14.2 Applied exercises

Applied exercises adapted from James et al. [\[1, pp. 323–326\]](#ref-james2021islr2e) and Hastie et al. [\[18, Sec. 9.1\]](#ref-hastie2009esl2e).

### 14.2.1 Polynomial regression and step functions (ISLRv2 Applied 6)

> **NOTE:**
>
> **Exercise 14.9** Use the `Wage` dataset from the `ISLR2` package [\[1\]](#ref-james2021islr2e), with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) `wage` and [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) `age`.
>
> Use [10-fold cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) to choose the [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) $d^*$ for [predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) `wage` from `age`, and plot the [CV errors](https://morrison-lab.github.io/sds/model-validation.html#def-cv-estimate) for degrees 1 through 10.

> **NOTE:**
>
> *Solution 14.9*.
>
> ## R
>
> Show R code
>
> ``` downlit
> library(ISLR2)
> library(boot)
> library(ggplot2)
> set.seed(1)
> cv_poly <- vapply(1:10, function(d) {
>   cv.glm(Wage, glm(wage ~ poly(age, d), data = Wage), K = 10)$delta[1]
> }, numeric(1))
> best_d <- which.min(cv_poly)
> cat("CV-selected degree:", best_d, "\n")
> #> CV-selected degree: 9
> ```
>
> [Figure 14.1](#fig-wage-polynomial-cv) shows the [CV errors](https://morrison-lab.github.io/sds/model-validation.html#def-cv-estimate).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot(
> >   cv_poly,
> >   type = "b",
> >   xlab = "Degree",
> >   ylab = "Cross-validation error"
> > )
> > points(best_d, cv_poly[best_d], col = "red", pch = 19)
> > ```
> >
> > [![Cross-validation error against polynomial degree, from 1 to 10. The error falls from about 1677 at degree 1 to about 1601 at degree 2, and then stays between about 1594 and 1598. A red dot marks the smallest error, at degree 9.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-43-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-43-1.png "Figure 14.1: Cross-validation error of polynomial regression of wage on age, by degree. The red dot marks the smallest one.")
> >
> > Figure 14.1: [Cross-validation error](https://morrison-lab.github.io/sds/model-validation.html#def-cv-estimate) of [polynomial regression](#def-polynomial-regression) of wage on age, by [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree). The red dot marks the smallest one.
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> import numpy as np
> import pandas as pd
> import matplotlib.pyplot as plt
> import statsmodels.api as sm
> from sklearn.preprocessing import PolynomialFeatures, StandardScaler
> from sklearn.linear_model import LinearRegression
> from sklearn.pipeline import Pipeline
> from sklearn.model_selection import KFold, cross_val_score
> from ISLP import load_data
> Wage = load_data("Wage")
> X = Wage["age"].values.reshape(-1, 1)
> y = Wage["wage"].values
> folds = KFold(10, shuffle=True, random_state=1)
>
> # Standardize age first: raw age**10 is of order 1e17, which makes the
> # least-squares problem ill-conditioned (the R solution uses orthogonal poly()).
> cv_errs = [-cross_val_score(
>     Pipeline([("scale", StandardScaler()),
>               ("poly", PolynomialFeatures(d, include_bias=False)),
>               ("reg", LinearRegression())]),
>     X, y, cv=folds, scoring="neg_mean_squared_error").mean()
>     for d in range(1, 11)]
> best_d = int(np.argmin(cv_errs)) + 1
> print(f"CV-selected degree: {best_d}")
> ```

> **NOTE:**
>
> **Exercise 14.10** Use the `Wage` data and the [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) $d^*$ that [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) chose in [Exercise 14.9](#exr-wage-polynomial-cv).
>
> Fit the degree-$d^*$ [polynomial regression](#def-polynomial-regression) of `wage` on `age`, and plot it with a 95% confidence band.

> **NOTE:**
>
> *Solution 14.10*.
>
> ## R
>
> [Figure 14.2](#fig-wage-poly-band) shows the fit.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_ends <- range(Wage$age)
> > age_grid <- data.frame(age = age_ends[1]:age_ends[2])
> > fit_best <- lm(wage ~ poly(age, best_d), data = Wage)
> > best_pred <- predict(fit_best, age_grid, interval = "confidence")
> > band <- cbind(age_grid, best_pred)
> > ggplot(Wage) +
> >   aes(x = age, y = wage) +
> >   geom_point(alpha = 0.15) +
> >   geom_ribbon(data = band, aes(y = fit, ymin = lwr, ymax = upr),
> >               alpha = 0.3) +
> >   geom_line(data = band, aes(y = fit), colour = "steelblue", linewidth = 1) +
> >   labs(x = "Age (years)", y = "Wage (thousands of dollars)")
> > ```
> >
> > [![Scatter plot of wage against age, from 18 to 80 years, with the fitted polynomial curve and its band. The curve rises from about 63 thousand dollars at age 18 to about 120 thousand near age 40, stays near that level until about age 62, and then falls, with a bump near age 78. The band is narrow up to age 60 and much wider after age 70.](generalized-additive-models_files/figure-revealjs/unnamed-chunk-45-1.png)](generalized-additive-models_files/figure-revealjs/unnamed-chunk-45-1.png "Figure 14.2: Polynomial regression of wage on age, with the degree chosen by cross-validation and a 95% confidence band.")
> >
> > Figure 14.2: [Polynomial regression](#def-polynomial-regression) of wage on age, with the [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) chosen by [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) and a 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # Degree-best_d fit with a 95% confidence band
> age_lo, age_hi = Wage["age"].min(), Wage["age"].max()
> age_grid = np.linspace(age_lo, age_hi, age_hi - age_lo + 1)
> scaler = StandardScaler().fit(X)
> poly = PolynomialFeatures(best_d)
> fit_poly = sm.OLS(y, poly.fit_transform(scaler.transform(X))).fit()
> pred = fit_poly.get_prediction(
>     poly.transform(scaler.transform(age_grid.reshape(-1, 1)))
> ).summary_frame(alpha=0.05)
> plt.scatter(Wage["age"], Wage["wage"], alpha=0.15, s=6)
> plt.plot(age_grid, pred["mean"], color="steelblue", linewidth=2)
> plt.fill_between(age_grid, pred["mean_ci_lower"], pred["mean_ci_upper"],
>                  alpha=0.3)
> plt.xlabel("Age"); plt.ylabel("Wage"); plt.show()
> ```

> **NOTE:**
>
> **Exercise 14.11** Use the `Wage` data from [Exercise 14.9](#exr-wage-polynomial-cv), with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) `wage` and [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) `age`.
>
> Use [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) to choose the number of cut-points $K^*$ for a step-function model of `wage` on `age`, and plot the chosen step-function fit.

> **NOTE:**
>
> *Solution 14.11*. A step function with $K$ cut-points has $K + 1$ [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), so `cut(age, K + 1)` makes it.
>
> ## R
>
> Show R code
>
> ``` downlit
> cv_step <- vapply(1:9, function(K) {
>   wage_cut <- transform(Wage, age_cut = cut(age, K + 1))
>   cv.glm(wage_cut, glm(wage ~ age_cut, data = wage_cut), K = 10)$delta[1]
> }, numeric(1))
> best_K <- which.min(cv_step)
> cat("CV-selected number of cut-points:", best_K, "\n")
> #> CV-selected number of cut-points: 7
>
> fit_step <- lm(wage ~ cut(age, best_K + 1), data = Wage)
> step_df <- cbind(
>   age_grid,
>   predict(fit_step, age_grid, interval = "confidence")
> )
> ```
>
> [Figure 14.3](#fig-wage-step-cv) shows the chosen fit.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(Wage, aes(age, wage)) +
> >   geom_point(alpha = 0.15) +
> >   geom_ribbon(
> >     data = step_df, aes(y = fit, ymin = lwr, ymax = upr),
> >     fill = "tomato", alpha = 0.4
> >   ) +
> >   geom_line(data = step_df, aes(y = fit), colour = "tomato", linewidth = 1) +
> >   labs(x = "Age (years)", y = "Wage (thousands of dollars)")
> > ```
> >
> > [![Scatterplot of wage against age from 18 to 80 years, with the step-function fit. The fitted wage rises from about 75 thousand dollars before age 25 to about 120 thousand dollars between ages 35 and 64, then falls to about 90 thousand dollars after age 72. The confidence band is narrow up to age 64 and much wider in the last two steps.](generalized-additive-models_files/figure-revealjs/wage-step-cv-plot-1.png)](generalized-additive-models_files/figure-revealjs/wage-step-cv-plot-1.png "Figure 14.3: Step-function fit of wage on age, with the number of cut-points chosen by cross-validation and a 95% confidence band.")
> >
> > Figure 14.3: Step-function fit of wage on age, with the number of cut-points chosen by [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) and a 95% [confidence](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) band.
>
> ## Python
>
> The [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) are $K + 1$ [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) of equal width over the [range of](https://morrison-lab.github.io/pds/random-variables.html#def-range) `age`, which is what [`cut()`](https://rdrr.io/r/base/cut.html) makes in R and what `pd.cut()` makes in Python, so both tabs try the same cut-points. Equal-width bins follow the step-function lab in James et al. [\[1, p. 316\]](#ref-james2021islr2e). [Quantile](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) bins (`pd.qcut()`) or cut-points chosen by hand would also work. Neither is needed here, because [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) chooses only how many bins to use, from $K = 1$ to $9$ cut-points.
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> # Step function: K cut-points make K + 1 intervals
> def step_cv(K):
>     cut = pd.cut(Wage["age"], K + 1)
>     dummies = pd.get_dummies(cut, drop_first=True).astype(float).values
>     return -cross_val_score(LinearRegression(), dummies, y, cv=folds,
>                             scoring="neg_mean_squared_error").mean()
> step_errs = [step_cv(K) for K in range(1, 10)]
> best_K = int(np.argmin(step_errs)) + 1
> print(f"CV-selected number of cut-points: {best_K}")
>
> cut, bins = pd.cut(Wage["age"], best_K + 1, retbins=True)
> fit_step = LinearRegression().fit(
>     pd.get_dummies(cut, drop_first=True).astype(float).values, y)
> grid_cut = pd.cut(age_grid, bins, include_lowest=True)
> step_pred = fit_step.predict(
>     pd.get_dummies(grid_cut, drop_first=True).astype(float).values)
> plt.scatter(Wage["age"], Wage["wage"], alpha=0.15, s=6)
> plt.plot(age_grid, step_pred, color="tomato", linewidth=2)
> plt.xlabel("Age"); plt.ylabel("Wage"); plt.show()
> ```

### 14.2.2 Backfitting algorithm (ESL §9.1.1 / ISLRv2 Applied 11)

> **NOTE:**
>
> **Exercise 14.12** The **backfitting algorithm** [\[18, Sec. 9.1.1\]](#ref-hastie2009esl2e) fits an additive model by iteratively smoothing partial residuals:
>
> $$Y= \alpha+ \sum_{j=1}^{p} f_j(X_j) + \varepsilon \tag{14.13}$$
>
> Consider $p=2$ [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) with linear component smoothers $\hat{f_j}(X_j) = \hat{\beta}_j X_j$. The backfitting algorithm starts from $\hat{\alpha} = {\bar{y}}$ and $\hat{f_1} = \hat{f_2} = 0$.
>
> It then repeats two updates until convergence, in Gauss–Seidel order. Each update re-centers the new $\hat{f_j}$ immediately, so the centered $\hat{f_1}$ is used when computing $r_2$.
>
> The first update computes the partial residuals $r_1$ and regresses them on $x_1$:
>
> $$\begin{aligned}
> r_1 &\gets y- \hat{\alpha} - \hat{f_2}(x_2), \\
> \hat{f_1} &\gets \text{linear fit of } r_1 \text{ on } x_1, \\
> \hat{f_1} &\gets \hat{f_1} - \overline{\hat{f_1}}.
> \end{aligned}
> \tag{14.14}$$
>
> The second update computes the partial residuals $r_2$ and regresses them on $x_2$:
>
> $$\begin{aligned}
> r_2 &\gets y- \hat{\alpha} - \hat{f_1}(x_1), \\
> \hat{f_2} &\gets \text{linear fit of } r_2 \text{ on } x_2, \\
> \hat{f_2} &\gets \hat{f_2} - \overline{\hat{f_2}}.
> \end{aligned}
> \tag{14.15}$$
>
> Implement this algorithm on simulated data with known true coefficients.

> **NOTE:**
>
> *Solution 14.12*.
>
> ## R
>
> Show R code
>
> ``` downlit
> set.seed(1)
> n <- 100
> x1 <- rnorm(n)
> x2 <- rnorm(n)
> y <- 2 + 3 * x1 - 1.5 * x2 + rnorm(n, sd = 0.5)
> alpha_hat <- mean(y)
> f1 <- f2 <- rep(0, n)
> for (iter in seq_len(500)) {
>   r1 <- y - alpha_hat - f2
>   b1 <- coef(lm(r1 ~ x1))[2]
>   f1 <- b1 * x1
>   f1 <- f1 - mean(f1)
>   r2 <- y - alpha_hat - f1
>   b2 <- coef(lm(r2 ~ x2))[2]
>   f2 <- b2 * x2
>   f2 <- f2 - mean(f2)
> }
> cat(sprintf("Backfitting: b1=%.4f, b2=%.4f\n", b1, b2))
> #> Backfitting: b1=3.0106, b2=-1.5267
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> import numpy as np
> rng = np.random.default_rng(1)
> n = 100; x1 = rng.standard_normal(n); x2 = rng.standard_normal(n)
> y = 2 + 3*x1 - 1.5*x2 + rng.normal(0, 0.5, n)
> alpha_hat = y.mean(); f1 = np.zeros(n); f2 = np.zeros(n)
> for _ in range(500):
>     r1 = y - alpha_hat - f2
>     b1 = float(np.cov(x1, r1)[0, 1] / np.var(x1, ddof=1))
>     f1 = b1*x1 - (b1*x1).mean()
>     r2 = y - alpha_hat - f1
>     b2 = float(np.cov(x2, r2)[0, 1] / np.var(x2, ddof=1))
>     f2 = b2*x2 - (b2*x2).mean()
> print(f"Backfitting: b1={b1:.4f}, b2={b2:.4f}")
> ```
>
> The data were simulated with true coefficients $3$ and $-1.5$, and the backfitting [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) land close to them.

> **NOTE:**
>
> **Exercise 14.13** Use the simulated data and the backfitting [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from [Exercise 14.12](#exr-backfitting).
>
> Verify that the backfitting coefficients match the coefficients from `lm(y ~ x1 + x2)`.

> **NOTE:**
>
> *Solution 14.13*. The code reuses the data and the fitted objects from [Solution 14.12](#sol-backfitting), so the two solutions must stay on one page.
>
> ## R
>
> Show R code
>
> ``` downlit
> lm_fit <- lm(y ~ x1 + x2)
> cat(sprintf("Backfitting: b1=%.4f, b2=%.4f\n", b1, b2))
> #> Backfitting: b1=3.0106, b2=-1.5267
> cat(sprintf("lm():        b1=%.4f, b2=%.4f\n",
>             coef(lm_fit)[2], coef(lm_fit)[3]))
> #> lm():        b1=3.0106, b2=-1.5267
> ```
>
> ## Python
>
> Show R code
>
> ``` python
> # Not run: the rme render has no Python environment.
> X_ols = np.column_stack([np.ones(n), x1, x2])
> b_ols = np.linalg.lstsq(X_ols, y, rcond=None)[0]
> print(f"Backfitting: b1={b1:.4f}, b2={b2:.4f}")
> print(f"OLS:         b1={b_ols[1]:.4f}, b2={b_ols[2]:.4f}")
> ```
>
> The coefficients agree, confirming backfitting converges to OLS when all component smoothers are linear [\[18, Sec. 9.1.1\]](#ref-hastie2009esl2e).

Back to top

## References

\[1\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[2\]

S. N. Wood, *Generalized additive models: An introduction with r*, 2nd ed. Chapman; Hall/CRC, 2017.

\[3\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[4\]

D. Aune *et al.*, “BMI and all cause mortality: Systematic review and non-linear dose-response meta-analysis of 230 cohort studies with 3.74 million deaths among 30.3 million participants,” *BMJ*, vol. 353, p. i2156, 2016, doi: [10.1136/bmj.i2156](https://doi.org/10.1136/bmj.i2156).

\[5\]

A. Gasparrini *et al.*, “Mortality risk attributable to high and low ambient temperature: A multicountry observational study,” *The Lancet*, vol. 386, no. 9991, pp. 369–375, 2015, doi: [10.1016/S0140-6736(14)62114-0](https://doi.org/10.1016/S0140-6736(14)62114-0).

\[6\]

S. N. Wood, *mgcv: Mixed GAM computation vehicle with automatic smoothness estimation*. 2026. Available: <https://CRAN.R-project.org/package=mgcv>

\[7\]

Wikipedia contributors, “Polynomial regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Polynomial_regression>

\[8\]

Wikipedia contributors, “Runge’s phenomenon — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Runge%27s_phenomenon>

\[9\]

Wiktionary contributors, “Cutpoint — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/cutpoint>

\[10\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[11\]

P. Royston, D. G. Altman, and W. Sauerbrei, “Dichotomizing continuous predictors in multiple regression: A bad idea,” *Statistics in Medicine*, vol. 25, no. 1, pp. 127–141, 2006, doi: [10.1002/sim.2331](https://doi.org/10.1002/sim.2331).

\[12\]

Wiktionary contributors, “Knot — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/knot>

\[13\]

Wikipedia contributors, “Spline (mathematics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Spline_(mathematics)>

\[14\]

Wikipedia contributors, “B-spline — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/B-spline>

\[15\]

Wikipedia contributors, “Natural cubic spline — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Natural_cubic_spline>

\[16\]

Wikipedia contributors, “Smoothing spline — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Smoothing_spline>

\[17\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[18\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[19\]

Wikipedia contributors, “Degrees of freedom (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Degrees_of_freedom_(statistics)>

\[20\]

Wikipedia contributors, “Local regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Local_regression>

\[21\]

Wikipedia contributors, “Generalized additive model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Generalized_additive_model>

\[22\]

R. A. Rigby and D. M. Stasinopoulos, “Generalized additive models for location, scale and shape,” *Journal of the Royal Statistical Society Series C: Applied Statistics*, vol. 54, no. 3, pp. 507–554, 2005, doi: [10.1111/j.1467-9876.2005.00510.x](https://doi.org/10.1111/j.1467-9876.2005.00510.x).

\[23\]

J. Merder *et al.*, “Distributional regression using generalized additive models for location, scale and shape,” *Nature Reviews Methods Primers*, vol. 6, no. 1, 2026, doi: [10.1038/s43586-026-00498-z](https://doi.org/10.1038/s43586-026-00498-z).

\[24\]

S. N. Wood, “On p-values for smooth components of an extended generalized additive model,” *Biometrika*, vol. 100, no. 1, pp. 221–228, 2013, doi: [10.1093/biomet/ass048](https://doi.org/10.1093/biomet/ass048).

\[25\]

Wiktionary contributors, “Deviance — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/deviance>

\[26\]

Wiktionary contributors, “Explained — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/explained>

\[27\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[28\]

G. James, D. Witten, T. Hastie, R. Tibshirani, and J. Taylor, *An introduction to statistical learning: With applications in Python*. New York: Springer, 2023. Available: <https://www.statlearning.com>
