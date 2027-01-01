# Midterm 2 Review Session

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 20:59:13 (UTC)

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

# 1 Introduction

This chapter walks through the **most common mistakes** that students made on Midterm 2, which covered survival analysis and [Cox proportional hazards models](../chapters/proportional-hazards-models.llms.md#def-ph-model). Each section states a mistake, explains *why* it is wrong, and works through the correct approach.

The exam had two parts:

- **Part 1** ([Kaplan-Meier](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) and [Nelson-Aalen estimators](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est)) used a small data set of survival times: `10, 14, 14+, 15+, 18, 21, 25` months (the `+` marks [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) observations).

- **Part 2** (Cox proportional hazards regression) used a model fit to $n = 3{,}142$ men from the Western Collaborative Group Study (WCGS), relating time to incident coronary heart disease (CHD) to baseline cigarette smoking and other covariates.

> **TIP:**
>
> The mistakes in this chapter are organized so that the most consequential and most frequent errors come first within each part. If you only have time to review a few things, start at the top of each part.

# 2 Part 1: Kaplan-Meier and Nelson-Aalen

Show R code

``` downlit
library(survival)
library(dplyr)

surv_data <- tibble(
  time  = c(10, 14, 14, 15, 18, 21, 25),
  death = c(1,  1,  0,  0,  1,  1,  1),
  surv  = Surv(time, death)
)
```

Here is the full table that everyone was trying to reproduce; we will refer back to it throughout this part.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> KM_est <- survfit(surv ~ 1, type = "kaplan-meier", data = surv_data)
>
> surv_table <-
>   KM_est |>
>   summary(censored = TRUE, data.frame = TRUE) |>
>   as_tibble() |>
>   mutate(
>     hazard       = n.event / n.risk,
>     nonhazard    = 1 - hazard,
>     cusum_hazard = cumsum(hazard),
>     surv_KM      = cumprod(nonhazard),
>     surv_NA      = exp(-cusum_hazard)
>   ) |>
>   select(time, n.risk, n.event, hazard, surv_KM, cusum_hazard, surv_NA)
>
> surv_table |> pander::pander()
> ```
>
> | time | n.risk | n.event | hazard | surv_KM | cusum_hazard | surv_NA |
> |:----:|:------:|:-------:|:------:|:-------:|:------------:|:-------:|
> |  10  |   7    |    1    | 0.1429 | 0.8571  |    0.1429    | 0.8669  |
> |  14  |   6    |    1    | 0.1667 | 0.7143  |    0.3095    | 0.7338  |
> |  15  |   4    |    0    |   0    | 0.7143  |    0.3095    | 0.7338  |
> |  18  |   3    |    1    | 0.3333 | 0.4762  |    0.6429    | 0.5258  |
> |  21  |   2    |    1    |  0.5   | 0.2381  |    1.143     | 0.3189  |
> |  25  |   1    |    1    |   1    |    0    |    2.143     | 0.1173  |
>
> Table 2.1: Kaplan-Meier and Nelson-Aalen calculations for the Part 1 data

## 2.1 The risk set shrinks by the number of subjects who *leave*

*Exam reference: **Exercise 1.1** (6 points) — compute the KM and Nelson-Aalen estimates of* $S(t)$.

> **WARNING:**
>
> Reducing the [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) by **one** at every row, regardless of how many subjects actually left the study. This mistake skips the subject who was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at $t = 14^+$, so every later number at risk is too large by one:
>
> - $5$ instead of $4$ just before $t = 15$,
> - and $4$ instead of $3$ just before $t = 18$.

> **NOTE:**
>
> *Solution*. The [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) $n_j$ is the number of subjects still [under observation](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) *just before* time $t_j$ — that is, everyone who has neither had the event nor been censored yet.
>
> [Table 2.2](#tbl-midterm-2-risk-sets) tracks the cohort of 7.
>
> > **NOTE:**
> >
> > | time | what happens               | number at risk *before* this time |
> > |:----:|:---------------------------|:---------------------------------:|
> > |  10  | 1 death                    |                 7                 |
> > |  14  | 1 death **and** 1 censored |                 6                 |
> > |  15  | 1 censored                 |                 4                 |
> > |  18  | 1 death                    |                 3                 |
> > |  21  | 1 death                    |                 2                 |
> > |  25  | 1 death                    |                 1                 |
> >
> > Table 2.2: [Number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) just before each time in the exam’s cohort of 7.
>
> At $t = 14$, one subject dies *and* a different subject is censored (the `14+`), so **two** subjects leave the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set); the count drops from 6 to 4, not from 6 to 5. Every subject who has an event **or** is censored is removed from all later risk sets.

## 2.2 Nelson-Aalen estimates the *cumulative hazard* first, then exponentiates

*Exam reference: **Exercise 1.1** (6 points) — compute the KM and Nelson-Aalen estimates of* $S(t)$.

> **WARNING:**
>
> Two versions of this error were common:
>
> 1.  Computing a running sum of arbitrary quantities (e.g. summing survival probabilities, or summing $1 - \hat{{\mathbb{h}}}_j$) instead of summing the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $\hat{{\mathbb{h}}}_j = d_j / n_j$.
>
> 2.  Computing the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) correctly but then forgetting the final step, ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}(t)\right\}\mathclose{}}$, and reporting the cumulative hazard itself (or the KM product) as the Nelson-Aalen survival estimate.

> **NOTE:**
>
> *Solution*. The [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) builds the **cumulative hazard** by adding up the instantaneous hazard contributions at each event time:
>
> $$\hat{{\mathbb{H}}}(t) = \sum_{j: t_j \le t} \frac{d_j}{n_j} % <!-- check-macro-expansions: allow: d_j is a count of events, not a matrix entry -->
> \tag{2.1}$$
>
> and then converts it to a survival estimate using ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t)\right\}\mathclose{}}$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}(t)\right\}\mathclose{}} \tag{2.2}$$
>
> For example, at $t = 10$:
>
> $$\hat{{\mathbb{H}}}(10) = \frac{1}{7} = 0.143,
> \qquad
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(10\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-0.143\right\}\mathclose{}} = 0.867 \tag{2.3}$$
>
> Contrast this with [Kaplan-Meier](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), which multiplies [conditional survival probabilities](../chapters/intro-to-survival-analysis.llms.md#def-kappa):
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} = \prod_{j: t_j \le t}\mathopen{}\left(1 - \frac{d_j}{n_j}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus an estimated hazard, not a deviation -->
> \tag{2.4}$$
>
> At $t = 10$, the [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) is:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(10\right)\mathclose{}} &= 1 - \frac{1}{7}
> \\ &= 0.857
> \end{aligned}
> \tag{2.5}$$
>
> The two [estimators](https://morrison-lab.github.io/sds/estimation.html#def-estimator) are close but **not** the same. For every $t$, ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} \ge {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$. Reporting the same numbers for both, or reporting $\hat{{\mathbb{H}}}$ where $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}$ was asked for, loses credit.

## 2.3 Survival estimates are *step functions*: use the most recent event time

*Exam reference: **Exercise 1.3** (1 point) — the KM and NA survival estimates for* $t = 17$ months.

> **WARNING:**
>
> For $\mathop{\hat{\mathbb{S}}}\nolimits(17)$, looking at the [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for $t = 18$ (the next [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) *after* 17), or interpolating between rows. Some answers gave only a verbal description (“it’s flat there”) without the numeric value.

> **NOTE:**
>
> *Solution*. $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is a right-continuous [step function](https://en.wikipedia.org/wiki/Step_function): it only changes at [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) and stays flat in between. To evaluate it at $t = 17$, find the **most recent event time at or before 17**, which is $t = 14$ (the subsequent $t = 15^+$ is a [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), not an [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event), so the curve does not step there).
>
> - The [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) at 17 months is ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(14\right)\mathclose{}} = 0.714$.
> - The [Nelson-Aalen estimate](../chapters/nonparametric-survival-analysis.llms.md#def-na-surv-est) at 17 months is ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(14\right)\mathclose{}} = 0.734$.
>
> Give the actual numbers, not just “it’s flat.”

## 2.4 Median survival time is read off the curve, not modeled

*Exam reference: **Exercise 1.4** (1 point) — the KM and NA estimates of [median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival).*

> **WARNING:**
>
> Estimating the median by fitting an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) model ($\hat{{\lambda}}= \text{events} / \text{total follow-up}$, then ${\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[T\right]\mathclose{}} = 1/\hat{{\lambda}}$). That computes an exponential-model **mean**, not the nonparametric **median**, and answers a different question. A second error was reading the median off the wrong curve or the wrong row.

> **NOTE:**
>
> *Solution*. The median survival time is the smallest $t$ at which the estimated survival curve drops to (or below) $0.5$:
>
> $$\hat{t}_{\text{med}} = \min\mathopen{}\left\{t : \mathop{\hat{\mathbb{S}}}\nolimits(t) \le 0.5\right\}\mathclose{} \tag{2.6}$$
>
> Reading from [Table 2.1](#tbl-km-na):
>
> - ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ first reaches $\le 0.5$ at $t = 18$ (where it drops to $0.476$), so the KM median is **18 months**.
> - ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ first reaches $\le 0.5$ at $t = 21$ (where it drops to $0.319$), so the NA median is **21 months**.
>
> We can confirm this in R:
>
> Show R code
>
> ``` downlit
> quantile(KM_est, p = 0.5)$quantile
> #> 50 
> #> 18
> ```
>
> This method doesn’t assume that the [survival times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) follow an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), or any other parametric [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). We read the median from the [Kaplan-Meier curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), which is a nonparametric [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

## 2.5 How censored times are used: denominator yes, numerator no

*Exam reference: **Exercise 1.5** (2 points) — describe how the censored time(s) are utilized in the Kaplan-Meier estimate.*

> **WARNING:**
>
> Describing only the *symptom* (“the curve doesn’t drop at a censoring time”) without the *mechanism*, or implying that censored subjects are simply dropped from the analysis entirely.

> **NOTE:**
>
> *Solution*. A [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subject contributes to the [risk-set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) [**denominators**](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) ($n_j$) for every event time up to and including their censoring time, because we know they survived event-free until then. They **never** contribute to an event **numerator** ($d_j$), because no event was observed for them.
>
> In this example, subjects \#3 and \#4 (censored at $14^+$ and $15^+$) are counted in the number at risk at $t = 10$ and $t = 14$, which is why those denominators are 7 and 6. After their censoring times they drop out of all later risk sets. This mechanism is exactly what lets [Kaplan-Meier](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) use partial information from censored subjects instead of discarding them.

# 3 Part 2: Cox proportional hazards models

[Table 3.1](#tbl-midterm-2-cox) has the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) from the exam. The primary [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is baseline smoking category (nonsmoker = reference, light smoker $L=1$, heavy smoker $H=1$), adjusting for age in decades ($A$), behavior pattern ($P$), overweight ($B$), and high cholesterol ($C$).

> **NOTE:**
>
> | Characteristic | $\log(\widehat{HR})$ | $\widehat{HR}$ | 95% CI for HR | $p$ |
> |:---|:--:|:--:|:--:|:--:|
> | nonsmoker (ref.) | – | – | – | – |
> | light smoker ($L$) | 0.36 | 1.43 | (1.05, 1.95) | 0.023 |
> | heavy smoker ($H$) | 0.78 | 2.18 | (1.63, 2.91) | \< 0.001 |
> | age per decade ($A$) | 0.66 | 1.94 | (1.56, 2.40) | \< 0.001 |
> | behavior type A ($P$) | 0.73 | 2.06 | (1.58, 2.70) | \< 0.001 |
> | overweight ($B$) | 0.30 | 1.34 | (1.05, 1.72) | 0.019 |
> | high cholesterol ($C$) | 0.75 | 2.12 | (1.65, 2.71) | \< 0.001 |
>
> Table 3.1: [Cox proportional hazards regression](../chapters/proportional-hazards-models.llms.md#def-ph-model) for the WCGS CHD [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

The exam also provided the estimated [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the coefficient [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), which are [logarithms](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio). Let $\text{ϙ}_{{\mathbb{h}}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) a hazard ratio, and let $\hat{\text{ϙ}}_{{\mathbb{h}}}$ denote its estimate. The relevant entries are:

$$\begin{aligned}
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{L}\right)\mathclose{}} &= 0.024840 % <!-- check-hardcoded-values: allow: the exam prints this value -->
\\
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}\right)\mathclose{}} &= 0.021905 % <!-- check-hardcoded-values: allow: the exam prints this value -->
\\
\mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\beta}_{L}, \hat{\beta}_{H}\right)\mathclose{} &= 0.010504 % <!-- check-hardcoded-values: allow: the exam prints this value -->
\end{aligned}
\tag{3.1}$$

## 3.1 Writing the model: name every assumption and show where it is used

*Exam reference: **Exercise 2.1** (10 points) — write the mathematical form of the proportional hazards model corresponding to Table 1.*

> **WARNING:**
>
> Several patterns lost the most points here:
>
> - Treating the question as “interpret the coefficients” and writing only the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), omitting the **[likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik)**, the **distribution functions**, and the **assumptions**.
> - Listing assumption *names* without **showing where they are used**, or writing the math without naming the assumption.
> - Adding a spurious **“[baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is exponential”** assumption. The Cox model leaves the baseline hazard ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ **unspecified**. Assuming a parametric form is wrong.
> - Omitting one or more of the standalone distribution functions ([survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), [log-hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz), [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz)).

> **NOTE:**
>
> *Solution*. A full-credit answer connects the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) to the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) through a chain of named components and assumptions. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= (L, H, A, P, B, C)$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).
>
> **Likelihood of the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):**
>
> $$\mathcal{L}\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \mid\mathbf{X}= \mathbf{x}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
> \tag{3.2}$$
>
> **[Likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)** $i$:
>
> $$\mathcal{L}_i \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(Y_i = y_i, D_i = d_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
> \tag{3.3}$$
>
> ***[Independent](https://morrison-lab.github.io/pds/independence.html#def-indpt)-observations assumption*** (used to factor the likelihood):
>
> $$\mathcal{L}= \prod_{i=1}^{n} \mathcal{L}_i \tag{3.4}$$
>
> ***[Non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring) assumption***, $T_i \perp\!\!\!\perp C_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i$ (used so each factor reduces to [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) and [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) terms):
>
> $$\begin{aligned}
> \mathcal{L}_i
> &\propto \mathopen{}\left[{\mathbb{f}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right]\mathclose{}^{d_i} \cdot\mathopen{}\left[{{\mathbb{S}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}\right]\mathclose{}^{1 - d_i}
> \\ &\quad \text{(censored-data likelihood)}
> \\
> &= {{\mathbb{S}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \cdot\mathopen{}\left[{{\mathbb{h}}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right]\mathclose{}^{d_i}
> \\ &\quad \text{(the density is the hazard times the survival function)}
> \end{aligned}
> \tag{3.5}$$
>
> **Distribution functions** (define each one):
>
> - [Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn):
>
>   $$\begin{aligned}
>   {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T > t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
>   \\
>   &= {\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
>   \end{aligned}
>   \tag{3.6}$$
>
> - [Density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf):
>
>   $$\begin{aligned}
>   {\mathbb{f}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
>   \\
>   &= {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
>   \end{aligned}
>   \tag{3.7}$$
>
> - [Hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard):
>
>   $$\begin{aligned}
>   {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
>   \\
>   &= \frac{{\mathbb{f}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
>   \end{aligned}
>   \tag{3.8}$$
>
> - [Cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz):
>
>   $$\begin{aligned}
>   {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}\int_{u=0}^t {{\mathbb{h}}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\,du % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
>   \\
>   &= -{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}
>   \end{aligned}
>   \tag{3.9}$$
>
> - [Log-hazard function](../chapters/proportional-hazards-models.llms.md#def-loghaz):
>
>   $${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this answer repeats a definition that the linked div gives -->
>   \tag{3.10}$$
>
> ***[Proportional-hazards](../chapters/proportional-hazards-models.llms.md#def-pha) assumption*** (used to split the hazard into a baseline that depends only on time and a factor that depends only on covariates):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \tag{3.11}$$
>
> where ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ is the **unspecified** [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard).
>
> ***Logarithmic-[link](../chapters/Intro-to-GLMs.llms.md#def-link-function) assumption*** (used to make the covariate factor a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of a linear predictor):
>
> $$\begin{aligned}
> {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
> \\
> {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right\}\mathclose{}}
> \end{aligned}
> \tag{3.12}$$
>
> ***Linear functional-form assumption*** (used to write the covariate term as a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination)):
>
> $$\begin{aligned}
> \Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\
> &= \beta_{L} l + \beta_{H} h + \beta_{A} a + \beta_{P} p + \beta_{B} b + \beta_{C} c
> \end{aligned}
> \tag{3.13}$$
>
> Notice that the baseline hazard ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ is carried along symbolically the whole time — we never assume a shape for it.

## 3.2 Interpreting a hazard ratio: magnitude, reference, adjustment, *and* significance

*Exam reference: **Exercise 2.2** (4 points) — summarize how baseline smoking category is associated with hazard of incident CHD.*

> **WARNING:**
>
> - Reporting the direction of the effect but omitting the **magnitude** (“X% higher/lower hazard”) or the **reference group**.
> - Forgetting to say the estimate is **adjusted for / holding constant** the other covariates.
> - Omitting **[statistical significance](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant)** (whether the 95% [CI](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) excludes 1, or $p < 0.05$).
> - Calling the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) a **risk** or an **[odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR)**. It is a ratio of *hazards*, not of risks or [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

> **NOTE:**
>
> *Solution*. A complete interpretation has four parts: magnitude, [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level), adjustment, and significance. For the smoking effect in [Table 3.1](#tbl-midterm-2-cox):
>
> > Adjusting for age, behavior pattern, overweight, and cholesterol, **light smokers** had an estimated hazard of incident CHD about **43% higher** than **nonsmokers** ($\hat{\text{ϙ}}_{{\mathbb{h}}}= 1.43$) ; this hazard ratio is statistically significant at the 0.05 level, since the 95% CI $(1.05, 1.95)$ excludes 1 ($p = 0.023$).
> >
> > **Heavy smokers** had an estimated hazard about **118% higher** (roughly double; $\hat{\text{ϙ}}_{{\mathbb{h}}}= 2.18$) than nonsmokers, also adjusting for the other covariates; this hazard ratio is highly significant ($p < 0.001$, CI $(1.63, 2.91)$).
>
> Note “43% higher” comes from $1.43 - 1 = 0.43$, and “118% higher” from $2.18 - 1 = 1.18$. Interpret each smoking level **separately** against the reference, rather than lumping them together.

## 3.3 A hazard ratio for a non-unit change: exponentiate

*Exam reference: **Exercise 2.3** (2 points) — the hazard ratio associated with a 7.5-year increase in age.*

> **WARNING:**
>
> For the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) associated with a **7.5-year** increase in age (with the table reporting the HR per **decade**), the errors were:
>
> - Multiplying: $1.94 \times 0.75 = 1.46$. **Wrong** — the HR for a multi-unit change is *not* linear in the HR.
> - Arithmetic slips that produced answers like 2.08.

> **NOTE:**
>
> *Solution*. The effect is linear for the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard): a change of $c$ units in age adds $c \beta_{A}$ to the [log-hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz). So the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for a $c$-unit change is a [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the hazard ratio ${\operatorname{exp}\mathopen{}\left\{\beta_{A}\right\}\mathclose{}}$ for one unit:
>
> $${\operatorname{exp}\mathopen{}\left\{c \beta_{A}\right\}\mathclose{}} = \mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\beta_{A}\right\}\mathclose{}}\right)\mathclose{}^c \tag{3.14}$$
>
> A 7.5-year increase is $c = 0.75$ decades, and the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the hazard ratio for one decade is ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{A}\right\}\mathclose{}} = 1.94$ (so $\hat{\beta}_{A} = {\operatorname{log}\mathopen{}\left\{1.94\right\}\mathclose{}} \approx 0.66$):
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{0.75 \hat{\beta}_{A}\right\}\mathclose{}}
> &= \mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{A}\right\}\mathclose{}}\right)\mathclose{}^{0.75}
> && \text{(power of an exponential)}
> \\
> &= 1.94^{0.75}
> && \text{(substitute the estimate)}
> \\
> &\approx 1.64
> && \text{(evaluate)}
> \end{aligned}
> \tag{3.15}$$
>
> According to [Equation 3.15](#eq-midterm-2-hr-75), a 7.5-year-older man has about **64% higher** [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of CHD, all else equal. The operation is **exponentiation** ($\hat{\text{ϙ}}_{{\mathbb{h}}}^{0.75}$), not multiplication.

## 3.4 Comparing two coefficients: variance of a *difference*

*Exam reference: **Exercise 2.4** (2 points) — test whether the hazard of incident CHD differs between heavy and light smokers; compute the [z-statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) and two-sided [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value).*

> **WARNING:**
>
> This mistake was the **single most consequential Part 2 error**. To test $H_0: \beta_H = \beta_L$, the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat\beta_H - \hat\beta_L$ was computed incorrectly in several ways:
>
> - Using a **single [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) entry** $\operatorname{Cov}(\hat\beta_L, \hat\beta_H)$ as the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance).
> - **Adding** $2\,\operatorname{Cov}$ instead of **subtracting** it.
> - Plugging in the **hazard ratios** ($2.18$, $1.43$) instead of the **coefficients** ($0.78$, $0.36$) in the numerator.
> - Guessing a value for $z$ because the [variance-of-a-difference formula](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) was not on the formula sheet.

> **NOTE:**
>
> *Solution*. Work on the scale of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{{\mathbb{h}}}\right\}\mathclose{}}$, where the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are approximately [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal). The point estimate of the difference is
>
> $$\begin{aligned}
> \hat{\beta}_{H} - \hat{\beta}_{L}
> &= 0.78 - 0.36
> \\
> &= 0.42 % <!-- check-hardcoded-values: allow: this solution does the arithmetic by hand -->
> \end{aligned}
> \tag{3.16}$$
>
> The [variance of a **difference**](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) of two estimates uses **all three** relevant entries of the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x):
>
> $${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H} - \hat{\beta}_{L}\right)\mathclose{}}
> = {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}\right)\mathclose{}} + {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{L}\right)\mathclose{}} - 2 \mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}, \hat{\beta}_{L}\right)\mathclose{}
> \tag{3.17}$$
>
> The covariance term $-2 \mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}, \hat{\beta}_{L}\right)\mathclose{}$ is essential — its sign is **minus** for a difference. Plugging in:
>
> Show R code
>
> ``` downlit
> var_H <- 0.021905
> var_L <- 0.024840
> cov_HL <- 0.010504
>
> diff <- 0.78 - 0.36
> var_diff <- var_H + var_L - 2 * cov_HL
> se_diff <- sqrt(var_diff)
>
> z <- diff / se_diff
> p_value <- 2 * pnorm(-abs(z))
>
> c(diff = diff, se = se_diff, z = z, p_value = p_value) |> round(4)
> #>    diff      se       z p_value 
> #>  0.4200  0.1604  2.6180  0.0088
> ```
>
> So $z = 0.42 / 0.160 = 2.62$, two-sided $p = 0.0088$. We **reject** $H_0$: the hazard of CHD differs [significantly](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) between heavy and light smokers, holding the other covariates constant.
>
> > **NOTE:**
> >
> > Compare with the **naive** standard error that ignores the covariance, $\sqrt{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}\right)\mathclose{}} + {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{L}\right)\mathclose{}}} = 0.216$. Because $\hat{\beta}_{H}$ and $\hat{\beta}_{L}$ are *positively* [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation), subtracting $2 \mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}, \hat{\beta}_{L}\right)\mathclose{}$ makes the correct SE (0.160) **smaller**, which sharpens the test. Using a single covariance cell as the variance gave a wildly wrong SE and an absurd $z$.

## 3.5 A confidence interval for a hazard ratio: build it on the log scale, then exponentiate

*Exam reference: **Exercise 2.5** (2 points) — a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing heavy to light smokers.*

> **WARNING:**
>
> - Forming the interval directly on the HR scale, $\hat{\text{ϙ}}_{{\mathbb{h}}}\pm 1.96 \cdot\mathop{\widehat{\operatorname{SE}}}\nolimits$ (e.g. $1.52 \pm 0.31$), instead of on the log scale.
> - Building the log-scale interval correctly but **never exponentiating**, then reporting a log-scale interval as if it were the HR (sometimes even declaring “significant” while the reported interval contained 1).
> - Reusing the wrong SE from the [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) in [Section 3.4](#sec-wald).

> **NOTE:**
>
> *Solution*. A hazard ratio is positive and its sampling distribution is skewed, so the symmetric [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) approximation is applied to ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{{\mathbb{h}}}\right\}\mathclose{}}$, and the [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) are **then** exponentiated. For the heavy-vs-light comparison ($\hat{\beta}_{H} - \hat{\beta}_{L} = 0.42$, with [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) $0.160$):
>
> - log-scale [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval):
>
>   $$0.42 \pm 1.96 \cdot 0.160 = \mathopen{}\left(0.106, 0.734\right)\mathclose{} % <!-- check-hardcoded-values: allow: this solution does the arithmetic by hand -->
>   \tag{3.18}$$
>
> - [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) confidence interval:
>
>   $$\mathopen{}\left(\text{e}^{0.106}, \text{e}^{0.734}\right)\mathclose{} = \mathopen{}\left(1.11, 2.08\right)\mathclose{} \tag{3.19}$$
>
> Show R code
>
> ``` downlit
> est <- 0.42
> se  <- sqrt(0.021905 + 0.024840 - 2 * 0.010504)
> exp(est + c(-1, 1) * 1.96 * se) |> round(2)
> #> [1] 1.11 2.08
> ```
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the hazard ratio is
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{{\mathbb{h}}}&= \text{e}^{0.42} % <!-- check-hardcoded-values: allow: this solution does the arithmetic by hand -->
> \\ &= 1.52
> \end{aligned}
> \tag{3.20}$$
>
> The 95% CI $(1.11, 2.08)$ **excludes 1**, consistent with the significant Wald test in [Section 3.4](#sec-wald). Always exponentiate the endpoints, and check that your CI and your hypothesis test agree.

# 4 Summary of the most common errors

[Table 4.1](#tbl-midterm-2-errors) lists each mistake with its fix.

> **NOTE:**
>
> | \# | Exam Q | Topic | The fix |
> |:--:|:--:|:---|:---|
> | 1 | 1.1 | Risk set after censoring ([Section 2.1](#sec-risk-set)) | Remove **everyone** who has an event *or* is censored from later risk sets. |
> | 2 | 1.1 | [Nelson-Aalen](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) ([Section 2.2](#sec-na-exp)) | [Sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $d_j/n_j$, then $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}= {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}\right\}\mathclose{}}$. |
> | 3 | 1.3 | Reading $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ ([Section 2.3](#sec-step-function)) | [Step function](https://en.wikipedia.org/wiki/Step_function): use the most recent [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $\le t$; give the number. |
> | 4 | 1.4 | [Median survival](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) ([Section 2.4](#sec-median)) | First $t$ with $\mathop{\hat{\mathbb{S}}}\nolimits(t) \le 0.5$ — not a mean, not an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) fit. |
> | 5 | 1.5 | Role of censoring ([Section 2.5](#sec-censoring-role)) | Denominator until censoring; never the event numerator. |
> | 6 | 2.1 | Writing the model ([Section 3.1](#sec-write-model)) | Name **and** apply every assumption; baseline hazard stays unspecified. |
> | 7 | 2.2 | Interpreting an HR ([Section 3.2](#sec-interpret)) | Magnitude + reference + adjustment + significance; HR $\ne$ risk/odds. |
> | 8 | 2.3 | HR for a non-unit change ([Section 3.3](#sec-hr-multiunit)) | ${\operatorname{exp}\mathopen{}\left\{c \beta_{A}\right\}\mathclose{}} = \mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\beta_{A}\right\}\mathclose{}}\right)\mathclose{}^c$ — [exponentiate](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function), don’t multiply. |
> | 9 | 2.4 | Comparing two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) ([Section 3.4](#sec-wald)) | ${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H} - \hat{\beta}_{L}\right)\mathclose{}} = {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}\right)\mathclose{}} + {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_{L}\right)\mathclose{}} - 2 \mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\beta}_{H}, \hat{\beta}_{L}\right)\mathclose{}$ |
> | 10 | 2.5 | CI for an HR ([Section 3.5](#sec-ci-hr)) | Build on the log scale, then exponentiate the endpoints. |
>
> Table 4.1: The most common mistakes on the exam, with the question each one came from.

Back to top
