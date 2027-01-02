# Diagnostics for Linear Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 6:44:37 (UTC)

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

Show R code

``` downlit
include_reference_lines <- FALSE
```

This chapter checks the assumptions of a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md).

> **NOTE:**
>
> From the [Linear (Gaussian) Models](../chapters/Linear-models-overview.llms.md) chapter:
>
> - the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#sec-understand-LMs) and how to [fit it](../chapters/Linear-models-overview.llms.md#sec-est-LMs)

> **TIP:**
>
> Diagnostics for [linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) are adapted from Dobson and Barnett [\[1, pp. 101–103\]](#ref-dobson4e) and Dunn and Smyth [\[2, Ch. 3\]](#ref-dunn2018generalized).

# 1 Assumptions and direct visualization

## 1.1 Assumptions in linear regression models

A [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) makes four assumptions. Each one is a colored part of the model equations:

$$\begin{aligned}
Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i &\sim_{{{\color{red}{\perp\!\!\!\perp}}}} {{\color{teal}{\operatorname{N}}}}\mathopen{}\left({{\color{orange}{\mu_i}}}, {{\color{green}{\sigma^2}}}\right)\mathclose{}
\\
{{\color{orange}{\mu_i}}} &{{\color{orange}{= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}
\end{aligned}
\tag{1.1}$$

1.  Normality: given its [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$, each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_i$ has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

2.  Correct functional form of the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) (the [linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)): the mean is the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor),

    $${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
    \tag{1.2}$$

3.  [Homoskedasticity](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked): the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) $\sigma^2$ is the same for every covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

4.  [Independence](https://morrison-lab.github.io/pds/independence.html#def-indpt): given the covariate patterns $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_1 = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_{n} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}$, the outcomes $Y_1, \ldots, Y_{n}$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

## 1.2 Direct visualization

### 1.2.1 Fitted model for `birthweight` data

The most direct way to examine the fit of a model is to compare it to the raw observed data.

[Figure 1.1](#fig-bw-interaction2) draws the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) lines from the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model over the observed birthweights. For each sex, the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) scatter on both sides of the line.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw <-
>   bw |>
>   mutate(
>     predlm2 = predict(bw_lm2)
>   ) |>
>   arrange(sex, age)
>
> plot1_interact <-
>   plot1 %+% bw +
>   geom_line(aes(y = predlm2))
>
> bw_bands <- bw_lm2 |>
>   predict(
>     newdata = bw,
>     interval = "confidence"
>   ) |>
>   tibble::as_tibble() |>
>   dplyr::bind_cols(bw)
> bw_band_aes <- aes(
>   ymin = lwr,
>   ymax = upr,
>   fill = sex
> )
> plot1_interact +
>   geom_ribbon(
>     mapping = bw_band_aes,
>     data = bw_bands,
>     alpha = 0.2,
>     colour = NA
>   )
> ```
>
> [![Scatter plot of birthweight against gestational age, with one rising line and a shaded band for each sex. The line for boys lies above the line for girls, and the gap between them narrows as age increases. Each band is narrowest near the middle of the ages and widest at the youngest and oldest ages, and the two bands overlap.](linear-model-diagnostics_files/figure-revealjs/bw-interaction2-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-interaction2-plot-1.png "Figure 1.1: Birthweights and fitted lines by sex, from the interaction model, with pointwise 95% confidence bands. At each age, a band is the confidence interval for the mean birthweight at that age alone.")
>
> Figure 1.1: Birthweights and [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by sex, from the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model, with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). At each age, a band is the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the mean birthweight at that age alone.

It’s not easy to assess these assumptions from this model. If there are multiple [continuous covariates](https://morrison-lab.github.io/sds/data.html#def-continuous-var), it becomes even harder to visualize the raw data.

------------------------------------------------------------------------

### 1.2.2 Fitted model for `hers` data

Consider the `hers` data from Vittinghoff et al. [\[3\]](#ref-vittinghoff2e).

The “heart and estrogen/progestin study” (HERS) was a clinical trial of hormone therapy for prevention of recurrent heart attacks and death among 2,763 post-menopausal women with existing coronary heart disease (CHD) [\[4\]](#ref-HulleyStephen1998RToE).

The trial was conducted at 20 US clinical centers. Participants were randomized to receive either conjugated equine estrogens (0.625 mg/day) plus medroxyprogesterone acetate (2.5 mg/day) or a matching placebo [\[4\]](#ref-HulleyStephen1998RToE). Women were followed for a sample mean of 4.1 years [\[4\]](#ref-HulleyStephen1998RToE).

The primary outcome was nonfatal myocardial infarction or CHD death [\[4\]](#ref-HulleyStephen1998RToE).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers <- rmb::hers |> haven::zap_labels()
> hers
> ```
>
> Table 1.1: `hers` data

------------------------------------------------------------------------

We fit two models, one with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and one without. Leaving out the intercept term forces every [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line through 0 at age 0, which makes no sense for LDL cholesterol. We fit that model on purpose, to see what a wrong model looks like in the diagnostic plots.

Show R code

``` downlit
hers_lm_with_int <- lm(
  na.action = na.exclude,
  LDL ~ smoking * age, data = hers
)


library(equatiomatic)
equatiomatic::extract_eq(hers_lm_with_int)
```

$$\operatorname{LDL} = \alpha + \beta_{1}(\operatorname{smoking}) + \beta_{2}(\operatorname{age}) + \beta_{3}(\operatorname{smoking} \times \operatorname{age}) + \epsilon$$

Show R code

``` downlit
hers_lm_no_int <- lm(
  na.action = na.exclude,
  LDL ~ age + smoking:age - 1, data = hers
)

library(equatiomatic)
equatiomatic::extract_eq(hers_lm_no_int)
```

$$\operatorname{LDL} = \beta_{1}(\operatorname{age}) + \beta_{2}(\operatorname{age} \times \operatorname{age}_{\operatorname{smoking}}) + \epsilon$$

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(gtsummary)
> hers_lm_with_int |> 
>   tbl_regression(intercept = TRUE)
> ```
>
> | **Characteristic**                     | **Beta** | **95% CI**  | **p-value** |
> |:---------------------------------------|:---------|:------------|:------------|
> | (Intercept)                            | 154      | 138, 170    | \<0.001     |
> | current smoker                         | 54       | 15, 94      | 0.007       |
> | age in years                           | -0.14    | -0.38, 0.09 | 0.2         |
> | current smoker \* age in years         | -0.79    | -1.4, -0.17 | 0.012       |
> | Abbreviation: CI = Confidence Interval |          |             |             |
>
> \(a\) With intercept
>
> Show R code
>
> ``` downlit
> hers_lm_no_int |> 
>   tbl_regression(intercept = TRUE)
> ```
>
> | **Characteristic**                     | **Beta** | **95% CI** | **p-value** |
> |:---------------------------------------|:---------|:-----------|:------------|
> | age in years                           | 2.1      | 2.1, 2.2   | \<0.001     |
> | age in years \* current smoker         | 0.19     | 0.12, 0.26 | \<0.001     |
> | Abbreviation: CI = Confidence Interval |          |            |             |
>
> \(b\) No intercept
>
> Table 1.2: `hers` data models with and without intercepts

------------------------------------------------------------------------

[Figure 1.2](#fig-hers-maybe-int) draws the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) lines from each model over the observed LDL values, with nonsmokers (0) and current smokers (1) in separate panels. Without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) ([Figure 1.2 (a)](#fig-hers-no-int)), both lines [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) upward with age, because each line has to pass through zero at age zero. With an intercept term ([Figure 1.2 (b)](#fig-hers-with-intercept)), the line is nearly flat for nonsmokers and slopes slightly downward for smokers.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(sjPlot)
>
> hers_plot1 <- hers_lm_no_int |>
>   sjPlot::plot_model(
>     type = "pred",
>     terms = c("age", "smoking"),
>     show.data = TRUE
>   ) +
>   facet_wrap(~group_col, ncol = 1) +
>   expand_limits(y = 0) +
>   theme(legend.position = "bottom")
>
> hers_plot1
> ```
>
> [![LDL cholesterol against age, in one panel for nonsmokers and one for smokers, with the fitted lines of the model without an intercept. Both lines rise with age, from about 100 mg/dL at age 45 to about 170 for nonsmokers and 185 for smokers at age 80. The clouds of points do not rise with age.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-8-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-8-1.png "Figure 1.2 (a): No intercept")
>
> \(a\) No intercept
>
> Show R code
>
> ``` downlit
> library(sjPlot)
>
> hers_plot2 <- hers_lm_with_int |>
>   sjPlot::plot_model(
>     type = "pred",
>     terms = c("age", "smoking"),
>     show.data = TRUE
>   ) +
>   facet_wrap(~group_col, ncol = 1) +
>   expand_limits(y = 0) +
>   theme(legend.position = "bottom")
>
> hers_plot2
> ```
>
> [![LDL cholesterol against age, in one panel for nonsmokers and one for smokers, with the fitted lines of the model with an intercept. The line for nonsmokers is almost level near 145 mg/dL. The line for smokers falls from about 167 mg/dL at age 45 to about 134 at age 80. Each line runs through the middle of its cloud of points.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-9-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-9-1.png "Figure 1.2 (b): With intercept")
>
> \(b\) With intercept
>
> Figure 1.2: `hers` data models with and without intercepts

# 2 Checking the residuals

## 2.1 Residuals

Maybe we can transform the data and model in some way to make it easier to inspect.

> **NOTE:**
>
> **Definition 2.1 (Deviation of an observation from its subpopulation mean)** Let $y_{i}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_i$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, whose [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$. The **deviation of an observation from its subpopulation mean** is the [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{}$ of its observed value from the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) that the model gives for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$:
>
> $$\mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{} \stackrel{\text{def}}{=}y_{i}- {{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Deviation of one boy’s birthweight)**
>
> The true mean of a group of babies is unknown in practice, so suppose that boys born at 38 weeks weigh 2860 g on average. One of the 3 boys born at 38 weeks in the birthweight [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) weighed 2795 g. His [deviation](#def-deviation-subpop-mean) is $2795 - 2860 = -65$ g: he weighed 65 g less than the supposed mean.

> **NOTE:**
>
> *Remark 2.1* (Other names for the deviation). Many sources call the [deviation from the subpopulation mean](#def-deviation-subpop-mean) $\mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{}$ the “[error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean)” or the “[noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise)”.

> **NOTE:**
>
> *Remark 2.2* (The deviation is minus the estimation error of the mean). Before we observe $y_{i}$, we can use the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}$ as an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of it. An [estimation error](https://morrison-lab.github.io/sds/estimation.html#def-estimation-error) is an estimate minus its [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand), so the [deviation](#def-deviation-subpop-mean) is the *negative* of this estimate’s estimation error:
>
> $$\mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{} = -{\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}} - y_{i}\right)\mathclose{}}
> \tag{2.2}$$

> **NOTE:**
>
> *Remark 2.3* (The deviation is the estimation error of a single observation). Let $\mu_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}$. We can use the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $y_{i}$ as a nonparametric [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\mu_i$, although an imprecise one, because it uses only one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). The [deviation](#def-deviation-subpop-mean) is the [estimation error](https://morrison-lab.github.io/sds/estimation.html#def-estimation-error) of this estimate:
>
> $$\begin{aligned}
> {\mathbb{e}\mathopen{}\left(y_{i}\right)\mathclose{}} &= y_{i}- \mu_i
> \\
> &= \mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{}
> \end{aligned}
> \tag{2.3}$$

> **NOTE:**
>
> *Remark 2.4* (An observed outcome is its mean plus its deviation). Adding the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) to both sides of [Equation 2.1](#eq-def-deviation-subpop-mean) writes the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $y_{i}$ as the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of its mean and its [deviation](#def-deviation-subpop-mean):
>
> $$y_{i}= {{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}} + \mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{}
> \tag{2.4}$$

> **NOTE:**
>
> **Definition 2.2 (Signal)** In a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, the **signal** is the part of the outcome that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) determine, as opposed to its [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) [\[5\]](#ref-wiktionary_signal). When the model describes the mean of the outcome, the signal is the [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function):
>
> $${\mu\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> \tag{2.5}$$
>
> In a model with no covariates, the signal is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$.

> **NOTE:**
>
> **Example 2.2 (Signal in a model for birthweight)**
>
> Suppose that the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) birthweight of boys born at $x$ weeks is, in grams:
>
> $${\mu\mathopen{}\left(x\right)\mathclose{}} = 120 x- 1700
> \tag{2.6}$$
>
> The [signal](#def-signal) is the [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) in [Equation 2.6](#eq-exm-signal-boys). At 38 weeks it is $120 \cdot 38 - 1700$, which is 2860 g for every boy. Each boy’s [deviation](#def-deviation-subpop-mean) from 2860 g is not part of the signal.

> **NOTE:**
>
> **Theorem 2.1 (An outcome is Gaussian exactly when its deviation is Gaussian)** Let $\mu$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$ of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, and let $\sigma^2$ be a positive number. Given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, the outcome is [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean $\mu$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) its [deviation](#def-deviation-subpop-mean) $\mathbb{d}\mathopen{}\left(Y\right)\mathclose{} = Y- \mu$ is Gaussian with mean 0 and variance $\sigma^2$:
>
> $$\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\sim {\operatorname{N}\mathopen{}\left(\mu, \sigma^2\right)\mathclose{}}\right)\mathclose{}
> \iff
> \mathopen{}\left(\mathbb{d}\mathopen{}\left(Y\right)\mathclose{} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\sim {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}\right)\mathclose{}
> \tag{2.7}$$

> **NOTE:**
>
> *Proof*. Given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ is a constant. [Adding a constant to a Gaussian random variable](https://morrison-lab.github.io/pds/cumulative-distributions.html#thm-normal-affine) gives another [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) variable. The constant is added to the mean, and the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) stays the same.
>
> - **If the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is Gaussian:** the [deviation](#def-deviation-subpop-mean) adds $-\mu$ to $Y$, so it is Gaussian. Its mean is $\mu- \mu$, which is 0, and its variance is $\sigma^2$.
> - **If the deviation is Gaussian:** the outcome $Y= \mu+ \mathbb{d}\mathopen{}\left(Y\right)\mathclose{}$ adds $\mu$ to the deviation, so it is Gaussian. Its mean is $0 + \mu$, which is $\mu$, and its variance is $\sigma^2$.

> **NOTE:**
>
> **Example 2.3 (Deviations of boys born at 38 weeks)**
>
> Suppose that the birthweights of boys born at 38 weeks have a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean 2860 g and [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 180 g. Then their [deviations](#def-deviation-subpop-mean) have a Gaussian distribution with mean 0 g and standard deviation 180 g.
>
> Show R code
>
> ``` downlit
> # `boy_mean` and `boy_weight` are defined in _exm-deviation-boy.qmd,
> # which has to be included first.
> pnorm(boy_weight, mean = boy_mean, sd = 180)
> #> [1] 0.359008
> pnorm(boy_weight - boy_mean, mean = 0, sd = 180)
> #> [1] 0.359008
> ```
>
> Both lines give the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of weighing less than the boy in [Example 2.1](#exm-deviation-boy), 0.36.

> **NOTE:**
>
> **Definition 2.3 (Residuals)**
>
> The **residual** $\hat{\varepsilon}_i$ of an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is its [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $y_{i}$ of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$ [\[6\]](#ref-wiktionary_residual):
>
> $$\hat{\varepsilon}_i \stackrel{\text{def}}{=}y_{i}- \hat{y}_i \tag{2.8}$$
>
> The fitted value $\hat{y}_i$ is often a [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) $\bar{y}$ or an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}$, but not always. For a single observation, the index is often dropped: $\hat{\varepsilon}= y- \hat{y}$.

> **NOTE:**
>
> **Example 2.4 (Residuals in `birthweight` data)** In [Figure 2.1](#fig-bw-resids1), each dotted segment connects an observed birthweight to its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the line. The signed length of the segment is the [residual](#def-resid-fitted): positive for [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) above the line and negative for observations below it.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot1_interact +
> >   facet_wrap(~sex) +
> >   geom_segment(
> >     aes(
> >       x = age,
> >       y = predlm2,
> >       xend = age,
> >       yend = weight,
> >       col = sex,
> >       group = id
> >     ),
> >     linetype = "dotted"
> >   )
> > ```
> >
> > [![Birthweight against gestational age in two panels, one for each sex, with a rising fitted line in each. A dotted vertical segment joins each point to the line, and points lie on both sides of it.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-10-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-10-1.png "Figure 2.1: Fitted values and residuals for interaction model for birthweight data")
> >
> > Figure 2.1: [Fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) and [residuals](#def-resid-fitted) for [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for `birthweight` data

> **NOTE:**
>
> **Theorem 2.2 (Residuals are orthogonal to the covariates)** Suppose that a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) has a [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ and [least squares estimates](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ of its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}} \stackrel{\text{def}}{=}\mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the vector of the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}$ be the vector of the [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$. Then the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$ with every [column of the design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) is zero:
>
> $$\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}}_{n\times 1} = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> \tag{2.9}$$

> **NOTE:**
>
> *Proof*. The [least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [normal equations](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#def-normal-equations), ${\mathbf{X}}^{\top}\mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathbf{X}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$. Then:
>
> $$\begin{aligned}
> \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}}_{n\times 1}
> &= {\mathbf{X}}^{\top}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}
> && \text{(definition of the residuals)}
> \\
> &= {\mathbf{X}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- {\mathbf{X}}^{\top}\mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(distribute ${\mathbf{X}}^{\top}$)}
> \\
> &= {\mathbf{X}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- {\mathbf{X}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> && \text{(normal equations)}
> \\
> &= \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> && \text{(subtract)}
> \end{aligned}
> \tag{2.10}$$

> **NOTE:**
>
> **Example 2.5 (Residuals and covariates in the `birthweight` model)**
>
> This code computes ${\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$ for the `birthweight` model with an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), `bw_lm2`:
>
> Show R code
>
> ``` downlit
> bw_resid <- resid(bw_lm2)
> bw_design <- model.matrix(bw_lm2)
> crossprod(bw_design, bw_resid)
> #>                    [,1]
> #> (Intercept) 3.41061e-13
> #> sexmale     1.13687e-13
> #> age         1.81899e-11
> #> sexmale:age 6.36646e-12
> ```
>
> All four entries are zero, apart from rounding, as [Theorem 2.2](#thm-ols-resid-orthogonal) says. One [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for male babies, so its entry is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [residuals](#def-resid-fitted) of the male babies.

> **NOTE:**
>
> **Corollary 2.1 (With an intercept term, the residuals sum to zero)** Suppose that a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). According to [Theorem 2.2](#thm-ols-resid-orthogonal), the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of its [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$ is zero:
>
> $$\sum_{i=1}^n\hat{\varepsilon}_i = 0 \tag{2.11}$$

> **NOTE:**
>
> *Proof*. The [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) gives the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) a [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) whose entries are all 1, so one entry of [Equation 2.9](#eq-ols-resid-orthogonal) is:
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^n1 \hat{\varepsilon}_i
> && \text{(dot product with the column of ones)}
> \\
> &= \sum_{i=1}^n\hat{\varepsilon}_i
> && \text{(multiply by 1)}
> \end{aligned}
> \tag{2.12}$$

> **NOTE:**
>
> **Example 2.6 (The residual sum with and without an intercept term)**
>
> The `birthweight` model `bw_lm2` has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and `bw_lm0`, a [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of birth weight on gestational age alone, does not. This code compares their [residual](#def-resid-fitted) [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation):
>
> Show R code
>
> ``` downlit
> bw_lm0 <- lm(weight ~ 0 + age, data = bw)
> bw_resid0 <- resid(bw_lm0)
> sum_with <- sum(bw_resid)
> sum_without <- sum(bw_resid0)
> sum_by_age <- sum(bw$age * bw_resid0)
> tibble::tibble(
>   with_intercept = sum_with,
>   without_intercept = sum_without,
>   age_weighted = sum_by_age
> )
> ```
>
> - **With an intercept term:** the sum is zero, apart from rounding, as [Corollary 2.1](#cor-ols-resid-sum-zero) says.
> - **Without an intercept term:** the sum is not zero. The only [column of the design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) holds the ages, so [Theorem 2.2](#thm-ols-resid-orthogonal) says only that the age-weighted sum of the residuals is zero.

> **NOTE:**
>
> **Corollary 2.2 (Residuals are orthogonal to the fitted values)** Suppose that a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). According to [Theorem 2.2](#thm-ols-resid-orthogonal), the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of its [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$, each times its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$, is zero:
>
> $$\sum_{i=1}^n\hat{y}_i \hat{\varepsilon}_i = 0 \tag{2.13}$$

> **NOTE:**
>
> *Proof*. The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of the [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$ in [Theorem 2.2](#thm-ols-resid-orthogonal):
>
> $$\begin{aligned}
> \sum_{i=1}^n\hat{y}_i \hat{\varepsilon}_i
> &= {\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}
> && \text{(definition of the dot product)}
> \\
> &= {\mathopen{}\left(\mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}
> && \text{(definition of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}$)}
> \\
> &= {\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^{\top} {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}
> && \text{(transpose of a product)}
> \\
> &= {\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^{\top} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> && \text{(residuals are orthogonal to the covariates)}
> \\
> &= 0
> && \text{(multiply)}
> \end{aligned}
> \tag{2.14}$$

> **NOTE:**
>
> **Example 2.7 (Residuals and fitted values in the `birthweight` model)**
>
> This code multiplies each [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of `bw_lm2` by its [residual](#def-resid-fitted) and adds up the products:
>
> Show R code
>
> ``` downlit
> bw_fitted2 <- fitted(bw_lm2)
> sum(bw_fitted2 * bw_resid)
> #> [1] -5.09317e-10
> ```
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is zero, apart from rounding, as [Corollary 2.2](#cor-ols-resid-fitted-orthogonal) says.

## 2.2 Residuals of fitted values vs subpopulation-mean deviations

> **NOTE:**
>
> *Remark 2.5* (A residual estimates a deviation). The [deviation](#def-deviation-subpop-mean) $\mathbb{d}\mathopen{}\left(y_{i}\right)\mathclose{}$ depends on the unknown [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}$. Replacing that mean with the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$ gives a plug-in [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the deviation, which is the [residual](#def-resid-fitted) $\hat{\varepsilon}_i$:
>
> $$\begin{aligned}
> \hat{\mathbb{d}}\mathopen{}\left(y_{i}\right)\mathclose{} &= y_{i}- \hat{y}_i
> \\
> &= \hat{\varepsilon}_i
> \end{aligned}
> \tag{2.15}$$

> **NOTE:**
>
> *Remark 2.6* (Other sources use “error” for a deviation). Sources do not all use the same words for the quantities in this section. These notes use the following terms:
>
> - A **[deviation](#def-deviation-subpop-mean)** is an [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) minus its [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), usually the mean given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). Other sources often call it an **[error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean)** [\[7\]](#ref-wikipedia_errors_and_residuals), although no [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is involved.
> - An **[estimation error](https://morrison-lab.github.io/sds/estimation.html#def-estimation-error)** is an estimate minus its [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand).
> - A **[residual](#def-resid-fitted)** is an observed value minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value).

------------------------------------------------------------------------

## 2.3 General characteristics of residuals

The [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of an [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) come from [multiplying](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-matrix-mult) the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) by $\mathbf{H}= \mathbf{X}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathbf{X}}^{\top}$, the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix) of its [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$:

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}} = \mathbf{H}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \tag{2.16}$$

> **NOTE:**
>
> **Example 2.8 (Hat matrix of the birthweight model)** For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix) has 24 [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) and 24 [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column).
>
> Show R code
>
> ``` downlit
> hat_x <- model.matrix(bw_lm2)
> hat_bw <- hat_x %*% solve(crossprod(hat_x)) %*% t(hat_x)
> hat_fit_1 <- sum(hat_bw[1, ] * bw$weight)
> ```
>
> Here the babies are sorted by sex (girls first) and then by gestational age. The first baby in this order is the girl born at 36 weeks who weighed 2729 g. Her [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) is a weighted [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of all the birthweights, with the first [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) $\mathbf{H}$ as the [weights](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weight):
>
> $$\hat{y}_1 = \sum_{j=1}^{24} h_{1j} y_j = 2553 \text{ g}
> \tag{2.17}$$
>
> `fitted(bw_lm2)` gives the same value, 2553 g. [Figure 2.2](#fig-hat-matrix-bw) shows the weights. The boys get weight 0, because this model fits a separate line for each sex. Girls born near 36 weeks get the largest weights, and girls born much later get negative weights.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw |>
> >   mutate(hat_weight = hat_bw[1, ]) |>
> >   ggplot(aes(x = age, y = hat_weight, colour = sex, shape = sex)) +
> >   geom_hline(yintercept = 0) +
> >   geom_point(size = 3) +
> >   labs(
> >     x = "Gestational age (weeks)",
> >     y = "Weight in the first fitted value"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Weight of each baby against gestational age. All the boys have weight 0. The weights of the girls fall in a straight line from about 0.29 at 36 weeks to about -0.16 at 42 weeks.](linear-model-diagnostics_files/figure-revealjs/hat-matrix-bw-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/hat-matrix-bw-plot-1.png "Figure 2.2: Weight of each baby in the fitted value of the first baby")
> >
> > Figure 2.2: [Weight](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weight) of each baby in the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the first baby

> **NOTE:**
>
> **Theorem 2.3 (Residuals have mean zero when the linear predictor is correct)** Fit a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), with an $n\times p$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ that has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ have the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}}$ that the model says:
>
> $${{\mathbb{E}\mathopen{}\left[\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{n\times 1} \mid\mathbf{X}\right]\mathclose{}}} = \underbrace{\mathbf{X}}_{n\times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1}
> \tag{2.18}$$
>
> Then every [residual](#def-resid-fitted) has conditional mean zero:
>
> $${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}} \mid\mathbf{X}\right]\mathclose{}}} = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{n\times 1}
> \tag{2.19}$$

> **NOTE:**
>
> *Proof*. Let $\mathbf{H}$ be the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix) of $\mathbf{X}$. According to [Equation 2.16](#eq-hat-matrix-fitted), the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) is $\mathbf{H}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$, so the vector of [residuals](#def-resid-fitted) is:
>
> $$\begin{aligned}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}}_{n\times 1}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}- \mathbf{H}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> && \text{(outcomes minus fitted values)}
> \\ &= \underbrace{{\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}}_{n\times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{n\times 1}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\text{)}
> \end{aligned}
> \tag{2.20}$$
>
> The hat matrix leaves $\mathbf{X}$ unchanged:
>
> $$\begin{aligned}
> \mathbf{H}\mathbf{X}
> &= \mathbf{X}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathbf{X}}^{\top} \mathbf{X}
> && \text{(definition of } \mathbf{H}\text{)}
> \\ &= \mathbf{X}\mathbb{I}_{p}
> && \text{(a matrix inverse times the matrix)}
> \\ &= \mathbf{X}
> && \text{(identity matrix)}
> \end{aligned}
> \tag{2.21}$$
>
> Therefore:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}} \mid\mathbf{X}\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\text{)}
> \\ &= {\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}{{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}}
> && \text{(linearity of expectation)}
> \\ &= {\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(substitute } {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}} \text{)}
> \\ &= {\mathopen{}\left(\mathbf{X} - \mathbf{H}\mathbf{X}\right)\mathclose{}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(distribute } \mathbf{X}\text{)}
> \\ &= {\mathopen{}\left(\mathbf{X} - \mathbf{X}\right)\mathclose{}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(} \mathbf{H}\mathbf{X}= \mathbf{X}\text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> && \text{(subtract)}
> \end{aligned}
> \tag{2.22}$$

> **NOTE:**
>
> **Example 2.9 (Mean of the residuals by simulation)** We treat the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and $\hat{\sigma}$ of the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) as the true values, simulate 10,000 new sets of birthweights with the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), and compute the [residuals](#def-resid-fitted) each time:
>
> Show R code
>
> ``` downlit
> set.seed(1)
> sim_sd <- sigma(bw_lm2)
> sim_x <- model.matrix(bw_lm2)
> sim_mean <- fitted(bw_lm2)
> sim_n <- nrow(bw)
> sim_resid <- replicate(10000, {
>   sim_y <- rnorm(sim_n, mean = sim_mean, sd = sim_sd)
>   lm.fit(sim_x, sim_y)$residuals
> })
> sim_resid_mean <- rowMeans(sim_resid)
> resid_mean_range <- sim_resid_mean |>
>   range() |>
>   round(1)
> resid_mean_range
> #> [1] -3.0  4.6
> ```
>
> The babies are sorted by sex (girls first) and then by gestational age, so the first baby is the girl born at 36 weeks who weighed 2729 g. For her, the simulated [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is -1.5 g, close to the 0 g that [Equation 2.19](#eq-mean-resid-unbiased) gives. The 24 simulated [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) are all between -3 g and 4.6 g.
>
> [Figure 2.3](#fig-resid-mean-sim) shows that single residuals are often far from 0, while each baby’s mean is close to 0.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > baby <- seq_len(sim_n)
> > baby_shown <- rep(baby, times = 200)
> > sim_resid_shown <- as.vector(sim_resid[, 1:200])
> > sim_resid_points <- tibble::tibble(
> >   baby = baby_shown,
> >   resid = sim_resid_shown
> > )
> > sim_resid_means <- tibble::tibble(baby, resid = sim_resid_mean)
> > ggplot(sim_resid_points, aes(x = baby, y = resid)) +
> >   geom_point(colour = "gray60", size = 0.5) +
> >   geom_hline(yintercept = 0) +
> >   geom_point(data = sim_resid_means, colour = "blue", size = 2) +
> >   labs(
> >     x = "Baby, in sorted order",
> >     y = "Simulated residual (grams)"
> >   )
> > ```
> >
> > [![Simulated residuals of the 24 babies, one column of gray dots per baby. The dots spread to about 500 grams on each side of 0. The mean of each column is a blue dot, and all 24 blue dots lie on the horizontal line at 0.](linear-model-diagnostics_files/figure-revealjs/resid-mean-sim-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/resid-mean-sim-plot-1.png "Figure 2.3: The first 200 simulated residuals of each baby (gray dots), and the mean of all 10,000 (blue dots)")
> >
> > Figure 2.3: The first 200 simulated [residuals](#def-resid-fitted) of each baby (gray dots), and the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of all 10,000 (blue dots)

> **NOTE:**
>
> **Theorem 2.4 (Residuals at high-leverage observations have smaller variances)** Under the assumptions of [Theorem 2.3](#thm-resid-unbiased), suppose also that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) given $\mathbf{X}$ and that they all have the same [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) $\sigma^2$:
>
> $${\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}} = \sigma^2\underbrace{\mathbb{I}_{n}}_{n\times n}
> \tag{2.23}$$
>
> Then the conditional variance of the $i$th [residual](#def-resid-fitted) is $\sigma^2$ times 1 minus the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$:
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\varepsilon}_i \mid\mathbf{X}\right)\mathclose{}}} = \sigma^2\mathopen{}\left(1-h_{ii}\right)\mathclose{}
> \tag{2.24}$$

> **NOTE:**
>
> *Proof*. Let $\mathbf{M} \stackrel{\text{def}}{=}\mathbb{I}_{n} - \mathbf{H}$, so that $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}= \mathbf{M}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$, according to [Equation 2.20](#eq-resid-hat-matrix). The [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix) $\mathbf{H}$ is a [projection matrix onto a column space](https://morrison-lab.github.io/lads/linear-algebra-projections.html#def-column-space-projector), so it is [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix) and [idempotent](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-idempotent-matrix). Therefore $\mathbf{M}$ is symmetric, and it is idempotent too:
>
> $$\begin{aligned}
> \mathbf{M}\mathbf{M}
> &= {\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}{\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}
> && \text{(definition of } \mathbf{M} \text{)}
> \\ &= \mathbb{I}_{n} - \mathbf{H}- \mathbf{H}+ \mathbf{H}\mathbf{H}
> && \text{(multiply out)}
> \\ &= \mathbb{I}_{n} - \mathbf{H}- \mathbf{H}+ \mathbf{H}
> && \text{(} \mathbf{H}\text{ is idempotent)}
> \\ &= \mathbb{I}_{n} - \mathbf{H}
> && \text{(} {-\mathbf{H}} + \mathbf{H}= \mathbf{0}_{n\times n} \text{)}
> \\ &= \mathbf{M}
> && \text{(definition of } \mathbf{M} \text{)}
> \end{aligned}
> \tag{2.25}$$
>
> The [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [residuals](#def-resid-fitted) is therefore:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\mid\mathbf{X}\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(\mathbf{M}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\text{)}
> \\ &= \mathbf{M} {\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}} {\mathbf{M}}^{\top}
> && \text{(linear transformation)}
> \\ &= \mathbf{M} \mathopen{}\left(\sigma^2\mathbb{I}_{n}\right)\mathclose{} {\mathbf{M}}^{\top}
> && \text{(substitute } {\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}} \text{)}
> \\ &= \sigma^2\mathbf{M} {\mathbf{M}}^{\top}
> && \text{(move the scalar } \sigma^2\text{ to the front)}
> \\ &= \sigma^2\mathbf{M} \mathbf{M}
> && \text{(} \mathbf{M} \text{ is symmetric)}
> \\ &= \sigma^2\mathbf{M}
> && \text{(} \mathbf{M} \text{ is idempotent)}
> \\ &= \sigma^2{\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}
> && \text{(definition of } \mathbf{M} \text{)}
> \end{aligned}
> \tag{2.26}$$
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\varepsilon}_i$ is the $i$th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of this matrix. The $i$th diagonal entry of $\mathbb{I}_{n}$ is 1, and the $i$th diagonal entry of $\mathbf{H}$ is $h_{ii}$, which gives [Equation 2.24](#eq-var-resid-leverage).

> **NOTE:**
>
> **Example 2.10 (Standard deviation of the residuals by simulation)** We compute the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of each baby’s 10,000 simulated [residuals](#def-resid-fitted) from [Example 2.9](#exm-resid-mean-sim):
>
> Show R code
>
> ``` downlit
> # sim_resid and sim_sd come from _exm-resid-mean-sim.qmd
> sim_h <- hatvalues(bw_lm2)
> sim_resid_sd <- apply(sim_resid, 1, sd)
> sim_resid_sd |>
>   range() |>
>   round()
> #> [1] 143 174
> ```
>
> The first baby is the girl born at 36 weeks who weighed 2729 g. Her [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) is $h_{11} = 0.29$, so [Equation 2.24](#eq-var-resid-leverage) gives a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $180.6 \times \sqrt{1 - 0.29} = 152$ g, and the simulated one is 151 g. [Figure 2.4](#fig-resid-moments-sim) shows that the simulated standard deviations of all the babies follow [Equation 2.24](#eq-var-resid-leverage): they are smaller than $\hat{\sigma}= 181$ g, and smallest for the babies with the largest leverage.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble::tibble(leverage = sim_h, sd = sim_resid_sd) |>
> >   ggplot(aes(x = leverage, y = sd)) +
> >   stat_function(
> >     fun = function(h) sim_sd * sqrt(1 - h),
> >     colour = "blue"
> >   ) +
> >   geom_hline(yintercept = sim_sd, linetype = "dashed") +
> >   geom_point(size = 2) +
> >   labs(
> >     x = "Leverage",
> >     y = "Standard deviation of the residual (grams)"
> >   )
> > ```
> >
> > [![Standard deviation of the residual against leverage. The 24 points lie close to a falling curve, from about 173 grams at leverage 0.09 to about 143 grams at leverage 0.37. A dashed horizontal line at about 181 grams lies above all of them.](linear-model-diagnostics_files/figure-revealjs/resid-moments-sim-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/resid-moments-sim-plot-1.png "Figure 2.4: Simulated standard deviations of the residuals (dots), the values from Equation 2.24 (blue curve), and \hat{\sigma} (dashed line)")
> >
> > Figure 2.4: Simulated [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the [residuals](#def-resid-fitted) (dots), the values from [Equation 2.24](#eq-var-resid-leverage) (blue curve), and $\hat{\sigma}$ (dashed line)

> **NOTE:**
>
> **Corollary 2.3 (The hat matrix gives the covariance of two residuals)** Under the assumptions of [Theorem 2.4](#thm-resid-variance), the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of the [residuals](#def-resid-fitted) of two different [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ and $j$ is $-\sigma^2$ times their entry $h_{ij}$ in the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix):
>
> $${{\operatorname{Cov}\mathopen{}\left(\hat{\varepsilon}_i, \hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}} = -\sigma^2h_{ij}, \quad i \neq j
> \tag{2.27}$$

> **NOTE:**
>
> *Proof*. The [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of $\hat{\varepsilon}_i$ and $\hat{\varepsilon}_j$ is entry $(i, j)$ of the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) in [Equation 2.26](#eq-cov-resid), which is $\sigma^2{\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}$. Because $i \neq j$, entry $(i, j)$ of $\mathbb{I}_{n}$ is 0, and entry $(i, j)$ of $\mathbf{H}$ is $h_{ij}$. So entry $(i, j)$ of $\mathbb{I}_{n} - \mathbf{H}$ is $-h_{ij}$, and the covariance is $-\sigma^2h_{ij}$.

> **NOTE:**
>
> **Example 2.11 (Covariances of the first baby’s residual)**
>
> In the birthweight [model with interactions](#eq-BW-lm-interact), the first two babies are girls born at 36 weeks, with $h_{12} = 0.292$. With the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2 = 32621$ in place of $\sigma^2$, [Corollary 2.3](#cor-resid-cov) gives a [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of $-32621 \cdot 0.292 = -9525$ g². Every boy has $h_{1j} = 0$, so the first girl’s [residual](#def-resid-fitted) is [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with the residuals of all the boys.

> **NOTE:**
>
> **Corollary 2.4 (The hat matrix gives the correlation of two residuals)** Under the assumptions of [Theorem 2.4](#thm-resid-variance), suppose also that $\sigma^2$ is positive, and that two different [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ and $j$ have [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) less than 1. According to [Corollary 2.3](#cor-resid-cov), the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) ${\operatorname{Cor}\mathopen{}\left(\hat{\varepsilon}_i, \hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}$ of their [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$ and $\hat{\varepsilon}_j$ depends only on the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix):
>
> $${\operatorname{Cor}\mathopen{}\left(\hat{\varepsilon}_i, \hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}
> = \frac{-h_{ij}}{\sqrt{\mathopen{}\left(1 - h_{ii}\right)\mathclose{} \mathopen{}\left(1 - h_{jj}\right)\mathclose{}}}, \quad i \neq j % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.28}$$

> **NOTE:**
>
> *Proof*. Start from the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation):
>
> $$\begin{aligned}
> {\operatorname{Cor}\mathopen{}\left(\hat{\varepsilon}_i, \hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}
> &= \frac{{{\operatorname{Cov}\mathopen{}\left(\hat{\varepsilon}_i, \hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}}}{\sqrt{{{\operatorname{Var}\mathopen{}\left(\hat{\varepsilon}_i \mid\mathbf{X}\right)\mathclose{}}} {{\operatorname{Var}\mathopen{}\left(\hat{\varepsilon}_j \mid\mathbf{X}\right)\mathclose{}}}}}
> \\ &\quad \text{(definition of correlation)}
> \\
> &= \frac{-\sigma^2h_{ij}}{\sqrt{\sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{} \sigma^2\mathopen{}\left(1 - h_{jj}\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute the covariance and the variances)}
> \\
> &= \frac{-\sigma^2h_{ij}}{\sigma^2\sqrt{\mathopen{}\left(1 - h_{ii}\right)\mathclose{} \mathopen{}\left(1 - h_{jj}\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(take $\sigma^2$ out of the square root)}
> \\
> &= \frac{-h_{ij}}{\sqrt{\mathopen{}\left(1 - h_{ii}\right)\mathclose{} \mathopen{}\left(1 - h_{jj}\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(divide top and bottom by } \sigma^2\text{)}
> \end{aligned}
> \tag{2.29}$$

> **NOTE:**
>
> **Example 2.12 (Correlation of two girls’ residuals)**
>
> The two girls in [Example 2.11](#exm-resid-cov-bw) were born at the same gestational age, so they have equal [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage): $h_{11} = 0.292$ and $h_{22} = 0.292$. According to [Corollary 2.4](#cor-resid-corr), the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of their [residuals](#def-resid-fitted) is:
>
> $$\frac{-0.292}{\sqrt{\mathopen{}\left(1 - 0.292\right)\mathclose{} \mathopen{}\left(1 - 0.292\right)\mathclose{}}} \approx -0.41 % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.30}$$

> **NOTE:**
>
> *Remark 2.7* (In a large sample without high-leverage observations, every residual has variance close to $\sigma^2$). The [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) [add up to](https://morrison-lab.github.io/sds/linear-regression-inference.html#lem-trace-hat-matrix) $p$, the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so their [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is $p/n$. When $n$ is much larger than $p$ and no leverage is much larger than this average, every $h_{ii}$ is close to 0, so ${{\operatorname{Var}\mathopen{}\left(\hat{\varepsilon}_i \mid\mathbf{X}\right)\mathclose{}}}$ is close to $\sigma^2$.

> **NOTE:**
>
> **Theorem 2.5 (Residuals are Gaussian in Gaussian linear models)** Fit a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), with a [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ that has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Suppose that the model is correct, and that [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ has [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii}$ less than 1. Then, given $\mathbf{X}$, the [residual](#def-resid-fitted) $\hat{\varepsilon}_i$ is [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean 0 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{}$:
>
> $$\hat{\varepsilon}_i \mid\mathbf{X}\sim \operatorname{N}\mathopen{}\left(0,\; \sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{}\right)\mathclose{}
> \tag{2.31}$$

> **NOTE:**
>
> *Proof*. According to [Equation 2.20](#eq-resid-hat-matrix), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}= {\mathopen{}\left(\mathbb{I}_{n} - \mathbf{H}\right)\mathclose{}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$, so $\hat{\varepsilon}_i$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of $Y_1, \ldots, Y_{n}$. Given $\mathbf{X}$, these [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), so $\hat{\varepsilon}_i$ is Gaussian too. [Theorem 2.3](#thm-resid-unbiased) gives its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), 0, and [Theorem 2.4](#thm-resid-variance) gives its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), $\sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{}$. This variance is positive, because $h_{ii}$ is less than 1.

> **NOTE:**
>
> **Example 2.13 (Distribution of one residual)** In the birthweight [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), sorted by sex (girls first) and then by gestational age, the first baby is the girl born at 36 weeks who weighed 2729 g. [Figure 2.5](#fig-resid-gaussian-sim) compares her 10,000 simulated [residuals](#def-resid-fitted) from [Example 2.9](#exm-resid-mean-sim) with the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) from [Equation 2.31](#eq-resid-dist-exact). The two curves nearly coincide. According to [Equation 2.31](#eq-resid-dist-exact), the first baby’s residual exceeds 200 g in size with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.19, and the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the simulated residuals that do is 0.18.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble::tibble(resid = sim_resid[1, ]) |>
> >   ggplot(aes(x = resid)) +
> >   geom_density(
> >     aes(colour = "Simulated residuals", linetype = "Simulated residuals"),
> >     key_glyph = "path"
> >   ) +
> >   stat_function(
> >     aes(colour = "Gaussian", linetype = "Gaussian"),
> >     fun = dnorm,
> >     args = list(mean = 0, sd = sim_sd * sqrt(1 - sim_h[[1]]))
> >   ) +
> >   labs(
> >     x = "Residual of the first baby (grams)",
> >     y = "Probability density",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two bell-shaped density curves centered at 0 grams, one for the simulated residuals and one for the Gaussian distribution. They nearly coincide, and both are close to 0 beyond 500 grams on each side.](linear-model-diagnostics_files/figure-revealjs/resid-gaussian-sim-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/resid-gaussian-sim-plot-1.png "Figure 2.5: Simulated distribution of the first baby’s residual, and the Gaussian distribution from Equation 2.31")
> >
> > Figure 2.5: Simulated [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the first baby’s [residual](#def-resid-fitted), and the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) from [Equation 2.31](#eq-resid-dist-exact)

> **NOTE:**
>
> *Remark 2.8* (An approximate distribution for the residuals). When the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii}$ is close to 0 and the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$ is close to $\sigma^2$, [Equation 2.31](#eq-resid-dist-exact) gives an approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that we can compute from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> $$\hat{\varepsilon}_i \ \dot{\sim} \ \operatorname{N}\mathopen{}\left(0, \hat{\sigma}^2\right)\mathclose{}
> \tag{2.32}$$

------------------------------------------------------------------------

## 2.4 Computing residuals in R

R provides a function for [residuals](#def-resid-fitted):

Show R code

``` downlit
resid(bw_lm2)
#>         1         2         3         4         5         6         7         8 
#>  176.2667 -140.7333 -144.1333  -59.5333  177.4667 -126.9333  -68.9333  242.6667 
#>         9        10        11        12        13        14        15        16 
#> -139.3333   51.6667  156.6667 -125.1333  274.2759 -137.7069  -27.6897 -246.6897 
#>        17        18        19        20        21        22        23        24 
#> -191.6724  189.3276  -11.6724 -242.6379  -47.6379  262.3621  210.3621  -30.6207
```

> **NOTE:**
>
> **Exercise 2.1** Check R’s output by computing the residuals directly.

> **NOTE:**
>
> *Solution*.
>
> Show R code
>
> ``` downlit
> bw$weight - fitted(bw_lm2)
> #>         1         2         3         4         5         6         7         8 
> #>  176.2667 -140.7333 -144.1333  -59.5333  177.4667 -126.9333  -68.9333  242.6667 
> #>         9        10        11        12        13        14        15        16 
> #> -139.3333   51.6667  156.6667 -125.1333  274.2759 -137.7069  -27.6897 -246.6897 
> #>        17        18        19        20        21        22        23        24 
> #> -191.6724  189.3276  -11.6724 -242.6379  -47.6379  262.3621  210.3621  -30.6207
> ```
>
> This manually calculated vector matches R’s output!

------------------------------------------------------------------------

## 2.5 Graphing the residuals

[Figure 2.6](#fig-resid-bw) shows the same [residuals](#def-resid-fitted) in two ways. In [Figure 2.6 (a)](#fig-bw-resids1-c2), they are the dotted segments between the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) lines. In [Figure 2.6 (b)](#fig-resids-intxn-bw), the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) have been subtracted, so both lines become horizontal at zero and the vertical axis shows the residuals themselves.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot1_interact +
>   facet_wrap(~sex) +
>   geom_segment(
>     aes(
>       x = age,
>       y = predlm2,
>       xend = age,
>       yend = weight,
>       col = sex,
>       group = id
>     ),
>     linetype = "dotted"
>   )
> ```
>
> [![Scatter plots of birthweight against gestational age in two panels, one for each sex. Each panel has a rising fitted line, and a dotted vertical segment joins each point to the line.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-13-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-13-1.png "Figure 2.6 (a): fitted values")
>
> \(a\) [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
>
> Show R code
>
> ``` downlit
> bw <- bw |>
>   mutate(
>     resids_intxn =
>       weight - fitted(bw_lm2)
>   )
>
> plot_bw_resid <-
>   bw |>
>   ggplot(aes(
>     x = age,
>     y = resids_intxn,
>     linetype = sex,
>     shape = sex,
>     col = sex
>   )) +
>   xlab("Gestational age (weeks)") +
>   ylab("residuals (grams)") +
>   theme(legend.position = "bottom") +
>   geom_hline(aes(
>     yintercept = 0,
>     col = sex
>   )) +
>   geom_segment(
>     aes(yend = 0),
>     linetype = "dotted"
>   ) +
>   geom_point(alpha = .7)
> # expand_limits(y = 0, x = 0)
> print(plot_bw_resid + facet_wrap(~sex))
> ```
>
> [![Scatter plots of residuals against gestational age in two panels, one for each sex. A dotted vertical segment joins each point to the horizontal line at 0, and points lie on both sides of the line.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-14-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 2.6 (b): Residuals")
>
> \(b\) [Residuals](#def-resid-fitted)
>
> Figure 2.6: Fitted values and residuals for [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for `birthweight` data

------------------------------------------------------------------------

## 2.6 Residuals versus predictors

> **NOTE:**
>
> **Definition 2.4 (Residuals-versus-predictor plot)**
>
> A **residuals-versus-predictor plot** is a [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) with one [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation): the value $x_{ij}$ of one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) on the horizontal axis and the [residual](#def-resid-fitted) $\hat{\varepsilon}_i$ on the vertical axis [\[8\]](#ref-wiktionary_plot):
>
> $$\mathopen{}\left(x_{ij}, \hat{\varepsilon}_i\right)\mathclose{}, \quad i = 1, \ldots, n
> \tag{2.33}$$

> **NOTE:**
>
> **Example 2.14 (One point of a residuals-versus-predictor plot)**
>
> In the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the first baby is a girl with gestational age 36 weeks and [residual](#def-resid-fitted) $\hat{\varepsilon}_1 = 176$ g. So its [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) in the [residuals-versus-predictor plot](#def-resid-vs-predictor-plot) for gestational age is $(36, 176)$. [Figure 2.6 (b)](#fig-resids-intxn-bw) shows the points of the whole [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

Show R code

``` downlit
hers <- hers |>
  mutate(
    resids_no_intcpt =
      LDL - fitted(hers_lm_no_int),
    resids_with_intcpt =
      LDL - fitted(hers_lm_with_int)
  )
```

[Figure 2.7](#fig-resids-hers-1) plots the [residuals](#def-resid-fitted) of both `hers` models against age, with a smooth curve in each smoking group. Without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) ([Figure 2.7 (a)](#fig-resid-hers-pred-no-intcpt)), the curves fall from above zero to below zero as age increases, so the model [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) LDL values that are too low for the youngest participants and too high for the oldest. With an intercept term ([Figure 2.7 (b)](#fig-resid-hers-pred-with-intcpt)), the curves stay flat at zero.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers |>
>   arrange(age) |>
>   ggplot() +
>   aes(x = age, y = resids_no_intcpt, col = factor(smoking)) +
>   geom_point() +
>   geom_hline(aes(yintercept = 0, col = factor(smoking))) +
>   facet_wrap(~smoking, labeller = "label_both") +
>   theme(legend.position = "bottom") +
>   geom_smooth(
>     col = "blue",
>     method = "gam",
>     formula = y ~ s(x, bs = "cs")
>   ) +
>   ylab("Residual LDL cholesterol (mg/dL)")
> ```
>
> [![Scatter plots of residuals against age in two panels, for nonsmokers and smokers. In both panels the blue smooth curve starts above 0 at the youngest ages and falls below 0 at the oldest.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-16-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-16-1.png "Figure 2.7 (a): no intercept")
>
> \(a\) no intercept
>
> Show R code
>
> ``` downlit
> hers |>
>   arrange(age) |>
>   ggplot() +
>   aes(x = age, y = resids_with_intcpt, col = factor(smoking)) +
>   geom_point() +
>   geom_hline(aes(yintercept = 0, col = factor(smoking))) +
>   facet_wrap(~smoking, labeller = "label_both") +
>   theme(legend.position = "bottom") +
>   geom_smooth(
>     col = "blue",
>     method = "gam",
>     formula = y ~ s(x, bs = "cs")
>   ) +
>   ylab("Residual LDL cholesterol (mg/dL)")
> ```
>
> [![Scatter plots of residuals against age in two panels, for nonsmokers and smokers. In both panels the blue smooth curve stays on the line at 0.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-17-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-17-1.png "Figure 2.7 (b): with intercept")
>
> \(b\) with intercept
>
> Figure 2.7: [Residuals](#def-resid-fitted) of `hers` data vs [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors)

------------------------------------------------------------------------

## 2.7 Residuals versus fitted values

> **NOTE:**
>
> **Definition 2.5 (Residuals-versus-fitted plot)**
>
> A **residuals-versus-fitted plot** is a [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) with one [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation): the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$ on the horizontal axis and the [residual](#def-resid-fitted) $\hat{\varepsilon}_i$ on the vertical axis [\[8\]](#ref-wiktionary_plot):
>
> $$\mathopen{}\left(\hat{y}_i, \hat{\varepsilon}_i\right)\mathclose{}, \quad i = 1, \ldots, n
> \tag{2.34}$$

> **NOTE:**
>
> **Example 2.15 (One point of a residuals-versus-fitted plot)**
>
> In the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the first baby (a girl born at 36 weeks) has [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_1 = 2553$ g and [residual](#def-resid-fitted) $\hat{\varepsilon}_1 = 176$ g. So its [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) in the [residuals-versus-fitted plot](#def-resid-vs-fitted-plot) is $(2553, 176)$.

If the model contains multiple [continuous covariates](https://morrison-lab.github.io/sds/data.html#def-continuous-var), how do we check for errors in the mean structure assumption?

One way is to plot the [residuals](#def-resid-fitted) against the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value). [Figure 2.8](#fig-resids-intxn-hers) does so for the `hers` model without an [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept): the residuals are mostly positive at the smallest fitted values and mostly negative at the largest.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> hers_lm_no_int |>
>   update(na.action = na.omit) |>
>   autoplot(
>     which = 1,
>     ncol = 1,
>     smooth.colour = NA
>   ) +
>   geom_hline(yintercept = 0, col = "red")
> ```
>
> [![Scatter plot of residuals against fitted values from about 95 to 180 mg/dL, with a red line at 0. The cloud of points slopes downward: most points lie above the line at the smallest fitted values and below it at the largest.](linear-model-diagnostics_files/figure-revealjs/resids-intxn-hers-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/resids-intxn-hers-plot-1.png "Figure 2.8: Residuals versus fitted values for the interaction model of the hers data, without an intercept term")
>
> Figure 2.8: [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `hers` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept)

------------------------------------------------------------------------

We can add a LOESS smooth to visualize where the [residual](#def-resid-fitted) mean is nonzero. In [Figure 2.9](#fig-resids-intxn-hers-smooth-no-int), the smooth (blue) declines steadily and crosses the zero line (red) near the middle of the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> hers_lm_no_int |>
>   update(na.action = na.omit) |>
>   autoplot(
>     which = 1,
>     ncol = 1
>   ) +
>   geom_hline(yintercept = 0, col = "red")
> ```
>
> [![Scatter plot of residuals against fitted values with a red line at 0 and a blue smooth curve. The curve falls steadily from about 45 to -45 mg/dL and crosses the red line near a fitted value of 142.](linear-model-diagnostics_files/figure-revealjs/resids-intxn-hers-smooth-no-int-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/resids-intxn-hers-smooth-no-int-plot-1.png "Figure 2.9: Residuals versus fitted values for the interaction model of the hers data, without an intercept term, with a LOESS smooth in blue")
>
> Figure 2.9: [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `hers` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), with a LOESS smooth in blue

------------------------------------------------------------------------

[Figure 2.10](#fig-resid-hers-compare) compares the two models. Without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) ([Figure 2.10 (a)](#fig-resids-intxn-hers-smooth-no-int-2)), the smooth declines from well above zero to well below it. With an intercept term ([Figure 2.10 (b)](#fig-resids-intxn-hers-smooth-with-int)), the smooth stays much closer to zero, dipping below it at both ends, where there are few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> hers_lm_no_int |>
>   update(na.action = na.omit) |>
>   autoplot(
>     which = 1,
>     ncol = 1
>   ) +
>   geom_hline(yintercept = 0, col = "red")
> ```
>
> [![Scatter plot of residuals against fitted values with a red line at 0. The blue smooth curve falls steadily from about 45 to -45 mg/dL.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-18-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-18-1.png "Figure 2.10 (a): no intercept term")
>
> \(a\) no intercept term
>
> Show R code
>
> ``` downlit
> hers_lm_with_int |>
>   update(na.action = na.omit) |>
>   autoplot(
>     which = 1,
>     ncol = 1
>   ) +
>   geom_hline(yintercept = 0, col = "red")
> ```
>
> [![Scatter plot of residuals against fitted values with a red line at 0. Most fitted values lie between 143 and 147 mg/dL, and the blue smooth curve stays close to the red line.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-19-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-19-1.png "Figure 2.10 (b): with intercept term")
>
> \(b\) with intercept term
>
> Figure 2.10: [Residuals](#def-resid-fitted) of [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for `hers` data, with and without intercept term

For an ordinary linear model, the estimated [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the $i$th residual is

$${\mathop{\widehat{\operatorname{SD}}}\nolimits\mathopen{}\left(\hat{\varepsilon}_i\right)\mathclose{}} = \hat{\sigma}\sqrt{1-h_{ii}}
\tag{2.35}$$

> **NOTE:**
>
> **Definition 2.6 (Standardized residual, internally studentized residual)** The **standardized residual**, also called the **internally studentized residual**, is the [residual](#def-resid-fitted) $\hat{\varepsilon}_i$ divided by its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) ${\mathop{\widehat{\operatorname{SD}}}\nolimits\mathopen{}\left(\hat{\varepsilon}_i\right)\mathclose{}}$ ([Equation 2.35](#eq-est-sd-resid)) [\[9\]](#ref-wikipedia_standardized_residual), [\[10\]](#ref-wikipedia_internally_studentized_residual):
>
> $${\hat{\varepsilon}'{}}_i \stackrel{\text{def}}{=}\frac{\hat{\varepsilon}_i}{{\mathop{\widehat{\operatorname{SD}}}\nolimits\mathopen{}\left(\hat{\varepsilon}_i\right)\mathclose{}}}
> \tag{2.36}$$

> **NOTE:**
>
> *Remark 2.9* (The standardized residual in terms of the leverage). Substituting [Equation 2.35](#eq-est-sd-resid) into [Equation 2.36](#eq-stred) gives:
>
> $${\hat{\varepsilon}'{}}_i = \frac{\hat{\varepsilon}_i}{\hat{\sigma}\sqrt{1-h_{ii}}}
> \tag{2.37}$$

> **NOTE:**
>
> **Example 2.16 (Standardized residual of one baby)**
>
> In the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the girl born at 36 weeks who weighed 2729 g has [residual](#def-resid-fitted) $\hat{\varepsilon}_1 = 176.3$ g and [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{11} = 0.292$, and the model has $\hat{\sigma}= 180.6$ g. By [Equation 2.37](#eq-stred-leverage), her [standardized residual](#def-stred) is:
>
> $${\hat{\varepsilon}'{}}_1
> = \frac{176.3}{180.6 \sqrt{1 - 0.292}}
> = 1.16
> \tag{2.38}$$
>
> So her residual is 1.16 times its own [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), which is 152 g.

> **NOTE:**
>
> *Remark 2.10* (An approximate distribution for the standardized residuals). With enough [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$ is close to $\sigma^2$. If the model is also correct, dividing the [residual](#def-resid-fitted) in [Equation 2.31](#eq-resid-dist-exact) by ${\mathop{\widehat{\operatorname{SD}}}\nolimits\mathopen{}\left(\hat{\varepsilon}_i\right)\mathclose{}}$ gives an approximate **[marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal)** [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for each [standardized residual](#def-stred):
>
> $${\hat{\varepsilon}'{}}_i \ \dot{\sim} \ {\operatorname{N}\mathopen{}\left(0, 1\right)\mathclose{}}
> \tag{2.39}$$

> **NOTE:**
>
> *Remark 2.11* (Standardized residuals are not independent).
>
> When $\hat{\sigma}^2$ is close to $\sigma^2$, each [standardized residual](#def-stred) is close to its [residual](#def-resid-fitted) divided by that residual’s true [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd). Then the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of two standardized residuals is approximately the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of the two residuals ([Equation 2.28](#eq-resid-corr)):
>
> $${{\operatorname{Cov}\mathopen{}\left({\hat{\varepsilon}'{}}_i, {\hat{\varepsilon}'{}}_j \mid\mathbf{X}\right)\mathclose{}}}
> \approx \frac{-h_{ij}}{\sqrt{\mathopen{}\left(1 - h_{ii}\right)\mathclose{} \mathopen{}\left(1 - h_{jj}\right)\mathclose{}}}, \quad i \neq j % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.40}$$
>
> This covariance is not 0 unless $h_{ij} = 0$, so the standardized residuals are generally not [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

# 3 Distributions of the residuals

## 3.1 Marginal distributions of residuals

To look for problems with our model, we can check whether the [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$ and [standardized residuals](#def-stred) ${\hat{\varepsilon}'{}}_i$ look like they have the distributions that they are supposed to have, according to the model.

------------------------------------------------------------------------

### 3.1.1 Standardized residuals in R

Show R code

``` downlit
h_ii <- hatvalues(bw_lm2)
manual_std_resid <- resid(bw_lm2) / (sigma(bw_lm2) * sqrt(1 - h_ii))
manual_std_resid
#>          1          2          3          4          5          6          7 
#>  1.1598166 -0.9260109 -0.8747917 -0.3472255  1.0350665 -0.7347315 -0.3990086 
#>          8          9         10         11         12         13         14 
#>  1.4375164 -0.8253872  0.3060646  0.9280669 -0.8761592  1.9142780 -0.8655921 
#>         15         16         17         18         19         20         21 
#> -0.1642993 -1.4637574 -1.1101599  1.0965787 -0.0676062 -1.4615865 -0.2869582 
#>         22         23         24 
#>  1.5803994  1.2671652 -0.1980543
rstandard(bw_lm2)
#>          1          2          3          4          5          6          7 
#>  1.1598166 -0.9260109 -0.8747917 -0.3472255  1.0350665 -0.7347315 -0.3990086 
#>          8          9         10         11         12         13         14 
#>  1.4375164 -0.8253872  0.3060646  0.9280669 -0.8761592  1.9142780 -0.8655921 
#>         15         16         17         18         19         20         21 
#> -0.1642993 -1.4637574 -1.1101599  1.0965787 -0.0676062 -1.4615865 -0.2869582 
#>         22         23         24 
#>  1.5803994  1.2671652 -0.1980543
```

These residual vectors are nearly identical. Any differences are from numerical rounding.

------------------------------------------------------------------------

In [Figure 3.1](#fig-rstandard-compare), the two calculations agree for every baby:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> r_std_resid <- rstandard(bw_lm2)
> tibble(manual = manual_std_resid, automatic = r_std_resid) |>
>   ggplot() +
>   aes(x = manual, y = automatic) +
>   geom_abline(intercept = 0, slope = 1, col = "red") +
>   geom_point() +
>   coord_equal() +
>   labs(
>     x = "resid(bw_lm2) / (sigma(bw_lm2) * sqrt(1 - h_ii))",
>     y = "rstandard(bw_lm2)"
>   )
> ```
>
> [![Scatter plot of the standardized residuals from rstandard() against the ones computed by hand. Every point lies on the diagonal line.](linear-model-diagnostics_files/figure-revealjs/rstandard-compare-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/rstandard-compare-plot-1.png "Figure 3.1: Standardized residuals computed by hand and by rstandard() for the birthweight data, with the line of equality in red")
>
> Figure 3.1: [Standardized residuals](#def-stred) computed by hand and by [`rstandard()`](https://rdrr.io/r/stats/influence.measures.html) for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the line of equality in red

------------------------------------------------------------------------

Let’s add these residuals to the `tibble` of our dataset:

Show R code

``` downlit
bw <-
  bw |>
  mutate(
    fitted_lm2 = fitted(bw_lm2),
    resid_lm2 = resid(bw_lm2),
    resid_lm2_alt = weight - fitted_lm2,
    std_resid_lm2 = rstandard(bw_lm2),
    std_resid_lm2_alt = resid_lm2 / (sigma(bw_lm2) * sqrt(1 - h_ii))
  )

bw |>
  select(
    sex,
    age,
    weight,
    fitted_lm2,
    resid_lm2,
    std_resid_lm2
  )
```

------------------------------------------------------------------------

Now let’s build [histograms](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram). In [Figure 3.2](#fig-marg-dist-resid), one group of [residuals](#def-resid-fitted) lies below zero and another lies well above zero, with very few in between:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot() +
>   aes(x = resid_lm2) +
>   geom_histogram(bins = 30) +
>   labs(x = "Residual (grams)", y = "Number of babies")
> ```
>
> [![Histogram of 24 residuals from about -250 to 280 grams. Most lie in a group between -250 and 0. A second group lies between 150 and 280, and only one residual lies between the two groups.](linear-model-diagnostics_files/figure-revealjs/marg-dist-resid-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/marg-dist-resid-plot-1.png "Figure 3.2: Histogram of the residuals of the interaction model for the birthweight data, with 30 bars, the ggplot2 default, chosen because bars this narrow show the gap between the two groups")
>
> Figure 3.2: [Histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of the [residuals](#def-resid-fitted) of the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 30 bars, the `ggplot2` default, chosen because bars this narrow show the gap between the two groups

Hard to tell with this small amount of data, but I’m a bit concerned that the histogram doesn’t show a bell-curve shape.

------------------------------------------------------------------------

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot() +
>   aes(x = std_resid_lm2) +
>   geom_histogram(bins = 30) +
>   labs(x = "Standardized residual", y = "Number of babies")
> ```
>
> [![Histogram of 24 standardized residuals from about -1.5 to 1.9. Most lie in a group between -1.5 and 0. A second group lies between 0.9 and 1.9, and only one residual lies between the two groups.](linear-model-diagnostics_files/figure-revealjs/marg-stresd-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/marg-stresd-plot-1.png "Figure 3.3: Histogram of the standardized residuals of the interaction model for the birthweight data, with 30 bars, the ggplot2 default, chosen because bars this narrow show the gap between the two groups")
>
> Figure 3.3: [Histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of the [standardized residuals](#def-stred) of the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 30 bars, the `ggplot2` default, chosen because bars this narrow show the gap between the two groups

The [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of [standardized residuals](#def-stred) in [Figure 3.3](#fig-marg-stresd) looks similar, although the scale of the x-axis got narrower, because we divided by $\hat{\sigma}$ (roughly speaking).

Still hard to tell if the distribution is Gaussian.

### 3.1.2 Residuals for the HERS model

Show R code

``` downlit
hers_lm_diag <- update(hers_lm_with_int, na.action = na.omit)
hers_std_resid <- rstandard(hers_lm_diag)
n_hers_diag <- length(hers_std_resid)
```

[Figure 3.4](#fig-hers-marg-resid) and [Figure 3.5](#fig-hers-marg-stresd) show the same two plots for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) ([Figure 1.2 (b)](#fig-hers-with-intercept)). With 2,752 women, the shape is much easier to see: the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) has one peak and a long right tail. For 31 women, the [standardized residual](#def-stred) is larger than 3, and for no women is it smaller than -3. A [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) would give about 4 on each side. In [Figure 3.5](#fig-hers-marg-stresd), we chose bars that each cover a quarter of a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), because wider bars would hide the tail, and narrower bars would hold too few women to show a clear shape.

The two [histograms](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) have the same shape, because every [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) in this model is close to 0, so all the [residuals](#def-resid-fitted) are divided by nearly the same number.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_resid_values <- resid(hers_lm_diag)
> tibble::tibble(resid = hers_resid_values) |>
>   ggplot(aes(x = resid)) +
>   geom_histogram(binwidth = 10) +
>   labs(x = "Residual (mg/dL)", y = "Number of women")
> ```
>
> [![Histogram of residuals with one peak a little to the left of 0, at about -10 mg/dL. The left side ends near -110, and the right side has a long thin tail that reaches past 250.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-23-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-23-1.png "Figure 3.4: Residuals of the HERS interaction model with an intercept term, with bars 10 mg/dL wide, chosen to show the right tail")
>
> Figure 3.4: [Residuals](#def-resid-fitted) of the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), with bars 10 mg/dL wide, chosen to show the right tail

> **NOTE:**
>
> Show R code
>
> ``` downlit
> tibble::tibble(std_resid = hers_std_resid) |>
>   ggplot(aes(x = std_resid)) +
>   geom_histogram(binwidth = 0.25) +
>   labs(x = "Standardized residual", y = "Number of women")
> ```
>
> [![Histogram of standardized residuals with one peak slightly to the left of 0. The left side ends near -3, and the right side has a long thin tail that reaches past 6.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-24-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-24-1.png "Figure 3.5: Standardized residuals of the HERS interaction model with an intercept term, with bars of width 0.25, chosen to show the right tail")
>
> Figure 3.5: [Standardized residuals](#def-stred) of the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), with bars of width 0.25, chosen to show the right tail

## 3.2 QQ plot of standardized residuals

Another way to assess whether the [standardized residuals](#def-stred) follow a [standard normal distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) is a **quantile-quantile (QQ) plot**.

A [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) compares the empirical distribution of a dataset to a theoretical reference distribution. Each point corresponds to one observation:

- The **x-axis** (Theoretical Quantiles) shows the $N(0,1)$ quantile corresponding to the plotting position $p_i$ used for the $i$th ordered standardized residual. In R, [`qqnorm()`](https://rdrr.io/r/stats/qqnorm.html) obtains these plotting positions from `ppoints(n)`.
- The **y-axis** (Standardized Residuals) shows the observed standardized residuals, plotted in increasing order, from the smallest, ${\hat{\varepsilon}'{}}_{(1)}$, to the largest, ${\hat{\varepsilon}'{}}_{(n)}$. In QQ-plot terminology, these ordered values are [sample quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile). The QQ plot uses points $$\mathopen{}\left({\Phi^{-1}}(p_i),\, {\hat{\varepsilon}'{}}_{(i)}\right)\mathclose{}, \quad i = 1, \ldots, n, \tag{3.1}$$ where $p_i$ denotes the plotting positions returned by `ppoints(n)`. For the common midpoint choice $p_i=(i-0.5)/n$, the sample quantile at $p_i$ equals ${\hat{\varepsilon}'{}}_{(i)}$. More generally, [`qqnorm()`](https://rdrr.io/r/stats/qqnorm.html) pairs the $i$th ordered standardized residual with the corresponding theoretical quantile computed from its plotting position. So both labels are correct: [`qqnorm()`](https://rdrr.io/r/stats/qqnorm.html) emphasizes the quantile role (“Sample Quantiles”), while `autoplot.lm()` emphasizes the underlying ordered values (“Standardized residuals”).

If the standardized residuals approximately follow $N(0,1)$, the points should fall approximately on a straight line.

[Figure 3.6](#fig-bw-qqplot) shows the [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> # needed to make ggplot2::autoplot() work for `lm` objects
>
> qqplot_lm2_auto <-
>   bw_lm2 |>
>   autoplot(
>     which = 2, # options are 1:6; can do multiple at once
>     ncol = 1
>   ) +
>   theme_classic()
>
> print(qqplot_lm2_auto)
> ```
>
> [![Normal QQ plot of standardized residuals with a dashed reference line. The leftmost points lie above the line, and the rightmost points lie below it.](linear-model-diagnostics_files/figure-revealjs/bw-qqplot-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-qqplot-plot-1.png "Figure 3.6: QQ plot of the standardized residuals of the interaction model for the birthweight data")
>
> Figure 3.6: [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) of the [standardized residuals](#def-stred) of the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

If the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model were correct, the [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) should fall approximately on the reference line.

The **reference line** passes through the pairs of theoretical and empirical quantiles at probabilities 0.25 and 0.75: it connects $\mathopen{}\left({\Phi^{-1}}(0.25),\, \hat{Q}_{0.25}\right)\mathclose{}$ and $\mathopen{}\left({\Phi^{-1}}(0.75),\, \hat{Q}_{0.75}\right)\mathclose{}$. Here ${\Phi^{-1}}$ is the [quantile function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), and $\hat{Q}_p$ is the [sample quantile](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) of the [standardized residuals](#def-stred) at [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $p$. If the standardized residuals approximately follow the standard Gaussian distribution, this line should be close to the diagonal line through the origin with [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 1, and the points should fall roughly along a straight line.

Systematic deviations from the line suggest departures from normality:

- **S-shaped curves**: heavier or lighter tails than the [normal distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal)
- **Concave or convex curves**: skewness
- **Individual points far from the line**: potential outliers

Fig 2.4 panel (c) in Dobson and Barnett [\[1\]](#ref-dobson4e) is a little different; they didn’t specify how they produced it, but other statistical analysis systems do things differently from R.

Dunn and Smyth [\[2, p. 105\]](#ref-dunn2018generalized) also explain these plots.

[Figure 3.7](#fig-hers-qqplot) shows the same plot for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept). The largest [standardized residuals](#def-stred) lie far above the reference line: the largest is 6.6, where a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) would give about 3.6. The smallest ones also lie above the line. So the right tail is longer than a [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) tail, and the left tail is shorter.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(hers_lm_diag, which = 2, ncol = 1) |> print()
> ```
>
> [![Normal QQ plot of standardized residuals. The points follow the dashed reference line between about -1.5 and 1, then rise far above it on the right, up to about 6.6. The leftmost points lie slightly above the line.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-25-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-25-1.png "Figure 3.7: QQ plot of the standardized residuals of the HERS interaction model with an intercept term")
>
> Figure 3.7: [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) of the [standardized residuals](#def-stred) of the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept)

------------------------------------------------------------------------

### 3.2.1 QQ plot: typical patterns

[Figure 3.8](#fig-qqplot-patterns) shows how the shape of a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) appears in its [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot). The points form a [convex](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) curve for the right-skewed [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) and a [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) curve for the left-skewed sample. When the tails are too heavy, the points fall below the line at the left end and above it at the right end. When the tails are too light, the reverse happens. The points from the [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) sample stay close to the line, and those from the bimodal sample rise steeply in the middle and flatten toward both ends.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> set.seed(36) # seed chosen for Fig. 3.6 reproduction
> n <- 150     # sample size as in @dunn2018generalized Fig. 3.6
>
> sims <- list(
>   "Right skewed"    = rchisq(n, df = 3),
>   "Left skewed"     = -rchisq(n, df = 3),
>   "Tails too heavy" = rt(n, df = 3),
>   "Tails too light" = runif(n, -sqrt(3), sqrt(3)),
>   "True normal"     = rnorm(n),
>   "Bimodal"         = c(rnorm(n / 2, -2.5), rnorm(n / 2, 2.5))
> )
>
> old_par <- par(
>   mfcol = c(2, 6),
>   mar = c(3, 3, 2, 0.5),
>   oma = c(0, 0, 0, 0)
> )
>
> for (nm in names(sims)) {
>   qqnorm(
>     sims[[nm]],
>     main = nm,
>     xlab = "Theoretical Quantiles",
>     ylab = "Sample Quantiles",
>     pch = 1,
>     cex = 0.6
>   )
>   qqline(sims[[nm]])
>   hist(
>     sims[[nm]],
>     main = "",
>     xlab = "Residuals",
>     ylab = "Frequency",
>     col = "grey70",
>     border = "white",
>     breaks = 15
>   )
> }
> ```
>
> Show R code
>
> ``` downlit
>
> par(old_par)
> ```
>
> [![Six QQ plots, each above a histogram of the same data. Right skewed: both ends of the points lie above the line. Left skewed: both ends lie below it. Tails too heavy: the left end lies below the line and the right end lies above it. Tails too light: the left end lies above the line and the right end lies below it. True normal: the points follow the line. Bimodal: the points make an S shape with a steep middle.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-26-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-26-1.png "Figure 3.8: Typical QQ-plot patterns for six types of residual distribution. Adapted from @dunn2018generalized [Fig. 3.6], with thanks to the authors; reproduced here using simulated data (n = 150). Each column shows one distribution scenario: a QQ plot (top) paired with a histogram of the simulated data (bottom).")
>
> Figure 3.8: Typical QQ-plot patterns for six types of residual distribution. Adapted from Dunn and Smyth [\[2, Fig. 3.6\]](#ref-dunn2018generalized), with thanks to the authors; reproduced here using simulated data ($n = 150$). Each column shows one distribution scenario: a QQ plot (top) paired with a [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of the simulated data (bottom).

------------------------------------------------------------------------

### 3.2.2 QQ plot - how it’s built

To construct a QQ plot by hand:

1.  Assign each standardized residual a **plotting position** $p_i$ based on its rank among the $n$ observations. R’s default formula for $n > 10$ is: $$p_i = \frac{\text{rank}_i - 0.5}{n}$$
2.  Compute the theoretical [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) $q_i = {\Phi^{-1}}(p_i)$, from the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), at [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $p_i$.
3.  Plot $(q_i, {\hat{\varepsilon}'{}}_i)$ — theoretical quantile $q_i$ on the x-axis, observed standardized residual ${\hat{\varepsilon}'{}}_i$ (see [Definition 2.6](#def-stred)) on the y-axis.
4.  Add the **reference line** through the pairs of theoretical and empirical quantiles at probabilities 0.25 and 0.75.

Show R code

``` downlit
bw <- bw |>
  mutate(
    # plotting position: (rank - 0.5) / n
    p = (rank(std_resid_lm2) - 1 / 2) / n(),
    expected_quantiles_lm2 = qnorm(p)
  )

qqplot_lm2 <-
  bw |>
  ggplot(
    aes(
      x = expected_quantiles_lm2,
      y = std_resid_lm2,
      col = sex,
      shape = sex
    )
  ) +
  geom_point() +
  theme_classic() +
  theme(legend.position = "none") + # removing the plot legend
  ggtitle("Normal Q-Q") +
  xlab("Theoretical Quantiles") +
  ylab("Standardized residuals")

# find the reference line through the (theoretical, empirical) quantile pairs
# at probabilities 0.25 and 0.75:

ps <- c(.25, .75) # reference probabilities
a <- quantile(rstandard(bw_lm2), ps) # empirical quantiles
b <- qnorm(ps) # theoretical quantiles

qq_slope <- diff(a) / diff(b)
qq_intcpt <- a[1] - b[1] * qq_slope

qqplot_lm2 <-
  qqplot_lm2 +
  geom_abline(slope = qq_slope, intercept = qq_intcpt)
```

[Figure 3.9](#fig-qqplot-comparison) shows the same [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) built by hand with `ggplot2` ([Figure 3.9 (a)](#fig-qqplot-manual)), with base R ([Figure 3.9 (b)](#fig-qqplot-baser)), and with `ggfortify::autoplot()` ([Figure 3.9 (c)](#fig-qqplot-autoplot)). In every version, the smallest [standardized residuals](#def-stred) lie above the reference line and the largest lie below it, which is the pattern of tails lighter than [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> print(qqplot_lm2)
> ```
>
> [![Normal QQ plot with points colored by sex and a solid reference line. The leftmost points lie above the line, and the rightmost points lie below it.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-28-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-28-1.png "Figure 3.9 (a): ggplot2 (manual construction)")
>
> \(a\) `ggplot2` (manual construction)
>
> Show R code
>
> ``` downlit
> std_resid_lm2 <- rstandard(bw_lm2)
>
> qqnorm(
>   std_resid_lm2,
>   main = "Normal Q-Q",
>   xlab = "Theoretical Quantiles",
>   ylab = "Standardized residuals"
> )
> qqline(std_resid_lm2)
> ```
>
> [![Normal QQ plot with open circles and a solid reference line. The points and the line have the same pattern as in the ggplot2 version.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-29-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-29-1.png "Figure 3.9 (b): base R (qqnorm + qqline)")
>
> \(b\) base R (`qqnorm` + `qqline`)
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> autoplot(
>   bw_lm2,
>   which = 2,
>   ncol = 1
> ) +
>   theme_classic()
> ```
>
> [![Normal QQ plot with solid points and a dashed reference line. The points and the line have the same pattern as in the ggplot2 version.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-30-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-30-1.png "Figure 3.9 (c): ggfortify::autoplot()")
>
> \(c\) `ggfortify::autoplot()`
>
> Figure 3.9: Three equivalent ways to produce a QQ plot of the standardized residuals for the `birthweight` [model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact). All three plots show the same data and reference line.

## 3.3 Alternatives to the QQ plot

A [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) compares [quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile), which can be hard to picture. Two other plots make the same comparison with more familiar axes:

- the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) of the [standardized residuals](#def-stred), drawn over a [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf)
- a [density plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) of the standardized residuals, drawn over a [normal density](https://morrison-lab.github.io/pds/random-variables.html#def-normal)

In both plots, the normal curve has the same mean and the same [standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) as the standardized residuals. With mean ${\bar{{\hat{\varepsilon}'{}}}}$ and standard deviation ${\operatorname{sd}\mathopen{}\left({\hat{\varepsilon}'{}}\right)\mathclose{}}$, the normal CDF is:

$$\Phi\mathopen{}\left(\frac{{\hat{\varepsilon}'{}}- {\bar{{\hat{\varepsilon}'{}}}}}{{\operatorname{sd}\mathopen{}\left({\hat{\varepsilon}'{}}\right)\mathclose{}}}\right)\mathclose{}
\tag{3.2}$$

> **NOTE:**
>
> **Example 3.1 (Two alternatives for the standardized birthweight residuals)**
>
> Show R code
>
> ``` downlit
> grid <- seq(-4, 4, by = 0.02)
> panels <- c("Empirical CDF", "Kernel density")
>
> # empirical CDF and kernel density of one set of residuals, on a grid
> both_curves <- function(r, set) {
>   kde <- density(r, from = min(grid), to = max(grid), n = length(grid))
>   data.frame(
>     r = rep(grid, times = 2),
>     height = c(ecdf(r)(grid), kde$y),
>     panel = rep(panels, each = length(grid)),
>     set = set
>   )
> }
>
> # the Gaussian CDF and density with the mean and SD of the residuals
> normal_curves <- function(r) {
>   data.frame(
>     r = rep(grid, times = 2),
>     height = c(pnorm(grid, mean(r), sd(r)), dnorm(grid, mean(r), sd(r))),
>     panel = rep(panels, each = length(grid))
>   )
> }
>
> set.seed(204)
> simulated_y <- simulate(bw_lm2, nsim = 40)
> simulated_curves <- lapply(seq_along(simulated_y), function(i) {
>   sim_data <- transform(bw, weight = simulated_y[[i]])
>   both_curves(rstandard(update(bw_lm2, data = sim_data)), set = i)
> }) |>
>   do.call(what = rbind)
>
> bw_resid <- rstandard(bw_lm2)
> bw_curves <- both_curves(bw_resid, set = 0)
>
> # the dip: the lowest point between the two peaks of the density
> bw_density <- subset(bw_curves, panel == "Kernel density")
> is_dip <- diff(sign(diff(bw_density$height))) == 2
> dip <- bw_density[which(is_dip) + 1, ]
> sim_density <- subset(simulated_curves, panel == "Kernel density")
> sim_at_dip <- subset(sim_density, abs(r - dip$r) < 1e-8)$height
> n_lower <- sum(sim_at_dip <= dip$height)
> n_peaks <- tapply(
>   sim_density$height,
>   sim_density$set,
>   function(h) sum(diff(sign(diff(h))) == -2)
> )
> stopifnot(nrow(dip) == 1, length(sim_at_dip) == 40, n_lower == 0)
> ```
>
> [Figure 3.10](#fig-qq-alternatives-bw) shows both plots for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of birthweight. With only 24 babies, even [standardized residuals](#def-stred) from a true [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model would not follow the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) curve exactly. To show how much variation to expect, we simulated 40 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), refitted the model to each one, and drew their [standardized residuals](#def-stred) in gray.
>
> The [kernel density](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) of the [standardized birthweight residuals](#def-stred) has two peaks, with a dip near 0.5. The [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) is nearly level at the same place, because few residuals have those values. Two peaks alone are not surprising: 17 of the 40 simulated [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) also have at least two. However, none of the simulated [densities](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) is as low as the birthweight density at the dip, so these plots cast some doubt on the Gaussian model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(mapping = aes(x = r, y = height)) +
> >   geom_step(aes(group = set), data = simulated_curves, colour = "gray80") +
> >   geom_step(aes(colour = "Standardized residuals"), data = bw_curves) +
> >   geom_line(aes(colour = "Gaussian"), data = normal_curves(bw_resid)) +
> >   facet_wrap(~panel, scales = "free_y") +
> >   scale_colour_manual(
> >     values = c("Standardized residuals" = "black", Gaussian = "red3")
> >   ) +
> >   labs(x = "Standardized residual", y = "", colour = "") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels. In the left panel, the step curve of the standardized birthweight residuals crosses the smooth Gaussian CDF several times and has only one small step between about -0.1 and 0.9. In the right panel, the density of the standardized birthweight residuals has a high peak near -0.6, a dip near 0.5, and a lower peak near 1.2, while the Gaussian density has one peak at 0. Many gray curves from simulated samples surround the Gaussian curves.](linear-model-diagnostics_files/figure-revealjs/qq-alternatives-bw-1.png)](linear-model-diagnostics_files/figure-revealjs/qq-alternatives-bw-1.png "Figure 3.10: Standardized residuals of the birthweight interaction model, compared with a Gaussian distribution. Gray curves show 40 data sets simulated from the fitted model.")
> >
> > Figure 3.10: [Standardized residuals](#def-stred) of the birthweight [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model, compared with a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal). Gray curves show 40 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) simulated from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).

> **NOTE:**
>
> **Example 3.2 (Three views of a long right tail)**
>
> Show R code
>
> ``` downlit
> hers_resid <-
>   rmb::hers |>
>   lm(formula = LDL ~ BMI + age) |>
>   rstandard()
> n_hers <- length(hers_resid)
> n_tail <- sum(hers_resid > 3)
> fitted_cdf <- function(r) pnorm(r, mean(hers_resid), sd(hers_resid))
> expected_tail <- n_hers * (1 - fitted_cdf(3))
> sorted_resid <- sort(hers_resid)
> normal_cdf <- fitted_cdf(sorted_resid)
> max_gap <- max(
>   seq_len(n_hers) / n_hers - normal_cdf,
>   normal_cdf - (seq_len(n_hers) - 1) / n_hers
> )
> c(women = n_hers, above_3 = n_tail, expected = expected_tail, gap = max_gap) |>
>   round(3)
> #>    women  above_3 expected      gap 
> #> 2747.000   30.000    3.715    0.048
> ```
>
> In the [HERS data](../chapters/hers-linear-models.llms.md#sec-multiple-lm-hers), we regress LDL cholesterol on BMI and age. The fit uses 2,747 women, so sampling variation is small, and any departure from the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) curve is easier to trust.
>
> [Figure 3.11](#fig-qq-alternatives-hers) shows the [standardized residuals](#def-stred) in three ways:
>
> - The [kernel density](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) shows the shape directly: the peak is left of the Gaussian peak, and the right tail is longer than the left tail.
> - The [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) is close to the Gaussian [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) everywhere. The largest vertical gap is 0.048, and the long tail is almost invisible.
> - The [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) shows the tail most clearly. In this [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), 30 [standardized residuals](#def-stred) are larger than 3, and a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) would give about 4.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > grid <- seq(-4, 7, by = 0.02)
> > curve_panels <- both_curves(hers_resid, set = 0)
> > normal_panels <- normal_curves(hers_resid)
> >
> > p <- ppoints(n_hers)
> > qq_points <- data.frame(
> >   r = qnorm(p),
> >   height = sorted_resid,
> >   panel = "QQ plot"
> > )
> > qq_line <- data.frame(
> >   r = range(qnorm(p)),
> >   height = mean(hers_resid) + sd(hers_resid) * range(qnorm(p)),
> >   panel = "QQ plot"
> > )
> >
> > ggplot(mapping = aes(x = r, y = height)) +
> >   geom_line(aes(colour = "Standardized residuals"), data = curve_panels) +
> >   geom_point(
> >     aes(colour = "Standardized residuals"),
> >     data = qq_points, size = 0.6
> >   ) +
> >   geom_line(aes(colour = "Gaussian"), data = rbind(normal_panels, qq_line)) +
> >   facet_wrap(~panel, scales = "free") +
> >   scale_colour_manual(
> >     values = c("Standardized residuals" = "black", Gaussian = "red3")
> >   ) +
> >   labs(
> >     x = "Standardized residual (QQ plot: Gaussian quantile)",
> >     y = "",
> >     colour = ""
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three panels. In the first, the empirical CDF of the standardized residuals almost covers the Gaussian CDF. In the second, the density of the standardized residuals is higher than the Gaussian density, peaks slightly left of 0, and has a thin right tail out to about 6.5. In the third, the points of the QQ plot follow the line between about -2 and 2 and rise far above it on the right, up to about 6.5 where the line is near 3.5.](linear-model-diagnostics_files/figure-revealjs/qq-alternatives-hers-1.png)](linear-model-diagnostics_files/figure-revealjs/qq-alternatives-hers-1.png "Figure 3.11: Standardized residuals from a regression of LDL cholesterol on BMI and age in the HERS data, compared with a Gaussian distribution.")
> >
> > Figure 3.11: [Standardized residuals](#def-stred) from a regression of LDL cholesterol on BMI and age in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), compared with a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

> **NOTE:**
>
> *Remark 3.1* (Choosing among the three plots). [Table 3.1](#tbl-qq-alternatives) lists what each plot shows well. The plots don’t replace each other, so we suggest a [density plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) to see the shape and a [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) to check the tails.
>
> > **NOTE:**
> >
> > | Plot | Strength | Weakness |
> > |:---|:---|:---|
> > | [Kernel density](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-density-plot) over [Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#def-normal) | Shows skewness and separate peaks directly | The curve depends on how much we smooth |
> > | [Empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) over [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) | Uses every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with no smoothing | Hides the tails, where both curves are close to 0 or 1 |
> > | [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) | Shows the tails clearly | Takes practice to read |
> >
> > Table 3.1: Strengths and weaknesses of three plots for comparing [standardized residuals](#def-stred) with a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

> **NOTE:**
>
> *Remark 3.2* (Avoiding the Kolmogorov–Smirnov p-value here). The largest vertical gap between the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) and the [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) is the [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) of the [Kolmogorov–Smirnov test](https://en.wikipedia.org/wiki/Kolmogorov%E2%80%93Smirnov_test). Don’t use the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) from [`ks.test()`](https://rdrr.io/r/stats/ks.test.html) for this comparison, because the normal curve uses a mean and a [standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) that we [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the same [standardized residuals](#def-stred). The [R documentation](https://stat.ethz.ch/R-manual/R-patched/library/stats/html/ks.test.html) says that the parameters “must be pre-specified and not estimated from the data”. For a formal test, use the [Shapiro–Wilk test](#def-shapiro-wilk-test), which allows for an unknown mean and standard deviation.

## 3.4 Formal diagnostic tests for linear regression assumptions

We look at the diagnostic plots first. A formal [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) adds a numerical summary, but its [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) depends on the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) as well as on the size of the departure from the assumption.

For linear regression [residuals](#def-resid-fitted), five common tests are:

- [Levene’s test](#def-levene-test) and the [Brown–Forsythe test](#def-brown-forsythe-test) for equal [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) across groups
- the [Fligner–Killeen test](#def-fligner-killeen-test), [`fligner.test()`](https://rdrr.io/r/stats/fligner.test.html), also for equal variances across groups
- [`lmtest::bptest()`](https://rdrr.io/pkg/lmtest/man/bptest.html) for error variance that changes with the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) (the [Breusch–Pagan test](#def-breusch-pagan))
- the [Shapiro–Wilk test](#def-shapiro-wilk-test), [`shapiro.test()`](https://rdrr.io/r/stats/shapiro.test.html), for normality

------------------------------------------------------------------------

### 3.4.1 Tests for equal variances across groups

> **NOTE:**
>
> **Definition 3.1 (Levene’s test)** Split the [residuals](#def-resid-fitted) into $G$ groups, usually by a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var), with $n_g$ residuals in group $g$ and $n$ in all. Let $\hat{\varepsilon}_{gi}$ be the $i$th residual in group $g$, and let ${{\bar{\hat{\varepsilon}}}_{g}}$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of group $g$. Take the [absolute value](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) of each residual’s [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) from its group mean:
>
> $$z_{gi} \stackrel{\text{def}}{=}\mathopen{}\left|\hat{\varepsilon}_{gi} - {{\bar{\hat{\varepsilon}}}_{g}}\right|\mathclose{}
> \tag{3.3}$$
>
> **Levene’s test** for equal [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) in the $G$ groups is the [one-way ANOVA](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) F-test applied to the $z_{gi}$ values [\[11\]](#ref-wikipedia_levene_test).

> **NOTE:**
>
> **Example 3.3 (Levene’s test for the `birthweight` interaction model)**
>
> We test whether the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) of the [`birthweight` interaction model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) is the same for girls and boys:
>
> Show R code
>
> ``` downlit
> diag_bw <-
>   broom::augment(bw_lm2, data = bw) |>
>   transmute(
>     sex,
>     resid_lm2 = .resid,
>     std_resid_lm2 = .std.resid
>   )
>
> levene_bw <-
>   diag_bw |>
>   mutate(
>     abs_dev = abs(resid_lm2 - mean(resid_lm2)),
>     .by = sex
>   )
>
> levene_tab <- lm(abs_dev ~ sex, data = levene_bw) |> anova()
> levene_tab
> ```
>
> The [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) absolute [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) is 156 grams for the boys and 134 grams for the girls. With $F = 0.44$ and $p = 0.51$, the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are compatible with equal residual variances.

> **NOTE:**
>
> **Definition 3.2 (Brown-Forsythe test)** The **Brown-Forsythe test** is [Levene’s test](#def-levene-test) with the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) $m_g$ of each group in place of the group mean ${{\bar{\hat{\varepsilon}}}_{g}}$ [\[12\]](#ref-brown1974robust), [\[13\]](#ref-wikipedia_brown_forsythe_test):
>
> $$z_{gi} \stackrel{\text{def}}{=}\mathopen{}\left|\hat{\varepsilon}_{gi} - m_g\right|\mathclose{}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.4 (Brown–Forsythe test for the `birthweight` interaction model)**
>
> We repeat the calculation of [Example 3.3](#exm-levene-test-bw) with the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) of each group:
>
> Show R code
>
> ``` downlit
> brown_forsythe_bw <-
>   diag_bw |>
>   mutate(
>     abs_dev = abs(resid_lm2 - median(resid_lm2)),
>     .by = sex
>   )
>
> bf_tab <- lm(abs_dev ~ sex, data = brown_forsythe_bw) |> anova()
> bf_tab
> ```
>
> The conclusion is the same as in [Example 3.3](#exm-levene-test-bw): $F = 0.33$ and $p = 0.57$, so the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are compatible with equal [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error).
>
> Two packages have this test ready-made: [`car::leveneTest()`](https://cran.r-project.org/web/packages/car/refman/car.html#leveneTest) and [`rstatix::levene_test()`](https://rpkgs.datanovia.com/rstatix/reference/levene_test.html). Both use the median unless you ask for the mean.

> **NOTE:**
>
> *Remark 3.3* (The F distribution is an approximation).
>
> Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) of equal variances, the $F$ [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) of [Levene’s test](#def-levene-test) and of the [Brown–Forsythe test](#def-brown-forsythe-test) is compared with an [F distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist):
>
> $$F = \frac{\text{MS}_{\text{between}}}{\text{MS}_{\text{within}}}
> \ \dot{\sim} \ F_{G-1, n-G}
> \tag{3.5}$$
>
> The F distribution is only an approximation, because the $z_{gi}$ values are neither [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) nor [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Small [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) suggest unequal [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error).
>
> The [Brown–Forsythe test](#def-brown-forsythe-test) is more robust than [Levene’s test](#def-levene-test): its p-values stay closer to correct when the outcomes in each group are not Gaussian [\[12\]](#ref-brown1974robust).

> **NOTE:**
>
> *Remark 3.4* (The Brown–Forsythe test as a two-sample t-test).
>
> For [simple linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr), Kutner et al. [\[14, pp. 116–117\]](#ref-kutner2005applied) split the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) into two groups, one with low values of the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) and one with high values, and apply the [pooled two-sample t-test](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-pooled-t-test) to the absolute [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) $z_{gi}$ from the group [medians](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median):
>
> $$t_{\text{BF}} \stackrel{\text{def}}{=}
> \frac{{{\bar{z}}_{1}} - {{\bar{z}}_{2}}}
> {s_p \sqrt{1/n_{1} + 1/n_{2}}}
> \tag{3.6}$$
>
> Here, ${{\bar{z}}_{1}}$ and ${{\bar{z}}_{2}}$ are the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the $z_{gi}$ values in the two groups, $s_p$ is their pooled [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), and $n_{1}$ and $n_{2}$ are the two group sizes. Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis), $t_{\text{BF}}$ has approximately a t distribution with $n_{1}+n_{2}-2$ degrees of freedom. Large $\mathopen{}\left|t_{\text{BF}}\right|\mathclose{}$ suggests nonconstant [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error).

> **NOTE:**
>
> **Definition 3.3 (Fligner–Killeen test)**
>
> Split the [residuals](#def-resid-fitted) into $G$ groups, with $n_g$ residuals in group $g$, as for [Levene’s test](#def-levene-test). Start with the absolute [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) $z_{gi}$ from the group [medians](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) ([Equation 3.4](#eq-brown-forsythe-deviations)). Sort all $n$ of them together, and let $\text{rank}_{gi}$ be the position of $z_{gi}$ in that order, where tied values share their average position. Turn each position into a score $u_{gi}$, using the [quantile function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) ${\Phi^{-1}}$ of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal):
>
> $$u_{gi} \stackrel{\text{def}}{=}{{\Phi}^{-1}\mathopen{}\left(\frac{1}{2}\mathopen{}\left(1 + \frac{\text{rank}_{gi}}{n+ 1}\right)\mathclose{}\right)\mathclose{}}
> \tag{3.7}$$
>
> Let ${{\bar{u}}_{g}}$ be the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) score in group $g$, and let ${\bar{u}}$ and $s_u^2$ be the mean and [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of all $n$ scores. The **Fligner–Killeen test** for equal [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) uses the [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) [\[15\]](#ref-conover1981comparative):
>
> $$\text{FK} \stackrel{\text{def}}{=}\frac{1}{s_u^2} \sum_{g=1}^{G} n_g {\mathopen{}\left({{\bar{u}}_{g}} - {\bar{u}}\right)\mathclose{}}^2
> \tag{3.8}$$

> **NOTE:**
>
> *Remark 3.5* (Reading the Fligner–Killeen statistic). Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) of equal variances, $\text{FK}$ has approximately a $\chi^{2}_{G-1}$ [distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist). Small [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) suggest [heteroskedasticity](https://morrison-lab.github.io/pds/variance-covariance.html#def-heterosked).

> **NOTE:**
>
> **Example 3.5 (Fligner–Killeen test for the `birthweight` interaction model)**
>
> We calculate [Equation 3.8](#eq-fligner-statistic) from the absolute [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) of [Example 3.4](#exm-brown-forsythe-bw), and compare it with [`fligner.test()`](https://rdrr.io/r/stats/fligner.test.html):
>
> Show R code
>
> ``` downlit
> fligner_scores <-
>   brown_forsythe_bw |>
>   mutate(score = qnorm((1 + rank(abs_dev) / (n() + 1)) / 2))
>
> group_scores <-
>   fligner_scores |>
>   summarize(n_g = n(), mean_g = mean(score), .by = sex)
>
> score_mean <- mean(fligner_scores$score)
> score_var <- var(fligner_scores$score)
> fk_stat <- sum(group_scores$n_g * (group_scores$mean_g - score_mean)^2) /
>   score_var
> round(fk_stat, 6)
> #> [1] 0.002396
>
> fligner_bw <- fligner.test(resid_lm2 ~ sex, data = diag_bw)
> fligner_bw
> #> 
> #>  Fligner-Killeen test of homogeneity of variances
> #> 
> #> data:  resid_lm2 by sex
> #> Fligner-Killeen:med chi-squared = 0.002396, df = 1, p-value = 0.961
> ```
>
> The two [statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) agree. With $p = 0.96$, the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are again compatible with equal [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error).

### 3.4.2 Breusch–Pagan test (variance changing with covariates)

The Fligner–Killeen and Levene tests compare residual [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) across the levels of a grouping variable. The [Breusch–Pagan test](#def-breusch-pagan) instead asks whether the error variance changes with the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) themselves, which can be continuous [\[16\]](#ref-breusch1979simple).

> **NOTE:**
>
> **Definition 3.4 (Auxiliary regression)** Let $\hat{\varepsilon}_1, \ldots, \hat{\varepsilon}_n$ be the [residuals](#def-resid-fitted) from a fitted [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), and let $z_i$ be a vector of $q$ covariates for observation $i$ (by default, the model’s own predictors, without the intercept).
>
> The **auxiliary regression** is the ordinary least-squares regression of the squared residuals $\hat{\varepsilon}_i^2$ on $z_i$, with an intercept; let $R^2_{\text{aux}}$ be its [coefficient of determination](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-r-squared).

> **NOTE:**
>
> **Definition 3.5 (Studentized Breusch–Pagan statistic)** With $R^2_{\text{aux}}$ the coefficient of determination of the auxiliary regression ([Definition 3.4](#def-auxiliary-regression)), the **studentized Breusch–Pagan statistic** [\[17\]](#ref-koenker1981note) is:
>
> $$\text{BP} \stackrel{\text{def}}{=}n R^2_{\text{aux}}
> \tag{3.9}$$

> **NOTE:**
>
> **Definition 3.6 (Original Breusch–Pagan statistic)** In contrast to [Equation 3.9](#eq-breusch-pagan-stat), the **original Breusch–Pagan statistic** [\[16\]](#ref-breusch1979simple) uses $\hat{\sigma}^2 \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat{\varepsilon}_i^2$ and regresses $g_i \stackrel{\text{def}}{=}\hat{\varepsilon}_i^2 / \hat{\sigma}^2$ on $z_i$; the statistic is half of that regression’s explained sum of squares.

> **NOTE:**
>
> **Theorem 3.1 (Null distribution of the Breusch–Pagan statistic)** Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the error variance is constant, ${\operatorname{Var}\mathopen{}\left(Y_i \mid z_i\right)\mathclose{}} = \sigma^2$ for every $i$, both versions of the Breusch–Pagan statistic are approximately $\chi^2_q$ in large samples. The original version also assumes Gaussian errors [\[16\]](#ref-breusch1979simple); the studentized version does not [\[17\]](#ref-koenker1981note).

The proof uses large-sample score-test theory, which is beyond the scope of these notes; see Breusch and Pagan [\[16\]](#ref-breusch1979simple) and Koenker [\[17\]](#ref-koenker1981note).

The null hypothesis concerns the errors, not the residuals: even when the error variance is constant, the residual variances differ with [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) ([Equation 2.24](#eq-var-resid-leverage)).

Large values of the statistic, and small [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value), suggest that the error variance changes with $z_i$.

> **NOTE:**
>
> **Example 3.6 (Breusch–Pagan test for the `birthweight` interaction model)**
>
> For the [`birthweight` interaction model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), $z_i$ holds sex, gestational age, and their [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction), so $q = 3$. We fit both auxiliary regressions by hand and compare the results with [`lmtest::bptest()`](https://rdrr.io/pkg/lmtest/man/bptest.html):
>
> Show R code
>
> ``` downlit
> bp_data <-
>   bw |>
>   mutate(
>     resid_sq = resid(bw_lm2)^2,
>     g = resid_sq / mean(resid_sq)
>   )
>
> bp_n <- nobs(bw_lm2)
>
> bp_aux <- lm(resid_sq ~ sex + age + sex:age, data = bp_data)
> bp_r2 <- summary(bp_aux)$r.squared
> bp_stat <- bp_n * bp_r2
> bp_p <- pchisq(bp_stat, df = 3, lower.tail = FALSE)
>
> bp_aux_g <- lm(g ~ sex + age + sex:age, data = bp_data)
> bp_ess <- sum((fitted(bp_aux_g) - mean(bp_data$g))^2)
> bp_orig <- bp_ess / 2
> bp_orig_p <- pchisq(bp_orig, df = 3, lower.tail = FALSE)
>
> lmtest::bptest(bw_lm2)
> #> 
> #>  studentized Breusch-Pagan test
> #> 
> #> data:  bw_lm2
> #> BP = 2.504, df = 3, p-value = 0.475
> lmtest::bptest(bw_lm2, studentize = FALSE)
> #> 
> #>  Breusch-Pagan test
> #> 
> #> data:  bw_lm2
> #> BP = 0.8871, df = 3, p-value = 0.829
> ```
>
> By [Definition 3.5](#def-breusch-pagan), the studentized statistic is:
>
> $$\begin{aligned}
> \text{BP}
> &\stackrel{\text{def}}{=}n R^2_{\text{aux}}
> && \text{(definition of the studentized statistic)}
> \\
> &= 24 \times 0.10435
> && \text{(substitute } n \text{ and } R^2_{\text{aux}}\text{)}
> \\
> &\approx 2.504
> && \text{(arithmetic)}
> \end{aligned}
> \tag{3.10}$$
>
> and the original statistic is:
>
> $$\begin{aligned}
> \text{BP}_{\text{orig}}
> &\stackrel{\text{def}}{=}\tfrac{1}{2} \text{ESS}_g
> && \text{(definition of the original statistic)}
> \\
> &= \tfrac{1}{2} \times 1.7742
> && \text{(substitute the explained sum of squares)}
> \\
> &\approx 0.887
> && \text{(arithmetic)}
> \end{aligned}
> \tag{3.11}$$
>
> Comparing each value with a $\chi^2_3$ distribution ([Theorem 3.1](#thm-breusch-pagan-null)) gives $p \approx 0.47$ for the studentized statistic and $p \approx 0.83$ for the original statistic, which match `bptest()`. Neither test gives evidence that the error [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) changes with sex or gestational age. The two statistics are far apart, because they divide the same explained [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) by different numbers:
>
> - **Original statistic:** it divides by 2, which is the variance of $\varepsilon_i^2 / \sigma^2$ when the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) are [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), and so the variance that $g_i$ approaches in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) under Gaussian errors.
> - **Studentized statistic:** it divides by the mean squared [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) of the $g_i$ values (their variance, with the number of babies as divisor), which here is about 0.71.
>
> A non-significant result from only 24 babies is weak evidence that the variance is constant, so we would still look at the residual plots.

------------------------------------------------------------------------

### 3.4.3 Test for normality of standardized residuals

> **NOTE:**
>
> **Definition 3.7 (Shapiro-Wilk test)** Sort the [standardized residuals](#def-stred) from the smallest, ${\hat{\varepsilon}'{}}_{(1)}$, to the largest, ${\hat{\varepsilon}'{}}_{(n)}$. The **Shapiro-Wilk test** for normality uses the [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) [\[18\]](#ref-shapiro1965analysis), [\[19\]](#ref-wikipedia_shapiro_wilk_test): $$W \stackrel{\text{def}}{=}
> \frac{\mathopen{}\left(\sum_{i=1}^na_i {\hat{\varepsilon}'{}}_{(i)}\right)\mathclose{}^2}{\sum_{i=1}^n{\mathopen{}\left({\hat{\varepsilon}'{}}_i - {\bar{{\hat{\varepsilon}'{}}}}\right)\mathclose{}}^2}, % <!-- check-index-parens: allow: an order statistic --> <!-- check-macro-expansions: allow: weights times order statistics, not entries of a generic matrix -->
> \tag{3.12}$$ where $a_i$ are constants from normal-order-statistic moments, and ${\bar{{\hat{\varepsilon}'{}}}}$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the standardized residuals.

> **NOTE:**
>
> *Remark 3.6* (Reading the Shapiro–Wilk statistic).
>
> The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) uses the ordered [standardized residuals](#def-stred) ${\hat{\varepsilon}'{}}_{(i)}$, while the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) uses the original (unordered) standardized residuals.
>
> If the standardized residuals are [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), $W$ tends to be close to 1. Small $W$ (and small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value)) indicates departure from normality.

> **NOTE:**
>
> **Example 3.7 (Shapiro–Wilk test for the `birthweight` interaction model)**
>
> We test whether the [standardized residuals](#def-stred) of the [`birthweight` interaction model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) are [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal):
>
> Show R code
>
> ``` downlit
> shapiro_bw <- shapiro.test(diag_bw$std_resid_lm2)
> shapiro_bw
> #> 
> #>  Shapiro-Wilk normality test
> #> 
> #> data:  diag_bw$std_resid_lm2
> #> W = 0.9187, p-value = 0.0548
> ```
>
> Here $W = 0.919$ and $p = 0.055$. If the standardized residuals came from a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), $W$ would be this small or smaller about 5.5% of the time. That result is close to the usual 5% cutoff, so it is worth looking at the shape of the [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) ([Figure 3.9 (c)](#fig-qqplot-autoplot)).

------------------------------------------------------------------------

### 3.4.4 Tests and plots together

[Table 3.2](#tbl-formal-tests-bw) puts four of the tests side by side. For each of them, a small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is evidence against the corresponding model assumption.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> tibble::tribble(
>   ~Test, ~Statistic, ~`p-value`,
>   "Levene: equal variance by sex", levene_F, levene_p,
>   "Brown--Forsythe: equal variance by sex", bf_F, bf_p,
>   "Fligner--Killeen: equal variance by sex",
>   fligner_bw$statistic, fligner_bw$p.value,
>   "Shapiro--Wilk: normality of standardized residuals",
>   shapiro_bw$statistic, shapiro_bw$p.value
> ) |>
>   knitr::kable(digits = 3)
> ```
>
> | Test                                              | Statistic | p-value |
> |:--------------------------------------------------|----------:|--------:|
> | Levene: equal variance by sex                     |     0.440 |   0.514 |
> | Brown–Forsythe: equal variance by sex             |     0.326 |   0.574 |
> | Fligner–Killeen: equal variance by sex            |     0.002 |   0.961 |
> | Shapiro–Wilk: normality of standardized residuals |     0.919 |   0.055 |
>
> Table 3.2: Four tests of the [residuals](#def-resid-fitted) of the [`birthweight` interaction model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) (24 babies).

> **NOTE:**
>
> *Remark 3.7* (Use tests and plots together). Compared with visual diagnostics:
>
> - Fligner–Killeen / Levene summarizes the same heteroskedasticity signal that we inspect in residuals-vs-fitted ([Figure 3.12](#fig-bw_lm2-resid-vs-fitted)) and scale-location ([Figure 3.20](#fig-bw-scale-loc)) plots.
> - Shapiro–Wilk summarizes the same normality signal that we inspect in [QQ plots](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) ([Figure 3.9 (c)](#fig-qqplot-autoplot)) and standardized-residual [histograms](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) ([Figure 3.3](#fig-marg-stresd)).
> - Use tests and plots together: the tests provide a single numerical summary, while the plots show the shape and practical size of departures.

> **NOTE:**
>
> *Remark 3.8* (Do not decide from a normality test alone). A normality [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) often misses a departure in a small [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), where normality matters most. It often rejects normality for a small departure in a large sample, where [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and other tests are less sensitive to one [\[3, p. 117\]](#ref-vittinghoff2e). For this reason, Vittinghoff and coauthors advise against these tests. They recommend that we judge a departure from the plots, in light of the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). [Example 3.8](#exm-normality-test-sample-size) shows how the sample size changes a test’s answer.

> **NOTE:**
>
> **Example 3.8 (The same skewed errors usually pass a normality test in small samples and fail it in large ones)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) whose [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) is 2. The [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) follow a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with shape 4, shifted to have [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0. It has a longer right tail than left tail, so the errors are never [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal). This [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is the same at every [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). We fit the model by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols).
>
> In each data set we ask two questions:
>
> - Does the [Shapiro–Wilk test](#def-shapiro-wilk-test) of the [standardized residuals](#def-stred) reject normality at the 5% [level](https://morrison-lab.github.io/sds/inference.html#def-significance-level)?
> - Does the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) contain the true slope?
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > true_slope <- 2
> >
> > simulate_normality_test <- function(n_obs) {
> >   x <- rexp(n_obs)
> >   # A gamma variable with shape 4 has mean 4.
> >   error <- rgamma(n_obs, shape = 4) - 4
> >   y <- true_slope * x + error
> >   fit <- lm(y ~ x)
> >   std_resid <- rstandard(fit)
> >   residual_test <- shapiro.test(std_resid)
> >   limits <- confint(fit, "x")
> >   tibble::tibble(
> >     n_obs = n_obs,
> >     rejected = residual_test$p.value < 0.05,
> >     covered = limits[1] < true_slope & true_slope < limits[2]
> >   )
> > }
> >
> > set.seed(1)
> > n_data_sets <- 1000
> > sample_sizes <- c(10, 50, 200, 1000)
> > normality_simulation <- sample_sizes |>
> >   rep(each = n_data_sets) |>
> >   purrr::map(simulate_normality_test) |>
> >   purrr::list_rbind() |>
> >   dplyr::summarize(
> >     rejected = 100 * mean(rejected),
> >     covered = 100 * mean(covered),
> >     .by = n_obs
> >   )
> >
> > normality_simulation |>
> >   dplyr::rename(
> >     `Sample size` = n_obs,
> >     `Test rejects (%)` = rejected,
> >     `Interval contains slope (%)` = covered
> >   ) |>
> >   knitr::kable(digits = 0)
> > ```
> >
> > | Sample size | Test rejects (%) | Interval contains slope (%) |
> > |------------:|-----------------:|----------------------------:|
> > |          10 |                8 |                          94 |
> > |          50 |               64 |                          95 |
> > |         200 |              100 |                          94 |
> > |        1000 |              100 |                          95 |
> >
> > Table 3.3: How often the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) rejects normality, and how often the [interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) contains the true [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope), in 1000 simulated [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of each size.
>
> [Table 3.3](#tbl-normality-test-sample-size) shows that the answer of the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) depends on the sample size:
>
> - **10 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):** the test rejects normality in 8% of the data sets. A large [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) here does not show that the errors are Gaussian.
> - **200 observations:** the test rejects normality in 100% of the data sets. A small p-value here does not show that the [interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is wrong: the interval contains the true slope in 94% of the data sets.

## 3.5 Conditional distributions of residuals

If our [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) is correct, the [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$ and [standardized residuals](#def-stred) ${\hat{\varepsilon}'{}}_i$ should have:

- an approximately [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal)
- a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of 0
- a nearly [constant variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked):
  - The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\varepsilon}_i$ is exactly $\sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{}$, as [Equation 2.24](#eq-var-resid-leverage) says. It is close to $\sigma^2$ when the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) is small.
  - The variance of ${\hat{\varepsilon}'{}}_i$ is approximately 1.

The mean and variance should follow this pattern at *every* value of the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

For the covariate vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathopen{}\left(x_1, \ldots, x_p\right)\mathclose{}$, the model’s [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) is:

$${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \beta_{0} + \sum_{j=1}^{p} \beta_{j} x_j
\tag{3.13}$$

If this [formula](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) is wrong, the residuals might have a nonzero mean at some values of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

Whether or not the formula is right, the variance of the residuals might not be the same at every value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

### 3.5.1 Residuals versus fitted values

To look for these issues, we can plot the [residuals](#def-resid-fitted) $\hat{\varepsilon}_i$ against the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i$ ([Figure 3.12](#fig-bw_lm2-resid-vs-fitted)).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(bw_lm2, which = 1, ncol = 1) |> print()
> ```
>
> [![Scatter plot of residuals against fitted values with a dashed line at 0 and a blue smooth curve. The curve wanders between about -55 and 50 grams with no steady trend.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-35-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-35-1.png "Figure 3.12: birthweight model: residuals versus fitted values")
>
> Figure 3.12: `birthweight` [model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact): [residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)

If the model is correct, the blue line should stay horizontal and close to 0, and the cloud of dots should have the same vertical spread at every [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value).

If the blue line is not horizontal, we probably need to change the [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) in [Equation 3.13](#eq-resid-mean-function).

If the vertical spread changes with the fitted value, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is probably not [constant](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked).

### 3.5.2 Example: PLOS Medicine title length data

Adapted from Dobson and Barnett [\[1, p. 138\]](#ref-dobson4e).

In [Figure 3.13](#fig-plos), articles with more authors tend to have longer titles, and the increase levels off as the number of authors grows. Title lengths vary widely among articles with the same number of authors.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> data(PLOS, package = "dobson")
> library(ggplot2)
> legend_guide <- guide_legend(ncol = 2)
> # the figures of the fitted curves add layers to `fig1`
> fig1 <-
>   PLOS |>
>   ggplot() +
>   aes(x = authors, y = nchar) +
>   geom_point() +
>   theme(legend.position = "bottom") +
>   labs(
>     x = "Number of authors",
>     y = "Title length (characters)",
>     col = ""
>   ) +
>   guides(col = legend_guide)
> fig1
> ```
>
> [![Scatter plot of title length against number of authors, from 1 to 30. Titles run from about 25 to 230 characters. Titles tend to be longer for articles with more authors, with wide scatter at every number of authors.](linear-model-diagnostics_files/figure-revealjs/plos-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-plot-1.png "Figure 3.13: Title length versus number of authors for articles in PLOS Medicine")
>
> Figure 3.13: Title length versus number of authors for articles in *PLOS Medicine*

------------------------------------------------------------------------

#### Linear fit

Show R code

``` downlit
lm_PLOS_linear <- lm(nchar ~ authors, data = PLOS)
coef(lm_PLOS_linear)
#> (Intercept)     authors 
#>    96.10605     2.18258
```

In [Figure 3.14](#fig-plos-lm), the [fitted line](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) ([Figure 3.14 (a)](#fig-plos-lm-fit)) rises at a constant [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), but the smooth curve through the [residuals](#def-resid-fitted) ([Figure 3.14 (b)](#fig-plos-lm-resid)) is arched: it is below zero at the smallest and largest [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) and above zero in between. This arch suggests that mean title length is not a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of the number of authors.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> fig2 <-
>   fig1 +
>   geom_smooth(
>     method = "lm",
>     fullrange = TRUE,
>     formula = y ~ x,
>     aes(col = "lm(y ~ x)")
>   )
> fig2
> ```
>
> [![Scatter plot of title length against number of authors with a straight fitted line, which rises from about 100 characters at 1 author to about 160 at 30 authors.](linear-model-diagnostics_files/figure-revealjs/plos-lm-fit-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-fit-plot-1.png "Figure 3.14 (a): Title lengths and fitted line")
>
> \(a\) Title lengths and [fitted line](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model)
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> autoplot(lm_PLOS_linear, which = 1, ncol = 1)
> ```
>
> [![Scatter plot of residuals against fitted values with an arched smooth curve. The curve starts near -20, rises to about 7, and falls to about -24 at the largest fitted values.](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid-plot-1.png "Figure 3.14 (b): Residuals versus fitted values")
>
> \(b\) [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
>
> Figure 3.14: Linear model for title length in the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

------------------------------------------------------------------------

#### Quadratic fit

Show R code

``` downlit
lm_PLOS_quad <- lm(nchar ~ authors + I(authors^2), data = PLOS)
coef(lm_PLOS_quad)
#>  (Intercept)      authors I(authors^2) 
#>    81.404444     6.065792    -0.153746
```

[Figure 3.15](#fig-plos-lm-quad) adds the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) fit. The quadratic curve ([Figure 3.15 (a)](#fig-plos-lm-quad-fit)) rises, peaks, and then declines at the largest numbers of authors. The smooth curve through its [residuals](#def-resid-fitted) ([Figure 3.15 (b)](#fig-plos-lm-quad-resid)) is close to zero except at the ends.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> fig3 <-
>   fig2 +
>   geom_smooth(
>     method = "lm",
>     fullrange = TRUE,
>     formula = y ~ x + I(x^2),
>     aes(col = "lm(y ~ x + I(x^2))")
>   )
> fig3
> ```
>
> [![Scatter plot of title length against number of authors with the straight line and a quadratic curve. The quadratic curve rises from about 87 characters, peaks near 140 at about 20 authors, and falls to about 125 at 30 authors.](linear-model-diagnostics_files/figure-revealjs/plos-lm-quad-fit-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-quad-fit-plot-1.png "Figure 3.15 (a): Title lengths and fitted curves")
>
> \(a\) Title lengths and [fitted curves](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model)
>
> Show R code
>
> ``` downlit
> autoplot(lm_PLOS_quad, which = 1, ncol = 1)
> ```
>
> [![Scatter plot of residuals against fitted values. The smooth curve is nearly flat: it starts near -10, rises just above 0, and ends near -7.](linear-model-diagnostics_files/figure-revealjs/plos-lm-quad-resid-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-quad-resid-plot-1.png "Figure 3.15 (b): Residuals versus fitted values")
>
> \(b\) [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
>
> Figure 3.15: [Quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) model for title length in the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

------------------------------------------------------------------------

#### Linear versus quadratic fits

[Figure 3.16](#fig-plos-lm-resid2) puts the two [residual](#def-resid-fitted) plots side by side. The arch in the linear model’s smooth curve ([Figure 3.16 (a)](#fig-plos-lm-resid2-linear)) is much flatter for the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) model ([Figure 3.16 (b)](#fig-plos-lm-resid2-quad)), although that curve still falls below zero at both ends.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(lm_PLOS_linear, which = 1, ncol = 1)
> ```
>
> [![Residuals of the linear model against fitted values. The smooth curve is arched, from about -20 up to 7 and down to -24.](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid2-linear-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid2-linear-plot-1.png "Figure 3.16 (a): Linear model")
>
> \(a\) Linear model
>
> Show R code
>
> ``` downlit
> autoplot(lm_PLOS_quad, which = 1, ncol = 1)
> ```
>
> [![Residuals of the quadratic model against fitted values. The smooth curve is nearly flat, from about -10 up to just above 0 and down to -7.](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid2-quad-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-resid2-quad-plot-1.png "Figure 3.16 (b): Quadratic model")
>
> \(b\) [Quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) model
>
> Figure 3.16: [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for the linear and [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) models of the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

------------------------------------------------------------------------

#### Cubic fit

Show R code

``` downlit
lm_PLOS_cub <- lm(
  nchar ~ authors + I(authors^2) + I(authors^3),
  data = PLOS
)
coef(lm_PLOS_cub)
#>  (Intercept)      authors I(authors^2) I(authors^3) 
#>  72.11991822  10.21225883  -0.54990885   0.00943754
```

In [Figure 3.17](#fig-plos-lm-cubic), the [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) curve ([Figure 3.17 (a)](#fig-plos-lm-cubic-fit)) rises, stays nearly flat, and then turns upward at the largest numbers of authors. The smooth curve through its [residuals](#def-resid-fitted) ([Figure 3.17 (b)](#fig-plos-lm-cubic-resid)) stays close to zero.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> fig4 <-
>   fig3 +
>   geom_smooth(
>     method = "lm",
>     fullrange = TRUE,
>     formula = y ~ x + I(x^2) + I(x^3),
>     aes(col = "lm(y ~ x + I(x^2) + I(x^3))")
>   )
> fig4
> ```
>
> [![Scatter plot of title length against number of authors with the linear, quadratic, and cubic fits. The cubic curve rises to about 133 characters near 14 authors, stays nearly flat, and turns upward near 30 authors.](linear-model-diagnostics_files/figure-revealjs/plos-lm-cubic-fit-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-cubic-fit-plot-1.png "Figure 3.17 (a): Title lengths and fitted curves")
>
> \(a\) Title lengths and [fitted curves](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model)
>
> Show R code
>
> ``` downlit
> autoplot(lm_PLOS_cub, which = 1, ncol = 1)
> ```
>
> [![Scatter plot of residuals against fitted values. The smooth curve stays within about 7 characters of 0.](linear-model-diagnostics_files/figure-revealjs/plos-lm-cubic-resid-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-lm-cubic-resid-plot-1.png "Figure 3.17 (b): Residuals versus fitted values")
>
> \(b\) [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
>
> Figure 3.17: [Cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) model for title length in the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

------------------------------------------------------------------------

#### Logarithmic fit

Show R code

``` downlit
lm_PLOS_log <- lm(nchar ~ log(authors), data = PLOS)
coef(lm_PLOS_log)
#>  (Intercept) log(authors) 
#>      78.8303      19.9305
```

In [Figure 3.18](#fig-plos-log), the [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) curve ([Figure 3.18 (a)](#fig-plos-log-fit)) rises quickly at first and then more and more slowly. Unlike the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) and [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) curves, it never changes direction. The smooth curve through its [residuals](#def-resid-fitted) ([Figure 3.18 (b)](#fig-plos-log-resid)) is close to zero, falling slightly below zero at both ends.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> fig5 <-
>   fig4 +
>   geom_smooth(
>     method = "lm",
>     fullrange = TRUE,
>     formula = y ~ log(x),
>     aes(col = "lm(y ~ log(x))")
>   )
> fig5
> ```
>
> [![Scatter plot of title length against number of authors with the linear, quadratic, cubic, and logarithmic fits. The logarithmic curve rises quickly for the first few authors and then flattens, reaching about 147 characters at 30 authors.](linear-model-diagnostics_files/figure-revealjs/plos-log-fit-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-log-fit-plot-1.png "Figure 3.18 (a): Title lengths and fitted curves")
>
> \(a\) Title lengths and [fitted curves](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model)
>
> Show R code
>
> ``` downlit
> autoplot(lm_PLOS_log, which = 1, ncol = 1)
> ```
>
> [![Scatter plot of residuals against fitted values. The smooth curve is nearly flat, starts near -7, and ends near -9.](linear-model-diagnostics_files/figure-revealjs/plos-log-resid-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-log-resid-plot-1.png "Figure 3.18 (b): Residuals versus fitted values")
>
> \(b\) [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
>
> Figure 3.18: [Logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) model for title length in the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

------------------------------------------------------------------------

#### Model selection

[Table 3.4](#tbl-plos-lin-quad-anova) compares the linear and [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) fits.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> anova(lm_PLOS_linear, lm_PLOS_quad) |>
>   tibble::as_tibble() |>
>   dplyr::mutate(`Pr(>F)` = scales::pvalue(`Pr(>F)`)) |>
>   knitr::kable(digits = 3)
> ```
>
> | Res.Df |    RSS |  Df | Sum of Sq |      F | Pr(\>F) |
> |-------:|-------:|----:|----------:|-------:|:--------|
> |    876 | 947502 |  NA |        NA |     NA | NA      |
> |    875 | 880950 |   1 |   66551.6 | 66.102 | \<0.001 |
>
> Table 3.4: [Partial F-test](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) of the [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) (row 1) against the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) model, for [predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) title length in PLOS Medicine articles. The first model has no [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests), so its last four cells are `NA`.

[Table 3.5](#tbl-plos-quad-cub-anova) compares the quadratic and [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) fits.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> anova(lm_PLOS_quad, lm_PLOS_cub) |>
>   tibble::as_tibble() |>
>   dplyr::mutate(`Pr(>F)` = scales::pvalue(`Pr(>F)`)) |>
>   knitr::kable(digits = 3)
> ```
>
> | Res.Df |    RSS |  Df | Sum of Sq |      F | Pr(\>F) |
> |-------:|-------:|----:|----------:|-------:|:--------|
> |    875 | 880950 |  NA |        NA |     NA | NA      |
> |    874 | 865933 |   1 |   15017.5 | 15.157 | \<0.001 |
>
> Table 3.5: [Partial F-test](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) of the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) model (row 1) against the [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) model, for [predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) title length in PLOS Medicine articles. The first model has no [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests), so its last four cells are `NA`.

------------------------------------------------------------------------

[Table 3.6](#tbl-plos-aic-bic) compares all four fits. The [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) fit has the smallest [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and the smallest [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), so both criteria choose it. It has fewer [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) than the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) and [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) fits, so its [penalty](../chapters/linear-models-fit-and-selection.llms.md#tbl-aic-bic) is smaller, and its [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is also larger than theirs.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plos_fits <- list(
>   linear = lm_PLOS_linear,
>   quadratic = lm_PLOS_quad,
>   cubic = lm_PLOS_cub,
>   logarithmic = lm_PLOS_log
> )
> plos_loglik <- purrr::map_dbl(plos_fits, stats::logLik)
> plos_aic <- purrr::map_dbl(plos_fits, stats::AIC)
> plos_bic <- purrr::map_dbl(plos_fits, stats::BIC)
> plos_models <- names(plos_fits)
> plos_criteria <- tibble::tibble(
>   model = plos_models,
>   `log-likelihood` = plos_loglik,
>   AIC = plos_aic,
>   BIC = plos_bic
> )
> knitr::kable(plos_criteria, digits = 1)
> ```
>
> | model       | log-likelihood |    AIC |    BIC |
> |:------------|---------------:|-------:|-------:|
> | linear      |        -4311.8 | 8629.6 | 8643.9 |
> | quadratic   |        -4279.8 | 8567.6 | 8586.7 |
> | cubic       |        -4272.3 | 8554.5 | 8578.4 |
> | logarithmic |        -4268.8 | 8543.6 | 8558.0 |
>
> Table 3.6: [Maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) of four models for title length in PLOS Medicine articles

------------------------------------------------------------------------

#### Extrapolation is dangerous

[Figure 3.19](#fig-plos-multifit) extends all four fits past the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), which stop at 30 authors. Beyond that number, the fits disagree sharply: the [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) curve climbs steeply, and the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) curve falls below zero, which is impossible for a title length. The linear and logarithmic fits change much more gradually.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> fig_all <- fig5 +
>   xlim(1, 60)
> fig_all
> ```
>
> [![Title lengths and four fits extended from 30 to 60 authors. At 60 authors, the cubic curve is above 700 characters, the quadratic curve is below 0, and the linear and logarithmic fits are near 230 and 160.](linear-model-diagnostics_files/figure-revealjs/plos-multifit-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/plos-multifit-plot-1.png "Figure 3.19: Linear, quadratic, cubic, and logarithmic models for title length in the PLOS Medicine data, extended to 60 authors")
>
> Figure 3.19: Linear, [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial), [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial), and [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) models for title length in the *PLOS Medicine* [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), extended to 60 authors

### 3.5.3 Scale-location plot

> **NOTE:**
>
> **Definition 3.8 (Scale-location plot)** A **scale-location plot** graphs $\sqrt{\mathopen{}\left|{\hat{\varepsilon}'{}}_i\right|\mathclose{}}$, the square root of the absolute value of each [standardized residual](#def-stred), against the corresponding [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat y_i$.

Taking the absolute value folds the negative [residuals](#def-resid-fitted) onto the positive ones, so the height of the cloud of points tracks the spread of the residuals instead of their sign. Taking the square root then shrinks the large values of $\mathopen{}\left|{\hat{\varepsilon}'{}}_i\right|\mathclose{}$, which makes the cloud less skewed.

> **NOTE:**
>
> **Example 3.9 (Scale-location plot for the `birthweight` model)** [Figure 3.20](#fig-bw-scale-loc) shows the [scale-location plot](#def-scale-location-plot) for the `birthweight` [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > autoplot(bw_lm2, which = 3, ncol = 1) |> print()
> > ```
> >
> > [![Scatter plot of the square root of the absolute standardized residuals against fitted values, with a blue smooth curve. The curve stays between about 0.8 and 1.1.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-40-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-40-1.png "Figure 3.20: Scale-location plot of birthweight data")
> >
> > Figure 3.20: Scale-location plot of `birthweight` data
>
> The blue trend line is roughly flat, so this plot shows no clear sign that the residual [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) changes with the fitted value.

> **NOTE:**
>
> **Example 3.10 (Scale-location plot for the HERS model)** [Figure 3.21](#fig-hers-scale-loc) shows the [scale-location plot](#def-scale-location-plot) for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) ([Figure 1.2 (b)](#fig-hers-with-intercept)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > autoplot(hers_lm_diag, which = 3, ncol = 1) |> print()
> > ```
> >
> > [![Scale-location plot. Most points form a dense vertical band at fitted values between about 143 and 147, and the rest are spread from about 136 to 166. The blue trend line stays between about 0.77 and 0.88 across the whole range.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-41-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-41-1.png "Figure 3.21: Scale-location plot for the HERS model")
> >
> > Figure 3.21: [Scale-location plot](#def-scale-location-plot) for the HERS model
>
> The blue trend line stays near 0.8 across the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), so this plot also shows no clear sign of non-constant [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance).

Unlike the residuals-versus-fitted plot ([Figure 3.12](#fig-bw_lm2-resid-vs-fitted)), the blue line in a scale-location plot doesn’t need to be near 0, but it should be flat. How high it should be depends on the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [standardized residuals](#def-stred).

> **NOTE:**
>
> **Theorem 3.2 (The mean square root of the absolute value of a standard Gaussian variable has a closed form)** Let $Z$ have the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), and let $\Gamma$ be the [gamma function](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-gamma-function). Then the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $\sqrt{\mathopen{}\left|Z\right|\mathclose{}}$ is:
>
> $${\mathbb{E}\mathopen{}\left[\sqrt{\mathopen{}\left|Z\right|\mathclose{}}\right]\mathclose{}} = \frac{2^{1/4} \, \Gamma\mathopen{}\left(3/4\right)\mathclose{}}{\sqrt{\pi}}
> \tag{3.14}$$

> **NOTE:**
>
> *Proof*. First, we express the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) as an [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) over positive values:
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[\sqrt{\mathopen{}\left|Z\right|\mathclose{}}\right]\mathclose{}}
> \\
> &= \int_{z=-\infty}^{\infty} \sqrt{\mathopen{}\left|z\right|\mathclose{}} \cdot\frac{1}{\sqrt{2\pi}} {\operatorname{exp}\mathopen{}\left\{-\frac{z^2}{2}\right\}\mathclose{}} dz
> \\ &\quad \text{(law of the unconscious statistician)}
> \\
> &= 2 \int_{z=0}^{\infty} \sqrt{z} \cdot\frac{1}{\sqrt{2\pi}} {\operatorname{exp}\mathopen{}\left\{-\frac{z^2}{2}\right\}\mathclose{}} dz
> \\ &\quad \text{(the integrand is an even function)}
> \\
> &= \frac{2}{\sqrt{2\pi}} \int_{z=0}^{\infty} \sqrt{z} \, {\operatorname{exp}\mathopen{}\left\{-\frac{z^2}{2}\right\}\mathclose{}} dz
> \\ &\quad \text{(move the constant out of the integral)}
> \end{aligned}
> \tag{3.15}$$
>
> This [derivation](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-derivation) uses [the law of the unconscious statistician](https://morrison-lab.github.io/pds/expectation.html#thm-lotus) and the [integral of an even function](https://morrison-lab.github.io/mds/calculus-ftc.html#thm-integral-even-function).
>
> Next, we [substitute](https://morrison-lab.github.io/mds/algebra-basics.html#thm-substitution) $u = z^2 / 2$ in the remaining integral. For $z > 0$, this substitution gives $z = (2u)^{1/2}$ and $dz = (2u)^{-1/2} \, du$:
>
> $$\begin{aligned}
> &\int_{z=0}^{\infty} \sqrt{z} \, {\operatorname{exp}\mathopen{}\left\{-\frac{z^2}{2}\right\}\mathclose{}} dz
> \\
> &= \int_{u=0}^{\infty} (2u)^{1/4} \, {\operatorname{exp}\mathopen{}\left\{-u\right\}\mathclose{}} \, (2u)^{-1/2} \, du
> \\ &\quad \text{(substitute)}
> \\
> &= \int_{u=0}^{\infty} (2u)^{-1/4} \, {\operatorname{exp}\mathopen{}\left\{-u\right\}\mathclose{}} \, du
> \\ &\quad \text{(add the exponents)}
> \\
> &= 2^{-1/4} \int_{u=0}^{\infty} u^{-1/4} \, {\operatorname{exp}\mathopen{}\left\{-u\right\}\mathclose{}} \, du
> \\ &\quad \text{(move the constant out of the integral)}
> \\
> &= 2^{-1/4} \, \Gamma\mathopen{}\left(3/4\right)\mathclose{}
> \\ &\quad \text{(definition of the gamma function)}
> \end{aligned}
> \tag{3.16}$$
>
> Finally, we combine [Equation 3.15](#eq-mean-root-abs-gaussian-half) and [Equation 3.16](#eq-mean-root-abs-gaussian-substitution):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\sqrt{\mathopen{}\left|Z\right|\mathclose{}}\right]\mathclose{}}
> &= \frac{2}{\sqrt{2\pi}} \cdot 2^{-1/4} \, \Gamma\mathopen{}\left(3/4\right)\mathclose{}
> && \text{(substitute the integral)}
> \\
> &= \frac{2^{1/2}}{\sqrt{\pi}} \cdot 2^{-1/4} \, \Gamma\mathopen{}\left(3/4\right)\mathclose{}
> && \text{(divide 2 by } \sqrt{2} \text{)}
> \\
> &= \frac{2^{1/4} \, \Gamma\mathopen{}\left(3/4\right)\mathclose{}}{\sqrt{\pi}}
> && \text{(add the exponents)}
> \end{aligned}
> \tag{3.17}$$

> **NOTE:**
>
> **Example 3.11 (Height of the line in a scale-location plot)**
>
> Show R code
>
> ``` downlit
> line_height <- gamma(3 / 4) * 2^(1 / 4) / sqrt(pi)
> line_height
> #> [1] 0.822179
> ```
>
> If the [standardized residuals](#def-stred) have the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), [Theorem 3.2](#thm-mean-root-abs-gaussian) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the plotted values. So the line should be near 0.82.

If the line trends upward or downward, the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) $\sigma^2$ might not be constant. In a residuals-versus-fitted plot, the same problem shows up as a funnel shape. Transforming the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ (for example, with ${\operatorname{log}\mathopen{}\left\{Y\right\}\mathclose{}}$ or $\sqrt{Y}$) or using a model that allows non-constant variance can help [\[20, Sec. 3.3.3\]](#ref-james2021islr2e).

> **NOTE:**
>
> **Example 3.12 (Scale-location plot when the variance is not constant)** [Figure 3.22](#fig-scale-loc-hetero) shows a scale-location plot for simulated data whose residual [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) grows in proportion to the mean. The blue line slopes clearly upward, which is the pattern that signals non-constant variance.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(1)
> > sim_hetero <- tibble::tibble(
> >   x = runif(200, min = 1, max = 10),
> >   y = rnorm(200, mean = 2 * x, sd = 0.5 * x)
> > )
> > lm(y ~ x, data = sim_hetero) |>
> >   autoplot(which = 3, ncol = 1) |>
> >   print()
> > ```
> >
> > [![Scatter plot of the square root of the absolute standardized residuals against fitted values, with a blue smooth curve. The curve rises steadily from about 0.4 to 1.05.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-42-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-42-1.png "Figure 3.22: Scale-location plot for simulated data with non-constant variance")
> >
> > Figure 3.22: Scale-location plot for simulated data with non-constant variance

### 3.5.4 Residuals versus leverage

> **NOTE:**
>
> **Definition 3.9 (Residuals-versus-leverage plot)**
>
> A **residuals-versus-leverage plot** is a [scatterplot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) with one [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation): the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii}$ on the horizontal axis and the [standardized residual](#def-stred) ${\hat{\varepsilon}'{}}_i$ on the vertical axis [\[8\]](#ref-wiktionary_plot):
>
> $$\mathopen{}\left(h_{ii}, {\hat{\varepsilon}'{}}_i\right)\mathclose{}, \quad i = 1, \ldots, n
> \tag{3.18}$$

> **NOTE:**
>
> **Example 3.13 (One point of a residuals-versus-leverage plot)**
>
> In the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the first baby (a girl born at 36 weeks) has [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{11} = 0.29$ and [standardized residual](#def-stred) ${\hat{\varepsilon}'{}}_1 = 1.16$. So its [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) in the [residuals-versus-leverage plot](#def-resid-vs-leverage-plot) is $(0.29, 1.16)$.

[Leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) says how unusual the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ of an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are. An observation with unusual covariate values can pull the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line toward itself. So we look at the right side of [Figure 3.23](#fig-bw_lm2_resid-vs-leverage) for large [standardized residuals](#def-stred). [Remark 4.2](#rem-outlier-actions) says what to do with such an observation.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(bw_lm2, which = 5, ncol = 1) |> print()
> ```
>
> [![Scatter plot of standardized residuals against leverage from about 0.09 to 0.37, with a blue smooth curve near 0. The largest residual, 1.9, belongs to observation 13, whose leverage is about 0.37.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-43-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-43-1.png "Figure 3.23: birthweight model with interactions: standardized residuals versus leverage")
>
> Figure 3.23: `birthweight` [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact): [standardized residuals](#def-stred) versus [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage)

The blue line should be relatively flat and close to 0 here. The version of this plot from `plot(bw_lm2, which = 5)` also draws dashed [contour lines](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-contour-line) where [Cook’s distance](#def-cooks-distance) equals 0.5 and 1. [Observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) beyond those lines have substantial influence on the fit (see [Section 4.1](#sec-cooks-distance)).

Show R code

``` downlit
hers_leverage <- hatvalues(hers_lm_diag)
hers_cooks <- cooks.distance(hers_lm_diag)
hers_top <- which.max(hers_cooks) |> names()
hers_cooks[hers_top]
#>      1526 
#> 0.0474843
```

[Figure 3.24](#fig-hers-resid-vs-leverage) shows the same plot for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept). Every [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) is small: the largest is 0.023, compared with 0.37 in the birthweight model, because no single woman matters much among 2,752. The largest leverages belong to the youngest smokers. [Observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1526 combines a large leverage with a [standardized residual](#def-stred) of 3.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(hers_lm_diag, which = 5, ncol = 1) |> print()
> ```
>
> [![Standardized residuals against leverage. Most points have leverage below 0.005 and standardized residuals between about -3 and 7. A few points reach leverages near 0.02. One of them, observation 1526, has a standardized residual near 3, and another, observation 778, has one near -2.2. The blue trend line starts near 0 and falls to about -0.7 at the right end.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-45-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-45-1.png "Figure 3.24: HERS interaction model: standardized residuals versus leverage")
>
> Figure 3.24: HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model: [standardized residuals](#def-stred) versus [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage)

## 3.6 Comparing the residuals with simulated residuals

How much pattern in a [residual](#def-resid-fitted) plot is too much? Even when the model is right, the [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) form some pattern by chance. A [lineup](#def-residual-lineup) shows how much pattern chance alone makes.

> **NOTE:**
>
> **Definition 3.10 (Lineup)** A **lineup** of a [standardized residual](#def-stred) plot is a set of panels in [random](https://morrison-lab.github.io/pds/notation.html#def-random) order. One panel shows the standardized residuals ${\hat{\varepsilon}'{}}_i$ of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and each other panel shows the standardized residuals of a new set of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), simulated from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) $\operatorname{N}({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}, \hat{\sigma}^2)$ at the same [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values. The model is refitted to each new set of outcomes. The viewer is asked which panel looks most different from the others [\[21, p. 4369\]](#ref-buja2009statistical).

> **NOTE:**
>
> *Remark 3.9* (A pick by chance). Suppose that the viewer has not yet seen a plot of these [residuals](#def-resid-fitted). If the model is right, the panel of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is one more draw from the same process, so a viewer of the [lineup](#def-residual-lineup) picks it by chance with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 1 divided by the number of panels. With 20 panels, that probability is $1/20 = 0.05$. If the viewer does pick the data, the pick is evidence against the model, with a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.05 [\[21, p. 4369\]](#ref-buja2009statistical).

> **NOTE:**
>
> **Example 3.14 (A lineup where the data do not stand out)** [Figure 3.25](#fig-lineup-bw) hides the [standardized residuals](#def-stred) of the birthweight model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age among 19 simulated sets. Earlier figures on this page already show the [residuals](#def-resid-fitted) of this model, so treat this [lineup](#def-residual-lineup) as practice: a pick gives no [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value). Pick the panel that looks most different before you open the answer.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > residual_lineup <- function(fit, covariate, seed, n_panels = 20) {
> >   set.seed(seed)
> >   position <- sample(n_panels, 1)
> >   outcomes <- simulate(fit, nsim = n_panels)
> >   outcomes[[position]] <- model.response(model.frame(fit))
> >   design <- model.matrix(fit)
> >   residuals <- outcomes |>
> >     lapply(function(y) rstandard(lm(y ~ design - 1))) |>
> >     unlist(use.names = FALSE)
> >   list(
> >     position = position,
> >     data = data.frame(
> >       panel = rep(seq_len(n_panels), each = length(covariate)),
> >       x = rep(covariate, times = n_panels),
> >       r = residuals
> >     )
> >   )
> > }
> >
> > plot_lineup <- function(lineup, x_label) {
> >   ggplot(lineup$data, aes(x = x, y = r)) +
> >     geom_hline(yintercept = 0, col = "red") +
> >     geom_point(size = 0.7) +
> >     facet_wrap(~panel, ncol = 5) +
> >     labs(x = x_label, y = "Standardized residual") +
> >     theme_bw()
> > }
> >
> > bw_lineup <- residual_lineup(bw_lm2, covariate = bw$age, seed = 1)
> > plot_lineup(bw_lineup, x_label = "Gestational age (weeks)")
> > ```
> >
> > [![Twenty small scatterplots of standardized residuals against gestational age from 35 to 42 weeks, each with 24 points. In every panel the points scatter between about -2.5 and 2.5 around a horizontal line at 0. No panel shows a clear curve or trend.](linear-model-diagnostics_files/figure-revealjs/lineup-bw-1.png)](linear-model-diagnostics_files/figure-revealjs/lineup-bw-1.png "Figure 3.25: Standardized residuals of the birthweight model against gestational age: one panel shows the data, and 19 show outcomes simulated from the fitted model.")
> >
> > Figure 3.25: [Standardized residuals](#def-stred) of the birthweight model against gestational age: one panel shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and 19 show [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) simulated from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).
>
> > **TIP:**
> >
> > Panel 4 shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Its [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) have no curve or change in spread that the other panels lack, so the lineup gives no evidence against the model. With only 24 babies, chance makes many patterns: several simulated panels look more unusual than the data.

> **NOTE:**
>
> **Example 3.15 (A lineup where the data stand out)**
>
> Show R code
>
> ``` downlit
> ozone_days <- subset(airquality, !is.na(Ozone))
> ozone_lm <- lm(Ozone ~ Wind, data = ozone_days)
> ```
>
> The `airquality` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in R has daily air measurements in New York from May to September 1973. We fit a straight line for the ozone level (parts per billion) against the wind speed (miles per hour), using the 116 days with an ozone measurement. Pick the most different panel of [Figure 3.26](#fig-lineup-ozone) before you open the answer.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # residual_lineup() and plot_lineup() are defined with the birthweight lineup
> > ozone_lineup <-
> >   residual_lineup(ozone_lm, covariate = ozone_days$Wind, seed = 2)
> > plot_lineup(ozone_lineup, x_label = "Wind speed (miles per hour)")
> > ```
> >
> > [![Twenty small scatterplots of standardized residuals against wind speed from about 2 to 21 miles per hour, each with 116 points. In 19 panels the points form a shapeless cloud around a horizontal line at 0. In one panel the points follow a U shape, on average above 0 at the lowest and highest wind speeds and below 0 between about 7 and 14 miles per hour, with a sharp slanted lower edge.](linear-model-diagnostics_files/figure-revealjs/lineup-ozone-1.png)](linear-model-diagnostics_files/figure-revealjs/lineup-ozone-1.png "Figure 3.26: Standardized residuals of a straight-line model for ozone against wind speed: one panel shows the data, and 19 show outcomes simulated from the fitted model.")
> >
> > Figure 3.26: [Standardized residuals](#def-stred) of a straight-line model for ozone against wind speed: one panel shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and 19 show [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) simulated from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).
>
> > **TIP:**
> >
> > Panel 15 shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Its [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) follow a curve: on average they are above 0 on the calmest days, below 0 at middle wind speeds, and above 0 again on the windiest days. Its lower edge is also sharp, because ozone cannot be negative. No simulated panel has either pattern.
> >
> > A viewer who picks this panel, and who has not seen a plot of these [residuals](#def-resid-fitted) before, has evidence against the model, with a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.05. The curve suggests what to change: the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of ozone is not a straight line in wind speed.

The simulated panels come from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), so they use the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ and $\hat{\sigma}$ and not the unknown true values. [Theorem 3.3](#thm-stred-parameter-free) shows why that substitution does no harm to a lineup of [standardized residuals](#def-stred).

> **NOTE:**
>
> **Theorem 3.3 (Standardized residuals do not depend on the parameters)** Suppose that the [Gaussian linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) is correct:
>
> $$\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{n\times 1} \mid\mathbf{X}
> \sim \operatorname{N}\mathopen{}\left(
> \underbrace{\mathbf{X}}_{n\times p}\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1},
> \sigma^2\underbrace{\mathbb{I}_{n}}_{n\times n}
> \right)\mathclose{}
> \tag{3.19}$$
>
> where the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) $\sigma$ is positive, the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ has $p < n$ [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent) [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column), and every [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii}$ is less than 1.
>
> Then the [joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution) of the [standardized residuals](#def-stred) ${\hat{\varepsilon}'{}}_1, \ldots, {\hat{\varepsilon}'{}}_{n}$ given $\mathbf{X}$ is the same for every value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and $\sigma$.

> **NOTE:**
>
> *Proof*. The [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) have the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) as $\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$, where $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \sim \operatorname{N}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}, \mathbb{I}_{n})$ is a [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variables. So we take $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}= \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \stackrel{\text{def}}{=}(\mathbb{I}_{n} - \mathbf{H})\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$, where $\mathbf{H}$ is the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix).
>
> The [residuals](#def-resid-fitted) are then:
>
> $$\begin{aligned}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}}_{n\times 1}
> &= \underbrace{(\mathbb{I}_{n} - \mathbf{H})}_{n\times n}\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{n\times 1}
> \\ &\quad \text{(residuals in terms of the hat matrix)}
> \\ &= (\mathbb{I}_{n} - \mathbf{H})(\underbrace{\mathbf{X}}_{n\times p}\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1} + \sigma\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}}_{n\times 1})
> \\ &\quad \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\text{)}
> \\ &= (\mathbb{I}_{n} - \mathbf{H})\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ (\mathbb{I}_{n} - \mathbf{H})\sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(distribute over the sum)}
> \\ &= \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}- \mathbf{H}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ (\mathbb{I}_{n} - \mathbf{H})\sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(distribute over the difference)}
> \\ &= \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ (\mathbb{I}_{n} - \mathbf{H})\sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(} \mathbf{H}\mathbf{X}= \mathbf{X}\text{)}
> \\ &= (\mathbb{I}_{n} - \mathbf{H})\sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathbf{0}_{n\times 1} \text{)}
> \\ &= \sigma(\mathbb{I}_{n} - \mathbf{H})\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(move the scalar } \sigma\text{ to the front)}
> \\ &= \sigma\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}
> \\ &\quad \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \text{)}
> \end{aligned}
> \tag{3.20}$$
>
> The $i$th entry of each side of [Equation 3.20](#eq-resid-scaled-noise) gives:
>
> $$\hat{\varepsilon}_i = \sigma w_i \tag{3.21}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) $\hat{\sigma}$ divides the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of squared residuals by $n- p$, the residual degrees of freedom, as R’s [`rstandard()`](https://rdrr.io/r/stats/influence.measures.html) and [`simulate()`](https://rdrr.io/r/stats/simulate.html) do:
>
> $$\begin{aligned}
> \hat{\sigma}
> &= \sqrt{\frac{1}{n- p}\sum_{i=1}^n\hat{\varepsilon}_i^2}
> && \text{(estimator of } \sigma\text{)}
> \\ &= \sqrt{\frac{1}{n- p}\sum_{i=1}^n(\sigma w_i)^2}
> && \text{(substitute } \hat{\varepsilon}_i = \sigma w_i \text{)}
> \\ &= \sqrt{\frac{1}{n- p}\sum_{i=1}^n\sigma^2w_i^2}
> && \text{(square the product)}
> \\ &= \sqrt{\sigma^2\frac{1}{n- p}\sum_{i=1}^nw_i^2}
> && \text{(factor out } \sigma^2\text{)}
> \\ &= \sqrt{\sigma^2}\sqrt{\frac{1}{n- p}\sum_{i=1}^nw_i^2}
> && \text{(square root of a product)}
> \\ &= \sigma\sqrt{\frac{1}{n- p}\sum_{i=1}^nw_i^2}
> && \text{(} \sqrt{\sigma^2} = \sigma\text{ because } \sigma> 0 \text{)}
> \end{aligned}
> \tag{3.22}$$
>
> Therefore:
>
> $$\begin{aligned}
> {\hat{\varepsilon}'{}}_i
> &= \frac{\hat{\varepsilon}_i}{\hat{\sigma}\sqrt{1 - h_{ii}}}
> && \text{(definition of } {\hat{\varepsilon}'{}}_i \text{)}
> \\ &= \frac{\sigma w_i}{\hat{\sigma}\sqrt{1 - h_{ii}}}
> && \text{(substitute } \hat{\varepsilon}_i = \sigma w_i \text{)}
> \\ &= \frac{\sigma w_i}{\sigma\sqrt{\frac{1}{n- p}\sum_{j=1}^n w_j^2}\sqrt{1 - h_{ii}}}
> && \text{(substitute } \hat{\sigma}\text{)}
> \\ &= \frac{w_i}{\sqrt{\frac{1}{n- p}\sum_{j=1}^n w_j^2}\sqrt{1 - h_{ii}}}
> && \text{(divide top and bottom by } \sigma\text{)}
> \end{aligned}
> \tag{3.23}$$
>
> The third line uses [Equation 3.22](#eq-sigma-hat-scaled-noise). The last line contains only $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}$, $n$, $p$, and the [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage). All of them are [measurable functions](https://morrison-lab.github.io/mds/measures-integrals.html#def-measurable-function) of $\mathbf{X}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$, and the distribution of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$ does not involve $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ or $\sigma$. Therefore the [joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution) of ${\hat{\varepsilon}'{}}_1, \ldots, {\hat{\varepsilon}'{}}_{n}$ given $\mathbf{X}$ is the same for every value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and $\sigma$.

> **NOTE:**
>
> **Example 3.16 (Two true lines, one set of standardized residuals)**
>
> Show R code
>
> ``` downlit
> toy_noise <- data.frame(
>   x = 1:5,
>   z = c(0.4, -1.1, 0.9, 0.6, -0.8)
> )
> toy_fit_a <- lm(2 + 3 * x + 1 * z ~ x, data = toy_noise)
> toy_fit_b <- lm(-10 + 0 * x + 20 * z ~ x, data = toy_noise)
> ```
>
> We take five [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) values $z_i$ and make two sets of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) from them:
>
> - set A has a true line with [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) 2 and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 3, and $\sigma= 1$
> - set B has a true line with intercept term $-10$ and slope 0, and $\sigma= 20$
>
> Then we fit a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) to each set. In [Table 3.7](#tbl-stred-parameter-free), the [residuals](#def-resid-fitted) of set B are 20 times those of set A, but the [standardized residuals](#def-stred) are equal, as [Theorem 3.3](#thm-stred-parameter-free) says.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data.frame(
> >   toy_noise,
> >   resid_a = resid(toy_fit_a),
> >   resid_b = resid(toy_fit_b),
> >   std_a = rstandard(toy_fit_a),
> >   std_b = rstandard(toy_fit_b)
> > ) |>
> >   knitr::kable(
> >     digits = 2,
> >     col.names = c(
> >       "$x$", "$z$",
> >       "Residual, A", "Residual, B",
> >       "Standardized, A", "Standardized, B"
> >     )
> >   )
> > ```
> >
> > | $x$ |  $z$ | Residual, A | Residual, B | Standardized, A | Standardized, B |
> > |----:|-----:|------------:|------------:|----------------:|----------------:|
> > |   1 |  0.4 |        0.26 |         5.2 |            0.40 |            0.40 |
> > |   2 | -1.1 |       -1.17 |       -23.4 |           -1.37 |           -1.37 |
> > |   3 |  0.9 |        0.90 |        18.0 |            0.98 |            0.98 |
> > |   4 |  0.6 |        0.67 |        13.4 |            0.78 |            0.78 |
> > |   5 | -0.8 |       -0.66 |       -13.2 |           -1.02 |           -1.02 |
> >
> > Table 3.7: [Residuals](#def-resid-fitted) and [standardized residuals](#def-stred) of two simulated [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that share the same [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) values $z$.

A [lineup](#def-residual-lineup) gives a [valid p-value](https://morrison-lab.github.io/sds/multiple-testing.html#def-valid-p-value) only to a viewer who has not yet seen the plot of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[21, p. 4370\]](#ref-buja2009statistical). Make the lineup before the ordinary [residual](#def-resid-fitted) plot, or show it to a colleague.

The [`regressinator`](https://www.refsmmat.com/regressinator/) package makes lineups for [`lm()`](https://rdrr.io/r/stats/lm.html) and [`glm()`](https://rdrr.io/r/stats/glm.html) fits with its function `model_lineup()`, and keeps the position of the data secret until you ask for it.

# 4 Influence, hand-built diagnostics and independence

## 4.1 Cook’s distance

> **TIP:**
>
> Our discussion of [Cook’s distance](#def-cooks-distance) is adapted from Dobson and Barnett [\[1, pp. 102–103\]](#ref-dobson4e).

[Residuals](#def-resid-fitted) and [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) each capture one aspect of an observation’s influence on the model fit. [Cook’s distance](#def-cooks-distance) [\[22\]](#ref-cook1977detection) combines them into a single diagnostic.

> **NOTE:**
>
> **Definition 4.1 (Cook’s distance)**
>
> For [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) with $p$ parameters, the **Cook’s distance** for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is [\[23\]](#ref-wikipedia_cook_s_distance)
>
> $$D_i
> \stackrel{\text{def}}{=}\frac{{(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})}^{\top}
> {\mathbf{X}}^{\top}\mathbf{X}
> (\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})}{p\,\hat{\sigma}^2}
> \tag{4.1}$$
>
> where $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}$ is the least-squares estimate obtained after deleting observation $i$.

Refitting the model once for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is not necessary: [Theorem 4.1](#thm-cooks-distance-formula) computes every [Cook’s distance](#def-cooks-distance) from the single fit to the whole [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). That [theorem](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) follows from the size of the change in the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> **Lemma 4.1 (Leaving out one observation shifts the coefficient estimates by a multiple of its residual)** Fit a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), with a [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ of [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). [Observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ has:
>
> - [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$, the entries of [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) $i$ of $\mathbf{X}$ written as a [column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector),
> - [residual](#def-resid-fitted) $\hat{\varepsilon}_i$, and
> - [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii} < 1$.
>
> Leaving out this observation shifts the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ by a multiple of the residual $\hat{\varepsilon}_i$, to $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}$:
>
> $$\underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}}_{p \times 1} - \underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{p \times 1}
> = -\frac{\hat{\varepsilon}_i}{1 - h_{ii}}
> \underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}}_{p \times p}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{p \times 1}
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}$ be the [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ from the fit without it. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}^*$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ with $y_i$ replaced by $u$.
>
> The [least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) for the outcomes $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}^*$ is $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}$: that [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) minimizes the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of squared [residuals](#def-resid-fitted) over the other $n- 1$ observations, and it makes the residual of observation $i$ equal to $u - u = 0$.
>
> The vectors $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}^*$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ differ only in entry $i$, by $u - y_i$. The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the estimates is therefore:
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{{\mathbf{X}}^{\top}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}^* - {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{{\mathbf{X}}^{\top}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(least squares formula, twice)}
> \\ &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{{\mathbf{X}}^{\top}}{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}^* - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}
> \\ &\quad \text{(factor out the shared matrices)}
> \\ &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathopen{}\left(u - y_i\right)\mathclose{}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(only entry } i \text{ differs)}
> \\ &= {\mathopen{}\left(u - y_i\right)\mathclose{}}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(move the scalar to the front)}
> \end{aligned}
> \tag{4.3}$$
>
> Next, multiply both sides of [Equation 4.3](#eq-loo-coef-change-u) by ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$ on the left:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= {\mathopen{}\left(u - y_i\right)\mathclose{}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(multiply by } {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \text{)}
> \\ u - \hat{y}_i
> &= {\mathopen{}\left(u - y_i\right)\mathclose{}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(definitions of } u \text{ and the fitted value)}
> \\ &= {\mathopen{}\left(u - y_i\right)\mathclose{}}h_{ii}
> \\ &\quad \text{(definition of the leverage)}
> \end{aligned}
> \tag{4.4}$$
>
> The residual of observation $i$ is the difference between $y_i$ and $\hat{y}_i$, which we split at $u$:
>
> $$\begin{aligned}
> \hat{\varepsilon}_i
> &= y_i - \hat{y}_i
> \\ &\quad \text{(definition of the residual)}
> \\ &= {\mathopen{}\left(y_i - u\right)\mathclose{}} + {\mathopen{}\left(u - \hat{y}_i\right)\mathclose{}}
> \\ &\quad \text{(split the difference at } u \text{)}
> \\ &= {\mathopen{}\left(y_i - u\right)\mathclose{}} + {\mathopen{}\left(u - y_i\right)\mathclose{}}h_{ii}
> \\ &\quad \text{(substitute for } u - \hat{y}_i \text{)}
> \\ &= {\mathopen{}\left(y_i - u\right)\mathclose{}} - {\mathopen{}\left(y_i - u\right)\mathclose{}}h_{ii}
> \\ &\quad \text{(reverse the second difference)}
> \\ &= {\mathopen{}\left(y_i - u\right)\mathclose{}}{\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}
> \\ &\quad \text{(factor out } y_i - u \text{)}
> \end{aligned}
> \tag{4.5}$$
>
> Dividing [Equation 4.5](#eq-loo-residual) by $-{\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}$ gives:
>
> $$u - y_i = -\frac{\hat{\varepsilon}_i}{1 - h_{ii}}
> \tag{4.6}$$
>
> Substituting [Equation 4.6](#eq-loo-prediction-error) into [Equation 4.3](#eq-loo-coef-change-u) gives [Equation 4.2](#eq-loo-coef-change).

> **NOTE:**
>
> **Example 4.1 (Leaving one baby out of the birthweight model)**
>
> [Table 4.1](#tbl-loo-coef-change) leaves out the first baby in the birthweight [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and compares two calculations of the change in each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact). One refits the model to the other babies. The other uses [Equation 4.2](#eq-loo-coef-change), with no refitting.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > x_mat <- model.matrix(bw_lm2)
> > bw_without_1 <- dplyr::slice(bw, -1)
> > bw_refit <- update(bw_lm2, data = bw_without_1)
> > change_refit <- coef(bw_refit) - coef(bw_lm2)
> >
> > xtx_inverse <- crossprod(x_mat) |> solve()
> > loo_scale <- resid(bw_lm2)[[1]] / (1 - hatvalues(bw_lm2)[[1]])
> > change_matrix <- -loo_scale * xtx_inverse %*% x_mat[1, ]
> > change_formula <- drop(change_matrix)
> > change_errors <- abs(change_refit - change_formula)
> > change_gap <- max(change_errors)
> > stopifnot(change_gap < 1e-6)
> > coef_names <- names(change_refit)
> >
> > loo_columns <- c("Coefficient", "By refitting", "By the formula")
> > tibble::tibble(
> >   term = coef_names,
> >   refit = change_refit,
> >   formula = change_formula
> > ) |>
> >   knitr::kable(digits = 2, col.names = loo_columns)
> > ```
> >
> > | Coefficient | By refitting | By the formula |
> > |:------------|-------------:|---------------:|
> > | (Intercept) |      -752.57 |        -752.57 |
> > | sexmale     |       752.57 |         752.57 |
> > | age         |        18.89 |          18.89 |
> > | sexmale:age |       -18.89 |         -18.89 |
> >
> > Table 4.1: Change in each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the birthweight model when the first baby is left out, in g for the first two coefficients and in g per week for the other two. The two calculations agree.

> **NOTE:**
>
> **Theorem 4.1 (Cook’s distance combines the standardized residual and the leverage)** For a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) with a [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ of [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), suppose [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ has [standardized residual](#def-stred) ${\hat{\varepsilon}'{}}_i$ and [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii} < 1$. Its [Cook’s distance](#def-cooks-distance) is [\[1, p. 102\]](#ref-dobson4e):
>
> $$D_i = \frac{({\hat{\varepsilon}'{}}_i)^2}{p} \cdot \frac{h_{ii}}{1-h_{ii}}
> \tag{4.7}$$

> **NOTE:**
>
> *Proof*. Let $c \stackrel{\text{def}}{=}\hat{\varepsilon}_i / {\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}$, so that [Lemma 4.1](#lem-loo-coef-change) gives:
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= -c\,{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \tag{4.8}$$
>
> The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) of [Equation 4.1](#eq-cooks-distance-def) is then:
>
> $$\begin{aligned}
> & {{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}}^{\top}{\mathbf{X}}^{\top} \mathbf{X}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &= {\mathopen{}\left(-c\,{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}^{\top}{\mathbf{X}}^{\top} \mathbf{X}\mathopen{}\left(-c\,{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}
> \\ &\quad \text{(substitute the change in the coefficients)}
> \\ &= c^2\,{\mathopen{}\left({\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}^{\top}{\mathbf{X}}^{\top} \mathbf{X}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(move both scalars to the front)}
> \\ &= c^2\,{\mathopen{}\left({\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(a matrix times its inverse is the identity)}
> \\ &= c^2\,{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}{\mathopen{}\left({\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(transpose of a product)}
> \\ &= c^2\,{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> \\ &\quad \text{(the inverse is symmetric)}
> \\ &= c^2\,h_{ii}
> \\ &\quad \text{(definition of the leverage)}
> \end{aligned}
> \tag{4.9}$$
>
> Squaring [Equation 2.37](#eq-stred-leverage) and solving for the squared [residual](#def-resid-fitted) gives:
>
> $$\hat{\varepsilon}_i^2 = ({\hat{\varepsilon}'{}}_i)^2 \hat{\sigma}^2 {\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}
> \tag{4.10}$$
>
> [Cook’s distance](#def-cooks-distance) is therefore:
>
> $$\begin{aligned}
> D_i
> &= \frac{c^2\,h_{ii}}{p\,\hat{\sigma}^2}
> \\ &\quad \text{(substitute the numerator)}
> \\ &= \frac{\hat{\varepsilon}_i^2}{{\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}^{2}} \cdot \frac{h_{ii}}{p\,\hat{\sigma}^2}
> \\ &\quad \text{(definition of } c \text{)}
> \\ &= \frac{({\hat{\varepsilon}'{}}_i)^2 \hat{\sigma}^2 {\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}}{{\mathopen{}\left(1 - h_{ii}\right)\mathclose{}}^{2}} \cdot \frac{h_{ii}}{p\,\hat{\sigma}^2}
> \\ &\quad \text{(substitute the squared residual)}
> \\ &= \frac{({\hat{\varepsilon}'{}}_i)^2 \hat{\sigma}^2}{1 - h_{ii}} \cdot \frac{h_{ii}}{p\,\hat{\sigma}^2}
> \\ &\quad \text{(divide top and bottom by } 1 - h_{ii} \text{)}
> \\ &= \frac{({\hat{\varepsilon}'{}}_i)^2}{1 - h_{ii}} \cdot \frac{h_{ii}}{p}
> \\ &\quad \text{(} \hat{\sigma}^2/\hat{\sigma}^2 = 1 \text{)}
> \\ &= \frac{({\hat{\varepsilon}'{}}_i)^2}{p} \cdot \frac{h_{ii}}{1 - h_{ii}}
> \\ &\quad \text{(swap the denominators)}
> \end{aligned}
> \tag{4.11}$$

> **NOTE:**
>
> **Example 4.2 (Cook’s distance from a residual and a leverage)**
>
> Consider a regression with $p = 2$ parameters. Suppose observation $i$ has standardized residual ${\hat{\varepsilon}'{}}_i = 2$ and leverage $h_{ii} = 0.3$. Applying [Equation 4.7](#eq-cooks-distance-formula),
>
> $$\begin{aligned}
> D_i &= \frac{2^2}{2} \cdot \frac{0.3}{1 - 0.3}
> && \text{(substitute the values)}
> \\
> &= 2 \cdot \frac{3}{7}
> && \text{(simplify each fraction)}
> \\
> &= \frac{6}{7}
> && \text{(multiply)}
> \\
> &\approx 0.86
> && \text{(round)}
> \end{aligned}
> \tag{4.12}$$

[Equation 4.7](#eq-cooks-distance-formula) shows that influence has two ingredients:

- **Residual size** ($({\hat{\varepsilon}'{}}_i)^2$): a poorly fitted observation pushes $D_i$ up regardless of its leverage.
- **Leverage** ($h_{ii}/(1-h_{ii})$): high leverage amplifies the effect of even a moderate residual.

The two parts multiply, so an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) that the model fits exactly has a Cook’s distance of zero, whatever its [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage). An observation does not need to be unusual in both ways to have a large Cook’s distance.

> **NOTE:**
>
> **Example 4.3 (One unusual part is enough for a large Cook’s distance)**
>
> Show R code
>
> ``` downlit
> cooks_p <- 2
> cooks_n <- 20
> cooks_cases <- tibble::tribble(
>   ~case, ~leverage, ~std_resid,
>   "A", 0.9, 1,
>   "B", 0.15, 4
> ) |>
>   dplyr::mutate(
>     distance = std_resid^2 / cooks_p * leverage / (1 - leverage)
>   )
> cooks_values <- sprintf("%.2f", cooks_cases$distance)
> both_above_one <- all(cooks_cases$distance > 1)
> stopifnot(both_above_one)
> cooks_cases
> ```
>
> Take a regression with $p = 2$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and $n= 20$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), so the mean [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) is $p/n= 0.1$. Two of the observations are:
>
> - **Observation A**: its [standardized residual](#def-stred) is only 1, but its leverage is 0.9.
> - **Observation B**: its leverage is only 0.15, but its standardized residual is 4.
>
> [Theorem 4.1](#thm-cooks-distance-formula) gives their [Cook’s distances](#def-cooks-distance):
>
> $$\begin{aligned}
> D_A &= \frac{1^2}{2} \cdot \frac{0.9}{1 - 0.9}
> \\ &= 4.50
> \\ D_B &= \frac{4^2}{2} \cdot \frac{0.15}{1 - 0.15}
> \\ &\approx 1.41
> \end{aligned}
> \tag{4.13}$$
>
> Both are larger than 1. Observation A is influential although the model fits it well. Observation B is influential although its leverage is less than twice the mean. [Figure 4.1](#fig-cooks-one-part) shows both observations beyond the curve where Cook’s distance equals 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > curve_at_one <- function(leverage) {
> >   sqrt(cooks_p * (1 - leverage) / leverage)
> > }
> > cooks_limits <- c(0.05, 0.98)
> > cooks_cases |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = leverage, y = std_resid) +
> >   ggplot2::geom_function(fun = curve_at_one, xlim = cooks_limits) +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::geom_text(ggplot2::aes(label = case), nudge_y = 0.4) +
> >   ggplot2::labs(
> >     x = "Leverage",
> >     y = "Size of the standardized residual"
> >   )
> > ```
> >
> > [![Falling curve of standardized residual size against leverage, where Cook's distance equals 1. Observation A, at leverage 0.9 and size 1, and observation B, at leverage 0.15 and size 4, both lie above the curve.](linear-model-diagnostics_files/figure-revealjs/cooks-one-part-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/cooks-one-part-plot-1.png "Figure 4.1: The curve holds the pairs of leverage and standardized residual that give a Cook’s distance of exactly 1 when p = 2. Observations A and B are beyond it, so each has a Cook’s distance larger than 1.")
> >
> > Figure 4.1: The curve holds the [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) and [standardized residual](#def-stred) that give a [Cook’s distance](#def-cooks-distance) of exactly 1 when $p = 2$. [Observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) A and B are beyond it, so each has a Cook’s distance larger than 1.

### 4.1.1 Cook’s distance plot

> **NOTE:**
>
> **Definition 4.2 (Cook’s distance plot)** A **Cook’s distance plot** draws a vertical line for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), from 0 up to its [Cook’s distance](#def-cooks-distance), at the position of the observation in the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[8\]](#ref-wiktionary_plot), [\[23\]](#ref-wikipedia_cook_s_distance). The tops of the lines are the [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space):
>
> $$\mathopen{}\left(i, D_i\right)\mathclose{}, \quad i = 1, \ldots, n
> \tag{4.14}$$

> **NOTE:**
>
> **Example 4.4 (One line of a Cook’s distance plot)** [Figure 4.2](#fig-bw-cooks-distance) is the [Cook’s distance plot](#def-cooks-distance-plot) for the birthweight [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). In the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), the first baby (a girl born at 36 weeks) has [Cook’s distance](#def-cooks-distance) $D_1 = 0.14$. So the plot has a vertical line at 1, from 0 up to 0.14.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > autoplot(bw_lm2, which = 4, ncol = 1) |> print()
> > ```
> >
> > [![Spike plot of Cook's distance for each of 24 observations. Observation 13 has the largest value, about 0.54. Every other value is below 0.15.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-46-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-46-1.png "Figure 4.2: Cook’s distance for birthweight model with interactions")
> >
> > Figure 4.2: [Cook’s distance](#def-cooks-distance) for `birthweight` [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact)

We can visualize Cook’s distances for all observations using `autoplot` with `which = 4` ([Figure 4.2](#fig-bw-cooks-distance)).

A commonly cited guideline [\[1, p. 103\]](#ref-dobson4e) flags observation $i$ as influential if

$$D_i > 1$$

A more conservative threshold is $D_i > 4/n$ [\[24\]](#ref-bollen1990regression).

Observations exceeding either threshold warrant closer inspection: check whether they represent genuine data or recording errors, and consider refitting the model with and without them to assess sensitivity.

[Figure 4.3](#fig-hers-cooks-distance) shows [Cook’s distances](#def-cooks-distance) for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept). The largest is 0.047, for observation 1526, which is far below 1. The threshold $4/n$ is only 0.0015 in such a large [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and 157 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) exceed it, so there it is a way to choose observations to look at, not a sign of a problem.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(hers_lm_diag, which = 4, ncol = 1) |> print()
> ```
>
> [![Cook's distance for each of the HERS observations. Almost all are below 0.01. The three largest, labeled 1526, 1020 and 778, are about 0.047, 0.031 and 0.029.](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-47-1.png)](linear-model-diagnostics_files/figure-revealjs/unnamed-chunk-47-1.png "Figure 4.3: Cook’s distance for the HERS interaction model")
>
> Figure 4.3: [Cook’s distance](#def-cooks-distance) for the HERS [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model

The [residuals-versus-leverage plot](#def-resid-vs-leverage-plot) ([Figure 3.23](#fig-bw_lm2_resid-vs-leverage)) also displays [Cook’s distance](#def-cooks-distance) contours as curved dashed lines when we draw it with `plot(bw_lm2, which = 5)` instead of [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html). An [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) lying near or beyond a contour line has substantial influence on the fit.

### 4.1.2 Computing Cook’s distances in R

Show R code

``` downlit
cooks.distance(bw_lm2)
#>           1           2           3           4           5           6 
#> 0.138666533 0.088394496 0.038580119 0.003306326 0.029380480 0.012546308 
#>           7           8           9          10          11          12 
#> 0.003700182 0.074772987 0.024651000 0.003389576 0.031165758 0.115007141 
#>          13          14          15          16          17          18 
#> 0.539629434 0.054112479 0.001002262 0.079551451 0.029067335 0.028360493 
#>          19          20          21          22          23          24 
#> 0.000107797 0.098092422 0.003781150 0.114688577 0.073731478 0.003576445
```

> **NOTE:**
>
> **Exercise 4.1** Verify [Equation 4.7](#eq-cooks-distance-formula) for the observations in `bw_lm2`: compute $D_i$ using the [standardized residuals](#def-stred) and [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) values.

> **NOTE:**
>
> *Solution 4.1*.
>
> Show R code
>
> ``` downlit
> std_resid <- rstandard(bw_lm2)
> h <- hatvalues(bw_lm2)
> p <- length(coef(bw_lm2))
>
> D_manual <- (std_resid^2 / p) * (h / (1 - h))
> head(D_manual, 3)
> #>         1         2         3 
> #> 0.1386665 0.0883945 0.0385801
> ```

> **NOTE:**
>
> **Exercise 4.2** In the setting of [Exercise 4.1](#exr-cooks-d-formula), check that your computed $D_i$ values match `cooks.distance(bw_lm2)`.

> **NOTE:**
>
> *Solution 4.2*. Compare `D_manual` from [Solution 4.1](#sol-cooks-d-formula) with the built-in values:
>
> Show R code
>
> ``` downlit
> cbind(manual = D_manual, builtin = cooks.distance(bw_lm2)) |> head(3)
> #>      manual   builtin
> #> 1 0.1386665 0.1386665
> #> 2 0.0883945 0.0883945
> #> 3 0.0385801 0.0385801
> ```

## 4.2 Outliers

A single unusual [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can come from a mistake in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), or it can be the most interesting observation in the study.

> **NOTE:**
>
> **Definition 4.3 (Outlier in a regression model)**
>
> An **outlier** in a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) “that does not fit the current model” [\[25, Sec. 7.3\]](#ref-faraway2002practical).

A large [residual](#def-resid-fitted) can show that an observation is an [outlier](#def-lm-outlier). To say how large is unusual, we compare the residual with its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd). The [standardized residual](#def-stred) does so, but an extreme observation also makes $\hat{\sigma}$ larger, which makes its own standardized residual smaller. The next definition avoids this problem.

> **NOTE:**
>
> **Definition 4.4 (Externally studentized residual)**
>
> The **externally studentized residual** (also called the **jackknife residual**) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is its [residual](#def-resid-fitted) divided by an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) that does not use observation $i$ [\[25, Sec. 7.3\]](#ref-faraway2002practical), [\[26\]](#ref-wikipedia_externally_studentized_residual):
>
> $$t_i \stackrel{\text{def}}{=}\frac{\hat{\varepsilon}_i}{\hat{\sigma}_{(-i)} \sqrt{1 - h_{ii}}}
> \tag{4.15}$$
>
> Here $\hat{\sigma}_{(-i)}$ is the estimated residual standard deviation from the model [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) without observation $i$.

If the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) linear model is correct and has $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), then $t_i$ has a t distribution with $n- p - 1$ degrees of freedom [\[25, Sec. 7.3\]](#ref-faraway2002practical). We usually look at the largest of the $n$ residuals, so each [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) needs a correction for making $n$ comparisons.

> **NOTE:**
>
> **Example 4.5 (An outlier in the WCGS cholesterol data)**
>
> Show R code
>
> ``` downlit
> wcgs_chol <- rmb::wcgs |>
>   haven::zap_labels() |>
>   dplyr::filter(!is.na(chol), !is.na(bmi))
>
> chol_fit <- lm(chol ~ bmi, data = wcgs_chol)
> chol_t <- rstudent(chol_fit)
> outlier <- which.max(abs(chol_t))
>
> n_men <- nrow(wcgs_chol)
> outlier_p <- 2 * pt(-abs(chol_t[[outlier]]), df = n_men - 3)
> outlier_p_adjusted <- min(1, n_men * outlier_p)
> stopifnot(outlier_p_adjusted < 0.001)
> second_p_adjusted <- n_men * 2 *
>   pt(-sort(abs(chol_t), decreasing = TRUE)[[2]], df = n_men - 3)
>
> outlier_h <- hatvalues(chol_fit)[[outlier]]
> h_ratio <- outlier_h / mean(hatvalues(chol_fit))
> outlier_d <- cooks.distance(chol_fit)[[outlier]]
>
> chol_refit <- update(chol_fit, data = wcgs_chol[-outlier, ])
> slope_all <- coef(chol_fit)[["bmi"]]
> slope_without <- coef(chol_refit)[["bmi"]]
> ```
>
> [Figure 4.4](#fig-wcgs-outlier) plots cholesterol against body mass index for 3,142 men in the Western Collaborative Group Study. One man’s cholesterol was 645 mg/dL. The [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) 233 mg/dL for his body mass index, and his [externally studentized residual](#def-external-stred) is 9.7.
>
> After a [Bonferroni correction](https://morrison-lab.github.io/sds/multiple-testing.html#def-bonferroni) for testing every man, the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for his [residual](#def-resid-fitted) is less than 0.001. The next largest residual has a corrected p-value of 0.054.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > line_labels <- c("All men", "Without the outlier")
> > wcgs_chol |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = bmi, y = chol) +
> >   ggplot2::geom_point(alpha = 0.15) +
> >   ggplot2::geom_point(
> >     data = wcgs_chol[outlier, ],
> >     colour = "red",
> >     size = 3
> >   ) +
> >   ggplot2::geom_abline(
> >     data = tibble::tibble(
> >       intercept = c(coef(chol_fit)[[1]], coef(chol_refit)[[1]]),
> >       slope = c(slope_all, slope_without),
> >       fit = line_labels
> >     ),
> >     ggplot2::aes(
> >       intercept = intercept, slope = slope,
> >       linetype = fit
> >     )
> >   ) +
> >   ggplot2::labs(
> >     x = "Body mass index (kg/m²)",
> >     y = "Cholesterol (mg/dL)",
> >     linetype = "Fitted line"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Scatterplot of cholesterol against body mass index for the WCGS men. Almost all points lie between 100 and 400 mg/dL. One highlighted point is far above the others, at 645 mg/dL and a body mass index of 30. Two fitted lines, with and without that man, rise slowly and nearly overlap.](linear-model-diagnostics_files/figure-revealjs/wcgs-outlier-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/wcgs-outlier-plot-1.png "Figure 4.4: Cholesterol rises slowly with body mass index among the men in the WCGS data. The large red dot is the man with the highest cholesterol.")
> >
> > Figure 4.4: Cholesterol rises slowly with body mass index among the men in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The large red dot is the man with the highest cholesterol.
>
> This man is an [outlier](#def-lm-outlier), but he has little influence on the fit. His [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) is 2.9 times the mean leverage, but it is still only 0.0018. His [Cook’s distance](#def-cooks-distance) is 0.08. Leaving him out changes the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) from 1.20 to 1.08 mg/dL per kg/m².

> **NOTE:**
>
> *Remark 4.1* (Outliers and influential observations are different).
>
> An [outlier](#def-lm-outlier) is far from the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line. An influential [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) changes the fitted line when we leave it out. An observation can be either one without the other:
>
> - The man in [Example 4.5](#exm-wcgs-outlier) is an outlier with little influence, because 3,141 other men also determine the line.
> - An observation with high [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) can pull the line toward itself. Its [residual](#def-resid-fitted) is then small, so a plot of the residuals can hide it.
>
> The [externally studentized residual](#def-external-stred) helps with the second problem, because its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) without the observation in question.

> **NOTE:**
>
> *Remark 4.2* (Steps to take after finding an outlier). Faraway [\[25, Sec. 7.3\]](#ref-faraway2002practical) gives this advice:
>
> 1.  Check for a [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) entry mistake.
> 2.  Ask why the value is so unusual. The answer can be more interesting than the rest of the analysis.
> 3.  If you leave the [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) out of the model, say so in the report. Don’t exclude [outliers](#def-lm-outlier) automatically.
>
> It is also useful to report the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) with and without the observation, as in [Example 4.5](#exm-wcgs-outlier).

## 4.3 Diagnostics constructed by hand

Show R code

``` downlit
bw <-
  bw |>
  mutate(
    predlm2 = predict(bw_lm2),
    residlm2 = weight - predlm2,
    # same values as rstandard(bw_lm2):
    std_resid = residlm2 / (sigma(bw_lm2) * sqrt(1 - hatvalues(bw_lm2))),
    sqrt_abs_std_resid = std_resid |> abs() |> sqrt()
  )
```

### 4.3.1 Residuals vs fitted

[Figure 4.5](#fig-bw-hand-resid-fitted) plots the [residuals](#def-resid-fitted) against the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot(
>     aes(x = predlm2, y = residlm2, col = sex, shape = sex)
>   ) +
>   geom_point() +
>   theme_classic() +
>   geom_hline(yintercept = 0) +
>   labs(
>     x = "Fitted value (grams)",
>     y = "Residual (grams)"
>   )
> ```
>
> [![Scatter plot of residuals against fitted values from about 2550 to 3340 grams, with a line at 0. The points for girls and boys scatter between -250 and 280 grams on both sides of the line, with no clear trend.](linear-model-diagnostics_files/figure-revealjs/bw-hand-resid-fitted-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-hand-resid-fitted-plot-1.png "Figure 4.5: Residuals versus fitted values for the interaction model of the birthweight data")
>
> Figure 4.5: [Residuals](#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

### 4.3.2 Standardized residuals vs fitted

[Figure 4.6](#fig-bw-hand-stred-fitted) plots the [standardized residuals](#def-stred):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot(
>     aes(x = predlm2, y = std_resid, col = sex, shape = sex)
>   ) +
>   geom_point() +
>   theme_classic() +
>   geom_hline(yintercept = 0) +
>   labs(
>     x = "Fitted value (grams)",
>     y = "Standardized residual"
>   )
> ```
>
> [![Scatter plot of standardized residuals against fitted values, with a line at 0. The points for girls and boys lie between -1.5 and 1.9 on both sides of the line, with no clear trend.](linear-model-diagnostics_files/figure-revealjs/bw-hand-stred-fitted-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-hand-stred-fitted-plot-1.png "Figure 4.6: Standardized residuals versus fitted values for the interaction model of the birthweight data")
>
> Figure 4.6: [Standardized residuals](#def-stred) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

### 4.3.3 Standardized residuals vs gestational age

[Figure 4.7](#fig-bw-hand-stred-age) puts gestational age on the horizontal axis instead:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot(
>     aes(x = age, y = std_resid, col = sex, shape = sex)
>   ) +
>   geom_point() +
>   theme_classic() +
>   geom_hline(yintercept = 0) +
>   labs(
>     x = "Gestational age (weeks)",
>     y = "Standardized residual"
>   )
> ```
>
> [![Scatter plot of standardized residuals against gestational age from 35 to 42 weeks, with a line at 0. The points lie between -1.5 and 1.9. The largest residual, 1.9, belongs to the only baby born at 35 weeks.](linear-model-diagnostics_files/figure-revealjs/bw-hand-stred-age-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-hand-stred-age-plot-1.png "Figure 4.7: Standardized residuals versus gestational age for the interaction model of the birthweight data")
>
> Figure 4.7: [Standardized residuals](#def-stred) versus gestational age for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

### 4.3.4 `sqrt(abs(std_resid))` vs fitted

[Figure 4.8](#fig-bw-hand-scale-loc) shows the same points as `autoplot(bw_lm2, 3)`.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot(
>     aes(x = predlm2, y = sqrt_abs_std_resid, col = sex, shape = sex)
>   ) +
>   geom_point() +
>   theme_classic() +
>   geom_hline(yintercept = 0) +
>   labs(
>     x = "Fitted value (grams)",
>     y = "Square root of |standardized residual|"
>   )
> ```
>
> [![Scatter plot of the square root of the absolute standardized residual against the fitted value, with a line at 0. The points lie between about 0.25 and 1.4, with no clear trend.](linear-model-diagnostics_files/figure-revealjs/bw-hand-scale-loc-plot-1.png)](linear-model-diagnostics_files/figure-revealjs/bw-hand-scale-loc-plot-1.png "Figure 4.8: Scale-location plot built by hand for the interaction model of the birthweight data")
>
> Figure 4.8: [Scale-location plot](#def-scale-location-plot) built by hand for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

## 4.4 Diagnostics for the independence assumption

The [Diagnostics for Independent Errors](../chapters/independence-diagnostics.llms.md) chapter covers how to check this assumption.

# Further reading

- [Lecture 10](https://artowen.su.domains/courses/305a-2627/lec10_problemsandfixes.pdf) of [Art Owen](https://artowen.su.domains/)’s [Stanford STATS 305A notes](https://artowen.su.domains/courses/305a-2627/) covers which failed assumptions of a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) do the most damage, and [outliers](#def-lm-outlier) that hide each other.

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[3\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[4\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[5\]

Wiktionary contributors, “Signal — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/signal>

\[6\]

Wiktionary contributors, “Residual — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/residual>

\[7\]

Wikipedia contributors, “Errors and residuals — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Errors_and_residuals>

\[8\]

Wiktionary contributors, “Plot — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/plot>

\[9\]

Wikipedia contributors, “Studentized residual — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Standardized_residual>

\[10\]

Wikipedia contributors, “Studentized residual — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Internally_studentized_residual>

\[11\]

Wikipedia contributors, “Levene’s test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Levene%27s_test>

\[12\]

M. B. Brown and A. B. Forsythe, “Robust tests for the equality of variances,” *Journal of the American Statistical Association*, vol. 69, no. 346, pp. 364–367, 1974, doi: [10.1080/01621459.1974.10482955](https://doi.org/10.1080/01621459.1974.10482955).

\[13\]

Wikipedia contributors, “Brown–forsythe test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Brown%E2%80%93Forsythe_test>

\[14\]

M. H. Kutner, C. J. Nachtsheim, J. Neter, and W. Li, *Applied linear statistical models*. McGraw-Hill, 2005.

\[15\]

W. J. Conover, M. E. Johnson, and M. M. Johnson, “A comparative study of tests for homogeneity of variances, with applications to the outer continental shelf bidding data,” *Technometrics*, vol. 23, no. 4, pp. 351–361, 1981, doi: [10.1080/00401706.1981.10487680](https://doi.org/10.1080/00401706.1981.10487680).

\[16\]

T. S. Breusch and A. R. Pagan, “A simple test for heteroscedasticity and random coefficient variation,” *Econometrica*, vol. 47, pp. 1287–1294, 1979.

\[17\]

R. Koenker, “A note on studentizing a test for heteroscedasticity,” *Journal of Econometrics*, vol. 17, pp. 107–112, 1981.

\[18\]

S. S. Shapiro and M. B. Wilk, “An analysis of variance test for normality (complete samples),” *Biometrika*, vol. 52, no. 3–4, pp. 591–611, 1965, doi: [10.1093/biomet/52.3-4.591](https://doi.org/10.1093/biomet/52.3-4.591).

\[19\]

Wikipedia contributors, “Shapiro–wilk test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Shapiro%E2%80%93Wilk_test>

\[20\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[21\]

A. Buja *et al.*, “Statistical inference for exploratory data analysis and model diagnostics,” *Philosophical Transactions of the Royal Society A: Mathematical, Physical and Engineering Sciences*, vol. 367, no. 1906, pp. 4361–4383, 2009, doi: [10.1098/rsta.2009.0120](https://doi.org/10.1098/rsta.2009.0120).

\[22\]

R. D. Cook, “Detection of influential observation in linear regression,” *Technometrics*, vol. 19, no. 1, pp. 15–18, 1977, doi: [10.1080/00401706.1977.10489493](https://doi.org/10.1080/00401706.1977.10489493).

\[23\]

Wikipedia contributors, “Cook’s distance — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Cook%27s_distance>

\[24\]

K. A. Bollen and R. W. Jackman, “Regression diagnostics: An expository treatment of outliers and influential cases,” in *Modern methods of data analysis*, J. Fox and J. S. Long, Eds., Newbury Park, CA: Sage, 1990, pp. 257–291.

\[25\]

J. J. Faraway, “Practical regression and anova using R.” Comprehensive R Archive Network, 2002. Available: <https://cran.r-project.org/doc/contrib/Faraway-PRA.pdf>

\[26\]

Wikipedia contributors, “Externally studentized residual — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Externally_studentized_residual>

Back to top
