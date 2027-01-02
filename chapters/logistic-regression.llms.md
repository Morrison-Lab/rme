# Models for Binary Outcomes

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Logistic regression and variations

Published

Last modified: 2027-01-02: 14:40:00 (UTC)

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
options(digits = 6)
```

# Acknowledgements

This content is adapted from:

- Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 7
- Vittinghoff et al. [\[2\]](#ref-vittinghoff2e), Chapter 5
- [David Rocke](https://dmrocke.ucdavis.edu/)’s materials from the [2021 edition of Epi 204](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html)
- Nahhas [\[3\]](#ref-NahhasIRMPHR) [Chapter 6](https://www.bookdown.org/rwnahhas/RMPH/blr.html)

# 1 Introduction

## 1.1 Bernoulli models for binary outcomes

> **NOTE:**
>
> **Exercise 1.1** What is [logistic regression](#def-logistic-regression)?

> **NOTE:**
>
> *Solution 1.1*. See [Definition 1.1](#def-logistic-regression).

> **NOTE:**
>
> **Definition 1.1 (Logistic regression model)**
>
> A **logistic regression model** is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y_1, \ldots, Y_n$ with [covariate vectors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_n$. It makes two assumptions [\[4\]](#ref-wikipedia_logistic_regression):
>
> - the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) the covariate vectors;
> - the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) ${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}} = {{\Pr\mathopen{}\left(Y_i= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}$ is the [expit](../chapters/binary-outcome-associations.llms.md#def-expit) of a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}} = {\operatorname{expit}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.1}$$
>
> [Definition: expit function, logistic function, inverse-logit function](../chapters/binary-outcome-associations.llms.md#def-expit) defines the expit later on this page. Using such a model is called *logistic regression*.

> **NOTE:**
>
> **Exercise 1.2 (Examples of binary outcomes)** What are some examples of [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) in the health sciences?

> **NOTE:**
>
> *Solution 1.2*. Examples of [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) include:
>
> - exposure (exposed vs unexposed)
> - disease (diseased vs healthy)
> - recovery (recovered vs unrecovered)
> - relapse (relapse vs remission)
> - return to hospital (returned vs not)
> - vital status (dead vs alive)

[Logistic regression](#def-logistic-regression) uses the [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) distribution to model the outcome variable, conditional on one or more covariates.

> **NOTE:**
>
> **Exercise 1.3** Write down a mathematical definition of the Bernoulli distribution.

> **NOTE:**
>
> *Solution 1.3*. A [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $X$ has the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) with [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\pi\in [0, 1]$ if:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(X= x\right)\mathclose{}} &\stackrel{\text{def}}{=}\text{1}_{x\in {\mathopen{}\left\{0,1\right\}\mathclose{}}}\pi^{x}(1-\pi)^{1-x}\\ % <!-- check-informal-definitions: allow: this recalls the linked definition on pds -->
> &= \begin{cases}
> \pi, & x= 1\\
> 1-\pi, & x= 0
> \end{cases}
> \end{aligned}
> \tag{1.2}$$

## 1.2 Logistic regression versus linear regression

[Logistic regression](#def-logistic-regression) differs from linear regression, which uses the Gaussian (“normal”) distribution to model the outcome variable, conditional on the covariates.

> **NOTE:**
>
> **Exercise 1.4** Recall: what kinds of outcomes is linear regression used for?

> **NOTE:**
>
> *Solution 1.4*. Linear regression is typically used for numerical outcomes that aren’t event counts or waiting times for an event.
>
> Examples of outcomes that are often analyzed using linear regression include:
>
> - weight
> - height
> - income
> - prices

This chapter assumes familiarity with the measures of association for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) — [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) and ratios, [odds](../chapters/binary-outcome-associations.llms.md#def-odds), [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR), and the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) and [expit](../chapters/binary-outcome-associations.llms.md#def-expit) functions — which are reviewed in [Measures of Association for Binary Outcomes](../chapters/binary-outcome-associations.llms.md).

# 2 Introduction to logistic regression

## 2.1 Lectures and videos

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Introduction to Logistic Regression*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-03-30.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-1%20Introduction%20to%20Logistic%20Regression.pdf)) continues from [risks and odds ratios](../chapters/binary-outcome-associations.llms.md) to [generalized linear models](../chapters/Intro-to-GLMs.llms.md#def-glm), the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) link, and fitting and interpreting [logistic regression models](#def-logistic-regression) in R [\[5\]](#ref-rocke2021epi204).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*StatQuest: Logistic Regression*](https://www.youtube.com/watch?v=yIYKR4sgzI8) gives a visual overview of logistic regression: modeling the probability of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), and fitting the model by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) rather than least squares [\[6\]](#ref-starmer-statquest).

> **TIP:**
>
> Richard McElreath’s [*Modeling Events*](https://www.youtube.com/watch?v=RuBUVQELw-c) (Statistical Rethinking 2026, Lecture A09) accompanies Chapters 10 and 11 of McElreath [\[7\]](#ref-statrethink2e), which cover generalized linear models for binary and count outcomes. The lecture fits these models using Bayesian inference rather than the maximum likelihood estimation used in this chapter [\[8\]](#ref-mcelreath2026rethinking).

## 2.2 Logistic regression with one predictor

- In [the OC-MI example](../chapters/binary-outcome-associations.llms.md#exm-oc-mi), we estimated the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) and the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of MI for two groups, defined by oral contraceptive use.

- If the predictor is quantitative (dose) or there is more than one predictor, the task becomes more difficult.

- In this case, we will use [logistic regression](#def-logistic-regression), which is a generalization of the linear [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) you have been using that can account for a binary response instead of a continuous one.

### 2.2.1 Independent binary outcomes - general

> **NOTE:**
>
> **Exercise 2.1 (Derive the likelihood of independent binary outcomes)** Let $Y_1, \ldots, Y_{n}$ be [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var), and let $\pi_i$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $Y_i = 1$, which can be different for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$.
>
> Derive the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the [observed values](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $y_1, \ldots, y_{n}$ as a function of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}= {\mathopen{}\left(\pi_1, \ldots, \pi_{n}\right)\mathclose{}}^{\top}$.

> **NOTE:**
>
> *Solution 2.1* (Multiply one likelihood factor per observation). The [likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) $\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{}$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of its [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization):
>
> - **If** $y_i = 1$: the factor is ${\Pr\mathopen{}\left(Y_i = 1\right)\mathclose{}} = \pi_i$.
> - **If** $y_i = 0$: the factor is ${\Pr\mathopen{}\left(Y_i = 0\right)\mathclose{}} = 1 - \pi_i$.
>
> One [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) covers both values, because a number to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) 1 is itself, and a number to the power 0 is 1:
>
> $$\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{} = \pi_i^{y_i} \mathopen{}\left(1 - \pi_i\right)\mathclose{}^{1-y_i} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.1}$$
>
> The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of all the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is therefore:
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(Y_1 = y_1, \ldots, Y_{n} = y_{n}\right)\mathclose{}}
> \\ &\quad \text{(definition of the likelihood)}
> \\ &= \prod_{i=1}^n{\Pr\mathopen{}\left(Y_i = y_i\right)\mathclose{}}
> \\ &\quad \text{(the outcomes are independent)}
> \\ &= \prod_{i=1}^n\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{}
> \\ &\quad \text{(definition of the likelihood factor)}
> \\ &= \prod_{i=1}^n\pi_i^{y_i} \mathopen{}\left(1 - \pi_i\right)\mathclose{}^{1-y_i} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute each factor)}
> \end{aligned}
> \tag{2.2}$$

> **NOTE:**
>
> **Theorem 2.1 (The likelihood of independent binary outcomes is a product of event and non-event probabilities)** Let $Y_1, \ldots, Y_{n}$ be [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var), and let $\pi_i$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $Y_i = 1$, which can be different for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the [observed values](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $y_1, \ldots, y_{n}$ is the product of one factor per observation: $\pi_i$ for each [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and $1 - \pi_i$ for each non-event:
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}} = \prod_{i=1}^n\pi_i^{y_i} \mathopen{}\left(1 - \pi_i\right)\mathclose{}^{1-y_i} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.3}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.1](#exr-bernoulli-likelihood-general), worked in [Solution 2.1](#sol-bernoulli-likelihood-general).

> **NOTE:**
>
> **Example 2.1 (Likelihood of three binary outcomes)**
>
> Suppose that three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) have the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) 1, 0, and 1, and that their [event probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) are 0.8, 0.3, and 0.6. The second observation is a non-event, so its [likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) is $1 - 0.3 = 0.7$. According to [Equation 2.3](#eq-bernoulli-lik-general), the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is:
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}}
> &= \pi_1 \mathopen{}\left(1 - \pi_2\right)\mathclose{} \pi_3 % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(one factor per observation)}
> \\ &= 0.8 \times 0.7 \times 0.6
> && \text{(substitute the probabilities)}
> \\ &= 0.336
> && \text{(multiply)}
> \end{aligned}
> \tag{2.4}$$
>
> R’s [`dbinom()`](https://rdrr.io/r/stats/Binomial.html) computes the same three factors:
>
> Show R code
>
> ``` downlit
> ex_y <- c(1, 0, 1)
> ex_pi <- c(0.8, 0.3, 0.6)
> ex_factors <- dbinom(ex_y, size = 1, prob = ex_pi)
> ex_factors
> #> [1] 0.8 0.7 0.6
> prod(ex_factors)
> #> [1] 0.336
> ```

> **NOTE:**
>
> **Exercise 2.2 (Derive the log-likelihood of independent binary outcomes)** In the setting of [Theorem 2.1](#thm-bernoulli-lik-general), suppose that no $\pi_i$ is 0 or 1.
>
> Derive the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of $y_1, \ldots, y_{n}$ as a function of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}$.

> **NOTE:**
>
> *Solution 2.2* (Take the logarithm of the likelihood). Let $\ell_i\mathopen{}\left(\pi_i\right)\mathclose{}$ be the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) $\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{}$ in [Equation 2.1](#eq-bernoulli-lik-factor). Then:
>
> $$\begin{aligned}
> \ell_i\mathopen{}\left(\pi_i\right)\mathclose{}
> &= {\operatorname{log}\mathopen{}\left\{\pi_i^{y_i} \mathopen{}\left(1 - \pi_i\right)\mathclose{}^{1-y_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute the likelihood factor)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\pi_i^{y_i}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathopen{}\left(1 - \pi_i\right)\mathclose{}^{1-y_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(log of a product)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + \mathopen{}\left(1 - y_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(log of a power)}
> \end{aligned}
> \tag{2.5}$$
>
> The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of all the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is therefore:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{{\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the log-likelihood)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^n\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{}\right\}\mathclose{}}
> \\ &\quad \text{(substitute the likelihood)}
> \\ &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{\mathcal{L}_i\mathopen{}\left(\pi_i\right)\mathclose{}\right\}\mathclose{}}
> \\ &\quad \text{(log of a product)}
> \\ &= \sum_{i=1}^n\ell_i\mathopen{}\left(\pi_i\right)\mathclose{}
> \\ &\quad \text{(definition of } \ell_i \text{)}
> \\ &= \sum_{i=1}^n\mathopen{}\left(y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + \mathopen{}\left(1 - y_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute } \ell_i\mathopen{}\left(\pi_i\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{2.6}$$

> **NOTE:**
>
> **Theorem 2.2 (The log-likelihood of independent binary outcomes is a sum over the observations)** Under the assumptions of [Theorem 2.1](#thm-bernoulli-lik-general), suppose also that no $\pi_i$ is 0 or 1. Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of $y_1, \ldots, y_{n}$ is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of one term per [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation): ${\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}}$ for each [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and ${\operatorname{log}\mathopen{}\left\{1 - \pi_i\right\}\mathclose{}}$ for each non-event:
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}} = \sum_{i=1}^n\mathopen{}\left(y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + \mathopen{}\left(1 - y_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{2.7}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.2](#exr-bernoulli-loglik-general), worked in [Solution 2.2](#sol-bernoulli-loglik-general).

> **NOTE:**
>
> **Example 2.2 (Log-likelihood of three binary outcomes)**
>
> Take the three [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) and [event probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of [Example 2.1](#exm-bernoulli-lik-general). R computes the [logarithms](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the three [likelihood factors](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor):
>
> Show R code
>
> ``` downlit
> # ex_factors comes from _exm-bernoulli-lik-general.qmd
> ex_log_factors <- log(ex_factors) |>
>   round(4)
> ex_log_factors
> #> [1] -0.2231 -0.3567 -0.5108
> ex_loglik <- sum(ex_log_factors)
> ex_lik <- prod(ex_factors)
> log_of_lik <- log(ex_lik) |>
>   round(4)
> ```
>
> According to [Equation 2.7](#eq-bernoulli-loglik-general), the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\pi_1\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1 - \pi_2\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\pi_3\right\}\mathclose{}}
> \\ &\quad \text{(one term per observation)}
> \\ &= {\operatorname{log}\mathopen{}\left\{0.8\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{0.7\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{0.6\right\}\mathclose{}}
> \\ &\quad \text{(substitute the probabilities)}
> \\ &\approx -0.2231 + \mathopen{}\left(-0.3567\right)\mathclose{} + \mathopen{}\left(-0.5108\right)\mathclose{}
> \\ &\quad \text{(compute the logarithms)}
> \\ &= -1.0906
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{2.8}$$
>
> The logarithm of the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) 0.336 is the same number, up to rounding: -1.0906.

### 2.2.2 Modeling $\pi_i$ as a function of $X_i$

Let $\pi_i$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $Y_i= 1$. If the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X_i$ has only a few distinct values, we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) one probability for each value.

Otherwise, we need a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model). It gives the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

$$\begin{aligned}
{\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
&= {{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
\\
&= {{g^{-1}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
\end{aligned}
\tag{2.9}$$

Here ${g^{-1}}$ is the [inverse link function](../chapters/Intro-to-GLMs.llms.md#def-inverse-link). [Logistic regression](#def-logistic-regression) uses the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit):

$${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{expit}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
\tag{2.10}$$

### 2.2.3 Meet the beetles

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
> library(glmx)
> library(dplyr)
> data(BeetleMortality, package = "glmx")
> beetles <- BeetleMortality |>
>   mutate(
>     pct = died / n,
>     survived = n - died,
>     dose_c = dose - mean(dose)
>   )
> beetles
> ```
>
> Table 2.1: Mortality rates of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [\[9\]](#ref-bliss1935beetles). The `dose` column holds the base-10 logarithm of the dose in mg/L, and the models use that logarithm. The figures show the dose itself, in mg/L, on a log-spaced axis.

In [Figure 2.1](#fig-beetles_1a), the share of beetles that died rises slowly at low doses, quickly at middle doses, and levels off at 100%.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> figure_text <- element_text(size = 18)
>
> library(ggplot2)
> plot1 <-
>   beetles |>
>   ggplot(aes(x = 10^dose, y = pct)) +
>   geom_point(aes(size = n)) +
>   scale_x_log10(breaks = c(40, 50, 60, 70, 80, 100)) +
>   xlab("Dose of CS2 (mg/L)") +
>   ylab("Mortality rate (%)") +
>   scale_y_continuous(labels = scales::percent) +
>   scale_size(range = c(1, 2)) +
>   theme(text = figure_text)
>
> print(plot1)
> ```
>
> [![Eight points of beetle mortality rate against dose, on a log-spaced axis. Mortality rises from 10% at 49 mg/L to 100% at 77 mg/L, and rises fastest between 57 and 65 mg/L.](logistic-regression_files/figure-revealjs/unnamed-chunk-3-1.png)](logistic-regression_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 2.1: Mortality rates of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [@bliss1935beetles]")
>
> Figure 2.1: Mortality rates of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [\[9\]](#ref-bliss1935beetles)

#### Why don’t we use linear regression?

[Figure 2.2](#fig-beetles_2) fits a straight line to the mortality [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). Its [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is narrow, but the observed rates follow an S shape around the line. The band shows how precisely the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) place the line, if a line is the right shape. It does not show whether a line is the right shape.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # one row for each beetle: outcome 1 for a death, 0 for a survival
> deaths <- beetles |>
>   tidyr::uncount(died, .remove = FALSE) |>
>   mutate(outcome = 1)
> survivals <- beetles |>
>   tidyr::uncount(survived, .remove = FALSE) |>
>   mutate(outcome = 0)
> beetles_long <- bind_rows(deaths, survivals) |>
>   arrange(dose, desc(outcome)) |>
>   as_tibble()
>
> # `dose` is log10 of the dose in mg/L, and the models use it as is;
> # the figures show the dose itself, in mg/L
> mg_per_l_grid <- seq(40, 100, by = 0.5)
> dose_grid <- tibble::tibble(mg_per_l = mg_per_l_grid) |>
>   mutate(dose = log10(mg_per_l))
>
> lm1 <- beetles_long |> lm(formula = outcome ~ dose)
> line_band <- lm1 |>
>   predict(newdata = dose_grid, interval = "confidence") |>
>   as_tibble() |>
>   bind_cols(dose_grid, model = "Straight line")
>
> # the "smooth" geom draws a fitted curve and its band from these columns
> band_aes <- aes(
>   x = mg_per_l, y = fit, ymin = lwr, ymax = upr,
>   colour = model, fill = model
> )
>
> # one color per model, the same in every figure
> model_colours <- c(
>   "Straight line" = "#D55E00",
>   "Log-transform dose" = "#0072B2",
>   "Logistic regression" = "#009E73"
> )
> colour_scales <- c("colour", "fill")
>
> plot2 <- plot1 +
>   stat_identity(band_aes, line_band, geom = "smooth", inherit.aes = FALSE) +
>   scale_colour_manual(values = model_colours, aesthetics = colour_scales) +
>   labs(colour = "Model", fill = "Model", size = "") +
>   theme(legend.box = "vertical")
>
> study_doses <- c(49, 77)
> shown_risks <- c(0, 1.1)
> plot2 + coord_cartesian(xlim = study_doses, ylim = shown_risks)
> ```
>
> [![Percent of beetles that died against dose, for doses of 49 to 77 mg/L, with a rising straight line and a narrow shaded band around it. The eight points follow an S shape around the line: above it at the lowest dose, below it at the third and fourth doses, above it at the fifth to seventh doses, and below it at the highest dose, where the line is above 100%.](logistic-regression_files/figure-revealjs/beetles-straight-line-1.png)](logistic-regression_files/figure-revealjs/beetles-straight-line-1.png "Figure 2.2: Straight-line model for the mortality of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [@bliss1935beetles], with a pointwise 95% confidence band.")
>
> Figure 2.2: Straight-line model for the mortality of adult flour beetles after five hours’ [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to gaseous carbon disulphide [\[9\]](#ref-bliss1935beetles), with a pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

#### Zoom out

In [Figure 2.3](#fig-beetles_3), the line is below 0% at low doses and above 100% at high doses. At both ends, every value in the [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is impossible for a percentage of beetles.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot2
> ```
>
> [![The same straight line and band, drawn for doses of 40 to 100 mg/L. At 40 mg/L the whole band is below 0%, near minus 40%. At 100 mg/L the whole band is above 100%, near 170%.](logistic-regression_files/figure-revealjs/beetles-zoom-out-1.png)](logistic-regression_files/figure-revealjs/beetles-zoom-out-1.png "Figure 2.3: The straight-line model of beetle mortality in Figure 2.2, drawn for doses from 40 to 100 mg/L, with its pointwise 95% confidence band.")
>
> Figure 2.3: The straight-line model of beetle mortality in [Figure 2.2](#fig-beetles_2), drawn for doses from 40 to 100 mg/L, with its pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

#### log transformation of dose?

Taking the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the dose variable hardly changes the fit in [Figure 2.4](#fig-beetles_4).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> lm2 <- beetles_long |> lm(formula = outcome ~ log(dose))
> log_dose_band <- lm2 |>
>   predict(newdata = dose_grid, interval = "confidence") |>
>   as_tibble() |>
>   bind_cols(dose_grid, model = "Log-transform dose")
>
> plot3 <- plot2 +
>   stat_identity(band_aes, log_dose_band, geom = "smooth", inherit.aes = FALSE)
> plot3
> ```
>
> [![Two fitted curves with shaded bands for doses of 40 to 100 mg/L. The curve for the log-transformed dose lies almost on top of the straight line, and both bands leave the range from 0% to 100% at both ends.](logistic-regression_files/figure-revealjs/beetles-log-dose-1.png)](logistic-regression_files/figure-revealjs/beetles-log-dose-1.png "Figure 2.4: Models of beetle mortality [@bliss1935beetles] that are linear in the dose variable and in its logarithm, with pointwise 95% confidence bands.")
>
> Figure 2.4: Models of beetle mortality [\[9\]](#ref-bliss1935beetles) that are linear in the dose variable and in its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

#### Logistic regression

The [logistic regression](#def-logistic-regression) curve in [Figure 2.5](#fig-beetles_5) follows the S shape of the observed [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). We compute its [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds) and convert its two ends to [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), so the band stays between 0% and 100%.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_grouped <- beetles |>
>   glm(formula = cbind(died, survived) ~ dose, family = "binomial")
> stopifnot(beetles_glm_grouped$converged)
>
> # the interval is computed on the log-odds scale,
> # and plogis() converts its limits to probabilities
> logistic_link <- beetles_glm_grouped |>
>   predict(newdata = dose_grid, type = "link", se.fit = TRUE)
> logistic_band <- dose_grid |>
>   mutate(
>     model = "Logistic regression",
>     fit = plogis(logistic_link$fit),
>     lwr = plogis(logistic_link$fit - qnorm(0.975) * logistic_link$se.fit),
>     upr = plogis(logistic_link$fit + qnorm(0.975) * logistic_link$se.fit)
>   )
>
> plot4 <- plot3 +
>   stat_identity(band_aes, logistic_band, geom = "smooth", inherit.aes = FALSE)
> plot4
> ```
>
> [![The two nearly straight curves of the linear models, and an S-shaped logistic regression curve, each with a shaded band. The logistic curve starts near 0% at 40 mg/L, rises steeply between 50 and 70 mg/L, and levels off near 100%. Its band stays between 0% and 100%, and narrows to almost nothing at both ends.](logistic-regression_files/figure-revealjs/beetles-logistic-1.png)](logistic-regression_files/figure-revealjs/beetles-logistic-1.png "Figure 2.5: Logistic regression model of beetle mortality [@bliss1935beetles] beside the two linear models from Figure 2.4, with pointwise 95% confidence bands.")
>
> Figure 2.5: [Logistic regression model](#def-logistic-regression) of beetle mortality [\[9\]](#ref-bliss1935beetles) beside the two linear models from [Figure 2.4](#fig-beetles_4), with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

### 2.2.4 Three parts to regression models

- What distribution does the outcome have for a specific subpopulation defined by covariates? (outcome model)

- How does the combination of covariates relate to the mean? (link function)

- How do the covariates combine? ([linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction))

### 2.2.5 Fitting and manipulating logistic regression models in R

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(glmx)
> library(dplyr)
> data(BeetleMortality)
> beetles <- BeetleMortality |>
>   mutate(
>     pct = died / n,
>     survived = n - died
>   )
>
> beetles_glm_grouped <-
>   beetles |>
>   glm(
>     formula = cbind(died, survived) ~ dose,
>     family = "binomial"
>   )
>
> library(parameters)
> beetles_glm_grouped |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter   | Log-Odds |  SE  |      95% CI      |   z    |    p    |
> |:------------|:--------:|:----:|:----------------:|:------:|:-------:|
> | (Intercept) |  -60.72  | 5.18 | (-71.44, -51.08) | -11.72 | \< .001 |
> | dose        |  34.27   | 2.91 |  (28.85, 40.30)  | 11.77  | \< .001 |
>
> Table 2.2: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](#def-logistic-regression) for beetle deaths by dose, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the [number](https://morrison-lab.github.io/sds/data.html#def-count) of deaths at each dose.

#### Fitted values

[Fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are provided on the [probability scale](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ([Table 2.3](#tbl-beetles-model-fitted-values)).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles |>
>   dplyr::transmute(
>     dose,
>     `fitted()` = fitted(beetles_glm_grouped),
>     `predict()` = predict(beetles_glm_grouped, type = "response")
>   ) |>
>   knitr::kable(digits = 4)
> ```
>
> |   dose | fitted() | predict() |
> |-------:|---------:|----------:|
> | 1.6907 |   0.0586 |    0.0586 |
> | 1.7242 |   0.1640 |    0.1640 |
> | 1.7552 |   0.3621 |    0.3621 |
> | 1.7842 |   0.6053 |    0.6053 |
> | 1.8113 |   0.7952 |    0.7952 |
> | 1.8369 |   0.9032 |    0.9032 |
> | 1.8610 |   0.9552 |    0.9552 |
> | 1.8839 |   0.9790 |    0.9790 |
>
> Table 2.3: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death at each beetle dose, from [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) and from [`predict()`](https://rdrr.io/r/stats/predict.html) with `type = "response"`.

#### Count scale

For grouped data, we can convert to the count scale by multiplying by the group size:

Show R code

``` downlit
beetles$n * fitted(beetles_glm_grouped)
#>        1        2        3        4        5        6        7        8 
#>  3.45746  9.84167 22.45138 33.89763 50.09582 53.29091 59.22216 58.74296
```

#### Logit scale

Show R code

``` downlit
predict(beetles_glm_grouped, type = "link")
#>         1         2         3         4         5         6         7         8 
#> -2.776615 -1.628559 -0.566179  0.427661  1.356386  2.233707  3.059622  3.844412
```

Converting between [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) and probability scales works as expected:

Show R code

``` downlit
predict(beetles_glm_grouped, type = "link") |> arm::invlogit()
#>        1        2        3        4        5        6        7        8 
#> 0.058601 0.164028 0.362119 0.605315 0.795172 0.903236 0.955196 0.979049
predict(beetles_glm_grouped, type = "response")
#>        1        2        3        4        5        6        7        8 
#> 0.058601 0.164028 0.362119 0.605315 0.795172 0.903236 0.955196 0.979049

predict(beetles_glm_grouped, type = "response") |> arm::logit()
#>         1         2         3         4         5         6         7         8 
#> -2.776615 -1.628559 -0.566179  0.427661  1.356386  2.233707  3.059622  3.844412
predict(beetles_glm_grouped, type = "link")
#>         1         2         3         4         5         6         7         8 
#> -2.776615 -1.628559 -0.566179  0.427661  1.356386  2.233707  3.059622  3.844412
```

`type = "terms"` is confusing, because the variables get centered:

Show R code

``` downlit
predict(beetles_glm_grouped, type = "terms")
#>        dose
#> 1 -3.520419
#> 2 -2.372363
#> 3 -1.309983
#> 4 -0.316144
#> 5  0.612582
#> 6  1.489902
#> 7  2.315817
#> 8  3.100608
#> attr(,"constant")
#> [1] 0.743804
coef(beetles_glm_grouped)["dose"] * beetles$dose
#> [1] 57.9408 59.0889 60.1513 61.1451 62.0738 62.9512 63.7771 64.5619
```

We can construct the link-scale predictions from the terms:

Show R code

``` downlit
terms_pred <- predict(beetles_glm_grouped, type = "terms")
terms_pred + attr(terms_pred, "constant")
#>        dose
#> 1 -2.776615
#> 2 -1.628559
#> 3 -0.566179
#> 4  0.427661
#> 5  1.356386
#> 6  2.233707
#> 7  3.059622
#> 8  3.844412
#> attr(,"constant")
#> [1] 0.743804
predict(beetles_glm_grouped, type = "link")
#>         1         2         3         4         5         6         7         8 
#> -2.776615 -1.628559 -0.566179  0.427661  1.356386  2.233707  3.059622  3.844412
```

#### Individual observations

[Table 2.4](#tbl-beetles-long) shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with one row for each beetle.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_long
> ```
>
> Table 2.4: The beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in long format, with one row for each beetle.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_ungrouped <-
>   beetles_long |>
>   glm(
>     formula = outcome ~ dose,
>     family = "binomial"
>   )
>
> beetles_glm_ungrouped |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter   | Log-Odds |  SE  |      95% CI      |   z    |    p    |
> |:------------|:--------:|:----:|:----------------:|:------:|:-------:|
> | (Intercept) |  -60.72  | 5.18 | (-71.44, -51.08) | -11.72 | \< .001 |
> | dose        |  34.27   | 2.91 |  (28.85, 40.30)  | 11.77  | \< .001 |
>
> Table 2.5: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](#def-logistic-regression) for beetle deaths by dose, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to one [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) per beetle.

> **NOTE:**
>
> **Exercise 2.3 (Compare grouped and individual fits)** Compare the model in [Table 2.5](#tbl-beetles-model-ungrouped) with the grouped-observations model in [Table 2.2](#tbl-beetles-model-grouped).

> **NOTE:**
>
> *Solution 2.3*.
>
> They seem the same! But not quite:
>
> Show R code
>
> ``` downlit
> logLik(beetles_glm_grouped)
> #> 'log Lik.' -18.7151 (df=2)
> logLik(beetles_glm_ungrouped)
> #> 'log Lik.' -186.235 (df=2)
> ```
>
> The difference is due to the binomial coefficient $\binom{n}{x}$ which isn’t included in the individual-observations (Bernoulli) version of the model.

# 3 Derivatives of logistic regression functions

In order to interpret [logistic regression models](#def-logistic-regression) and find their [MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), we will need to compute various [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative). This section compiles some useful results.

## 3.1 Derivatives of odds function

> **NOTE:**
>
> **Theorem 3.1 (Derivative of odds function)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, and [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \omega}{d \pi}$ of the odds with respect to the probability is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) ${\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}$ of the probability $1-\pi$ of no event:
>
> $$\begin{aligned}
> {{\operatorname{odds}}'\mathopen{}\left\{\pi\right\}\mathclose{}} &= \frac{d \omega}{d \pi}
> \\ &= \frac{1}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> \end{aligned}
> \tag{3.1}$$

> **NOTE:**
>
> *Proof*. Express the [odds in terms of the probability](../chapters/binary-outcome-associations.llms.md#thm-prob-to-odds), then use the [quotient rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-quotient-rule):
>
> $$\begin{aligned}
> \frac{d \omega}{d \pi} &= \frac{d }{d \pi}\mathopen{}\left(\frac{\pi}{1-\pi}\right)\mathclose{}
> \\ &\quad \text{(odds as a function of probability)}
> \\ &= \frac{1}{1-\pi} \cdot\frac{d \pi}{d \pi} - \frac{\pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}} \cdot\frac{d (1-\pi)}{d \pi}
> \\ &\quad \text{(quotient rule)}
> \\ &= \frac{1}{1-\pi} \cdot 1 - \frac{\pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}} \cdot(-1)
> \\ &\quad \text{(differentiate each part)}
> \\ &= \frac{1}{1-\pi} + \frac{\pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> \\ &\quad \text{(multiply)}
> \\ &= \frac{1-\pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}} + \frac{\pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> \\ &\quad \text{(common denominator)}
> \\ &= \frac{1-\pi+ \pi}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> \\ &\quad \text{(add the fractions)}
> \\ &= \frac{1}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> \\ &\quad \text{(} {-\pi} + \pi= 0 \text{)}
> \end{aligned}
> \tag{3.2}$$

> **NOTE:**
>
> **Corollary 3.1 (Derivative of odds function in terms of odds)** By [Theorem 3.1](#thm-deriv-odds), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ with respect to the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of one plus the odds:
>
> $$\frac{d \omega}{d \pi} = {\mathopen{}\left(1+\omega\right)\mathclose{}}^{2} \tag{3.3}$$

> **NOTE:**
>
> *Proof*. Use the [identity for one plus the odds](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent):
>
> $$\begin{aligned}
> \frac{d \omega}{d \pi} &= \frac{1}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> && \text{(derivative of odds function)}
> \\ &= {\mathopen{}\left(\frac{1}{1-\pi}\right)\mathclose{}}^{2}
> && \text{(square of a reciprocal)}
> \\ &= {\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}
> && \text{(substitute } \frac{1}{1-\pi} = 1+\omega\text{)}
> \end{aligned}
> \tag{3.4}$$

## 3.2 Derivatives of inverse-odds function

> **NOTE:**
>
> **Theorem 3.2 (The derivative of probability by odds is the square of the probability of no event)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ and [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \pi}{d \omega}$ of the probability $\pi$ with respect to the odds is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) ${\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}$ of the probability $1-\pi$ of no event, which is also the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the square of one plus the odds:
>
> $$\begin{aligned}
> {{\operatorname{invodds}}'\mathopen{}\left\{\omega\right\}\mathclose{}} &= \frac{d \pi}{d \omega}
> && \text{(two notations for the derivative)}
> \\ &= {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
> && \text{(in terms of the probability)}
> \\ &= \frac{1}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
> && \text{(in terms of the odds)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> *Proof*. Use the [inverse function rule](https://en.wikipedia.org/wiki/Inverse_function_rule), [Theorem 3.1](#thm-deriv-odds), and [one minus the inverse odds](../chapters/binary-outcome-associations.llms.md#lem-one-minus-odds-inv):
>
> $$\begin{aligned}
> \frac{d \pi}{d \omega} &= {\mathopen{}\left(\frac{d \omega}{d \pi}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(inverse function rule)}
> \\ &= {\mathopen{}\left(\frac{1}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(derivative of odds function)}
> \\ &= {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
> \\ &\quad \text{(reciprocal of a reciprocal)}
> \\ &= {\mathopen{}\left(\frac{1}{1+\omega}\right)\mathclose{}}^{2}
> \\ &\quad \text{(substitute } 1-\pi= \frac{1}{1+\omega} \text{)}
> \\ &= \frac{1}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
> \\ &\quad \text{(square of a reciprocal)}
> \end{aligned}
> \tag{3.6}$$

We can also [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [inverse-odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds) directly, using the [quotient rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-quotient-rule):

$$\begin{aligned}
\frac{d \pi}{d \omega} &= \frac{d }{d \omega}\mathopen{}\left(\frac{\omega}{1+\omega}\right)\mathclose{}
\\ &\quad \text{(probability as a function of odds)}
\\ &= \frac{1}{1+\omega} \cdot\frac{d \omega}{d \omega} - \frac{\omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}} \cdot\frac{d (1+\omega)}{d \omega}
\\ &\quad \text{(quotient rule)}
\\ &= \frac{1}{1+\omega} \cdot 1 - \frac{\omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}} \cdot 1
\\ &\quad \text{(differentiate each part)}
\\ &= \frac{1}{1+\omega} - \frac{\omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
\\ &\quad \text{(multiply)}
\\ &= \frac{1+\omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}} - \frac{\omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
\\ &\quad \text{(common denominator)}
\\ &= \frac{1+\omega- \omega}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
\\ &\quad \text{(subtract the fractions)}
\\ &= \frac{1}{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}
\\ &\quad \text{(} \omega- \omega= 0 \text{)}
\\ &= {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
\\ &\quad \text{(one minus the probability)}
\end{aligned}
\tag{3.7}$$

## 3.3 Derivatives of logit function

> **NOTE:**
>
> **Lemma 3.1 (Derivative of log-odds by odds)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has positive [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ and [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \eta}{d \omega}$ of the log-odds with respect to the odds is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the odds:
>
> $$\frac{d \eta}{d \omega} = \frac{1}{\omega} \tag{3.8}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{d \eta}{d \omega} &= \frac{d }{d \omega}{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}
> && \text{(definition of log-odds)}
> \\ &= \frac{1}{\omega}
> && \text{(derivative of the natural log)}
> \end{aligned}
> \tag{3.9}$$

> **NOTE:**
>
> **Theorem 3.3 (The derivative of log-odds by odds is the probability of no event over the probability of the event)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of its [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ with respect to its [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ is the probability of no event divided by the probability of the event:
>
> $$\frac{d \eta}{d \omega} = \frac{1-\pi}{\pi} \tag{3.10}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{d \eta}{d \omega} &= \frac{1}{\omega}
> && \text{(derivative of log-odds by odds)}
> \\ &= \frac{1-\pi}{\pi}
> && \text{(odds as a function of probability)}
> \end{aligned}
> \tag{3.11}$$

> **NOTE:**
>
> **Theorem 3.4 (Derivative of log-odds by probability)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of its [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ with respect to that probability is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the probability of the event times the probability of no event:
>
> $$\frac{d \eta}{d \pi} = \frac{1}{\pi(1-\pi)} \tag{3.12}$$

> **NOTE:**
>
> *Proof*. Use [Theorem 3.3](#thm-d_logodds-d_odds), [Theorem 3.1](#thm-deriv-odds), and the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule):
>
> $$\begin{aligned}
> \frac{d \eta}{d \pi} &= \frac{d \eta}{d \omega} \cdot\frac{d \omega}{d \pi}
> && \text{(chain rule)}
> \\ &= \frac{1-\pi}{\pi} \cdot\frac{1}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}
> && \text{(substitute both derivatives)}
> \\ &= \frac{1}{\pi(1-\pi)}
> && \text{(divide top and bottom by } 1-\pi\text{)}
> \end{aligned}
> \tag{3.13}$$

> **NOTE:**
>
> **Corollary 3.2 (Derivative of logit function)** By [Theorem 3.4](#thm-d_logodds-d_prob), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\operatorname{logit}'(\pi)$ of the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) at a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of that probability times one minus it:
>
> $$\operatorname{logit}'(\pi) = \frac{1}{\pi(1-\pi)} \tag{3.14}$$

> **NOTE:**
>
> *Proof*. Use the [logit form of the log-odds](../chapters/binary-outcome-associations.llms.md#cor-logodds-logit):
>
> $$\begin{aligned}
> \operatorname{logit}'(\pi) &= \frac{d }{d \pi} {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}
> \\ &\quad \text{(Lagrange notation rewritten in Leibniz notation)}
> \\ &= \frac{d \eta}{d \pi}
> \\ &\quad \text{(log-odds via the logit function: } {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = \eta\text{)}
> \\ &= \frac{1}{\pi(1-\pi)}
> \\ &\quad \text{(derivative of log-odds by probability)}
> \end{aligned}
> \tag{3.15}$$

## 3.4 Derivatives of expit function

> **NOTE:**
>
> **Lemma 3.2 (Derivative of odds w.r.t. log-odds)** The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ with respect to the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ is the odds:
>
> $$\frac{d \omega}{d \eta} = \omega \tag{3.16}$$

> **NOTE:**
>
> *Proof*. Use [the odds from the log-odds](../chapters/binary-outcome-associations.llms.md#lem-odds-from-logodds) and [the derivative of the exponential function](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-deriv-exp):
>
> $$\begin{aligned}
> \frac{d \omega}{d \eta} &= \frac{d }{d \eta} {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}
> && \text{(odds from log-odds)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}
> && \text{(derivative of the exponential)}
> \\ &= \omega
> && \text{(odds from log-odds)}
> \end{aligned}
> \tag{3.17}$$

> **NOTE:**
>
> **Theorem 3.5 (The derivative of odds w.r.t. log-odds is the probability of the event over the probability of no event)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of its [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ with respect to its [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ is the probability of the event divided by the probability of no event:
>
> $$\frac{d \omega}{d \eta} = \frac{\pi}{1-\pi} \tag{3.18}$$

> **NOTE:**
>
> *Proof*. Use [Lemma 3.2](#lem-deriv-invodds) and then express the [odds in terms of the probability](../chapters/binary-outcome-associations.llms.md#thm-prob-to-odds):
>
> $$\begin{aligned}
> \frac{d \omega}{d \eta} &= \omega
> && \text{(derivative of odds w.r.t. log-odds)}
> \\ &= \frac{\pi}{1-\pi}
> && \text{(odds as a function of probability)}
> \end{aligned}
> \tag{3.19}$$

> **NOTE:**
>
> **Theorem 3.6 (Derivative of probability w.r.t. log-odds)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, neither 0 nor 1, then the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of that probability with respect to the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ is the probability of the event times the probability of no event:
>
> $$\frac{d \pi}{d \eta} = \pi(1-\pi) \tag{3.20}$$

> **NOTE:**
>
> *Proof*. Use the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule), [Theorem 3.5](#thm-d_odds-d_logodds), and [Theorem 3.2](#thm-deriv-invodds):
>
> $$\begin{aligned}
> \frac{d \pi}{d \eta} &= {{\color{green}{\frac{d \omega}{d \eta}}}} \cdot{{\color{teal}{\frac{d \pi}{d \omega}}}}
> && \text{(chain rule)}
> \\ &= {{\color{green}{\frac{\pi}{1-\pi}}}} \cdot{{\color{teal}{{\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}}}}
> && \text{(substitute both derivatives)}
> \\ &= \pi(1-\pi)
> && \text{(divide top and bottom by } 1-\pi\text{)}
> \end{aligned}
> \tag{3.21}$$
>
> Alternatively, use the [inverse function rule](https://en.wikipedia.org/wiki/Inverse_function_rule) and [Theorem 3.4](#thm-d_logodds-d_prob):
>
> $$\begin{aligned}
> \frac{d \pi}{d \eta} &= {\mathopen{}\left(\frac{d \eta}{d \pi}\right)\mathclose{}}^{-1}
> && \text{(inverse function rule)}
> \\ &= {\mathopen{}\left(\frac{1}{\pi(1-\pi)}\right)\mathclose{}}^{-1}
> && \text{(derivative of log-odds by probability)}
> \\ &= \pi(1-\pi)
> && \text{(reciprocal of a reciprocal)}
> \end{aligned}
> \tag{3.22}$$

> **NOTE:**
>
> **Corollary 3.3 (Derivative of probability w.r.t. linear predictor as a variance)** Suppose the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ is [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) for people whose [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ equals $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. Let the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of $Y= 1$ be $\pi= {{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$, neither 0 nor 1, and let the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta$ equal the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds). Then by [Theorem 3.6](#thm-d_prob-d_logodds), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \pi}{d \eta}$ of the probability $\pi$ with respect to the linear predictor is the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) ${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ of the outcome:
>
> $$\frac{d \pi}{d \eta} = {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \tag{3.23}$$

> **NOTE:**
>
> *Proof*. First find the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance), using the [simplified expression for variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-variance), the [expected square of a Bernoulli variable](https://morrison-lab.github.io/pds/expectation.html#exm-lotus), and the [mean of a Bernoulli variable](https://morrison-lab.github.io/pds/expectation.html#thm-bernoulli-mean):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} &= {{\mathbb{E}\mathopen{}\left[Y^2 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} - {\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}}^{2}
> \\ &\quad \text{(simplified variance)}
> \\ &= \pi- {\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}\right)\mathclose{}}^{2}
> \\ &\quad \text{(expected square: } {{\mathbb{E}\mathopen{}\left[Y^2 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \pi\text{)}
> \\ &= \pi- {\mathopen{}\left(\pi\right)\mathclose{}}^{2}
> \\ &\quad \text{(Bernoulli mean: } {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \pi\text{)}
> \\ &= \pi(1-\pi)
> \\ &\quad \text{(factor out } \pi\text{)}
> \end{aligned}
> \tag{3.24}$$
>
> The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) has the same value:
>
> $$\begin{aligned}
> \frac{d \pi}{d \eta} &= \pi(1-\pi)
> \\ &\quad \text{(derivative of probability w.r.t. log-odds)}
> \\ &= {{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \\ &\quad \text{(conditional variance)}
> \end{aligned}
> \tag{3.25}$$

> **NOTE:**
>
> **Corollary 3.4 (Derivative of expit)** By [Theorem 3.6](#thm-d_prob-d_logodds), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\operatorname{expit}'\mathopen{}\left\{\eta\right\}\mathclose{}}$ of the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) at [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ is the value of that function times one minus that value:
>
> $${\operatorname{expit}'\mathopen{}\left\{\eta\right\}\mathclose{}} = {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}(1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}) \tag{3.26}$$

> **NOTE:**
>
> *Proof*. Use the [expit form of the probability](../chapters/binary-outcome-associations.llms.md#thm-expit-prob-logodds):
>
> $$\begin{aligned}
> {\operatorname{expit}'\mathopen{}\left\{\eta\right\}\mathclose{}} &= \frac{d \pi}{d \eta}
> \\ &\quad \text{(probability via the expit function: } \pi= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \text{)}
> \\ &= \pi(1-\pi)
> \\ &\quad \text{(derivative of probability w.r.t. log-odds)}
> \\ &= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}(1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}})
> \\ &\quad \text{(substitute } \pi= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{3.27}$$

> **NOTE:**
>
> **Example 3.1 (Slope of expit for the beetles model)**
>
> Show R code
>
> ``` downlit
> beetles_mid_row <- ceiling(nrow(beetles) / 2)
> beetles_dose_mid <- beetles$dose[beetles_mid_row]
> beetles_eta_mid <-
>   predict(beetles_glm_grouped, type = "link")[beetles_mid_row] |>
>   unname()
> beetles_pi_mid <-
>   predict(beetles_glm_grouped, type = "response")[beetles_mid_row] |>
>   unname()
> beetles_slope_mid <- beetles_pi_mid * (1 - beetles_pi_mid)
> ```
>
> Consider the grouped-data [logistic regression model](#def-logistic-regression) for the beetles data ([Table 2.2](#tbl-beetles-model-grouped)). At the middle (4th of 8) dose in the dataset, $x = 1.7842$, the fitted [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death is $\hat{\eta} = 0.4277$, and the fitted probability of death is $\hat{\pi} = {\operatorname{expit}\mathopen{}\left\{0.4277\right\}\mathclose{}} = 0.6053$. By [Corollary 3.4](#cor-deriv-expit), the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) of the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) at this fitted log-odds value is:
>
> $${\operatorname{expit}'\mathopen{}\left\{0.4277\right\}\mathclose{}}
> = 0.6053 \times (1 - 0.6053)
> = 0.2389
> \tag{3.28}$$
>
> [Figure 3.1](#fig-expit-slope-beetles) draws the [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line), which has this [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) and touches the [expit](../chapters/binary-outcome-associations.llms.md#def-expit) curve at the fitted log-odds.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > expit_log_odds <- seq(-4, 4, by = 0.05)
> > expit_curve <-
> >   tibble::tibble(log_odds = expit_log_odds) |>
> >   dplyr::mutate(
> >     probability = plogis(log_odds),
> >     tangent = beetles_pi_mid +
> >       beetles_slope_mid * (log_odds - beetles_eta_mid)
> >   )
> > expit_tangent <- expit_curve |>
> >   dplyr::filter(tangent >= 0, tangent <= 1)
> > expit_touch <- tibble::tibble(
> >   log_odds = beetles_eta_mid,
> >   probability = beetles_pi_mid
> > )
> >
> > ggplot2::ggplot(expit_curve) +
> >   ggplot2::aes(x = log_odds, y = probability) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_line(
> >     data = expit_tangent,
> >     ggplot2::aes(y = tangent),
> >     linetype = "dashed",
> >     color = "darkred"
> >   ) +
> >   ggplot2::geom_point(data = expit_touch, size = 3, color = "darkred") +
> >   ggplot2::labs(x = "Log-odds of death", y = "Probability of death")
> > ```
> >
> > [![S-shaped expit curve of probability against log-odds from -4 to 4. A dashed straight line touches the curve at a dot, where the log-odds are about 0.43 and the probability is about 0.61. The line and the curve almost coincide near the dot, and separate farther from it.](logistic-regression_files/figure-revealjs/expit-slope-beetles-1.png)](logistic-regression_files/figure-revealjs/expit-slope-beetles-1.png "Figure 3.1: The expit function (solid curve) and its tangent line (dashed) at the fitted log-odds of death for the middle dose in the beetles data (dot).")
> >
> > Figure 3.1: The [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) (solid curve) and its [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) (dashed) at the [fitted log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death for the middle dose in the beetles [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) (dot).
>
> Specifically, near dose $x = 1.7842$, a small increase of $\Delta\eta$ in the fitted log-odds corresponds to an increase of approximately $0.2389 \times \Delta\eta$ in the fitted probability of death.

## 3.5 Summary matrix of derivatives

Each entry gives the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the **column quantity** with respect to the **row quantity**; that is, the entry in row $i$ and column $j$ is $\frac{\partial (\text{col } j)}{\partial (\text{row } i)}$.

**Dimensions** of each entry depend on the types of the row and column quantities:

- **Scalar/scalar** (upper-left $3 \times 3$ block): row and column are both scalars ($\pi$, $\omega$, or $\eta$); derivative is a scalar.
- **Gradient** (lower-left $2 \times 3$ block): row is a $p$-vector ($\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ or $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$), column is a scalar; derivative is a $p$-vector (gradient).
- **[Jacobian](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-jacobian-matrix)** (lower-right $2 \times 2$ block): both row and column are $p$-vectors; derivative is a $p \times p$ matrix.
- **Undefined** (upper-right $3 \times 2$ block): row is a scalar ($\pi$, $\omega$, or $\eta$), column is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ or $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Each of these entries would be the derivative of a $p$-vector with respect to a scalar, which would require expressing $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ (or $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$) as a function of that scalar. No such function exists, because the map from the vector to the scalar is **not invertible**: for $p > 1$, many distinct vectors produce the same value of $\eta= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ (and hence the same $\omega$ and $\pi$), so the scalar does not determine the vector, and these derivatives are undefined.

> **NOTE:**
>
> $$\begin{array}{r|ccccc}
> & \pi& \omega& \eta& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\\
> \hline
> \pi
>   & 1
>   & {\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}
>   & \dfrac{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}{\omega}
>   & \text{undef}
>   & \text{undef} \\[10pt]
> \omega
>   & {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
>   & 1
>   & \dfrac{1}{\omega}
>   & \text{undef}
>   & \text{undef} \\[10pt]
> \eta
>   & \pi(1-\pi)
>   & \omega
>   & 1
>   & \text{undef}
>   & \text{undef} \\[10pt]
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\pi(1-\pi)}_{p \times 1}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\omega}_{p \times 1}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1}
>   & \underbrace{\mathbb{I}}_{p \times p}
>   & \mathbf{0}_{p \times p} \\[10pt]
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\pi(1-\pi)}_{p \times 1}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\omega}_{p \times 1}
>   & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{p \times 1}
>   & \mathbf{0}_{p \times p}
>   & \underbrace{\mathbb{I}}_{p \times p} \\
> \end{array}$$
>
> Table 3.1: Matrix of [logistic regression](#def-logistic-regression) derivatives ($p$ = number of predictors, $\eta\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, $\omega\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$, $\pi\stackrel{\text{def}}{=}\omega/ (1 + \omega)$). Each entry is the derivative of the **column quantity** with respect to the **row quantity**. Entries marked “undef” are not defined because the vector-to-scalar map is not invertible: the scalar row quantity does not determine the vector column quantity.

# 4 Understanding logistic regression models

## 4.1 Interpreting the coefficients

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Logistic Regression Details Pt1: Coefficients*](https://www.youtube.com/watch?v=vN5cNN2-HWE) explains how [logistic regression](#def-logistic-regression) coefficients are interpreted on the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) scale, for both continuous and [categorical predictors](https://morrison-lab.github.io/sds/data.html#def-categorical-var) [\[6\]](#ref-starmer-statquest).

> **NOTE:**
>
> **Lemma 4.1 (Derivative of log-odds w.r.t. predictor)** In a [logistic regression model](#def-logistic-regression), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}$ of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ with respect to the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\underbrace{\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{(p+1) \times 1}
> = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(p+1) \times 1}
> \tag{4.1}$$

> **NOTE:**
>
> *Proof*. [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ with respect to the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, using [the derivative of a linear combination](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-deriv-lincom):
>
> $$\begin{aligned}
> \frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}} &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}} (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(logistic regression's linear-predictor assumption)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(derivative of a linear combination w.r.t. covariate vector)}
> \end{aligned}
> \tag{4.2}$$

> **NOTE:**
>
> **Example 4.1 (Evaluating the gradient of the log-odds)**
>
> Consider a [logistic regression model](#def-logistic-regression) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), so $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= (1, x)'$, and coefficients $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= (-2, 0.5)'$. By [Lemma 4.1](#lem-d_logodds-d_x):
>
> $$\begin{aligned}
> \frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(gradient of the log-odds w.r.t. the covariates)}
> \\
> &= \underbrace{\begin{pmatrix}-2 \\ 0.5\end{pmatrix}}_{2 \times 1}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= (-2, 0.5)' \text{)}
> \end{aligned}
> \tag{4.3}$$
>
> The second entry says that increasing the predictor $x$ by one unit changes the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) by $0.5$, whatever the values of $x$ and the intercept term.

> **NOTE:**
>
> **Exercise 4.1 (Slope of the probability in a one-predictor logistic model)** Consider a [logistic regression model](#def-logistic-regression) with a single [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), $X$:
>
> $$\begin{aligned}
> Y_i\mid X_i&\ \sim_{\perp\!\!\!\perp}\ \operatorname{Ber}({\pi\mathopen{}\left(X_i\right)\mathclose{}})
> \\
> {\pi\mathopen{}\left(x\right)\mathclose{}} &= {\operatorname{expit}\mathopen{}\left\{{\eta\mathopen{}\left(x\right)\mathclose{}}\right\}\mathclose{}}
> \\
> &= {\pi\mathopen{}\left(\omega({\eta\mathopen{}\left(x\right)\mathclose{}})\right)\mathclose{}}
> \\
> {\eta\mathopen{}\left(x\right)\mathclose{}} &= \alpha + \beta x
> \end{aligned}
> \tag{4.4}$$
>
> Find $\frac{d \pi}{d x}$, the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\pi\mathopen{}\left(x\right)\mathclose{}} = {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ with respect to $x$.

> **NOTE:**
>
> *Solution 4.1*. The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ depends on $x$ alone, so its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is ordinary. Use the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule), [Theorem 3.6](#thm-d_prob-d_logodds), and [Corollary 3.3](#cor-d_pi-d_eta-var):
>
> $$\begin{aligned}
> \frac{d \pi}{d x}
> &={{\color{red}{\frac{d \pi}{d \eta}}}} \cdot{{\color{teal}{\frac{d \eta}{d x}}}}
> \\ &\quad \text{(chain rule)}
> \\ &= {{\color{red}{\pi(1-\pi)}}} \cdot{{\color{teal}{\frac{d \eta}{d x}}}}
> \\ &\quad \text{(derivative of probability w.r.t. log-odds)}
> \\ &= {{\color{red}{\pi(1-\pi)}}} \cdot{{\color{teal}{\beta}}}
> \\ &\quad \text{(differentiate } \eta= \alpha + \beta x\text{)}
> \\ &= {{\color{red}{{{\operatorname{Var}\mathopen{}\left(Y \mid X=x\right)\mathclose{}}}}}} \cdot{{\color{teal}{\beta}}}
> \\ &\quad \text{(conditional variance of a Bernoulli outcome)}
> \end{aligned}
> \tag{4.5}$$
>
> When $\beta\neq 0$, the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is steepest at $\pi= 0.5$, where $\eta= 0$. In this model, that happens at $x= -\alpha/\beta$. The slope goes to 0 as $x$ goes to $-\infty$ or $+\infty$ (compare with [the graph of the expit function](../chapters/binary-outcome-associations.llms.md#fig-expit-plot)).

> **NOTE:**
>
> **Corollary 4.1 (Derivative of the probability with respect to the predictor)** By [Theorem 3.6](#thm-d_prob-d_logodds), in the [logistic regression model](#def-logistic-regression) of [Equation 4.4](#eq-unipredictor-logreg), the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \pi}{d x}$ of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ with respect to the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x$ is the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) ${{\operatorname{Var}\mathopen{}\left(Y \mid X=x\right)\mathclose{}}}$ of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) times the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta$ of the predictor:
>
> $$\begin{aligned}
> \frac{d \pi}{d x}
> &= \pi(1-\pi) \beta
> \\
> &= {{\operatorname{Var}\mathopen{}\left(Y \mid X=x\right)\mathclose{}}} \cdot\beta
> \end{aligned}
> \tag{4.6}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 4.1](#exr-logistic-slope), worked in [Solution 4.1](#sol-logistic-slope).

> **NOTE:**
>
> **Example 4.2 (The slope of a logistic probability curve)** Suppose $\alpha = -2$ and $\beta= 0.5$ in the one-[predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) [logistic regression model](#def-logistic-regression) of [Equation 4.4](#eq-unipredictor-logreg). The R code approximates the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \pi}{d x}$ at $x= 1$ with a [central difference](https://en.wikipedia.org/wiki/Finite_difference), and compares it with the formula of [Corollary 4.1](#cor-logistic-slope):
>
> Show R code
>
> ``` downlit
> ex_alpha <- -2
> ex_beta <- 0.5
> ex_pi <- function(x) plogis(ex_alpha + ex_beta * x)
> ex_h <- 1e-6
> ex_numeric <- (ex_pi(1 + ex_h) - ex_pi(1 - ex_h)) / (2 * ex_h)
> ex_formula <- ex_pi(1) * (1 - ex_pi(1)) * ex_beta
> c(central_difference = ex_numeric, formula = ex_formula)
> #> central_difference            formula 
> #>          0.0745732          0.0745732
> ```
>
> At $x= 1$, $\pi=$ 0.1824. The central difference gives 0.07457. The formula $\pi(1-\pi)\beta$ gives 0.07457, so the two agree.
>
> [Figure 4.1](#fig-logistic-slope) draws the [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line), which has this [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) and touches the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) curve at $x= 1$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ex_grid <- seq(-6, 14, by = 0.1)
> > ex_curve <-
> >   tibble::tibble(x = ex_grid) |>
> >   dplyr::mutate(
> >     probability = ex_pi(x),
> >     tangent = ex_pi(1) + ex_formula * (x - 1)
> >   )
> > ex_tangent <- ex_curve |>
> >   dplyr::filter(tangent >= 0, tangent <= 1)
> > ex_touch <- ex_curve |>
> >   dplyr::filter(dplyr::near(x, 1))
> >
> > ggplot2::ggplot(ex_curve) +
> >   ggplot2::aes(x = x, y = probability) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_line(
> >     data = ex_tangent,
> >     ggplot2::aes(y = tangent),
> >     linetype = "dashed",
> >     color = "darkred"
> >   ) +
> >   ggplot2::geom_point(data = ex_touch, size = 3, color = "darkred") +
> >   ggplot2::labs(x = "Predictor (x)", y = "Probability of the outcome")
> > ```
> >
> > [![S-shaped curve of probability against the predictor from -6 to 14. A dashed straight line touches the curve at a dot, where the predictor is 1 and the probability is about 0.18. The curve is steeper to the right of the dot, and steepest where the predictor is 4 and the probability is 0.5.](logistic-regression_files/figure-revealjs/logistic-slope-curve-1.png)](logistic-regression_files/figure-revealjs/logistic-slope-curve-1.png "Figure 4.1: The probability of the outcome in a logistic model with intercept term -2 and coefficient 0.5 (solid curve), and its tangent line (dashed) where the predictor is 1 (dot).")
> >
> > Figure 4.1: The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in a [logistic model](#def-logistic-regression) with [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) $-2$ and [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $0.5$ (solid curve), and its [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) (dashed) where the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is 1 (dot).

> **NOTE:**
>
> See the [general procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) for full details, including how to handle [interaction terms](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) and how to set remaining covariates to their reference values.
>
> **In order to interpret** $\beta_j$: differentiate or difference ${{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}}}$ with respect to ${{\color{red}{x_j}}}$ (depending on whether $x_j$ is continuous or discrete, respectively):
>
> $$\frac{\partial}{\partial {{\color{red}{x_j}}}} {{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}}}$$
>
> **In order to find the [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle)** $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$: differentiate the [log-likelihood function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) ${{\color{teal}{\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}$ with respect to ${{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}$:
>
> $$\frac{\partial}{\partial {{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}} {{\color{teal}{\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}$$

> **NOTE:**
>
> **Exercise 4.2 (Odds ratio between two covariate patterns)** Consider the generic [logistic regression model](#def-logistic-regression):
>
> - $Y_i|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Ber}(\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i))$
> - ${\operatorname{logit}\mathopen{}\left\{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
> - $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}'\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), representing two individuals or two subpopulations. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing them is:
>
> $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \stackrel{\text{def}}{=}\frac{\omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})} \tag{4.7}$$
>
> Express this odds ratio in terms of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ and $\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$.

> **NOTE:**
>
> *Solution 4.2* (Odds ratio between two covariate patterns). $$\begin{aligned}
> \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &\stackrel{\text{def}}{=}\frac{\omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}}
> && \text{(odds from log-odds)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}}\right\}\mathclose{}}
> && \text{(quotient of exponentials)}
> \end{aligned}
> \tag{4.8}$$

> **NOTE:**
>
> **Lemma 4.2 (The odds ratio is the exponential of the difference in log-odds)** In a [logistic regression model](#def-logistic-regression), the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ minus the log-odds at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{{{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}}\right\}\mathclose{}} \tag{4.9}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 4.2](#exr-logistic-OR-general), worked in [Solution 4.2](#sol-logistic-OR).

> **NOTE:**
>
> **Definition 4.1 (Difference in log-odds)** The **difference in log-odds** between two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ minus the log-odds at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $${{\color{red}{\Delta\eta}}} \stackrel{\text{def}}{=}{{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}} \tag{4.10}$$
>
> It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $\Delta\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$, or $\Delta\eta$ for short.

> **NOTE:**
>
> **Corollary 4.2 (The odds ratio is the exponential of** $\Delta\eta$) [Lemma 4.2](#lem-logistic-OR) implies that in a [logistic regression model](#def-logistic-regression), the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [difference in log-odds](#def-difflogodds) between them:
>
> $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{{{\color{red}{\Delta\eta}}}\right\}\mathclose{}} \tag{4.11}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= {\operatorname{exp}\mathopen{}\left\{{{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}}\right\}\mathclose{}}
> \\ &\quad \text{(odds ratio from log-odds)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{{{\color{red}{\Delta\eta}}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the difference in log-odds)}
> \end{aligned}
> \tag{4.12}$$

> **NOTE:**
>
> **Exercise 4.3 (Difference in log-odds from the covariates)** In a [logistic regression model](#def-logistic-regression), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).
>
> Express the [difference in log-odds](#def-difflogodds) $\Delta\eta$ in terms of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, and the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> *Solution 4.3* (Difference in log-odds from the covariates). $$\begin{aligned}
> {{\color{red}{\Delta\eta}}}
> &\stackrel{\text{def}}{=}{{\color{red}{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}}
> && \text{(definition of the difference in log-odds)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) - (\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> && \text{(linear predictor at each pattern)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) - ({\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> && \text{(dot products as matrix products)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^{\top} - {\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}^{\top})\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(transpose of a difference)}
> \\
> &= ({{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}}})\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(matrix product as a dot product)}
> \end{aligned}
> \tag{4.13}$$

> **NOTE:**
>
> **Lemma 4.3 (The difference in log-odds is linear in the covariates)** In a [logistic regression model](#def-logistic-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [difference in log-odds](#def-difflogodds) between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${{\color{red}{\Delta\eta}}}= ({{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}}})\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{4.14}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 4.3](#exr-diff-logodds), worked in [Solution 4.3](#sol-diff-logodds).

> **NOTE:**
>
> **Definition 4.2 (Difference in covariate patterns)** The **difference in covariate patterns** between $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, denoted $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, is the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ minus the covariate pattern $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $${{\color{teal}{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} \stackrel{\text{def}}{=}{{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}}} \tag{4.15}$$

> **NOTE:**
>
> **Corollary 4.3 (The difference in log-odds is the dot product of** $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$) [Lemma 4.3](#lem-diff-logodds) implies that in a [logistic regression model](#def-logistic-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [difference in log-odds](#def-difflogodds) is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of the [difference in covariate patterns](#def-diff-covs) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${{\color{red}{\Delta\eta}}}= ({{\color{teal}{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{4.16}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\color{red}{\Delta\eta}}}
> &= ({{\color{teal}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}}})\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(difference in log-odds from the covariates)}
> \\
> &\stackrel{\text{def}}{=}({{\color{teal}{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(definition of the difference in patterns)}
> \end{aligned}
> \tag{4.17}$$

> **NOTE:**
>
> **Exercise 4.4 (Odds ratio from the difference in covariate patterns)** In a [logistic regression model](#def-logistic-regression), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).
>
> Express the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ in terms of the [difference in covariate patterns](#def-diff-covs) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> *Solution 4.4* (Odds ratio from the difference in covariate patterns). Combine [Corollary 4.2](#cor-logistic-OR) and [Corollary 4.3](#cor-diff-logodds):
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= {\operatorname{exp}\mathopen{}\left\{\Delta\eta\right\}\mathclose{}}
> && \text{(odds ratio from the difference in log-odds)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(difference in log-odds as a dot product)}
> \end{aligned}
> \tag{4.18}$$

> **NOTE:**
>
> **Theorem 4.1 (The odds ratio is the exponential of** $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$) In a [logistic regression model](#def-logistic-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of the [difference in covariate patterns](#def-diff-covs) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \tag{4.19}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 4.4](#exr-simplify-logistic-OR), worked in [Solution 4.4](#sol-simplify-logistic-OR).

> **NOTE:**
>
> **Example 4.3 (Odds ratio between adjacent beetle dose levels)**
>
> This example applies [Theorem 4.1](#thm-logistic-OR) to the `beetles` [logistic regression model](#def-logistic-regression) ([Table 2.2](#tbl-beetles-model-grouped)). The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) dose coefficient for that model is $\hat{\beta}_1 = 34.27$.
>
> Consider the two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) given by the two lowest dose levels in the `beetles` data: $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= (1, 1.7242)^{\top}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= (1, 1.6907)^{\top}$ (intercept and dose). Their [difference](#def-diff-covs) is $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= (0, 0.0335)^{\top}$.
>
> The estimated [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing these two dose levels is:
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= {\operatorname{exp}\mathopen{}\left\{(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}
> && \text{(odds ratio formula)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{0\cdot\hat{\beta}_0 + (0.0335)\cdot \hat{\beta}_1\right\}\mathclose{}}
> && \text{(expand the dot product)}
> \\
> &\approx {\operatorname{exp}\mathopen{}\left\{(0.0335)\cdot (34.27)\right\}\mathclose{}}
> && \text{(substitute } \hat{\beta}_1\text{)}
> \\
> &\approx 3.15
> && \text{(evaluate the exponential)}
> \end{aligned}
> \tag{4.20}$$
>
> An increase of $0.0335$ units in dose, the gap between the two lowest dose levels, multiplies the estimated [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of death by about $3.15$.

> **NOTE:**
>
> **Corollary 4.4 (Log odds ratio equals the difference in log-odds)** [Corollary 4.2](#cor-logistic-OR) implies that in a [logistic regression model](#def-logistic-regression), the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the [difference in log-odds](#def-difflogodds) between them:
>
> $${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} = \Delta\eta \tag{4.21}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} &= {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\Delta\eta\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(odds ratio from the difference in log-odds)}
> \\
> &= \Delta\eta
> \\ &\quad \text{(natural logarithm and exponential are inverse functions)}
> \end{aligned}
> \tag{4.22}$$

> **NOTE:**
>
> **Example 4.4 (Log odds ratio between adjacent beetle dose levels)** [Figure 4.2](#fig-log-or-beetles) shows the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death from the `beetles` model ([Table 2.2](#tbl-beetles-model-grouped)), with the two lowest dose levels marked.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > log_or_doses <- beetles |> dplyr::slice(1:2)
> > log_or_doses$logodds <- predict(
> >   beetles_glm_grouped,
> >   newdata = log_or_doses,
> >   type = "link"
> > )
> > log_or_line <- beetles
> > log_or_line$logodds <- predict(beetles_glm_grouped, type = "link")
> > log_or_low <- log_or_doses$logodds[1]
> > log_or_next <- log_or_doses$logodds[2]
> > log_or_dose_low <- log_or_doses$dose[1]
> > log_or_dose_next <- log_or_doses$dose[2]
> > diff_logodds_beetles <- log_or_next - log_or_low
> > or_beetles <- exp(diff_logodds_beetles)
> > or_beetles_rounded <- round(or_beetles, 2)
> > log_or_beetles <- log(or_beetles_rounded)
> >
> > ggplot(log_or_line) +
> >   aes(x = dose, y = logodds) +
> >   geom_line() +
> >   annotate(
> >     "segment",
> >     x = log_or_dose_low, xend = log_or_dose_next,
> >     y = log_or_low, yend = log_or_low,
> >     linetype = "dashed"
> >   ) +
> >   annotate(
> >     "segment",
> >     x = log_or_dose_next, xend = log_or_dose_next,
> >     y = log_or_low, yend = log_or_next,
> >     color = "red", linewidth = 1
> >   ) +
> >   geom_point(data = log_or_doses, size = 3) +
> >   labs(
> >     x = "Dose (log10 mg/L)",
> >     y = "Estimated log-odds of death"
> >   )
> > ```
> >
> > [![A straight line rises from log-odds of about -2.8 at dose 1.69 to about 3.9 at dose 1.88. Two points mark the lowest two doses, 1.6907 and 1.7242. A vertical red segment at dose 1.7242 runs from the height of the first point to the second point.](logistic-regression_files/figure-revealjs/log-or-beetles-1.png)](logistic-regression_files/figure-revealjs/log-or-beetles-1.png "Figure 4.2: Estimated log-odds of death for flour beetles, by dose of carbon disulfide. The red segment is the difference in log-odds between the two lowest dose levels.")
> >
> > Figure 4.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death for flour beetles, by dose of carbon disulfide. The red segment is the [difference in log-odds](#def-difflogodds) between the two lowest dose levels.
>
> The red segment runs from $-2.78$ to $-1.63$, so the estimated [difference in log-odds](#def-difflogodds) is $\widehat{\Delta\eta}\approx 1.15$.
>
> [Example 4.3](#exm-logistic-or-beetles) gives an estimated [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of about $3.15$ for the same two dose levels. Its [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is ${\operatorname{log}\mathopen{}\left\{3.15\right\}\mathclose{}} \approx 1.15$, which is that same difference in log-odds.

> **NOTE:**
>
> **Definition 4.3 (Odds multiplier)**
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ be the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a [logistic regression model](#def-logistic-regression). The **odds multiplier** of a [difference in covariate patterns](#def-diff-covs) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${\theta_{\omega}\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{4.23}$$

> **NOTE:**
>
> **Example 4.5 (Odds multipliers for a change in beetle dose)**
>
> The `beetles` model ([Table 2.2](#tbl-beetles-model-grouped)) has one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), the dose. Its [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) are $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, \text{dose})}^{\top}$, so an increase of 0.02 in the dose is $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(0, 0.02)}^{\top}$.
>
> [Figure 4.3](#fig-odds-multiplier-beetles) shows the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds multiplier](#def-odds-multiplier) for each change:
>
> - no change has odds multiplier 1;
> - an increase of 0.02 has odds multiplier 1.98;
> - a decrease of 0.02 has odds multiplier 0.50.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > change_label <- "Change in log10 of the dose (mg/L)"
> > multiplier_label <- "Odds multiplier"
> > ggplot2::ggplot(multiplier_data) +
> >   ggplot2::aes(
> >     x = dose_change,
> >     y = multiplier
> >   ) +
> >   ggplot2::geom_line(color = "#0072B2", linewidth = 1) +
> >   ggplot2::geom_point(
> >     data = multiplier_points,
> >     size = 3
> >   ) +
> >   ggplot2::labs(
> >     x = change_label,
> >     y = multiplier_label
> >   )
> > ```
> >
> > [![An increasing curve that gets steeper to the right. It passes through three marked points: 0.50 at a change of -0.02, 1 at no change, and 1.98 at a change of 0.02.](logistic-regression_files/figure-revealjs/odds-multiplier-beetles-plot-1.png)](logistic-regression_files/figure-revealjs/odds-multiplier-beetles-plot-1.png "Figure 4.3: Estimated odds multiplier of each change in dose, in the beetles model")
> >
> > Figure 4.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds multiplier](#def-odds-multiplier) of each change in dose, in the `beetles` model

> **NOTE:**
>
> **Corollary 4.5 (Odds at one covariate pattern from the odds at another)** The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ are the odds at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ times the [odds multiplier](#def-odds-multiplier) of $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot {\theta_{\omega}\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \tag{4.24}$$

> **NOTE:**
>
> *Proof*. The second step uses [Equation 4.7](#eq-def-ror) for the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), and the third step uses [Theorem 4.1](#thm-logistic-OR):
>
> $$\begin{aligned}
> \omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \frac{\omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(multiply and divide by } \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) > 0 \text{)}
> \\
> &= \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> && \text{(definition of the odds ratio)}
> \\
> &= \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(odds ratio in a logistic model)}
> \\
> &= \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot {\theta_{\omega}\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(definition of the odds multiplier)}
> \end{aligned}
> \tag{4.25}$$

> **NOTE:**
>
> **Example 4.6 (Odds of death at the second-lowest beetle dose)**
>
> In [Example 4.3](#exm-logistic-or-beetles), $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is the lowest dose level and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the next one. The code computes the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of death at both dose levels from the `beetles` model ([Table 2.2](#tbl-beetles-model-grouped)). It then multiplies the odds at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ by ${\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}$.
>
> ``` downlit
> # estimated probabilities of death at the two lowest dose levels
> beetles_low_doses <- beetles |> dplyr::slice(1:2)
> beetles_low_probs <- predict(
>   beetles_glm_grouped,
>   newdata = beetles_low_doses,
>   type = "response"
> )
> beetles_low_probs <- unname(beetles_low_probs)
> # estimated odds of death at those dose levels
> beetles_low_odds <- beetles_low_probs / (1 - beetles_low_probs)
> # exp of the dose difference times the dose coefficient
> beetles_dose_gap <- beetles$dose[2] - beetles$dose[1]
> beetles_dose_coef <- coef(beetles_glm_grouped)[["dose"]]
> beetles_gap_term <- beetles_dose_gap * beetles_dose_coef
> beetles_multiplier <- exp(beetles_gap_term)
> beetles_odds_product <- beetles_low_odds[1] * beetles_multiplier
> c(
>   odds_lowest = beetles_low_odds[1],
>   odds_next = beetles_low_odds[2],
>   lowest_times_multiplier = beetles_odds_product
> )
> #>             odds_lowest               odds_next lowest_times_multiplier 
> #>               0.0622489               0.1962121               0.1962121
> ```
>
> The estimated odds of death are $0.06225$ at the lowest dose level. Multiplying them by $3.152$ gives $0.06225 \times 3.152 = 0.1962$. That value matches the estimated odds at the next dose level, as [Corollary 4.5](#cor-odds-multiplier) states.

## 4.2 Logistic regression in case-control studies

A [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) enrolls people because of their [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). So the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) among the enrolled people are not the risks in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). Even so, we can fit a [logistic regression model](#def-logistic-regression) to them and interpret its [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) in the usual way [\[2, p. 170\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Theorem 4.2 (In a case-control study, only the intercept term of the logistic regression model is different)** Let $Y$ be a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), and suppose that a [logistic regression model](#def-logistic-regression) with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ holds in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $${\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \tag{4.26}$$
>
> Let $S$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person is in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Suppose that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being sampled depends on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), but not on the covariates:
>
> - ${{\Pr\mathopen{}\left(S \mid Y= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = s_1$ for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, where $s_1$ is positive;
> - ${{\Pr\mathopen{}\left(S \mid Y= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = s_0$ for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, where $s_0$ is positive.
>
> Then a logistic regression model also holds among the sampled people. Its [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) are the same, and its [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is $\beta_0 + {\operatorname{log}\mathopen{}\left\{s_1 / s_0\right\}\mathclose{}}$:
>
> $${\operatorname{log}\mathopen{}\left\{\frac{{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}\right\}\mathclose{}}
> = \mathopen{}\left(\beta_0 + {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0}\right\}\mathclose{}}\right)\mathclose{} + \beta_1 x_1 + \dots + \beta_p x_p
> \tag{4.27}$$

> **NOTE:**
>
> *Proof*. First, find the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) among the sampled people with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> &\frac{{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}
> \\ &= \frac{
>   {{\Pr\mathopen{}\left(S \mid Y= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> }{
>   {{\Pr\mathopen{}\left(S \mid Y= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> }
> \\ &\quad \text{(Bayes' theorem, given } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \\ &= \frac{
>   {{\Pr\mathopen{}\left(S \mid Y= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> }{
>   {{\Pr\mathopen{}\left(S \mid Y= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> }
> \\ &\quad \text{(multiply top and bottom by } {{\Pr\mathopen{}\left(S \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \text{)}
> \\ &= \frac{s_1 \cdot{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}{s_0 \cdot{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> \\ &\quad \text{(sampling probabilities)}
> \\ &= \frac{s_1}{s_0} \cdot\frac{{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{s_1}{s_0} \cdot{\operatorname{odds}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the odds)}
> \end{aligned}
> \tag{4.28}$$
>
> Then take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of both sides:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{\frac{{{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(Y= 0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, S\right)\mathclose{}}}}\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0} \cdot{\operatorname{odds}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of the odds)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a product)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0}\right\}\mathclose{}} + {\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the log-odds)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0}\right\}\mathclose{}} + \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \\ &\quad \text{(model in the population)}
> \\ &= \mathopen{}\left(\beta_0 + {\operatorname{log}\mathopen{}\left\{\frac{s_1}{s_0}\right\}\mathclose{}}\right)\mathclose{} + \beta_1 x_1 + \dots + \beta_p x_p
> \\ &\quad \text{(regroup)}
> \end{aligned}
> \tag{4.29}$$

> **NOTE:**
>
> **Example 4.7 (A case-control sample from the WCGS cohort)** Rosenman et al. [\[10\]](#ref-rosenman1975coronary) describes the Western Collaborative Group Study (WCGS), which followed 3,154 men and recorded who developed coronary heart disease (CHD). This code enrolls every man who developed CHD, and a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the other men. It then fits the same model to the whole cohort and to the enrolled men:
>
> Show R code
>
> ``` downlit
> wcgs_file <- here::here("Data", "wcgs.rda")
> load(wcgs_file)
> # chance of enrolling a man who did not develop CHD (chosen for this example)
> p_noncase <- 0.1
> sampling_ratio <- 1 / p_noncase
> log_sampling_ratio <- log(sampling_ratio)
> # center age at 45 years, so that the intercept term describes a 45-year-old
> wcgs_age <- wcgs |>
>   dplyr::mutate(age_45 = age - 45, chd = as.integer(chd69 == "Yes"))
> set.seed(204)
> wcgs_draws <- wcgs_age |>
>   nrow() |>
>   runif()
> wcgs_cc <- wcgs_age |>
>   dplyr::filter(chd == 1 | wcgs_draws < p_noncase)
> n_with_chd <- sum(wcgs_cc$chd)
> n_without_chd <- nrow(wcgs_cc) - n_with_chd
> fit_cohort <- glm(chd ~ age_45, data = wcgs_age, family = "binomial")
> fit_cc <- glm(chd ~ age_45, data = wcgs_cc, family = "binomial")
> stopifnot(fit_cohort$converged, fit_cc$converged)
> dplyr::count(wcgs_cc, chd69)
> ```
>
> The case-control [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) has all 257 men who developed CHD, and 309 of the other men. Each man who did not develop CHD had [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.1 of being enrolled. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two sampling probabilities, $s_1 / s_0$, is 10. So [Theorem 4.2](#thm-logistic-case-control) gives two conclusions:
>
> - The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for age stays the same.
> - The [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) increases by the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of 10, which is about 2.3.
>
> [Table 4.1](#tbl-logistic-case-control) compares the two [fitted models](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), and [Figure 4.4](#fig-logistic-case-control) shows their [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of CHD.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > coefs_cohort <- summary(fit_cohort)$coefficients
> > coefs_cc <- summary(fit_cc)$coefficients
> > n_cohort <- nobs(fit_cohort)
> > n_cc <- nobs(fit_cc)
> > slope_change <- abs(coefs_cc[2, 1] - coefs_cohort[2, 1])
> > stopifnot(slope_change < coefs_cc[2, 2] / 2)
> > corrected_intercept <- coefs_cc[1, 1] - log_sampling_ratio
> > tibble::tribble(
> >   ~Fit, ~Men, ~`Intercept term`, ~`Slope for age`, ~`Standard error of slope`,
> >   "Whole cohort", n_cohort,
> >   coefs_cohort[1, 1], coefs_cohort[2, 1], coefs_cohort[2, 2],
> >   "Case-control sample", n_cc,
> >   coefs_cc[1, 1], coefs_cc[2, 1], coefs_cc[2, 2],
> >   "Case-control sample, corrected", n_cc,
> >   corrected_intercept, coefs_cc[2, 1], coefs_cc[2, 2]
> > ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Fit | Men | Intercept term | Slope for age | Standard error of slope |
> > |:---|---:|---:|---:|---:|
> > | Whole cohort | 3154 | -2.591 | 0.074 | 0.011 |
> > | Case-control sample | 566 | -0.348 | 0.070 | 0.015 |
> > | Case-control sample, corrected | 566 | -2.651 | 0.070 | 0.015 |
> >
> > Table 4.1: [Logistic regression models](#def-logistic-regression) of coronary heart disease (CHD) by age in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of CHD for a 45-year-old man. The last [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) subtracts 2.303 from the intercept term.
>
> The two slopes are close, and the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) them is less than half of the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) in the sample. The intercept terms are far apart. Subtracting 2.3 from the sample’s intercept term brings it close to the cohort’s.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ages <- tibble::tibble(age = 39:59) |>
> >   dplyr::mutate(age_45 = age - 45)
> > predicted_cohort <- predict(
> >   fit_cohort,
> >   newdata = ages,
> >   se.fit = TRUE
> > )
> > predicted_cc <- predict(
> >   fit_cc,
> >   newdata = ages,
> >   se.fit = TRUE
> > )
> > lines_cohort <- ages |>
> >   dplyr::mutate(
> >     fit = "Whole cohort",
> >     logodds = predicted_cohort$fit,
> >     se = predicted_cohort$se.fit
> >   )
> > lines_cc <- ages |>
> >   dplyr::mutate(
> >     fit = "Case-control sample",
> >     logodds = predicted_cc$fit,
> >     se = predicted_cc$se.fit
> >   )
> > z_value <- qnorm(0.975)
> > age_label <- "Age (years)"
> > logodds_label <- "Fitted log-odds of CHD"
> > fit_label <- "Men in the fit"
> > dplyr::bind_rows(lines_cohort, lines_cc) |>
> >   dplyr::mutate(
> >     lower = logodds - z_value * se,
> >     upper = logodds + z_value * se
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = age,
> >     y = logodds,
> >     color = fit,
> >     fill = fit,
> >     linetype = fit
> >   ) +
> >   ggplot2::geom_ribbon(
> >     ggplot2::aes(
> >       ymin = lower,
> >       ymax = upper
> >     ),
> >     alpha = 0.2,
> >     color = NA
> >   ) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = age_label,
> >     y = logodds_label,
> >     color = fit_label,
> >     fill = fit_label,
> >     linetype = fit_label
> >   )
> > ```
> >
> > [![Two almost parallel rising lines of the fitted log-odds of coronary heart disease against age, from 39 to 59 years. The line for the case-control sample lies about 2.3 above the line for the whole cohort. A shaded band surrounds each line, and the two bands do not overlap.](logistic-regression_files/figure-revealjs/logistic-case-control-plot-1.png)](logistic-regression_files/figure-revealjs/logistic-case-control-plot-1.png "Figure 4.4: Fitted log-odds of coronary heart disease (CHD) by age, in the whole WCGS cohort and in a case-control sample from it, with pointwise 95% confidence bands. At each age, a band is the confidence interval for the log-odds at that age alone. The sampling moves the line up and leaves its slope almost the same.")
> >
> > Figure 4.4: [Fitted log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of coronary heart disease (CHD) by age, in the whole WCGS cohort and in a case-control [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from it, with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). At each age, a band is the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at that age alone. The sampling moves the line up and leaves its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) almost the same.
>
> In practice, the investigators of a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) often do not know $s_1$ and $s_0$. Then they cannot correct the intercept term, so they cannot [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of CHD [\[2, p. 170\]](#ref-vittinghoff2e). They can still estimate the [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR), which depend only on the slopes.

# 5 Further reading

- Hosmer et al. [\[11\]](#ref-hosmer2013applied) is a classic textbook on logistic regression

# Exercises

> **NOTE:**
>
> **Exercise 5.1 (Choosing a link function for binary outcomes)** (adapted from Dunn and Smyth [\[12\]](#ref-dunn2018generalized), §9.3)
>
> Two researchers are modeling the probability that a patient experiences a side effect, a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), as a function of dose. The notation is:
>
> - $x$: the dose administered to the patient ($x > 0$)
> - $\pi(x)$: the probability that a patient given dose $x$ experiences the side effect
> - $\beta_0$, $\beta_1$: the intercept and slope parameters of each model
>
> The two models are:
>
> - Researcher A uses the **[logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn)** link: $\operatorname{logit}(\pi) = \beta_0 + \beta_1 x$
> - Researcher B uses the **log** link: ${\operatorname{log}\mathopen{}\left\{\pi\right\}\mathclose{}} = \beta_0 + \beta_1 x$
>
> Write $\pi(x)$ as an explicit function of $x$ for each model.

> **NOTE:**
>
> *Solution*. **Logit link (Researcher A):**
>
> $$\pi(x) = \frac{e^{\beta_0 + \beta_1 x}}{1 + e^{\beta_0 + \beta_1 x}}
> = {\operatorname{expit}\mathopen{}\left\{\beta_0 + \beta_1 x\right\}\mathclose{}}$$
>
> This probability is always in $(0, 1)$, regardless of the values of $\beta_0$, $\beta_1$, or $x$.
>
> **Log link (Researcher B):**
>
> $$\pi(x) = e^{\beta_0 + \beta_1 x}$$
>
> This exponential expression is always positive, but may exceed 1.

> **NOTE:**
>
> **Exercise 5.2 (Bounding the log-link probability)** Consider the [log-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model of Researcher B in [Exercise 5.1](#exr-link-function-choice).
>
> For this model, what constraint on the parameters ensures $\pi(x) \leq 1$ for all $x > 0$?

> **NOTE:**
>
> *Solution*. For the log-link model, $\pi(x) \leq 1$ requires $e^{\beta_0 + \beta_1 x} \leq 1$.
>
> Since the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is increasing, this requirement is equivalent to $$\beta_0 + \beta_1 x \leq 0
> \qquad \text{for all } x > 0.$$
>
> Because this must hold for all positive $x$, a positive slope $\beta_1 > 0$ is not possible on this unbounded domain: for sufficiently large $x$, we would have $\beta_0 + \beta_1 x > 0$. Thus we need $\beta_1 \leq 0$. Also, to keep $\beta_0 + \beta_1 x \leq 0$ for $x$ arbitrarily close to 0, we need $\beta_0 \leq 0$. So the parameter constraint is $\beta_0 \leq 0$ and $\beta_1 \leq 0$.

> **NOTE:**
>
> **Exercise 5.3 (The more common link for binary outcomes)** Consider the two models of [Exercise 5.1](#exr-link-function-choice).
>
> Give one practical advantage of the [link](../chapters/Intro-to-GLMs.llms.md#def-link-function) that is more commonly used for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var).

> **NOTE:**
>
> *Solution*. The **logit link** is more commonly used for binary outcomes.
>
> One practical advantage: the logit link **automatically constrains** $\pi(x) \in (0,1)$ for any real values of $\beta_0$, $\beta_1$, and $x$, eliminating the risk of predicted probabilities outside $[0,1]$. Additionally, the logit link yields [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) as the natural measure of association, which are widely used in epidemiology (see Vittinghoff et al. [\[2, Ch. 5\]](#ref-vittinghoff2e)).

# Summary of definitions and results

## Odds and log-odds

These association-measure results are covered in [Measures of Association for Binary Outcomes](../chapters/binary-outcome-associations.llms.md).

**[Odds](../chapters/binary-outcome-associations.llms.md#def-odds)** $$\omega= \frac{{\Pr\mathopen{}\left(A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}} \tag{5.1}$$

**[Conditional odds](../chapters/binary-outcome-associations.llms.md#def-c-odds)** $$\omega(A \mid B) = \frac{{{\Pr\mathopen{}\left(A \mid B\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid B\right)\mathclose{}}}} \tag{5.2}$$

**[Odds function](../chapters/binary-outcome-associations.llms.md#def-odds-fn)** $${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} = \frac{\pi}{1-\pi} \tag{5.3}$$

[Odds from the probability](../chapters/binary-outcome-associations.llms.md#thm-prob-to-odds), and [from the odds function](../chapters/binary-outcome-associations.llms.md#cor-oddsf-to-odds) $$\begin{aligned}
\omega&= \frac{\pi}{1-\pi} \\
&= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}
\end{aligned}
\tag{5.4}$$

[Simplified odds expressions](../chapters/binary-outcome-associations.llms.md#thm-odds-simplified) $$\begin{aligned}
{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} &= \frac{1}{{\pi^{-1}}-1} \\
&= {\mathopen{}\left({\pi^{-1}}-1\right)\mathclose{}}^{-1}
\end{aligned}
\tag{5.5}$$

[Odds of a non-event](../chapters/binary-outcome-associations.llms.md#cor-odds-neg) $$\begin{aligned}
\omega(\neg A) &= \frac{1-\pi}{\pi} \\
&= {\pi^{-1}}-1
\end{aligned}
\tag{5.6}$$

**[Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR)** $$\text{ϙ}(\omega_1, \omega_2) = \frac{\omega_1}{\omega_2} \tag{5.7}$$

[Odds ratio as a ratio of ratios of probabilities](../chapters/binary-outcome-associations.llms.md#thm-or-ratio-ratio) $$\text{ϙ}(\omega_1, \omega_2)
= \frac{\mathopen{}\left(\frac{\pi_1}{1-\pi_1}\right)\mathclose{}}{\mathopen{}\left(\frac{\pi_2}{1-\pi_2}\right)\mathclose{}} \tag{5.8}$$

[Odds ratios are reversible](../chapters/binary-outcome-associations.llms.md#thm-or-swap) $$\text{ϙ}_{\omega}(A \mid B) = \text{ϙ}_{\omega}(B \mid A) \tag{5.9}$$

[Reversing a conditional odds ratio](../chapters/binary-outcome-associations.llms.md#thm-conditional-OR-swap) $$\text{ϙ}_{\omega}(A \mid B, C) = \text{ϙ}_{\omega}(B \mid A, C) \tag{5.10}$$

## Inverse-odds and probability recovery

[Probability from the odds](../chapters/binary-outcome-associations.llms.md#thm-odds-to-prob) $$\pi= \frac{\omega}{1+\omega} \tag{5.11}$$

**[Inverse-odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds)** $${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} = \frac{\omega}{1 + \omega} \tag{5.12}$$

[Inverse-odds recovers probability](../chapters/binary-outcome-associations.llms.md#cor-invodds-pi) $$\pi= {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} \tag{5.13}$$

[Simplified inverse-odds](../chapters/binary-outcome-associations.llms.md#lem-invodds-simplified) $$\begin{aligned}
{\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} &= \frac{1}{1+{\omega^{-1}}} \\
&= {\mathopen{}\left(1+{\omega^{-1}}\right)\mathclose{}}^{-1}
\end{aligned}
\tag{5.14}$$

[Probability of a non-event from the odds](../chapters/binary-outcome-associations.llms.md#lem-one-minus-odds-inv) $$1 - \pi= \frac{1}{1+\omega} \tag{5.15}$$

[One plus the odds](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent) $$1+\omega= \frac{1}{1-\pi} \tag{5.16}$$

## Log-odds (logit) and expit

**[Log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds)** $$\eta= {\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}} \tag{5.17}$$

[Log-odds from the probability](../chapters/binary-outcome-associations.llms.md#thm-logodds-pi) $$\eta= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}} \tag{5.18}$$

**[Logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn)** $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}} \tag{5.19}$$

[Logit function, expanded](../chapters/binary-outcome-associations.llms.md#thm-logit-function) $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}} \tag{5.20}$$

[Log-odds as the logit of the probability](../chapters/binary-outcome-associations.llms.md#cor-logodds-logit) $$\eta= {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} \tag{5.21}$$

[Odds from the log-odds](../chapters/binary-outcome-associations.llms.md#lem-odds-from-logodds) $$\omega= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} \tag{5.22}$$

[Probability from the log-odds](../chapters/binary-outcome-associations.llms.md#thm-prob-from-logodds) $$\pi= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} \tag{5.23}$$

**[Expit / inverse-logit function](../chapters/binary-outcome-associations.llms.md#def-expit)** $${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} = {\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}} \tag{5.24}$$

[Expit, expanded](../chapters/binary-outcome-associations.llms.md#thm-expit-expressions) $$\begin{aligned}
{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} \\
&= {\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}\right)\mathclose{}}^{-1}
\end{aligned}
\tag{5.25}$$

[Probability as the expit of the log-odds](../chapters/binary-outcome-associations.llms.md#thm-expit-prob-logodds) $$\pi= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \tag{5.26}$$

[Logit and expit are inverses](../chapters/binary-outcome-associations.llms.md#thm-logit-expit) $$\begin{aligned}
{\operatorname{logit}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}} &= \eta\\
{\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}} &= \pi
\end{aligned}
\tag{5.27}$$

> **NOTE:**
>
> $$\underbrace{\pi}_{{\Pr\mathopen{}\left(Y=1\right)\mathclose{}}}
> \overbrace{
> \underbrace{
> \underset{
> \xleftarrow[\frac{\omega}{1+\omega}]{}
> }
> {
> \xrightarrow{\frac{\pi}{1-\pi}}
> }
> \underbrace{\omega}_{{\operatorname{odds}\mathopen{}\left\{Y=1\right\}\mathclose{}}}
> \underset{
> \xleftarrow[{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}]{}
> }
> {
> \xrightarrow{{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}}
> }
> }_{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> }^{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}}
> \underbrace{\eta}_{{\eta\mathopen{}\left(Y=1\right)\mathclose{}}}$$
>
> Figure 5.1: Diagram of [logistic regression](#def-logistic-regression) link and inverse [link functions](../chapters/Intro-to-GLMs.llms.md#sec-why-link)

## Rare events

[Odds minus probability](../chapters/binary-outcome-associations.llms.md#thm-odds-minus-probs), for the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ that correspond to the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ $$\omega- \pi= \frac{\pi^2}{1-\pi} \tag{5.28}$$

[Odds ratio as the risk ratio times a correction factor](../chapters/binary-outcome-associations.llms.md#thm-rare-disease-or-rr) $$\text{ϙ}(\omega_1, \omega_2)
= {\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \cdot \frac{1-\pi_2}{1-\pi_1} \tag{5.29}$$

When $\pi_1$ and $\pi_2$ are both small, the correction factor is close to 1, so the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is close to the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR).

## Derivatives

$$\begin{array}{r|ccccc}
& \pi& \omega& \eta& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\\
\hline
\pi
  & 1
  & {\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}
  & \dfrac{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}{\omega}
  & \text{undef}
  & \text{undef} \\[10pt]
\omega
  & {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
  & 1
  & \dfrac{1}{\omega}
  & \text{undef}
  & \text{undef} \\[10pt]
\eta
  & \pi(1-\pi)
  & \omega
  & 1
  & \text{undef}
  & \text{undef} \\[10pt]
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\pi(1-\pi)}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\omega}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1}
  & \underbrace{\mathbb{I}}_{p \times p}
  & \mathbf{0}_{p \times p} \\[10pt]
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\pi(1-\pi)}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\omega}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{p \times 1}
  & \mathbf{0}_{p \times p}
  & \underbrace{\mathbb{I}}_{p \times p} \\
\end{array}$$

Column labels indicate the numerators of the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative); row labels indicate the denominators (dimensions and details in [tbl](../chapters/logistic-regression.llms.md#tbl-logistic-deriv-matrix)).

[Derivative of expit](#cor-deriv-expit) $$\begin{aligned}
&{\operatorname{expit}'\mathopen{}\left\{\eta\right\}\mathclose{}}
\\ &= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \cdot\mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
\end{aligned}
\tag{5.30}$$

## Logistic regression model

**[Logistic regression](#def-logistic-regression)** $$\begin{aligned}
&Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Bernoulli}({\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i\right)\mathclose{}})
\\ &{\operatorname{logit}\mathopen{}\left\{{\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
\end{aligned}
\tag{5.31}$$

## Odds ratios in logistic regression

[Odds ratio from two log-odds](#lem-logistic-OR) $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} \tag{5.32}$$

**[Difference in log-odds](#def-difflogodds)** $$\Delta\eta= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \tag{5.33}$$

[Odds ratio in terms of](#cor-logistic-OR) $\Delta\eta$ $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\Delta\eta\right\}\mathclose{}} \tag{5.34}$$

$\Delta\eta$ from the covariate patterns $$\Delta\eta= \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{5.35}$$

**[Difference in covariate patterns](#def-diff-covs)** $$\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \tag{5.36}$$

$\Delta\eta$ from $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ $$\Delta\eta= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{5.37}$$

[Odds ratio in terms of](#thm-logistic-OR) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \tag{5.38}$$

[Log of the odds ratio](#cor-log-or) $${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} = \Delta\eta \tag{5.39}$$

## Odds ratios in study designs

**[Disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR)**

$$\text{ϙ}_{\omega}(D \mid E) = \frac{\omega(D \mid E)}{\omega(D \mid\neg E)} \tag{5.40}$$

**[Exposure odds ratio](../chapters/binary-outcome-associations.llms.md#def-exposure-OR)**

$$\text{ϙ}_{\omega}(E \mid D) = \frac{\omega(E \mid D)}{\omega(E \mid\neg D)} \tag{5.41}$$

**Case-control studies** ([section](../chapters/binary-outcome-associations.llms.md#sec-CC-studies)): outcome-stratified sampling breaks estimation of [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and the components of the disease odds ratio ([def](../chapters/binary-outcome-associations.llms.md#def-disease-OR)), but the exposure odds ratio ([def](../chapters/binary-outcome-associations.llms.md#def-exposure-OR)) is estimable, and it equals the disease odds ratio by reversibility ([thm](../chapters/binary-outcome-associations.llms.md#thm-or-swap)).

$2 \times 2$ table shortcut ([table](../chapters/binary-outcome-associations.llms.md#tbl-2x2-generic); cell counts $a, b$ = exposed events and non-events, $c, d$ = unexposed events and non-events):

$$\begin{aligned}
\hat{\omega}(\text{event} \mid\text{exposed}) &= \frac{a}{b} \\
\hat{\omega}(\text{event} \mid\text{unexposed}) &= \frac{c}{d} \\
\hat{\text{ϙ}}_{\omega}(\text{exposed}, \text{unexposed}) &= \frac{ad}{bc}
\end{aligned}
\tag{5.42}$$

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[3\]

R. W. Nahhas, *Introduction to regression methods for public health using R*. CRC Press, 2024. Available: <https://www.bookdown.org/rwnahhas/RMPH/>

\[4\]

Wikipedia contributors, “Logistic regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Logistic_regression>

\[5\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[6\]

J. Starmer, “StatQuest with Josh Starmer.” YouTube channel. Available: <https://statquest.org/>

\[7\]

R. McElreath, *Statistical rethinking : A Bayesian course with examples in R and Stan*, Second edition. in Chapman & hall/CRC texts in statistical science series. Boca Raton, FL: CRC Press, 2020.

\[8\]

R. McElreath, “Statistical rethinking 2026.” Lecture videos, YouTube, 2026. Available: <https://github.com/rmcelreath/stat_rethinking_2026>

\[9\]

C. I. Bliss, “The calculation of the dosage-mortality curve,” *Annals of Applied Biology*, vol. 22, no. 1, pp. 134–167, 1935, doi: [10.1111/j.1744-7348.1935.tb07713.x](https://doi.org/10.1111/j.1744-7348.1935.tb07713.x).

\[10\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[11\]

D. W. Hosmer, S. Lemeshow, and R. X. Sturdivant, *Applied logistic regression*. John Wiley & Sons, 2013. Available: <https://onlinelibrary.wiley.com/doi/book/10.1002/9781118548387>

\[12\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

Back to top
