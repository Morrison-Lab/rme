# Proportional Hazards Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 12:59:45 (UTC)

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

How long do people with leukemia stay disease-free after a bone marrow transplant, and how does that time depend on their type of leukemia, their age, and their treatment? Two kinds of tools could answer such questions, and each has a gap:

- [Kaplan-Meier curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) make no assumption about the shape of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), but they compare a few groups at a time. With several [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), the groups soon become too small.
- A parametric model can include many covariates, but it assumes a shape for the hazard. For example, the hazard of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) never changes over time.

A [proportional hazards model](#def-ph-model) fills the gap. It lets the hazard rise and fall over time in any way, and it assumes that each covariate multiplies the hazard by a factor that stays the same over time.

This chapter defines the model, derives its properties, and checks its main assumption with [graphs](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph). It then shows what can go wrong when we read a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), and how to compare groups by their mean time without the event instead. We begin with a review of the exponential distribution.

> **NOTE:**
>
> **Exercise 1.1 (Survival function of an exponential time)** Suppose $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. For $t \ge 0$, its [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is:
>
> $$\mathbb{f}(t) = {\lambda}\text{e}^{-{\lambda}t} \tag{1.1}$$
>
> Derive the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$ for $t \ge 0$.

> **NOTE:**
>
> *Solution 1.1* (Survival function of an exponential time). [Integrate](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) over the times after $t$:
>
> $$\begin{aligned}
> \mathbb{S}(t)
> &= \int_{u=t}^{\infty} \mathbb{f}(u) \, du
> \\ &\quad \text{(survival is the integral of the density function after } t \text{)}
> \\ &= \int_{u=t}^{\infty} {\lambda}\text{e}^{-{\lambda}u} \, du
> \\ &\quad \text{(substitute the exponential density function)}
> \\ &= \lim_{b \to \infty} \int_{u=t}^{b} {\lambda}\text{e}^{-{\lambda}u} \, du
> \\ &\quad \text{(definition of an improper integral)}
> \\ &= \lim_{b \to \infty} \mathopen{}\left[-\text{e}^{-{\lambda}u}\right]\mathclose{}_{u=t}^{b}
> \\ &\quad \text{(} -\text{e}^{-{\lambda}u} \text{ has derivative } {\lambda}\text{e}^{-{\lambda}u} \text{)}
> \\ &= \text{e}^{-{\lambda}t} - \lim_{b \to \infty} \text{e}^{-{\lambda}b}
> \\ &\quad \text{(evaluate at both ends; only one term depends on } b \text{)}
> \\ &= \text{e}^{-{\lambda}t} - 0
> \\ &\quad \text{(} \text{e}^{-{\lambda}b} \to 0 \text{, because } {\lambda}> 0 \text{)}
> \\ &= \text{e}^{-{\lambda}t}
> \\ &\quad \text{(subtract 0)}
> \end{aligned}
> \tag{1.2}$$
>
> The first step uses [Theorem: Equivalent expressions for the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-survival-expressions-1). The third writes the [improper integral](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-improper-integral) as a [limit at infinity](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-limit-at-infinity).

> **NOTE:**
>
> **Theorem 1.1 (Survival function of the exponential distribution)** If $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$, then for $t \ge 0$, its [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is:
>
> $$\mathbb{S}(t) = \text{e}^{-{\lambda}t} \tag{1.3}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.1](#exr-review-exp-dist), worked in [Solution 1.1](#sol-review-exp-dist).

> **NOTE:**
>
> **Example 1.1 (Survival probability of an exponential time)** Suppose an event time $T$ is exponential with rate $\lambda = 0.1$ events per year. By [Theorem 1.1](#thm-exp-surv), the probability of surviving past 5 years is $\mathbb{S}(5) = e^{-\lambda \cdot 5}$. The code below computes this value from the formula and from R’s exponential distribution function:
>
> Show R code
>
> ``` downlit
> exp_lambda <- 0.1
> exp_t <- 5
> surv_formula <- exp(-exp_lambda * exp_t)
> surv_pexp <- pexp(exp_t, rate = exp_lambda, lower.tail = FALSE)
> ```
>
> The formula gives $\mathbb{S}(5) =$ 0.6065, and [`pexp()`](https://rdrr.io/r/stats/Exponential.html) gives 0.6065, so the two agree.

> **NOTE:**
>
> **Exercise 1.2 (Hazard function of an exponential time)** Suppose $T$ has the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) of [Exercise 1.1](#exr-review-exp-dist).
>
> Derive the [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t)$ for $t \ge 0$.

> **NOTE:**
>
> *Solution 1.2* (Hazard function of an exponential time). Divide the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) by the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn):
>
> $$\begin{aligned}
> {\mathbb{h}}(t)
> &= \frac{\mathbb{f}(t)}{\mathbb{S}(t)}
> \\ &\quad \text{(hazard equals density over survival)}
> \\ &= \frac{{\lambda}\text{e}^{-{\lambda}t}}{\text{e}^{-{\lambda}t}}
> \\ &\quad \text{(substitute the exponential density and survival function)}
> \\ &= {\lambda}
> \\ &\quad \text{(divide top and bottom by } \text{e}^{-{\lambda}t} \text{)}
> \end{aligned}
> \tag{1.4}$$
>
> The first step uses [Theorem: Hazard equals density over survival](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv), and the survival function comes from [Theorem 1.1](#thm-exp-surv).
>
> The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) has **constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard)**: ${\mathbb{h}}(t)$ does not depend on $t$.

> **NOTE:**
>
> **Theorem 1.2 (Constant hazard of the exponential distribution)** If $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$, then for $t \ge 0$, its [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is:
>
> $${\mathbb{h}}(t) = {\lambda} \tag{1.5}$$
>
> In other words, the exponential distribution has **constant hazard**.

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.2](#exr-exp-hazard), worked in [Solution 1.2](#sol-exp-hazard).

> **NOTE:**
>
> **Example 1.2 (Hazard of an exponential time at several times)** Suppose an event time $T$ is exponential with rate $\lambda = 0.1$ events per year. The hazard is the density divided by the survival function. The code below computes it at three times:
>
> Show R code
>
> ``` downlit
> exp_lambda <- 0.1
> exp_times <- c(1, 5, 20)
> hazards <- dexp(exp_times, rate = exp_lambda) /
>   pexp(exp_times, rate = exp_lambda, lower.tail = FALSE)
> ```
>
> The hazards at 1, 5 and 20 years are 0.1, 0.1, 0.1, all equal to $\lambda =$ 0.1, as [Theorem 1.2](#thm-exp-hazard) states.

# 2 Understanding proportional hazards models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Survival Regression with the Cox Model I*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-04.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture10ProportionalHazardsModel.pdf)) builds from Kaplan-Meier and Nelson-Aalen estimates for the `bmt` data to the [Cox proportional hazards model](#def-ph-model) and its [partial likelihood](../chapters/exam-formula-sheet.llms.md#def-ph-partial-lik) [\[1\]](#ref-rocke2021epi204).

Let’s make two generalizations. First, we let the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) depend on some [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_1,x_2, \dots, x_p$; we will indicate this dependence by extending our notation for hazard:

> **NOTE:**
>
> **Definition 2.1 (Conditional hazard function, conditional hazard)**
>
> The **conditional hazard function**, or **conditional hazard**, of [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $T$ at value $t$, given [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, is the [conditional density](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-pdf) of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $T=t$, given $T \ge t$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [\[2, p. 49\]](#ref-klein2003survival):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \tag{2.1}$$

> **NOTE:**
>
> **Definition 2.2 (Baseline hazard, base hazard, reference hazard)**
>
> The **baseline hazard** (also called the **base hazard** or **reference hazard**) is the [conditional hazard function](#def-cond-hazard) for the subpopulation of individuals whose [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are all equal to their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level) [\[3, p. 228\]](#ref-dobson4e). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ or $\lambda_0(t)$:
>
> $${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} \tag{2.2}$$

The baseline hazard is *somewhat* analogous to the intercept term in [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), but it is **not** a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Example 2.1 (Hazards of death for US males and females)** Let $T$ be a person’s age at death in years. Let $x= 1$ for males and $x= 0$ for females, so females are the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). [Figure 2.1](#fig-cond-hazard-us-sex) plots both [conditional hazard functions](#def-cond-hazard) at the 2004 US death [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), which the `survival` package stores as `survexp.us`.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(dplyr)
> > library(ggplot2)
> > ages <- 1:40
> > rate_table <- survival::survexp.us
> > us_rates <-
> >   c("male", "female") |>
> >   purrr::map(\(sex) {
> >     daily <- rate_table[as.character(ages), sex, "2004"]
> >     tibble(sex = sex, age = ages, hazard = daily * 365.25)
> >   }) |>
> >   bind_rows()
> > us_rate_at_22 <- us_rates |>
> >   filter(age == 22) |>
> >   mutate(per_1000 = 1000 * hazard)
> > haz_male_22 <- us_rate_at_22$per_1000[1]
> > haz_female_22 <- us_rate_at_22$per_1000[2]
> >
> > us_rates |>
> >   ggplot() +
> >   aes(x = age, y = 1000 * hazard, col = sex, linetype = sex) +
> >   geom_line() +
> >   labs(
> >     x = "Age (years)",
> >     y = "Deaths per 1000 person-years",
> >     col = "Sex",
> >     linetype = "Sex"
> >   )
> > ```
> >
> > [![Two lines of deaths per 1000 person-years against age, from 1 to 40 years. The line for males rises steeply from age 13 to age 22, to about three times the height of the line for females, and both lines climb together after age 30.](proportional-hazards-models_files/figure-revealjs/cond-hazard-us-sex-1.png)](proportional-hazards-models_files/figure-revealjs/cond-hazard-us-sex-1.png "Figure 2.1: Conditional hazard functions of death for US males and females aged 1 to 40 years, at 2004 rates.")
> >
> > Figure 2.1: [Conditional hazard functions](#def-cond-hazard) of death for US males and females aged 1 to 40 years, at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).
>
> The curve for females is the [baseline hazard](#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$. At age 22, it is ${{{\mathbb{h}}_0}\mathopen{}\left(22\right)\mathclose{}} = 0.47$ deaths per 1000 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The [conditional hazard](#def-cond-hazard) for males at that age is ${{\mathbb{h}}\mathopen{}\left(22 \mid x= 1\right)\mathclose{}} = 1.42$ deaths per 1000 person-years.

> **NOTE:**
>
> **Definition 2.3 (Baseline cumulative hazard, base cumulative hazard, reference cumulative hazard)**
>
> The **baseline cumulative hazard** (also called the **base cumulative hazard** or **reference cumulative hazard**) is the [cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) for the subpopulation of individuals whose [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are all equal to their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level) [\[2, p. 283\]](#ref-klein2003survival). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ or $\Lambda_0(t)$:
>
> $${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} \tag{2.3}$$

> **NOTE:**
>
> **Example 2.2 (Baseline cumulative hazard for US females)** [Example 2.1](#exm-cond-hazard-us-sex) uses females as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). [Figure 2.2](#fig-base-cuhaz-us-sex) plots their [cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), which is the [baseline cumulative hazard](#def-base-cuhaz), if the 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) applied at every age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # rate_table comes from the figure code in @exm-cond-hazard-us-sex
> > female_rates <- rate_table[, "female", "2004"]
> > female_cuhaz <-
> >   tibble(yearly = female_rates * 365.25) |>
> >   mutate(
> >     age = row_number(),
> >     cumulative = cumsum(yearly)
> >   )
> > cuhaz_at_80 <- female_cuhaz |>
> >   filter(age == 80) |>
> >   pull(cumulative)
> >
> > female_cuhaz |>
> >   filter(age <= 100) |>
> >   ggplot() +
> >   aes(x = age, y = cumulative) +
> >   geom_line() +
> >   labs(x = "Age (years)", y = "Cumulative hazard of death")
> > ```
> >
> > [![A rising curve of the cumulative hazard of death against age. It stays below 0.1 until about age 60, then climbs more and more steeply, and passes 1 between ages 85 and 90.](proportional-hazards-models_files/figure-revealjs/base-cuhaz-us-sex-1.png)](proportional-hazards-models_files/figure-revealjs/base-cuhaz-us-sex-1.png "Figure 2.2: Baseline cumulative hazard of death for US females, at 2004 rates.")
> >
> > Figure 2.2: [Baseline cumulative hazard](#def-base-cuhaz) of death for US females, at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).
>
> Each yearly rate is constant for one year. The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the first 80 yearly rates is therefore the baseline cumulative hazard at age 80. It is ${{{\mathbb{H}}_0}\mathopen{}\left(80\right)\mathclose{}} = 0.51$.

> **NOTE:**
>
> **Definition 2.4 (Baseline survival function)**
>
> The **baseline survival function** is the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the subpopulation of individuals whose [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are all equal to their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level) [\[2, p. 283\]](#ref-klein2003survival):
>
> $${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}} \tag{2.4}$$

> **NOTE:**
>
> **Example 2.3 (Baseline survival for US females)** [Example 2.1](#exm-cond-hazard-us-sex) uses females as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). [Figure 2.3](#fig-baseline-surv-us-sex) plots their [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), which is the [baseline survival function](#def-baseline-surv), if the 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) applied at every age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # rate_table comes from the figure code in @exm-cond-hazard-us-sex
> > baseline_rates <- rate_table[, "female", "2004"]
> > baseline_surv <-
> >   tibble(yearly = baseline_rates * 365.25) |>
> >   mutate(
> >     age = row_number(),
> >     cumulative = cumsum(yearly),
> >     survival = exp(-cumulative)
> >   )
> > surv_at_80 <- baseline_surv |>
> >   filter(age == 80) |>
> >   pull(survival)
> >
> > baseline_surv |>
> >   ggplot() +
> >   aes(x = age, y = survival) +
> >   geom_line() +
> >   ylim(0, 1) +
> >   labs(x = "Age (years)", y = "Probability of survival")
> > ```
> >
> > [![A decreasing curve of the probability of survival against age. It stays above 0.9 until about age 60, drops steeply between ages 75 and 95, and is close to 0 by age 105.](proportional-hazards-models_files/figure-revealjs/baseline-surv-us-sex-1.png)](proportional-hazards-models_files/figure-revealjs/baseline-surv-us-sex-1.png "Figure 2.3: Baseline survival function for US females, at 2004 rates.")
> >
> > Figure 2.3: [Baseline survival function](#def-baseline-surv) for US females, at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a woman survives to age 80 is ${{\mathbb{S}_0}\mathopen{}\left(80\right)\mathclose{}} = 0.6$.

Now, let’s define ***how*** the hazard function depends on covariates. We use a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) to model the relationship between the hazard function, ${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, and the [linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), ${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, as in [Poisson models](../chapters/count-regression.llms.md#def-poisson-reg) for [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). The [inverse link function](../chapters/Intro-to-GLMs.llms.md#def-inverse-link) is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function), so the model never gives a negative [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) [\[4, p. 111\]](#ref-kleinbaum2012survival). We start with the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the hazard:

> **NOTE:**
>
> **Definition 2.5 (Log-hazard function, log-hazard)**
>
> The **log-hazard function**, or **log-hazard**, is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard). It is denoted $\eta(t)$:
>
> $$\eta(t) \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(t)\right\}\mathclose{}} \tag{2.5}$$

> **NOTE:**
>
> **Definition 2.6 (Conditional log-hazard function, conditional log-hazard)**
>
> The **conditional log-hazard function**, or **conditional log-hazard**, is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [conditional hazard function](#def-cond-hazard). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$:
>
> $${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \tag{2.6}$$

In contrast with Poisson regression, here ${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ depends on **both** $t$ **and** $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

> **NOTE:**
>
> **Definition 2.7 (Baseline log-hazard)**
>
> The **baseline log-hazard** is the [conditional log-hazard function](#def-cond-loghaz) for the subpopulation of individuals whose [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are all equal to their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${{\eta_0}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $${{\eta_0}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} \tag{2.7}$$

> **NOTE:**
>
> **Example 2.4 (Log-hazards of death for US males and females)** [Figure 2.4](#fig-loghaz-us-sex) plots the [natural logarithms](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the two [hazards](#def-cond-hazard) in [Figure 2.1](#fig-cond-hazard-us-sex).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # us_rates comes from the figure code in @exm-cond-hazard-us-sex
> > us_rates |>
> >   mutate(log_hazard = log(hazard)) |>
> >   ggplot() +
> >   aes(x = age, y = log_hazard, col = sex, linetype = sex) +
> >   geom_line() +
> >   labs(
> >     x = "Age (years)",
> >     y = "Log-hazard of death",
> >     col = "Sex",
> >     linetype = "Sex"
> >   )
> > ```
> >
> > [![Two lines of the log-hazard of death against age, from 1 to 40 years. Both lines fall to about -9 at age 10, where they meet. After age 12 the line for males is above the line for females, and the gap between them is widest in the early twenties.](proportional-hazards-models_files/figure-revealjs/loghaz-us-sex-1.png)](proportional-hazards-models_files/figure-revealjs/loghaz-us-sex-1.png "Figure 2.4: Conditional log-hazard functions of death for US males and females aged 1 to 40 years, at 2004 rates. Each hazard is in deaths per person-year.")
> >
> > Figure 2.4: [Conditional log-hazard functions](#def-cond-loghaz) of death for US males and females aged 1 to 40 years, at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). Each [hazard](#def-cond-hazard) is in deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years).
>
> The curve for females is the [baseline log-hazard](#def-base-loghaz). At age 22, the hazard for females is $4.71\times 10^{-4}$ deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), so the [log-hazard](#def-loghaz) is:
>
> $$\begin{aligned}
> {{\eta_0}\mathopen{}\left(22\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{4.71\times 10^{-4}\right\}\mathclose{}}
> && \text{(substitute the hazard)} \\
> &= -7.66
> && \text{(evaluate)}
> \end{aligned}
> \tag{2.8}$$
>
> For males, the log-hazard at age 22 is:
>
> $$\begin{aligned}
> {\eta\mathopen{}\left(22 \mid x= 1\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{0.00142\right\}\mathclose{}}
> && \text{(substitute the hazard)} \\
> &= -6.56
> && \text{(evaluate)}
> \end{aligned}
> \tag{2.9}$$

> **NOTE:**
>
> **Theorem 2.1 (The hazard is the exponential of the log-hazard)** The [conditional hazard function](#def-cond-hazard) is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [conditional log-hazard function](#def-cond-loghaz):
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \end{aligned}
> \tag{2.10}$$

> **NOTE:**
>
> *Proof*. The first step uses [Definition 2.6](#def-cond-loghaz):
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of conditional log-hazard)}
> \\
> &= {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \\ &\quad \text{(the exponential function inverts the logarithm)}
> \end{aligned}
> \tag{2.11}$$

> **NOTE:**
>
> **Definition 2.8 (difference in log-hazards)**
>
> The **difference in log-hazards** at time $t$ between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}$, is the [conditional log-hazard](#def-cond-loghaz) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ minus the conditional log-hazard for $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $$\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} \stackrel{\text{def}}{=}{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: the definition names the bare symbol, so later pages can use it -->
> \tag{2.12}$$

> **NOTE:**
>
> **Theorem 2.2 (The difference in log-hazards is the log of the hazard ratio)** Suppose that the [hazards](#def-cond-hazard) at time $t$ for the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ are both positive. Then the [difference in log-hazards](#def-diffloghaz) between $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ to $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \tag{2.13}$$

> **NOTE:**
>
> *Proof*. Using the [hazard ratio definition](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio):
>
> $$\begin{aligned}
> {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the difference in log-hazards)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of log-hazard)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}\right\}\mathclose{}}
> \\ &\quad \text{(difference of logarithms)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of hazard ratio)}
> \end{aligned}
> \tag{2.14}$$

> **NOTE:**
>
> **Corollary 2.1 (The hazard ratio is the exponential of the difference in log-hazards)** Under the conditions of [Theorem 2.2](#thm-diff-loghaz), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ to $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ at time $t$ is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [difference in log-hazards](#def-diffloghaz):
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \tag{2.15}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(the exponential function inverts the logarithm)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(the log-hazard-difference theorem)}
> \end{aligned}
> \tag{2.16}$$

> **NOTE:**
>
> **Definition 2.9 (difference in log-hazard from baseline)**
>
> The **difference in log-hazard from baseline** at time $t$ for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, is the [difference in log-hazards](#def-diffloghaz) between $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and the covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ of the [baseline hazard](#def-base-hazard):
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> \tag{2.17}$$

> **NOTE:**
>
> **Theorem 2.3 (The log-hazard is the baseline log-hazard plus the difference from baseline)** At each time $t$, the [conditional log-hazard](#def-cond-loghaz) for the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [baseline log-hazard](#def-base-loghaz) plus the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline):
>
> $${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \tag{2.18}$$

> **NOTE:**
>
> *Proof*. Start from the right-hand side:
>
> $$\begin{aligned}
> {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the difference from baseline)}
> \\
> &\stackrel{\text{def}}{=}{{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathopen{}\left({\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(definition of the difference in log-hazards)}
> \\
> &\stackrel{\text{def}}{=}{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} + \mathopen{}\left({\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(definition of baseline log-hazard)}
> \\
> &= {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \\ &\quad \text{(} {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} = 0 \text{)}
> \end{aligned}
> \tag{2.19}$$

> **NOTE:**
>
> **Definition 2.10 (Hazard ratio versus baseline)**
>
> The **hazard ratio versus baseline**, or **hazard factor**, for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at time $t$, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, is the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ to the covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ of the [baseline hazard](#def-base-hazard):
>
> $$\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} \stackrel{\text{def}}{=}{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} % <!-- check-fform-paren: allow: the definition names the bare symbol, so later pages can use it -->
> \tag{2.20}$$

> **NOTE:**
>
> **Corollary 2.2 (The hazard factor is the exponential of the difference in log-hazard from baseline)** [Corollary 2.1](#cor-hazard-ratio-diffloghaz) with $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ implies that the [hazard factor](#def-hr-vs-baseline) for the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at time $t$ is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline):
>
> $${\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \tag{2.21}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> \\ &\quad \text{(definition of hazard factor)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(the hazard-ratio corollary with } \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the difference from baseline)}
> \end{aligned}
> \tag{2.22}$$

> **NOTE:**
>
> **Corollary 2.3 (The difference in log-hazard from baseline equals the log of the hazard ratio versus baseline)** By [Theorem 2.2](#thm-diff-loghaz), the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline) is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard ratio versus baseline](#def-hr-vs-baseline) ${\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$:
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \tag{2.23}$$

> **NOTE:**
>
> *Proof*. The three steps use [Definition 2.9](#def-difflog-hazard-from-baseline), [Theorem 2.2](#thm-diff-loghaz), and [Definition 2.10](#def-hr-vs-baseline), in that order:
>
> $$\begin{aligned}
> {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> \\ &\quad \text{(definition of log-hazard difference from baseline)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(applying the log-hazard-difference theorem with } \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the hazard ratio versus baseline)}
> \end{aligned}
> \tag{2.24}$$

> **NOTE:**
>
> **Example 2.5 (Difference in log-hazards of death between US males and females)** In [Example 2.4](#exm-loghaz-us-sex), females are the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level), so the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline) compares males to females of the same age. [Figure 2.5](#fig-diffloghaz-us-sex) plots that difference against age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # us_rates comes from the figure code in @exm-cond-hazard-us-sex
> > us_diff_log_hazard <- us_rates |>
> >   tidyr::pivot_wider(names_from = sex, values_from = hazard) |>
> >   mutate(
> >     log_male = log(male),
> >     log_female = log(female),
> >     difference = log_male - log_female
> >   )
> > diff_at_22 <- us_diff_log_hazard |>
> >   filter(age == 22) |>
> >   pull(difference)
> > hazard_factor_22 <- diff_at_22 |>
> >   exp() |>
> >   scales::number(accuracy = 0.1)
> > quotient_22 <- haz_male_22 / haz_female_22
> > hazard_ratio_22 <- quotient_22 |>
> >   scales::number(accuracy = 0.1)
> >
> > us_diff_log_hazard |>
> >   ggplot() +
> >   aes(x = age, y = difference) +
> >   geom_line() +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   labs(
> >     x = "Age (years)",
> >     y = "Difference in log-hazards of death"
> >   )
> > ```
> >
> > [![One line of the difference in log-hazards against age, from 1 to 40 years. The line is between 0.1 and 0.3 from ages 1 to 8, dips just below 0 at ages 10 and 11, rises to a peak of 1.1 at age 22, and falls to about 0.5 by age 40.](proportional-hazards-models_files/figure-revealjs/diffloghaz-us-sex-1.png)](proportional-hazards-models_files/figure-revealjs/diffloghaz-us-sex-1.png "Figure 2.5: Difference in log-hazards of death between US males and females aged 1 to 40 years, at 2004 rates. The dashed line marks equal hazards.")
> >
> > Figure 2.5: [Difference in log-hazards](#def-diffloghaz) of death between US males and females aged 1 to 40 years, at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). The dashed line marks equal [hazards](#def-cond-hazard).
>
> The difference changes with age, so the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing males to females changes with age too. At age 22, [Equation 2.9](#eq-loghaz-us-male) and [Equation 2.8](#eq-loghaz-us-female) give the difference:
>
> $$\begin{aligned}
> {\Delta\eta\mathopen{}\left(22 \mid x= 1\right)\mathclose{}}
> &= -6.56 - \mathopen{}\left(-7.66\right)\mathclose{}
> && \text{(substitute the log-hazards)}
> \\
> &= 1.1
> && \text{(subtract)}
> \end{aligned}
> \tag{2.25}$$
>
> Then [Corollary 2.2](#cor-hazard-ratio-vs-baseline) gives the [hazard factor](#def-hr-vs-baseline) for males at age 22:
>
> $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(22 \mid x= 1\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{1.1\right\}\mathclose{}}
> && \text{(substitute the difference)}
> \\
> &\approx 3.0
> && \text{(evaluate)}
> \end{aligned}
> \tag{2.26}$$
>
> Dividing the two [hazards](#def-cond-hazard) in [Example 2.1](#exm-cond-hazard-us-sex) gives the same number: $1.42 / 0.47 \approx 3.0$.

As the second generalization, we let the base hazard, cumulative hazard, and survival functions depend on $t$, but not on any covariates (for now). We can do this using either parametric or semi-parametric approaches.

> **NOTE:**
>
> **Definition 2.11 (Cox proportional hazards model)** The **Cox proportional hazards model** for a [time-to-event outcome](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $T$ is a model where the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline) is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) that does not depend on the time $t$ [\[5\]](#ref-cox1972regression), [\[6\]](#ref-wikipedia_proportional_hazards):
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.27}$$

> **NOTE:**
>
> **Lemma 2.1 (The log-hazard is the baseline log-hazard plus a linear combination)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [conditional log-hazard](#def-cond-loghaz) at any time $t$ is the [baseline log-hazard](#def-base-loghaz) plus the [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.28}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(log-hazard decomposition)}
> \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(definition of the model)}
> \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \beta_1 x_1+ \dots + \beta_p x_p
> && \text{(definition of the dot product)}
> \end{aligned}
> \tag{2.29}$$
>
> The first step uses [Theorem 2.3](#thm-loghaz-decomp).

> **NOTE:**
>
> **Example 2.6 (An exposure that doubles the hazard of death at every age)** Suppose that an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) doubles the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of death of US females at every age. Let $x= 1$ for exposed females and $x= 0$ for unexposed females. The two groups then follow a [proportional hazards model](#def-ph-model) with one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\beta= {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \approx 0.69$. According to [Lemma 2.1](#lem-ph-lincomp), the [log-hazard](#def-loghaz) of exposed females at age $t$ is:
>
> $$\begin{aligned}
> {\eta\mathopen{}\left(t \mid x= 1\right)\mathclose{}}
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \beta\cdot 1
> && \text{(substitute } x= 1 \text{)}
> \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(substitute } \beta\text{)}
> \end{aligned}
> \tag{2.30}$$
>
> The curve for exposed females in [Figure 2.6](#fig-ph-lincomp) is the curve for unexposed females moved up by 0.69 at every age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # us_rates comes from the figure code in @exm-cond-hazard-us-sex
> > female_rates <- us_rates |> filter(sex == "female")
> > unexposed_loghaz <- female_rates |>
> >   mutate(group = "unexposed", log_hazard = log(hazard))
> > exposed_loghaz <- female_rates |>
> >   mutate(group = "exposed", log_hazard = log(2 * hazard))
> > unexposed_loghaz |>
> >   bind_rows(exposed_loghaz) |>
> >   ggplot() +
> >   aes(x = age, y = log_hazard, col = group, linetype = group) +
> >   geom_line() +
> >   labs(
> >     x = "Age (years)",
> >     y = "Log-hazard of death",
> >     col = "Group",
> >     linetype = "Group"
> >   )
> > ```
> >
> > [![Two lines of the log-hazard of death against age, from 1 to 40 years. Both lines fall until age 10 and then rise. The line for exposed females is above the line for unexposed females by the same distance at every age.](proportional-hazards-models_files/figure-revealjs/ph-lincomp-1.png)](proportional-hazards-models_files/figure-revealjs/ph-lincomp-1.png "Figure 2.6: Log-hazard functions of death for US females aged 1 to 40 years at 2004 rates, and for females with a supposed exposure that doubles the hazard at every age.")
> >
> > Figure 2.6: [Log-hazard functions](#def-cond-loghaz) of death for US females aged 1 to 40 years at 2004 [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), and for females with a supposed [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that doubles the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at every age.
>
> The gap between the curves for males and females in [Figure 2.4](#fig-loghaz-us-sex) changes with age, so no [proportional hazards model](#def-ph-model) whose only [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is sex describes them.

In a proportional hazards model, the [baseline log-hazard](#def-base-loghaz) is analogous to the intercept term in a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm), except that the baseline log-hazard depends on time, $t$.

> **NOTE:**
>
> **Lemma 2.2 (The difference in log-hazards is linear in the covariates)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [difference in log-hazards](#def-diffloghaz) between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time $t$:
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.31}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the difference in log-hazards)}
> \\
> &= \mathopen{}\left[{{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right]\mathclose{} - \mathopen{}\left[{{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right]\mathclose{}
> \\ &\quad \text{(log-hazard in a proportional hazards model)}
> \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(distribute the subtraction)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(} {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} - {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} = 0 \text{)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{2.32}$$
>
> The second step uses [Lemma 2.1](#lem-ph-lincomp).

> **NOTE:**
>
> **Theorem 2.4 (The hazard ratio is the exponential of** $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time) In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of the [difference in covariate patterns](../chapters/logistic-regression.llms.md#def-diff-covs) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time $t$:
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{2.33}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(ratio from log-hazards)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the difference)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(difference in log-hazards)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of } \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \end{aligned}
> \tag{2.34}$$
>
> The second and third steps repeat the proof of [Corollary 2.1](#cor-hazard-ratio-diffloghaz), and the fourth step uses [Lemma 2.2](#lem-diffloghaz-ph).

The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) in a [proportional hazards model](#def-ph-model) is the same at every time $t$, so we can [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) it without $t$:

$${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} \tag{2.35}$$

> **NOTE:**
>
> **Lemma 2.3 (The difference in log-hazard from baseline is the linear combination)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [difference in log-hazard from baseline](#def-difflog-hazard-from-baseline) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time $t$:
>
> $${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{2.36}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> && \text{(definition of the difference from baseline)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(difference in log-hazards, } \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(subtract the zero vector)}
> \end{aligned}
> \tag{2.37}$$
>
> The second step uses [Lemma 2.2](#lem-diffloghaz-ph).

> **NOTE:**
>
> **Theorem 2.5 (The hazard factor is the exponential of the linear combination)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [hazard factor](#def-hr-vs-baseline) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time $t$:
>
> $${\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \tag{2.38}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> && \text{(definition of the hazard factor)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(hazard factor from log-hazards)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(difference in log-hazard from baseline)}
> \end{aligned}
> \tag{2.39}$$
>
> The second step uses [Corollary 2.2](#cor-hazard-ratio-vs-baseline), and the third step uses [Lemma 2.3](#lem-ph-diffloghaz-0).

> **NOTE:**
>
> **Theorem 2.6 (The hazard is the baseline hazard times the hazard factor)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [conditional hazard](#def-cond-hazard) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [baseline hazard](#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ times the [hazard factor](#def-hr-vs-baseline) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, which does not depend on time:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \tag{2.40}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(hazard from log-hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(log-hazard in a proportional hazards model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{{\eta_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(exponential of a sum)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(baseline hazard from baseline log-hazard)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \\ &\quad \text{(hazard factor under proportional hazards)}
> \end{aligned}
> \tag{2.41}$$
>
> The last step uses [Theorem 2.5](#thm-hazard-ratio-vs-baseline-ph).

> **NOTE:**
>
> **Definition 2.12 (Risk score, hazard multiplier, partial hazard)**
>
> Suppose that a [proportional hazards model](#def-ph-model) holds, and that its [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The **risk score** of a subject, also called the **hazard multiplier** or the **partial hazard**, is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and the subject’s [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [\[7\]](#ref-therneau2026survival):
>
> $${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{2.42}$$

> **NOTE:**
>
> **Example 2.7 (Risk score of an exposed 70-year-old)**
>
> Suppose that a [proportional hazards model](#def-ph-model) has two [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):
>
> - $x_1$ is 1 for exposed subjects and 0 for unexposed subjects;
> - $x_2$ is age in decades above 50.
>
> Suppose that $\text{e}^{\beta_1} = 2$ and $\text{e}^{\beta_2} = 1.5$. An exposed subject aged 70 has $x_1 = 1$ and $x_2 = 2$. The [risk score](#def-risk-score) of this subject is:
>
> $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1 \cdot 1 + \beta_2 \cdot 2\right\}\mathclose{}}
> && \text{(definition of the risk score)}
> \\
> &= \text{e}^{\beta_1} \cdot\mathopen{}\left(\text{e}^{\beta_2}\right)\mathclose{}^2
> && \text{(exponential of a sum)}
> \\
> &= 2 \cdot 1.5^2
> && \text{(substitute the two values)}
> \\
> &= 4.5
> && \text{(arithmetic)}
> \end{aligned}
> \tag{2.43}$$
>
> At every time, this subject’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is 4.5 times the [baseline hazard](#def-base-hazard), which is the hazard of an unexposed subject aged 50.

> **NOTE:**
>
> *Remark 2.1* (The risk score is a theoretical quantity). The [risk score](#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ is a theoretical quantity depending on the true (unknown) parameter $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> *Remark 2.2* (Some sources give the name “risk score” to the linear predictor ). Some sources use the name [risk score](#def-risk-score) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the quantity defined here [\[2, pp. 381–382\]](#ref-klein2003survival). A negative “risk score” in a published table or figure is a value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, since ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ is always positive.

> **NOTE:**
>
> **Theorem 2.7 (The log-hazard is the baseline log-hazard plus a linear combination of the covariates)** If ${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ and ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$, then the [log-hazard](#def-loghaz) is the [baseline log-hazard](#def-base-loghaz) plus a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors):
>
> $${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \beta_1x_1+\cdots+\beta_px_p
> \tag{2.44}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} && \text{(definition of log-hazard)} \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} && \text{(first hypothesis)} \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} && \text{(logarithm of a product)} \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} && \text{(definition of } {{\eta_0}\mathopen{}\left(t\right)\mathclose{}}\text{)} \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}\right\}\mathclose{}} && \text{(second hypothesis)} \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}&& \text{(log inverts exp)} \\
> &= {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \beta_1x_1+\cdots+\beta_px_p && \text{(definition of dot product)}
> \end{aligned}
> \tag{2.45}$$

> **NOTE:**
>
> **Example 2.8 (Log-hazards of relapse with and without 6-MP)** In the [6-MP leukemia trial](../chapters/nonparametric-survival-analysis.llms.md#exm-6mp-leukemia), suppose that the time to relapse has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) in each arm. Let $x= 1$ for 6-MP and $x= 0$ for placebo. Each arm’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by its number of relapses divided by its person-weeks of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up):
>
> Show R code
>
> ``` downlit
> data(drug6mp, package = "KMsurv")
> haz_placebo <- nrow(drug6mp) / sum(drug6mp$t1) # all of them relapsed
> haz_6mp <- sum(drug6mp$relapse) / sum(drug6mp$t2)
> beta_6mp <- log(haz_6mp / haz_placebo)
> ```
>
> These [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are 0.115 relapses per week on placebo and 0.025 on 6-MP. The [baseline log-hazard](#def-base-loghaz) is ${\operatorname{log}\mathopen{}\left\{0.115\right\}\mathclose{}} = -2.16$, and the estimated [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is $\hat{\beta}= -1.53$. By [Theorem 2.7](#thm-ph-also), the [log-hazard](#def-loghaz) on 6-MP is their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), $-3.69$, which is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of 0.025.

> **NOTE:**
>
> **Definition 2.13 (Semi-parametric model)**
>
> A **semi-parametric model** is a family of [probability distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) whose description has two parts [\[8\]](#ref-wikipedia_semi-parametric_model):
>
> - one or more parameters
> - an unknown function, whose shape the model leaves unspecified

The [Cox proportional hazards model](#def-ph-model) is [semi-parametric](#def-semi-parametric-model), because the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) depends on estimated parameters but the [base hazard function](#def-base-hazard) is unspecified. There is no constant term in $\Delta\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, because it is absorbed in the base hazard.

> **NOTE:**
>
> **Example 2.9 (The Cox model is semi-parametric)** In a clinical trial, 42 children with leukemia received either 6-MP or a placebo [\[9\]](#ref-freireich1963effect). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the time to relapse. Let $x= 1$ for the 6-MP group and $x= 0$ for the placebo group. The [Cox proportional hazards model](#def-ph-model) for these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid x\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\beta x\right\}\mathclose{}} \tag{2.46}$$
>
> It has one parameter, $\beta$. Its unspecified function is the [baseline hazard](#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$.
>
> Show R code
>
> ``` downlit
> library(survival)
> data(drug6mp, package = "KMsurv")
> relapse_data <- data.frame(
>   time = c(drug6mp$t1, drug6mp$t2),
>   relapse = c(rep(1, nrow(drug6mp)), drug6mp$relapse),
>   on_6mp = rep(c(0, 1), each = nrow(drug6mp))
> )
> relapse_cox <- coxph(
>   Surv(time, relapse) ~ on_6mp,
>   data = relapse_data
> )
> stopifnot(relapse_cox$iter < coxph.control()$iter.max)
> relapse_base <- basehaz(relapse_cox, centered = FALSE)
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is $\hat{\beta}= -1.57$. [Figure 2.7](#fig-semi-parametric-cox) shows the estimated [baseline cumulative hazard](#def-base-cuhaz). The model leaves the shape of this curve unspecified, so the shape comes from the data.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > cox_step <- rbind(data.frame(hazard = 0, time = 0), relapse_base)
> > cox_step_plot <- ggplot(cox_step) +
> >   aes(x = time, y = hazard) +
> >   geom_step() +
> >   labs(x = "Time (weeks)", y = "Baseline cumulative hazard") +
> >   theme_bw()
> > cox_step_plot
> > ```
> >
> > [![Step function of the estimated baseline cumulative hazard against weeks since the start of treatment. It rises from 0 to about 3.9 in steps of unequal height and width. Its longest flat stretches are from week 17 to week 22 and from week 23 to week 35.](proportional-hazards-models_files/figure-revealjs/unnamed-chunk-1-1.png)](proportional-hazards-models_files/figure-revealjs/unnamed-chunk-1-1.png "Figure 2.7: The baseline cumulative hazard estimated with the Cox model rises only at the observed relapse times.")
> >
> > Figure 2.7: The [baseline cumulative hazard](#def-base-cuhaz) [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with the [Cox model](#def-ph-model) rises only at the observed relapse times.

> **NOTE:**
>
> **Example 2.10 (An exponential model is not semi-parametric (counterexample))** Suppose that the [baseline hazard](#def-base-hazard) in [Equation 2.46](#eq-semi-parametric-cox) is a constant, ${\lambda}_0$:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid x\right)\mathclose{}} = {\lambda}_0 {\operatorname{exp}\mathopen{}\left\{\beta x\right\}\mathclose{}}
> \tag{2.47}$$
>
> The two parameters of this [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) are ${\lambda}_0$ and $\beta$. The model leaves no function unspecified, so it is a [parametric model](https://morrison-lab.github.io/lds/chapters/first-model.html#def-parametric-model).
>
> Show R code
>
> ``` downlit
> relapse_exp <- survreg(
>   Surv(time, relapse) ~ on_6mp,
>   data = relapse_data,
>   dist = "exponential"
> )
> stopifnot(relapse_exp$iter < survreg.control()$maxiter)
> # survreg() models log(time), so both signs change
> exp_estimates <- c(
>   base_hazard = exp(-coef(relapse_exp)[["(Intercept)"]]),
>   beta = -coef(relapse_exp)[["on_6mp"]]
> )
> ```
>
> The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are $\hat{{\lambda}}_0 = 0.115$ relapses per week and $\hat{\beta}= -1.53$. In [Figure 2.8](#fig-semi-parametric-counterexample), the exponential model’s [baseline cumulative hazard](#def-base-cuhaz) is the straight line $\hat{{\lambda}}_0 t$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cox_step_plot +
> >   geom_line(
> >     aes(y = exp_estimates[["base_hazard"]] * time),
> >     color = "#D55E00"
> >   )
> > ```
> >
> > [![The step function from the Cox model, with the straight line from the exponential model added in orange. The line lies slightly above the steps for the first 8 weeks and crosses them several times after that. The largest gap is at week 23, where the steps reach 3.9 and the line is at 2.7.](proportional-hazards-models_files/figure-revealjs/unnamed-chunk-2-1.png)](proportional-hazards-models_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 2.8: The exponential model forces the baseline cumulative hazard to be a line, and the Cox model does not. The line is the exponential model, and the step function is the Cox model.")
> >
> > Figure 2.8: The [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) forces the [baseline cumulative hazard](#def-base-cuhaz) to be a line, and the [Cox model](#def-ph-model) does not. The line is the exponential model, and the step function is the Cox model.

Alternatively, we could define $\beta_0(t) \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}$, and then:

$${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \beta_0(t) + \beta_1x_1+\cdots+\beta_px_p
\tag{2.48}$$

> **NOTE:**
>
> **Definition 2.14 (Proportional hazards)** The [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of an event time $T$ given covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ has **proportional hazards** if the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) $\text{ϙ}_{{\mathbb{h}}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2)$ between any two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2$ has the same value at every time $t$ [\[6\]](#ref-wikipedia_proportional_hazards). That shared value is denoted $\text{ϙ}_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1,\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2)$:
>
> $$\text{ϙ}_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1,\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2) \stackrel{\text{def}}{=}\text{ϙ}_{{\mathbb{h}}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2) \tag{2.49}$$

The [proportional hazards model](#def-ph-model) requires this property, so the property is a structural limitation of the model. It is called the [proportional hazards assumption](#def-pha).

> **NOTE:**
>
> **Corollary 2.4 (A proportional hazards model has proportional hazards)** In a [proportional hazards model](#def-ph-model), the [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) has [proportional hazards](#def-pha): [Theorem 2.4](#thm-hazard-ratio-ph) implies that the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between any two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2$ is the same at any two times $t_1$ and $t_2$.
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t_1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}} = {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t_2 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}
> \tag{2.50}$$

> **NOTE:**
>
> *Proof*. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the model’s [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t_1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(hazard ratio at time } t_1 \text{)}
> \\
> &= {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t_2 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}
> && \text{(hazard ratio at time } t_2 \text{)}
> \end{aligned}
> \tag{2.51}$$
>
> Both steps use [Theorem 2.4](#thm-hazard-ratio-ph), whose right-hand side does not depend on time.

> **NOTE:**
>
> **Example 2.11 (One hazard ratio for all times)**
>
> In [Example 2.7](#exm-risk-score), $\text{e}^{\beta_1} = 2$ for [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and $\text{e}^{\beta_2} = 1.5$ for each decade of age above 50. An exposed subject aged 60 has the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 = {(1, 1)}^{\top}$, and an unexposed subject aged 70 has $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2 = {(0, 2)}^{\top}$. According to [Theorem 2.4](#thm-hazard-ratio-ph), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between these two subjects at time $t$ is:
>
> $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 : \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{(1, -1)}^{\top} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(subtract the two patterns)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1 - \beta_2\right\}\mathclose{}}
> && \text{(definition of the dot product)}
> \\
> &= \frac{\text{e}^{\beta_1}}{\text{e}^{\beta_2}}
> && \text{(exponential of a difference)}
> \\
> &= \frac{2}{1.5}
> && \text{(substitute the two values)}
> \\
> &= \frac{4}{3}
> && \text{(multiply top and bottom by 2)}
> \end{aligned}
> \tag{2.52}$$
>
> No step uses the value of $t$, in agreement with [Corollary 2.4](#cor-ph-model-pha). At every time, the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the exposed subject is $4/3$ times the hazard of the unexposed subject, whatever the [baseline hazard](#def-base-hazard) is.

> **NOTE:**
>
> **Theorem 2.8 (A hazard ratio is the ratio of the two hazard factors)** In a [proportional hazards model](#def-ph-model), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of their [hazard factors](#def-hr-vs-baseline):
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = \frac{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> \tag{2.53}$$

> **NOTE:**
>
> *Proof*. At any time $t$:
>
> $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> && \text{(definition of the hazard ratio)}
> \\
> &= \frac{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> && \text{(hazard decomposition)}
> \\
> &= \frac{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> && \text{(divide top and bottom by } {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \text{)}
> \end{aligned}
> \tag{2.54}$$
>
> The second step uses [Theorem 2.6](#thm-ph-haz-decomp).

> **NOTE:**
>
> **Example 2.12 (Exposed and unexposed 70-year-olds)**
>
> In [Example 2.7](#exm-risk-score), the exposed subject aged 70 has a [hazard factor](#def-hr-vs-baseline) of 4.5. An unexposed subject aged 70 has $x_1 = 0$ and $x_2 = 2$, so the hazard factor of the unexposed subject is $1.5^2 = 2.25$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be the exposed subject’s [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and let $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be the unexposed subject’s. According to [Theorem 2.8](#thm-haz-ratio-notations), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between these two subjects is:
>
> $$\begin{aligned}
> \frac{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> &= \frac{4.5}{2.25}
> && \text{(substitute the two hazard factors)}
> \\
> &= 2
> && \text{(divide)}
> \end{aligned}
> \tag{2.55}$$
>
> This hazard ratio equals $\text{e}^{\beta_1}$, because the two subjects have the same age.

> **NOTE:**
>
> **Proposition 2.1 (The covariate pattern of the baseline hazard has a hazard factor of 1)** In a [proportional hazards model](#def-ph-model), the [hazard factor](#def-hr-vs-baseline) of the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ is 1:
>
> $${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}} = 1
> \tag{2.56}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(hazard factor in the model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{0\right\}\mathclose{}}
> && \text{(dot product with the zero vector)}
> \\
> &= 1
> && \text{(exponential of 0)}
> \end{aligned}
> \tag{2.57}$$
>
> The first step uses [Theorem 2.5](#thm-hazard-ratio-vs-baseline-ph).

> **NOTE:**
>
> **Example 2.13 (An unexposed 50-year-old)**
>
> In [Example 2.7](#exm-risk-score), an unexposed subject aged 50 has $x_1 = 0$ and $x_2 = 0$, so the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) of this subject is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. The [hazard factor](#def-hr-vs-baseline) is $2^0 \cdot 1.5^0 = 1$, which agrees with [Proposition 2.1](#prp-haz-factor-baseline).

> **NOTE:**
>
> **Theorem 2.9 (The log hazard ratio is a linear combination of the covariate differences)** If ${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, then the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the elements of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $${\operatorname{log}\mathopen{}\left\{\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}\right\}\mathclose{}} = (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.58}$$

> **NOTE:**
>
> *Proof*. This proof uses [Lemma 2.2](#lem-diffloghaz-ph).
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a quotient)}
> \\
> &= {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - {\eta\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> \\ &\quad \text{(definition of log-hazard)}
> \\
> &= {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> \\ &\quad \text{(definition of log-hazard difference)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(log-hazard difference lemma)}
> \end{aligned}
> \tag{2.59}$$

> **NOTE:**
>
> **Example 2.14 (Log hazard ratios for 6-MP and placebo)** In [Example 2.8](#exm-ph-also), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for 6-MP is $\hat{\beta}= -1.53$. By [Theorem 2.9](#thm-diff-loghaz-lincom), the estimated [log hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) are:
>
> - $(1 - 0) \cdot (-1.53) = -1.53$ for 6-MP compared with placebo
> - $(0 - 1) \cdot (-1.53) = 1.53$ for placebo compared with 6-MP
>
> Exponentiating gives [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of 0.22 for 6-MP compared with placebo and 4.6 for placebo compared with 6-MP.

> **NOTE:**
>
> **Theorem 2.10 (The log hazard ratio for one covariate is the covariate’s difference times its coefficient)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) that have different values of only one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), $x_j$. Then the [log hazard ratio](#def-diffloghaz) is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in $x_j$ times the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$:
>
> $${\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}} = {\mathopen{}\left(x_j - x^*_j\right)\mathclose{}} \cdot\beta_j
> \tag{2.60}$$
>
> That is, the log hazard ratio is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the difference in $x_j$, and the constant of proportionality is $\beta_j$.

> **NOTE:**
>
> *Proof*. The second step uses [Theorem 2.9](#thm-diff-loghaz-lincom). Here, $p$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the number of [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\
> &= {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(log hazard ratio in a proportional hazards model)}
> \\
> &= {\sum_{k=1}^{p} \mathopen{}\left({\mathopen{}\left(x_k - x^*_k\right)\mathclose{}} \cdot\beta_k\right)\mathclose{}}
> \\ &\quad \text{(definition of the dot product)}
> \\
> &= {\mathopen{}\left(x_j - x^*_j\right)\mathclose{}} \cdot\beta_j
> \\ &\quad \text{(every other difference is 0)}
> \end{aligned}
> \tag{2.61}$$

> **NOTE:**
>
> **Example 2.15 (White blood cells and leukemia relapse)** The `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) come from the [6-MP leukemia trial](../chapters/nonparametric-survival-analysis.llms.md#exm-6mp-leukemia). This example uses two of the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that they record for each patient:
>
> - `rx`: the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), which is `standard` for placebo and `new` for 6-MP
> - `logwbc`: the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the patient’s white blood cell measurement
>
> A [proportional hazards model](#def-ph-model) with both covariates has these [estimated coefficients](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle):
>
> Show R code
>
> ``` downlit
> wbc_cox <- survival::coxph(surv ~ rx + logwbc, data = anderson)
> coef(wbc_cox) |> round(3)
> #>  rxnew logwbc 
> #> -1.386  1.691
> ```
>
> Show R code
>
> ``` downlit
> beta_new <- unname(coef(wbc_cox)["rxnew"])
> beta_wbc <- unname(coef(wbc_cox)["logwbc"])
> log_hr_half <- 0.5 * beta_wbc
> c(half_unit = log_hr_half, one_unit = beta_wbc) |> round(2)
> #> half_unit  one_unit 
> #>      0.85      1.69
> ```
>
> Consider two patients on the same treatment, one with `logwbc` equal to 3.5 and the other with `logwbc` equal to 3. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log hazard ratio](#def-diffloghaz) of relapse for the first patient compared with the second is:
>
> $$\begin{aligned}
> {\mathopen{}\left(3.5 - 3\right)\mathclose{}} \cdot 1.69
> &= 0.5 \cdot 1.69
> && \text{(subtract)}
> \\
> &\approx 0.85
> && \text{(multiply)}
> \end{aligned}
> \tag{2.62}$$
>
> [Figure 2.9](#fig-ph-one-covariate) shows the log hazard ratio as a straight line in `logwbc`.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wbc_values <- seq(1.5, 5, by = 0.5)
> > wbc_arms <- c("placebo", "6-MP")
> > wbc_lines <- tidyr::expand_grid(logwbc = wbc_values, arm = wbc_arms) |>
> >   dplyr::mutate(
> >     log_hr = beta_wbc * (logwbc - 3) + beta_new * (arm == "6-MP")
> >   )
> > ggplot2::ggplot(wbc_lines) +
> >   ggplot2::aes(x = logwbc, y = log_hr, color = arm, linetype = arm) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = "Log of the white blood cell measurement",
> >     y = "Log hazard ratio of relapse",
> >     color = "Treatment",
> >     linetype = "Treatment"
> >   )
> > ```
> >
> > [![Log hazard ratio of relapse compared with a placebo patient whose log white blood cell measurement is 3, against that log measurement from 1.5 to 5. Two parallel rising lines cross the plot, one for placebo and a lower one for 6-MP.](proportional-hazards-models_files/figure-revealjs/ph-wbc-plot-1.png)](proportional-hazards-models_files/figure-revealjs/ph-wbc-plot-1.png "Figure 2.9: Estimated log hazard ratio of leukemia relapse, compared with a patient on placebo whose logwbc is 3. Both lines have slope 1.69, the coefficient of logwbc.")
> >
> > Figure 2.9: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log hazard ratio](#def-diffloghaz) of leukemia relapse, compared with a patient on placebo whose `logwbc` is 3. Both lines have [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 1.69, the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of `logwbc`.

> **NOTE:**
>
> **Corollary 2.5 (The exponential of a coefficient is the hazard ratio for a one-unit difference)** Under the conditions of [Theorem 2.10](#thm-ph-one-covariate), suppose that $x_j$ is one unit larger in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ than in $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. Then the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$:
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}
> \tag{2.63}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(the exponential function inverts the logarithm)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\mathopen{}\left(x_j - x^*_j\right)\mathclose{}} \cdot\beta_j\right\}\mathclose{}}
> \\ &\quad \text{(log hazard ratio for one covariate)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{1 \cdot\beta_j\right\}\mathclose{}}
> \\ &\quad \text{(the difference is one unit)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}
> \\ &\quad \text{(multiply by 1)}
> \end{aligned}
> \tag{2.64}$$

> **NOTE:**
>
> **Example 2.16 (Hazard ratios of leukemia relapse from two coefficients)** [Example 2.15](#exm-ph-one-covariate) gives the [estimated coefficients](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $-1.39$ for 6-MP and $1.69$ for `logwbc`. Their [exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) are [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio):
>
> Show R code
>
> ``` downlit
> hr_new <- exp(beta_new)
> hr_wbc <- exp(beta_wbc)
> c(six_mp = hr_new, logwbc = hr_wbc) |> round(2)
> #> six_mp logwbc 
> #>   0.25   5.42
> ```
>
> - **[Treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure):** at every time, the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of relapse for a patient on 6-MP is 0.25 times that of a patient on placebo with the same `logwbc`.
> - **White blood cells:** at every time, the estimated hazard of relapse is 5.4 times as high for a patient whose `logwbc` is one unit larger than that of another patient on the same treatment.

> **NOTE:**
>
> *Remark 2.3* (Reading a coefficient with the general procedure). The [general procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) leads to the same reading of $\beta_j$ as [Theorem 2.10](#thm-ph-one-covariate). Its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) here is ${\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. If the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $x_j$ is [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var), [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ with respect to $x_j$. If $x_j$ is [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var), take the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) for one unit. Either way, the values of the other covariates stay the same.

> **NOTE:**
>
> *Remark 2.4* (Covariates shift the log-hazard curve up or down).
>
> In a [proportional hazards model](#def-ph-model), [Equation 2.28](#eq-ph-lincomp) shows that [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) effects combine by addition in the [log-hazard](#def-loghaz):
>
> $${\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.65}$$
>
> The term $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ does not depend on time. The log-hazard curves for two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) are therefore vertical shifts of each other, as in [Figure 2.6](#fig-ph-lincomp). Wikipedia’s article on the model explains [why it is called “proportional”](https://en.wikipedia.org/wiki/Proportional_hazards_model#Why_it_is_called_%22proportional%22).

## 2.1 Additional properties of the proportional hazards model

> **NOTE:**
>
> **Theorem 2.11 (The cumulative hazard is the hazard factor times the baseline cumulative hazard)** In a [proportional hazards model](#def-ph-model) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [hazard factor](#def-hr-vs-baseline) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ times the [baseline cumulative hazard](#def-base-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $${{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} {{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}
> \tag{2.66}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\int_{u=0}^t {{\mathbb{h}}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}du
> && \text{(definition of cumulative hazard)}
> \\
> &= \int_{u=0}^t {{{\mathbb{h}}_0}\mathopen{}\left(u\right)\mathclose{}}{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}du
> && \text{(proportional hazards)}
> \\
> &= {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\int_{u=0}^t {{{\mathbb{h}}_0}\mathopen{}\left(u\right)\mathclose{}}du
> && \text{(} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \text{ does not depend on } u\text{)}
> \\
> &\stackrel{\text{def}}{=}{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}
> && \text{(definition of } {{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{2.67}$$
>
> The second step uses [Theorem 2.6](#thm-ph-haz-decomp).

> **NOTE:**
>
> **Example 2.17 (Cumulative hazards of relapse with and without 6-MP)** In [Example 2.8](#exm-ph-also), the baseline (placebo) [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is constant, so the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [baseline cumulative hazard](#def-base-cuhaz) at 10 weeks is $10 \cdot 0.115 = 1.15$. The [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) factor for 6-MP is ${\operatorname{exp}\mathopen{}\left\{-1.53\right\}\mathclose{}} = 0.217$. By [Theorem 2.11](#thm-ph-cuhaz), the estimated [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at 10 weeks on 6-MP is $0.217 \cdot 1.15 = 0.25$. In [Figure 2.10](#fig-ph-cuhaz), the height of the 6-MP line is the same [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of the placebo line at every time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > arms <- c("Placebo", "6-MP")
> > relapse_times <- tibble::tibble(
> >   time = c(drug6mp$t1, drug6mp$t2),
> >   relapse = c(rep(1, nrow(drug6mp)), drug6mp$relapse),
> >   arm = factor(rep(arms, each = nrow(drug6mp)), levels = arms)
> > )
> > relapse_na <- survival::survfit(
> >   survival::Surv(time, relapse) ~ arm,
> >   data = relapse_times
> > )
> > relapse_cuhaz <- tibble::tibble(
> >   time = relapse_na$time,
> >   cuhaz = relapse_na$cumhaz,
> >   arm = factor(rep(arms, relapse_na$strata), levels = arms)
> > )
> > relapse_lines <- tibble::tibble(
> >   time = c(0, max(drug6mp$t1), 0, max(drug6mp$t2)),
> >   arm = factor(rep(arms, each = 2), levels = arms),
> >   cuhaz = time * rep(c(haz_placebo, haz_6mp), each = 2)
> > )
> > ggplot2::ggplot(relapse_lines) +
> >   ggplot2::aes(x = time, y = cuhaz, color = arm) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::geom_step(data = relapse_cuhaz, linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Weeks since randomization",
> >     y = "Cumulative hazard of relapse",
> >     color = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Cumulative hazard of relapse against weeks since randomization, from 0 to 35. The straight line for placebo rises from 0 to 2.7 at 23 weeks, and its step curve runs a little below it until a last jump to 3.5. The straight line for 6-MP rises from 0 to 0.9 at 35 weeks, with its step curve close to it.](proportional-hazards-models_files/figure-revealjs/ph-6mp-cuhaz-plot-1.png)](proportional-hazards-models_files/figure-revealjs/ph-6mp-cuhaz-plot-1.png "Figure 2.10: The cumulative hazard of relapse on 6-MP is a constant fraction of the cumulative hazard on placebo in the exponential model. Solid lines show that model, and dashed steps show Nelson-Aalen estimates.")
> >
> > Figure 2.10: The [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse on 6-MP is a constant [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of the cumulative hazard on placebo in the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential). Solid lines show that model, and dashed steps show [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est).

> **NOTE:**
>
> **Theorem 2.12 (Log cumulative hazards are parallel under proportional hazards)** Suppose that a [proportional hazards model](#def-ph-model) holds, with [baseline cumulative hazard](#def-base-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ and [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Then at every time $t$ with a positive baseline cumulative hazard ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$, the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the log of the baseline cumulative hazard plus the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, which does not depend on $t$:
>
> $${\operatorname{log}\mathopen{}\left\{{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.68}$$

> **NOTE:**
>
> *Proof*. The first step uses [Theorem 2.11](#thm-ph-cuhaz), and the third uses [Theorem 2.5](#thm-hazard-ratio-vs-baseline-ph):
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} {{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(cumulative hazards are proportional)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(log of a product)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(risk score under the model)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(the log inverts the exponential)}
> \end{aligned}
> \tag{2.69}$$

> **NOTE:**
>
> **Example 2.18 (Log cumulative hazards of relapse with and without 6-MP)** In [Example 2.17](#exm-ph-cuhaz), the [estimated coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for 6-MP is $-1.53$. [Theorem 2.12](#thm-log-cuhaz-parallel) then says that the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) on 6-MP is 1.53 below its value on placebo, at every time. [Figure 2.11](#fig-log-cuhaz-parallel) shows this constant vertical gap.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > relapse_weeks <- 1:35
> > relapse_log_lines <- tidyr::expand_grid(time = relapse_weeks, arm = arms) |>
> >   dplyr::mutate(
> >     rate = dplyr::if_else(arm == "6-MP", haz_6mp, haz_placebo),
> >     cuhaz = rate * time,
> >     arm = factor(arm, levels = arms)
> >   )
> > relapse_steps <- relapse_cuhaz |> dplyr::filter(cuhaz > 0)
> > ggplot2::ggplot(relapse_log_lines) +
> >   ggplot2::aes(x = time, y = log(cuhaz), color = arm) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::geom_step(data = relapse_steps, linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Weeks since randomization",
> >     y = "Log cumulative hazard of relapse",
> >     color = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Log cumulative hazard of relapse against weeks since randomization, from 1 to 35. Two smooth curves rise steeply at first and then flatten. The 6-MP curve stays the same distance below the placebo curve. Each arm's step curve stays near its smooth curve after the first few weeks.](proportional-hazards-models_files/figure-revealjs/ph-6mp-log-cuhaz-plot-1.png)](proportional-hazards-models_files/figure-revealjs/ph-6mp-log-cuhaz-plot-1.png "Figure 2.11: The log cumulative hazards of relapse on 6-MP and on placebo are parallel in the exponential model. Solid curves show that model, and dashed steps show the logs of the Nelson-Aalen estimates.")
> >
> > Figure 2.11: The [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse on 6-MP and on placebo are parallel in the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential). Solid curves show that model, and dashed steps show the logs of the [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est).

> **NOTE:**
>
> **Corollary 2.6 (The log of the negative log of survival is linear in the covariates)** Let the [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $T$ be a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv). Suppose that a [proportional hazards model](#def-ph-model) holds, with [baseline survival function](#def-baseline-surv) ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}$ and [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. [Theorem 2.12](#thm-log-cuhaz-parallel) then implies the following equation. At every time $t$ where the baseline survival function is more than 0 and less than 1, the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the negative log of the [survival function](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) is the same quantity for the baseline survival function plus the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\
> &\quad = {\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \end{aligned}
> \tag{2.70}$$

> **NOTE:**
>
> *Proof*. The first and last steps use the [cumulative hazard in terms of the survival function](https://morrison-lab.github.io/pds/survival-hazard.html#cor-surv-int-haz), and the second uses [Theorem 2.12](#thm-log-cuhaz-parallel):
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(log cumulative hazards are parallel)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(cumulative hazard from survival)}
> \end{aligned}
> \tag{2.71}$$

> **NOTE:**
>
> **Example 2.19 (Log of the negative log of survival at 10 weeks)** In the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) of [Example 2.17](#exm-ph-cuhaz), the [survival function](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) in each arm is $\text{e}^{-{\lambda}t}$ with that arm’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) as ${\lambda}$. Take the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the negative log of each arm’s value at 10 weeks:
>
> Show R code
>
> ``` downlit
> arm_hazards <- c(placebo = haz_placebo, six_mp = haz_6mp)
> surv_10 <- exp(-10 * arm_hazards)
> nlog_10 <- -log(surv_10)
> log_nlog_10 <- log(nlog_10)
> log_nlog_10 |> round(2)
> #> placebo  six_mp 
> #>    0.14   -1.38
> ```
>
> The value on 6-MP minus the value on placebo is $-1.53$. This [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is the [estimated coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for 6-MP, as [Corollary 2.6](#cor-log-nlog-surv) says.

> **NOTE:**
>
> **Theorem 2.13 (Survival functions are powers of the baseline survival function)** Let the [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $T$ be a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv). Suppose that a [proportional hazards model](#def-ph-model) holds, with [baseline survival function](#def-baseline-surv) ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}$ and [risk score](#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Then the [survival function](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the baseline survival function raised to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the risk score:
>
> $${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \tag{2.72}$$

> **NOTE:**
>
> *Proof*. The first and last steps use the [survival function in terms of the cumulative hazard](https://morrison-lab.github.io/pds/survival-hazard.html#cor-surv-int-haz), and the second uses [Theorem 2.11](#thm-ph-cuhaz):
>
> $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= {\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(survival from cumulative hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} {{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(cumulative hazards are proportional)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(exponential of a product)}
> \\
> &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(survival from cumulative hazard)}
> \end{aligned}
> \tag{2.73}$$

> **NOTE:**
>
> **Example 2.20 (Staying in remission with and without 6-MP)** In [Example 2.17](#exm-ph-cuhaz), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [baseline cumulative hazard](#def-base-cuhaz) at 10 weeks is $1.15$, and the [estimated risk score](#def-risk-score) for 6-MP is $0.217$.
>
> Show R code
>
> ``` downlit
> surv_placebo_10 <- exp(-10 * haz_placebo)
> surv_6mp_10 <- surv_placebo_10^exp(beta_6mp)
> c(placebo = surv_placebo_10, six_mp = surv_6mp_10) |> round(3)
> #> placebo  six_mp 
> #>   0.315   0.778
> ```
>
> The estimated [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of staying in remission for 10 weeks on placebo is 0.315. [Equation 2.72](#eq-ph-surv) raises it to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the [risk score](#def-risk-score), which gives the probability on 6-MP:
>
> $$0.315^{0.217} \approx 0.778
> \tag{2.74}$$
>
> The risk score is less than 1, so the result is closer to 1 than the probability on placebo is. [Figure 2.12](#fig-ph-surv) shows both [survival curves](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > relapse_surv_lines <- tidyr::expand_grid(time = 0:35, arm = arms) |>
> >   dplyr::mutate(
> >     risk_score = dplyr::if_else(arm == "6-MP", exp(beta_6mp), 1),
> >     surv = exp(-haz_placebo * time)^risk_score,
> >     arm = factor(arm, levels = arms)
> >   )
> > relapse_start <- tibble::tibble(time = 0, surv = 1, arm = arms)
> > relapse_km_arms <- rep(arms, relapse_na$strata)
> > relapse_km <- tibble::tibble(
> >   time = relapse_na$time,
> >   surv = relapse_na$surv,
> >   arm = relapse_km_arms
> > )
> > relapse_km <- dplyr::bind_rows(relapse_start, relapse_km) |>
> >   dplyr::mutate(arm = factor(arm, levels = arms))
> > ggplot2::ggplot(relapse_surv_lines) +
> >   ggplot2::aes(x = time, y = surv, color = arm) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::geom_step(data = relapse_km, linetype = "dashed") +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Weeks since randomization",
> >     y = "Probability of staying in remission",
> >     color = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Probability of staying in remission against weeks since randomization, from 0 to 35. The placebo curve falls quickly from 1 to near 0, and the 6-MP curve falls slowly from 1 to about 0.4. Each arm's step curve stays close to its smooth curve.](proportional-hazards-models_files/figure-revealjs/ph-6mp-surv-plot-1.png)](proportional-hazards-models_files/figure-revealjs/ph-6mp-surv-plot-1.png "Figure 2.12: In the exponential model, the survival curve for 6-MP is a power of the curve for placebo. Solid curves show that model, and dashed steps show Kaplan-Meier estimates.")
> >
> > Figure 2.12: In the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), the [survival curve](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) for 6-MP is a [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the curve for placebo. Solid curves show that model, and dashed steps show [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator).

## 2.2 Summary of proportional hazards model structure and assumptions

**[Likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):**

$$\begin{aligned}
\mathcal{L}&\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \mid\mathbf{X}= \mathbf{x}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\end{aligned}
\tag{2.75}$$

**[Likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)** $i$:

$$\begin{aligned}
\mathcal{L}_i &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(Y_i = y_i, D_i = d_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\end{aligned}
\tag{2.76}$$

**[Independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) observations assumption:** the likelihood is the product of the factors.

$$\mathcal{L}= \prod_{i=1}^{n} \mathcal{L}_i
\tag{2.77}$$

**[Non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring) assumption:** $T_i \perp\!\!\!\perp C_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i$. Each likelihood factor then depends on the model only through the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) and the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard):

$$\begin{aligned}
\mathcal{L}_i
&\propto \mathopen{}\left[{\mathbb{f}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right]\mathclose{}^{d_i} \cdot\mathopen{}\left[{{\mathbb{S}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}\right]\mathclose{}^{1 - d_i}
\\ &\quad \text{(censored-data likelihood)}
\\
&= {{\mathbb{S}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \cdot\mathopen{}\left[{{\mathbb{h}}\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right]\mathclose{}^{d_i}
\\ &\quad \text{(the density is the hazard times the survival function)}
\end{aligned}
\tag{2.78}$$

**[Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn):**

$$\begin{aligned}
{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T > t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\\
&= \int_{u=t}^{\infty} {\mathbb{f}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\,du
&& \text{(integrate the density function)}
\\
&= {\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
&& \text{(survival from cumulative hazard)}
\end{aligned}
\tag{2.79}$$

**[Probability density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf):**

$$\begin{aligned}
{\mathbb{f}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\\
&= -\mathbb{S}'\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
&& \text{(differentiate the survival function)}
\\
&= {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
&& \text{(density from hazard and survival)}
\end{aligned}
\tag{2.80}$$

**[Cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz):**

$$\begin{aligned}
{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}\int_{u=0}^t {{\mathbb{h}}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\,du % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\\
&= -{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}
\end{aligned}
\tag{2.81}$$

**[Hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard):**

$$\begin{aligned}
{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\\
&= {\mathbb{H}}'\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
\\ &\quad \text{(derivative of } {\mathbb{H}}\text{)}
\\
&= \frac{{\mathbb{f}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
\\ &\quad \text{(hazard from density and survival)}
\end{aligned}
\tag{2.82}$$

**[Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio):**

$$\text{ϙ}_{{\mathbb{h}}}(t| \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \stackrel{\text{def}}{=}\frac{{\mathbb{h}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\mathbb{h}}(t|\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
\tag{2.83}$$

**[Log-hazard function](#def-loghaz):**

$${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this summary repeats a definition that the linked div gives -->
\tag{2.84}$$

**[Proportional hazards assumption](#def-pha):**

$$\begin{aligned}
{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}}}} \cdot{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
\\
{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}}}} \cdot{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
\\
{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{\color{teal}{{{\eta_0}\mathopen{}\left(t\right)\mathclose{}}}}} + {{\color{red}{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
\end{aligned}
\tag{2.85}$$

Here and throughout this chapter, we color the ${{\color{teal}{\text{baseline hazard}}}}$ — the part shared by every [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) — and the ${{\color{red}{\text{covariate hazard ratio}}}}$ — the part specific to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ — so the eye can follow each piece through the algebra.

**[Logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) assumption:**

$$\begin{aligned}
{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} &= {\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
\\
{\operatorname{log}\mathopen{}\left\{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} &= \Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
\end{aligned}
\tag{2.86}$$

The [inverse link function](../chapters/Intro-to-GLMs.llms.md#def-inverse-link) is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function):

$$\begin{aligned}
{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
\\
{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right\}\mathclose{}}
\end{aligned}
\tag{2.87}$$

**[Linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):**

$${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + {\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
\tag{2.88}$$

**Functional form assumption for the linear predictor:**

$$\begin{aligned}
{\Delta\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
&= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
\\
&= \beta_1 x_1+ \dots + \beta_p x_p
\end{aligned}
\tag{2.89}$$

# 3 Testing the proportional hazards assumption

Show R code

``` downlit
library(KMsurv)
library(survival)
library(dplyr)
data(bmt)

bmt =
  bmt |>
  as_tibble() |>
  mutate(
    group =
      group |>
      factor(
        labels = c("ALL","Low Risk AML","High Risk AML")))
```

If the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of several groups are [proportional](#def-pha), their [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) stay constant over time. This section checks that assumption with [graphs](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph), in three ways:

1.  [Theorem 2.11](#thm-ph-cuhaz) says that the [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) are proportional too, so their [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) should also be constant.
2.  [Theorem 2.12](#thm-log-cuhaz-parallel) says that the [logarithms](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of the cumulative hazards should be parallel.
3.  The hazards themselves should keep the same ratio, once we smooth them enough to see them.

The example is the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) on people who had a bone marrow transplant for leukemia. The variable `t2` is the time in days until relapse, death, or the end of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), and `d3` is 1 for a relapse or death. The three groups are:

- acute lymphoblastic leukemia (ALL);
- acute myeloid leukemia (AML) with a low [risk](https://morrison-lab.github.io/sds/categorical-tests.html#def-outcome-risk) of relapse;
- AML with a high risk of relapse.

## 3.1 Ratios of cumulative hazards

The [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) gives each group’s [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz):

Show R code

``` downlit
nafit <- survfit(
  Surv(t2, d3) ~ group,
  type = "fleming-harrington",
  data = bmt
)

# this type of fit has survival = exp(-cumulative hazard)
cuhaz_at <- function(group_number, days) {
  fit <- nafit[group_number]
  -log(stepfun(fit$time, c(1, fit$surv))(days))
}

# before day 10, one group has no events, so its cumulative hazard is 0
bmt_curves <- tibble(
  days = 10:1000,
  all = cuhaz_at(1, days),
  low = cuhaz_at(2, days),
  high = cuhaz_at(3, days)
)
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> bmt_ratio_plot <- ggplot(bmt_curves) +
>   aes(x = days) +
>   geom_step(aes(y = all / low, color = "ALL / low-risk AML")) +
>   geom_step(aes(y = high / all, color = "High-risk AML / ALL")) +
>   geom_step(aes(y = high / low, color = "High-risk / low-risk AML")) +
>   expand_limits(y = 0) +
>   labs(
>     x = "Days since transplant",
>     y = "Ratio of cumulative hazards",
>     color = NULL
>   ) +
>   theme(legend.position = "bottom")
> bmt_ratio_plot
> ```
>
> [![Three step curves of ratios over 1000 days. All three jump between about 0.3 and 5.4 in the first 200 days. Then the curve for high-risk over low-risk AML falls slowly from about 5 to below 3, the curve for ALL over low-risk AML from above 3 to 2, and the curve for high-risk AML over ALL stays near 1.5.](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-ratio-plot-1.png)](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-ratio-plot-1.png "Figure 3.1: Ratios of the estimated cumulative hazards of relapse or death in the bmt data. If the hazards were proportional, each curve would be level apart from chance.")
>
> Figure 3.1: [Ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse or death in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). If the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) were [proportional](#def-pha), each curve would be level apart from chance.

In [Figure 3.1](#fig-HR-bmt), the [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) jump up and down for the first few months, when each group has had only a few events. Then they settle, but they keep changing. The ratio of high-risk to low-risk AML is 5.1 at day 200, 3.0 at day 500, and 2.7 at day 1000.

[Figure 3.2](#fig-HR-bmt-inset) takes a closer look at the first 300 days.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bmt_ratio_plot + coord_cartesian(xlim = c(0, 300))
> ```
>
> [![The three ratio curves in the first 300 days. High-risk AML over ALL peaks above 5 near day 50 and stays between 1.4 and 2 after day 130. High-risk over low-risk AML jumps between 1.2 and 3.7 in the first 60 days and then climbs in steps to about 5 near day 200. ALL over low-risk AML is below 1 for much of the first 100 days, and then is above 2 from about day 120.](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-ratio-plot-early-1.png)](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-ratio-plot-early-1.png "Figure 3.2: The first 300 days of the ratios of cumulative hazards in the bmt data.")
>
> Figure 3.2: The first 300 days of the [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

## 3.2 Cumulative hazards on ordinary and logarithmic axes

It is hard to judge by eye whether curves are [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) on ordinary axes, as in [Figure 3.3](#fig-cuhaz-bmt).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> plot_cuhaz_bmt <- survfit(
>   Surv(t2, d3) ~ group,
>   type = "fleming-harrington",
>   data = bmt
> ) |>
>   autoplot(fun = "cumhaz", mark.time = TRUE) +
>   labs(
>     x = "Days since transplant",
>     y = "Cumulative hazard",
>     color = NULL, fill = NULL
>   ) +
>   theme(legend.position = "bottom")
> plot_cuhaz_bmt
> ```
>
> [![Three rising step curves with shaded bands over about 2600 days. The curve for high-risk AML is highest and levels off near 1.4, the curve for ALL near 1.0, and the curve for low-risk AML near 0.6 until a last step to 0.8. The band for ALL overlaps both others. The bands for high-risk and low-risk AML are apart from about day 115 to day 2200.](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-plot-1.png)](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-plot-1.png "Figure 3.3: Estimated cumulative hazards of relapse or death in the bmt data, with 95% confidence bands. Plus signs mark censored patients.")
>
> Figure 3.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse or death in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.

On logarithmic axes, proportional curves have the same vertical gap at every time.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_cuhaz_bmt +
>   scale_y_log10() +
>   scale_x_log10()
> ```
>
> [![The same three step curves on logarithmic axes. They cross between about day 15 and day 110. After that, high-risk AML is highest, then ALL, then low-risk AML, and the gap between the highest and the lowest curve is widest near day 200 and narrows after that.](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-plot-loglog-1.png)](proportional-hazards-models_files/figure-revealjs/bmt-cuhaz-plot-loglog-1.png "Figure 3.4: The cumulative hazards in the bmt data with logarithmic axes. If the hazards were proportional, the curves would be parallel apart from chance.")
>
> Figure 3.4: The [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with logarithmic axes. If the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) were [proportional](#def-pha), the curves would be parallel apart from chance.

In [Figure 3.4](#fig-cuhaz-bmt-loglog), the curves cross in the first few months, where the [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are wide and overlap. After that, they are roughly parallel, although the gap between high-risk and low-risk AML narrows slowly.

## 3.3 Smoothed hazard functions

The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), but the [Nelson-Aalen estimate](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) is a step function, so we have to smooth it first. The `muhaz` package does this smoothing.

Show R code

``` downlit
library(muhaz)
bmt_smooth <- lapply(levels(bmt$group), \(g) {
  fit <- muhaz(bmt$t2, bmt$d3, subset = bmt$group == g)
  tibble(group = g, days = fit$est.grid, hazard = fit$haz.est)
}) |>
  bind_rows() |>
  mutate(group = factor(group, levels = levels(bmt$group)))
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(bmt_smooth) +
>   aes(x = days, y = hazard, color = group) +
>   geom_line() +
>   coord_cartesian(xlim = c(0, 1200)) +
>   labs(
>     x = "Days since transplant",
>     y = "Smoothed hazard (per day)",
>     color = NULL
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Three smooth curves over about 1200 days. High-risk AML rises to a peak near day 60 and then falls steeply, ALL starts lower and falls less steeply, and low-risk AML is lowest and falls slowly. After about day 800, the curves for high-risk AML and ALL drop below the curve for low-risk AML and reach zero near day 1000.](proportional-hazards-models_files/figure-revealjs/bmt-smooth-hazard-plot-1.png)](proportional-hazards-models_files/figure-revealjs/bmt-smooth-hazard-plot-1.png "Figure 3.5: Smoothed hazards of relapse or death in the bmt data.")
>
> Figure 3.5: Smoothed [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of relapse or death in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

In [Figure 3.5](#fig-smoothed-hazard-bmt), all three hazards fall over time, after an early rise for high-risk AML. The groups keep the same order until about day 800. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of high-risk to low-risk AML shrinks, though: it is 3.8 at day 100 and 2.3 at day 600. After day 677, only the low-risk AML group has any events, and it has only 5, so the late drops and crossings tell us little about whether the hazards are [proportional](#def-pha).

## 3.4 Conclusion

The three kinds of [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) agree. The [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) are roughly [proportional](#def-pha), and the clearest departure is that the high-risk group’s disadvantage shrinks over time. Graphs can’t tell us whether a departure this large could be due to chance. The [Building Cox Models](../chapters/building-cox-models.llms.md#def-schoenfeld-residual) chapter adds a [hypothesis test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) and ways to change the model.

# 4 Hazard ratios and the people still at risk

A [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at time $t$ describes only the people who are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time $t$. A treatment that causes [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) also changes who is still at risk. So even in a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct), a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) after baseline compares two groups that may no longer be alike [\[10\]](#ref-hernan2010hazards).

> **NOTE:**
>
> **Example 4.1 (Hazard ratios by year in the Women’s Health Initiative trial)**
>
> Show R code
>
> ``` downlit
> whi <- data.frame(
>   year = c("1", "2", "3", "4", "5", "6+"),
>   hr = c(1.81, 1.34, 1.27, 1.25, 1.45, 0.70)
> )
> whi_average <- 1.24
> ```
>
> The Women’s Health Initiative randomized more than 16,000 women to hormone therapy (estrogen plus progestin) or placebo, and compared their [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of coronary heart disease. The abstract reported one [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), 1.24. The paper also reported a hazard ratio for each year, from 1.81 in year 1 to 0.70 after year 5 ([Figure 4.1](#fig-whi-period-hr)) [\[10\]](#ref-hernan2010hazards).
>
> The hazard ratio after year 5 is less than 1. Did hormone therapy start to protect women after five years? Not necessarily: a harmful treatment can produce the same pattern ([Example 4.2](#exm-depletion-susceptibles)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(whi) +
> >   aes(x = year, y = hr) +
> >   geom_hline(yintercept = 1) +
> >   geom_hline(yintercept = whi_average, linetype = "dashed") +
> >   geom_point(size = 3) +
> >   labs(x = "Year of follow-up", y = "Hazard ratio")
> > ```
> >
> > [![Six points show the hazard ratio in each year of follow-up: 1.81, 1.34, 1.27, 1.25, 1.45, and, for year 6 and later, 0.70. A solid horizontal line marks 1, and a dashed horizontal line marks the average, 1.24. Only the last point is lower than 1.](proportional-hazards-models_files/figure-revealjs/whi-period-hr-1.png)](proportional-hazards-models_files/figure-revealjs/whi-period-hr-1.png "Figure 4.1: Hazard ratios for coronary heart disease by year of follow-up, hormone therapy versus placebo, as quoted by @hernan2010hazards. The dashed line marks the average hazard ratio.")
> >
> > Figure 4.1: [Hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for coronary heart disease by year of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), hormone therapy versus placebo, as quoted by Hernán [\[10\]](#ref-hernan2010hazards). The dashed line marks the average hazard ratio.

> **NOTE:**
>
> **Theorem 4.1 (The population hazard is a mean over the people still at risk)**
>
> Let $T$ be a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event), let $A$ be the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), and let $G$ be a [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) group with values $1, \ldots, K$. Let ${{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}}$ be the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) among people with $G = g$ and $A = a$, and let ${{\mathbb{h}}\mathopen{}\left(t \mid a\right)\mathclose{}}$ be the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) among everyone with $A = a$. Assume that every group with treatment $a$ still has people [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time $t$: ${{\Pr\mathopen{}\left(T \ge t \mid G = g, A = a\right)\mathclose{}}} > 0$ for every $g$.
>
> Then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) among everyone with treatment $a$ is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the group hazards, and the weight of a group is its share of the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid a\right)\mathclose{}}
> = \sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid T \ge t, A = a\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}}
> \tag{4.1}$$

> **NOTE:**
>
> *Proof*. Start from the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) as a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio), split its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) by [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) group, and combine the factors that make up each weight:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid a\right)\mathclose{}}
> &= \frac{{\mathbb{f}\mathopen{}\left(t \mid a\right)\mathclose{}}}{{{\mathbb{S}\mathopen{}\left(t \mid a\right)\mathclose{}}}}
> \\ &\quad \text{(hazard as density over survival)}
> \\
> &= \frac{\sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid A = a\right)\mathclose{}}} \, {\mathbb{f}\mathopen{}\left(t \mid g, a\right)\mathclose{}}}{{{\mathbb{S}\mathopen{}\left(t \mid a\right)\mathclose{}}}}
> \\ &\quad \text{(law of total probability for densities)}
> \\
> &= \frac{\sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid A = a\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}} \, {{\mathbb{S}\mathopen{}\left(t \mid g, a\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(t \mid a\right)\mathclose{}}}}
> \\ &\quad \text{(density as hazard times survival)}
> \\
> &= \sum_{g=1}^{K} \frac{{{\Pr\mathopen{}\left(G = g \mid A = a\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}} \, {{\mathbb{S}\mathopen{}\left(t \mid g, a\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(t \mid a\right)\mathclose{}}}}
> \\ &\quad \text{(divide each term of the sum)}
> \\
> &= \sum_{g=1}^{K} \frac{{{\Pr\mathopen{}\left(G = g \mid A = a\right)\mathclose{}}} \, {{\mathbb{S}\mathopen{}\left(t \mid g, a\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(t \mid a\right)\mathclose{}}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}}
> \\ &\quad \text{(reorder the factors)}
> \\
> &= \sum_{g=1}^{K} \frac{{{\Pr\mathopen{}\left(G = g \mid A = a\right)\mathclose{}}} \, {{\Pr\mathopen{}\left(T \ge t \mid G = g, A = a\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(T \ge t \mid A = a\right)\mathclose{}}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}}
> \\ &\quad \text{(survival probabilities of a continuous time)}
> \\
> &= \sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid T \ge t, A = a\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(t \mid g, a\right)\mathclose{}}
> \\ &\quad \text{(Bayes' theorem, given treatment } a \text{)}
> \end{aligned}
> \tag{4.2}$$
>
> The reasons in parentheses refer to these facts:
>
> - [Theorem: Hazard equals density over survival](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv) relates the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), and the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
> - [Corollary 1 in Random vectors and matrices (Probability for Data Science)](https://morrison-lab.github.io/pds/random-vectors.html#cor-total-prob-density) splits a [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) by group.
> - [Theorem 11 in Probability basics (Probability for Data Science)](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes) gives the last step.

> **NOTE:**
>
> **Definition 4.1 (Depletion of susceptibles)**
>
> In the setting of [Theorem 4.1](#thm-population-hazard), suppose that the two arms of a study have the same mix of [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) groups at baseline. **Depletion of susceptibles** has occurred by time $t$ if the arms no longer have the same mix among the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) [\[11\]](#ref-wiktionary_depletion), [\[12\]](#ref-wiktionary_susceptibles):
>
> $${{\Pr\mathopen{}\left(G = g \mid T \ge t, A = 1\right)\mathclose{}}} \ne {{\Pr\mathopen{}\left(G = g \mid T \ge t, A = 0\right)\mathclose{}}}
> \tag{4.3}$$
>
> for at least one risk group $g$.

Hernán [\[10\]](#ref-hernan2010hazards) calls the result a “built-in selection bias” of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio): a hazard ratio at time $t$ selects the people who survived to time $t$, and the treatment affects that selection.

> **NOTE:**
>
> **Example 4.2 (A harmful treatment with a hazard ratio less than 1)**
>
> Show R code
>
> ``` downlit
> theta <- 2
> haz_low <- 0.02
> haz_high <- 0.40
> share_high <- 0.5
>
> # survival, population hazard, and high-risk share among those still at risk
> population <- function(t, a) {
>   s_low <- exp(-haz_low * theta^a * t)
>   s_high <- exp(-haz_high * theta^a * t)
>   surv <- (1 - share_high) * s_low + share_high * s_high
>   high <- share_high * s_high / surv
>   data.frame(
>     t = t,
>     arm = ifelse(a == 1, "Treated", "Control"),
>     surv = surv,
>     high = high,
>     haz = theta^a * ((1 - high) * haz_low + high * haz_high)
>   )
> }
> year5 <- rbind(population(5, 1), population(5, 0))
> hr5 <- year5$haz[1] / year5$haz[2]
> stopifnot(hr5 < 1, all(population(1:10, 1)$surv < population(1:10, 0)$surv))
> pct <- function(x) paste0(round(100 * x), "%")
> ```
>
> In a large randomized trial, half of the people have a low constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), 0.02 [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per year without treatment. The other half have a high constant hazard, 0.40 events per year without treatment. The treatment multiplies everyone’s hazard by 2, at every time. So the treatment harms every person throughout the trial, and [proportional hazards](#def-ph-model) hold within each [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) group.
>
> [Figure 4.2](#fig-depletion-susceptibles) shows what happens in the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> - *High-risk share.* High-risk people have events first, and they have them faster under treatment. At 5 years, they are 2% of the treated people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) and 13% of the untreated people still at risk.
> - *[Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).* By [Theorem 4.1](#thm-population-hazard), the treated hazard is now a mean over mostly low-risk people. The population hazard ratio starts at 2, and it is 0.82 at 5 years, although the treatment helps nobody.
> - *[Survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).* Survival is worse under treatment at every time after baseline: 42% of the treated group and 52% of the untreated group have no event by 5 years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > times <- seq(0, 10, by = 0.05)
> > treated <- population(times, 1)
> > control <- population(times, 0)
> > arms <- rbind(treated, control)
> > panels <- c("High-risk share", "Hazard ratio", "Survival")
> > curves <- rbind(
> >   data.frame(t = arms$t, value = arms$high, arm = arms$arm, panel = panels[1]),
> >   data.frame(
> >     t = times,
> >     value = treated$haz / control$haz,
> >     arm = "Treated vs. control",
> >     panel = panels[2]
> >   ),
> >   data.frame(t = arms$t, value = arms$surv, arm = arms$arm, panel = panels[3])
> > )
> > curves$panel <- factor(curves$panel, levels = panels)
> > reference <- data.frame(value = 1, panel = factor(panels[2], levels = panels))
> > ggplot(curves) +
> >   aes(x = t, y = value, colour = arm) +
> >   geom_hline(aes(yintercept = value), data = reference, linetype = "dashed") +
> >   geom_line(linewidth = 0.8) +
> >   facet_wrap(~panel, scales = "free_y") +
> >   expand_limits(y = 0) +
> >   scale_colour_manual(
> >     values = c(
> >       Control = "steelblue",
> >       Treated = "darkorange",
> >       "Treated vs. control" = "black"
> >     )
> >   ) +
> >   labs(x = "Years since randomization", y = "", colour = "") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three panels over 10 years. In the first, the high-risk share among people still at risk falls from 50 percent in both arms, and it falls faster in the treated arm. In the second, the population hazard ratio falls from 2 to about 0.8 near year 5, then rises to about 1.4 at year 10, with a dashed line at 1. In the third, survival falls from 1 in both arms, and the treated curve is lower at every time after baseline.](proportional-hazards-models_files/figure-revealjs/depletion-susceptibles-1.png)](proportional-hazards-models_files/figure-revealjs/depletion-susceptibles-1.png "Figure 4.2: Depletion of susceptibles in a hypothetical trial, where treatment doubles every person’s hazard.")
> >
> > Figure 4.2: [Depletion of susceptibles](#def-depletion-susceptibles) in a hypothetical trial, where treatment doubles every person’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard).
>
> If we could observe the risk group and adjust for it, the hazard ratio would be 2 at every time. In practice, we rarely know every cause of the event.

> **NOTE:**
>
> **Exercise 4.1 (The hazard ratio at baseline)** Use the notation of [Theorem 4.1](#thm-population-hazard) for a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct) with $A = 1$ for the [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure) arm and $A = 0$ for the untreated arm. Suppose that the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) multiplies the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in every [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) group by the same number $\theta$ at every time:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid g, 1\right)\mathclose{}} = \theta\, {{\mathbb{h}}\mathopen{}\left(t \mid g, 0\right)\mathclose{}}
> \tag{4.4}$$
>
> Show that the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) at time 0 is $\theta$.

> **NOTE:**
>
> *Solution 4.1* (The hazard ratio at baseline).
>
> Everyone is still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time 0, so conditioning on $T \ge 0$ changes nothing. Randomization gives both arms the same mix of the $K$ [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) groups. So the weights do not depend on the arm $a$:
>
> $${{\Pr\mathopen{}\left(G = g \mid T \ge 0, A = a\right)\mathclose{}}} = {\Pr\mathopen{}\left(G = g\right)\mathclose{}}
> \tag{4.5}$$
>
> Then:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(0 \mid 1\right)\mathclose{}}
> &= \sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid T \ge 0, A = 1\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(0 \mid g, 1\right)\mathclose{}}
> && \text{(population hazard)}
> \\
> &= \sum_{g=1}^{K} {\Pr\mathopen{}\left(G = g\right)\mathclose{}} \, {{\mathbb{h}}\mathopen{}\left(0 \mid g, 1\right)\mathclose{}}
> && \text{(same mix)}
> \\
> &= \sum_{g=1}^{K} {\Pr\mathopen{}\left(G = g\right)\mathclose{}} \, \theta\, {{\mathbb{h}}\mathopen{}\left(0 \mid g, 0\right)\mathclose{}}
> && \text{(effect of treatment)}
> \\
> &= \theta\sum_{g=1}^{K} {\Pr\mathopen{}\left(G = g\right)\mathclose{}} \, {{\mathbb{h}}\mathopen{}\left(0 \mid g, 0\right)\mathclose{}}
> && \text{(factor out } \theta\text{)}
> \\
> &= \theta\sum_{g=1}^{K} {{\Pr\mathopen{}\left(G = g \mid T \ge 0, A = 0\right)\mathclose{}}} \, {{\mathbb{h}}\mathopen{}\left(0 \mid g, 0\right)\mathclose{}}
> && \text{(same mix)}
> \\
> &= \theta\, {{\mathbb{h}}\mathopen{}\left(0 \mid 0\right)\mathclose{}}
> && \text{(population hazard)}
> \end{aligned}
> \tag{4.6}$$
>
> Dividing both sides by ${{\mathbb{h}}\mathopen{}\left(0 \mid 0\right)\mathclose{}}$ gives a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of $\theta$. The first and last lines use [Theorem 4.1](#thm-population-hazard), the lines marked “same mix” use [Equation 4.5](#eq-hr-at-baseline-mix), and the third line uses [Equation 4.4](#eq-hr-at-baseline-effect).

> **NOTE:**
>
> *Remark 4.1* (Reporting more than a hazard ratio). [Depletion of susceptibles](#def-depletion-susceptibles) is one possible explanation for the pattern in [Figure 4.1](#fig-whi-period-hr). The trial [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t show how much of the pattern it explains, because nobody measured each woman’s susceptibility. The size of the change depends on how many people have [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event): if events are rare in every [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) group, the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) stay much like the people who started.
>
> Hernán [\[10\]](#ref-hernan2010hazards) doesn’t advise against [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), but recommends reporting more than one average hazard ratio:
>
> - Report [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), adjusted for [confounders](../chapters/causal-inference.llms.md#def-confounder) in an observational study. A survival curve describes everyone who started, so it doesn’t select survivors.
> - If you report hazard ratios, report average hazard ratios over several lengths of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up).
> - Don’t read a period-specific hazard ratio as the effect of treatment during that period.

# 5 Restricted mean survival time

A [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard), so it doesn’t say how much more time people live without the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event). It also needs [proportional hazards](#def-ph-model): if the hazard ratio changes over time, its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) depends on the length of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) [\[13\]](#ref-royston2013restricted). Comparing mean [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) times gives an answer in units of time, with or without proportional hazards.

The mean of all the survival times is hard to estimate, because some people are still event-free when the study ends. The mean up to a chosen time is easier.

> **NOTE:**
>
> **Definition 5.1 (Restricted mean survival time)** Let $T$ be a time-to-event variable, and let $\tau > 0$ be a time horizon. The **restricted mean survival time** up to $\tau$ is the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the event-free time up to $\tau$ [\[14\]](#ref-wiktionary_restricted), [\[15\]](#ref-wiktionary_mean_survival_time):
>
> $$\mu(\tau) \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[{\min\mathopen{}\left(T, \tau\right)\mathclose{}}\right]\mathclose{}}
> \tag{5.1}$$
>
> [\[13\]](#ref-royston2013restricted)

> **NOTE:**
>
> **Example 5.1 (Five people followed for 10 years)**
>
> Show R code
>
> ``` downlit
> event_time <- c(2, 4, 7, 11, 15)
> horizon <- 10
> restricted <- pmin(event_time, horizon)
> ```
>
> Suppose that a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has five people, who have [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at 2, 4, 7, 11, and 15 years. With a horizon of 10 years, the last two people contribute 10 years each. So the [restricted mean survival time](#def-rmst) is
>
> $$\mu(10)
> = \frac{2 + 4 + 7 + 10 + 10}{5}
> = 6.6 \text{ years}
> \tag{5.2}$$
>
> [Figure 5.1](#fig-rmst-five) draws each person as a bar. Each bar is one fifth of a unit high, so the shaded area is also 6.6. The outline of the bars is the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn): at time $t$, its height is the share of people who have no event by time $t$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bars <- data.frame(
> >   end = restricted,
> >   top = rev(seq_along(event_time)) / length(event_time)
> > )
> > curve <- data.frame(
> >   t = c(0, event_time),
> >   surv = c(1, 1 - seq_along(event_time) / length(event_time))
> > )
> > ggplot() +
> >   geom_rect(
> >     aes(xmin = 0, xmax = end, ymin = top - 1 / length(event_time), ymax = top),
> >     data = bars, fill = "steelblue", alpha = 0.4, colour = "white"
> >   ) +
> >   geom_step(aes(x = t, y = surv), data = curve, linewidth = 0.8) +
> >   geom_vline(xintercept = horizon, linetype = "dashed") +
> >   labs(x = "Years", y = "Survival probability")
> > ```
> >
> > [![Five horizontal bars are stacked with the longest at the bottom. From bottom to top, they end at 10, 10, 7, 4, and 2 years. A black step curve follows the right-hand ends of the bars: it starts at 1 and falls by one fifth at 2, 4, and 7 years. A dashed vertical line marks the horizon at 10 years, and the curve continues beyond it to 15 years without shading.](proportional-hazards-models_files/figure-revealjs/rmst-five-1.png)](proportional-hazards-models_files/figure-revealjs/rmst-five-1.png "Figure 5.1: Event-free time before 10 years for five hypothetical people, one bar per person. The step curve is their survival function, and the dashed line is the horizon.")
> >
> > Figure 5.1: Event-free time before 10 years for five hypothetical people, one bar per person. The step curve is their [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), and the dashed line is the horizon.

> **NOTE:**
>
> **Theorem 5.1 (The restricted mean is an area under the survival curve)** If $T$ is a nonnegative time-to-event variable with [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$, then its [restricted mean survival time](#def-rmst) up to a horizon $\tau > 0$ is the area under $\mathbb{S}(t)$ from 0 to $\tau$:
>
> $$\mu(\tau) = \int_{t=0}^{\tau} \mathbb{S}(t) \, dt
> \tag{5.3}$$

> **NOTE:**
>
> *Proof*. Let $T_\tau \stackrel{\text{def}}{=}{\min\mathopen{}\left(T, \tau\right)\mathclose{}}$, with [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}_{T_\tau}(t)$. If $t < \tau$, then $T_\tau > t$ exactly when $T > t$. If $t \ge \tau$, then $T_\tau$ can’t exceed $t$, because $T_\tau$ is at most the horizon. So the survival function of $T_\tau$ matches that of $T$ until the horizon, and then it is 0:
>
> $$\mathbb{S}_{T_\tau}(t) =
> \begin{cases}
> \mathbb{S}(t), & t < \tau \\
> 0, & t \ge \tau
> \end{cases}
> \tag{5.4}$$
>
> Therefore:
>
> $$\begin{aligned}
> \mu(\tau)
> &= {\mathbb{E}\mathopen{}\left[T_\tau\right]\mathclose{}}
> && \text{(definition)}
> \\
> &= \int_{t=0}^{\infty} \mathbb{S}_{T_\tau}(t) \, dt
> && \text{(mean as area)}
> \\
> &= \int_{t=0}^{\tau} \mathbb{S}_{T_\tau}(t) \, dt + \int_{t=\tau}^{\infty} \mathbb{S}_{T_\tau}(t) \, dt
> && \text{(split at } \tau)
> \\
> &= \int_{t=0}^{\tau} \mathbb{S}(t) \, dt + \int_{t=\tau}^{\infty} 0 \, dt
> && \text{(substitute)}
> \\
> &= \int_{t=0}^{\tau} \mathbb{S}(t) \, dt
> && \text{(drop zero)}
> \end{aligned}
> \tag{5.5}$$
>
> The second line applies the result that the [mean is the integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean) to $T_\tau$.

> **NOTE:**
>
> **Example 5.2 (Disease-free time after a bone marrow transplant)**
>
> Show R code
>
> ``` downlit
> bmt_horizon <- 730
> bmt_aml <- bmt |>
>   filter(group != "ALL") |>
>   mutate(group = droplevels(group))
> bmt_km <- survfit(Surv(t2, d3) ~ group, data = bmt_aml)
> bmt_rmst <- summary(bmt_km, rmean = bmt_horizon)$table
> bmt_rmst[, c("records", "events", "rmean", "se(rmean)")]
> #>                     records events   rmean se(rmean)
> #> group=Low Risk AML       54     25 560.407   33.9190
> #> group=High Risk AML      45     34 325.422   40.9139
> ```
>
> Show R code
>
> ``` downlit
> rmst_low <- round(bmt_rmst["group=Low Risk AML", "rmean"])
> rmst_high <- round(bmt_rmst["group=High Risk AML", "rmean"])
> rmst_diff <- rmst_low - rmst_high
> rmst_se <- sqrt(sum(bmt_rmst[, "se(rmean)"]^2))
> rmst_ci <- round(
>   -diff(bmt_rmst[, "rmean"]) + c(-1, 1) * qnorm(0.975) * rmst_se
> )
> # the largest observed time in each group must reach the horizon
> stopifnot(tapply(bmt_aml$t2, bmt_aml$group, max) >= bmt_horizon)
> ```
>
> In the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), `t2` is the disease-free time in days after the transplant, and `d3` marks a relapse or a death. We compare the two acute myeloid leukemia (AML) groups with a horizon of 730 days, or two years.
>
> By [Theorem 5.1](#thm-rmst-area), we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each [restricted mean survival time](#def-rmst) as the area under the [Kaplan-Meier curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) up to the horizon. The [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) summary reports this area as `rmean`. [Figure 5.2](#fig-rmst-bmt) shows the two areas.
>
> - *Low-risk group:* an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean of 560 disease-free days out of the first 730.
> - *High-risk group:* an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean of 325 disease-free days out of the first 730.
> - *Comparison:* $560 - 325 = 235$ days.
>
> The groups are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) of the difference is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the squared standard errors, 53 days. The 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) runs from 131 to 339 days.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > km_steps <- data.frame(
> >   t = bmt_km$time,
> >   surv = bmt_km$surv,
> >   group = rep(levels(bmt_aml$group), bmt_km$strata)
> > ) |>
> >   filter(t < bmt_horizon) |>
> >   bind_rows(data.frame(t = 0, surv = 1, group = levels(bmt_aml$group))) |>
> >   arrange(group, t, desc(surv)) |>
> >   mutate(end = lead(t, default = bmt_horizon), .by = group) |>
> >   mutate(group = factor(group, levels = levels(bmt_aml$group)))
> > ggplot(km_steps) +
> >   geom_rect(
> >     aes(xmin = t, xmax = end, ymin = 0, ymax = surv),
> >     fill = "steelblue", alpha = 0.4
> >   ) +
> >   geom_segment(aes(x = t, xend = end, y = surv, yend = surv)) +
> >   facet_wrap(~group) +
> >   expand_limits(y = 0) +
> >   labs(x = "Days since transplant", y = "Disease-free survival")
> > ```
> >
> > [![Two panels show Kaplan-Meier step curves over the first 730 days, with the area under each curve shaded. In the low-risk group, the curve falls slowly from 1 to about 0.6. In the high-risk group, it falls quickly to about 0.5 by day 200 and then to about 0.25, so its shaded area is much smaller.](proportional-hazards-models_files/figure-revealjs/rmst-bmt-1.png)](proportional-hazards-models_files/figure-revealjs/rmst-bmt-1.png "Figure 5.2: Kaplan-Meier curves for disease-free survival in the two AML groups of the bmt data. Each shaded area is the group’s estimated restricted mean survival time up to 730 days.")
> >
> > Figure 5.2: [Kaplan-Meier curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) for disease-free [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in the two AML groups of the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Each shaded area is the group’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [restricted mean survival time](#def-rmst) up to 730 days.

> **NOTE:**
>
> **Exercise 5.1 (Restricted mean of an exponential survival time)** Let $T$ have an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}> 0$, so that $\mathbb{S}(t) = \text{e}^{-{\mathbb{h}}t}$ for $t \ge 0$, and let $\tau > 0$ be a time horizon.
>
> Derive the [restricted mean survival time](#def-rmst) of $T$ up to $\tau$.

> **NOTE:**
>
> *Solution 5.1* (Restricted mean of an exponential survival time).
>
> $$\begin{aligned}
> \mu(\tau)
> &= \int_{t=0}^{\tau} \mathbb{S}(t) \, dt
> && \text{(area)}
> \\
> &= \int_{t=0}^{\tau} \text{e}^{-{\mathbb{h}}t} \, dt
> && \text{(substitute)}
> \\
> &= \mathopen{}\left[-\frac{1}{{\mathbb{h}}} \text{e}^{-{\mathbb{h}}t}\right]\mathclose{}_{t=0}^{\tau}
> && \text{(antiderivative)}
> \\
> &= -\frac{1}{{\mathbb{h}}} \text{e}^{-{\mathbb{h}}\tau} - \mathopen{}\left(-\frac{1}{{\mathbb{h}}} \text{e}^{0}\right)\mathclose{}
> && \text{(endpoints)}
> \\
> &= -\frac{1}{{\mathbb{h}}} \text{e}^{-{\mathbb{h}}\tau} + \frac{1}{{\mathbb{h}}}
> && (\text{e}^{0} = 1)
> \\
> &= \frac{1 - \text{e}^{-{\mathbb{h}}\tau}}{{\mathbb{h}}}
> && \text{(combine)}
> \end{aligned}
> \tag{5.6}$$
>
> The first line is [Theorem 5.1](#thm-rmst-area). As the horizon $\tau$ grows, $\text{e}^{-{\mathbb{h}}\tau}$ approaches 0, and $\mu(\tau)$ approaches the unrestricted mean, $1/{\mathbb{h}}$.

> **NOTE:**
>
> *Remark 5.1* (Choosing and reporting the horizon).
>
> - *Choose the horizon before the analysis.* The [restricted mean survival time](#def-rmst) depends on $\tau$, so an analyst could pick the horizon that gives the most [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) result [\[13\]](#ref-royston2013restricted).
> - *Keep the horizon within the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time.* Beyond the last observed time, the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) don’t show the [survival curve](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
> - *Report the horizon with the result.* In [Example 5.2](#exm-rmst-bmt), the comparison is in disease-free days during the first two years, not over a lifetime.
>
> A [restricted mean survival time](#def-rmst) describes everyone who started, so it doesn’t select survivors the way that a [hazard ratio after baseline](#sec-hr-selection) does. But one number can’t show how two groups diverge over time, so show the survival curves too.
>
> Royston and Parmar [\[13\]](#ref-royston2013restricted) prefer to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the area from a smooth parametric survival curve, because they consider the area under a [Kaplan-Meier curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) potentially unreliable.

# 6 Fitting and building these models

- The [Fitting Proportional Hazards Models](../chapters/fitting-proportional-hazards-models.llms.md) chapter [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) with the [partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) and the [baseline cumulative hazard](#def-base-cuhaz) with the [Breslow estimator](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-baseline-cuhaz-est).
- The [Building Cox Models](../chapters/building-cox-models.llms.md) chapter covers diagnostics, stratified models, time-varying [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), and [competing risks](../chapters/building-cox-models.llms.md#def-competing-risks).
- The [Additive Hazards Models](../chapters/additive-hazards-models.llms.md) chapter compares hazards by their difference.
- The [Causal Effects and Hazards](../chapters/causal-hazard-contrasts.llms.md) chapter asks when a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) describes the effect of a treatment.

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[3\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[4\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[5\]

D. R. Cox, “Regression models and life-tables,” *Journal of the Royal Statistical Society: Series B (Methodological)*, vol. 34, no. 2, pp. 187–202, 1972.

\[6\]

Wikipedia contributors, “Proportional hazards model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Proportional_hazards_model>

\[7\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[8\]

Wikipedia contributors, “Semi-parametric model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Semi-parametric_model>

\[9\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

\[10\]

M. A. Hernán, “The hazards of hazard ratios,” *Epidemiology*, vol. 21, no. 1, pp. 13–15, 2010, doi: [10.1097/EDE.0b013e3181c1ea43](https://doi.org/10.1097/EDE.0b013e3181c1ea43).

\[11\]

Wiktionary contributors, “Depletion — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/depletion>

\[12\]

Wiktionary contributors, “Susceptibles — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/susceptibles>

\[13\]

P. Royston and M. K. B. Parmar, “Restricted mean survival time: An alternative to the hazard ratio for the design and analysis of randomized trials with a time-to-event outcome,” *BMC Medical Research Methodology*, vol. 13, p. 152, 2013, doi: [10.1186/1471-2288-13-152](https://doi.org/10.1186/1471-2288-13-152).

\[14\]

Wiktionary contributors, “Restricted — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/restricted>

\[15\]

Wiktionary contributors, “Mean survival time — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/mean_survival_time>

Back to top
