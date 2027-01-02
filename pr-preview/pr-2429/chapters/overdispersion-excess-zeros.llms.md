# Overdispersion and Excess Zeros

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Count models beyond Poisson regression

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

A [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) sets the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [count](https://morrison-lab.github.io/sds/data.html#def-count) equal to its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation). [Observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) counts often vary more than that [\[1, p. 51\]](#ref-dobson4e). A large share of them can also be zero [\[2, p. 318\]](#ref-vittinghoff2e), which can be more zeros than a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) allows. The models on this page relax one or both of those assumptions.

> **NOTE:**
>
> From the [Models for Count Outcomes](../chapters/count-regression.llms.md) chapter:
>
> - the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) and its [exposure offset](../chapters/count-regression.llms.md#eq-pois-offset)
> - the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing), which the later examples use

This content is adapted from Dobson and Barnett [\[1, Ch. 9\]](#ref-dobson4e) and Vittinghoff et al. [\[2, Ch. 8\]](#ref-vittinghoff2e).

# 1 Over-dispersion

The [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) model **forces** the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) to equal the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) (${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}$). In practice, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of [counts](https://morrison-lab.github.io/sds/data.html#def-count) is often larger than their mean. It can also be smaller, which is called underdispersion, but underdispersion is less common [\[3, p. 397\]](#ref-dunn2018generalized).

> **NOTE:**
>
> **Definition 1.1 (Overdispersion)**
>
> Let $m_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$ and $v_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$ be the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) that a model $\mathbb{P}$ for the [count](https://morrison-lab.github.io/sds/data.html#def-count) $Y$ specifies given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T=t$. For a [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg), $v_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = m_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$. Let $\mathbb{P}$ specify the conditional mean of $Y$ correctly, so that $m_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}$ for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $t$. Then $Y$ is **overdispersed** relative to $\mathbb{P}$ if its conditional variance exceeds the one $\mathbb{P}$ specifies at some covariate pattern and exposure:
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} > v_{\mathbb{P}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \tag{1.1}$$

> **NOTE:**
>
> *Remark 1.1* (Why the model must specify the mean correctly). The same-mean requirement is what makes this a statement about dispersion: without it, the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) would look [overdispersed](#def-overdispersion) relative to any model that simply understates the mean. In practice we detect overdispersion by comparing the conditional empirical variance in a dataset against $v_{\hat{\mathbb{P}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$, the variance a *fitted* model predicts.

In Poisson regression, unmodeled heterogeneity, clustering, and omitted predictors all inflate the conditional variance. Where the mean model remains correct, that inflation is overdispersion in the sense of [Definition 1.1](#def-overdispersion). An omitted predictor may instead — or additionally — misspecify the mean, and to whatever extent it does, the model is failing the correct-mean requirement [Definition 1.1](#def-overdispersion) imposes, which is a different problem requiring a different remedy. When overdispersion is present but ignored, the point estimates $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ remain consistent, but the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) produced by standard [maximum likelihood estimation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) are underestimated. So [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are too narrow, and hypothesis tests give too many [false positives](https://morrison-lab.github.io/sds/classification.html#def-false-positive) [\[3, p. 397\]](#ref-dunn2018generalized). The size of the error depends on how much the variance exceeds the mean: in [Example 1.3](#exm-quasipoisson), the estimated dispersion is 2, and the corrected standard error is 1.41 times the uncorrected one.

If [overdispersion](#def-overdispersion) is detected via [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) diagnostics (such as the deviance or [Pearson](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) $\chi^2$ statistic, divided by its residual degrees of freedom, substantially exceeding 1), practitioners can address it by incorporating missing predictors, using [quasipoisson](#def-quasipoisson) [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimate) or [robust standard errors](#def-robust-se), or fitting a [negative binomial regression model](#def-nb-reg).

When the [counts](https://morrison-lab.github.io/sds/data.html#def-count) are very small, overdispersion can be hard to detect with these two [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic), because their large-sample approximations are then unreliable [\[3, p. 397\]](#ref-dunn2018generalized).

c.f. Dobson and Barnett [\[1\]](#ref-dobson4e) §3.2.1, 7.7, 9.8; Vittinghoff et al. [\[2\]](#ref-vittinghoff2e) §8.1.5; and <https://en.wikipedia.org/wiki/Overdispersion>.

> **NOTE:**
>
> [Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) is named after the (inverse) [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function). [Poisson regression](../chapters/count-regression.llms.md#def-poisson-reg) is named after the [outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution). Each name identifies a part of the model that the analyst has to choose.
>
> - **Binary outcomes:** for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), the outcome distribution must be [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) (or [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial)). The link function can be the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn), the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) function, the [identity function](https://en.wikipedia.org/wiki/Identity_function), the probit function, or something more unusual.
> - **Counts:** for a [count](https://morrison-lab.github.io/sds/data.html#def-count), the outcome distribution can be [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson), [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb), or something else. The link function is often the log for [Poisson models](../chapters/count-regression.llms.md#def-poisson-reg) [\[3, p. 411\]](#ref-dunn2018generalized), and almost always the log for [negative binomial models](#def-nb-reg) [\[3, p. 401\]](#ref-dunn2018generalized). With the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function), [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) have multiplicative effects on the [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate).

## 1.1 Negative binomial models

There are alternatives to the [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) when [overdispersion](#def-overdispersion) is present. Most notably, the [negative binomial model](https://morrison-lab.github.io/pds/mixture-distributions.html#sec-nb-dist).

Diagnostics that reveal [overdispersion](#def-overdispersion) are telling us that the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) violate the standard [Poisson](../chapters/count-regression.llms.md#def-poisson-reg) assumption:

$${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} \tag{1.2}$$

Ignoring that violation leads to artificially narrow [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) and inflated type I error rates. The [negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) serves as a natural generalization of the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) for [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). It introduces an overdispersion parameter $\rho$ that allows the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) to exceed the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation):

$${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} = \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) + \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)^2}{\rho} \tag{1.3}$$

We still model $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ as before, which preserves the [rate-ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) interpretation of the [regression coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> **Definition 1.2 (Negative binomial regression model)**
>
> A **negative binomial regression model** for a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ with covariate vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and exposure magnitude $T$ assumes that, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, $Y$ has a [negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) with the same [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) as the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) [\[4\]](#ref-wikipedia_negative_binomial_regression), [\[5\]](#ref-wiktionary_model),
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}} = \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \stackrel{\text{def}}{=}t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} \tag{1.4}$$
>
> and with variance
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} = \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) + \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)^2}{\rho} \tag{1.5}$$
>
> for an overdispersion parameter $\rho > 0$ that does not depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ or $t$.

> **NOTE:**
>
> **Example 1.1 (Negative binomial variance)**
>
> Suppose a negative binomial regression model ([Definition 1.2](#def-nb-reg)) has $\rho = 2$, and that at some covariate pattern and exposure the mean [count](https://morrison-lab.github.io/sds/data.html#def-count) is $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = 4$. By [Equation 1.5](#eq-nb-reg-var):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> &= 4 + \frac{4^2}{2}
> && \text{(substitute } \mu= 4 \text{ and } \rho = 2 \text{)} \\
> &= 4 + 8
> && \text{(square and divide)} \\
> &= 12
> && \text{(add)}
> \end{aligned}
> \tag{1.6}$$
>
> A Poisson regression model with the same mean would specify variance $4$, so this negative binomial model allows three times as much variance at this mean. At a covariate pattern with mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = 1$, the same model gives variance $1 + 1^2 / 2 = 1.5$, only $1.5$ times the Poisson variance: the extra variance $\mu^2 / \rho$ grows faster than the mean, so negative binomial overdispersion is largest where counts are large. As $\rho \to \infty$, $\mu^2 / \rho \to 0$ and the variance approaches the Poisson variance $\mu$.

The [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Equation 1.5](#eq-nb-reg-var) arises naturally when each [count](https://morrison-lab.github.io/sds/data.html#def-count) is [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) but its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) varies randomly between [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), for example because of unmeasured heterogeneity. If the varying mean has a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma), the count has [exactly a negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#thm-nb-gamma-mixture). If the varying mean has any other [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with the same mean and variance, the count keeps the same mean and variance, but not the same distribution. So the mean and variance of the count depend only on the mean and variance of the varying mean:

> **NOTE:**
>
> **Theorem 1.1 (Moments of a Poisson mixture)** Let $\Lambda$ be a positive [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with mean $\mu$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\mu^2 / \rho$, for constants $\mu> 0$ and $\rho > 0$, and suppose that, given $\Lambda$, $Y$ has a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with mean $\Lambda$: $Y\mid\Lambda \sim \operatorname{Pois}(\Lambda)$. Then:
>
> $${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \mu,
> \qquad
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = \mu+ \frac{\mu^2}{\rho}
> \tag{1.7}$$
>
> which are the mean and the variance [Equation 1.5](#eq-nb-reg-var) that a negative binomial regression model ([Definition 1.2](#def-nb-reg)) specifies for a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and exposure with mean $\mu$.

> **NOTE:**
>
> *Proof*. A Poisson distribution’s mean and variance both equal its mean parameter, so ${{\mathbb{E}\mathopen{}\left[Y \mid\Lambda\right]\mathclose{}}} = \Lambda$ and ${{\operatorname{Var}\mathopen{}\left(Y \mid\Lambda\right)\mathclose{}}} = \Lambda$. By the [law of total expectation](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid\Lambda\right]\mathclose{}}}\right]\mathclose{}}
> && \text{(law of total expectation)} \\
> &= {\mathbb{E}\mathopen{}\left[\Lambda\right]\mathclose{}}
> && \text{(Poisson mean)} \\
> &= \mu
> && \text{(mean of } \Lambda \text{)}
> \end{aligned}
> \tag{1.8}$$
>
> By the [law of total variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid\Lambda\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\Lambda\right]\mathclose{}}}\right)\mathclose{}}
> && \text{(law of total variance)} \\
> &= {\mathbb{E}\mathopen{}\left[\Lambda\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\Lambda\right)\mathclose{}}
> && \text{(Poisson mean and variance)} \\
> &= \mu+ \frac{\mu^2}{\rho}
> && \text{(moments of } \Lambda \text{)}
> \end{aligned}
> \tag{1.9}$$

> **NOTE:**
>
> **Example 1.2 (Simulating a Poisson mixture)**
>
> In [Example 1.1](#exm-nb-reg), $\mu= 4$ and $\rho = 2$. By [Theorem 1.1](#thm-nb-mixture-moments), any positive $\Lambda$ with mean $4$ and variance $4^2 / 2 = 8$ mixes Poisson counts into counts with mean $4$ and variance $4 + 8 = 12$, matching [Example 1.1](#exm-nb-reg). The first term, $4$, is the Poisson variation around each $\Lambda$. The second term, $8$, is the variation of $\Lambda$ itself.
>
> We can check this result by simulation, drawing $\Lambda$ from a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with mean $4$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $8$ and then drawing $Y$ given $\Lambda$:
>
> Show R code
>
> ``` downlit
> set.seed(1)
> nb_lambda <- rgamma(1e6, shape = 2, rate = 0.5)
> c(mean = mean(nb_lambda), var = var(nb_lambda))
> #>    mean     var 
> #> 3.99669 7.99230
> nb_y <- rpois(1e6, nb_lambda)
> c(mean = mean(nb_y), var = var(nb_y))
> #>     mean      var 
> #>  3.99456 11.96287
> ```
>
> The simulated $\Lambda$ values have sample mean about $4$ and variance about $8$, and the simulated counts have sample mean about $4$ and variance about $12$, three times the variance of Poisson counts with the same mean.

## 1.2 Example: needle-sharing model extensions

We return to the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing), and prepare its [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the same way:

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

remove singleton observation with sex == Trans

``` downlit
needles <- needles |> filter(sex != "Trans")
```

The [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) and its predicted [counts](https://morrison-lab.github.io/sds/data.html#def-count) are also the same as before:

Show R code

``` downlit
glm1 <- glm(
  formula = shared_syr ~ homeless +
    age + sex + ethn + polydrug + hivstat + sexabuse + hplsns,
  family = stats::poisson,
  data = needles
)
```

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

To evaluate whether [overdispersion](#def-overdispersion) distorts inference in the needle-sharing dataset, we fit a [negative binomial regression model](#def-nb-reg) with the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) as the baseline [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg), and compare its coefficient [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) against that [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg).

Show R code

``` downlit
# fit the negative binomial model by direct maximum likelihood,
# with the same covariates as the Poisson model `glm1`
glm1_nb <- glmmTMB::glmmTMB(
  formula = shared_syr ~ homeless +
    age + sex + ethn + polydrug + hivstat + sexabuse + hplsns,
  family = glmmTMB::nbinom2,
  data = needles
)
```

We fit this model with [`glmmTMB::glmmTMB()`](https://rdrr.io/pkg/glmmTMB/man/glmmTMB.html) [\[6\]](#ref-brooks2017glmmTMB), which maximizes the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) over the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and $\rho$ jointly. [`MASS::glm.nb()`](https://rdrr.io/pkg/MASS/man/glm.nb.html) [\[7\]](#ref-venables2002modern) instead alternates between [iteratively reweighted least squares](../chapters/fitting-logistic-regression-models.llms.md#def-irls) for the coefficients and a separate fit of $\rho$. On these data the [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of alternating fits does not [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence). `glm.nb()` warns “alternation limit reached”, and on some platforms it stops with an R error instead. The `nbinom2` family in `glmmTMB` has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\mu + \mu^2 / \rho$, matching [Equation 1.5](#eq-nb-reg-var), and `sigma(glm1_nb)` returns $\hat{\rho}$.

[Table 1.1](#tbl-needles-nb) gives the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # show the log-mean coefficients, on the same scale as the comparison table
> glm1_nb |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter                        | Log-Mean |  SE  |     95% CI     |   z   |   p   |
> |:---------------------------------|:--------:|:----:|:--------------:|:-----:|:-----:|
> | (Intercept)                      |   3.52   | 3.18 | (-2.71, 9.76)  | 1.11  | 0.268 |
> | homeless \[homeless\]            |   2.02   | 0.90 |  (0.25, 3.79)  | 2.24  | 0.025 |
> | age                              |  -0.09   | 0.06 | (-0.20, 0.03)  | -1.44 | 0.151 |
> | sex \[F\]                        |  -0.35   | 1.16 | (-2.62, 1.92)  | -0.30 | 0.762 |
> | ethn \[AA\]                      |   0.27   | 1.15 | (-1.98, 2.52)  | 0.24  | 0.814 |
> | ethn \[Hispanic\]                |   2.41   | 2.15 | (-1.80, 6.62)  | 1.12  | 0.262 |
> | ethn \[Other\]                   |  -1.94   | 2.11 | (-6.07, 2.20)  | -0.92 | 0.359 |
> | polydrug \[multiple drugs used\] |  -3.77   | 1.79 | (-7.28, -0.26) | -2.11 | 0.035 |
> | hivstat \[HIV+\]                 |  -2.67   | 1.74 | (-6.09, 0.75)  | -1.53 | 0.126 |
> | sexabuse \[yes\]                 |  -2.13   | 1.33 | (-4.74, 0.47)  | -1.61 | 0.108 |
> | hplsns                           |  -0.01   | 0.10 | (-0.20, 0.18)  | -0.10 | 0.918 |
>
> \# Fixed Effects {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter   | Coefficient |    95% CI    |
> |:------------|:-----------:|:------------:|
> | (Intercept) |    0.09     | (0.05, 0.15) |
>
> \# Dispersion {.caption-top .table .table-sm .table-striped .small}
>
> Table 1.1: [Negative binomial regression model](#def-nb-reg) of the number of shared syringes in the past 30 days, in the needle-sharing study [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e), with untransformed [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

Evaluating the estimated parameters across models reveals how accounting for overdispersion affects inference. The coefficient for homelessness, the exposure of interest, changes little between the [Poisson](../chapters/count-regression.llms.md#def-poisson-reg) and [negative binomial models](#def-nb-reg), while several adjustment [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) shift substantially, and some change sign. The [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) standard errors are several times the Poisson standard errors, reflecting the excess variability of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

[Table 1.2](#tbl-compare-poisson-nb) puts the two sets of [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) side by side.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> tibble(
>   Parameter = names(coef(glm1)),
>   `Poisson Coef` = coef(glm1),
>   `Poisson SE` = summary(glm1)$coefficients[, "Std. Error"],
>   `NB Coef` = glmmTMB::fixef(glm1_nb)$cond,
>   `NB SE` = summary(glm1_nb)$coefficients$cond[, "Std. Error"]
> ) |>
>   pander::pander()
> ```
>
> |          Parameter          | Poisson Coef | Poisson SE | NB Coef  |  NB SE  |
> |:---------------------------:|:------------:|:----------:|:--------:|:-------:|
> |         (Intercept)         |    1.306     |   0.3649   |  3.523   |  3.182  |
> |      homelesshomeless       |    1.799     |   0.1676   |  2.022   | 0.9025  |
> |             age             |   -0.0436    |  0.009183  | -0.0859  | 0.05984 |
> |            sexF             |    0.8835    |   0.1479   | -0.3503  |  1.156  |
> |           ethnAA            |    0.9525    |   0.1858   |  0.2699  |  1.149  |
> |        ethnHispanic         |    0.5775    |   0.3183   |  2.409   |  2.148  |
> |          ethnOther          |   0.03598    |   0.3933   |  -1.936  |  2.111  |
> | polydrugmultiple drugs used |    -1.676    |   0.3062   |  -3.773  |  1.792  |
> |         hivstatHIV+         |    -2.179    |   0.4617   |  -2.669  |  1.745  |
> |         sexabuseyes         |    -1.474    |   0.3132   |  -2.135  |  1.328  |
> |           hplsns            |   -0.03147   |  0.01423   | -0.01003 | 0.0979  |
>
> Table 1.2: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) (Coef) and [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) (SE) of the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) and the [negative binomial regression model](#def-nb-reg) (NB) of the number of shared syringes in the needle-sharing study.

[Figure 1.1](#fig-needles-pois-nb) shows what the larger [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) mean for the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) curves. Both models use the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), but the [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) bands are much wider, because that model allows for the extra variation in the [counts](https://morrison-lab.github.io/sds/data.html#def-count).

Show R code

``` downlit
nb_link <- predict(
  glm1_nb,
  newdata = pred_grid,
  type = "link",
  se.fit = TRUE
)

bands_pois_nb <- dplyr::bind_rows(
  "Poisson" = pred_grid,
  "Negative binomial" = pred_grid |>
    dplyr::mutate(
      shared_syr = exp(nb_link$fit),
      lower = exp(nb_link$fit - 1.96 * nb_link$se.fit),
      upper = exp(nb_link$fit + 1.96 * nb_link$se.fit)
    ),
  .id = "model"
) |>
  dplyr::mutate(model = factor(model, c("Poisson", "Negative binomial")))
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(bands_pois_nb) +
>   aes(x = age, y = shared_syr) +
>   geom_ribbon(
>     aes(ymin = lower, ymax = upper, fill = homeless),
>     alpha = 0.2
>   ) +
>   geom_line(aes(colour = homeless), linewidth = 1) +
>   facet_wrap(~model) +
>   scale_y_continuous(
>     transform = "pseudo_log",
>     breaks = c(0, 1, 3, 10, 30, 100, 300, 1000)
>   ) +
>   labs(
>     x = "Age at first interview (years)",
>     y = "Expected shared syringes (30 days)",
>     colour = "Housing status",
>     fill = "Housing status"
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Two panels of expected shared syringes against age, by housing status. In both, the curves fall with age and the homeless curve is higher. The Poisson bands are narrow and do not overlap. The negative binomial bands are much wider and overlap at every age.](overdispersion-excess-zeros_files/figure-html/needles-pois-nb-bands-1.png)](overdispersion-excess-zeros_files/figure-html/needles-pois-nb-bands-1.png "Figure 1.1: Expected needle sharing by age and housing status in the Poisson and negative binomial models, with pointwise 95% confidence bands. The other categorical covariates are at their reference levels, and the hopelessness score is at its median. The vertical axis is close to a log scale, because the tops of the bands go from under 1 to over 1,000.")
>
> Figure 1.1: [Expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) needle sharing by age and housing status in the [Poisson](../chapters/count-regression.llms.md#def-poisson-reg) and [negative binomial models](#def-nb-reg), with pointwise 95% [confidence](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) bands. The other [categorical covariates](https://morrison-lab.github.io/sds/data.html#def-categorical-var) are at their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level), and the hopelessness score is at its [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median). The vertical axis is close to a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) scale, because the tops of the bands go from under 1 to over 1,000.

## 1.3 Quasipoisson regression

> **NOTE:**
>
> **Definition 1.3 (Pearson dispersion estimate)**
>
> The **Pearson dispersion estimate** of a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) with an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and $p$ [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), is its [Pearson](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) $\chi^2$ statistic divided by the number of observations minus $p + 1$, the number of coefficients that it [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\hat{\theta}\stackrel{\text{def}}{=}\frac{1}{n- (p + 1)} \sum_{i=1}^n\frac{{\mathopen{}\left(y_i - \hat{\mu}_i\right)\mathclose{}}^2}{\hat{\mu}_i}
> \tag{1.10}$$

> **NOTE:**
>
> **Definition 1.4 (Quasipoisson regression)**
>
> **Quasipoisson regression** uses the [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) = t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ of a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg), and assumes that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$:
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} = \theta\, \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \tag{1.11}$$
>
> It does not assume a complete [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for $Y$. It [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ with the Poisson regression estimate $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, and $\theta$ with the [Pearson dispersion estimate](#def-pearson-dispersion) $\hat{\theta}$. The quasipoisson [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of each $\hat{\beta}_j$ is the Poisson regression standard error multiplied by $\sqrt{\hat{\theta}}$.

> **NOTE:**
>
> **Example 1.3 (Quasipoisson standard errors)**
>
> Suppose a Poisson regression model with an intercept and $p = 2$ covariates is fit to $n= 50$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), the Pearson $\chi^2$ statistic is $94$, and the Poisson regression standard error of $\hat{\beta}_1$ is $0.10$. By [Equation 1.10](#eq-quasipoisson-theta):
>
> $$\begin{aligned}
> \hat{\theta}
> &= \frac{94}{50 - (2 + 1)}
> && \text{(substitute)} \\
> &= \frac{94}{47}
> && \text{(subtract)} \\
> &= 2
> && \text{(divide)}
> \end{aligned}
> \tag{1.12}$$
>
> so the quasipoisson standard error of $\hat{\beta}_1$ is
>
> $$\begin{aligned}
> \sqrt{\hat{\theta}} \cdot 0.10
> &= \sqrt{2} \cdot 0.10
> && \text{(scale the Poisson standard error)} \\
> &\approx 0.141
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.13}$$
>
> The point estimate $\hat{\beta}_1$ does not change, but its 95% confidence interval becomes $\sqrt{2} \approx 1.41$ times as wide. If $\hat{\theta}$ had been close to $1$, the quasipoisson and Poisson standard errors would nearly agree.

Another way to handle overdispersion — rather than switching to the [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) distributional family — is the quasipoisson approach. It assumes less *model structure* than the negative binomial does: rather than committing to a complete probability distribution and estimating by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), it assumes only the mean-variance relationship ${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} = \theta\, \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$, for a [dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) $\theta$. It pairs that single assumption with a moment-based *inference method*, estimating $\theta$ from the [Pearson residuals](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm).

While point estimates for regression coefficients $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ remain identical to standard Poisson regression, their [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) are scaled by $\sqrt{\hat{\theta}}$. This approach provides valid standard errors and $p$-values when overdispersion is multiplicative. That validity comes from the assumed mean-variance relationship itself: if the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is not [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the mean, the scaled standard errors are simply wrong.

The quasipoisson approach is simpler to implement than the negative binomial model, but provides less information than a full negative binomial [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik): it does not specify a full parametric distribution for [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) or model likelihood comparisons.

See [`?quasipoisson`](https://rdrr.io/r/stats/family.html) in R for implementation details.

## 1.4 Robust standard errors

> **NOTE:**
>
> **Definition 1.5 (Sandwich variance estimator, robust variance estimator)**
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ be the $(p + 1) \times 1$ [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg), with first element 1 for the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let $\hat{\mu}_i$ be its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value), and let $\mathbf{A}$ be the [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) $\sum_{i=1}^{n} \hat{\mu}_i\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$ at the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. The **sandwich variance estimator**, or **robust variance estimator**, of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is [\[8, Sec. 4\]](#ref-zeileis2006sandwich), [\[9, for linear regression\]](#ref-wikipedia_heteroskedasticity-consistent_standard_errors):
>
> $$\underbrace{\mathop{\widehat{\operatorname{Var}}}\nolimits_R\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}_{(p + 1) \times (p + 1)}
> \stackrel{\text{def}}{=}
> \underbrace{{\mathopen{}\left(\mathbf{A}\right)\mathclose{}}^{-1}}_{(p + 1) \times (p + 1)}
> \underbrace{{\sum_{i=1}^{n} \mathopen{}\left(\mathopen{}\left(y_i- \hat{\mu}_i\right)\mathclose{}^2 \, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}\right)\mathclose{}}}_{(p + 1) \times (p + 1)}
> \underbrace{{\mathopen{}\left(\mathbf{A}\right)\mathclose{}}^{-1}}_{(p + 1) \times (p + 1)}
> \tag{1.14}$$

> **NOTE:**
>
> **Definition 1.6 (Robust standard error)**
>
> The **robust standard error** of a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_j$ is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of its diagonal element in the [sandwich variance estimate](#def-sandwich-variance) $\mathop{\widehat{\operatorname{Var}}}\nolimits_R\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}$ [\[8, Sec. 5.1\]](#ref-zeileis2006sandwich), [\[9, for linear regression\]](#ref-wikipedia_heteroskedasticity-consistent_standard_errors):
>
> $$\mathop{\widehat{\operatorname{SE}}}\nolimits_R\mathopen{}\left(\hat{\beta}_j\right)\mathclose{} \stackrel{\text{def}}{=}\sqrt{\mathopen{}\left[\mathop{\widehat{\operatorname{Var}}}\nolimits_R\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right]\mathclose{}_{jj}}
> \tag{1.15}$$

> **NOTE:**
>
> *Remark 1.2* (Robust to a wrong variance, not to a wrong mean). A [sandwich (robust) variance estimator](#def-sandwich-variance) uses the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted), but it does not require the model’s [variance function](../chapters/canonical-links.llms.md#def-variance-function) to be correct. It accumulates the squared residuals across [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) instead of scaling the variance formula the model supplied. Its validity therefore does not depend on that variance function being the right one, only on the mean model being approximately correct, and on the observations being [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Vittinghoff et al. [\[2\]](#ref-vittinghoff2e) say so for [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) \[p. 122\] and for [generalized linear models](../chapters/Intro-to-GLMs.llms.md#def-glm) \[p. 317\]. The [quasipoisson](#def-quasipoisson) scaling has no such guarantee: its single $\hat{\theta}$ is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) under the assumption of proportionality.

> **NOTE:**
>
> **Exercise 1.1 (The robust variance of a log rate ratio)** A [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) has one [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $x$. Its value is $k = 0$ in one group, and $k = 1$ in the other. Let $\hat{\beta}_1$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_1$, which is the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) of group 1 to group 0. In the group with $x= k$, let $D_k$ be the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count), which is positive, and let $S_k$ be the sum of the squared [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\mathopen{}\left(y_i- \hat{\mu}_i\right)\mathclose{}^2$.
>
> Find the [sandwich variance estimate](#def-sandwich-variance) of $\hat{\beta}_1$.

> **NOTE:**
>
> *Solution 1.1*. In the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) of [Exercise 1.1](#exr-robust-two-group), the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ is ${(1, 0)}^{\top}$ in group 0 and ${(1, 1)}^{\top}$ in group 1. The [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}_i$ add up to $D_k$ in each group, so $\mathbf{A}$ is the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) in the [two-group standard error theorem](../chapters/count-regression.llms.md#thm-pois-two-group-se), and its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is known:
>
> $$\underbrace{{\mathopen{}\left(\mathbf{A}\right)\mathclose{}}^{-1}}_{2 \times 2}
> = \frac{1}{D_0 D_1}
> \underbrace{\begin{bmatrix}
> D_1 & -D_1 \\
> -D_1 & D_0 + D_1
> \end{bmatrix}}_{2 \times 2}
> \tag{1.16}$$
>
> The middle of the sandwich has the same pattern as $\mathbf{A}$, with $S_k$ in place of $D_k$:
>
> $$\underbrace{{\sum_{i=1}^{n} \mathopen{}\left(\mathopen{}\left(y_i- \hat{\mu}_i\right)\mathclose{}^2 \, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}\right)\mathclose{}}}_{2 \times 2}
> = \underbrace{\begin{bmatrix}
> S_0 + S_1 & S_1 \\
> S_1 & S_1
> \end{bmatrix}}_{2 \times 2}
> \tag{1.17}$$
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\beta}_1$ is the lower-right element of the product. It uses the second [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) ${\mathopen{}\left(\mathbf{A}\right)\mathclose{}}^{-1}$ on both sides:
>
> $$\begin{aligned}
> \mathop{\widehat{\operatorname{Var}}}\nolimits_R\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}
> &= \frac{1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \underbrace{\begin{bmatrix} -D_1 & D_0 + D_1 \end{bmatrix}}_{1 \times 2}
> \underbrace{\begin{bmatrix}
> S_0 + S_1 & S_1 \\
> S_1 & S_1
> \end{bmatrix}}_{2 \times 2}
> \underbrace{\begin{bmatrix} -D_1 \\ D_0 + D_1 \end{bmatrix}}_{2 \times 1}
> \\ &\quad \text{(second row times middle times second column)}
> \\ &= \frac{1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \underbrace{\begin{bmatrix} -D_1 & D_0 + D_1 \end{bmatrix}}_{1 \times 2}
> \underbrace{\begin{bmatrix}
> -D_1 \mathopen{}\left(S_0 + S_1\right)\mathclose{} + \mathopen{}\left(D_0 + D_1\right)\mathclose{} S_1 \\
> -D_1 S_1 + \mathopen{}\left(D_0 + D_1\right)\mathclose{} S_1
> \end{bmatrix}}_{2 \times 1}
> \\ &\quad \text{(multiply the last two factors)}
> \\ &= \frac{1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \underbrace{\begin{bmatrix} -D_1 & D_0 + D_1 \end{bmatrix}}_{1 \times 2}
> \underbrace{\begin{bmatrix}
> -D_1 S_0 - D_1 S_1 + D_0 S_1 + D_1 S_1 \\
> -D_1 S_1 + D_0 S_1 + D_1 S_1
> \end{bmatrix}}_{2 \times 1}
> \\ &\quad \text{(distribute)}
> \\ &= \frac{1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \underbrace{\begin{bmatrix} -D_1 & D_0 + D_1 \end{bmatrix}}_{1 \times 2}
> \underbrace{\begin{bmatrix}
> D_0 S_1 - D_1 S_0 \\
> D_0 S_1
> \end{bmatrix}}_{2 \times 1}
> \\ &\quad \text{(} {-D_1 S_1} + D_1 S_1 = 0 \text{ in each row)}
> \\ &= \frac{-D_1 \mathopen{}\left(D_0 S_1 - D_1 S_0\right)\mathclose{} + \mathopen{}\left(D_0 + D_1\right)\mathclose{} D_0 S_1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \\ &\quad \text{(multiply the last two factors)}
> \\ &= \frac{-D_0 D_1 S_1 + D_1^2 S_0 + D_0^2 S_1 + D_0 D_1 S_1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \\ &\quad \text{(distribute)}
> \\ &= \frac{D_1^2 S_0 + D_0^2 S_1}{\mathopen{}\left(D_0 D_1\right)\mathclose{}^2}
> \\ &\quad \text{(} {-D_0 D_1 S_1} + D_0 D_1 S_1 = 0 \text{)}
> \\ &= \frac{D_1^2 S_0 + D_0^2 S_1}{D_0^2 D_1^2}
> \\ &\quad \text{(square each factor)}
> \\ &= \frac{D_1^2 S_0}{D_0^2 D_1^2} + \frac{D_0^2 S_1}{D_0^2 D_1^2}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{S_0}{D_0^2} + \frac{S_1}{D_1^2}
> \\ &\quad \text{(divide out the shared factor in each fraction)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Theorem 1.2 (The robust variance of a two-group log rate ratio is a sum of one term per group)** A [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) has one [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $x$. Its value is $k = 0$ in one group, and $k = 1$ in the other. Let $\hat{\beta}_1$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_1$, which is the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) of group 1 to group 0. In the group with $x= k$, let $D_k$ be the positive [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count), and let $S_k$ be the sum of the squared [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\mathopen{}\left(y_i- \hat{\mu}_i\right)\mathclose{}^2$. The [robust variance estimate](#def-sandwich-variance) of the log rate ratio $\hat{\beta}_1$ is a sum of one term per group, $S_k$ divided by the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of $D_k$:
>
> $$\mathop{\widehat{\operatorname{Var}}}\nolimits_R\mathopen{}\left(\hat{\beta}_1\right)\mathclose{} = \frac{S_0}{D_0^2} + \frac{S_1}{D_1^2}
> \tag{1.19}$$

> **NOTE:**
>
> *Proof*. [Solution 1.1](#sol-robust-two-group) derives this result.

> **NOTE:**
>
> **Example 1.4 (A robust standard error for eight counts)** Two groups of four people have these [counts](https://morrison-lab.github.io/sds/data.html#def-count), all with the same [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> Show R code
>
> ``` downlit
> eight <- data.frame(
>   group = rep(c(0, 1), each = 4),
>   y = c(0, 0, 1, 3, 0, 1, 2, 9)
> )
> eight_sums <- eight |>
>   dplyr::mutate(.by = group, fitted = mean(y)) |>
>   dplyr::summarize(.by = group, counts = sum(y), squares = sum((y - fitted)^2))
> d_k <- eight_sums$counts
> s_k <- eight_sums$squares
> var_usual <- sum(1 / d_k)
> var_robust <- sum(s_k / d_k^2)
>
> fit_eight <- glm(y ~ group, family = stats::poisson, data = eight)
> stopifnot(
>   fit_eight$converged,
>   all.equal(var_robust, sandwich::sandwich(fit_eight)["group", "group"])
> )
> ```
>
> The [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the counts are $D_0 = 4$ and $D_1 = 12$, and the sums of squared [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) are $S_0 = 6$ and $S_1 = 50$. Both $S_k$ are larger than $D_k$, so these counts vary more than a [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) expects. By [Theorem 1.2](#thm-robust-two-group), the [robust standard error](#def-robust-se) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) is
>
> $$\sqrt{\frac{6}{4^2} + \frac{50}{12^2}} \approx 0.85
> \tag{1.20}$$
>
> The `sandwich` package gives the same value. The usual [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is $\sqrt{1 / 4 + 1 / 12} \approx 0.58$, which is smaller. [Figure 1.2](#fig-robust-two-group) shows the counts and the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of each group. The larger dot is two people with the same count.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > ggplot(eight) +
> >   aes(x = factor(group), y = y) +
> >   stat_summary(fun = mean, geom = "crossbar", width = 0.4, color = "red") +
> >   geom_count(show.legend = FALSE) +
> >   labs(x = "Group", y = "Count")
> > ```
> >
> > [![Counts for two groups of four people. Group 0 has counts 0, 0, 1 and 3, with a mean of 1. Group 1 has counts 0, 1, 2 and 9, with a mean of 3. The larger dot at count 0 in group 0 stands for two people. In group 1, one count of 9 lies far above the mean.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-6-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-6-1.png "Figure 1.2: Counts in two groups of four people, with the mean of each group as a red line")
> >
> > Figure 1.2: [Counts](https://morrison-lab.github.io/sds/data.html#def-count) in two groups of four people, with the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of each group as a red line

> **NOTE:**
>
> *Remark 1.3* (The robust and usual variances are close if the Poisson model is right). The [usual variance estimate](../chapters/count-regression.llms.md#thm-pois-two-group-se) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns), $1 / D_0 + 1 / D_1$, is what [Theorem 1.2](#thm-robust-two-group) gives if $S_k = D_k$ in both groups. A [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [count](https://morrison-lab.github.io/sds/data.html#def-count) has a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) equal to its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), so under a [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $S_k$ of the squared [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) is close to $D_k$ in a large group. If the counts are [overdispersed](#def-overdispersion), the squared residuals tend to be larger, and so is the [robust variance](#def-sandwich-variance).

> **NOTE:**
>
> **Example 1.5 (Four standard errors for homelessness)** The needle-sharing [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) and the [negative binomial model](#def-nb-reg) both [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) for homelessness, adjusted for the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). For the Poisson model, we compare the usual [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), the [quasipoisson](#def-quasipoisson) one, and the [robust](#def-robust-se) one:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > homeless <- "homelesshomeless"
> > theta_needles <- sum(residuals(glm1, type = "pearson")^2) / df.residual(glm1)
> > homeless_se <- data.frame(
> >   method = c("Poisson", "Quasipoisson", "Poisson, robust", "Negative binomial"),
> >   log_rr = c(
> >     rep(coef(glm1)[[homeless]], 3), glmmTMB::fixef(glm1_nb)$cond[[homeless]]
> >   ),
> >   se = sqrt(c(
> >     vcov(glm1)[homeless, homeless],
> >     theta_needles * vcov(glm1)[homeless, homeless],
> >     sandwich::sandwich(glm1)[homeless, homeless],
> >     vcov(glm1_nb)$cond[homeless, homeless]
> >   ))
> > )
> > homeless_se <- transform(
> >   homeless_se,
> >   rr = exp(log_rr),
> >   low = exp(log_rr - qnorm(0.975) * se),
> >   high = exp(log_rr + qnorm(0.975) * se)
> > )
> > knitr::kable(
> >   homeless_se[c("method", "se", "rr", "low", "high")],
> >   digits = c(0, 2, 1, 1, 1),
> >   col.names = c(
> >     "Method", "Standard error", "Rate ratio", "Lower limit", "Upper limit"
> >   )
> > )
> > ```
> >
> > | Method            | Standard error | Rate ratio | Lower limit | Upper limit |
> > |:------------------|---------------:|-----------:|------------:|------------:|
> > | Poisson           |           0.17 |        6.0 |         4.4 |         8.4 |
> > | Quasipoisson      |           0.66 |        6.0 |         1.6 |        22.2 |
> > | Poisson, robust   |           0.92 |        6.0 |         1.0 |        37.0 |
> > | Negative binomial |           0.90 |        7.6 |         1.3 |        44.3 |
> >
> > Table 1.3: [Standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) for homelessness, and the [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) with its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), by method
>
> In [Table 1.3](#tbl-robust-needles), the usual [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) standard error is far too small. The [robust standard error](#def-robust-se) is 5.5 times as large. It is also larger than the quasipoisson one, and close to the [negative binomial](#def-nb-reg) one. [Quasipoisson regression](#def-quasipoisson) multiplies every standard error by the same number, so it cannot show that one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) needs a larger correction than another. [Figure 1.3](#fig-robust-needles) shows the effect of the method on the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The usual Poisson confidence interval suggests that the rate ratio is known within a factor of 2, but the others are much wider, and the robust one reaches a rate ratio of 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(homeless_se) +
> >   aes(
> >     x = rr, xmin = low, xmax = high,
> >     y = factor(method, levels = rev(method))
> >   ) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_pointrange() +
> >   scale_x_log10() +
> >   labs(x = "Rate ratio for homelessness", y = NULL)
> > ```
> >
> > [![Rate ratio for homelessness with a 95% confidence interval, for four methods, on a logarithmic scale. The Poisson interval is narrow, from about 4 to 8. The quasipoisson interval runs from about 1.6 to 22. The robust interval runs from just below 1 to about 37, and the negative binomial interval from about 1.3 to 44.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-8-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-8-1.png "Figure 1.3: Rate ratio for homelessness and its 95% confidence interval, by method")
> >
> > Figure 1.3: [Rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) for homelessness and its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), by method

> **NOTE:**
>
> **Example 1.6 (The needle-sharing data do not settle whether injections belong in an offset)**
>
> An [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) for the number of injections assumes that the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) injections is 1. To check that assumption, we add log injections to the needle-sharing models as a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) and [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) its coefficient. We leave out the participant with no injections, because 0 has no [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > injection_term <- "log(nivdu)"
> > add_injections <- . ~ . + log(nivdu)
> > needles_injecting <- needles |> dplyr::filter(nivdu > 0)
> > pois_injections <- glm1 |> update(add_injections, data = needles_injecting)
> > nb_injections <- glm1_nb |> update(add_injections, data = needles_injecting)
> > stopifnot(
> >   pois_injections$converged,
> >   nb_injections$fit$convergence == 0,
> >   nb_injections$sdr$pdHess
> > )
> >
> > pois_estimates <- coef(pois_injections)
> > pois_covariance <- sandwich::sandwich(pois_injections)
> > nb_estimates <- glmmTMB::fixef(nb_injections)$cond
> > nb_covariance <- vcov(nb_injections)$cond
> > injection_estimates <- c(
> >   pois_estimates[[injection_term]],
> >   nb_estimates[[injection_term]]
> > )
> > injection_variances <- c(
> >   pois_covariance[injection_term, injection_term],
> >   nb_covariance[injection_term, injection_term]
> > )
> > injection_standard_errors <- sqrt(injection_variances)
> > model_names <- c("Poisson, robust", "Negative binomial")
> > critical_value <- qnorm(0.975)
> > injection_check <- tibble::tibble(
> >   Model = model_names,
> >   Coefficient = injection_estimates,
> >   `Standard error` = injection_standard_errors,
> >   `Lower limit` = Coefficient - critical_value * `Standard error`,
> >   `Upper limit` = Coefficient + critical_value * `Standard error`
> > )
> > knitr::kable(injection_check, digits = 2)
> > ```
> >
> > | Model             | Coefficient | Standard error | Lower limit | Upper limit |
> > |:------------------|------------:|---------------:|------------:|------------:|
> > | Poisson, robust   |        0.13 |           0.22 |        -0.3 |        0.56 |
> > | Negative binomial |        0.38 |           0.55 |        -0.7 |        1.46 |
> >
> > Table 1.4: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) injections in two models for the number of shared syringes, with its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)
>
> In [Table 1.4](#tbl-needles-offset-check), both estimates are below 1. An offset fits only if 1 is a plausible value, and the two models disagree about that:
>
> - **[Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) with [robust standard errors](#def-robust-se)**: the [interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) leaves out 1, so this model is not compatible with the offset.
> - **[Negative binomial model](#def-nb-reg)**: the interval includes 1, so this model is compatible with the offset.
>
> The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) therefore do not decide between keeping the offset and dropping it. Our reason for leaving injections out is causal: the number of injections is a [mediator](../chapters/causal-inference.llms.md#def-mediator).

> **NOTE:**
>
> *Remark 1.4* (Robust standard errors can be too small in small samples).
>
> [Robust standard errors](#def-robust-se) are not a free improvement, though. For [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), Vittinghoff et al. [\[2, p. 122\]](#ref-vittinghoff2e) report [simulations](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) in which robust standard errors can be too small in samples as large as 250 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and recommend the more conservative HC3 [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) at those sizes, which makes the squared [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of observations with high [leverage](../chapters/linear-model-diagnostics.llms.md#def-leverage) larger. The specific remedy is a linear-model construction, but the caution about small samples is worth carrying over to the sample sizes many epidemiological studies actually have.
>
> The `sandwich` package also computes a version of that estimator for [generalized linear models](../chapters/Intro-to-GLMs.llms.md#def-glm). In the needle-sharing model, which has 109 participants, it raises the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) for homelessness from 0.92 to 1.19.

## 1.5 Sample size for comparing two mean counts

> **NOTE:**
>
> **Exercise 1.2 (The standard error that a trial of counts will have)** A trial assigns half of its $n$ people to group 0 and the other half to group 1. Every person is followed for the same length of time. Each person has a [count](https://morrison-lab.github.io/sds/data.html#def-count), and the counts are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt):
>
> - $\mu_k$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a count in group $k$.
> - $\theta\mu_k$ is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a count in group $k$, with the same dispersion $\theta$ in both groups.
> - $\beta_1 = {\operatorname{log}\mathopen{}\left\{\mu_1 / \mu_0\right\}\mathclose{}}$ is the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns).
> - $\hat{\beta}_1$ is its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from a [quasipoisson regression](#def-quasipoisson).
>
> Before the trial starts, we have no counts and no estimate of $\theta$. So we replace each group’s [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of counts with its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation), and the estimate of $\theta$ with $\theta$ itself.
>
> Find the approximate [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_1$ after these replacements.

> **NOTE:**
>
> *Solution 1.2*. Let $D_k$ be the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $n/ 2$ [counts](https://morrison-lab.github.io/sds/data.html#def-count) in group $k$ of the trial in [Exercise 1.2](#exr-count-design-se). Its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is $n\mu_k / 2$. The [quasipoisson standard error](#def-quasipoisson) is the [Poisson one](../chapters/count-regression.llms.md#thm-pois-two-group-se) times the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of $\hat{\theta}$, the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\theta$:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}
> &= \sqrt{\hat{\theta}} \sqrt{\frac{1}{D_0} + \frac{1}{D_1}}
> \\ &\quad \text{(quasipoisson standard error)}
> \\ &\approx \sqrt{\theta} \sqrt{\frac{1}{D_0} + \frac{1}{D_1}}
> \\ &\quad \text{(replace } \hat{\theta}\text{ with } \theta\text{)}
> \\ &\approx \sqrt{\theta} \sqrt{\frac{1}{n\mu_0 / 2} + \frac{1}{n\mu_1 / 2}}
> \\ &\quad \text{(use the expected sums)}
> \\ &= \sqrt{\theta} \sqrt{\frac{2}{n\mu_0} + \frac{2}{n\mu_1}}
> \\ &\quad \text{(simplify each fraction)}
> \\ &= \sqrt{\theta} \sqrt{\frac{2}{n} \mathopen{}\left(\frac{1}{\mu_0} + \frac{1}{\mu_1}\right)\mathclose{}}
> \\ &\quad \text{(factor out } 2 / n\text{)}
> \\ &= \sqrt{\frac{2 \theta}{n} \mathopen{}\left(\frac{1}{\mu_0} + \frac{1}{\mu_1}\right)\mathclose{}}
> \\ &\quad \text{(combine the square roots)}
> \end{aligned}
> \tag{1.21}$$

> **NOTE:**
>
> **Theorem 1.3 (The planned standard error of a log rate ratio is smaller in a larger trial)** A trial assigns half of its $n$ people to group 0 and the other half to group 1. Every person is followed for the same length of time. Each person’s [count](https://morrison-lab.github.io/sds/data.html#def-count) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the others. In group $k$, the count has [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_k$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the count is $\theta\mu_k$. A [quasipoisson regression](#def-quasipoisson) gives the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_1$ of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) $\beta_1 = {\operatorname{log}\mathopen{}\left\{\mu_1 / \mu_0\right\}\mathclose{}}$. If $n$ is large, the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_1$ is approximately this [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root):
>
> $${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}} \approx \sqrt{\frac{2 \theta}{n} \mathopen{}\left(\frac{1}{\mu_0} + \frac{1}{\mu_1}\right)\mathclose{}}
> \tag{1.22}$$

> **NOTE:**
>
> *Proof*. [Solution 1.2](#sol-count-design-se) derives this result.

> **NOTE:**
>
> **Example 1.7 (A trial with 100 people)**
>
> Show R code
>
> ``` downlit
> planned_se <- function(n, mean0, mean1, dispersion) {
>   sqrt(2 * dispersion / n * (1 / mean0 + 1 / mean1))
> }
> se_100 <- planned_se(100, mean0 = 10, mean1 = 5, dispersion = 30)
> se_400 <- planned_se(400, mean0 = 10, mean1 = 5, dispersion = 30)
> c(n_100 = se_100, n_400 = se_400)
> #>    n_100    n_400 
> #> 0.424264 0.212132
> ```
>
> Suppose that the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [counts](https://morrison-lab.github.io/sds/data.html#def-count) are 10 and 5, with a dispersion of 30. By [Theorem 1.3](#thm-count-design-se), a trial with 100 people has a [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of about 0.42. With 400 people, four times as many, the standard error is half as large: 0.21.

> **NOTE:**
>
> **Exercise 1.3 (The number of people needed to compare two mean counts)** In the trial of [Exercise 1.2](#exr-count-design-se), we plan a [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) of the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $\beta_1 = 0$ with [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) $\alpha$. Suppose that $\beta_1 \neq 0$ and $\gamma > \alpha$. Let $z_q$ be the $q$ [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal).
>
> Find the $n$ that gives this Wald test the [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) $\gamma$.

> **NOTE:**
>
> *Solution 1.3*. In the trial of [Exercise 1.3](#exr-count-sample-size), exchanging the names of the two groups changes the sign of $\beta_1$ and nothing else. So we suppose that $\beta_1 > 0$. Let $s$ be the planned [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) in [Equation 1.22](#eq-thm-count-design-se). In a large trial, the standard error in the [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) is close to $s$. Then $\hat{\beta}_1 / s$ is approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\beta_1 / s$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 1. This [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) rejects the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) if $\hat{\beta}_1 / s$ is above $z_{1 - \alpha/2}$ or below $-z_{1 - \alpha/2}$. If the [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) is well above $\alpha$, the second case is rare compared with the first, and we ignore it:
>
> $$\begin{aligned}
> \gamma
> &\approx {\Pr\mathopen{}\left(\frac{\hat{\beta}_1}{s} > z_{1 - \alpha/2}\right)\mathclose{}}
> \\ &\quad \text{(ignore the lower tail)}
> \\ &= {\Pr\mathopen{}\left(\frac{\hat{\beta}_1}{s} - \frac{\beta_1}{s} > z_{1 - \alpha/2} - \frac{\beta_1}{s}\right)\mathclose{}}
> \\ &\quad \text{(subtract the mean from both sides)}
> \\ &\approx 1 - \Phi\mathopen{}\left(z_{1 - \alpha/2} - \frac{\beta_1}{s}\right)\mathclose{}
> \\ &\quad \text{(the left side is about standard Gaussian)}
> \\ &= \Phi\mathopen{}\left(\frac{\beta_1}{s} - z_{1 - \alpha/2}\right)\mathclose{}
> \\ &\quad \text{(symmetry of the Gaussian distribution)}
> \end{aligned}
> \tag{1.23}$$
>
> So $\beta_1 / s - z_{1 - \alpha/2}$ is approximately the [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) $z_\gamma$, because $\Phi\mathopen{}\left(z_\gamma\right)\mathclose{} = \gamma$. We solve for $n$:
>
> $$\begin{aligned}
> \frac{\beta_1}{s} - z_{1 - \alpha/2} &\approx z_\gamma
> \\ &\quad \text{(definition of the quantile } z_\gamma \text{)}
> \\ \frac{\beta_1}{s} &\approx z_{1 - \alpha/2} + z_\gamma
> \\ &\quad \text{(add } z_{1 - \alpha/2} \text{)}
> \\ \frac{\beta_1^2}{s^2} &\approx \mathopen{}\left(z_{1 - \alpha/2} + z_\gamma\right)\mathclose{}^2
> \\ &\quad \text{(square both sides)}
> \\ \frac{n\beta_1^2}{2 \theta\mathopen{}\left(1/\mu_0 + 1/\mu_1\right)\mathclose{}} &\approx \mathopen{}\left(z_{1 - \alpha/2} + z_\gamma\right)\mathclose{}^2
> \\ &\quad \text{(substitute } s^2 \text{)}
> \\ n&\approx \frac{2 \theta\mathopen{}\left(1/\mu_0 + 1/\mu_1\right)\mathclose{} \mathopen{}\left(z_{1 - \alpha/2} + z_\gamma\right)\mathclose{}^2}{\beta_1^2}
> \\ &\quad \text{(multiply by } 2 \theta\mathopen{}\left(1/\mu_0 + 1/\mu_1\right)\mathclose{} / \beta_1^2 \text{)}
> \end{aligned}
> \tag{1.24}$$

> **NOTE:**
>
> **Theorem 1.4 (The required sample size is larger if the counts are more dispersed)** A trial assigns half of its $n$ people to group 0 and the other half to group 1. Every person is followed for the same length of time. Each person’s [count](https://morrison-lab.github.io/sds/data.html#def-count) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the others. In group $k$, the count has [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_k$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the count is $\theta\mu_k$. The [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) is $\beta_1 = {\operatorname{log}\mathopen{}\left\{\mu_1 / \mu_0\right\}\mathclose{}}$, and $\beta_1 \neq 0$. Let $z_q$ be the $q$ [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). Let $\alpha$ be the [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) of a [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) of $\beta_1 = 0$ in a [quasipoisson regression](#def-quasipoisson), and let $\gamma$ be its [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power), which is larger than the significance level. In a large trial, the number of people is approximately this product:
>
> $$n\approx 2 \theta\mathopen{}\left(\frac{1}{\mu_0} + \frac{1}{\mu_1}\right)\mathclose{} \frac{\mathopen{}\left(z_{1 - \alpha/2} + z_\gamma\right)\mathclose{}^2}{\beta_1^2}
> \tag{1.25}$$

> **NOTE:**
>
> *Proof*. [Solution 1.3](#sol-count-sample-size) derives this result.

> **NOTE:**
>
> **Example 1.8 (A trial to reduce syringe sharing)** Vittinghoff et al. [\[2, p. 327\]](#ref-vittinghoff2e) plan a trial of a program that aims to halve syringe sharing. They expect a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of 10 shared syringes in the group without the program and 5 in the group with it, with a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) that is 30 times the mean. The [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) has [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) 5% and should have 90% [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power). We use [Theorem 1.4](#thm-count-sample-size):
>
> Show R code
>
> ``` downlit
> size_two_counts <- function(mean0, mean1, dispersion, power = 0.9, alpha = 0.05) {
>   z_sum <- qnorm(1 - alpha / 2) + qnorm(power)
>   2 * dispersion * (1 / mean0 + 1 / mean1) * z_sum^2 / log(mean1 / mean0)^2
> }
> even_size <- function(n) 2 * ceiling(n / 2)
> n_trial <- size_two_counts(10, 5, dispersion = 30) |> even_size()
> n_poisson <- size_two_counts(10, 5, dispersion = 1) |> even_size()
> c(quasipoisson = n_trial, poisson = n_poisson)
> #> quasipoisson      poisson 
> #>          394           14
> ```
>
> The trial needs 394 people. If we had assumed a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), which has a dispersion of 1, we would have asked for only 14.
>
> The answer rests on large-[sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) approximations, and these [counts](https://morrison-lab.github.io/sds/data.html#def-count) are very skewed. So we simulate trials and test each one with [quasipoisson regression](#def-quasipoisson). The simulated counts have a [negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) in each group, with a variance that is exactly 30 times the group’s mean, as [Theorem 1.4](#thm-count-sample-size) assumes:
>
> Show R code
>
> ``` downlit
> simulate_power <- function(n, mean0, mean1, size0, size1, n_sims = 2000) {
>   draw <- function(mean, size) {
>     rnbinom(n / 2 * n_sims, mu = mean, size = size) |>
>       matrix(ncol = n_sims)
>   }
>   squares <- function(y) {
>     group_means <- colMeans(y)
>     deviations <- sweep(y, 2, group_means)
>     colSums(deviations^2)
>   }
>   y0 <- draw(mean0, size0)
>   y1 <- draw(mean1, size1)
>   total0 <- colSums(y0)
>   total1 <- colSums(y1)
>   theta_hat <- (squares(y0) / colMeans(y0) + squares(y1) / colMeans(y1)) / (n - 2)
>   se <- sqrt(theta_hat * (1 / total0 + 1 / total1))
>   log_ratio <- log(total1 / total0)
>   rejected <- abs(log_ratio) / se > qnorm(0.975)
>   mean(rejected)
> }
> approx_power <- function(n, mean0, mean1, dispersion) {
>   se <- planned_se(n, mean0, mean1, dispersion)
>   log_ratio <- log(mean1 / mean0)
>   z <- abs(log_ratio) / se - qnorm(0.975)
>   pnorm(z)
> }
> set.seed(204)
> trial_sizes <- c(100, 200, 300, n_trial, 500, 600)
> power_grid <- data.frame(n = trial_sizes)
> power_grid$simulated <- vapply(
>   power_grid$n, simulate_power,
>   FUN.VALUE = 0,
>   mean0 = 10, mean1 = 5, size0 = 10 / 29, size1 = 5 / 29
> )
> power_trial <- power_grid$simulated[power_grid$n == n_trial]
> power_grid
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > data.frame(n = 100:600) |>
> >   dplyr::mutate(power = approx_power(n, 10, 5, 30)) |>
> >   ggplot() +
> >   aes(x = n, y = power) +
> >   geom_line() +
> >   geom_point(data = power_grid, aes(y = simulated), color = "red", size = 2) +
> >   geom_vline(xintercept = n_trial, linetype = "dashed") +
> >   geom_hline(yintercept = 0.9, linetype = "dashed") +
> >   expand_limits(x = 0) +
> >   ylim(0, 1) +
> >   labs(x = "Number of people in the trial", y = "Power")
> > ```
> >
> > [![Curve of the power of the trial against the total number of people, from 100 to 600. The curve rises from about 0.37 at 100 people to 0.90 at 394 and 0.98 at 600. Six simulated dots lie on or close to the curve. The largest gap is at 100 people. Dashed lines mark 394 people and a power of 0.9.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-13-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-13-1.png "Figure 1.4: Power of the trial by sample size, from Equation 1.23 (line) and from simulated trials (dots)")
> >
> > Figure 1.4: [Power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) of the trial by [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), from [Equation 1.23](#eq-sol-count-sample-size-power) (line) and from simulated trials (dots)
>
> In [Figure 1.4](#fig-count-sample-size), the simulated power with 394 people is 0.91, close to the planned 90%.

> **NOTE:**
>
> *Remark 1.5* (A shorter formula uses the overall mean count). Vittinghoff et al. [\[2, p. 327\]](#ref-vittinghoff2e) put the overall [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [count](https://morrison-lab.github.io/sds/data.html#def-count), $(\mu_0 + \mu_1) / 2$, in place of both $\mu_0$ and $\mu_1$ in [Equation 1.25](#eq-thm-count-sample-size).
>
> Show R code
>
> ``` downlit
> mean_all <- (10 + 5) / 2
> z_sum <- qnorm(0.975) + qnorm(0.9)
> n_book <- even_size(2 * 30 * (2 / mean_all) * z_sum^2 / log(5 / 10)^2)
> n_book
> #> [1] 350
> ```
>
> For the trial in [Example 1.8](#exm-count-sample-size), the shorter version gives 350 people instead of 394. By [Equation 1.23](#eq-sol-count-sample-size-power), 350 people give a [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) of only 86%. The group with the smaller mean adds the most to the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns), and the overall mean hides that group’s extra share. The two versions are close if $\mu_0$ and $\mu_1$ are close.

> **NOTE:**
>
> *Remark 1.6* (The dispersion has to come from other data). A pilot study or a published study of similar people can give an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the dispersion $\theta$. Longer [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) multiplies both [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [counts](https://morrison-lab.github.io/sds/data.html#def-count) by the same factor. If $\theta$ stays the same, the trial then needs fewer people.

> **NOTE:**
>
> **Example 1.9 (The same trial under a negative binomial regression model)**
>
> [Theorem 1.4](#thm-count-sample-size) assumes that $\theta$ is the same in both groups. A [negative binomial regression model](#def-nb-reg) assumes something else: its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) grows faster than the mean, so the group with the larger mean has the larger [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of variance to mean. We repeat the simulation of [Example 1.8](#exm-count-sample-size) with this model:
>
> Show R code
>
> ``` downlit
> set.seed(204)
> power_low <- simulate_power(n_trial, 10, 5, size0 = 10 / 29, size1 = 10 / 29, n_sims = 4000)
> power_high <- simulate_power(n_trial, 10, 5, size0 = 5 / 29, size1 = 5 / 29, n_sims = 4000)
> c(low = power_low, high = power_high)
> #>    low   high 
> #> 0.9730 0.7875
> ```
>
> - If the variance is 30 times the mean in the group with a mean of 10, the [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) with 394 people is 0.97.
> - If the variance is 30 times the mean in the group with a mean of 5, the power is 0.79.
>
> So it helps to simulate trials from the model that we expect the [counts](https://morrison-lab.github.io/sds/data.html#def-count) to follow.

# 2 Zero-inflation

## 2.1 Models for zero-inflated counts

> **NOTE:**
>
> **Definition 2.1 (Zero-inflated Poisson regression model)**
>
> A **zero-inflated Poisson regression model** for a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ with covariate vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and exposure magnitude $T$ assumes a latent [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Z$ such that [\[5\]](#ref-wiktionary_model), [\[10\]](#ref-wikipedia_poisson_regression):
>
> - ${{\Pr\mathopen{}\left(Z = 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} = \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\operatorname{expit}(\gamma_0 + \gamma_1 x_1 + \dots + \gamma_p x_p)$ for every $t$;
> - if $Z = 1$, then $Y= 0$;
> - if $Z = 0$, then $Y$ follows the [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg): $Y\mid Z = 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t \sim \operatorname{Pois}(\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t))$, with $\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \stackrel{\text{def}}{=}t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$.
>
> Here $\mathbb{P}(A \mid B) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(A \mid B\right)\mathclose{}}}$ denotes the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ given the event $B$.

> **NOTE:**
>
> **Definition 2.2 (Structural zero)**
>
> In a [zero-inflated Poisson regression model](#def-zip-reg), an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is a **structural zero** if its latent [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var) equals 1: $Z = 1$ [\[11\]](#ref-wiktionary_structural), [\[12\]](#ref-wiktionary_zero).

> **NOTE:**
>
> **Example 2.1 (Structural zeros among 1000 observations)**
>
> Suppose that 1000 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) share a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and exposure at which a [zero-inflated Poisson regression model](#def-zip-reg) has $\pi= 0.3$ and $\mu_0 = 2$. About $0.3 \cdot 1000 = 300$ of the observations have $Z = 1$, so they are [structural zeros](#def-structural-zero). The other $0.7 \cdot 1000 = 700$ observations follow the [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) with mean $2$, and about $700 \cdot {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}} \approx 700 \cdot 0.135 \approx 95$ of them are zero by chance. So about $300 + 95 = 395$ of the 1000 observations are zero, and only the first 300 are structural zeros.

[Definition 2.1](#def-zip-reg) assumes a latent (unobserved) [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var), $Z$. Let $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Z=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ be its success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), which we model using [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression):

$$\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \operatorname{expit}(\gamma_0 + \gamma_1 x_1 + \dots + \gamma_p x_p)
\tag{2.1}$$

The model makes $Z$ depend on the covariates alone, not on the [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $T$, so ${{\Pr\mathopen{}\left(Z=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} = \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ for every $t$ — that is, $Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$.

According to this model, if $Z=1$, then $Y$ will always be zero, regardless of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and $T$:

$${{\Pr\mathopen{}\left(Y=0 \mid Z=1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} = 1 \tag{2.2}$$

Otherwise (if $Z=0$), $Y$ follows a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), conditional on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and $T$, as in a standard Poisson regression model.

Throughout this section, abbreviate $\pi\stackrel{\text{def}}{=}\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and abbreviate $\mu_0 \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}$. Since the $Z=0$ arm is an ordinary Poisson regression model, $\mu_0 = t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ by the [Poisson regression mean](../chapters/count-regression.llms.md#eq-mean-poisson), which is strictly positive whenever $t > 0$.

Even though we never observe $Z$, we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of both parts of the model by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) needs only the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [count](https://morrison-lab.github.io/sds/data.html#def-count), which we find by summing over the two values of $Z$:

$$\begin{aligned}
{{\Pr\mathopen{}\left(Y=y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
&= {{\Pr\mathopen{}\left(Y=y, Z=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} \\
&\phantom{={}} + {{\Pr\mathopen{}\left(Y=y, Z=0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} \\
&\quad \text{(by Law of Total Probability)}
\end{aligned}
\tag{2.3}$$

where $$\begin{aligned}
&{{\Pr\mathopen{}\left(Y=y, Z=z \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
\\
&= {{\Pr\mathopen{}\left(Y=y \mid Z=z, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} {{\Pr\mathopen{}\left(Z=z \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \\
&\quad \text{(with } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)}
\end{aligned}
\tag{2.4}$$

> **NOTE:**
>
> **Exercise 2.1 (Probability of a zero count in a zero-inflated Poisson model)** In a [zero-inflated Poisson regression model](#def-zip-reg), let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [structural zero](#def-structural-zero), and let $\mu_0$ be the mean [count](https://morrison-lab.github.io/sds/data.html#def-count) in the $Z=0$ arm.
>
> Derive the probability ${{\Pr\mathopen{}\left(Y=0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}$ in terms of $\pi$ and $\mu_0$.

> **NOTE:**
>
> *Solution 2.1* (Probability of a zero count in a zero-inflated Poisson model). A [count](https://morrison-lab.github.io/sds/data.html#def-count) of zero has two possible causes:
>
> - It can be a [structural zero](#def-structural-zero).
> - It can be a zero drawn from the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson).
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(Y=0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\
> &= \pi\, {{\Pr\mathopen{}\left(Y=0 \mid Z=1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\phantom{={}} + (1-\pi) \, {{\Pr\mathopen{}\left(Y=0 \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(law of total probability, with } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)}
> \\
> &= \pi\cdot 1 + (1-\pi) \, {{\Pr\mathopen{}\left(Y=0 \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(a structural zero is always 0)}
> \\
> &= \pi\cdot 1 + (1-\pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(Poisson probability of 0)}
> \\
> &= \pi+ (1-\pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(multiply by 1)}
> \end{aligned}
> \tag{2.5}$$

> **NOTE:**
>
> **Exercise 2.2 (Probability of a count of one in a zero-inflated Poisson model)** Consider the model of [Exercise 2.1](#exr-zinf-pmf).
>
> Derive the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(Y=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}$ in terms of $\pi$ and $\mu_0$.

> **NOTE:**
>
> *Solution 2.2* (Probability of a count of one in a zero-inflated Poisson model).
>
> When $Z=1$, the [count](https://morrison-lab.github.io/sds/data.html#def-count) is always zero, so $Y=1$ can come only from the $Z=0$ arm:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(Y=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\
> &= \pi\, {{\Pr\mathopen{}\left(Y=1 \mid Z=1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\phantom{={}} + (1-\pi) \, {{\Pr\mathopen{}\left(Y=1 \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(law of total probability, with } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)}
> \\
> &= \pi\cdot 0 + (1-\pi) \, {{\Pr\mathopen{}\left(Y=1 \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(a structural zero is never 1)}
> \\
> &= \pi\cdot 0 + (1-\pi) \frac{\mu_0^1 {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{1!}
> \\ &\quad \text{(Poisson probability of 1)}
> \\
> &= \pi\cdot 0 + (1-\pi) \mu_0 {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(} \mu_0^1 = \mu_0 \text{ and } 1! = 1 \text{)}
> \\
> &= 0 + (1-\pi) \mu_0 {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(multiply by 0)}
> \\
> &= (1-\pi) \mu_0 {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(add 0)}
> \end{aligned}
> \tag{2.6}$$

> **NOTE:**
>
> **Exercise 2.3 (Probability of any positive count in a zero-inflated Poisson model)** Consider the model of [Exercise 2.1](#exr-zinf-pmf).
>
> Derive the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(Y=y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}$ for $y\geq 1$, in terms of $\pi$ and $\mu_0$.

> **NOTE:**
>
> *Solution 2.3* (Probability of any positive count in a zero-inflated Poisson model). The reasoning of [Solution 2.2](#sol-zinf-pmf-one) applies to every positive [count](https://morrison-lab.github.io/sds/data.html#def-count) $y$:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(Y=y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\
> &= \pi\, {{\Pr\mathopen{}\left(Y=y \mid Z=1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\phantom{={}} + (1-\pi) \, {{\Pr\mathopen{}\left(Y=y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(law of total probability, with } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)}
> \\
> &= \pi\cdot 0 + (1-\pi) \, {{\Pr\mathopen{}\left(Y=y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\ &\quad \text{(a structural zero is never positive)}
> \\
> &= \pi\cdot 0 + (1-\pi) \frac{\mu_0^y{\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{y!}
> \\ &\quad \text{(Poisson probability of } y\text{)}
> \\
> &= 0 + (1-\pi) \frac{\mu_0^y{\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{y!}
> \\ &\quad \text{(multiply by 0)}
> \\
> &= (1-\pi) \frac{\mu_0^y{\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{y!}
> \\ &\quad \text{(add 0)}
> \end{aligned}
> \tag{2.7}$$

> **NOTE:**
>
> **Theorem 2.1 (Probability mass function of the zero-inflated Poisson model)** In a zero-inflated Poisson regression model ([Definition 2.1](#def-zip-reg)), let $\pi\stackrel{\text{def}}{=}\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{\Pr\mathopen{}\left(Z=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [structural zero](#def-structural-zero), and let $\mu_0 \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}$ be the mean [count](https://morrison-lab.github.io/sds/data.html#def-count) in the $Z=0$ arm. Then:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y=0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} &= \pi+ (1-\pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\
> {{\Pr\mathopen{}\left(Y=y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} &= (1-\pi) \frac{\mu_0^y{\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{y!}
> \quad \text{for } y\geq 1
> \end{aligned}
> \tag{2.8}$$

> **NOTE:**
>
> *Proof*. The first line is the solution to [Exercise 2.1](#exr-zinf-pmf), worked in [Solution 2.1](#sol-zinf-pmf). The second line is the solution to [Exercise 2.3](#exr-zinf-pmf-positive), worked in [Solution 2.3](#sol-zinf-pmf-positive). The special case $y= 1$ is the solution to [Exercise 2.2](#exr-zinf-pmf-one), worked in [Solution 2.2](#sol-zinf-pmf-one).

> **NOTE:**
>
> **Example 2.2 (Zero-inflated Poisson probabilities for the first few counts)**
>
> Suppose that at some covariate pattern and exposure, a zero-inflated Poisson regression model ([Definition 2.1](#def-zip-reg)) has $\pi= 0.3$ and $\mu_0 = 2$. The code below applies [Theorem 2.1](#thm-zip-pmf) to the counts 0 through 3, and compares the result with a direct mixture of the two arms:
>
> Show R code
>
> ``` downlit
> zip_pi <- 0.3
> zip_mu0 <- 2
> zip_y <- 0:3
> zip_pmf <- ifelse(
>   zip_y == 0,
>   zip_pi + (1 - zip_pi) * exp(-zip_mu0),
>   (1 - zip_pi) * zip_mu0^zip_y * exp(-zip_mu0) / factorial(zip_y)
> )
> zip_mixture <- zip_pi * (zip_y == 0) + (1 - zip_pi) * dpois(zip_y, zip_mu0)
> ```
>
> The probabilities of 0, 1, 2 and 3 events are 0.395, 0.189, 0.189, 0.126, and the direct mixture gives 0.395, 0.189, 0.189, 0.126, so the two agree.

> **NOTE:**
>
> **Exercise 2.4 (Mean and variance of a zero-inflated Poisson count)** In a [zero-inflated Poisson regression model](#def-zip-reg), let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [structural zero](#def-structural-zero), and let $\mu_0$ be the mean [count](https://morrison-lab.github.io/sds/data.html#def-count) in the $Z=0$ arm.
>
> Derive the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$, conditional on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T=t$, as functions of $\pi$ and $\mu_0$.

> **NOTE:**
>
> *Solution 2.4* (Mean and variance of a zero-inflated Poisson count). **Expected value.** By the [Law of Total Expectation](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-conditional-lie) (conditioning on $Z$, within the subpopulation $\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\}$):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}
> &= \pi\, {{\mathbb{E}\mathopen{}\left[Y \mid Z=1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} \\
> &\phantom{={}} + (1-\pi) \, {{\mathbb{E}\mathopen{}\left[Y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} \\
> &\quad \text{(by Law of Total Expectation; } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)} \\
> &= 0 \cdot \pi+ \mu_0 (1-\pi) \\
> &\quad \text{(substituting the conditional means)} \\
> &= (1-\pi) \mu_0 \\
> &\quad \text{(simplifying arithmetic)}
> \end{aligned}
> \tag{2.9}$$
>
> The substitution ${{\mathbb{E}\mathopen{}\left[Y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} = \mu_0$ holds immediately because $\mu_0$ is defined as that [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation).
>
> **Variance.** Within this derivation, let ${{\mathbb{E}\mathopen{}\left[\cdot \mid Z\right]\mathclose{}}}$ and ${{\operatorname{Var}\mathopen{}\left(\cdot \mid Z\right)\mathclose{}}}$ be the moments [conditional on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $Z$ **and** on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t$. The outer operators keep their conditioning explicit. By the [Law of Total Variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid Z\right)\mathclose{}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} \\
> &\phantom{={}} + {{\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid Z\right]\mathclose{}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} \\
> &\quad \text{(by Law of Total Variance)}
> \end{aligned}
> \tag{2.10}$$
>
> For the expected conditional variance term, note that
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid Z=1\right)\mathclose{}}} = 0 \quad\text{and}\quad {{\operatorname{Var}\mathopen{}\left(Y \mid Z=0\right)\mathclose{}}} = \mu_0 \tag{2.11}$$
>
> since the $Z=0$ arm is Poisson, so:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid Z\right)\mathclose{}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}
> &= \pi\, {{\operatorname{Var}\mathopen{}\left(Y \mid Z=1\right)\mathclose{}}} + (1-\pi) \, {{\operatorname{Var}\mathopen{}\left(Y \mid Z=0\right)\mathclose{}}} \\
> &\quad \text{(expectation over } Z\text{; } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)} \\
> &= 0 \cdot \pi+ \mu_0 (1-\pi) \\
> &\quad \text{(substituting the conditional variances)} \\
> &= (1-\pi)\mu_0 \\
> &\quad \text{(simplifying arithmetic)}
> \end{aligned}
> \tag{2.12}$$
>
> For the variance of conditional expectation term, ${{\mathbb{E}\mathopen{}\left[Y \mid Z\right]\mathclose{}}}$ takes value 0 (with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$) or $\mu_0$ (with probability $1-\pi$), so:
>
> $$\begin{aligned}
> &{{\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid Z\right]\mathclose{}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\
> &= \pi\mathopen{}\left(0 - (1-\pi)\mu_0\right)\mathclose{}^2 + (1-\pi) \mathopen{}\left(\mu_0 - (1-\pi)\mu_0\right)\mathclose{}^2 \\
> &\quad \text{(variance over } Z\text{; } Z \perp\!\!\!\perp T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\text{)} \\
> &= \pi(1-\pi)^2 \mu_0^2 + (1-\pi)\pi^2 \mu_0^2 \\
> &\quad \text{(expanding squared terms)} \\
> &= \pi(1-\pi)\mu_0^2 \mathopen{}\left[(1-\pi) + \pi\right]\mathclose{} \\
> &\quad \text{(factoring)} \\
> &= \pi(1-\pi)\mu_0^2 \\
> &\quad \text{(since } (1-\pi) + \pi= 1\text{)}
> \end{aligned}
> \tag{2.13}$$
>
> Combining both terms gives:
>
> $$\begin{aligned}
> &{{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}}
> \\
> &= (1-\pi)\mu_0 + \pi(1-\pi)\mu_0^2 \\
> &\quad \text{(summing expected variance and variance of expectation)} \\
> &= (1-\pi)\mu_0 \mathopen{}\left(1 + \pi\mu_0\right)\mathclose{} \\
> &\quad \text{(factoring out } (1-\pi)\mu_0\text{)}
> \end{aligned}
> \tag{2.14}$$
>
> The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) puts $\pi$ strictly between 0 and 1, since $\operatorname{expit}$ never attains its limits, and $\mu_0 = t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} > 0$ whenever $t > 0$. Then $1 + \pi\mu_0 > 1$, so
>
> $$(1-\pi)\mu_0 (1+\pi\mu_0) > (1-\pi)\mu_0 = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} \tag{2.15}$$
>
> and a zero-inflated count model is [overdispersed](#def-overdispersion) relative to a Poisson model with the same mean, at every covariate pattern with positive exposure.

> **NOTE:**
>
> **Theorem 2.2 (Mean and variance of the zero-inflated Poisson model)** In a zero-inflated Poisson regression model ([Definition 2.1](#def-zip-reg)), let $\pi\stackrel{\text{def}}{=}\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{\Pr\mathopen{}\left(Z=1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [structural zero](#def-structural-zero), and let $\mu_0 \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid Z=0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}}$ be the mean [count](https://morrison-lab.github.io/sds/data.html#def-count) in the $Z=0$ arm. Then:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right]\mathclose{}}} &= (1-\pi)\mu_0
> \\
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T=t\right)\mathclose{}}} &= (1-\pi)\mu_0(1+\pi\mu_0)
> \end{aligned}
> \tag{2.16}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.4](#exr-zinf-moments), worked in [Solution 2.4](#sol-zinf-moments).

> **NOTE:**
>
> **Example 2.3 (Zero-inflated Poisson probabilities and moments)**
>
> Suppose that at some covariate pattern and exposure, a zero-inflated Poisson regression model ([Definition 2.1](#def-zip-reg)) has $\pi= 0.3$ and $\mu_0 = 2$. By [Theorem 2.1](#thm-zip-pmf),
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> &= \pi+ (1 - \pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \\ &\quad \text{(zero-inflated PMF at 0)} \\
> &= 0.3 + 0.7 {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}
> \\ &\quad \text{(substitute)} \\
> &\approx 0.3 + 0.7 \cdot 0.135
> \\ &\quad \text{(} {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}} \approx 0.135 \text{)} \\
> &\approx 0.395
> \\ &\quad \text{(multiply and add)}
> \end{aligned}
> \tag{2.17}$$
>
> and by [Theorem 2.2](#thm-zip-moments),
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}
> &= (1 - \pi) \mu_0
> && \text{(zero-inflated mean)} \\
> &= 0.7 \cdot 2
> && \text{(substitute)} \\
> &= 1.4
> && \text{(multiply)} \\
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> &= (1 - \pi) \mu_0 (1 + \pi\mu_0)
> && \text{(zero-inflated variance)} \\
> &= 1.4 \cdot (1 + 0.3 \cdot 2)
> && \text{(substitute)} \\
> &= 1.4 \cdot 1.6
> && \text{(multiply and add)} \\
> &= 2.24
> && \text{(multiply)}
> \end{aligned}
> \tag{2.18}$$
>
> A Poisson distribution with the same mean, $1.4$, has variance $1.4$ and ${\Pr\mathopen{}\left(Y= 0\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-1.4\right\}\mathclose{}} \approx 0.247$. The zero-inflated model has both more zeros ($0.395$ versus $0.247$) and a larger variance ($2.24$ versus $1.4$), so it is [overdispersed](#def-overdispersion) relative to that Poisson model.

## 2.2 Zero-inflated models for needle-sharing

Because many participants report zero shared syringes in the past 30 days, we fit a [zero-inflated Poisson (ZIP) model](#def-zip-reg) to distinguish structural non-sharers from [count](https://morrison-lab.github.io/sds/data.html#def-count) variability. [Table 2.1](#tbl-zeroinf-poisson) gives the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(glmmTMB)
> zinf_pois <- glmmTMB(
>   family = "poisson",
>   data = needles,
>   formula = shared_syr ~ homeless +
>     age + sex + ethn + polydrug + hivstat + sexabuse + hplsns,
>   # the zero-inflation submodel uses the exposure, matching Vittinghoff's
>   # `inflate(i.homeless)` (@vittinghoff2e, §8.3.1)
>   ziformula = ~ homeless
> )
> stopifnot(zinf_pois$fit$convergence == 0, zinf_pois$sdr$pdHess)
>
> zinf_pois |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter                        |  IRR  |  SE  |    95% CI     |   z   |    p    |
> |:---------------------------------|:-----:|:----:|:-------------:|:-----:|:-------:|
> | (Intercept)                      | 0.42  | 0.42 | (0.06, 2.94)  | -0.87 |  0.385  |
> | homeless \[homeless\]            | 4.13  | 0.90 | (2.70, 6.32)  | 6.54  | \< .001 |
> | age                              | 1.02  | 0.02 | (0.99, 1.06)  | 1.14  |  0.256  |
> | sex \[F\]                        | 10.01 | 3.44 | (5.10, 19.63) | 6.70  | \< .001 |
> | ethn \[AA\]                      | 11.21 | 4.24 | (5.35, 23.51) | 6.40  | \< .001 |
> | ethn \[Hispanic\]                | 0.62  | 0.25 | (0.28, 1.36)  | -1.20 |  0.230  |
> | ethn \[Other\]                   | 1.25  | 0.64 | (0.46, 3.42)  | 0.43  |  0.664  |
> | polydrug \[multiple drugs used\] | 0.98  | 0.50 | (0.36, 2.68)  | -0.03 |  0.974  |
> | hivstat \[HIV+\]                 | 0.36  | 0.18 | (0.14, 0.97)  | -2.02 |  0.044  |
> | sexabuse \[yes\]                 | 0.09  | 0.03 | (0.05, 0.18)  | -6.87 | \< .001 |
> | hplsns                           | 1.05  | 0.03 | (0.99, 1.12)  | 1.66  |  0.096  |
>
> \# Fixed Effects {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter             | Odds Ratio |  SE  |    95% CI     |   z   |    p    |
> |:----------------------|:----------:|:----:|:-------------:|:-----:|:-------:|
> | (Intercept)           |    4.84    | 1.92 | (2.22, 10.55) | 3.97  | \< .001 |
> | homeless \[homeless\] |    0.53    | 0.27 | (0.20, 1.44)  | -1.24 |  0.216  |
>
> \# Zero-Inflation {.caption-top .table .table-sm .table-striped .small}
>
> Table 2.1: [Zero-inflated Poisson model](#def-zip-reg) of the number of shared syringes in the past 30 days, in the needle-sharing study [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e). The first block gives exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [count](https://morrison-lab.github.io/sds/data.html#def-count) part. The “Zero-Inflation” block gives [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for being a [structural zero](#def-structural-zero).

Another R package for zero-inflated models is [`pscl`](https://cran.r-project.org/web/packages/pscl/index.html) (Zeileis et al. [\[13\]](#ref-pscl08)).

> **NOTE:**
>
> *Remark 2.1* (Homelessness enters both parts of the zero-inflated model). In [Table 2.1](#tbl-zeroinf-poisson), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) 4.13 for homelessness compares mean [counts](https://morrison-lab.github.io/sds/data.html#def-count) among people who are not [structural zeros](#def-structural-zero), at the same values of the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) 0.53 compares the [odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds) of being a structural zero, and its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) includes 1. [The overall mean count is the mean of the count part times the probability of not being a structural zero](#thm-zip-moments). That [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) as 0.279 for homeless participants and 0.171 for the others. So at the same values of the other covariates, the ratio of the estimated overall [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is 4.13 times 0.279/0.171, which is 6.7. This combined ratio is the one to compare with the ratio of 6.0 from the [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg).

## 2.3 Zero-inflated negative binomial model

To combine flexible dispersion modeling with zero-inflation, we also fit a zero-inflated negative binomial (ZINB) model. It accounts for both [structural zeros](#def-zip-reg) and extra [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), because the [negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) takes the place of the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) for the [counts](https://morrison-lab.github.io/sds/data.html#def-count) that are not structural zeros. [Table 2.2](#tbl-zeroinf-nb) gives the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> zinf_nb <- glmmTMB(
>   family = nbinom2,
>   data = needles,
>   formula = shared_syr ~ homeless +
>     age + sex + ethn + polydrug + hivstat + sexabuse + hplsns,
>   ziformula = ~ homeless
> )
> stopifnot(zinf_nb$fit$convergence == 0, zinf_nb$sdr$pdHess)
>
> zinf_nb |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter                        | IRR  |  SE   |        95% CI        |   z   |   p   |
> |:---------------------------------|:----:|:-----:|:--------------------:|:-----:|:-----:|
> | (Intercept)                      | 0.58 | 2.93  | (2.76e-05, 12031.38) | -0.11 | 0.914 |
> | homeless \[homeless\]            | 2.66 | 1.94  |    (0.64, 11.08)     | 1.34  | 0.180 |
> | age                              | 1.02 | 0.10  |     (0.85, 1.23)     | 0.26  | 0.798 |
> | sex \[F\]                        | 8.11 | 13.94 |    (0.28, 235.47)    | 1.22  | 0.223 |
> | ethn \[AA\]                      | 9.40 | 12.29 |    (0.72, 121.95)    | 1.71  | 0.087 |
> | ethn \[Hispanic\]                | 0.90 | 1.38  |    (0.04, 18.04)     | -0.07 | 0.945 |
> | ethn \[Other\]                   | 1.46 | 2.97  |    (0.03, 77.95)     | 0.19  | 0.851 |
> | polydrug \[multiple drugs used\] | 0.79 | 2.02  |  (5.15e-03, 120.47)  | -0.09 | 0.926 |
> | hivstat \[HIV+\]                 | 0.42 | 0.52  |     (0.04, 4.72)     | -0.70 | 0.481 |
> | sexabuse \[yes\]                 | 0.09 | 0.09  |     (0.01, 0.65)     | -2.40 | 0.016 |
> | hplsns                           | 1.03 | 0.12  |     (0.83, 1.29)     | 0.30  | 0.767 |
>
> \# Fixed Effects {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter             | Odds Ratio |  SE  |    95% CI     |   z   |    p    |
> |:----------------------|:----------:|:----:|:-------------:|:-----:|:-------:|
> | (Intercept)           |    4.70    | 1.94 | (2.09, 10.56) | 3.75  | \< .001 |
> | homeless \[homeless\] |    0.49    | 0.26 | (0.17, 1.40)  | -1.33 |  0.182  |
>
> \# Zero-Inflation {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter   | Coefficient |    95% CI    |
> |:------------|:-----------:|:------------:|
> | (Intercept) |    1.49     | (0.54, 4.09) |
>
> \# Dispersion {.caption-top .table .table-sm .table-striped .small}
>
> Table 2.2: Zero-inflated [negative binomial model](#def-nb-reg) of the number of shared syringes in the past 30 days, in the needle-sharing study [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e). The first block gives exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [count](https://morrison-lab.github.io/sds/data.html#def-count) part. The “Zero-Inflation” block gives [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for being a [structural zero](#def-structural-zero).

Both zero-inflated models keep the zero-inflation (structural-zero) submodel parsimonious — just the exposure, `ziformula = ~ homeless` — matching Vittinghoff et al. [\[2\]](#ref-vittinghoff2e)’s `inflate(i.homeless)` \[p. 321\].

A richer zero-inflation submodel is poorly identified here. With the [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) in particular, the overdispersion parameter and the zero-inflation component both compete to explain the excess zeros. So adding several [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) to the submodel makes the [logistic](../chapters/logistic-regression.llms.md#def-logistic-regression) fit *separate*: its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) diverge and the exponentiated estimates ([odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR)) run off to 0 or to $\infty$. Keeping the submodel small avoids that.

> **NOTE:**
>
> *Remark 2.2* (The negative binomial count part widens the confidence interval). In the [count](https://morrison-lab.github.io/sds/data.html#def-count) part of [Table 2.2](#tbl-zeroinf-nb), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for homelessness is 2.66, with 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) 0.64 to 11.1. That confidence interval includes 1. The [zero-inflated Poisson model](#def-zip-reg) gives a much narrower one that does not include 1, 2.70 to 6.32. It is narrower because the model assumes that the counts that are not [structural zeros](#def-structural-zero) have [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance).

# 3 Hurdle models

A [zero-inflated Poisson model](#def-zip-reg) draws its zeros from two sources: the [structural zeros](#def-zip-reg), and the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [counts](https://morrison-lab.github.io/sds/data.html#def-count) that happen to equal zero. A hurdle model [\[14\]](#ref-mullahy1986specification) has only one source of zeros. Its first part decides whether the count is positive, and its second part decides how large a positive count is. The name comes from the first part: a count has to clear the hurdle at zero before the second part applies.

The second part needs a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that cannot produce a zero, so we start with one.

## 3.1 Zero-truncated counts

> **NOTE:**
>
> **Definition 3.1 (Zero-truncated Poisson distribution)** Let $W$ be a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_0 > 0$: $W \sim \operatorname{Pois}(\mu_0)$. The **zero-truncated Poisson distribution** with parameter $\mu_0$ is the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of $W$ given that $W > 0$ [\[15\]](#ref-wikipedia_zero-truncated_poisson_distribution). If $Y$ has this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), then for every $y$:
>
> $${\Pr\mathopen{}\left(Y= y\right)\mathclose{}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(W = y \mid W > 0\right)\mathclose{}}}
> \tag{3.1}$$

> **NOTE:**
>
> **Example 3.1 (Syringes shared by people who shared at least one)**
>
> Show R code
>
> ``` downlit
> ztp_mean0 <- 2
> ```
>
> Suppose that the [number](https://morrison-lab.github.io/sds/data.html#def-count) of syringes shared in a month has a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_0 = 2$. If we keep only the people who shared at least one syringe, their [counts](https://morrison-lab.github.io/sds/data.html#def-count) have the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0 = 2$. [Figure 3.1](#fig-zero-truncated-poisson) compares the two [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). Dropping the zeros leaves the shape of the rest unchanged: every positive count becomes more probable by the same factor.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > ztp_y <- 0:8
> > ztp_data <- data.frame(
> >   y = rep(ztp_y, times = 2),
> >   distribution = rep(
> >     c("Poisson", "Zero-truncated Poisson"),
> >     each = length(ztp_y)
> >   ),
> >   probability = c(
> >     dpois(ztp_y, ztp_mean0),
> >     ifelse(ztp_y > 0, dpois(ztp_y, ztp_mean0) / (1 - exp(-ztp_mean0)), 0)
> >   )
> > )
> > ggplot(ztp_data) +
> >   aes(x = factor(y), y = probability, fill = distribution) +
> >   geom_col(position = "dodge") +
> >   labs(x = "Count", y = "Probability", fill = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Paired bars for counts 0 to 8. The Poisson distribution puts about 0.14 on zero, 0.27 on one and on two, and less on each larger count. The zero-truncated distribution has no bar at zero, and each of its other bars is about 16 percent taller than the Poisson bar beside it.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-20-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-20-1.png "Figure 3.1: Poisson distribution with mean 2, and the zero-truncated Poisson distribution with the same parameter")
> >
> > Figure 3.1: [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with mean 2, and the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with the same parameter

> **NOTE:**
>
> **Proposition 3.1 (A zero-truncated Poisson probability is the Poisson probability divided by the probability of a positive count)** Let $Y$ have the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0$. Then for every $y\in {\mathopen{}\left\{1, 2, \ldots\right\}\mathclose{}}$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $Y= y$ is the $\operatorname{Pois}(\mu_0)$ probability of $y$, divided by the $\operatorname{Pois}(\mu_0)$ probability of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count):
>
> $${\Pr\mathopen{}\left(Y= y\right)\mathclose{}}
> = \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \tag{3.2}$$

> **NOTE:**
>
> *Proof*. Let $W \sim \operatorname{Pois}(\mu_0)$ and let $y\geq 1$. Starting from the definition, [Equation 3.1](#eq-def-ztp):
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y= y\right)\mathclose{}}
> &= {{\Pr\mathopen{}\left(W = y \mid W > 0\right)\mathclose{}}}
> && \text{(zero-truncated Poisson)} \\
> &= \frac{{\Pr\mathopen{}\left(W = y, W > 0\right)\mathclose{}}}{{\Pr\mathopen{}\left(W > 0\right)\mathclose{}}}
> && \text{(conditional probability)} \\
> &= \frac{{\Pr\mathopen{}\left(W = y\right)\mathclose{}}}{{\Pr\mathopen{}\left(W > 0\right)\mathclose{}}}
> && \text{(} W = y\text{ implies } W > 0 \text{)} \\
> &= \frac{{\Pr\mathopen{}\left(W = y\right)\mathclose{}}}{1 - {\Pr\mathopen{}\left(W = 0\right)\mathclose{}}}
> && \text{(complement)} \\
> &= \frac{{\Pr\mathopen{}\left(W = y\right)\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(Poisson, at 0)} \\
> &= \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(Poisson, at } y\text{)}
> \end{aligned}
> \tag{3.3}$$

> **NOTE:**
>
> **Example 3.2 (Probability of sharing exactly one syringe, among people who shared)**
>
> In [Example 3.1](#exm-zero-truncated-poisson), $\mu_0 = 2$. By [Proposition 3.1](#prp-ztp-pmf):
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y= 1\right)\mathclose{}}
> &= \frac{\mu_0^{1} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{1}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(set } y= 1 \text{)} \\
> &= \frac{2 \cdot {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}}
> && \text{(substitute)} \\
> &\approx \frac{2 \cdot 0.1353}{1 - 0.1353}
> && \text{(evaluate)} \\
> &\approx 0.313
> && \text{(divide)}
> \end{aligned}
> \tag{3.4}$$
>
> Among all people, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of sharing exactly one syringe is only 0.271.

> **NOTE:**
>
> **Theorem 3.1 (The mean of a zero-truncated Poisson distribution is larger than its parameter)** Let $Y$ have the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0$. Then the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ is $\mu_0$ divided by the $\operatorname{Pois}(\mu_0)$ [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count), and it is larger than $\mu_0$:
>
> $${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}} > \mu_0
> \tag{3.5}$$

> **NOTE:**
>
> *Proof*. Let $W \sim \operatorname{Pois}(\mu_0)$. By the [law of total expectation](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie), conditioning on whether $W$ is positive:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[W\right]\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[W \mid W > 0\right]\mathclose{}}} \, {\Pr\mathopen{}\left(W > 0\right)\mathclose{}} + {{\mathbb{E}\mathopen{}\left[W \mid W = 0\right]\mathclose{}}} \, {\Pr\mathopen{}\left(W = 0\right)\mathclose{}}
> \\ &\quad \text{(total expectation)} \\
> &= {{\mathbb{E}\mathopen{}\left[W \mid W > 0\right]\mathclose{}}} \, {\Pr\mathopen{}\left(W > 0\right)\mathclose{}} + 0 \cdot {\Pr\mathopen{}\left(W = 0\right)\mathclose{}}
> \\ &\quad \text{(} W = 0 \text{)} \\
> &= {{\mathbb{E}\mathopen{}\left[W \mid W > 0\right]\mathclose{}}} \, {\Pr\mathopen{}\left(W > 0\right)\mathclose{}}
> \\ &\quad \text{(drop the zero)}
> \end{aligned}
> \tag{3.6}$$
>
> The [zero-truncated Poisson distribution](#def-zero-truncated-poisson) is the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $W$ given $W > 0$, so we divide [Equation 3.6](#eq-ztp-mean-proof-total) by ${\Pr\mathopen{}\left(W > 0\right)\mathclose{}}$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[W \mid W > 0\right]\mathclose{}}}
> && \text{(zero-truncated Poisson)} \\
> &= \frac{{\mathbb{E}\mathopen{}\left[W\right]\mathclose{}}}{{\Pr\mathopen{}\left(W > 0\right)\mathclose{}}}
> && \text{(divide by } {\Pr\mathopen{}\left(W > 0\right)\mathclose{}} \text{)} \\
> &= \frac{\mu_0}{{\Pr\mathopen{}\left(W > 0\right)\mathclose{}}}
> && \text{(Poisson mean)} \\
> &= \frac{\mu_0}{1 - {\Pr\mathopen{}\left(W = 0\right)\mathclose{}}}
> && \text{(complement)} \\
> &= \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(Poisson, at 0)}
> \end{aligned}
> \tag{3.7}$$
>
> Since $\mu_0 > 0$, $1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}$ is between 0 and 1, so dividing $\mu_0$ by $1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}$ gives a larger value.

> **NOTE:**
>
> **Example 3.3 (Mean number of syringes shared, among people who shared)**
>
> In [Example 3.1](#exm-zero-truncated-poisson), $\mu_0 = 2$. By [Theorem 3.1](#thm-ztp-mean):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(zero-truncated mean)} \\
> &= \frac{2}{1 - {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}}
> && \text{(substitute)} \\
> &\approx \frac{2}{0.865}
> && \text{(evaluate)} \\
> &\approx 2.31
> && \text{(divide)}
> \end{aligned}
> \tag{3.8}$$
>
> People who shared at least one syringe shared about 2.31 on average, compared with 2 among everyone.

## 3.2 The hurdle regression model

> **NOTE:**
>
> **Definition 3.2 (Hurdle Poisson regression model)** A **hurdle Poisson regression model** for a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ with [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $T$ assumes that:
>
> - the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ of a positive count ([Equation 3.9](#eq-def-hurdle-reg)) is the same for every $t$, and follows a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression): $\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {\operatorname{expit}\mathopen{}\left\{\gamma_0 + \gamma_1 x_1 + \dots + \gamma_p x_p\right\}\mathclose{}}$;
> - given that $Y> 0$, the count has the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t) \stackrel{\text{def}}{=}t {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ [\[5\]](#ref-wiktionary_model), [\[10\]](#ref-wikipedia_poisson_regression), [\[16\]](#ref-wiktionary_hurdle).
>
> $$\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y> 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> \tag{3.9}$$

> **NOTE:**
>
> **Example 3.4 (A hurdle model for shared syringes)**
>
> Show R code
>
> ``` downlit
> hurdle_pi <- 0.35
> hurdle_mean0 <- 2
> ```
>
> Let $Y$ be the number of syringes that a person shared in the past 30 days. Suppose that at one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) a [hurdle Poisson regression model](#def-hurdle-reg) has $\pi_+ = 0.35$ and $\mu_0 = 2$. Then 35% of the people with that covariate pattern shared at least one syringe. The number that each of them shared has the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) of [Example 3.1](#exm-zero-truncated-poisson). The other 65% shared none, and the model does not say why: it has no second group of people who could have shared but happened not to.

> **NOTE:**
>
> *Remark 3.1* (Exposure magnitude in the first part of a hurdle model). In [Definition 3.2](#def-hurdle-reg), the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) does not depend on the [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $t$. The [zero-inflated Poisson model](#def-zip-reg) makes the same assumption about its [structural zeros](#def-zip-reg), but there a longer exposure still makes a zero less probable, because the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) part can produce a zero too. In the hurdle model, the probability of a zero, $1 - \pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, stays the same however long the exposure is. When exposure magnitudes differ between people, we can extend the hurdle model by adding ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ as a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in its first part, so that the probability of a positive count depends on $t$ too.

The second part of a [hurdle Poisson regression model](#def-hurdle-reg) describes only the positive [counts](https://morrison-lab.github.io/sds/data.html#def-count), so any count [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) can take the place of the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) once its zeros are removed [\[13, Sec. 2.2\]](#ref-pscl08).

> **NOTE:**
>
> **Theorem 3.2 (The two parts of a hurdle Poisson model multiply to give the probability of each positive count)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\pi_+ \stackrel{\text{def}}{=}\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$. Then the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a zero is $1 - \pi_+$, and the probability of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) is $\pi_+$ times its probability under the [zero-truncated Poisson distribution](#def-zero-truncated-poisson):
>
> $${{\Pr\mathopen{}\left(Y= y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> = \begin{cases}
> 1 - \pi_+ & \text{if } y= 0 \\
> \pi_+ \dfrac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \dfrac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}} & \text{if } y\geq 1
> \end{cases}
> \tag{3.10}$$

> **NOTE:**
>
> *Proof*. Every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in this proof is [conditional on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, which we leave out of the notation. For a zero:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}}
> &= 1 - {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}}
> && \text{(complement)} \\
> &= 1 - \pi_+
> && \text{(first part)}
> \end{aligned}
> \tag{3.11}$$
>
> For $y\geq 1$:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y= y\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(Y= y, Y> 0\right)\mathclose{}}
> && \text{(} y> 0 \text{)} \\
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, {{\Pr\mathopen{}\left(Y= y \mid Y> 0\right)\mathclose{}}}
> && \text{(product rule)} \\
> &= \pi_+ \, {{\Pr\mathopen{}\left(Y= y \mid Y> 0\right)\mathclose{}}}
> && \text{(first part)} \\
> &= \pi_+ \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(second part)}
> \end{aligned}
> \tag{3.12}$$
>
> The last step uses the probability of $y$ under the [zero-truncated Poisson distribution](#def-zero-truncated-poisson), [Equation 3.2](#eq-ztp-pmf).

> **NOTE:**
>
> **Example 3.5 (Probabilities of the first few counts of shared syringes)** In [Example 3.4](#exm-hurdle-reg), $\pi_+ = 0.35$ and $\mu_0 = 2$. The code applies [Theorem 3.2](#thm-hurdle-pmf) to the [counts](https://morrison-lab.github.io/sds/data.html#def-count) 0 through 8.
>
> Show R code
>
> ``` downlit
> hurdle_y <- 0:8
> hurdle_pmf <- ifelse(
>   hurdle_y == 0,
>   1 - hurdle_pi,
>   hurdle_pi * dpois(hurdle_y, hurdle_mean0) / (1 - exp(-hurdle_mean0))
> )
> # the mean count: a sum over the possible counts, cut off at 100
> hurdle_overall_mean <- sum(
>   1:100 * hurdle_pi * dpois(1:100, hurdle_mean0) / (1 - exp(-hurdle_mean0))
> )
> ```
>
> The [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of 0, 1, and 2 shared syringes are 0.65, 0.11, 0.11. [Figure 3.2](#fig-hurdle-pmf) compares the model with a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) that has the same mean. The hurdle model puts more probability on zero and on counts of 3 or more, and less on 1 and 2.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > hurdle_data <- data.frame(
> >   y = rep(hurdle_y, times = 2),
> >   model = rep(
> >     c("Hurdle Poisson", "Poisson with the same mean"),
> >     each = length(hurdle_y)
> >   ),
> >   probability = c(hurdle_pmf, dpois(hurdle_y, hurdle_overall_mean))
> > )
> > ggplot(hurdle_data) +
> >   aes(x = factor(y), y = probability, fill = model) +
> >   geom_col(position = "dodge") +
> >   labs(x = "Count", y = "Probability", fill = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Paired bars for counts 0 to 8. At zero the hurdle model has probability 0.65 and the Poisson distribution about 0.45. At one the hurdle bar is about 0.11 and the Poisson bar about 0.36. At two they are about 0.11 and 0.15. From three on the hurdle bars are the taller ones, and both are near zero by six.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-21-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-21-1.png "Figure 3.2: The hurdle Poisson regression model of Example 3.4, and a Poisson distribution with the same mean")
> >
> > Figure 3.2: The [hurdle Poisson regression model](#def-hurdle-reg) of [Example 3.4](#exm-hurdle-reg), and a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with the same mean

> **NOTE:**
>
> **Theorem 3.3 (The mean of a hurdle Poisson model is the probability of a positive count times the mean positive count)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\pi_+ \stackrel{\text{def}}{=}\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$. Then the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ is $\pi_+$ times the mean of the [zero-truncated Poisson distribution](#def-zero-truncated-poisson):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}
> = \pi_+ \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \tag{3.13}$$

> **NOTE:**
>
> *Proof*. Every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) and [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in this proof is [conditional on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, which we leave out of the notation. Denote the mean of the positive [counts](https://morrison-lab.github.io/sds/data.html#def-count) by $\mu_+ \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid Y> 0\right]\mathclose{}}}$.
>
> By the [law of total expectation](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_+ + {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}} \, {{\mathbb{E}\mathopen{}\left[Y \mid Y= 0\right]\mathclose{}}}
> \\ &\quad \text{(total expectation)} \\
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_+ + {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}} \cdot 0
> \\ &\quad \text{(} Y= 0 \text{)} \\
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_+
> \\ &\quad \text{(drop the zero)} \\
> &= \pi_+ \, \mu_+
> \\ &\quad \text{(first part)} \\
> &= \pi_+ \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \\ &\quad \text{(second part, } \mu_+ \text{ is the truncated Poisson mean)}
> \end{aligned}
> \tag{3.14}$$
>
> The last step uses the mean of the [zero-truncated Poisson distribution](#def-zero-truncated-poisson), [Equation 3.5](#eq-ztp-mean).

> **NOTE:**
>
> **Example 3.6 (Mean number of shared syringes in a hurdle model)**
>
> In [Example 3.4](#exm-hurdle-reg), $\pi_+ = 0.35$ and $\mu_0 = 2$. By [Theorem 3.3](#thm-hurdle-mean):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}
> &= \pi_+ \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(hurdle mean)} \\
> &= 0.35 \cdot \frac{2}{1 - {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}}
> && \text{(substitute)} \\
> &\approx 0.35 \cdot 2.31
> && \text{(evaluate)} \\
> &\approx 0.81
> && \text{(multiply)}
> \end{aligned}
> \tag{3.15}$$
>
> People with this [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) shared about 0.81 syringes on average.

> **NOTE:**
>
> **Exercise 3.1 (Variance of a hurdle Poisson model)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\pi_+ \stackrel{\text{def}}{=}\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$, and let $\mu\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$.
>
> Derive the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}$ in terms of $\mu$ and $\mu_0$.

> **NOTE:**
>
> *Solution 3.1*. Every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in this solution is [conditional on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, which we leave out of the notation. Let $W \sim \operatorname{Pois}(\mu_0)$. Since $W^2 = 0$ exactly when $W = 0$, the steps of [Equation 3.7](#eq-ztp-mean-proof) hold for $W^2$ too:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y^2 \mid Y> 0\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[W^2 \mid W > 0\right]\mathclose{}}}
> && \text{(zero-truncated Poisson)} \\
> &= \frac{{\mathbb{E}\mathopen{}\left[W^2\right]\mathclose{}}}{{\Pr\mathopen{}\left(W > 0\right)\mathclose{}}}
> && \text{(divide by } {\Pr\mathopen{}\left(W > 0\right)\mathclose{}} \text{)} \\
> &= \frac{{\mathbb{E}\mathopen{}\left[W^2\right]\mathclose{}}}{1 - {\Pr\mathopen{}\left(W = 0\right)\mathclose{}}}
> && \text{(complement)} \\
> &= \frac{{\mathbb{E}\mathopen{}\left[W^2\right]\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(Poisson, at 0)} \\
> &= \frac{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}} + {\mathopen{}\left({\mathbb{E}\mathopen{}\left[W\right]\mathclose{}}\right)\mathclose{}}^{2}}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(second moment)} \\
> &= \frac{\mu_0 + \mu_0^2}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(Poisson moments)}
> \end{aligned}
> \tag{3.16}$$
>
> Denote the left side of [Equation 3.16](#eq-sol-hurdle-truncated-second-moment) by $\mu_{2+} \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y^2 \mid Y> 0\right]\mathclose{}}}$.
>
> By the [law of total expectation](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie), the mean of $Y^2$ is:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y^2\right]\mathclose{}}
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_{2+} + {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}} \, {{\mathbb{E}\mathopen{}\left[Y^2 \mid Y= 0\right]\mathclose{}}}
> \\ &\quad \text{(total expectation)} \\
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_{2+} + {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}} \cdot 0
> \\ &\quad \text{(} Y= 0 \text{)} \\
> &= {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}} \, \mu_{2+}
> \\ &\quad \text{(drop the zero)} \\
> &= \pi_+ \, \mu_{2+}
> \\ &\quad \text{(first part)} \\
> &= \pi_+ \frac{\mu_0 + \mu_0^2}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \\ &\quad \text{(second part)} \\
> &= \pi_+ \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}} \mathopen{}\left(1 + \mu_0\right)\mathclose{}
> \\ &\quad \text{(factor out } \mu_0 \text{)} \\
> &= \mu\mathopen{}\left(1 + \mu_0\right)\mathclose{}
> \\ &\quad \text{(hurdle mean)}
> \end{aligned}
> \tag{3.17}$$
>
> The variance is then:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[Y^2\right]\mathclose{}} - {\mathopen{}\left({\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(variance identity)} \\
> &= \mu\mathopen{}\left(1 + \mu_0\right)\mathclose{} - \mu^2
> && \text{(substitute)} \\
> &= \mu\mathopen{}\left(1 + \mu_0 - \mu\right)\mathclose{}
> && \text{(factor out } \mu\text{)}
> \end{aligned}
> \tag{3.18}$$

> **NOTE:**
>
> **Theorem 3.4 (The variance of a hurdle Poisson model depends on its mean and its untruncated Poisson mean)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$, and let $\mu\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is $\mu$ times $1 + \mu_0 - \mu$:
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} = \mu\mathopen{}\left(1 + \mu_0 - \mu\right)\mathclose{}
> \tag{3.19}$$

> **NOTE:**
>
> *Proof*. [Solution 3.1](#sol-hurdle-variance) derives this result.

> **NOTE:**
>
> **Example 3.7 (Variance of the number of shared syringes)**
>
> In [Example 3.4](#exm-hurdle-reg), $\mu_0 = 2$, and [Example 3.6](#exm-hurdle-mean) found that $\mu\approx 0.81$. By [Theorem 3.4](#thm-hurdle-variance):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}}
> &= \mu\mathopen{}\left(1 + \mu_0 - \mu\right)\mathclose{}
> && \text{(hurdle variance)} \\
> &\approx 0.81 \cdot \mathopen{}\left(1 + 2 - 0.81\right)\mathclose{}
> && \text{(substitute)} \\
> &= 0.81 \cdot 2.19
> && \text{(simplify)} \\
> &\approx 1.77
> && \text{(multiply)}
> \end{aligned}
> \tag{3.20}$$
>
> A [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 0.81, so the [counts](https://morrison-lab.github.io/sds/data.html#def-count) in this example are [overdispersed](#def-overdispersion).

> **NOTE:**
>
> **Exercise 3.2 (Overdispersion of a hurdle Poisson model)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\pi_+ \stackrel{\text{def}}{=}\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$.
>
> Find the values of $\pi_+$ for which $Y$ is [overdispersed](#def-overdispersion), meaning that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is larger than the variance of a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) that has the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> *Solution 3.2*. Let $\mu\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}$. A [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\mu$. Each line here is equivalent to the line before it:
>
> $$\begin{aligned}
> \mu\mathopen{}\left(1 + \mu_0 - \mu\right)\mathclose{} &> \mu
> && \text{(larger variance)} \\
> 1 + \mu_0 - \mu&> 1
> && \text{(divide by } \mu> 0 \text{)} \\
> \mu_0 - \mu&> 0
> && \text{(subtract 1)} \\
> \mu_0 &> \mu
> && \text{(add } \mu\text{)} \\
> \mu_0 &> \pi_+ \frac{\mu_0}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(hurdle mean)} \\
> 1 &> \frac{\pi_+}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(divide by } \mu_0 > 0 \text{)} \\
> 1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}} &> \pi_+
> && \text{(multiply by } 1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}} \text{)} \\
> 1 - \pi_+ &> {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> && \text{(add } {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}} - \pi_+ \text{)}
> \end{aligned}
> \tag{3.21}$$
>
> So the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is the larger one exactly when $\pi_+ < 1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}$. The last line states that condition for zeros: a zero [count](https://morrison-lab.github.io/sds/data.html#def-count) is more probable than it is under $\operatorname{Pois}(\mu_0)$.

> **NOTE:**
>
> **Corollary 3.1 (A hurdle Poisson model is overdispersed exactly when it has more zeros than its untruncated Poisson distribution)** In a [hurdle Poisson regression model](#def-hurdle-reg), let $\pi_+ \stackrel{\text{def}}{=}\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\mu_0 \stackrel{\text{def}}{=}\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$, and let $\mu\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right]\mathclose{}}}$. By [Theorem 3.4](#thm-hurdle-variance), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is larger than its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-iff) a zero is more probable than under $\operatorname{Pois}(\mu_0)$:
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, T = t\right)\mathclose{}}} > \mu
> \iff
> 1 - \pi_+ > {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \tag{3.22}$$

> **NOTE:**
>
> *Proof*. [Solution 3.2](#sol-hurdle-dispersion) derives this result.

> **NOTE:**
>
> **Example 3.8 (A hurdle model with too few zeros)**
>
> Show R code
>
> ``` downlit
> few_pi <- 0.95
> few_mean0 <- 2
> few_zero <- 1 - few_pi
> few_mean <- few_pi * few_mean0 / (1 - exp(-few_mean0))
> few_var <- few_mean * (1 + few_mean0 - few_mean)
> ```
>
> Suppose that $\pi_+ = 0.95$ and $\mu_0 = 2$ at some [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a zero is 0.05, which is smaller than the $\operatorname{Pois}(2)$ probability, 0.135. By [Corollary 3.1](#cor-hurdle-dispersion), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is smaller than the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation). The code gives a mean of 2.2 and a variance of 1.76. [Figure 3.3](#fig-hurdle-few-zeros) shows the missing zeros.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > few_y <- 0:8
> > few_data <- data.frame(
> >   y = rep(few_y, times = 2),
> >   model = rep(
> >     c("Hurdle Poisson", "Untruncated Poisson"),
> >     each = length(few_y)
> >   ),
> >   probability = c(
> >     ifelse(
> >       few_y == 0,
> >       few_zero,
> >       few_pi * dpois(few_y, few_mean0) / (1 - exp(-few_mean0))
> >     ),
> >     dpois(few_y, few_mean0)
> >   )
> > )
> > ggplot(few_data) +
> >   aes(x = factor(y), y = probability, fill = model) +
> >   geom_col(position = "dodge") +
> >   labs(x = "Count", y = "Probability", fill = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Paired bars for counts 0 to 8. At zero the hurdle model has probability 0.05 and the Poisson distribution about 0.14. At every count from one up the hurdle bar is about 10 percent taller than the Poisson bar beside it.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-23-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-23-1.png "Figure 3.3: A hurdle Poisson regression model with fewer zeros than its untruncated Poisson distribution")
> >
> > Figure 3.3: A [hurdle Poisson regression model](#def-hurdle-reg) with fewer zeros than its untruncated [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson)

## 3.3 Hurdle and zero-inflated models compared

A [zero-inflated Poisson regression model](#def-zip-reg) and a [hurdle Poisson regression model](#def-hurdle-reg) both change how many zeros a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) gives. At a single [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure), the first is a special case of the second.

> **NOTE:**
>
> **Exercise 3.3 (A zero-inflated Poisson distribution, written as a hurdle model)** Consider a [zero-inflated Poisson regression model](#def-zip-reg) at one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure). Let $\pi$ be its [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [structural zero](#def-zip-reg), and let $\mu_0$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of its [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) part.
>
> Find a [hurdle Poisson regression model](#def-hurdle-reg) that gives every [count](https://morrison-lab.github.io/sds/data.html#def-count) the same probability.

> **NOTE:**
>
> *Solution 3.3*. Every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in this solution is [conditional on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $T = t$, which we leave out of the notation. The hurdle model’s $\pi_+$ has to equal the probability of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) in the zero-inflated model:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y> 0\right)\mathclose{}}
> &= 1 - {\Pr\mathopen{}\left(Y= 0\right)\mathclose{}}
> && \text{(complement)} \\
> &= 1 - \mathopen{}\left[\pi+ (1 - \pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}\right]\mathclose{}
> && \text{(zero-inflated PMF at 0)} \\
> &= 1 - \pi- (1 - \pi) {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> && \text{(distribute the minus sign)} \\
> &= (1 - \pi) \cdot \mathopen{}\left[1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}\right]\mathclose{}
> && \text{(factor out } 1 - \pi\text{)}
> \end{aligned}
> \tag{3.23}$$
>
> Set $\pi_+$ to this value and keep the same $\mu_0$. Then the hurdle model gives each $y\geq 1$ the same probability as the zero-inflated model:
>
> $$\begin{aligned}
> &\pi_+ \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \\ &= (1 - \pi) \cdot \mathopen{}\left[1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}\right]\mathclose{} \cdot \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}} \cdot \frac{1}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> \\ &\quad \text{(substitute)} \\
> &= (1 - \pi) \frac{\mu_0^{y} {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}{{{y}!}}
> \\ &\quad \text{(divide by the shared factor)}
> \end{aligned}
> \tag{3.24}$$
>
> which is the zero-inflated [probability mass function](https://morrison-lab.github.io/pds/random-variables.html#def-pmf) in [Theorem 2.1](#thm-zip-pmf).

> **NOTE:**
>
> **Theorem 3.5 (At one covariate pattern, a zero-inflated Poisson model is a hurdle Poisson model with extra zeros)** At one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure), consider a [zero-inflated Poisson regression model](#def-zip-reg) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ of a [structural zero](#def-zip-reg) and [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_0$. The [hurdle Poisson regression model](#def-hurdle-reg) with the same $\mu_0$ gives every [count](https://morrison-lab.github.io/sds/data.html#def-count) the same probability if its probability $\pi_+$ of a positive count is $1 - \pi$ times the $\operatorname{Pois}(\mu_0)$ probability of a positive count:
>
> $$\pi_+ = (1 - \pi) \cdot \mathopen{}\left[1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}\right]\mathclose{}
> \tag{3.25}$$

> **NOTE:**
>
> *Proof*. [Solution 3.3](#sol-zip-as-hurdle) derives this result.

> **NOTE:**
>
> **Example 3.9 (Two descriptions of the same counts of shared syringes)**
>
> Show R code
>
> ``` downlit
> zah_pi <- 0.3
> zah_mean0 <- 2
> ```
>
> In [Example 2.3](#exm-zip-reg), a [zero-inflated Poisson regression model](#def-zip-reg) has $\pi= 0.3$ and $\mu_0 = 2$. The code finds the matching [hurdle Poisson regression model](#def-hurdle-reg) with [Theorem 3.5](#thm-zip-as-hurdle), and computes the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count) 0 through 8 from both models:
>
> Show R code
>
> ``` downlit
> zah_pi_plus <- (1 - zah_pi) * (1 - exp(-zah_mean0))
> zah_y <- 0:8
> zah_zip <- zah_pi * (zah_y == 0) + (1 - zah_pi) * dpois(zah_y, zah_mean0)
> zah_hurdle <- ifelse(
>   zah_y == 0,
>   1 - zah_pi_plus,
>   zah_pi_plus * dpois(zah_y, zah_mean0) / (1 - exp(-zah_mean0))
> )
> stopifnot(isTRUE(all.equal(zah_zip, zah_hurdle)))
> ```
>
> The matching model has $\pi_+ \approx 0.605$. The two sets of probabilities agree. [Figure 3.4](#fig-zip-as-hurdle) divides the zeros in the two ways. The zero-inflated model splits them into 0.3 [structural zeros](#def-zip-reg) and 0.095 zeros from its [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) part. The hurdle model has one group of zeros, with probability 0.395. [Data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) on $Y$ alone cannot tell the two descriptions apart.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > zah_data <- rbind(
> >   data.frame(
> >     model = "Zero-inflated Poisson",
> >     y = zah_y,
> >     source = "Poisson part",
> >     probability = (1 - zah_pi) * dpois(zah_y, zah_mean0)
> >   ),
> >   data.frame(
> >     model = "Zero-inflated Poisson",
> >     y = 0,
> >     source = "Structural zeros",
> >     probability = zah_pi
> >   ),
> >   data.frame(
> >     model = "Hurdle Poisson",
> >     y = zah_y,
> >     source = ifelse(zah_y == 0, "Zeros below the hurdle", "Positive counts"),
> >     probability = zah_hurdle
> >   )
> > )
> > ggplot(zah_data) +
> >   aes(x = factor(y), y = probability, fill = source) +
> >   geom_col() +
> >   facet_wrap(~model) +
> >   labs(x = "Count", y = "Probability", fill = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels of bars for counts 0 to 8, with the same total heights. In the zero-inflated panel, the bar at zero, about 0.39 tall, is stacked from 0.30 of structural zeros and about 0.09 from the Poisson part. In the hurdle panel, the same bar is one block of zeros. The bars for one and two are about 0.19 in both panels, and the later bars shrink toward zero.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-24-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-24-1.png "Figure 3.4: A zero-inflated Poisson regression model and the hurdle Poisson regression model that matches it")
> >
> > Figure 3.4: A [zero-inflated Poisson regression model](#def-zip-reg) and the [hurdle Poisson regression model](#def-hurdle-reg) that matches it

> **NOTE:**
>
> **Theorem 3.6 (A hurdle Poisson model matches a zero-inflated Poisson model if and only if it has more zeros than its Poisson part)** At one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure), consider a [hurdle Poisson regression model](#def-hurdle-reg) with parameters $\pi_+$ and $\mu_0$. Some [zero-inflated Poisson regression model](#def-zip-reg) gives every [count](https://morrison-lab.github.io/sds/data.html#def-count) the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-iff) the probability $\pi_+$ of a positive count is smaller than it is under $\operatorname{Pois}(\mu_0)$:
>
> $$\pi_+ < 1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}
> \tag{3.26}$$

> **NOTE:**
>
> *Proof*. Suppose that a [zero-inflated Poisson regression model](#def-zip-reg) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ of a [structural zero](#def-zip-reg) and [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_0'$ gives every [count](https://morrison-lab.github.io/sds/data.html#def-count) the same probability. In a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), the probability of 2 is half the mean times the probability of 1. Both models multiply the Poisson probabilities of positive counts by a constant, so the probability of 2 is $\mu_0 / 2$ times the probability of 1 in the hurdle model, and $\mu_0' / 2$ times it in the zero-inflated model. The two models give 1 and 2 the same probabilities, so $\mu_0'$ equals $\mu_0$.
>
> The probabilities of a positive count are equal too. [Equation 3.23](#eq-sol-zip-as-hurdle-zero) gives that probability in the zero-inflated model, so:
>
> $$\begin{aligned}
> \pi_+ &= (1 - \pi) \cdot \mathopen{}\left[1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}\right]\mathclose{}
> && \text{(equal probabilities)} \\
> \frac{\pi_+}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}} &= 1 - \pi
> && \text{(divide by } 1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}} \text{)} \\
> \pi&= 1 - \frac{\pi_+}{1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}}
> && \text{(solve for } \pi\text{)}
> \end{aligned}
> \tag{3.27}$$
>
> In a zero-inflated model, $\pi$ is strictly between 0 and 1. Since $\pi_+ > 0$, the value in [Equation 3.27](#eq-prf-hurdle-as-zip) is always less than 1. It is positive [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-iff) $\pi_+$ is less than $1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}}$, which is the condition in [Equation 3.26](#eq-hurdle-as-zip). When that condition holds, [Theorem 3.5](#thm-zip-as-hurdle) shows that the zero-inflated model with this $\pi$ and the same $\mu_0$ does match.

> **NOTE:**
>
> **Example 3.10 (A hurdle model that no zero-inflated model matches)**
>
> Show R code
>
> ``` downlit
> few_pi <- 0.95
> few_mean0 <- 2
> ```
>
> In [Example 3.8](#exm-hurdle-dispersion), $\pi_+ = 0.95$ and $\mu_0 = 2$. There, $1 - {\operatorname{exp}\mathopen{}\left\{-\mu_0\right\}\mathclose{}} \approx 0.865$ is smaller than $\pi_+$, so by [Theorem 3.6](#thm-hurdle-as-zip) no [zero-inflated Poisson regression model](#def-zip-reg) matches this hurdle model. [Equation 3.27](#eq-prf-hurdle-as-zip) would give the negative value $\pi\approx -0.099$, which is not a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).

> **NOTE:**
>
> *Remark 3.2* (The two regression models differ once covariates enter). With [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), a [zero-inflated Poisson regression model](#def-zip-reg) and a [hurdle Poisson regression model](#def-hurdle-reg) are different models, even when they agree at some [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The first puts a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) on the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ of a [structural zero](#def-zip-reg). The second puts one on the probability $\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count). When $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ follows a logistic regression model, [Equation 3.25](#eq-zip-as-hurdle) makes the matching $\pi_+(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ depend on $\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, t)$ too, so it does not usually follow one. An exception is a single binary covariate in both parts, with everyone’s exposure equal: a logistic regression model can fit any two probabilities, so the two models then describe the same counts whenever there is a match.

Choosing between a [zero-inflated Poisson regression model](#def-zip-reg) and a [hurdle Poisson regression model](#def-hurdle-reg) depends on what a zero stands for.

- Use a [zero-inflated Poisson regression model](#def-zip-reg) when some people could not have had a positive [count](https://morrison-lab.github.io/sds/data.html#def-count), and others could have but did not. For example, a person who never injects drugs cannot share syringes, while a person who injects may have shared none this month. The [logistic](../chapters/logistic-regression.llms.md#def-logistic-regression) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) then describe who could not have had a positive count, and the [Poisson](../chapters/count-regression.llms.md#def-poisson-reg) coefficients describe the counts of everyone else. We do not observe which group a person with a zero belongs to.
- Use a [hurdle Poisson regression model](#def-hurdle-reg) when the question is about two steps that we do observe: whether a person had a positive count, and how large the positive counts are.

Zeileis et al. [\[13, Secs. 2.2 and 2.3\]](#ref-pscl08) make the same distinction: a zero-inflated model has “two sources of zeros”, while the first part of a hurdle model compares “zero vs. larger counts”.

## 3.4 Fitting the two parts of a hurdle model

The two parts of a [hurdle Poisson regression model](#def-hurdle-reg) have separate [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and their [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) separates too. We can therefore fit each part by itself.

> **NOTE:**
>
> **Exercise 3.4 (Log-likelihood of a hurdle Poisson model)** Suppose that $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [counts](https://morrison-lab.github.io/sds/data.html#def-count) $y_1, \ldots, y_{n}$ follow a [hurdle Poisson regression model](#def-hurdle-reg). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$ be the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the first part and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ the coefficients of the second part. For each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, let $\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a positive count, and let $\mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ be the probability of $y_{i}$ under the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i, t_i) = t_i{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$.
>
> Express the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) as a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of one term that depends only on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$ and one that depends only on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> *Solution 3.4*. By [Theorem 3.2](#thm-hurdle-pmf), a zero contributes $1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})$ to the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik), and a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) contributes $\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}) \, \mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$. The [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the likelihood is the product of these contributions:
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> &= \prod_{i=1}^{n} {{\Pr\mathopen{}\left(Y_i= y_{i} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i, T_i= t_i\right)\mathclose{}}}
> \\ &\quad \text{(independence)}
> \\ &= \mathopen{}\left[\prod_{i: y_{i}= 0} \mathopen{}\left[1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right]\mathclose{}\right]\mathclose{}
> \cdot \mathopen{}\left[\prod_{i: y_{i}> 0} \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}) \, \mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right]\mathclose{}
> \\ &\quad \text{(zeros, then positive counts)}
> \end{aligned}
> \tag{3.28}$$
>
> Its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik):
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{{\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the log-likelihood)}
> \\ &= \sum_{i: y_{i}= 0} {\operatorname{log}\mathopen{}\left\{1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}}
> \\ &\quad + \sum_{i: y_{i}> 0} {\operatorname{log}\mathopen{}\left\{\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}) \, \mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of the products over } i\text{)}
> \\ &= \sum_{i: y_{i}= 0} {\operatorname{log}\mathopen{}\left\{1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}}
> \\ &\quad + \sum_{i: y_{i}> 0} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(logarithm of a product of two factors)}
> \\ &= \sum_{i: y_{i}= 0} {\operatorname{log}\mathopen{}\left\{1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}}
> \\ &\quad + \sum_{i: y_{i}> 0} {\operatorname{log}\mathopen{}\left\{\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}}
> \\ &\quad + \sum_{i: y_{i}> 0} {\operatorname{log}\mathopen{}\left\{\mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> \\ &\quad \text{(split the sum)}
> \end{aligned}
> \tag{3.29}$$
>
> The first two [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) depend only on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$, and the third depends only on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> **Theorem 3.7 (The two parts of a hurdle Poisson model can be fitted separately)** Suppose that $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [counts](https://morrison-lab.github.io/sds/data.html#def-count) $y_1, \ldots, y_{n}$ follow a [hurdle Poisson regression model](#def-hurdle-reg) with first-part [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$ and second-part coefficients $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that count $i$ is positive, and let $\mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ be the probability of $y_{i}$ under the [zero-truncated Poisson distribution](#def-zero-truncated-poisson) with parameter $\mu_0(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i, t_i) = t_i{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$. Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is the log-likelihood of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for whether each count is positive, plus the log-likelihood of the positive counts under their zero-truncated Poisson distributions:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> &= \mathopen{}\left[\sum_{i: y_{i}= 0} {\operatorname{log}\mathopen{}\left\{1 - \pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}} + \sum_{i: y_{i}> 0} {\operatorname{log}\mathopen{}\left\{\pi_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}})\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad + \sum_{i: y_{i}> 0} {\operatorname{log}\mathopen{}\left\{\mathcal{L}_{+i}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> \end{aligned}
> \tag{3.30}$$

> **NOTE:**
>
> *Proof*. [Solution 3.4](#sol-hurdle-loglik) derives this result.

> **NOTE:**
>
> **Example 3.11 (Fitting the two parts for the needle-sharing data)**
>
> For the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing), the code fits a [hurdle Poisson regression model](#def-hurdle-reg) in one call, and then fits its two parts separately. In [`glmmTMB()`](https://rdrr.io/pkg/glmmTMB/man/glmmTMB.html), `ziformula` describes the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a zero, not of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count), so the signs of its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are the reverse of the signs in [Definition 3.2](#def-hurdle-reg).
>
> Show R code
>
> ``` downlit
> hurdle_formula <- shared_syr ~ homeless +
>   age + sex + ethn + polydrug + hivstat + sexabuse + hplsns
> hurdle_pois <- glmmTMB::glmmTMB(
>   hurdle_formula,
>   ziformula = ~ homeless,
>   family = glmmTMB::truncated_poisson,
>   data = needles
> )
> stopifnot(hurdle_pois$fit$convergence == 0, hurdle_pois$sdr$pdHess)
>
> # the same participants, without missing covariates
> needles_used <- model.frame(hurdle_pois)
> part1 <- glm(
>   shared_syr > 0 ~ homeless,
>   family = stats::binomial,
>   data = needles_used
> )
> part2 <- glmmTMB::glmmTMB(
>   hurdle_formula,
>   family = glmmTMB::truncated_poisson,
>   data = subset(needles_used, shared_syr > 0)
> )
> stopifnot(part1$converged, part2$fit$convergence == 0, part2$sdr$pdHess)
> ```
>
> The [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and the zero-truncated model have [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) -53.71 and -80.18, which add up to -133.89. The single call gives -133.89. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) coefficient of homelessness in the first part is 0.721 in the separate fit, and 0.721 in the single call after we reverse its sign.

## 3.5 Hurdle models for needle-sharing

The 22 positive [counts](https://morrison-lab.github.io/sds/data.html#def-count) of shared syringes in [Example 3.11](#exm-hurdle-loglik) have [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) 10 and [variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) 252.2. A [zero-truncated Poisson distribution](#def-zero-truncated-poisson) has a variance smaller than its mean. Its variance is [the hurdle variance](#thm-hurdle-variance) for a model in which every count is positive, which is less than the mean because [truncation raises the mean](#thm-ztp-mean). The participants’ [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) can explain some of the extra variance. A second part that allows [overdispersion](#def-overdispersion) can take up the rest.

> **NOTE:**
>
> **Definition 3.3 (Hurdle negative binomial regression model)** A **hurdle negative binomial regression model** has the same first part as a [hurdle Poisson regression model](#def-hurdle-reg), and its second part uses a [negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) in place of the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [\[4\]](#ref-wikipedia_negative_binomial_regression), [\[5\]](#ref-wiktionary_model), [\[16\]](#ref-wiktionary_hurdle), [\[17\]](#ref-wikipedia_negative_binomial_distribution). Let $W$ follow a [negative binomial regression model](#def-nb-reg). At each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and [exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure), a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) $Y$ has the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of $W$ given that $W > 0$:
>
> $${{\Pr\mathopen{}\left(Y= y \mid Y> 0\right)\mathclose{}}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(W = y \mid W > 0\right)\mathclose{}}}
> \tag{3.31}$$

> **NOTE:**
>
> **Example 3.12 (Two second parts with the same untruncated mean)**
>
> Show R code
>
> ``` downlit
> hnb_mean0 <- 2
> hnb_rho <- 1
> hnb_y <- 1:12
> hnb_pmf <- dnbinom(hnb_y, size = hnb_rho, mu = hnb_mean0) /
>   (1 - dnbinom(0, size = hnb_rho, mu = hnb_mean0))
> hpois_pmf <- dpois(hnb_y, hnb_mean0) / (1 - dpois(0, hnb_mean0))
> c(
>   negative_binomial = 1 - sum(hnb_pmf[1:5]),
>   poisson = 1 - sum(hpois_pmf[1:5])
> )
> #> negative_binomial           poisson 
> #>         0.1316872         0.0191561
> ```
>
> Take $\mu_0 = 2$ in both second parts, and $\rho = 1$ in the [hurdle negative binomial regression model](#def-hurdle-nb-reg). [Figure 3.5](#fig-hurdle-nb) compares the [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count). A count of 6 or more has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.132 in the [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) version, and only 0.019 in the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) version.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > hnb_data <- data.frame(
> >   y = rep(hnb_y, times = 2),
> >   model = rep(
> >     c("Negative binomial", "Poisson"),
> >     each = length(hnb_y)
> >   ),
> >   probability = c(hnb_pmf, hpois_pmf)
> > )
> > ggplot(hnb_data) +
> >   aes(x = factor(y), y = probability, fill = model) +
> >   geom_col(position = "dodge") +
> >   labs(x = "Positive count", y = "Probability", fill = "Second part") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Paired bars for positive counts 1 to 12. The zero-truncated negative binomial distribution starts higher, at about 0.33 against 0.31 for a count of 1, is lower at 2, 3, and 4, and has a longer tail: its bars from 5 on are taller, and still visible at 12, while the Poisson bars vanish by 8.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-26-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-26-1.png "Figure 3.5: Distribution of a positive count in a hurdle negative binomial regression model and in a hurdle Poisson regression model with the same untruncated mean")
> >
> > Figure 3.5: [Distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of a positive [count](https://morrison-lab.github.io/sds/data.html#def-count) in a [hurdle negative binomial regression model](#def-hurdle-nb-reg) and in a [hurdle Poisson regression model](#def-hurdle-reg) with the same untruncated [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation)

[Table 3.1](#tbl-hurdle-nb) gives the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of a [hurdle negative binomial regression model](#def-hurdle-nb-reg) for the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing). The first block of the table describes the second part of the model. The “Zero-Inflation” block describes the first part. `glmmTMB` uses that name for hurdle models too.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hurdle_nb <- glmmTMB::glmmTMB(
>   hurdle_formula,
>   ziformula = ~ homeless,
>   family = glmmTMB::truncated_nbinom2,
>   data = needles
> )
> stopifnot(hurdle_nb$fit$convergence == 0, hurdle_nb$sdr$pdHess)
>
> hurdle_nb |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter | IRR | SE | 95% CI | z | p |
> |:---|:--:|:--:|:--:|:--:|:--:|
> | (Intercept) | 2.05 | 6.56 | (3.93e-03, 1072.16) | 0.23 | 0.822 |
> | homeless \[homeless\] | 3.03 | 1.82 | (0.94, 9.82) | 1.85 | 0.064 |
> | age | 1.00 | 0.06 | (0.89, 1.13) | 0.03 | 0.976 |
> | sex \[F\] | 5.99 | 6.34 | (0.75, 47.72) | 1.69 | 0.091 |
> | ethn \[AA\] | 5.49 | 5.50 | (0.77, 39.09) | 1.70 | 0.089 |
> | ethn \[Hispanic\] | 0.66 | 0.85 | (0.05, 8.40) | -0.32 | 0.745 |
> | ethn \[Other\] | 1.00 | 1.40 | (0.06, 15.47) | 1.12e-03 | \> .999 |
> | polydrug \[multiple drugs used\] | 0.69 | 1.12 | (0.03, 16.72) | -0.23 | 0.821 |
> | hivstat \[HIV+\] | 0.26 | 0.28 | (0.03, 2.09) | -1.26 | 0.206 |
> | sexabuse \[yes\] | 0.13 | 0.13 | (0.02, 0.96) | -2.00 | 0.045 |
> | hplsns | 1.00 | 0.08 | (0.85, 1.17) | -0.05 | 0.958 |
>
> \# Fixed Effects {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter             | Odds Ratio |  SE  |    95% CI     |   z   |    p    |
> |:----------------------|:----------:|:----:|:-------------:|:-----:|:-------:|
> | (Intercept)           |    5.88    | 2.25 | (2.78, 12.43) | 4.63  | \< .001 |
> | homeless \[homeless\] |    0.49    | 0.24 | (0.19, 1.28)  | -1.46 |  0.143  |
>
> \# Zero-Inflation {.caption-top .table .table-sm .table-striped .small}
>
> | Parameter   | Coefficient |    95% CI    |
> |:------------|:-----------:|:------------:|
> | (Intercept) |    1.26     | (0.40, 4.00) |
>
> \# Dispersion {.caption-top .table .table-sm .table-striped .small}
>
> Table 3.1: [Hurdle negative binomial model](#def-hurdle-nb-reg) of the number of shared syringes in the past 30 days, in the needle-sharing study [\[2, Sec. 8.3.1\]](#ref-vittinghoff2e). The first block gives exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the model for the positive [counts](https://morrison-lab.github.io/sds/data.html#def-count). The “Zero-Inflation” block gives [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a zero count.

Only 22 participants in this fit shared any syringes, and the second part has 11 [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so its [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are imprecise.

> **NOTE:**
>
> *Remark 3.3* (Reading the odds ratio in the first part). The “Zero-Inflation” block of [Table 3.1](#tbl-hurdle-nb) models the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a zero. Its [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for homelessness is therefore 1 divided by the odds ratio for sharing at least one syringe. Turned around, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds) of sharing are 2.06 times as high for homeless participants as for the others. That odds ratio is not adjusted for the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), because homelessness is the only one in the first part. Its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) includes 1, so the study does not rule out equal odds.

> **NOTE:**
>
> *Remark 3.4* (Reading the count ratio in the second part). The first block of [Table 3.1](#tbl-hurdle-nb) gives a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of 3.03 for homelessness, at the same values of the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) includes 1. That number compares two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) *before* truncation. It is not the ratio of the mean numbers of syringes among people who shared: truncation raises a small mean by a larger factor than a large one, so the ratio after truncation is closer to 1.

[Table 3.2](#tbl-needles-count-aic) compares the six [count](https://morrison-lab.github.io/sds/data.html#def-count) models on this page by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic). Each one uses the same participants and the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) for the counts. The zero-inflated and hurdle models use homelessness alone for the zeros.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> count_fits <- list(
>   "Poisson" = glm1,
>   "Negative binomial" = glm1_nb,
>   "Zero-inflated Poisson" = zinf_pois,
>   "Zero-inflated negative binomial" = zinf_nb,
>   "Hurdle Poisson" = hurdle_pois,
>   "Hurdle negative binomial" = hurdle_nb
> )
> stopifnot(length(unique(sapply(count_fits, nobs))) == 1)
> data.frame(
>   Model = names(count_fits),
>   Parameters = sapply(count_fits, \(fit) attr(logLik(fit), "df")),
>   AIC = sapply(count_fits, AIC)
> ) |>
>   dplyr::arrange(AIC) |>
>   knitr::kable(digits = 1, row.names = FALSE)
> ```
>
> | Model                           | Parameters |   AIC |
> |:--------------------------------|-----------:|------:|
> | Zero-inflated negative binomial |         14 | 256.2 |
> | Hurdle negative binomial        |         14 | 256.8 |
> | Negative binomial               |         12 | 257.0 |
> | Zero-inflated Poisson           |         13 | 291.4 |
> | Hurdle Poisson                  |         13 | 293.8 |
> | Poisson                         |         11 | 914.8 |
>
> Table 3.2: [Count](https://morrison-lab.github.io/sds/data.html#def-count) models for the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing), from smallest to largest [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic)

In [Table 3.2](#tbl-needles-count-aic), the three [negative binomial models](#def-nb-reg) have nearly equal [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) values, and all three fit much better than the three [Poisson models](../chapters/count-regression.llms.md#def-poisson-reg). These [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) therefore do not favor either account of the zeros: the plain [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) model already allows enough of them. The choice between them has to come from the question that we want to answer.

[Figure 3.6](#fig-needles-count-fit) shows the same pattern in the [counts](https://morrison-lab.github.io/sds/data.html#def-count) themselves.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> # expected number of participants at one count, from a fitted model
> expected_at <- function(fit, count) {
>   # the mean of the count part, before any truncation or zero-inflation
>   mu <- exp(predict(fit, type = "link"))
>   fam <- family(fit)$family
>   pmf <- if (grepl("nbinom", fam)) {
>     \(k) dnbinom(k, size = sigma(fit), mu = mu)
>   } else {
>     \(k) dpois(k, mu)
>   }
>   if (inherits(fit, "glm")) {
>     return(sum(pmf(count)))
>   }
>   p_zero <- predict(fit, type = "zprob")
>   if (grepl("truncated", fam)) {
>     positive <- (1 - p_zero) * pmf(count) / (1 - pmf(0))
>     return(sum(if (count == 0) p_zero else positive))
>   }
>   sum(p_zero * (count == 0) + (1 - p_zero) * pmf(count))
> }
> shown <- c(
>   "Poisson", "Negative binomial",
>   "Zero-inflated negative binomial", "Hurdle negative binomial"
> )
> expected <- expand.grid(count = 0:10, model = shown)
> expected$n <- mapply(
>   \(count, model) expected_at(count_fits[[as.character(model)]], count),
>   expected$count, expected$model
> )
> observed <- data.frame(
>   count = 0:10,
>   n = sapply(0:10, \(k) sum(needles_used$shared_syr == k))
> )
> ggplot(expected) +
>   aes(x = factor(count), y = n) +
>   geom_col(data = observed, fill = "gray80") +
>   geom_point(
>     aes(color = model, shape = model),
>     position = position_dodge(width = 0.6), size = 2
>   ) +
>   scale_y_sqrt() +
>   labs(
>     x = "Number of shared syringes",
>     y = "Participants (square-root scale)",
>     color = NULL, shape = NULL
>   ) +
>   theme(legend.position = "bottom") +
>   guides(color = guide_legend(nrow = 2), shape = guide_legend(nrow = 2))
> ```
>
> [![Bars of the observed number of participants at each count from 0 to 10, on a square-root scale, with a point for each of four models. The bar at zero is 87. The Poisson model expects only about 39 zeros and too many small counts, about 25 ones and 15 twos against 4 of each observed. The negative binomial, zero-inflated negative binomial, and hurdle negative binomial points sit close together, at 87 zeros and within about 3 participants of the bars elsewhere.](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-32-1.png)](overdispersion-excess-zeros_files/figure-html/unnamed-chunk-32-1.png "Figure 3.6: Number of participants at each number of shared syringes up to 10: observed in the needle-sharing study (gray bars), and expected under four of the models in Table 3.2 (colored markers)")
>
> Figure 3.6: Number of participants at each number of shared syringes up to 10: observed in the [needle-sharing study](../chapters/count-regression.llms.md#example-needle-sharing) (gray bars), and [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) under four of the models in [Table 3.2](#tbl-needles-count-aic) (colored markers)

# Further reading

- [Lecture 12](https://artowen.su.domains/courses/305a-2627/lec12_bootstrapandrobustvariance.pdf) of [Art Owen](https://artowen.su.domains/)’s [Stanford STATS 305A notes](https://artowen.su.domains/courses/305a-2627/) covers, for [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), the kind of [sandwich variance estimator](#def-sandwich-variance) that this chapter defines for [Poisson regression](../chapters/count-regression.llms.md#def-poisson-reg). It also covers [bootstrap](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-procedure) methods that allow unequal [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance).

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[3\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[4\]

Wikipedia contributors, “Negative binomial regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Negative_binomial_regression>

\[5\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[6\]

M. E. Brooks *et al.*, “glmmTMB balances speed and flexibility among packages for zero-inflated generalized linear mixed modeling,” *The R Journal*, vol. 9, no. 2, pp. 378–400, 2017, doi: [10.32614/RJ-2017-066](https://doi.org/10.32614/RJ-2017-066).

\[7\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[8\]

A. Zeileis, “Object-oriented computation of sandwich estimators,” *Journal of Statistical Software*, vol. 16, no. 9, pp. 1–16, 2006, doi: [10.18637/jss.v016.i09](https://doi.org/10.18637/jss.v016.i09).

\[9\]

Wikipedia contributors, “Heteroskedasticity-consistent standard errors — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Heteroskedasticity-consistent_standard_errors>

\[10\]

Wikipedia contributors, “Poisson regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Poisson_regression>

\[11\]

Wiktionary contributors, “Structural — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/structural>

\[12\]

Wiktionary contributors, “Zero — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/zero>

\[13\]

A. Zeileis, C. Kleiber, and S. Jackman, “Regression models for count data in R,” *Journal of Statistical Software*, vol. 27, no. 8, 2008, Available: <https://www.jstatsoft.org/v27/i08/>

\[14\]

J. Mullahy, “Specification and testing of some modified count data models,” *Journal of Econometrics*, vol. 33, no. 3, pp. 341–365, 1986, doi: [10.1016/0304-4076(86)90002-3](https://doi.org/10.1016/0304-4076(86)90002-3).

\[15\]

Wikipedia contributors, “Zero-truncated Poisson distribution — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Zero-truncated_Poisson_distribution>

\[16\]

Wiktionary contributors, “Hurdle — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hurdle>

\[17\]

Wikipedia contributors, “Negative binomial distribution — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Negative_binomial_distribution>

Back to top
