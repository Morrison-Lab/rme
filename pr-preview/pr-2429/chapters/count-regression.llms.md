# Models for Count Outcomes

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Poisson regression and variations

Published

Last modified: 2027-01-02: 9:22:39 (UTC)

# Acknowledgements

This content is adapted from:

- Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 9
- Vittinghoff et al. [\[2\]](#ref-vittinghoff2e), Chapter 8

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

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Poisson Regression*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-22.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-8%20Poisson%20Regression.pdf)) covers Poisson regression with a log link and a population [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset), rate ratios, residual diagnostics, goodness of fit, and [overdispersion](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion), using Danish lung cancer incidence data [\[3\]](#ref-rocke2021epi204).

> **TIP:**
>
> Richard McElreath’s [*Modeling Events*](https://www.youtube.com/watch?v=RuBUVQELw-c) (Statistical Rethinking 2026, Lecture A09) accompanies Chapters 10 and 11 of McElreath [\[4\]](#ref-statrethink2e), which cover generalized linear models for binary and count outcomes, including Poisson regression. The lecture fits these models using [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) rather than the [maximum likelihood estimation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) used in this chapter [\[5\]](#ref-mcelreath2026rethinking).

These [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) are for [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) that are [counts](https://morrison-lab.github.io/sds/data.html#def-count). In a model with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}$ is a function of the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector):

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= {(X_1, \dots, X_p)}^{\top} \in \mathbb{R}^p
\tag{1.1}$$

Count models often use the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). Their [inverse link function](../chapters/Intro-to-GLMs.llms.md#def-inverse-link) is the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function), so every value of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) gives a positive mean [\[6, p. 229\]](#ref-dunn2018generalized).

> **NOTE:**
>
> **Definition 1.1 (Poisson regression model)**
>
> Let $Y$ be a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ a covariate vector, and $T$ the [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) (such as [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) or observation time) over which the [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in $Y$ are counted. A **Poisson regression model** assumes that, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, $Y$ has a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) whose mean is the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ multiplied by the exposure magnitude $t$, where the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the event rate is a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[7\]](#ref-wikipedia_poisson_regression), [\[8\]](#ref-wiktionary_model):
>
> $${\operatorname{log}\mathopen{}\left\{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} = \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \tag{1.2}$$

> **NOTE:**
>
> *Remark 1.1* (The mean of a Poisson regression model). The [Poisson regression model](#def-poisson-reg) says that $Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t \sim \operatorname{Pois}(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t))$. Written out one piece at a time, its mean is:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}} &= \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},t) \\
> \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},t) &\stackrel{\text{def}}{=}{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\cdot t \\
> {\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} \\
> \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &\stackrel{\text{def}}{=}\beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \end{aligned}
> \tag{1.3}$$

> **NOTE:**
>
> **Example 1.1 (Poisson regression with one binary covariate)**
>
> Let $x_1 = 1$ for smokers and $x_1 = 0$ for non-smokers, and suppose a Poisson regression model for hospitalizations has $\beta_0 = {\operatorname{log}\mathopen{}\left\{0.002\right\}\mathclose{}}$ and $\beta_1 = {\operatorname{log}\mathopen{}\left\{1.5\right\}\mathclose{}}$, with exposure measured in person-years. By [Equation 1.3](#eq-mean-poisson), the event rates are:
>
> $$\begin{aligned}
> {\lambda}(0)
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> && \text{(rate function with } x_1 = 0 \text{)} \\
> &= 0.002
> && \text{(} {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{0.002\right\}\mathclose{}}\right\}\mathclose{}} = 0.002 \text{)} \\
> {\lambda}(1)
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> && \text{(rate function with } x_1 = 1 \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}
> && \text{(product rule for exponentials)} \\
> &= 0.002 \cdot 1.5
> && \text{(evaluate each factor)} \\
> &= 0.003
> && \text{(multiply)}
> \end{aligned}
> \tag{1.4}$$
>
> For a group of non-smokers followed for $t = 500$ person-years, the expected number of hospitalizations is
>
> $$\begin{aligned}
> \mu(0, 500)
> &= {\lambda}(0) \cdot 500
> && \text{(mean = rate} \times \text{exposure)} \\
> &= 0.002 \cdot 500
> && \text{(substitute the rate)} \\
> &= 1
> && \text{(multiply)}
> \end{aligned}
> \tag{1.5}$$
>
> and the probability that this group has no hospitalizations is
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 0 \mid X_1 = 0, T = 500\right)\mathclose{}}}
> &= \frac{1^0 {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}}{0!}
> && \text{(Poisson PMF with mean 1)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(} 1^0 = 0! = 1 \text{)} \\
> &\approx 0.368
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.6}$$
>
> For smokers, the same [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time gives 1.5 expected hospitalizations:
>
> $$\begin{aligned}
> \mu(1, 500)
> &= 0.003 \cdot 500
> && \text{(substitute the rate and the follow-up time)} \\
> &= 1.5
> && \text{(multiply)}
> \end{aligned}
> \tag{1.7}$$

> **NOTE:**
>
> **Exercise 1.1** Name another model whose mean has the form $\mu= {\lambda}\cdot t$.

> **NOTE:**
>
> *Solution 1.1*. The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) [count](https://morrison-lab.github.io/sds/data.html#def-count) has the same form, with $n$ trials and success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$:
>
> $$\mu= n\cdot \pi
> \tag{1.8}$$
>
> Each trial is one chance for a success, so $n$ is an [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in the binomial model. [Table 1.1](#tbl-exposure-trials) compares it with the exposure in a [Poisson model](#def-poisson-reg).
>
> The two models nearly agree when successes are rare. For example, 1000 trials with a success probability of 0.003 have a mean of 3 successes. The binomial probability of no successes is 0.0496, and the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) probability with the same mean is 0.0498.
>
> > **NOTE:**
> >
> > | Quantity | [Poisson](#def-poisson-reg) | [Binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) |
> > |:---|:--:|:--:|
> > | [Exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) | time, $t$ | trials, $n$ |
> > | Mean for one unit of [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) | [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), ${\lambda}$ | [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), $\pi$ |
> > | [Offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) | ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ | ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$ |
> > | Largest possible value | none | $n$ |
> > | [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) | ${\lambda}\cdot t$ | $n\cdot \pi\cdot (1 - \pi)$ |
> >
> > Table 1.1: Exposure in Poisson and binomial models

We can also express the [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $t$ directly as a component of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

$$\begin{aligned}
{\operatorname{log}\mathopen{}\left\{{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}\right\}\mathclose{}}
&= {\operatorname{log}\mathopen{}\left\{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)\right\}\mathclose{}} \\ &\quad \text{(definition of the conditional mean)} \\
&= {\operatorname{log}\mathopen{}\left\{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot t\right\}\mathclose{}} \\ &\quad \text{(substituting the rate relationship)} \\
&= {\operatorname{log}\mathopen{}\left\{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} \\ &\quad \text{(logarithmic product rule)} \\
&= {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} \\ &\quad \text{(substituting the rate function)} \\
&= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) + {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} \\ &\quad \text{(by inverse relationship of log and exp)} \\
&= (\beta_0 + \beta_1 x_1 + \dots + \beta_p x_p) + {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} \\ &\quad \text{(expanding the linear predictor } \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\text{)}
\end{aligned}
\tag{1.9}$$

In contrast with the other covariates (represented by $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$), $t$ enters [Equation 1.9](#eq-pois-offset) through its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) and has no [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta$ of its own. In other words, ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ is an [offset term](https://morrison-lab.github.io/pds/distributions.html#def-offset).

> **NOTE:**
>
> **Exercise 1.2** State the units of $\mu$ in [Equation 1.3](#eq-mean-poisson).

> **NOTE:**
>
> *Solution 1.2*. $\mu$ is the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$. Because $Y$ represents a [count](https://morrison-lab.github.io/sds/data.html#def-count) of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), $\mu$ is expressed in units of event counts; for example:
>
> - 3.1 cyclones,
> - 10.23 ER visits,
> - 15.01 infections.

> **NOTE:**
>
> **Exercise 1.3** State the units of ${\lambda}$ in [Equation 1.3](#eq-mean-poisson).

> **NOTE:**
>
> *Solution 1.3*. ${\lambda}= \mu/t$, so ${\lambda}$ is an [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) per unit of [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $t$. For example:
>
> - 3.1 cyclones *per year*,
> - 2.023 ER visits per 10 person-years,
> - 15.01 infections per 1000 person-years at risk.

# 2 Interpreting Poisson regression models

Applying the [general procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) to the log-rate [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {\operatorname{log}\mathopen{}\left\{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ shows that $\beta_j$ is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in log-rates per one-unit increase in $x_j$, when every other [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) keeps the same value (0, if the model has [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction)).

Differences on the log-rate scale become ratios on the rate scale, because exponentiating a difference yields a quotient:

$${\operatorname{exp}\mathopen{}\left\{a - b\right\}\mathclose{}} = \frac{{\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{b\right\}\mathclose{}}} \tag{2.1}$$

(recall from [Algebra 2](https://morrison-lab.github.io/mds/algebra-exponentials.html#cor-exp-sum))

So Poisson regression coefficients are naturally interpreted through rate ratios.

> **NOTE:**
>
> **Definition 2.1 (Rate ratio between covariate patterns)**
>
> In a model for the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ as a function of the covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, the **[rate ratio](../chapters/study-designs.llms.md#def-rate-ratio)** comparing covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ to covariate pattern $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is
>
> $$\text{ϙ}_{{\lambda}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \stackrel{\text{def}}{=}\frac{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\lambda}(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})} \tag{2.2}$$

> **NOTE:**
>
> **Example 2.1 (Rate ratio for smoking)**
>
> In [Example 1.1](#exm-poisson-reg), smokers ($x_1 = 1$) have hospitalization [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) $0.003$ per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) and non-smokers ($x_1 = 0$) have rate $0.002$ per person-year, so by [Definition 2.1](#def-rate-ratio-patterns):
>
> $$\begin{aligned}
> \text{ϙ}_{{\lambda}}(1 : 0)
> &= \frac{{\lambda}(1)}{{\lambda}(0)}
> && \text{(definition of rate ratio)} \\
> &= \frac{0.003}{0.002}
> && \text{(substitute the two rates)} \\
> &= 1.5
> && \text{(divide)}
> \end{aligned}
> \tag{2.3}$$
>
> Smokers are hospitalized at 1.5 times the rate of non-smokers.

> **NOTE:**
>
> **Theorem 2.1 (Rate ratios in Poisson regression)** In a Poisson regression model ([Definition 1.1](#def-poisson-reg)), suppose [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $x_j$ enters the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ only through the single term $\beta_j x_j$ (no [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) or transformations involving $x_j$). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two covariate patterns that differ only in that $x_j = a$ and $x^*_j = b$. Then
>
> $$\text{ϙ}_{{\lambda}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\beta_j (a - b)\right\}\mathclose{}} \tag{2.4}$$
>
> and for any common exposure magnitude $t > 0$, the ratio of expected counts equals the same rate ratio:
>
> $$\frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)}{\mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, t)} = \text{ϙ}_{{\lambda}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \tag{2.5}$$

> **NOTE:**
>
> *Proof*. Because $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ agree on every [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) except $x_j$, every term of $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ except $\beta_j x_j$ is shared with $\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$:
>
> $$\begin{aligned}
> \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \mathopen{}\left(\beta_0 + \beta_1 x_1 + \ldots+ {{\color{red}{\beta_j a}}} + \ldots+ \beta_p x_p\right)\mathclose{} \\
> &\phantom{={}} - \mathopen{}\left(\beta_0 + \beta_1 x_1 + \ldots+ {{\color{red}{\beta_j b}}} + \ldots+ \beta_p x_p\right)\mathclose{}
> \\ &\quad \text{(substitute the linear predictor)} \\
> &= {{\color{red}{\beta_j a}}} - {{\color{red}{\beta_j b}}}
> \\ &\quad \text{(subtract the equal terms)} \\
> &= {{\color{red}{\beta_j (a - b)}}}
> \\ &\quad \text{(factor out } \beta_j \text{)}
> \end{aligned}
> \tag{2.6}$$
>
> Then the rate ratio is:
>
> $$\begin{aligned}
> \text{ϙ}_{{\lambda}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\lambda}(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> \\ &\quad \text{(definition of rate ratio)} \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}}
> \\ &\quad \text{(Poisson regression rate function)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}
> \\ &\quad \text{(quotient rule for exponentials)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_j (a - b)\right\}\mathclose{}}
> \\ &\quad \text{(substitute the difference of linear predictors)}
> \end{aligned}
> \tag{2.7}$$
>
> For the expected counts at a common exposure $t > 0$:
>
> $$\begin{aligned}
> \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)}{\mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, t)}
> &= \frac{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot t}{{\lambda}(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot t}
> && \text{(Poisson regression mean function)} \\
> &= \frac{{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\lambda}(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(divide top and bottom by } t > 0 \text{)} \\
> &= \text{ϙ}_{{\lambda}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> && \text{(definition of rate ratio)}
> \end{aligned}
> \tag{2.8}$$

> **NOTE:**
>
> **Example 2.2 (Rate ratio for a ten-year age difference)**
>
> Suppose a Poisson regression model for emergency-room visits includes age in years, $x_1$, with coefficient $\beta_1 = 0.03$ and no interactions involving age. By [Theorem 2.1](#thm-poisson-rate-ratio) with $a = 60$ and $b = 50$, the rate ratio comparing a 60-year-old to a 50-year-old with the same values of every other covariate is:
>
> $$\begin{aligned}
> \text{ϙ}_{{\lambda}}(60 : 50)
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1 (60 - 50)\right\}\mathclose{}}
> && \text{(rate ratio theorem)} \\
> &= {\operatorname{exp}\mathopen{}\left\{0.03 \cdot 10\right\}\mathclose{}}
> && \text{(substitute } \beta_1 \text{ and subtract)} \\
> &= {\operatorname{exp}\mathopen{}\left\{0.3\right\}\mathclose{}}
> && \text{(multiply)} \\
> &\approx 1.350
> && \text{(evaluate)}
> \end{aligned}
> \tag{2.9}$$
>
> A one-year age difference instead gives ${\operatorname{exp}\mathopen{}\left\{0.03\right\}\mathclose{}} \approx 1.030$, a 3% higher rate per year of age. The ten-year rate ratio is not ten times the one-year excess: ${\operatorname{exp}\mathopen{}\left\{0.3\right\}\mathclose{}} = \mathopen{}\left({\operatorname{exp}\mathopen{}\left\{0.03\right\}\mathclose{}}\right)\mathclose{}^{10}$, because rate ratios multiply across successive one-year steps.

# 3 Example: needle-sharing

(adapted from Vittinghoff et al. [\[2\]](#ref-vittinghoff2e), §8)

Show R code

``` downlit
library(tidyverse)
library(haven)
needles <-
  here::here("inst/extdata/needle_sharing.dta") |>
  read_dta() |>
  as_tibble() |>
  mutate(
    hivstat = hivstat |>
      case_match(1 ~ "HIV+", 0 ~ "HIV-") |>
      factor() |>
      relevel(ref = "HIV-"),
    polydrug = polydrug |>
      case_match(1 ~ "multiple drugs used", 0 ~ "one drug used") |>
      factor() |>
      relevel(ref = "one drug used"),
    homeless = homeless |>
      case_match(1 ~ "homeless", 0 ~ "not homeless") |>
      factor() |>
      relevel(ref = "not homeless"),
    sexabuse = sexabuse |>
      case_match(1 ~ "yes", 0 ~ "no") |>
      factor() |>
      relevel(ref = "no"),
    ethn = ethn |>
      factor() |>
      forcats::fct_lump_min(min = 5, other_level = "Other") |>
      relevel(ref = "White"),
    sex = sex |> factor() |> relevel(ref = "M")
  ) |>
  labelled::set_variable_labels(
    "id" = "Participant identifier",
    "sex" = "Biological sex (reference = Male)",
    "ethn" = "Self-reported ethnicity (reference = White; n<5 lumped to Other)",
    "age" = "Age at first interview (years)",
    "dprsn_dx" = "Depression diagnosis indicator",
    "sexabuse" = "History of sexual abuse (1 = yes, 0 = no)",
    "shared_syr" = "Number of shared syringes (in 30 days)",
    "hivstat" = "HIV serostatus (reference = HIV-)",
    "hplsns" = "Hopelessness score",
    "nivdu" = "Number of injections (in 30 days)",
    "shsyryn" = "Shared syringe? (1 = yes, 0 = no)",
    "sqrtnivd" = "sqrt(No. of injections in 30 days)",
    "logshsyr" = "log(No. of shared needles)",
    "polydrug" = "Multiple non-injection drugs used?",
    "sqrtninj" = "sqrt(No. of injections in 30 days); duplicate of sqrtnivd",
    "homeless" = "Homeless? (reference = not homeless)",
    "shsyr" = "Shared needles (30 days); sparse duplicate of shared_syr"
  )
```

## 3.1 Introduction

This example, from Vittinghoff et al. [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), models *risky drug-use behavior* — needle sharing — among injection drug users (IDUs), a behavior of public-health interest because shared syringes can transmit blood-borne infections. We examine how needle-sharing frequency relates to participants’ age, sex, ethnicity, housing status (homelessness), drug-use patterns, HIV serostatus, sexual-abuse history, and hopelessness score; injection frequency reflects how often each participant has the opportunity to share a syringe.

These data are a sample of injection drug users distributed with Vittinghoff et al. [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e) via the [UCSF companion website](https://regression.ucsf.edu/second-edition/data-examples-and-problems); the original study is not documented in the textbook or the companion materials. One possible (though unconfirmed) source is Tsui et al. [\[9\]](#ref-tsui2009hcv), a study of injection-drug-using participants in San Francisco co-authored by one of the textbook’s authors (E. Vittinghoff). There are $n = 128$ participants and 17 variables. Our outcome is `shared_syr`, the number of times a participant shared a syringe in the past 30 days.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> dict <- tibble(
>   variable = names(needles),
>   description = labelled::get_variable_labels(needles) |> 
>     sapply(function(x) ifelse(is.null(x), "", x)),
> )
> dict |> pander::pander()
> ```
>
> | variable | description |
> |:--:|:--:|
> | id | Participant identifier |
> | sex | Biological sex (reference = Male) |
> | ethn | Self-reported ethnicity (reference = White; n\<5 lumped to Other) |
> | age | Age at first interview (years) |
> | dprsn_dx | Depression diagnosis indicator |
> | sexabuse | History of sexual abuse (1 = yes, 0 = no) |
> | shared_syr | Number of shared syringes (in 30 days) |
> | hivstat | HIV serostatus (reference = HIV-) |
> | hplsns | Hopelessness score |
> | nivdu | Number of injections (in 30 days) |
> | shsyryn | Shared syringe? (1 = yes, 0 = no) |
> | sqrtnivd | sqrt(No. of injections in 30 days) |
> | logshsyr | log(No. of shared needles) |
> | polydrug | Multiple non-injection drugs used? |
> | sqrtninj | sqrt(No. of injections in 30 days); duplicate of sqrtnivd |
> | homeless | Homeless? (reference = not homeless) |
> | shsyr | Shared needles (30 days); sparse duplicate of shared_syr |
>
> Table 3.1: Data dictionary for `needles` data

[Table 3.2](#tbl-needles-demographics) summarizes the demographic and behavioural variables for the participants.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> needles |>
>   dplyr::select(-id) |>
>   gtsummary::tbl_summary()
> ```
>
> [TABLE]
>
> Table 3.2: Demographics and behavioural variables for the needle-sharing dataset (all participants).

Before modeling, we sketch a hypothesized causal structure for these variables.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(dagitty)
> library(ggdag)
> library(dplyr)
>
> # This design is a cross-sectional study: every covariate is measured at a
> # single interview, so we cannot causally order time-varying covariates among
> # themselves. We draw their mutual associations -- from shared, unobserved
> # earlier circumstances -- as non-directional (bidirected) edges, instead of
> # giving each covariate its own separate latent "past state" node.
> demographics <- c("age", "sex", "ethn") # fixed at (or determined by) birth
> covariates <- c(
>   "homeless", "polydrug", "hivstat", "sexabuse", "dprsn_dx", "hplsns"
> )
>
> # every unordered pair of time-varying covariates gets a bidirected edge
> covariate_pairs <- utils::combn(covariates, 2)
> bidirected_edges <- paste(covariate_pairs[1, ], "<->", covariate_pairs[2, ])
> demographic_edges <- as.vector(
>   outer(demographics, covariates, function(a, b) paste(a, "->", b))
> )
>
> needles_dag <- dagitty(paste0("dag {", paste(c(
>   # birth-fixed demographics cause the current states, injection frequency,
>   # and the outcome
>   demographic_edges,
>   paste(demographics, "-> nivdu"),
>   paste(demographics, "-> shared_syr"),
>   # time-varying covariates are mutually associated, with no causal ordering
>   bidirected_edges,
>   # each time-varying covariate can affect injection frequency and the outcome
>   paste(covariates, "-> nivdu"),
>   paste(covariates, "-> shared_syr"),
>   # injecting is the only mediator: sharing a syringe requires injecting
>   "nivdu -> shared_syr",
>   # study inclusion is conditioned on; several covariates affect being sampled,
>   # so conditioning on `selected` induces associations (selection bias)
>   paste(c(demographics, "homeless", "polydrug", "hivstat"), "-> selected")
> ), collapse = "; "), "}"))
>
> # layout: time flows left -> right (birth-fixed demographics -> current
> # covariates -> injection frequency -> shared syringes)
> y_cov <- seq(4, -4, length.out = length(covariates))
> coordinates(needles_dag) <- list(
>   x = c(
>     age = -1, sex = -1, ethn = -1,
>     setNames(rep(2, length(covariates)), covariates),
>     nivdu = 5, shared_syr = 7, selected = 5
>   ),
>   y = c(
>     age = 2, sex = 0, ethn = -2,
>     setNames(y_cov, covariates),
>     nivdu = 3.2, shared_syr = 0, selected = -5.5
>   )
> )
>
> needles_tidy <- needles_dag |>
>   tidy_dagitty() |>
>   mutate(role = case_when(
>     name == "homeless" ~ "exposure",
>     name == "shared_syr" ~ "outcome",
>     name == "nivdu" ~ "mediator",
>     name == "selected" ~ "study inclusion (conditioned on)",
>     name %in% demographics ~ "demographic (birth-fixed)",
>     TRUE ~ "time-varying covariate (current/recent status)"
>   ))
>
> # split edges so associations and causal arrows can be styled separately
> directed_edges <- function(d) dplyr::filter(d, .data$direction == "->")
> association_edges <- function(d) dplyr::filter(d, .data$direction == "<->")
>
> # arrows reach `selected` from the upper left, so its label goes below it
> labels_above <- function(d) dplyr::filter(d, .data$name != "selected")
> labels_below <- function(d) dplyr::filter(d, .data$name == "selected")
>
> needles_tidy |>
>   ggplot() +
>   aes(x = x, y = y, xend = xend, yend = yend) +
>   # non-directional associations among time-varying covariates: dashed grey arcs
>   geom_dag_edges_arc(
>     data = association_edges, curvature = 0.4, arrow = NULL,
>     edge_colour = "grey65", edge_linetype = "dashed", edge_width = 0.4,
>     start_cap = ggraph::circle(5, "mm"), end_cap = ggraph::circle(5, "mm")
>   ) +
>   # causal (directed) edges: solid arrows
>   geom_dag_edges_link(
>     data = directed_edges, edge_width = 0.35, edge_colour = "grey20",
>     start_cap = ggraph::circle(5, "mm"), end_cap = ggraph::circle(5, "mm")
>   ) +
>   geom_dag_point(aes(colour = role, shape = role), size = 7) +
>   geom_dag_label(
>     data = labels_above, colour = "black", size = 3.3, nudge_y = 0.65,
>     fill = "white"
>   ) +
>   geom_dag_label(
>     data = labels_below, colour = "black", size = 3.3, nudge_y = -0.65,
>     fill = "white"
>   ) +
>   scale_shape_manual(values = c(
>     "exposure" = 16, "outcome" = 16, "mediator" = 16,
>     "study inclusion (conditioned on)" = 15,
>     "demographic (birth-fixed)" = 16,
>     "time-varying covariate (current/recent status)" = 16
>   )) +
>   scale_colour_manual(values = c(
>     "exposure" = "#d73027", "outcome" = "#4575b4", "mediator" = "#1a9850",
>     "study inclusion (conditioned on)" = "grey30",
>     "demographic (birth-fixed)" = "grey55",
>     "time-varying covariate (current/recent status)" = "grey80"
>   )) +
>   guides(colour = guide_legend(nrow = 2), shape = guide_legend(nrow = 2)) +
>   coord_cartesian(clip = "off") +
>   theme_dag() +
>   theme(legend.position = "bottom", legend.title = element_blank())
> ```
>
> [![Causal diagram with twelve variables in four columns, read from left to right. Age, sex, and ethnicity are in the first column. The second column holds homelessness, multiple drug use, HIV status, sexual abuse history, depression diagnosis, and hopelessness, with a dashed arc between every pair of them. The third column holds injection frequency and the square study inclusion node. Shared syringes is alone in the last column. Solid arrows go from each variable in the first column to each one in the second, and from every variable in the first two columns to injection frequency and to shared syringes. Injection frequency has an arrow to shared syringes. Age, sex, ethnicity, homelessness, multiple drug use, and HIV status have arrows to study inclusion.](count-regression_files/figure-html/unnamed-chunk-4-1.png)](count-regression_files/figure-html/unnamed-chunk-4-1.png "Figure 3.1: Hypothesized causal structure for the needle-sharing example, drawn for a cross-sectional study. The exposure of interest is homelessness (homeless, red) and the outcome is the count of shared syringes (shared_syr, blue). Injection frequency (nivdu, green) is the one genuine mediator: sharing a syringe requires injecting. Demographic variables (age, sex, ethn, darker gray) are fixed at (or determined by) birth, so they sit upstream of every other variable, with arrows into the time-varying covariates, injection frequency, and the outcome.  Because every other covariate is measured at the same single interview, we cannot order the time-varying covariates (lighter gray) causally among themselves.  Their mutual associations — from shared, unobserved earlier circumstances — are drawn as dashed, non-directional edges. Each time-varying covariate may still affect injection frequency and the 30-day  outcome, shown as solid arrows into nivdu and shared_syr. The study-inclusion indicator (selected, square) is conditioned on by design.  Because several covariates influence who is sampled, conditioning on it can induce associations among them (selection bias).")
>
> Figure 3.1: Hypothesized causal structure for the needle-sharing example, drawn for a **cross-sectional** study. The exposure of interest is homelessness (`homeless`, red) and the outcome is the count of shared syringes (`shared_syr`, blue). Injection frequency (`nivdu`, green) is the one genuine mediator: sharing a syringe requires injecting. Demographic variables (`age`, `sex`, `ethn`, darker gray) are fixed at (or determined by) birth, so they sit upstream of every other variable, with arrows into the [time-varying covariates](../chapters/building-cox-models.llms.md#def-time-dependent-covariate), injection frequency, and the outcome. Because every other covariate is measured at the same single interview, we cannot order the time-varying covariates (lighter gray) causally among themselves. Their mutual associations — from shared, unobserved earlier circumstances — are drawn as dashed, non-directional edges. Each time-varying covariate may still affect injection frequency and the 30-day outcome, shown as solid arrows into `nivdu` and `shared_syr`. The study-inclusion [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) (`selected`, square) is conditioned on by design. Because several covariates influence who is sampled, conditioning on it can induce associations among them (selection bias).

We treat **homelessness as the exposure of interest** and ask how it affects the number of shared syringes — following Vittinghoff et al. [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), who model this outcome on `homeless`.

Injection frequency `nivdu` is a **[mediator](../chapters/causal-inference.llms.md#def-mediator)**: a shared syringe is necessarily one of the injections, so homelessness can raise sharing partly by raising how often a person injects. Because `nivdu` lies *on* the causal path from `homeless` to `shared_syr`, we do **not** adjust for it (neither as a covariate nor as an [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset)); doing so would block that path and estimate only a partial effect. We want the **total** effect of homelessness on needle-sharing.

Because the study is **cross-sectional**, the remaining covariates are measured at the same interview as the exposure, so we cannot order them causally relative to `homeless` or to one another. We draw their mutual associations as non-directional (bidirected) edges and adjust for the measured covariates to control the [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) they carry. A single fitted coefficient is therefore an **adjusted association**, not an isolated causal effect.

Conditioning on study inclusion (`selected`) is unavoidable — we only observe people who were sampled — but because several covariates influence who is sampled, it can induce **selection bias** that no covariate adjustment removes.

[Table 3.3](#tbl-needle-data) shows the data.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> needles
> ```
>
> Table 3.3: The needle-sharing [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), for each participant.

[Figure 3.2](#fig-needles) plots the shared-syringe counts against age, split by the covariate subgroups (point size shows injection frequency).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
>
> needles |>
>   ggplot() +
>   aes(
>     x = age,
>     y = shared_syr,
>     shape = sex,
>     col = hivstat
>   ) +
>   geom_point(aes(size = nivdu), alpha = .5) +
>   scale_size_area(max_size = 4) +
>   scale_y_continuous(
>     transform = "pseudo_log",
>     breaks = c(0, 1, 3, 10, 30, 60)
>   ) +
>   facet_grid(cols = vars(polydrug), rows = vars(homeless)) +
>   labs(
>     y = "Number of shared syringes (30 days)",
>     shape = "Sex",
>     col = "HIV status",
>     size = "Injections (30 days)"
>   ) +
>   theme(legend.position = "bottom", legend.box = "vertical")
> ```
>
> [![Scatter plots of shared syringes against age, from 19 to 54 years, in a grid: rows for not homeless, homeless, and housing status missing, and columns for one drug used and multiple drugs used. Most dots sit at 0 in every panel. With one drug used, the largest counts are 30 among those not homeless and 60 among the homeless. With multiple drugs used, everyone not homeless has a count of 0, and the largest count among the homeless is 8. The missing row holds two dots, both at 0. The counts above 0 are spread over all ages.](count-regression_files/figure-html/unnamed-chunk-6-1.png)](count-regression_files/figure-html/unnamed-chunk-6-1.png "Figure 3.2: Shared syringes by age, split by housing status (down) and multiple drug use (across). Color shows HIV status, symbols show sex, and size shows the number of injections. The vertical axis uses the pseudo_log transform, which places large counts by their logs and can still show 0. NA marks a missing value.")
>
> Figure 3.2: Shared syringes by age, split by housing status (down) and multiple drug use (across). Color shows HIV status, symbols show sex, and size shows the number of injections. The vertical axis uses the `pseudo_log` transform, which places large [counts](https://morrison-lab.github.io/sds/data.html#def-count) by their [logs](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) and can still show 0. `NA` marks a missing value.

[Figure 3.3](#fig-needles-raw) shows the underlying counts: the number of shared syringes against the number of injections, with a dashed $y = x$ line marking the ceiling where every injection involves a shared syringe.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
>
> needles |>
>   ggplot() +
>   aes(
>     x = nivdu,
>     y = shared_syr,
>     shape = sex,
>     col = hivstat
>   ) +
>   geom_point(alpha = .5) +
>   geom_abline(slope = 1, intercept = 0, linetype = "dashed", alpha = .5) +
>   # both axes are counts, so pseudo-log both: a shared transform keeps the
>   # y = x reference line straight (data diagonal -> panel diagonal)
>   scale_x_continuous(
>     transform = "pseudo_log",
>     breaks = c(0, 3, 10, 30, 100, 300, 900)
>   ) +
>   scale_y_continuous(
>     transform = "pseudo_log",
>     breaks = c(0, 1, 3, 10, 30, 60)
>   ) +
>   facet_grid(cols = vars(polydrug), rows = vars(homeless)) +
>   labs(
>     x = "Number of injections (in 30 days)",
>     y = "Number of shared syringes (in 30 days)",
>     shape = "Sex",
>     col = "HIV status"
>   ) +
>   theme(legend.position = "bottom", legend.box = "vertical")
> ```
>
> [![Scatter plots of shared syringes against injections, both over 30 days, in a grid: rows for not homeless, homeless, and housing status missing, and columns for one drug used and multiple drugs used. Injections run from 0 to 900 and shared syringes from 0 to 60. A dashed line in each panel marks equal numbers. No dot lies above the line, and most sit at 0 shared syringes. Apart from a dot at 0 injections, only three dots touch the line, all for homeless participants with one drug used, at 4, 45, and 60 injections.](count-regression_files/figure-html/unnamed-chunk-7-1.png)](count-regression_files/figure-html/unnamed-chunk-7-1.png "Figure 3.3: Number of shared syringes versus number of injections (raw counts, 30-day window). The dashed line marks y = x (every injection involves a shared syringe). Color shows HIV status, and symbols show sex. Both axes use the pseudo_log transform, as in Figure 3.2.")
>
> Figure 3.3: Number of shared syringes versus number of injections (raw counts, 30-day window). The dashed line marks $y = x$ (every injection involves a shared syringe). Color shows HIV status, and symbols show sex. Both axes use the `pseudo_log` transform, as in [Figure 3.2](#fig-needles).

## 3.2 Covariate counts

[Table 3.4](#tbl-count-needles) says how many participants are in each category of three [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> needles |>
>   dplyr::select(sex, homeless, polydrug) |>
>   tidyr::pivot_longer(
>     cols = sex:polydrug,
>     names_to = "Covariate",
>     values_to = "Category"
>   ) |>
>   dplyr::count(Covariate, Category, name = "Participants") |>
>   knitr::kable()
> ```
>
> | Covariate | Category            | Participants |
> |:----------|:--------------------|-------------:|
> | homeless  | not homeless        |           63 |
> | homeless  | homeless            |           61 |
> | homeless  | NA                  |            4 |
> | polydrug  | one drug used       |          109 |
> | polydrug  | multiple drugs used |           19 |
> | sex       | M                   |           97 |
> | sex       | F                   |           30 |
> | sex       | Trans               |            1 |
>
> Table 3.4: Numbers of participants in the needle-sharing study by sex, housing status, and multiple drug use.

There’s only one individual with `sex = Trans`, which unfortunately isn’t enough data to analyze. We will remove that individual:

remove singleton observation with sex == Trans

``` downlit
needles <- needles |> filter(sex != "Trans")
```

## 3.3 Model

Following Vittinghoff et al. [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), we take **homelessness as the exposure of interest** and ask how it affects the **count** of shared syringes, using a Poisson regression (log link) rather than modeling a rate. The remaining covariates enter as adjustments for [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) ([Figure 3.1](#fig-needles-dag)): because the study is cross-sectional, they are mutually associated with homelessness through shared, unobserved earlier circumstances, which we cannot resolve into a causal order.

> **NOTE:**
>
> **Exercise 3.1** A Poisson *rate* model would add `offset(log(nivdu))`, forcing the expected count to be proportional to injection frequency (the coefficient of `log(nivdu)` fixed at exactly 1). Why not use `nivdu` as an [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) here?

> **NOTE:**
>
> *Solution 3.1*. We avoid an offset here for two reasons:
>
> - **`nivdu` is a [mediator](../chapters/causal-inference.llms.md#def-mediator), not a [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time.** Homelessness can raise sharing partly by raising how often a person injects ([Figure 3.1](#fig-needles-dag)). If the model includes `nivdu`, as an offset or as a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) only the part of the effect that does not go through injecting. We want the *total* effect of homelessness on needle sharing.
> - **An offset assumes proportionality.** We use an offset when we know “by construction” that the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is exactly 1 [\[2, p. 311\]](#ref-vittinghoff2e). Following a participant for half a year instead of a year halves the [expected count](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count), so follow-up time qualifies. Nothing in the design of this study makes the number of shared syringes [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the number of injections. [Example: The needle-sharing data do not settle whether injections belong in an offset](../chapters/overdispersion-excess-zeros.llms.md#exm-needles-offset-check) checks that assumption with the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

Vittinghoff’s analysis uses neither an offset nor `nivdu` as a covariate.

> **NOTE:**
>
> *Remark 3.1* (Ask whether the exposure of interest can change the denominator). Before we use a variable as an [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset), we recommend asking whether the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of interest can change it:
>
> - **No**: the study design sets the variable, as with planned [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time or the area surveyed. An offset compares [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate).
> - **Yes**: the variable is a [mediator](../chapters/causal-inference.llms.md#def-mediator), such as the number of injections in this study. An offset compares shared syringes *per injection*, which leaves out the effect of homelessness on the number of injections.

We adjust for the measured covariates to control the confounding they carry in [Figure 3.1](#fig-needles-dag) — demographic (`age`, `sex`, `ethn`), social (`polydrug`), serostatus (`hivstat`), and trauma/mental-health (`sexabuse`, hopelessness score `hplsns`) — using **main effects only**. We exclude the mediator `nivdu` (discussed in [Exercise 3.1](#exr-nivdu-offset)) and the depression indicator `dprsn_dx`, whose `1`/`5` coding is undocumented in the source data and so cannot be interpreted.

Show R code

``` downlit
glm1 <- glm(
  formula = shared_syr ~ homeless +
    age + sex + ethn + polydrug + hivstat + sexabuse + hplsns,
  family = stats::poisson,
  data = needles
)
```

The [Poisson regression model](#def-poisson-reg) for the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) number of shared syringes $Y$ is:

$$\begin{aligned}
{\operatorname{log}\mathopen{}\left\{{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right\}\mathclose{}}
  = \beta_0
  &+ \beta_{\text{homeless}} x_{\text{homeless}}
   + \beta_{\text{age}} x_{\text{age}}
   + \beta_{\text{sexF}} x_{\text{sexF}} \\
  &+ \beta_{\text{AA}} x_{\text{AA}}
   + \beta_{\text{Hispanic}} x_{\text{Hispanic}}
   + \beta_{\text{Other}} x_{\text{Other}} \\
  &+ \beta_{\text{polydrug}} x_{\text{polydrug}}
   + \beta_{\text{hivstatHIV+}} x_{\text{hivstatHIV+}} \\
  &+ \beta_{\text{sexabuse}} x_{\text{sexabuse}}
   + \beta_{\text{hplsns}} x_{\text{hplsns}}
\end{aligned}
\tag{3.1}$$

In [Equation 3.1](#eq-needles-pois-model):

- $x_{\text{age}}$ is the participant’s age in years, and $x_{\text{hplsns}}$ is their hopelessness score.
- Each other $x$ is an [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable): it is 1 if the participant is in the named group, and 0 otherwise.
- $x_{\text{AA}}$, $x_{\text{Hispanic}}$, and $x_{\text{Other}}$ are 0 for White participants, who are the [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level).

Of these 127 participants, the fit uses the 109 who are [complete cases](../chapters/incomplete-data.llms.md#def-complete-case) for these variables. The other 18 have a missing value, most often for HIV status. Two of the missing HIV values are coded `2` in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The data dictionary doesn’t explain that code, so we treat it as missing.

[Table 3.5](#tbl-needles-pois) gives the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
>
> library(parameters)
> glm1 |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter                      | IRR  |    SE    |    95% CI    |   z   |    p    |
> |:-------------------------------|:----:|:--------:|:------------:|:-----:|:-------:|
> | (Intercept)                    | 3.69 |   1.35   | (1.78, 7.46) | 3.58  | \< .001 |
> | homeless (homeless)            | 6.04 |   1.01   | (4.38, 8.45) | 10.73 | \< .001 |
> | age                            | 0.96 | 8.79e-03 | (0.94, 0.97) | -4.75 | \< .001 |
> | sex (F)                        | 2.42 |   0.36   | (1.81, 3.23) | 5.97  | \< .001 |
> | ethn (AA)                      | 2.59 |   0.48   | (1.80, 3.74) | 5.13  | \< .001 |
> | ethn (Hispanic)                | 1.78 |   0.57   | (0.91, 3.20) | 1.81  |  0.070  |
> | ethn (Other)                   | 1.04 |   0.41   | (0.44, 2.08) | 0.09  |  0.927  |
> | polydrug (multiple drugs used) | 0.19 |   0.06   | (0.10, 0.33) | -5.48 | \< .001 |
> | hivstat (HIV+)                 | 0.11 |   0.05   | (0.04, 0.25) | -4.72 | \< .001 |
> | sexabuse (yes)                 | 0.23 |   0.07   | (0.12, 0.40) | -4.71 | \< .001 |
> | hplsns                         | 0.97 |   0.01   | (0.94, 1.00) | -2.21 |  0.027  |
>
> Table 3.5: [Poisson regression model](#def-poisson-reg) of the number of shared syringes in the past 30 days, in the needle-sharing study [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), with exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

Show R code

``` downlit
# Predicted expected counts across age for the two homelessness groups,
# holding the other covariates at their reference levels (hplsns at its
# median). The model has no offset, so exponentiating the linear
# predictor gives the expected number of shared syringes directly.
ref_lvl <- function(v, model) levels(model$model[[v]])[1]
pred_grid <- expand.grid(
  age = seq(min(glm1$model$age), max(glm1$model$age), length.out = 100),
  homeless = levels(glm1$model$homeless),
  sex = ref_lvl("sex", glm1),
  ethn = ref_lvl("ethn", glm1),
  polydrug = ref_lvl("polydrug", glm1),
  hivstat = ref_lvl("hivstat", glm1),
  sexabuse = ref_lvl("sexabuse", glm1),
  hplsns = median(glm1$model$hplsns)
)
pred_link <- predict(glm1, newdata = pred_grid, type = "link", se.fit = TRUE)
pred_grid$shared_syr <- exp(pred_link$fit)
# 95% intervals are computed on the log scale, then exponentiated:
pred_grid$lower <- exp(pred_link$fit - 1.96 * pred_link$se.fit)
pred_grid$upper <- exp(pred_link$fit + 1.96 * pred_link$se.fit)
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> ggplot(glm1$model) +
>   aes(x = age, y = shared_syr, colour = homeless) +
>   geom_point(alpha = 0.4) +
>   geom_ribbon(
>     data = pred_grid,
>     aes(ymin = lower, ymax = upper, fill = homeless),
>     alpha = 0.2,
>     colour = NA
>   ) +
>   geom_line(data = pred_grid, linewidth = 1) +
>   scale_y_continuous(
>     transform = "pseudo_log",
>     breaks = c(0, 1, 3, 10, 30, 60)
>   ) +
>   labs(
>     y = "Number of shared syringes (30 days)",
>     colour = "Housing status",
>     fill = "Housing status"
>   ) +
>   theme_bw() +
>   theme(legend.position = "bottom")
> ```
>
> [![Two falling curves of expected shared syringes against age, from 19 to 54 years, each inside a shaded band, over a scatter plot of the observed counts. The homeless curve falls from about 8 to about 2, and the curve for those not homeless falls from about 1.4 to about 0.3. The two bands do not overlap at any age. Most observed counts are 0, and the largest is 60.](count-regression_files/figure-html/unnamed-chunk-11-1.png)](count-regression_files/figure-html/unnamed-chunk-11-1.png "Figure 3.4: Fitted Poisson model: expected sharing by age and housing status. The other categorical covariates are at their reference levels, and the hopelessness score is at its median. The shaded bands are pointwise 95% confidence intervals for the expected count, from the model-based standard errors. The dots are the observed counts.")
>
> Figure 3.4: [Fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [Poisson model](#def-poisson-reg): [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) sharing by age and housing status. The other [categorical covariates](https://morrison-lab.github.io/sds/data.html#def-categorical-var) are at their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level), and the hopelessness score is at its [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median). The shaded bands are pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [expected count](https://morrison-lab.github.io/pds/expectation.html#def-expectation), from the model-based [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE). The dots are the observed [counts](https://morrison-lab.github.io/sds/data.html#def-count).

## 3.4 Interpreting the coefficients

For a [Poisson regression model](#def-poisson-reg), [Theorem 2.1](#thm-poisson-rate-ratio) turns each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) into a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [expected counts](https://morrison-lab.github.io/pds/expectation.html#def-expectation). Vittinghoff et al. [\[2\]](#ref-vittinghoff2e) calls this ratio an [incidence rate ratio](../chapters/study-designs.llms.md#def-rate-ratio) (IRR). ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$ is the ratio for two participants who [differ by](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) one unit in $x_j$ and have the same values of the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that matters most here is the ratio for homelessness. The other coefficients adjust for [confounding](../chapters/causal-inference.llms.md#def-confounding-obs), and their ratios are not effects of separate interest. The model leaves out the [mediator](../chapters/causal-inference.llms.md#def-mediator) `nivdu`, so the ratio for homelessness includes the part that acts through how often a person injects. That ratio estimates the effect of homelessness only if the other covariates remove all of the confounding and the way participants entered the study does not distort the comparison. A cross-sectional study cannot confirm these two assumptions.

Show R code

``` downlit
irr <- coef(glm1) |> exp()
round(irr, 3)
#>                 (Intercept)            homelesshomeless 
#>                       3.690                       6.044 
#>                         age                        sexF 
#>                       0.957                       2.419 
#>                      ethnAA                ethnHispanic 
#>                       2.592                       1.782 
#>                   ethnOther polydrugmultiple drugs used 
#>                       1.037                       0.187 
#>                 hivstatHIV+                 sexabuseyes 
#>                       0.113                       0.229 
#>                      hplsns 
#>                       0.969
glm1_crude <- update(glm1, . ~ homeless, data = glm1$model)
irr_crude <- coef(glm1_crude) |> exp()
round(irr_crude, 3)
#>      (Intercept) homelesshomeless 
#>            1.000            3.074
```

**Homelessness.** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{homeless}}\right\}\mathclose{}} = 6.04$: the [expected number](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of shared syringes is about 6 times as high for homeless participants as for participants who are not homeless. Without the other covariates, Vittinghoff et al. [\[2, Table 8.2, p. 318\]](#ref-vittinghoff2e) reports a ratio of about 3.3 from 121 participants. For the 109 participants in our fit, the ratio without the other covariates is 3.1. So the adjustment, not the smaller [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), accounts for the larger ratio.

The other [estimated ratios](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are:

- **[Intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept):** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{0}\right\}\mathclose{}} = 3.69$ is the expected count for a reference participant at age 0. A reference participant is male, not homeless, White, and HIV-negative, used one drug, has no history of sexual abuse, and has a hopelessness score of 0. The youngest participant in the fit is 19 years old, so this value has no direct interpretation.
- **Age:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{age}}\right\}\mathclose{}} = 0.957$ per year, so the expected count is about 4% [lower](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) for each additional year of age. Over 10 years, the ratio is ${\operatorname{exp}\mathopen{}\left\{10 \, \hat{\beta}_{\text{age}}\right\}\mathclose{}} = 0.65$. [Figure 3.4](#fig-needles-pois) shows the decline.
- **Female sex:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{sexF}}\right\}\mathclose{}} = 2.42$, so women’s expected count is about 2.4 times men’s.
- **Multiple-drug use:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{polydrug}}\right\}\mathclose{}} = 0.19$, so the expected count is lower for multiple-drug users than for single-drug users. Only 19 participants used multiple drugs, so this estimate is imprecise.
- **HIV status:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{hivstatHIV+}}\right\}\mathclose{}} = 0.11$, so the expected count is lower for HIV-positive participants than for HIV-negative participants. Only 8 participants are HIV-positive, so this estimate is imprecise.
- **Ethnicity:** each ethnicity coefficient compares one group with White participants. Groups with fewer than 5 participants are combined as “Other”.
- **History of sexual abuse:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{sexabuse}}\right\}\mathclose{}} = 0.23$, so the expected count is lower for participants with this history than for participants without it.
- **Hopelessness:** ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{\text{hplsns}}\right\}\mathclose{}} = 0.97$ per unit, so the expected count is about 3% lower for each additional unit of the hopelessness score.

> **WARNING:**
>
> These [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are highly [overdispersed](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion) — the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) far exceeds the mean — so the model-based [Poisson](#def-poisson-reg) [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are too small, and the bands in [Figure 3.4](#fig-needles-pois) are too narrow. Vittinghoff et al. [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e) recommends [robust standard errors](../chapters/overdispersion-excess-zeros.llms.md#def-robust-se) or a [negative-binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) model for this example.

# 4 Inference for count regression models

## 4.1 Maximum likelihood estimates for two groups

> **NOTE:**
>
> **Theorem 4.1 (The estimated rates of two groups are their crude rates)**
>
> Suppose that we [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the [Poisson regression model](#def-poisson-reg) ${\operatorname{log}\mathopen{}\left\{{\lambda}(x)\right\}\mathclose{}} = \beta_0 + \beta_1 x$ with a single [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $x\in \mathopen{}\left\{0, 1\right\}\mathclose{}$ to [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $(y_i, x_i, t_i)$, $i= 1, \ldots, n$. For each group $k \in \mathopen{}\left\{0, 1\right\}\mathclose{}$, let $D_k$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the group’s [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) [count](https://morrison-lab.github.io/sds/data.html#def-count), and let $T_k$ denote its total [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> $$D_k = \sum_{i:\, x_i= k} y_i
> \qquad
> T_k = \sum_{i:\, x_i= k} t_i
> \tag{4.1}$$
>
> Suppose that the event counts $D_0$ and $D_1$ and the exposures $T_0$ and $T_1$ are all positive. Let $\hat{{\lambda}}(0) = {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0\right\}\mathclose{}}$ and $\hat{{\lambda}}(1) = {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0 + \hat{\beta}_1\right\}\mathclose{}}$ denote the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the two [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate). Each [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{{\lambda}}(k)$ is its group’s crude event rate:
>
> $$\hat{{\lambda}}(0) = \frac{D_0}{T_0}
> \qquad
> \hat{{\lambda}}(1) = \frac{D_1}{T_1}
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. First, we find the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation). Let $\mu_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, which is $t_i{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}$. Each $Y_i$ has a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with mean $\mu_i$, so the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell$ is:
>
> $$\begin{aligned}
> &\ell(\beta_0, \beta_1)
> \\ &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{\frac{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}}{{{y_i}!}}\right\}\mathclose{}}
> \\ &\quad \text{(independence; Poisson PMF)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_i{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i- {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(log of a product and quotient)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + \beta_0 + \beta_1 x_i\right)\mathclose{} - \mu_i- {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(log of } \mu_i= t_i{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{4.3}$$
>
> The [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) gives the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of each mean:
>
> $$\frac{\partial}{\partial \beta_0} \mu_i= \mu_i
> \qquad
> \frac{\partial}{\partial \beta_1} \mu_i= \mu_ix_i
> \tag{4.4}$$
>
> The two derivatives of the log-likelihood are:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_0} \ell
> &= \sum_{i=1}^n\mathopen{}\left(y_i- \frac{\partial}{\partial \beta_0} \mu_i\right)\mathclose{}
> && \text{(differentiate term by term)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_i- \mu_i\right)\mathclose{}
> && \text{(derivative of the mean)} \\
> \frac{\partial}{\partial \beta_1} \ell
> &= \sum_{i=1}^n\mathopen{}\left(y_ix_i- \frac{\partial}{\partial \beta_1} \mu_i\right)\mathclose{}
> && \text{(differentiate term by term)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_ix_i- \mu_ix_i\right)\mathclose{}
> && \text{(derivative of the mean)} \\
> &= \sum_{i=1}^nx_i\mathopen{}\left(y_i- \mu_i\right)\mathclose{}
> && \text{(factor out } x_i\text{)}
> \end{aligned}
> \tag{4.5}$$
>
> Next, we solve the score equation for $\beta_1$. Its terms with $x_i= 0$ are zero, and every remaining term has $x_i= 1$ and mean $\mu_i= t_i{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> \sum_{i:\, x_i= 1} \mathopen{}\left(y_i- t_i{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}\right)\mathclose{} &= 0
> && \text{(score equation for } \beta_1 \text{)} \\
> D_1 - T_1 {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}} &= 0
> && \text{(split the sum)} \\
> D_1 &= T_1 {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> && \text{(add to both sides)} \\
> \frac{D_1}{T_1} &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> && \text{(divide by } T_1 > 0 \text{)}
> \end{aligned}
> \tag{4.6}$$
>
> Then we subtract the score equation for $\beta_1$ from the score equation for $\beta_0$. The terms with $x_i= 0$ remain, and each has mean $\mu_i= t_i{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> \sum_{i:\, x_i= 0} \mathopen{}\left(y_i- t_i{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}\right)\mathclose{} &= 0
> && \text{(subtract the equations)} \\
> D_0 - T_0 {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} &= 0
> && \text{(split the sum)} \\
> D_0 &= T_0 {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> && \text{(add to both sides)} \\
> \frac{D_0}{T_0} &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> && \text{(divide by } T_0 > 0 \text{)}
> \end{aligned}
> \tag{4.7}$$
>
> Both crude [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) are positive because $D_0$ and $D_1$ are positive, so their [logarithms](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) give exactly one [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) $(\hat{\beta}_0, \hat{\beta}_1)$:
>
> $$\hat{\beta}_0 = {\operatorname{log}\mathopen{}\left\{\frac{D_0}{T_0}\right\}\mathclose{}}
> \qquad
> \hat{\beta}_1 = {\operatorname{log}\mathopen{}\left\{\frac{D_1}{T_1}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\frac{D_0}{T_0}\right\}\mathclose{}}
> \tag{4.8}$$
>
> Finally, we show that this stationary point is the [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) of $\ell$. Let $x_{i0} = 1$ and $x_{i1} = x_i$, so that $\frac{\partial}{\partial \beta_j} \mu_i= \mu_ix_{ij}$ and $\frac{\partial}{\partial \beta_j} \ell= \sum_{i=1}^nx_{ij} \mathopen{}\left(y_i- \mu_i\right)\mathclose{}$ for $j \in \mathopen{}\left\{0, 1\right\}\mathclose{}$. Differentiating again gives:
>
> $$\begin{aligned}
> \frac{\partial^2 \ell}{\partial \beta_j \partial \beta_k}
> &= \frac{\partial}{\partial \beta_k} \sum_{i=1}^nx_{ij} \mathopen{}\left(y_i- \mu_i\right)\mathclose{}
> && \text{(differentiate the score)} \\
> &= -\sum_{i=1}^nx_{ij} \frac{\partial}{\partial \beta_k} \mu_i
> && \text{(} y_i\text{ and } x_{ij} \text{ do not depend on } \beta_k \text{)} \\
> &= -\sum_{i=1}^nx_{ij} x_{ik} \mu_i
> && \text{(derivative of the mean)}
> \end{aligned}
> \tag{4.9}$$
>
> Let $\mu_{\cdot k}$ denote the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) mean of group $k$, which is positive because every $\mu_i$ is positive:
>
> $$\mu_{\cdot k} = \sum_{i:\, x_i= k} \mu_i
> \tag{4.10}$$
>
> Because $x_i$ is 0 or 1, $x_i^2 = x_i$. The [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $\sum_{i=1}^nx_i^2 \mu_i$ and $\sum_{i=1}^nx_i\mu_i$ are both $\mu_{\cdot 1}$, and the sum $\sum_{i=1}^n\mu_i$ is $\mu_{\cdot 0} + \mu_{\cdot 1}$. The [Hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) of $\ell$ is:
>
> $$\begin{aligned}
> \underbrace{\ell''}_{2 \times 2}
> &= -\underbrace{\begin{bmatrix}
> \sum_{i=1}^n\mu_i& \sum_{i=1}^nx_i\mu_i\\
> \sum_{i=1}^nx_i\mu_i& \sum_{i=1}^nx_i^2 \mu_i
> \end{bmatrix}}_{2 \times 2}
> && \text{(second derivatives)} \\
> &= -\underbrace{\begin{bmatrix}
> \mu_{\cdot 0} + \mu_{\cdot 1} & \mu_{\cdot 1} \\
> \mu_{\cdot 1} & \mu_{\cdot 1}
> \end{bmatrix}}_{2 \times 2}
> && \text{(group totals)}
> \end{aligned}
> \tag{4.11}$$
>
> For any [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} = (v_0, v_1)$, the [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $-\ell''$ is:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} (-\ell'') \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> &= \mathopen{}\left(\mu_{\cdot 0} + \mu_{\cdot 1}\right)\mathclose{} v_0^2 + 2 \mu_{\cdot 1} v_0 v_1 + \mu_{\cdot 1} v_1^2
> && \text{(multiply out)} \\
> &= \mu_{\cdot 0} v_0^2 + \mu_{\cdot 1} v_0^2 + 2 \mu_{\cdot 1} v_0 v_1 + \mu_{\cdot 1} v_1^2
> && \text{(distribute } v_0^2 \text{)} \\
> &= \mu_{\cdot 0} v_0^2 + \mu_{\cdot 1} \mathopen{}\left(v_0^2 + 2 v_0 v_1 + v_1^2\right)\mathclose{}
> && \text{(factor out } \mu_{\cdot 1} \text{)} \\
> &= \mu_{\cdot 0} v_0^2 + \mu_{\cdot 1} \mathopen{}\left(v_0 + v_1\right)\mathclose{}^2
> && \text{(square of a sum)}
> \end{aligned}
> \tag{4.12}$$
>
> Both terms are at least zero, because $\mu_{\cdot 0}$ and $\mu_{\cdot 1}$ are positive. At least one term is positive when $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}$ is not the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector):
>
> - **If** $v_0 \ne 0$: the first term is positive.
> - **If** $v_0 = 0$ and $v_1 \ne 0$: the second term is $\mu_{\cdot 1} v_1^2$, which is positive.
>
> The quadratic form is positive in both cases, so $-\ell''$ [is positive definite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-definite) at every $(\beta_0, \beta_1)$. Then $\ell$ is [strictly concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-concave) by the [second-derivative test for concavity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian), which makes $-\ell$ a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function). [Every stationary point of a convex function minimizes it](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary), so $(\hat{\beta}_0, \hat{\beta}_1)$ minimizes $-\ell$ and [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) $\ell$.

> **NOTE:**
>
> **Corollary 4.1 (The estimated rate ratio of two groups is the ratio of their crude rates)** Under the conditions of [Theorem 4.1](#thm-pois-two-group-mle), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [rate ratio](#def-rate-ratio-patterns) $\hat{\text{ϙ}}_{{\lambda}}(1 : 0)$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the crude [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate):
>
> $$\hat{\text{ϙ}}_{{\lambda}}(1 : 0) = {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_1\right\}\mathclose{}} = \frac{D_1 / T_1}{D_0 / T_0}
> \tag{4.13}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \hat{\text{ϙ}}_{{\lambda}}(1 : 0)
> &= \frac{\hat{{\lambda}}(1)}{\hat{{\lambda}}(0)}
> && \text{(definition of rate ratio)} \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0 + \hat{\beta}_1\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0\right\}\mathclose{}}}
> && \text{(fitted rate function)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_1\right\}\mathclose{}}
> && \text{(quotient rule for exponentials)}
> \end{aligned}
> \tag{4.14}$$
>
> According to [Theorem 4.1](#thm-pois-two-group-mle), the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) $\hat{{\lambda}}(1)$ is $D_1 / T_1$, and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) $\hat{{\lambda}}(0)$ is $D_0 / T_0$.

> **NOTE:**
>
> **Example 4.1 (Estimating a rate ratio from two cohorts)**
>
> An unexposed cohort contributes $D_0 = 12$ events over $T_0 = 4000$ person-years, and an exposed cohort contributes $D_1 = 15$ events over $T_1 = 2500$ person-years. According to [Theorem 4.1](#thm-pois-two-group-mle) and [Corollary 4.1](#cor-pois-two-group-rr), the Poisson regression estimates are:
>
> $$\begin{aligned}
> \hat{{\lambda}}(0)
> &= \frac{D_0}{T_0}
> && \text{(crude rate, unexposed)} \\
> &= \frac{12}{4000}
> && \text{(substitute)} \\
> &= 0.003
> && \text{(divide)} \\
> \hat{{\lambda}}(1)
> &= \frac{D_1}{T_1}
> && \text{(crude rate, exposed)} \\
> &= \frac{15}{2500}
> && \text{(substitute)} \\
> &= 0.006
> && \text{(divide)} \\
> \hat{\text{ϙ}}_{{\lambda}}(1 : 0)
> &= \frac{0.006}{0.003}
> && \text{(ratio of crude rates)} \\
> &= 2
> && \text{(divide)}
> \end{aligned}
> \tag{4.15}$$
>
> so $\hat{\beta}_0 = {\operatorname{log}\mathopen{}\left\{0.003\right\}\mathclose{}} \approx -5.809$ and $\hat{\beta}_1 = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \approx 0.693$. Fitting the same model in R (with ${\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}}$ as an [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset)) gives the same estimates:
>
> Show R code
>
> ``` downlit
> two_cohorts <- data.frame(
>   exposed = c(0, 1),
>   events = c(12, 15),
>   person_years = c(4000, 2500)
> )
> fit_two_cohorts <- glm(
>   events ~ exposed + offset(log(person_years)),
>   family = poisson(),
>   data = two_cohorts
> )
> coef(fit_two_cohorts)
> #> (Intercept)     exposed 
> #>   -5.809143    0.693147
> exp(coef(fit_two_cohorts))
> #> (Intercept)     exposed 
> #>       0.003       2.000
> ```

## 4.2 Fitted totals

> **NOTE:**
>
> **Theorem 4.2 (Poisson regression reproduces observed totals)**
>
> Suppose we [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the [Poisson regression model](#def-poisson-reg) with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p$ to [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $(y_i, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i, t_i)$, $i= 1, \ldots, n$, and that the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ exists. Let $x_{i0} \stackrel{\text{def}}{=}1$ be the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) of the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and let $\hat{\mu}_i$ be the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of observation $i$, which is $t_i{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)\right\}\mathclose{}}$ evaluated at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Then the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) and the fitted values have equal [totals](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) after each is multiplied by any one covariate of the model. For every $j \in \mathopen{}\left\{0, 1, \ldots, p\right\}\mathclose{}$:
>
> $$\sum_{i=1}^nx_{ij} \, y_i= \sum_{i=1}^nx_{ij} \, \hat{\mu}_i
> \tag{4.16}$$

> **NOTE:**
>
> *Proof*. Let $\mu_i\stackrel{\text{def}}{=}t_i{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)\right\}\mathclose{}}$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. Each $Y_i$ has a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with mean $\mu_i$, so the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is
>
> $$\begin{aligned}
> \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{\frac{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}}{{{y_i}!}}\right\}\mathclose{}}
> \\ &\quad \text{(independence; Poisson PMF)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_i{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i- {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(log of a product and quotient)} \\
> &= \sum_{i=1}^n\mathopen{}\left(y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + \sum_{k=0}^{p} x_{ik} \beta_k\right)\mathclose{} - \mu_i- {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(substitute } {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{4.17}$$
>
> Each mean has derivative $\frac{\partial}{\partial \beta_j} \mu_i= \mu_ix_{ij}$ (chain rule for the exponential), so the partial derivative of $\ell$ with respect to $\beta_j$ is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_j} \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \sum_{i=1}^n\mathopen{}\left(y_ix_{ij} - \mu_ix_{ij}\right)\mathclose{}
> && \text{(differentiate term by term)} \\
> &= \sum_{i=1}^nx_{ij} \, y_i- \sum_{i=1}^nx_{ij} \, \mu_i
> && \text{(distribute the sum over the terms)}
> \end{aligned}
> \tag{4.18}$$
>
> The maximum likelihood estimate $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ maximizes $\ell$ over all of $\mathbb{R}^{p+1}$, so it solves the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) $\frac{\partial}{\partial \beta_j} \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) = 0$ for every $j$. At $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, each $\mu_i$ equals $\hat{\mu}_i$, so:
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^nx_{ij} \, y_i- \sum_{i=1}^nx_{ij} \, \hat{\mu}_i
> && \text{(score equation at } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)} \\
> \sum_{i=1}^nx_{ij} \, \hat{\mu}_i
> &= \sum_{i=1}^nx_{ij} \, y_i
> && \text{(add } \textstyle\sum_{i=1}^nx_{ij} \, \hat{\mu}_i\text{ to both sides)}
> \end{aligned}
> \tag{4.19}$$

> **NOTE:**
>
> **Corollary 4.2 (Poisson regression reproduces the observed totals of groups)** Under the conditions of [Theorem 4.2](#thm-pois-fitted-totals), let $d_i$ be the [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of a group of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Suppose there are [real numbers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) $a_0, a_1, \ldots, a_p$ for which every observation $i$ satisfies:
>
> $$d_i= \sum_{j=0}^{p} a_j x_{ij}
> \tag{4.20}$$
>
> Then the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) [counts](https://morrison-lab.github.io/sds/data.html#def-count) in the group add up to the group’s [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) event count:
>
> $$\sum_{i:\, d_i= 1} y_i
> = \sum_{i:\, d_i= 1} \hat{\mu}_i
> \tag{4.21}$$

> **NOTE:**
>
> *Proof*. First, we show that the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the group is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the totals in [Theorem 4.2](#thm-pois-fitted-totals):
>
> $$\begin{aligned}
> \sum_{i:\, d_i= 1} y_i
> &= \sum_{i=1}^nd_iy_i
> \\ &\quad \text{(} d_i\text{ is 1 in the group and 0 outside it)} \\
> &= \sum_{i=1}^n\mathopen{}\left(\sum_{j=0}^{p} a_j x_{ij}\right)\mathclose{} y_i
> \\ &\quad \text{(substitute the assumed form of } d_i\text{)} \\
> &= \sum_{i=1}^n\sum_{j=0}^{p} a_j x_{ij} y_i
> \\ &\quad \text{(distribute } y_i\text{ over the inner sum)} \\
> &= \sum_{j=0}^{p} \sum_{i=1}^na_j x_{ij} y_i
> \\ &\quad \text{(change the order of the two finite sums)} \\
> &= \sum_{j=0}^{p} a_j \sum_{i=1}^nx_{ij} y_i
> \\ &\quad \text{(factor } a_j \text{ out of the inner sum)}
> \end{aligned}
> \tag{4.22}$$
>
> Next, we put $\hat{\mu}_i$ in place of $y_i$ in [Equation 4.22](#eq-prf-fitted-group-observed):
>
> $$\sum_{i:\, d_i= 1} \hat{\mu}_i
> = \sum_{j=0}^{p} a_j \sum_{i=1}^nx_{ij} \hat{\mu}_i
> \tag{4.23}$$
>
> According to [Theorem 4.2](#thm-pois-fitted-totals), the inner [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [Equation 4.22](#eq-prf-fitted-group-observed) and [Equation 4.23](#eq-prf-fitted-group-fitted) are equal for every $j$. Therefore, the two totals of the group are equal.

> **NOTE:**
>
> *Remark 4.1* (The groups whose totals a Poisson regression model reproduces). [Corollary 4.2](#cor-pois-fitted-group-totals) applies to these groups of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> - **All observations:** the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) of the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) is 1 for each of them.
> - **A non-reference [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) of a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var):** the level’s [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is one of the model’s covariates.
> - **The [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) of a categorical covariate:** its indicator variable is 1 minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the other levels’ indicator variables.

> **NOTE:**
>
> **Example 4.2 (Fitted totals for automobile insurance claims)**
>
> The `Insurance` data distributed with the `MASS` R package [\[10\]](#ref-venables2002modern) count the automobile insurance claims (`Claims`) among the policyholders (`Holders`) in each combination of `District` (4 levels), car `Group`, and driver `Age` (4 levels). We fit a Poisson regression model for the claim rate per policyholder, with district and age as categorical covariates and ${\operatorname{log}\mathopen{}\left\{\text{Holders}\right\}\mathclose{}}$ as the offset:
>
> Show R code
>
> ``` downlit
> ins <- MASS::Insurance
> ins$Age <- factor(ins$Age, ordered = FALSE)
> ins_glm <- glm(
>   Claims ~ District + Age + offset(log(Holders)),
>   family = stats::poisson(),
>   data = ins
> )
> c(observed = sum(ins$Claims), fitted = sum(fitted(ins_glm)))
> #> observed   fitted 
> #>     3151     3151
> cbind(
>   observed = tapply(ins$Claims, ins$District, sum),
>   fitted = tapply(fitted(ins_glm), ins$District, sum)
> )
> #>   observed fitted
> #> 1     1381   1381
> #> 2      891    891
> #> 3      553    553
> #> 4      326    326
> cbind(
>   observed = tapply(ins$Claims, ins$Age, sum),
>   fitted = tapply(fitted(ins_glm), ins$Age, sum)
> )
> #>       observed fitted
> #> <25        229    229
> #> 25-29      404    404
> #> 30-35      453    453
> #> >35       2065   2065
> ```
>
> As [Corollary 4.2](#cor-pois-fitted-group-totals) guarantees, the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) claim counts add up to the 3151 [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) claims, and they also reproduce the observed [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in each district and in each age group. [Remark 4.1](#rem-pois-fitted-group-totals) explains why each of these groups qualifies. The fitted counts do not match the individual rows, though:
>
> Show R code
>
> ``` downlit
> ins_rows <- ins |>
>   dplyr::mutate(fitted = fitted(ins_glm)) |>
>   dplyr::select(District, Age, observed = Claims, fitted) |>
>   head(4)
> ins_rows
> ```
>
> The first four rows have 38, 35, 20, and 156 observed claims, but [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) counts of about 38.4, 44.0, 35.6, and 196.9. The model has no [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for each row, so [Corollary 4.2](#cor-pois-fitted-group-totals) says nothing about individual rows.

> **NOTE:**
>
> **Example 4.3 (Without an intercept, the totals need not match)**
>
> [Theorem 4.2](#thm-pois-fitted-totals) only matches totals for the covariates that are in the model. If we drop the intercept from the model in [Example 4.2](#exm-pois-fitted-totals) and use only a numeric age-group score $x_i\in \mathopen{}\left\{1, 2, 3, 4\right\}\mathclose{}$ as the covariate, the $j = 0$ equation no longer applies:
>
> Show R code
>
> ``` downlit
> ins$age_num <- as.integer(ins$Age)
> ins_glm0 <- glm(
>   Claims ~ 0 + age_num + offset(log(Holders)),
>   family = stats::poisson(),
>   data = ins
> )
> c(observed = sum(ins$Claims), fitted = sum(fitted(ins_glm0)))
> #> observed   fitted 
> #>  3151.00  3655.34
> c(
>   observed = sum(ins$age_num * ins$Claims),
>   fitted = sum(ins$age_num * fitted(ins_glm0))
> )
> #> observed   fitted 
> #>    10656    10656
> ```
>
> The [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [counts](https://morrison-lab.github.io/sds/data.html#def-count) add up to about 3655, not the 3151 [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) claims. The only score equation this model has is the one for the age score, so only the weighted [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $\sum_{i=1}^nx_iy_i= 10656$ is reproduced.

## 4.3 Confidence intervals for regression coefficients and rate ratios

A [Wald 95% confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for a single [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ is:

$$\beta_j \in \mathopen{}\left[\hat{\beta}_j \pm z_{1 - \frac{\alpha}{2}}\cdot {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}\right]\mathclose{}
\tag{4.24}$$

where $z_{1-\alpha/2} \approx 1.96$ for $\alpha = 0.05$.

Because the log-rate scale is related to the rate scale by exponentiation, we obtain a confidence interval for the [rate ratio](#def-rate-ratio-patterns) ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$ by exponentiating both endpoints:

$${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}} \in
  \mathopen{}\left[
    {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_j - z_{1 - \frac{\alpha}{2}}\cdot {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}\right\}\mathclose{}},\;
    {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_j + z_{1 - \frac{\alpha}{2}}\cdot {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}\right\}\mathclose{}}
  \right]\mathclose{}
\tag{4.25}$$

> **NOTE:**
>
> **Theorem 4.3 (The standard error of a two-group log rate ratio depends only on the event counts)** Under the conditions of [Theorem 4.1](#thm-pois-two-group-mle), let ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{\beta}_1$ from the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of the [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [reciprocals](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the two [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) [counts](https://morrison-lab.github.io/sds/data.html#def-count):
>
> $${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}} = \sqrt{\frac{1}{D_0} + \frac{1}{D_1}}
> \tag{4.26}$$

> **NOTE:**
>
> *Proof*. First, we find the [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf), which is the [Hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) in [Equation 4.11](#eq-pois-two-group-hessian) with the opposite sign. At $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, it is:
>
> $$\underbrace{{I\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}}_{2 \times 2}
> = \underbrace{\begin{bmatrix}
> \hat{\mu}_{\cdot 0} + \hat{\mu}_{\cdot 1} & \hat{\mu}_{\cdot 1} \\
> \hat{\mu}_{\cdot 1} & \hat{\mu}_{\cdot 1}
> \end{bmatrix}}_{2 \times 2}
> \tag{4.27}$$
>
> Here $\hat{\mu}_{\cdot k}$ is the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [count](https://morrison-lab.github.io/sds/data.html#def-count) of group $k$. It equals the group’s [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) count $D_k$, because the fitted [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) is the crude rate $D_k / T_k$ according to [Theorem 4.1](#thm-pois-two-group-mle):
>
> $$\begin{aligned}
> \hat{\mu}_{\cdot k}
> &= \sum_{i:\, x_i= k} t_i\hat{{\lambda}}(k)
> && \text{(add the fitted counts)} \\
> &= \hat{{\lambda}}(k) \sum_{i:\, x_i= k} t_i
> && \text{(factor out the common rate)} \\
> &= \hat{{\lambda}}(k) \cdot T_k
> && \text{(definition of } T_k \text{)} \\
> &= \frac{D_k}{T_k} \cdot T_k
> && \text{(fitted rate equals crude rate)} \\
> &= D_k
> && \text{(simplify the fraction)}
> \end{aligned}
> \tag{4.28}$$
>
> The [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) in terms of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) counts is:
>
> $$\underbrace{{I\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}}_{2 \times 2}
> = \underbrace{\begin{bmatrix}
> D_0 + D_1 & D_1 \\
> D_1 & D_1
> \end{bmatrix}}_{2 \times 2}
> \tag{4.29}$$
>
> Next, we show that its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is:
>
> $$\underbrace{{\mathopen{}\left({I\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}^{-1}}_{2 \times 2}
> = \frac{1}{D_0 D_1}
> \underbrace{\begin{bmatrix}
> D_1 & -D_1 \\
> -D_1 & D_0 + D_1
> \end{bmatrix}}_{2 \times 2}
> \tag{4.30}$$
>
> The [product](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-matrix-mult) of the two [matrices](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) is the [identity matrix](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-identity-matrix):
>
> $$\begin{aligned}
> &\begin{bmatrix}
> D_0 + D_1 & D_1 \\
> D_1 & D_1
> \end{bmatrix}
> \cdot \frac{1}{D_0 D_1}
> \begin{bmatrix}
> D_1 & -D_1 \\
> -D_1 & D_0 + D_1
> \end{bmatrix}
> \\ &= \frac{1}{D_0 D_1}
> \begin{bmatrix}
> (D_0 + D_1) D_1 - D_1^2 & -(D_0 + D_1) D_1 + D_1 (D_0 + D_1) \\
> D_1^2 - D_1^2 & -D_1^2 + D_1 (D_0 + D_1)
> \end{bmatrix}
> \\ &\quad \text{(multiply the matrices)}
> \\ &= \frac{1}{D_0 D_1}
> \begin{bmatrix}
> D_0 D_1 + D_1^2 - D_1^2 & -(D_0 + D_1) D_1 + D_1 (D_0 + D_1) \\
> D_1^2 - D_1^2 & -D_1^2 + D_1 D_0 + D_1^2
> \end{bmatrix}
> \\ &\quad \text{(distribute on the diagonal)}
> \\ &= \frac{1}{D_0 D_1}
> \begin{bmatrix}
> D_0 D_1 & 0 \\
> 0 & D_0 D_1
> \end{bmatrix}
> \\ &\quad \text{(subtract equal terms)}
> \\ &= \begin{bmatrix}
> 1 & 0 \\
> 0 & 1
> \end{bmatrix}
> \\ &\quad \text{(divide each entry by } D_0 D_1 > 0 \text{)}
> \end{aligned}
> \tag{4.31}$$
>
> Finally, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\beta}_1$ is the lower-right entry of the inverse:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}^2
> &= \frac{D_0 + D_1}{D_0 D_1}
> \\ &\quad \text{(lower-right entry)} \\
> &= \frac{D_0}{D_0 D_1} + \frac{D_1}{D_0 D_1}
> \\ &\quad \text{(split the fraction)} \\
> &= \frac{1}{D_1} + \frac{1}{D_0}
> \\ &\quad \text{(simplify each fraction)} \\
> &= \frac{1}{D_0} + \frac{1}{D_1}
> \\ &\quad \text{(swap the two terms)}
> \end{aligned}
> \tag{4.32}$$
>
> The [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of this variance is [Equation 4.26](#eq-pois-two-group-se).

> **NOTE:**
>
> **Example 4.4 (Confidence interval for a two-cohort rate ratio)**
>
> In [Example 4.1](#exm-pois-two-group-mle), the cohorts have $D_0 = 12$ and $D_1 = 15$ [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and $\hat{\beta}_1 = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \approx 0.693$. According to [Theorem 4.3](#thm-pois-two-group-se), the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{\beta}_1$ is:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}
> &= \sqrt{\frac{1}{12} + \frac{1}{15}}
> && \text{(two-group standard error formula)} \\
> &= \sqrt{0.0833 + 0.0667}
> && \text{(evaluate each fraction)} \\
> &= \sqrt{0.15}
> && \text{(add)} \\
> &\approx 0.387
> && \text{(square root)}
> \end{aligned}
> \tag{4.33}$$
>
> The 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for $\beta_1$ is:
>
> $$\begin{aligned}
> \hat{\beta}_1 \pm 1.96 \cdot {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}
> &= 0.693 \pm 1.96 \cdot 0.387
> && \text{(substitute)} \\
> &= 0.693 \pm 0.759
> && \text{(multiply)} \\
> &= \mathopen{}\left[-0.066, 1.452\right]\mathclose{}
> && \text{(add and subtract)}
> \end{aligned}
> \tag{4.34}$$
>
> [Exponentiating](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) both [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) gives a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [rate ratio](../chapters/study-designs.llms.md#def-rate-ratio):
>
> $$\mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-0.066\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{1.452\right\}\mathclose{}}\right]\mathclose{} \approx \mathopen{}\left[0.94, 4.27\right]\mathclose{}
> \tag{4.35}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) in the exposed cohort is twice the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) in the unexposed cohort. The two cohorts have only 27 events, and the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) includes 1.
>
> R’s [`confint.default()`](https://rdrr.io/r/stats/confint.html) computes [Wald intervals](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) from the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf), and gives the same interval:
>
> Show R code
>
> ``` downlit
> exp(confint.default(fit_two_cohorts, parm = "exposed"))
> #>            2.5 %  97.5 %
> #> exposed 0.936184 4.27267
> ```

### 4.3.1 Hypothesis tests for regression coefficients

To [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) $H_0: \beta_j = \beta_{j,0}$ against a one- or [two-sided alternative](https://morrison-lab.github.io/sds/inference.html#def-two-sided-alternative), compute the [Wald](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) $z$-statistic:

$$z = \frac{\hat{\beta}_j - \beta_{j,0}}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}}
\tag{4.36}$$

and compare $z$ (one-sided) or $|z|$ (two-sided) to the tails of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). The most common [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is $H_0: \beta_j = 0$, i.e., that covariate $j$ has no association with the outcome rate.

> **NOTE:**
>
> **Example 4.5 (Wald test for a two-cohort rate ratio)**
>
> Let us use a [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) of the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the two cohorts of [Example 4.1](#exm-pois-two-group-mle) have equal [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), which says that $\beta_1 = 0$. [Example 4.4](#exm-pois-two-group-ci) gives $\hat{\beta}_1 \approx 0.693$ and ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}} \approx 0.387$, so the [Wald statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) is:
>
> $$\begin{aligned}
> z
> &= \frac{\hat{\beta}_1 - 0}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}}
> && \text{(Wald } z \text{-statistic with } \beta_{1,0} = 0 \text{)} \\
> &= \frac{0.693}{0.387}
> && \text{(substitute)} \\
> &\approx 1.79
> && \text{(divide)}
> \end{aligned}
> \tag{4.37}$$
>
> Let $Z$ have a [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). The two-sided [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is:
>
> $$2 \cdot {\Pr\mathopen{}\left(Z > 1.79\right)\mathclose{}} \approx 0.073
> \tag{4.38}$$
>
> At the 5% [level](https://morrison-lab.github.io/sds/inference.html#def-significance-level), these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) do not reject equal [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate). The 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [rate ratio](../chapters/study-designs.llms.md#def-rate-ratio) in [Example 4.4](#exm-pois-two-group-ci) agrees, because it includes 1.
>
> R reports the same [statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and p-value:
>
> Show R code
>
> ``` downlit
> fit_two_cohorts |>
>   broom::tidy() |>
>   dplyr::filter(term == "exposed")
> ```

### 4.3.2 Comparing nested models

To compare a smaller model $M_0$ (with $p_0$ parameters) to a larger model $M_1$ (with $p_1 > p_0$ parameters), use the [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic):

$$G^2 = 2\mathopen{}\left[\hat{\ell}_1 - \hat{\ell}_0\right]\mathclose{}
\tag{4.39}$$

where $\hat{\ell}_1$ and $\hat{\ell}_0$ are the maximized [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of $M_1$ and $M_0$ respectively.

Under $H_0$ that the additional $p_1 - p_0$ parameters are all zero, $G^2 \ \dot{\sim} \ \chi^2_{p_1 - p_0}$.

Dobson and Barnett [\[1, p. 201\]](#ref-dobson4e) use this [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) to [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) all the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) of a [Poisson model](#def-poisson-reg) at once. There, $M_0$ has only the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> **Example 4.6 (Likelihood ratio test for car group in the insurance data)**
>
> The model in [Example 4.2](#exm-pois-fitted-totals) has [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for district and driver age, but none for car group. To [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) whether the claim [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) is the same in all four car groups at the same district and driver age, we add car group to that model:
>
> Show R code
>
> ``` downlit
> ins_glm_group <- update(ins_glm, . ~ . + Group)
> ins_lrt <- anova(ins_glm, ins_glm_group, test = "LRT")
> ins_lrt
> ```
>
> Here $M_0$ is the model without car group, and $M_1$ is the model with it. $M_0$ is [nested](../chapters/multiple-logistic-regression.llms.md#def-nested-regression) in $M_1$: it is $M_1$ with the 3 coefficients for car group set to zero. The `Deviance` [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) holds the [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic), $G^2 \approx 88.7$. If all 3 coefficients were zero, then in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) $G^2$ would have approximately a [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) with 3 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist). The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is below 0.001, so the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) give strong [evidence](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) that the claim rate is not the same in all the car groups at the same district and driver age.

## 4.4 Comparing rate ratios between subgroups

> **NOTE:**
>
> **Example 4.7 (Fracture rates in the Fracture Intervention Trial)** Postmenopausal women in the Fracture Intervention Trial were assigned to alendronate, a drug that increases bone density, or to a placebo. We [count](https://morrison-lab.github.io/sds/data.html#def-count) the fractures outside the spine in the women whose fall [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is recorded. The high-risk women were those who did poorly on a timed walking task [\[2, Sec. 8.3.3\]](#ref-vittinghoff2e).
>
> Show R code
>
> ``` downlit
> fracture_data <-
>   here::here("inst/extdata/FITglm.dta") |>
>   haven::read_dta() |>
>   dplyr::filter(!is.na(riskcat4)) |>
>   dplyr::mutate(
>     high_risk = as.numeric(riskcat4),
>     fall_risk = factor(high_risk, labels = c("Low", "High")),
>     treatment = factor(trt01, labels = c("Placebo", "Alendronate")),
>     log_years = log(trialyrs)
>   )
> fracture_rates <- fracture_data |>
>   dplyr::summarize(
>     .by = c(fall_risk, treatment),
>     n = dplyr::n(),
>     fractures = sum(numnosp),
>     person_years = sum(trialyrs)
>   ) |>
>   dplyr::arrange(fall_risk, treatment) |>
>   dplyr::mutate(rate = fractures / person_years)
> fracture_rates
> ```
>
> The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold 6,369 such women. [Figure 4.1](#fig-fracture-rates) shows fewer fractures per 100 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) with the drug for the low-risk women and nearly equal [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) for the high-risk women.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > z_crit <- qnorm(0.975)
> > dodge <- position_dodge(width = 0.3)
> > fracture_rates |>
> >   dplyr::mutate(
> >     margin = z_crit / sqrt(fractures),
> >     per_hundred = 100 * rate,
> >     low = per_hundred * exp(-margin),
> >     high = per_hundred * exp(margin)
> >   ) |>
> >   labelled::set_variable_labels(
> >     fall_risk = "Risk of falling",
> >     per_hundred = "Fractures per 100 person-years",
> >     treatment = "Treatment"
> >   ) |>
> >   ggplot() +
> >   aes(
> >     x = fall_risk,
> >     y = per_hundred,
> >     ymin = low,
> >     ymax = high,
> >     color = treatment,
> >     shape = treatment
> >   ) +
> >   geom_pointrange(position = dodge) +
> >   expand_limits(y = 0) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Estimated fractures per 100 person-years in four groups of women, with 95% confidence intervals. At low fall risk, the rate is 4.2 with placebo and 3.4 with alendronate, and the two short intervals barely miss each other. At high fall risk, the rates are 5.1 and 5.2, and both intervals are more than twice as wide.](count-regression_files/figure-html/unnamed-chunk-16-1.png)](count-regression_files/figure-html/unnamed-chunk-16-1.png "Figure 4.1: Estimated fracture rates outside the spine in the Fracture Intervention Trial, with 95% confidence intervals, by risk of falling and treatment")
> >
> > Figure 4.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) fracture [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) outside the spine in the Fracture Intervention Trial, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), by [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of falling and [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure)
>
> Within each fall-risk group, we compare the two [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure) with the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) from [Theorem 4.3](#thm-pois-two-group-se):
>
> Show R code
>
> ``` downlit
> fracture_ratios <- fracture_rates |>
>   dplyr::summarize(
>     .by = fall_risk,
>     log_ratio = log(rate[2] / rate[1]),
>     se = sqrt(sum(1 / fractures))
>   ) |>
>   dplyr::mutate(
>     ratio = exp(log_ratio),
>     low = exp(log_ratio - z_crit * se),
>     high = exp(log_ratio + z_crit * se),
>     p_value = 2 * pnorm(-abs(log_ratio / se))
>   )
> fracture_ratios
> ```
>
> At low fall risk, the [rate ratio](#def-rate-ratio-patterns) for alendronate against placebo is 0.82, with 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) 0.71 to 0.94. At high fall risk, it is 1.02, with confidence interval 0.78 to 1.34. So the first rate ratio is [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) at the 5% [level](https://morrison-lab.github.io/sds/inference.html#def-significance-level), and the second is not.

> **NOTE:**
>
> **Theorem 4.4 (The interaction coefficient is the log of a ratio of rate ratios)** Let $w = 1$ for [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and $w = 0$ for placebo, and let $g \in \mathopen{}\left\{0, 1\right\}\mathclose{}$ number two subgroups. Suppose that the [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}(w, g)$ follows a [Poisson regression](#def-poisson-reg) with an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term):
>
> $${\operatorname{log}\mathopen{}\left\{{\lambda}(w, g)\right\}\mathclose{}} = \beta_0 + \beta_W w + \beta_G g + \beta_I w g
> \tag{4.40}$$
>
> Then the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_I$ is the [rate ratio](#def-rate-ratio-patterns) for treatment in subgroup 1 divided by the rate ratio for treatment in subgroup 0:
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_I\right\}\mathclose{}} = \frac{\text{ϙ}_{{\lambda}}(1, 1 : 0, 1)}{\text{ϙ}_{{\lambda}}(1, 0 : 0, 0)}
> \tag{4.41}$$

> **NOTE:**
>
> *Proof*. In subgroup $g$, the [rate ratio](#def-rate-ratio-patterns) for [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is:
>
> $$\begin{aligned}
> \text{ϙ}_{{\lambda}}(1, g : 0, g)
> &= \frac{{\lambda}(1, g)}{{\lambda}(0, g)}
> \\ &\quad \text{(definition of the rate ratio)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\lambda}(1, g)\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{\lambda}(0, g)\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(quotient rule for exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\mathopen{}\left(\beta_0 + \beta_W + \beta_G g + \beta_I g\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_G g\right)\mathclose{}\right\}\mathclose{}}
> \\ &\quad \text{(substitute } w = 1 \text{ and } w = 0 \text{)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\beta_W + \beta_I g\right\}\mathclose{}}
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{4.42}$$
>
> Divide the rate ratio for $g = 1$ by the one for $g = 0$:
>
> $$\begin{aligned}
> \frac{\text{ϙ}_{{\lambda}}(1, 1 : 0, 1)}{\text{ϙ}_{{\lambda}}(1, 0 : 0, 0)}
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\beta_W + \beta_I\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta_W\right\}\mathclose{}}}
> \\ &\quad \text{(set } g = 1 \text{ and } g = 0 \text{ in the last equation)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\beta_I\right\}\mathclose{}}
> \\ &\quad \text{(quotient rule for exponentials)}
> \end{aligned}
> \tag{4.43}$$

> **NOTE:**
>
> **Example 4.8 (Testing whether the drug’s effect depends on fall risk)**
>
> We [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the model in [Equation 4.40](#eq-subgroup-interaction) to the women in [Example 4.7](#exm-fracture-rates):
>
> Show R code
>
> ``` downlit
> fracture_interaction <- glm(
>   numnosp ~ trt01 * high_risk + offset(log_years),
>   family = stats::poisson,
>   data = fracture_data
> )
> fracture_terms <- fracture_interaction |>
>   broom::tidy() |>
>   dplyr::mutate(
>     ratio = exp(estimate),
>     low = exp(estimate - z_crit * std.error),
>     high = exp(estimate + z_crit * std.error)
>   ) |>
>   dplyr::select(term, ratio, low, high, p.value)
> fracture_terms
> ```
>
> The last [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) describes the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient). Its [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is 1.25, [the quotient of the two rate ratios](#thm-ratio-of-rate-ratios) in [Example 4.7](#exm-fracture-rates). The 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) runs from 0.92 to 1.70, and the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is 0.14. So the trial gives little [evidence](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) that the drug’s effect depends on the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of falling. The same comparison with [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) that do not assume that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [count](https://morrison-lab.github.io/sds/data.html#def-count) equals its mean leads to the same reading [\[2, Table 8.7\]](#ref-vittinghoff2e).

> **NOTE:**
>
> *Remark 4.2* (Significant in one subgroup and not in another is not an interaction). In [Example 4.7](#exm-fracture-rates), the drug has a [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) effect in one subgroup and not in the other. In [Example 4.8](#exm-fracture-interaction), the two effects do not [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) [significantly](https://morrison-lab.github.io/sds/inference.html#def-significance-level). Both findings hold at once, because each subgroup’s [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) compares that subgroup’s effect with zero and neither compares the two effects with each other. The smaller subgroup also has the wider [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), so it can miss an effect of the same size. To ask whether an effect differs between subgroups, [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) [\[2, Sec. 8.3.3\]](#ref-vittinghoff2e), [\[11\]](#ref-gelman2006significant).

> **NOTE:**
>
> **Example 4.9 (Fractures prevented per 100 women)**
>
> We multiply each [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) from [Example 4.7](#exm-fracture-rates) by 100 women and by their average years of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up). [The variance of a Poisson count equals its mean](https://morrison-lab.github.io/pds/distributions.html#thm-poisson-properties), so we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of each rate by its [count](https://morrison-lab.github.io/sds/data.html#def-count) divided by the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of its [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The two rates come from different women, so [the variances add](https://morrison-lab.github.io/pds/covariance-matrix.html#cor-var-sum-indpt):
>
> Show R code
>
> ``` downlit
> years_followed <- mean(fracture_data$trialyrs)
> fracture_differences <- fracture_rates |>
>   dplyr::summarize(
>     .by = fall_risk,
>     difference = rate[2] - rate[1],
>     se = sqrt(sum(fractures / person_years^2))
>   ) |>
>   dplyr::mutate(
>     per_hundred = 100 * years_followed * difference,
>     margin = 100 * years_followed * z_crit * se,
>     low = per_hundred - margin,
>     high = per_hundred + margin
>   ) |>
>   dplyr::select(fall_risk, per_hundred, low, high)
> fracture_differences
> ```
>
> The women were followed for 3.8 years on average. At low fall [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), the drug prevented about 2.9 fractures per 100 women. At high fall risk, the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 0.4 more fractures per 100 women, but the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) runs from 4.8 fewer to 5.7 more. The confidence interval for the high-risk women contains the low-risk estimate of 2.9 fewer fractures, so the high-risk women may have gained as much from the drug.

## 4.5 Prediction

Let $\hat{y}\stackrel{\text{def}}{=}{\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}$ be the [predicted](../chapters/Linear-models-overview.llms.md#def-predicted-value) [count](https://morrison-lab.github.io/sds/data.html#def-count) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $t$. Then:

$$\begin{aligned}
\hat{y}
&= \hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \\
&\quad \text{(estimated mean count function)} \\
&= \hat{\lambda}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot t \\
&\quad \text{(substituting the estimated rate relation)} \\
&= {\operatorname{exp}\mathopen{}\left\{\hat{\eta}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} \cdot t \\
&\quad \text{(substituting the inverse link function)} \\
&= {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0 + \hat{\beta}_1 x_1 + \dots + \hat{\beta}_p x_p\right\}\mathclose{}} \cdot t \\
&\quad \text{(substituting estimated linear predictor } \hat{\eta}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\text{)}
\end{aligned}
\tag{4.44}$$

> **NOTE:**
>
> **Example 4.10 (Predicted count for a new exposed cohort)**
>
> Using the two-cohort fit from [Example 4.1](#exm-pois-two-group-mle), the predicted number of events for a new exposed cohort ($x= 1$) followed for $t = 1000$ person-years is:
>
> $$\begin{aligned}
> \hat{y}
> &= {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_0 + \hat{\beta}_1\right\}\mathclose{}} \cdot t
> && \text{(fitted mean function)} \\
> &= \hat{\lambda}(1) \cdot 1000
> && \text{(fitted rate for } x= 1 \text{)} \\
> &= 0.006 \cdot 1000
> && \text{(substitute the fitted rate)} \\
> &= 6
> && \text{(multiply)}
> \end{aligned}
> \tag{4.45}$$
>
> Show R code
>
> ``` downlit
> new_cohort <- data.frame(exposed = 1, person_years = 1000)
> predict(
>   fit_two_cohorts,
>   newdata = new_cohort,
>   type = "response"
> )
> #> 1 
> #> 6
> ```

# 5 Example: smoking and coronary deaths

> **NOTE:**
>
> **Example 5.1 (Coronary deaths in the British doctors study)** In 1951, a study of British doctors asked each man about his smoking, and then recorded deaths from coronary heart disease for ten years [\[1, p. 201\]](#ref-dobson4e). The `doctors` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `dobson` package has one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each of ten groups. Each group is one ten-year age band of smokers or of non-smokers. Each row gives the number of deaths and the [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up):
>
> Show R code
>
> ``` downlit
> library(dplyr)
> age_labels <- c("35-44", "45-54", "55-64", "65-74", "75-84")
> doctors <- dobson::doctors |>
>   as.data.frame() |>
>   rename(personyears = starts_with("person")) |>
>   mutate(
>     age_group = factor(age, labels = age_labels),
>     age = as.integer(age_group),
>     rate = deaths / personyears * 100000
>   )
> ```
>
> [Table 5.1](#tbl-doctors-rates) gives each group’s [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate). In [Figure 5.1](#fig-doctors-rates), smokers have the higher event rate in the first four age groups, but not in the last.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > doctors |>
> >   select(age_group, smoking, deaths, personyears, rate) |>
> >   arrange(age_group, smoking) |>
> >   knitr::kable(
> >     digits = 0,
> >     format.args = list(big.mark = ","),
> >     col.names = c("Age", "Smoking", "Deaths", "Person-years", "Rate")
> >   )
> > ```
> >
> > | Age   | Smoking    | Deaths | Person-years |  Rate |
> > |:------|:-----------|-------:|-------------:|------:|
> > | 35-44 | non-smoker |      2 |       18,790 |    11 |
> > | 35-44 | smoker     |     32 |       52,407 |    61 |
> > | 45-54 | non-smoker |     12 |       10,673 |   112 |
> > | 45-54 | smoker     |    104 |       43,248 |   240 |
> > | 55-64 | non-smoker |     28 |        5,710 |   490 |
> > | 55-64 | smoker     |    206 |       28,612 |   720 |
> > | 65-74 | non-smoker |     28 |        2,585 | 1,083 |
> > | 65-74 | smoker     |    186 |       12,663 | 1,469 |
> > | 75-84 | non-smoker |     31 |        1,462 | 2,120 |
> > | 75-84 | smoker     |    102 |        5,317 | 1,918 |
> >
> > Table 5.1: Coronary deaths, [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), and deaths per 100,000 person-years, by age and smoking
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > ggplot(doctors) +
> >   aes(x = age_group, y = rate, color = smoking, shape = smoking) +
> >   geom_line(aes(group = smoking)) +
> >   geom_point(size = 2.5) +
> >   scale_y_log10() +
> >   labs(
> >     x = "Age (years)", y = "Deaths per 100,000 person-years",
> >     color = NULL, shape = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Death rate per 100,000 person-years against five age groups, on a logarithmic scale, with one line for smokers and one for non-smokers. Both lines rise steeply. The smokers' line starts far above, at about 61 against 11 at ages 35 to 44. The gap closes with age, and at ages 75 to 84 the smokers' rate, about 1,900, is slightly below the non-smokers' rate, about 2,100.](count-regression_files/figure-html/unnamed-chunk-26-1.png)](count-regression_files/figure-html/unnamed-chunk-26-1.png "Figure 5.1: Coronary death rates by age and smoking. The vertical axis is logarithmic, so equal vertical gaps are equal rate ratios.")
> >
> > Figure 5.1: Coronary death [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) by age and smoking. The vertical axis is [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), so equal vertical gaps are equal [rate ratios](#def-rate-ratio-patterns).

## 5.1 Offset for person-years

> **NOTE:**
>
> **Example 5.2 (The rate ratio for smoking, adjusted for age)** The groups in [Table 5.1](#tbl-doctors-rates) have very different amounts of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), so we model the [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), and give the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) as the [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) ([Equation 1.9](#eq-pois-offset)):
>
> Show R code
>
> ``` downlit
> doctors_crude <- glm(
>   deaths ~ smoking + offset(log(personyears)),
>   family = stats::poisson,
>   data = doctors
> )
> doctors_adjusted <- glm(
>   deaths ~ smoking + age_group + offset(log(personyears)),
>   family = stats::poisson,
>   data = doctors
> )
> stopifnot(doctors_crude$converged, doctors_adjusted$converged)
> ```
>
> Show R code
>
> ``` downlit
> rr_smoking <- function(fit) {
>   est <- coef(fit)[["smokingsmoker"]]
>   ci <- suppressMessages(confint(fit, parm = "smokingsmoker"))
>   exp(c(rr = est, low = ci[[1]], high = ci[[2]]))
> }
> rr_crude <- rr_smoking(doctors_crude)
> rr_adjusted <- rr_smoking(doctors_adjusted)
> by_smoking <- doctors |>
>   summarize(
>     .by = smoking,
>     deaths = sum(deaths),
>     share_old = sum(personyears[age >= 4]) / sum(personyears)
>   )
> smokers <- by_smoking[by_smoking$smoking == "smoker", ]
> nonsmokers <- by_smoking[by_smoking$smoking == "non-smoker", ]
> ```
>
> [Table 5.2](#tbl-doctors-adjusted) gives the age-adjusted model. Its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [rate ratio](#def-rate-ratio-patterns) for smoking is 1.43 (95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) 1.16 to 1.77). This model assumes that the rate ratio is the same at every age, and [Example 5.4](#exm-doctors-rr-by-age) checks that assumption.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > parameters::parameters(
> >   doctors_adjusted,
> >   exponentiate = TRUE, drop = "(Intercept)"
> > ) |>
> >   parameters::print_md()
> > ```
> >
> > | Parameter         |  IRR  |  SE  |     95% CI     |   z   |    p    |
> > |:------------------|:-----:|:----:|:--------------:|:-----:|:-------:|
> > | smoking (smoker)  | 1.43  | 0.15 |  (1.16, 1.77)  | 3.30  | \< .001 |
> > | age group (45-54) | 4.41  | 0.86 |  (3.05, 6.56)  | 7.61  | \< .001 |
> > | age group (55-64) | 13.84 | 2.54 | (9.80, 20.18)  | 14.30 | \< .001 |
> > | age group (65-74) | 28.52 | 5.27 | (20.15, 41.67) | 18.13 | \< .001 |
> > | age group (75-84) | 40.45 | 7.78 | (28.11, 59.87) | 19.25 | \< .001 |
> >
> > Table 5.2: [Poisson regression model](#def-poisson-reg) of coronary deaths on smoking and age. The IRR [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) gives the [rate ratios](#def-rate-ratio-patterns).
>
> Two simpler comparisons give larger numbers ([Figure 5.2](#fig-doctors-three-ratios)):
>
> - Without the age groups, the rate ratio is 1.72. Age [confounds](../chapters/causal-inference.llms.md#def-confounding-obs) this comparison: the smokers spent more of their follow-up at ages 65 and over, 12.6% against 10.3%.
> - Without the offset too, the model compares numbers of deaths, 630 against 101. That [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is 6.2, mostly because smokers have more person-years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > three_ratios <- data.frame(
> >   comparison = c("Deaths", "Rates", "Rates, age-adjusted"),
> >   ratio = c(
> >     smokers$deaths / nonsmokers$deaths, rr_crude[["rr"]], rr_adjusted[["rr"]]
> >   )
> > )
> > ggplot(three_ratios) +
> >   aes(x = ratio, y = factor(comparison, levels = rev(comparison))) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_point(size = 3) +
> >   scale_x_log10() +
> >   labs(x = "Ratio, smokers against non-smokers", y = NULL)
> > ```
> >
> > [![Three points on a logarithmic scale. The ratio of the numbers of deaths is about 6.2. The rate ratio is about 1.7, and the age-adjusted rate ratio is about 1.4.](count-regression_files/figure-html/unnamed-chunk-30-1.png)](count-regression_files/figure-html/unnamed-chunk-30-1.png "Figure 5.2: Three comparisons of coronary deaths between smokers and non-smokers")
> >
> > Figure 5.2: Three comparisons of coronary deaths between smokers and non-smokers

> **NOTE:**
>
> **Theorem 5.1 (Changing the unit of exposure is a change to the intercept term only)** Suppose that we [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the [Poisson regression model](#def-poisson-reg) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) to [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $(y_i, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i, t_i)$, $i= 1, \ldots, n$, with every [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $t_i$ positive, and with the [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) ${\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}}$. Let $\hat{\beta}_0, \ldots, \hat{\beta}_p$ be [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0, \ldots, \beta_p$.
>
> Now suppose that we record each exposure in a unit that is $c$ times as large, for a positive number $c$, so that $t_i$ becomes $t_i/ c$. Maximum likelihood estimates $\hat{\gamma}_0, \ldots, \hat{\gamma}_p$ for the new exposures are:
>
> $$\hat{\gamma}_0 = \hat{\beta}_0 + {\operatorname{log}\mathopen{}\left\{c\right\}\mathclose{}}
> \quad \text{and} \quad
> \hat{\gamma}_j = \hat{\beta}_j \text{ for } j = 1, \ldots, p
> \tag{5.1}$$

> **NOTE:**
>
> *Proof*. First, we compare the two models. Give the old model any [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0, \ldots, \beta_p$, and give the new model the coefficients $\gamma_0 = \beta_0 + {\operatorname{log}\mathopen{}\left\{c\right\}\mathclose{}}$ and $\gamma_j = \beta_j$ for $j = 1, \ldots, p$. Then the two models have the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> $$\begin{aligned}
> &\frac{t_i}{c} \cdot{\operatorname{exp}\mathopen{}\left\{\gamma_0 + \sum_{j=1}^{p} \gamma_j x_{ij}\right\}\mathclose{}}
> \\ &= \frac{t_i}{c} \cdot{\operatorname{exp}\mathopen{}\left\{\beta_0 + {\operatorname{log}\mathopen{}\left\{c\right\}\mathclose{}} + \sum_{j=1}^{p} \beta_j x_{ij}\right\}\mathclose{}}
> \\ &\quad \text{(substitute the new coefficients)}
> \\ &= \frac{t_i}{c} \cdot{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{c\right\}\mathclose{}}\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{\beta_0 + \sum_{j=1}^{p} \beta_j x_{ij}\right\}\mathclose{}}
> \\ &\quad \text{(exponential of a sum)}
> \\ &= \frac{t_i}{c} \cdot c \cdot{\operatorname{exp}\mathopen{}\left\{\beta_0 + \sum_{j=1}^{p} \beta_j x_{ij}\right\}\mathclose{}}
> \\ &\quad \text{(the exponential undoes the logarithm)}
> \\ &= t_i\cdot{\operatorname{exp}\mathopen{}\left\{\beta_0 + \sum_{j=1}^{p} \beta_j x_{ij}\right\}\mathclose{}}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{5.2}$$
>
> Next, we compare the [likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik). A [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) is determined by its mean, so the two models have the same likelihood. Every set of new coefficients $\gamma_0, \ldots, \gamma_p$ comes from exactly one set of old ones, with $\beta_0 = \gamma_0 - {\operatorname{log}\mathopen{}\left\{c\right\}\mathclose{}}$.
>
> Finally, we compare the [maxima](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum). The old coefficients $\hat{\beta}_0, \ldots, \hat{\beta}_p$ give the old model its largest likelihood, so the matching new coefficients give the new model its largest likelihood. Those matching coefficients are the $\hat{\gamma}_0, \ldots, \hat{\gamma}_p$ in [Equation 5.1](#eq-pois-exposure-unit).

> **NOTE:**
>
> **Example 5.3 (Coronary deaths per 100,000 person-years)**
>
> In [Example 5.2](#exm-doctors-offset), the unit of [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is one [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). We fit the age-adjusted model again, with 100,000 person-years as the unit:
>
> Show R code
>
> ``` downlit
> doctors_100k <- doctors |>
>   dplyr::mutate(log_exposure = log(personyears / 100000))
> doctors_per_100k <- glm(
>   deaths ~ smoking + age_group + offset(log_exposure),
>   family = stats::poisson,
>   data = doctors_100k
> )
> stopifnot(doctors_per_100k$converged)
> coef(doctors_per_100k)
> #>    (Intercept)  smokingsmoker age_group45-54 age_group55-64 age_group65-74 
> #>       3.593600       0.354536       1.484007       2.627505       3.350493 
> #> age_group75-84 
> #>       3.700096
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > list(
> >   "Person-years" = doctors_adjusted,
> >   "100,000 person-years" = doctors_per_100k
> > ) |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "unit") |>
> >   dplyr::mutate(
> >     value = sprintf("%.3f (%.3f)", estimate, std.error)
> >   ) |>
> >   tidyr::pivot_wider(id_cols = term, names_from = unit, values_from = value) |>
> >   dplyr::rename(Term = term) |>
> >   knitr::kable(align = "lrr")
> > ```
> >
> > | Term           |   Person-years | 100,000 person-years |
> > |:---------------|---------------:|---------------------:|
> > | (Intercept)    | -7.919 (0.192) |        3.594 (0.192) |
> > | smokingsmoker  |  0.355 (0.107) |        0.355 (0.107) |
> > | age_group45-54 |  1.484 (0.195) |        1.484 (0.195) |
> > | age_group55-64 |  2.628 (0.184) |        2.628 (0.184) |
> > | age_group65-74 |  3.350 (0.185) |        3.350 (0.185) |
> > | age_group75-84 |  3.700 (0.192) |        3.700 (0.192) |
> >
> > Table 5.3: [Estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) (and [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error)) of the age-adjusted model of coronary deaths, for two units of [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure)
>
> In [Table 5.3](#tbl-pois-exposure-unit), only the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) changes, as [Theorem 5.1](#thm-pois-exposure-unit) says. It increases by ${\operatorname{log}\mathopen{}\left\{100{,}000\right\}\mathclose{}} \approx 11.51$.
>
> The new intercept term is easier to read. Its [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) for non-smokers in the youngest age group: 36 deaths per 100,000 person-years, instead of 0.00036 deaths per person-year.
>
> The [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) do not change either. They depend on the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) only through the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) and the [fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value), which are the same in both models.

## 5.2 Rate ratios by age group

> **NOTE:**
>
> **Exercise 5.1 (A rate ratio that depends on age)** Dobson and Barnett model the coronary death [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}(s, a)$ with a [quadratic function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) of age and an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) between smoking and age [\[1, Ch. 9\]](#ref-dobson4e):
>
> $${\operatorname{log}\mathopen{}\left\{{\lambda}(s, a)\right\}\mathclose{}} = \beta_0 + \beta_S s + \beta_A a + \beta_Q a^2 + \beta_I s a
> \tag{5.3}$$
>
> Here $s = 1$ for smokers and $s = 0$ for non-smokers, and $a = 1, \dots, 5$ numbers the age groups from youngest to oldest.
>
> Find the [rate ratio](#def-rate-ratio-patterns) comparing smokers to non-smokers of the same age.

> **NOTE:**
>
> *Solution 5.1*. $$\begin{aligned}
> \text{ϙ}_{{\lambda}}(1, a : 0, a)
> &= \frac{{\lambda}(1, a)}{{\lambda}(0, a)}
> \\ &\quad \text{(definition of the rate ratio)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\lambda}(1, a)\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{\lambda}(0, a)\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(quotient rule for exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\mathopen{}\left(\beta_0 + \beta_S + \beta_A a + \beta_Q a^2 + \beta_I a\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_A a + \beta_Q a^2\right)\mathclose{}\right\}\mathclose{}}
> \\ &\quad \text{(substitute } s = 1 \text{ and } s = 0 \text{)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\beta_S + \beta_I a\right\}\mathclose{}}
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{5.4}$$
>
> Each step up in age group multiplies the [rate ratio](#def-rate-ratio-patterns) by ${\operatorname{exp}\mathopen{}\left\{\beta_I\right\}\mathclose{}}$. If $\beta_I = 0$, the rate ratio is the same at every age.

> **NOTE:**
>
> **Example 5.4 (The rate ratio for smoking falls with age)** We fit the model in [Equation 5.3](#eq-doctors-interaction):
>
> Show R code
>
> ``` downlit
> doctors_interaction <- glm(
>   deaths ~ smoking * age + I(age^2) + offset(log(personyears)),
>   family = stats::poisson,
>   data = doctors
> )
> stopifnot(doctors_interaction$converged)
> ```
>
> Show R code
>
> ``` downlit
> b_int <- coef(doctors_interaction)[["smokingsmoker:age"]]
> b_smk <- coef(doctors_interaction)[["smokingsmoker"]]
> p_int <- coef(summary(doctors_interaction))["smokingsmoker:age", "Pr(>|z|)"]
> v_int <- vcov(doctors_interaction)[
>   c("smokingsmoker", "smokingsmoker:age"),
>   c("smokingsmoker", "smokingsmoker:age")
> ]
> rr_by_age <- data.frame(age = 1:5, age_group = age_labels)
> rr_by_age$log_rr <- b_smk + b_int * rr_by_age$age
> rr_by_age$se <- sqrt(
>   v_int[1, 1] + 2 * rr_by_age$age * v_int[1, 2] + rr_by_age$age^2 * v_int[2, 2]
> )
> rr_by_age$fitted <- exp(rr_by_age$log_rr)
> rr_by_age$low <- exp(rr_by_age$log_rr - qnorm(0.975) * rr_by_age$se)
> rr_by_age$high <- exp(rr_by_age$log_rr + qnorm(0.975) * rr_by_age$se)
> rr_by_age$observed <-
>   doctors$rate[doctors$smoking == "smoker"] /
>   doctors$rate[doctors$smoking == "non-smoker"]
> ```
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_{I} = -0.308$ is negative (p = 0.002). By [Equation 5.4](#eq-sol-doctors-rr-by-age), each step up in age group multiplies the [rate ratio](#def-rate-ratio-patterns) by ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{I}\right\}\mathclose{}} \approx 0.74$. [Figure 5.3](#fig-doctors-rr-by-age) shows it falling from 3.1 in the youngest group to 0.9 in the oldest. The single rate ratio in [Example 5.2](#exm-doctors-offset) hides this pattern.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(rr_by_age) +
> >   aes(x = age_group, y = fitted) +
> >   geom_hline(yintercept = 1, linetype = "dashed") +
> >   geom_pointrange(aes(ymin = low, ymax = high, color = "Fitted")) +
> >   geom_point(aes(y = observed, color = "Observed"), shape = 17, size = 2.5) +
> >   scale_y_log10() +
> >   labs(x = "Age (years)", y = "Rate ratio", color = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Rate ratio for smokers against non-smokers at five age groups, on a logarithmic scale. The fitted rate ratios fall along a straight line from about 3.1 at ages 35 to 44 to about 0.9 at ages 75 to 84, and the confidence intervals cross a dashed line at 1 in the oldest two groups. The observed ratios follow the line, except in the youngest group, where the observed ratio is about 5.7.](count-regression_files/figure-html/unnamed-chunk-36-1.png)](count-regression_files/figure-html/unnamed-chunk-36-1.png "Figure 5.3: Rate ratio for smokers against non-smokers by age: fitted by the model in Equation 5.3, with 95% confidence intervals, and observed in Table 5.1")
> >
> > Figure 5.3: [Rate ratio](#def-rate-ratio-patterns) for smokers against non-smokers by age: [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by the model in [Equation 5.3](#eq-doctors-interaction), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), and observed in [Table 5.1](#tbl-doctors-rates)

> **NOTE:**
>
> *Remark 5.1* (A falling rate ratio can go with a growing difference).
>
> Show R code
>
> ``` downlit
> doctors_difference <-
>   doctors$rate[doctors$smoking == "smoker"] -
>   doctors$rate[doctors$smoking == "non-smoker"]
> ```
>
> The [rate ratio](#def-rate-ratio-patterns) for smoking is largest in the youngest group, but few men die of coronary disease at that age. The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two observed [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) grows from 50 deaths per 100,000 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) at ages 35 to 44 to 386 at ages 65 to 74. In the oldest group, the difference is -202, because the smokers’ observed rate is below the non-smokers’ rate. So whether smoking matters more at younger or at older ages depends on whether we compare groups with a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) or with a difference.

## 5.3 Exact test for two rates

> **NOTE:**
>
> **Exercise 5.2 (The distribution of one count if the sum of two is known)** Two groups have [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [counts](https://morrison-lab.github.io/sds/data.html#def-count) $D_0 \sim \operatorname{Pois}({\lambda}_0 T_0)$ and $D_1 \sim \operatorname{Pois}({\lambda}_1 T_1)$, where $T_k > 0$ is the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of group $k$, and ${\lambda}_k > 0$ is its [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate). Let $m$ be a [positive integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-positive-integer).
>
> Derive the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) that $D_1 = d$ given $D_0 + D_1 = m$, for $d = 0, 1, \ldots, m$.

> **NOTE:**
>
> *Solution 5.2*. Let $\mu_0$ and $\mu_1$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\lambda}_0 T_0$ and ${\lambda}_1 T_1$ of the two [counts](https://morrison-lab.github.io/sds/data.html#def-count). First, we find the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the counts is $m$. [The sum of two independent Poisson random variables has a Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#thm-sum-pois), and its mean is $\mu_0 + \mu_1$:
>
> $${\Pr\mathopen{}\left(D_0 + D_1 = m\right)\mathclose{}}
> = \frac{\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}^m {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}\right\}\mathclose{}}}{{{m}!}}
> \tag{5.5}$$
>
> Next, we find the [joint probability](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-pmf) of $D_1 = d$ and $D_0 + D_1 = m$:
>
> $$\begin{aligned}
> &{\Pr\mathopen{}\left(D_1 = d, D_0 + D_1 = m\right)\mathclose{}}
> \\ &= {\Pr\mathopen{}\left(D_0 = m - d, D_1 = d\right)\mathclose{}}
> \\ &\quad \text{(the same event: } D_0 \text{ is the rest of } m \text{)}
> \\ &= {\Pr\mathopen{}\left(D_0 = m - d\right)\mathclose{}} {\Pr\mathopen{}\left(D_1 = d\right)\mathclose{}}
> \\ &\quad \text{(independence)}
> \\ &= \frac{\mu_0^{m-d} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{(m-d)}!}} \cdot \frac{\mu_1^{d} {\operatorname{exp}\mathopen{}\left\{-\mu_1\right\}\mathclose{}}}{{{d}!}}
> \\ &\quad \text{(Poisson probabilities)}
> \\ &= \frac{\mu_0^{m-d} \mu_1^{d} {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}\right\}\mathclose{}}}{{{(m-d)}!} \, {{d}!}}
> \\ &\quad \text{(combine the exponentials)}
> \end{aligned}
> \tag{5.6}$$
>
> Then we divide the joint probability by the probability of the sum:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(D_1 = d \mid D_0 + D_1 = m\right)\mathclose{}}}
> \\ &= \frac{{\Pr\mathopen{}\left(D_1 = d, D_0 + D_1 = m\right)\mathclose{}}}{{\Pr\mathopen{}\left(D_0 + D_1 = m\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{\mu_0^{m-d} \mu_1^{d} {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}\right\}\mathclose{}}}{{{(m-d)}!} \, {{d}!}}
> \cdot \frac{{{m}!}}{\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}^m {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}\right\}\mathclose{}}}
> \\ &\quad \text{(substitute both probabilities)}
> \\ &= \frac{\mu_0^{m-d} \mu_1^{d}}{{{(m-d)}!} \, {{d}!}}
> \cdot \frac{{{m}!}}{\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}^m}
> \\ &\quad \text{(divide top and bottom by } {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}\right\}\mathclose{}} \text{)}
> \\ &= \frac{{{m}!}}{{{d}!} \, {{(m-d)}!}} \cdot \frac{\mu_0^{m-d} \mu_1^{d}}{\mathopen{}\left(\mu_0 + \mu_1\right)\mathclose{}^m}
> \\ &\quad \text{(reorder the factors)}
> \\ &= \frac{{{m}!}}{{{d}!} \, {{(m-d)}!}} {\mathopen{}\left(\frac{\mu_1}{\mu_0 + \mu_1}\right)\mathclose{}}^{d} {\mathopen{}\left(\frac{\mu_0}{\mu_0 + \mu_1}\right)\mathclose{}}^{m-d}
> \\ &\quad \text{(split the power } m = d + (m - d) \text{)}
> \end{aligned}
> \tag{5.7}$$
>
> The probabilities in [Equation 5.7](#eq-sol-pois-conditional) are those of a [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) with $m$ trials. Finally, we write its success probability $\pi$ with the [rate ratio](#def-rate-ratio-patterns) $\text{ϙ}_{{\lambda}}= {\lambda}_1 / {\lambda}_0$:
>
> $$\begin{aligned}
> \pi
> &= \frac{\mu_1}{\mu_0 + \mu_1}
> && \text{(success probability)}
> \\ &= \frac{{\lambda}_1 T_1}{{\lambda}_0 T_0 + {\lambda}_1 T_1}
> && \text{(substitute the two means)}
> \\ &= \frac{\text{ϙ}_{{\lambda}}T_1}{T_0 + \text{ϙ}_{{\lambda}}T_1}
> && \text{(divide top and bottom by } {\lambda}_0 \text{)}
> \end{aligned}
> \tag{5.8}$$

> **NOTE:**
>
> **Theorem 5.2 (Given their sum, one of two Poisson counts is binomial)**
>
> Two groups have [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [counts](https://morrison-lab.github.io/sds/data.html#def-count) $D_0 \sim \operatorname{Pois}({\lambda}_0 T_0)$ and $D_1 \sim \operatorname{Pois}({\lambda}_1 T_1)$, with positive [exposures](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $T_0$ and $T_1$, and positive [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}_0$ and ${\lambda}_1$. Let $\text{ϙ}_{{\lambda}}$ be the [rate ratio](#def-rate-ratio-patterns) ${\lambda}_1 / {\lambda}_0$, and let $m$ be a [positive integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-positive-integer). If the two counts add up to $m$, then $D_1$ has a [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) with $m$ trials, and its success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ depends on the event rates only through the rate ratio:
>
> $$D_1 \mid(D_0 + D_1 = m) \sim \operatorname{Bin}(m, \pi),
> \qquad
> \pi= \frac{\text{ϙ}_{{\lambda}}T_1}{T_0 + \text{ϙ}_{{\lambda}}T_1}
> \tag{5.9}$$

> **NOTE:**
>
> *Proof*. [Solution 5.2](#sol-pois-conditional-binomial) derives this result.

> **NOTE:**
>
> *Remark 5.2* (Fixing the sum of the counts removes the unknown baseline rate). If the two [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) are equal, the [counts](https://morrison-lab.github.io/sds/data.html#def-count) $D_0$ and $D_1$ still depend on their common value ${\lambda}_0$, which we do not know. The [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) in [Theorem 5.2](#thm-pois-conditional-binomial) does not depend on ${\lambda}_0$, and with a [rate ratio](#def-rate-ratio-patterns) of 1 its success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is $T_1 / (T_0 + T_1)$, which we know. So we can compute the probability of every possible value of $D_1$ without [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) anything.

> **NOTE:**
>
> **Definition 5.1 (Exact test for two rates)**
>
> Let $d_0$ and $d_1$ be the [observed values](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count) $D_0$ and $D_1$ in [Theorem 5.2](#thm-pois-conditional-binomial), and let $m$ be their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $d_0 + d_1$. Let $q(d)$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of $d$ successes in a [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) with $m$ trials and success probability $T_1 / (T_0 + T_1)$. The **exact test for two rates** is the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $\text{ϙ}_{{\lambda}}= 1$ with this [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) $p$, the sum of the probabilities of all counts that are no more probable than $d_1$ [\[12\]](#ref-wikipedia_binomial_test):
>
> $$p \stackrel{\text{def}}{=}\sum_{d \in \mathopen{}\left\{0, \ldots, m\right\}\mathclose{} \,:\, q(d) \le q(d_1)} q(d)
> \tag{5.10}$$

> **NOTE:**
>
> **Example 5.5 (Coronary deaths among the youngest British doctors)** Among the British doctors of [Example 5.1](#exm-doctors-data), few of the youngest men, at ages 35 to 44, died from coronary heart disease. We [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that smokers (group 1) and non-smokers (group 0) had the same [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), which is a [rate ratio](#def-rate-ratio-patterns) $\text{ϙ}_{{\lambda}}$ of 1:
>
> Show R code
>
> ``` downlit
> young <- doctors |> filter(age_group == "35-44")
> deaths_young <- setNames(young$deaths, young$smoking)
> years_young <- setNames(young$personyears, young$smoking)
> m_young <- sum(deaths_young)
> prob_null <- years_young[["smoker"]] / sum(years_young)
> p_null <- dbinom(0:m_young, size = m_young, prob = prob_null)
> p_observed <- dbinom(
>   deaths_young[["smoker"]],
>   size = m_young, prob = prob_null
> )
> p_exact <- sum(p_null[p_null <= p_observed])
>
> exact_young <- poisson.test(unname(deaths_young), unname(years_young))
> stopifnot(all.equal(p_exact, exact_young$p.value))
> ```
>
> There were $m = 34$ deaths. Smokers had 73.6% of the [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). If the null hypothesis is true, each death has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 0.736$ of being a smoker’s, by [Theorem 5.2](#thm-pois-conditional-binomial). We would then expect about 25 deaths among smokers, and there were 32. In [Figure 5.4](#fig-exact-rate-test), the [exact p-value](#def-exact-rate-test) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the red bars, 0.0053.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > data.frame(d = 0:m_young, p = p_null) |>
> >   ggplot() +
> >   aes(x = d, y = p, fill = p <= p_observed) +
> >   geom_col() +
> >   scale_fill_manual(
> >     values = c("FALSE" = "gray60", "TRUE" = "red"),
> >     labels = c("FALSE" = "more probable", "TRUE" = "no more probable"),
> >     name = "Compared with 32 deaths"
> >   ) +
> >   labs(x = "Deaths among smokers", y = "Probability") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Bar chart of the binomial probability of each possible number of smokers' deaths from 0 to 34, if smokers and non-smokers have the same event rate. The bars peak at 25 deaths. Bars at 32 or more and at 17 or fewer are red, because those counts are no more probable than the observed 32. The other bars are gray.](count-regression_files/figure-html/unnamed-chunk-39-1.png)](count-regression_files/figure-html/unnamed-chunk-39-1.png "Figure 5.4: Probability of each number of smokers’ deaths, if both groups have the same event rate")
> >
> > Figure 5.4: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of each number of smokers’ deaths, if both groups have the same [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate)
>
> The same [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) gives a [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the rate ratio. The [`poisson.test()`](https://rdrr.io/r/stats/poisson.test.html) function finds the Clopper-Pearson [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) for $\pi$, which keeps every value that neither of two one-sided tests at the 2.5% level rejects, and solves [Equation 5.9](#eq-thm-pois-conditional-binomial) for $\text{ϙ}_{{\lambda}}$ at both ends. We compare it with the [Wald interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci):
>
> Show R code
>
> ``` downlit
> fit_young <- glm(
>   deaths ~ smoker + offset(log(years)),
>   family = stats::poisson,
>   data = data.frame(
>     deaths = deaths_young,
>     years = years_young,
>     smoker = as.integer(names(deaths_young) == "smoker")
>   )
> )
> stopifnot(fit_young$converged)
> wald_young <- exp(confint.default(fit_young, parm = "smoker"))
> p_wald <- coef(summary(fit_young))["smoker", "Pr(>|z|)"]
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data.frame(
> >   Method = c("Exact test, Clopper-Pearson interval", "Wald"),
> >   rr = rep(exp(coef(fit_young)[["smoker"]]), 2),
> >   low = c(exact_young$conf.int[1], wald_young[1]),
> >   high = c(exact_young$conf.int[2], wald_young[2]),
> >   p = c(p_exact, p_wald)
> > ) |>
> >   knitr::kable(
> >     digits = c(0, 1, 1, 1, 3),
> >     col.names = c("Method", "Rate ratio", "Lower limit", "Upper limit", "p-value")
> >   )
> > ```
> >
> > | Method | Rate ratio | Lower limit | Upper limit | p-value |
> > |:---|---:|---:|---:|---:|
> > | Exact test, Clopper-Pearson interval | 5.7 | 1.5 | 49.4 | 0.005 |
> > | Wald | 5.7 | 1.4 | 23.9 | 0.017 |
> >
> > Table 5.4: [Rate ratio](#def-rate-ratio-patterns) for smoking at ages 35 to 44, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)
>
> In [Table 5.4](#tbl-exact-rate-test), both methods find a higher event rate among smokers. The Clopper-Pearson interval reaches about twice as high as the Wald one. The Wald interval treats the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) rate ratio as [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), which is a poor approximation if one of the two [counts](https://morrison-lab.github.io/sds/data.html#def-count) is only 2.

> **NOTE:**
>
> *Remark 5.3* (“Exact” describes how the p-value is computed). The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of an [exact test](#def-exact-rate-test) comes from the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that $D_1$ has, given the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $D_0 + D_1$, if the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is true. It does not use a large-sample approximation, such as the one in a [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test). The model must still be right. If the [counts](https://morrison-lab.github.io/sds/data.html#def-count) are [overdispersed](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion), the p-value of a count far from its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) can be too small.

> **NOTE:**
>
> *Remark 5.4* (An exact test usually rejects a true null hypothesis less often than its nominal level).
>
> Show R code
>
> ``` downlit
> p_by_count <- vapply(p_null, \(p) sum(p_null[p_null <= p]), numeric(1))
> size_young <- sum(p_null[p_by_count <= 0.05])
> size_young
> #> [1] 0.0300001
> ```
>
> An [exact test](#def-exact-rate-test) rejects a true [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) no larger than its [nominal level](https://morrison-lab.github.io/sds/inference.html#def-significance-level). A [count](https://morrison-lab.github.io/sds/data.html#def-count) takes only whole values, so the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) takes only some of the values between 0 and 1, and the probability is usually smaller than the level. With 34 deaths in all, as in [Example 5.5](#exm-exact-rate-test), a [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) at the 5% level rejects a true null hypothesis with probability 0.030.

> **NOTE:**
>
> *Remark 5.5* (Exact methods extend to regression models). The same step, fixing the [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) that carry the unknown baseline [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), such as an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), gives [Fisher’s exact test](https://morrison-lab.github.io/sds/categorical-tests.html#def-fishers-exact) for a $2 \times 2$ table. The step also works for [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression). Vittinghoff et al. [\[2, p. 188\]](#ref-vittinghoff2e) recommend this kind of logistic regression for small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), typically under 100 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), especially if the usual methods give [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) near the [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level). With several [continuous covariates](https://morrison-lab.github.io/sds/data.html#def-continuous-var), its computations are often not feasible, even for a small sample.

# 6 Diagnostics

## 6.1 Residuals

### 6.1.1 Observation residuals

The [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [Poisson regression model](#def-poisson-reg) is its [count](https://morrison-lab.github.io/sds/data.html#def-count) minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value):

$$\hat{\varepsilon}_i= y_i- \hat{\mu}_i
\tag{6.1}$$

### 6.1.2 Pearson residuals

> **NOTE:**
>
> **Definition 6.1 (Pearson residual in Poisson regression)**
>
> The **Pearson residual** $r_i$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [Poisson regression model](#def-poisson-reg) is the general [Pearson residual](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) $r_i$ with the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\mu_i$:
>
> $$r_i \stackrel{\text{def}}{=}\frac{y_i - \hat{\mu}_i}{\sqrt{\hat{\mu}_i}}
> \tag{6.2}$$
>
> where $\hat{\mu}_i$ is the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of observation $i$, which this page also calls $\hat{y}_i$ [\[6, p. 299\]](#ref-dunn2018generalized).

> **NOTE:**
>
> *Remark 6.1* (The Pearson residual does not account for leverage). The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) in [Equation 6.2](#eq-pois-pearson-residual) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_i$, not of the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $y_i - \hat{\mu}_i$. The residual varies less than the outcome, because fitting the model pulls $\hat{\mu}_i$ toward $y_i$. That pull is stronger for [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with a higher [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm). [Standardized Pearson residuals](#def-pois-std-pearson-residual) correct for it.

### 6.1.3 Standardized Pearson residuals

> **NOTE:**
>
> **Definition 6.2 (Standardized Pearson residual in Poisson regression)**
>
> The **standardized Pearson residual** $r_{p,i}$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [Poisson regression model](#def-poisson-reg) is its [Pearson residual](#def-pois-pearson-residual) $r_i$, corrected for its [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) $h_{i}$ [\[1, p. 199\]](#ref-dobson4e):
>
> $$r_{p,i} \stackrel{\text{def}}{=}\frac{r_i}{\sqrt{1 - h_{i}}}
> \tag{6.3}$$

> **NOTE:**
>
> **Example 6.1 (The participant with the highest leverage in the needle-sharing model)** In the needle-sharing [Poisson regression model](#def-poisson-reg), the participant with the highest [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) has $h_{i} \approx 0.692$. Their [Pearson residual](#def-pois-pearson-residual) is $r_i\approx 1.11$. Their [standardized Pearson residual](#def-pois-std-pearson-residual) is:
>
> $$\begin{aligned}
> r_{p,i}
> &= \frac{r_i}{\sqrt{1 - h_{i}}}
> && \text{(standardized Pearson residual)}
> \\
> &\approx \frac{1.11}{\sqrt{1 - 0.692}}
> && \text{(substitute)}
> \\
> &\approx 2
> && \text{(evaluate)}
> \end{aligned}
> \tag{6.4}$$
>
> [Figure 6.1](#fig-pois-std-pearson) compares the two [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of every participant.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > pearson_pairs <- broom::augment(glm1, type.residuals = "pearson")
> > top_pair <- dplyr::slice_max(pearson_pairs, .hat, n = 1)
> >
> > ggplot(pearson_pairs) +
> >   aes(x = .resid, y = .std.resid) +
> >   geom_abline(slope = 1, linetype = "dashed") +
> >   geom_point(aes(col = .hat)) +
> >   geom_point(data = top_pair, shape = 1, size = 5) +
> >   labs(
> >     x = "Pearson residual",
> >     y = "Standardized Pearson residual",
> >     col = "Leverage"
> >   )
> > ```
> >
> > [![Standardized Pearson residuals against Pearson residuals, with one dot for each participant and a dashed line of slope 1. Most dots lie on the line. The dot of the participant with the highest leverage is circled and lies off the line.](count-regression_files/figure-html/pois-std-pearson-plot-1.png)](count-regression_files/figure-html/pois-std-pearson-plot-1.png "Figure 6.1: Pearson residuals and standardized Pearson residuals in the needle-sharing Poisson regression model. On the dashed line, the two are equal. The ringed dot is the participant with the highest leverage.")
> >
> > Figure 6.1: [Pearson residuals](#def-pois-pearson-residual) and [standardized Pearson residuals](#def-pois-std-pearson-residual) in the needle-sharing [Poisson regression model](#def-poisson-reg). On the dashed line, the two are equal. The ringed dot is the participant with the highest [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm).

> **NOTE:**
>
> *Remark 6.2* (Poisson regression uses the fitted means as leverage weights). For a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), the [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) uses [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) weights, and each leverage belongs to a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). In a [Poisson regression model](#def-poisson-reg), the weight of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}_i$. Each leverage here belongs to one observation.

### 6.1.4 Deviance residuals

> **NOTE:**
>
> **Definition 6.3 (Sign function)** The **sign function** $\operatorname{sign}$ is the [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of a [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) $x$ whose value is $1$, $0$, or $-1$ [\[13\]](#ref-wiktionary_sign_function), [\[14\]](#ref-wikipedia_sign_function):
>
> $$\operatorname{sign}(x) \stackrel{\text{def}}{=}
> \begin{cases}
> \dfrac{x}{\mathopen{}\left|x\right|\mathclose{}} & \text{if } x\neq 0 \\
> 0 & \text{if } x= 0
> \end{cases}
> \tag{6.5}$$

> **NOTE:**
>
> **Example 6.2 (The sign function of three numbers)** The [sign function](#def-sign-function) of a negative number is $-1$, of 0 is $0$, and of a positive number is $1$:
>
> - $\operatorname{sign}(-2.5) = -1$
> - $\operatorname{sign}(0) = 0$
> - $\operatorname{sign}(2.5) = 1$
>
> [Figure 6.2](#fig-sign-function) draws the function.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > sign_parts <- tibble::tribble(
> >   ~from, ~to, ~height,
> >   -3, 0, -1,
> >   0, 3, 1
> > )
> >
> > ggplot(sign_parts) +
> >   geom_segment(aes(x = from, xend = to, y = height, yend = height)) +
> >   geom_point(aes(x = 0, y = height), shape = 21, fill = "white", size = 3) +
> >   annotate("point", x = 0, y = 0, size = 3) +
> >   labs(x = "Number", y = "Sign of the number")
> > ```
> >
> > [![A graph of the sign function from -3 to 3. It is flat at height -1 left of 0 and flat at height 1 right of 0, with open circles at 0 on both flat parts and a solid dot at (0, 0).](count-regression_files/figure-html/sign-function-plot-1.png)](count-regression_files/figure-html/sign-function-plot-1.png "Figure 6.2: The sign function. The open dots mark heights that the function does not take at 0. The solid dot marks its height at 0.")
> >
> > Figure 6.2: The [sign function](#def-sign-function). The open dots mark heights that the function does not take at 0. The solid dot marks its height at 0.

> **NOTE:**
>
> **Definition 6.4 (Deviance residual in Poisson regression)**
>
> The **deviance residual** $d_i$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [Poisson regression model](#def-poisson-reg) compares the observation’s [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) in the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model), $\ell_{\mathrm{sat}}(y_i)$, with its log-likelihood in the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), $\ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; y_i)$:
>
> $$d_i\stackrel{\text{def}}{=}\operatorname{sign}(y_i- \hat{\mu}_i)
> \sqrt{2\mathopen{}\left[\ell_{\mathrm{sat}}(y_i) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; y_i)\right]\mathclose{}}
> \tag{6.6}$$
>
> where $\hat{\mu}_i$ is the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of observation $i$.

> **NOTE:**
>
> **Theorem 6.1 (Deviance residuals in Poisson regression)** In a [Poisson regression model](#def-poisson-reg), the [deviance residual](#def-pois-deviance-residual) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is
>
> $$d_i= \operatorname{sign}(y_i- \hat{\mu}_i)
> \sqrt{2\mathopen{}\left[y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - (y_i- \hat{\mu}_i)\right]\mathclose{}}
> \tag{6.7}$$
>
> where $y_i{\operatorname{log}\mathopen{}\left\{y_i/ \hat{\mu}_i\right\}\mathclose{}}$ is taken to be $0$ when $y_i= 0$.

> **NOTE:**
>
> *Proof*. The [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) fits each observation’s mean exactly, so its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) for observation $i$ is $y_i$, while the fitted value of the [Poisson regression model](#def-poisson-reg) is $\hat{\mu}_i$. A [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) observation with mean $\mu$ contributes the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) term
>
> $$\begin{aligned}
> \ell(\mu; y_i)
> &= {\operatorname{log}\mathopen{}\left\{\frac{\mu^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu\right\}\mathclose{}}}{y_i!}\right\}\mathclose{}}
> && \text{(log of the Poisson PMF)} \\
> &= y_i{\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}} - \mu- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> && \text{(log of a product and quotient)}
> \end{aligned}
> \tag{6.8}$$
>
> For $y_i> 0$, the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the saturated and [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) terms is
>
> $$\begin{aligned}
> \ell_{\mathrm{sat}}(y_i) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; y_i)
> &= \mathopen{}\left[y_i{\operatorname{log}\mathopen{}\left\{y_i\right\}\mathclose{}} - y_i- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}\right]\mathclose{} \\
> &\phantom{={}} - \mathopen{}\left[y_i{\operatorname{log}\mathopen{}\left\{\hat{\mu}_i\right\}\mathclose{}} - \hat{\mu}_i- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(substitute } \mu= y_i\text{ and } \mu= \hat{\mu}_i\text{)} \\
> &= y_i{\operatorname{log}\mathopen{}\left\{y_i\right\}\mathclose{}} - y_i- y_i{\operatorname{log}\mathopen{}\left\{\hat{\mu}_i\right\}\mathclose{}} + \hat{\mu}_i
> \\ &\quad \text{(subtract the equal terms } {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}} \text{)} \\
> &= y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{y_i\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\hat{\mu}_i\right\}\mathclose{}}\right)\mathclose{} - (y_i- \hat{\mu}_i)
> \\ &\quad \text{(group terms)} \\
> &= y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - (y_i- \hat{\mu}_i)
> \\ &\quad \text{(quotient rule for logarithms)}
> \end{aligned}
> \tag{6.9}$$
>
> For $y_i= 0$, the saturated mean is $0$, and a Poisson variable with mean $0$ equals $0$ with probability $1$, so $\ell_{\mathrm{sat}}(0)$ is ${\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}$, which is 0, and
>
> $$\begin{aligned}
> \ell_{\mathrm{sat}}(0) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; 0)
> &= 0 - \mathopen{}\left(0 \cdot {\operatorname{log}\mathopen{}\left\{\hat{\mu}_i\right\}\mathclose{}} - \hat{\mu}_i- {\operatorname{log}\mathopen{}\left\{0!\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(substitute } y_i= 0 \text{)} \\
> &= \hat{\mu}_i
> \\ &\quad \text{(} {\operatorname{log}\mathopen{}\left\{0!\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0 \text{)} \\
> &= 0 - (0 - \hat{\mu}_i)
> \\ &\quad \text{(the bracket in the residual formula, with } 0 {\operatorname{log}\mathopen{}\left\{0\right\}\mathclose{}} \stackrel{\text{def}}{=}0 \text{)}
> \end{aligned}
> \tag{6.10}$$
>
> Substituting either case into [Equation 6.6](#eq-pois-deviance-residual-def) gives [Equation 6.7](#eq-pois-deviance-residual).

> **NOTE:**
>
> **Example 6.3 (Residuals for two observations)** Suppose an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) has $y_i= 5$ [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) and [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}_i= 2.5$. Its Pearson residual is
>
> $$\begin{aligned}
> r_i
> &= \frac{y_i- \hat{\mu}_i}{\sqrt{\hat{\mu}_i}}
> && \text{(Pearson residual)} \\
> &= \frac{5 - 2.5}{\sqrt{2.5}}
> && \text{(substitute)} \\
> &\approx 1.581
> && \text{(evaluate)}
> \end{aligned}
> \tag{6.11}$$
>
> According to [Theorem 6.1](#thm-pois-deviance-residual), its [deviance residual](#thm-pois-deviance-residual) is
>
> $$\begin{aligned}
> d_i
> &= \operatorname{sign}(5 - 2.5) \sqrt{2\mathopen{}\left[5 {\operatorname{log}\mathopen{}\left\{\frac{5}{2.5}\right\}\mathclose{}} - (5 - 2.5)\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own input -->
> \\ &\quad \text{(deviance residual formula)} \\
> &= \sqrt{2\mathopen{}\left[5 {\operatorname{log}\mathopen{}\left\{\frac{5}{2.5}\right\}\mathclose{}} - (5 - 2.5)\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own input -->
> \\ &\quad \text{(the sign of a positive number is 1)} \\
> &= \sqrt{2\mathopen{}\left[5 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} - (5 - 2.5)\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own arithmetic -->
> \\ &\quad \text{(divide 5 by 2.5)} \\
> &= \sqrt{2\mathopen{}\left[5 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} - 2.5\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own arithmetic -->
> \\ &\quad \text{(subtract 2.5 from 5)} \\
> &\approx \sqrt{2\mathopen{}\left[3.4657 - 2.5\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own arithmetic -->
> \\ &\quad \text{(} 5 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \approx 3.4657 \text{)} \\
> &= \sqrt{2 \cdot 0.9657} % <!-- check-hardcoded-values: allow: the worked example's own arithmetic -->
> \\ &\quad \text{(subtract)} \\
> &= \sqrt{1.9314} % <!-- check-hardcoded-values: allow: the worked example's own arithmetic -->
> \\ &\quad \text{(double)} \\
> &\approx 1.390
> \\ &\quad \text{(square root)}
> \end{aligned}
> \tag{6.12}$$
>
> An observation with $y_i= 0$ and the same [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) has Pearson residual $-2.5 / \sqrt{2.5} \approx -1.581$ and deviance residual
>
> $$\begin{aligned}
> d_i
> &= \operatorname{sign}(0 - 2.5) \sqrt{2\mathopen{}\left[0 - (0 - 2.5)\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own input -->
> \\ &\quad \text{(deviance residual formula with } y_i= 0 \text{)} \\
> &= -\sqrt{2\mathopen{}\left[0 - (0 - 2.5)\right]\mathclose{}} % <!-- check-hardcoded-values: allow: the worked example's own input -->
> \\ &\quad \text{(the sign of a negative number is } {-1} \text{)} \\
> &= -\sqrt{2 \cdot 2.5} % <!-- check-hardcoded-values: allow: the worked example's own input -->
> \\ &\quad \text{(subtracting } {-2.5} \text{ adds 2.5)} \\
> &= -\sqrt{5}
> \\ &\quad \text{(double)} \\
> &\approx -2.236
> \\ &\quad \text{(square root)}
> \end{aligned}
> \tag{6.13}$$
>
> The two Pearson residuals have equal magnitude, but the deviance residuals do not. The saturated model predicts an observed zero with probability 1, so the fitted model loses more log-likelihood on the zero than on the count of 5, and the deviance residual of the zero is larger in magnitude.
>
> [Figure 6.3](#fig-pois-residual-curves) draws the [Pearson residual](#def-pois-pearson-residual) and the [deviance residual](#thm-pois-deviance-residual) for every [count](https://morrison-lab.github.io/sds/data.html#def-count) from 0 to 10.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > residual_mean <- 2.5
> > residual_y <- 0:10
> > log_term <- ifelse(
> >   residual_y == 0, 0, residual_y * log(residual_y / residual_mean)
> > )
> > residual_curves <- rbind(
> >   data.frame(
> >     y = residual_y, type = "Pearson",
> >     r = (residual_y - residual_mean) / sqrt(residual_mean)
> >   ),
> >   data.frame(
> >     y = residual_y, type = "Deviance",
> >     r = sign(residual_y - residual_mean) *
> >       sqrt(2 * (log_term - (residual_y - residual_mean)))
> >   )
> > )
> > ggplot(residual_curves) +
> >   aes(x = factor(y), y = r, color = type, shape = type) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_point(size = 2.5) +
> >   labs(x = "Observed count", y = "Residual", color = NULL, shape = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two sets of points against the observed count from 0 to 10, for a fitted mean of 2.5. The Pearson residuals lie on a straight line from -1.6 at a count of 0 to 4.7 at a count of 10. The deviance residuals lie below it, from -2.2 at 0 to 3.6 at 10. The two are both near zero for counts of 2 and 3.](count-regression_files/figure-html/unnamed-chunk-44-1.png)](count-regression_files/figure-html/unnamed-chunk-44-1.png "Figure 6.3: Pearson residuals and deviance residuals of a Poisson observation with fitted value 2.5")
> >
> > Figure 6.3: [Pearson residuals](#def-pois-pearson-residual) and [deviance residuals](#thm-pois-deviance-residual) of a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) 2.5

> **NOTE:**
>
> **Example 6.4 (Residuals of the needle-sharing model)** [Figure 6.4](#fig-pois-model-diagnostics) shows four diagnostic plots of the needle-sharing model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggfortify)
> > stopifnot(glm1$converged)
> > autoplot(glm1)
> > ```
> >
> > [![Four panels. In the residuals against fitted panel, most points lie on a smooth curve that falls from 0 to about -6 as the predicted value rises, and a few points lie far above it, up to about 12. The normal Q-Q panel bends far above the line at the right end. The scale-location panel rises from left to right. In the residuals against leverage panel, four points have standardized Pearson residuals above 15, and one point has a leverage near 0.7.](count-regression_files/figure-html/unnamed-chunk-45-1.png)](count-regression_files/figure-html/unnamed-chunk-45-1.png "Figure 6.4: Diagnostic plots for the Poisson regression model of needle sharing")
> >
> > Figure 6.4: Diagnostic plots for the [Poisson regression model](#def-poisson-reg) of needle sharing
>
> Show R code
>
> ``` downlit
> needles_std_resid <- rstandard(glm1, type = "pearson")
> ```
>
> In the top left panel, the points on the smooth curve are the participants who shared no syringes. Their [deviance residuals](#thm-pois-deviance-residual) depend only on the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value): when $y_i = 0$, the deviance residual is $-\sqrt{2 \hat{\mu}_i}$. The horizontal axis of that panel is ${\operatorname{log}\mathopen{}\left\{\hat{\mu}_i\right\}\mathclose{}}$.
>
> If the model were right, the [standardized Pearson residuals](#def-pois-std-pearson-residual) would have a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of about 1. Here their [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) is 16.7, and 4 of the 109 participants have a standardized Pearson residual above 10. So the [counts](https://morrison-lab.github.io/sds/data.html#def-count) vary more than this model allows, and the [Overdispersion and Excess Zeros](../chapters/overdispersion-excess-zeros.llms.md) page fits other models to them.

## 6.2 Goodness of fit

> **NOTE:**
>
> **Exercise 6.1 (The deviance of a Poisson regression model)** Suppose that a [Poisson regression model](#def-poisson-reg) has an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is its [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).
>
> Find the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) $D$ of the model, starting from its [deviance residuals](#thm-pois-deviance-residual) and using [Theorem 4.2](#thm-pois-fitted-totals).

> **NOTE:**
>
> *Solution 6.1*. Let $\ell_{\mathrm{sat}}(y_i)$ be the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model), and let $\hat{\mu}_i$ be the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the observation in the [Poisson regression model](#def-poisson-reg). As in [Theorem 6.1](#thm-pois-deviance-residual), $y_i{\operatorname{log}\mathopen{}\left\{y_i/ \hat{\mu}_i\right\}\mathclose{}}$ is taken to be 0 when $y_i= 0$.
>
> $$\begin{aligned}
> D &= 2 \sum_{i=1}^{n} \mathopen{}\left[\ell_{\mathrm{sat}}(y_i) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; y_i)\right]\mathclose{}
> \\ &\quad \text{(definition of the deviance)}
> \\ &= \sum_{i=1}^{n} d_i^2
> \\ &\quad \text{(definition of the deviance residual)}
> \\ &= 2 \sum_{i=1}^{n} \mathopen{}\left[y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - (y_i- \hat{\mu}_i)\right]\mathclose{}
> \\ &\quad \text{(formula for the deviance residual)}
> \\ &= 2 \sum_{i=1}^{n} y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - 2 \mathopen{}\left(\sum_{i=1}^{n} y_i- \sum_{i=1}^{n} \hat{\mu}_i\right)\mathclose{}
> \\ &\quad \text{(split the sum)}
> \\ &= 2 \sum_{i=1}^{n} y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - 2 \mathopen{}\left(\sum_{i=1}^{n} y_i- \sum_{i=1}^{n} y_i\right)\mathclose{}
> \\ &\quad \text{(the fitted counts add up to the observed counts)}
> \\ &= 2 \sum_{i=1}^{n} y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}}
> \\ &\quad \text{(the difference is 0)}
> \end{aligned}
> \tag{6.14}$$
>
> The third step uses [Equation 6.7](#eq-pois-deviance-residual). The step before the last uses [Equation 4.16](#eq-pois-fitted-totals) for the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> **Theorem 6.2 (The deviance of a Poisson regression model depends only on the observed and fitted counts)** If a [Poisson regression model](#def-poisson-reg) has an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), then its [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) is twice a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) of the observed [count](https://morrison-lab.github.io/sds/data.html#def-count) times the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the observed count to the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) one:
>
> $$D = 2 \sum_{i=1}^{n} y_i{\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}}
> \tag{6.15}$$
>
> An observation with $y_i= 0$ adds 0 to the sum.

> **NOTE:**
>
> *Proof*. [Solution 6.1](#sol-pois-deviance) derives this result.

> **NOTE:**
>
> **Example 6.5 (Testing the fit of the British doctors models)** We compute the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) $D$ with [Theorem 6.2](#thm-pois-deviance), and the [Pearson chi-squared statistic](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm), for the model in [Example 5.2](#exm-doctors-offset) and for the one in [Example 5.4](#exm-doctors-rr-by-age):
>
> Show R code
>
> ``` downlit
> fit_tests <- function(fit, model) {
>   y <- fit$y
>   mu <- fitted(fit)
>   terms <- ifelse(y == 0, 0, y * log(y / mu))
>   value <- c(2 * sum(terms), sum((y - mu)^2 / mu))
>   data.frame(
>     Model = model,
>     statistic = c("Deviance", "Pearson"),
>     value = value,
>     df = df.residual(fit),
>     p = pchisq(value, df = df.residual(fit), lower.tail = FALSE)
>   )
> }
> doctors_gof <- bind_rows(
>   fit_tests(doctors_adjusted, "One rate ratio"),
>   fit_tests(doctors_interaction, "Rate ratio depends on age")
> )
> stopifnot(all.equal(
>   doctors_gof$value[doctors_gof$statistic == "Deviance"],
>   c(deviance(doctors_adjusted), deviance(doctors_interaction))
> ))
> ```
>
> Show R code
>
> ``` downlit
> gof_one <- doctors_gof[doctors_gof$Model == "One rate ratio", ]
> gof_age <- doctors_gof[doctors_gof$Model != "One rate ratio", ]
> ```
>
> The [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) has one parameter for each of the 10 groups, so the number of degrees of freedom of the [deviance test](../chapters/multiple-logistic-regression.llms.md#def-deviance-test) is 10 minus the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). If a model is right, both [statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) have approximately a [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) with that number of degrees of freedom, and a large value suggests that the model is wrong.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(
> >   doctors_gof,
> >   digits = c(0, 0, 2, 0, 3),
> >   col.names = c("Model", "Statistic", "Value", "Degrees of freedom", "p-value")
> > )
> > ```
> >
> > | Model                     | Statistic | Value | Degrees of freedom | p-value |
> > |:--------------------------|:----------|------:|-------------------:|--------:|
> > | One rate ratio            | Deviance  | 12.13 |                  4 |   0.016 |
> > | One rate ratio            | Pearson   | 11.16 |                  4 |   0.025 |
> > | Rate ratio depends on age | Deviance  |  1.64 |                  5 |   0.897 |
> > | Rate ratio depends on age | Pearson   |  1.55 |                  5 |   0.907 |
> >
> > Table 6.1: Values of two goodness-of-fit [statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) for two models of the British doctors [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)
>
> In [Table 6.1](#tbl-doctors-gof), the model with one [rate ratio](#def-rate-ratio-patterns) for smoking does not fit well (p = 0.016 for the deviance). The model in which the rate ratio depends on age fits better with one parameter fewer (p = 0.9). [Figure 6.5](#fig-doctors-gof) shows where the first model fails: among non-smokers, it expects too many deaths at the youngest ages and too few at the oldest.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > doctors_residuals <- bind_rows(
> >   mutate(
> >     doctors,
> >     model = "One rate ratio",
> >     r = residuals(doctors_adjusted, type = "pearson")
> >   ),
> >   mutate(
> >     doctors,
> >     model = "Rate ratio depends on age",
> >     r = residuals(doctors_interaction, type = "pearson")
> >   )
> > )
> > ggplot(doctors_residuals) +
> >   aes(x = age_group, y = r, color = smoking, shape = smoking) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_point(size = 2.5) +
> >   facet_wrap(~model) +
> >   labs(x = "Age (years)", y = "Pearson residual", color = NULL, shape = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Pearson residuals by age group, in one panel for each model, with separate symbols for smokers and non-smokers. In the panel for one rate ratio, the non-smokers' residuals rise from about -1.8 at ages 35 to 44 to about 2.0 at ages 75 to 84, and the smokers' residuals fall from about 0.9 to -0.9. In the panel where the rate ratio depends on age, all residuals are between -1 and 1.](count-regression_files/figure-html/unnamed-chunk-50-1.png)](count-regression_files/figure-html/unnamed-chunk-50-1.png "Figure 6.5: Pearson residuals of two models of the British doctors data")
> >
> > Figure 6.5: [Pearson residuals](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) of two models of the British doctors [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

> **NOTE:**
>
> *Remark 6.3* (These tests need large enough fitted counts).
>
> Show R code
>
> ``` downlit
> smallest_one <- min(fitted(doctors_adjusted))
> smallest_age <- min(fitted(doctors_interaction))
> needles_small <- sum(fitted(glm1) < 1)
> ```
>
> The [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) of the two [statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) in [Table 6.1](#tbl-doctors-gof) is an approximation, so their [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) are approximate too. The approximation is likely to be poor if [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [counts](https://morrison-lab.github.io/sds/data.html#def-count) are less than 1 [\[1, p. 163\]](#ref-dobson4e). In the British doctors [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the smallest fitted count is 6.8 deaths in the model with one [rate ratio](#def-rate-ratio-patterns), and 3.4 in the other. Both are well over 1. A stricter guideline asks for [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) counts of at least 3 in every group [\[6, p. 277\]](#ref-dunn2018generalized), and one group has only 2 deaths, so we read these p-values as rough ones. In the needle-sharing model, 46 of the 109 participants have a fitted count under 1, because each [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) there is one person and not a group. So we do not read a p-value from the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of that model. Its [Pearson residuals](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) in [Example 6.4](#exm-needle-sharing-dx) still show that it fits badly.

# 7 More on count regression

- <https://bookdown.org/roback/bookdown-BeyondMLR/ch-poissonreg.html>

# Exercises

> **NOTE:**
>
> **Exercise 7.1 (Interpreting Poisson regression coefficients)** (adapted from Dunn and Smyth [\[6\]](#ref-dunn2018generalized), Chapter 5, and Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 9)
>
> Consider a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) log-linear model for the expected number of events $\mu_i$:
>
> $${\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} = \beta_0 + \beta_1 x_i,
> \tag{7.1}$$
>
> where $x_i$ is a [binary indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) ($x_i = 0$ or $x_i = 1$).
>
> Express $\mu_i$ as a function of $x_i$.

> **NOTE:**
>
> *Solution*. The [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is inverted by the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function):
>
> $$\begin{aligned}
> \mu_i
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(the exponential function undoes the log)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}
> && \text{(substitute the model for the log mean)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\beta_1 x_i\right\}\mathclose{}}
> && \text{(the exponential of a sum is a product)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot ({\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}})^{x_i}
> && \text{(the exponential of a product is a power)}
> \end{aligned}
> \tag{7.2}$$
>
> Write $\mu_0$ and $\mu_1$ for the [expected count](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) when $x_i = 0$ and when $x_i = 1$. Substituting each value into [Equation 7.2](#eq-prac-glm-interp-mean) gives:
>
> $$\begin{aligned}
> \mu_0
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot ({\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}})^0
> \\ &\quad \text{(set } x_i = 0 \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> \\ &\quad \text{(any number to the power 0 is 1)}
> \\
> \mu_1
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot ({\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}})^1
> \\ &\quad \text{(set } x_i = 1 \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> \\ &\quad \text{(the product of exponentials is the exponential of a sum)}
> \end{aligned}
> \tag{7.3}$$

> **NOTE:**
>
> **Exercise 7.2 (Interpreting the exponentiated intercept of a Poisson regression)** Use the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) log-linear model of [Equation 7.1](#eq-prac-glm-interp-model) from [Exercise 7.1](#exr-prac-glm-interp).
>
> Interpret ${\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$.

> **NOTE:**
>
> *Solution*. By [Equation 7.3](#eq-prac-glm-interp-means), ${\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$ is the [expected count](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) $\mu_0$ when $x_i = 0$. So ${\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$ is the expected number of events in the [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level).

> **NOTE:**
>
> **Exercise 7.3 (Interpreting the exponentiated slope of a Poisson regression)** Use the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) log-linear model of [Equation 7.1](#eq-prac-glm-interp-model) from [Exercise 7.1](#exr-prac-glm-interp).
>
> Interpret ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$.

> **NOTE:**
>
> *Solution*. Divide the [expected count](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) at $x_i = 1$ by the expected count at $x_i = 0$:
>
> $$\begin{aligned}
> \frac{\mu_1}{\mu_0}
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}}
> && \text{(substitute the two expected counts)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}}
> && \text{(the exponential of a sum is a product)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}
> && \text{(divide top and bottom by } {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{7.4}$$
>
> So ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ is the **[rate ratio](../chapters/study-designs.llms.md#def-rate-ratio)** (or count ratio): the multiplicative factor by which the expected count changes when $x_i$ increases from 0 to 1.
>
> If $\beta_1 > 0$, the group with $x_i = 1$ has a higher expected count.

> **NOTE:**
>
> **Exercise 7.4 (Estimated mean counts from a Poisson regression)** Use the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) log-linear model of [Equation 7.1](#eq-prac-glm-interp-model) from [Exercise 7.1](#exr-prac-glm-interp). Suppose the estimated coefficients are $\hat{\beta}_{0} = 1.2$ and $\hat{\beta}_{1} = 0.5$.
>
> Compute the estimated mean event count at each value of the binary indicator $x_i$.

> **NOTE:**
>
> *Solution*. Substitute the estimated coefficients into [Equation 7.3](#eq-prac-glm-interp-means):
>
> $$\begin{aligned}
> \hat{\mu}_0
> &= {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{0}\right\}\mathclose{}}
> && \text{(mean count at } x_i = 0 \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{1.2\right\}\mathclose{}}
> && \text{(substitute } \hat{\beta}_{0} = 1.2 \text{)}
> \\
> &\approx 3.32
> && \text{(evaluate the exponential)}
> \\
> \hat{\mu}_1
> &= {\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{0} + \hat{\beta}_{1}\right\}\mathclose{}}
> && \text{(mean count at } x_i = 1 \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{1.2 + 0.5\right\}\mathclose{}}
> && \text{(substitute the estimated coefficients)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{1.7\right\}\mathclose{}}
> && \text{(add the exponents)}
> \\
> &\approx 5.47
> && \text{(evaluate the exponential)}
> \end{aligned}
> \tag{7.5}$$
>
> The estimated rate ratio is ${\operatorname{exp}\mathopen{}\left\{0.5\right\}\mathclose{}} \approx 1.65$, meaning the group with $x_i = 1$ has about 65% more events on average.

> **NOTE:**
>
> **Exercise 7.5 (Score equations for a Poisson GLM)** (adapted from Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 4, and Dunn and Smyth [\[6\]](#ref-dunn2018generalized), Chapter 4)
>
> Consider the Poisson log-linear model ${\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} = \beta_0 + \beta_1 x_i$, with $Y_i \mid x_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Pois}(\mu_i)$.
>
> Derive the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell(\beta_0, \beta_1; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.

> **NOTE:**
>
> *Solution*. Observations are independent, so the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is the sum of the log [probability mass functions](https://morrison-lab.github.io/pds/random-variables.html#def-pmf):
>
> $$\begin{aligned}
> \ell(\beta_0, \beta_1; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= {\sum_{i=1}^{n} \mathopen{}\left(y_i {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(sum of Poisson log pmfs)}
> \\
> &= {\sum_{i=1}^{n} \mathopen{}\left(y_i {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i\right)\mathclose{}} - {\sum_{i=1}^{n} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(split the sum)}
> \\
> &= {\sum_{i=1}^{n} \mathopen{}\left(y_i (\beta_0 + \beta_1 x_i) - {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}\right)\mathclose{}} - {\sum_{i=1}^{n} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(substitute the model for } {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} \text{ and } \mu_i \text{)}
> \end{aligned}
> \tag{7.6}$$
>
> The last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) does not depend on the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so it drops out of the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative).

> **NOTE:**
>
> **Exercise 7.6 (Score equations of a Poisson regression)** Consider the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell(\beta_0, \beta_1; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ of [Exercise 7.5](#exr-prac-glm-score).
>
> Derive the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) $\frac{\partial}{\partial \beta_0}\ell= 0$ and $\frac{\partial}{\partial \beta_1}\ell= 0$.

> **NOTE:**
>
> *Solution*. Let $x_{i0} = 1$ and $x_{i1} = x_i$, so that ${\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} = \beta_0 x_{i0} + \beta_1 x_{i1}$. The [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) gives the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of each mean with respect to each coefficient:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_j}\mu_i
> &= \frac{\partial}{\partial \beta_j}{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}
> && \text{(substitute the model for } \mu_i \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}} \cdot x_{ij}
> && \text{(chain rule: the inner derivative is } x_{ij} \text{)}
> \\
> &= \mu_i x_{ij}
> && \text{(the exponential is } \mu_i \text{)}
> \end{aligned}
> \tag{7.7}$$
>
> Apply the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) to the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) with [Equation 7.7](#eq-prac-glm-score-dmean):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_j}\ell
> &= \sum_{i=1}^{n} \mathopen{}\left[\frac{y_i}{\mu_i} - 1\right]\mathclose{} \frac{\partial}{\partial \beta_j}\mu_i
> \\ &\quad \text{(differentiate } y_i {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i \text{ with respect to } \mu_i \text{)}
> \\
> &= \sum_{i=1}^{n} \mathopen{}\left[\frac{y_i}{\mu_i} - 1\right]\mathclose{} \mu_i x_{ij}
> \\ &\quad \text{(substitute the derivative of the mean)}
> \\
> &= \sum_{i=1}^{n} (y_i - \mu_i) x_{ij}
> \\ &\quad \text{(distribute } \mu_i \text{ over the parenthesis)}
> \end{aligned}
> \tag{7.8}$$
>
> Setting [Equation 7.8](#eq-prac-glm-score-derivative) to zero for $j = 0$ and $j = 1$ gives the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_0}\ell
> &= \sum_{i=1}^{n} (y_i - \mu_i)
> && \text{(set } j = 0 \text{, where } x_{i0} = 1 \text{)}
> \\
> 0
> &= \sum_{i=1}^{n} (y_i - \mu_i)
> && \text{(set the score to zero)}
> \\
> \frac{\partial}{\partial \beta_1}\ell
> &= \sum_{i=1}^{n} x_i (y_i - \mu_i)
> && \text{(set } j = 1 \text{, where } x_{i1} = x_i \text{)}
> \\
> 0
> &= \sum_{i=1}^{n} x_i (y_i - \mu_i)
> && \text{(set the score to zero)}
> \end{aligned}
> \tag{7.9}$$

> **NOTE:**
>
> **Exercise 7.7 (Interpreting the Poisson regression score equations)** Consider the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) of [Equation 7.9](#eq-prac-glm-score-equations) from [Exercise 7.6](#exr-prac-glm-score-equations).
>
> State the condition that the score equations imply on the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}_i$.

> **NOTE:**
>
> *Solution*. These equations hold at the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, where $\mu_i$ takes its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}_i \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{0} + \hat{\beta}_{1} x_i\right\}\mathclose{}}$.
>
> The first equation says $\sum_{i=1}^{n} y_i = \sum_{i=1}^{n} \hat{\mu}_i$: the total fitted count equals the total observed count.
>
> The second equation says $\sum_{i=1}^{n} x_i y_i = \sum_{i=1}^{n} x_i \hat{\mu}_i$: the fitted counts are balanced against observed counts, weighted by $x_i$.
>
> More generally, these [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) say that the **[residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted)** $(y_i - \hat{\mu}_i)$ are [orthogonal](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthogonal-vectors) to each predictor column: for each predictor $j$, the residual vector $(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}})$ satisfies
>
> $${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}}) = 0,
> \tag{7.10}$$
>
> where $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j \stackrel{\text{def}}{=}{(x_{1j}, \ldots, x_{nj})}^{\top} \in \mathbb{R}^n$ is the column of $j$-th predictor values across observations. This system of equations is the GLM analogue of the [OLS](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations).

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[3\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[4\]

R. McElreath, *Statistical rethinking : A Bayesian course with examples in R and Stan*, Second edition. in Chapman & hall/CRC texts in statistical science series. Boca Raton, FL: CRC Press, 2020.

\[5\]

R. McElreath, “Statistical rethinking 2026.” Lecture videos, YouTube, 2026. Available: <https://github.com/rmcelreath/stat_rethinking_2026>

\[6\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[7\]

Wikipedia contributors, “Poisson regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Poisson_regression>

\[8\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[9\]

J. I. Tsui, E. Vittinghoff, J. A. Hahn, J. L. Evans, P. J. Davidson, and K. Page, “Risk behaviors after hepatitis C virus seroconversion in young injection drug users in San Francisco,” *Drug and Alcohol Dependence*, vol. 105, no. 1–2, pp. 160–163, 2009, doi: [10.1016/j.drugalcdep.2009.05.022](https://doi.org/10.1016/j.drugalcdep.2009.05.022).

\[10\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[11\]

A. Gelman and H. Stern, “The difference between ‘significant’ and ‘not significant’ is not itself statistically significant,” *The American Statistician*, vol. 60, no. 4, pp. 328–331, 2006, doi: [10.1198/000313006X152649](https://doi.org/10.1198/000313006X152649).

\[12\]

Wikipedia contributors, “Binomial test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Binomial_test>

\[13\]

“Sign function — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/sign_function>

\[14\]

Wikipedia contributors, “Sign function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Sign_function>

Back to top
