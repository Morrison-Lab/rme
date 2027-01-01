# Common Mistakes

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 14:40:58 (UTC)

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

# 1 Parameters versus random variables

The [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) of a [probability distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) shouldn’t involve the [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) being modeled. For example, let $Y_1, \ldots, Y_{n}$ be [iid](https://morrison-lab.github.io/pds/independence.html#def-iid) [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) random variables with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\lambda}$:

$$Y_i \ \sim_{\operatorname{iid}}\ \operatorname{Pois}({\lambda})
\tag{1.1}$$

The [maximum likelihood estimator](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{{\lambda}}_{\text{ML}}$ of ${\lambda}$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{Y}}$. As $n$ grows, its [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) approaches a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

> **WARNING:**
>
> $$\hat{{\lambda}}_{\text{ML}} \ \dot{\sim} \ {\operatorname{N}\mathopen{}\left({\bar{Y}}, \frac{{\lambda}}{n}\right)\mathclose{}}
> \tag{1.2}$$

> **NOTE:**
>
> *Solution*. The approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is centered at the [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) ${\lambda}$, not at the [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) ${\bar{Y}}$:
>
> $$\hat{{\lambda}}_{\text{ML}} \ \dot{\sim} \ {\operatorname{N}\mathopen{}\left({\lambda}, \frac{{\lambda}}{n}\right)\mathclose{}}
> \tag{1.3}$$
>
> The sds notes [derive this approximation](https://morrison-lab.github.io/sds/intro-MLEs.html#exm-dist-mle-poisson).

> **WARNING:**
>
> $$\hat{{\lambda}}_{\text{ML}} \overset{\scriptstyle d}{\longrightarrow}{\operatorname{N}\mathopen{}\left({\lambda}, \frac{{\lambda}}{n}\right)\mathclose{}}
> \tag{1.4}$$

> **NOTE:**
>
> *Solution*. A [limit](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) as $n$ grows can’t involve $n$. Either use the symbol $\ \dot{\sim} \$ for an approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), as in [Equation 1.3](#eq-mistake-random-center-fixed), or rescale the [estimation error](https://morrison-lab.github.io/sds/estimation.html#def-estimation-error) ${\mathopen{}\left(\hat{{\lambda}}_{\text{ML}} - {\lambda}\right)\mathclose{}}$, so that its limit doesn’t involve $n$:
>
> $$\sqrt{n} {\mathopen{}\left(\hat{{\lambda}}_{\text{ML}} - {\lambda}\right)\mathclose{}} \overset{\scriptstyle d}{\longrightarrow}{\operatorname{N}\mathopen{}\left(0, {\lambda}\right)\mathclose{}}
> \tag{1.5}$$
>
> This limit is the [central limit theorem](https://morrison-lab.github.io/pds/limit-theorems.html#thm-clt) for [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), whose [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) equals their [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

[Expectations are means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), not [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), despite the similarity of $\Sigma$ and $\mathbb{E}$. Really, we should use $\mu$ instead of $\mathbb{E}$.

# 2 Regression modeling

Each mistake in this section is shown in a warning callout, followed by a corrected version.

## 2.1 Logistic-regression coefficients are log odds ratios

In a logistic regression model, a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ is a [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds), so ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$ is an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) (see the [odds ratio theorem for logistic regression](../chapters/logistic-regression.llms.md#thm-logistic-OR)), not a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR):

> **WARNING:**
>
> “${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}} = 1.5$, so a one-unit increase in $x_1$ makes the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 50% more likely.”

> **NOTE:**
>
> *Solution*. “${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}} = 1.5$, so a one-unit increase in $x_1$ multiplies the **[odds](../chapters/binary-outcome-associations.llms.md#def-odds)** of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by 1.5, holding the other covariates fixed: $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = 1.5$ when $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ [differ by](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) one unit in $x_1$ only.”

## 2.2 Odds ratios approximate risk ratios only for rare outcomes

The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) equals the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) times the correction factor $\frac{1 - \pi_2}{1 - \pi_1}$ (see the [odds ratio correction-factor theorem](../chapters/binary-outcome-associations.llms.md#thm-rare-disease-or-rr)). That correction factor is close to 1 only when both risks are small.

> **WARNING:**
>
> The [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) are $\pi_1 = 0.4$ among exposed participants and $\pi_2 = 0.2$ among unexposed participants, and the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 2.67: “exposed participants had 2.67 times the risk of unexposed participants.”

> **NOTE:**
>
> *Solution*. The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 2:
>
> $$\begin{aligned}
> \frac{\pi_1}{\pi_2}
> &= \frac{0.4}{0.2}
> && \text{(substitute the risks)}
> \\ &= 2
> && \text{(divide)}
> \end{aligned}
> \tag{2.1}$$
>
> The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is larger:
>
> $$\begin{aligned}
> \frac{\pi_1 / \mathopen{}\left(1 - \pi_1\right)\mathclose{}}{\pi_2 / \mathopen{}\left(1 - \pi_2\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> &= \frac{0.4 / 0.6}{0.2 / 0.8}
> && \text{(substitute the risks)}
> \\ &\approx \frac{0.667}{0.25}
> && \text{(divide)}
> \\ &\approx 2.67
> && \text{(divide)}
> \end{aligned}
> \tag{2.2}$$
>
> This odds ratio is the risk ratio times the correction factor, $2 \cdot\frac{0.8}{0.6}$.
>
> Report “2.67 times the odds”, or estimate the risk ratio directly.

## 2.3 Poisson rate models need an offset

When subjects have different amounts of follow-up time $t$, a Poisson model for an event rate includes ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ as an [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) (see the [Poisson rate model’s mean](../chapters/count-regression.llms.md#eq-mean-poisson)). Without the offset term, the model describes expected counts, not rates, and ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$ is a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of expected counts rather than a [rate ratio](../chapters/count-regression.llms.md#thm-poisson-rate-ratio).

> **WARNING:**
>
> Group A had 10 [events](https://morrison-lab.github.io/sds/data.html#def-count) in 1000 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). Group B had 10 events in 500 person-years. A [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) fit to the [counts](https://morrison-lab.github.io/sds/data.html#def-count) alone gives ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_1\right\}\mathclose{}} = 10/10$, which is 1: “the groups have the same event rate.”

> **NOTE:**
>
> *Solution*. Include ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ as an offset (in R, `offset(log(t))` in the model formula). The [incidence rates](../chapters/intro-to-survival-analysis.llms.md#def-incidence-rate) are $10/1000$, or 0.01, [events](https://morrison-lab.github.io/sds/data.html#def-count) per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) in group A, and $10/500$, or 0.02, events per person-year in group B. The [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns) for A versus B is therefore $0.01/0.02$, which is 0.5.

## 2.4 Hazard ratios are not ratios of survival probabilities

A [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) compares [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard), which are instantaneous event rates, not [survival probabilities](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). Under proportional hazards, ${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ (see the [proportional hazards survival theorem](../chapters/proportional-hazards-models.llms.md#thm-ph-surv)), so the hazard ratio enters the survival function as an exponent, not as a multiplier.

> **WARNING:**
>
> ${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = 2$ and ${{\mathbb{S}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}} = 0.8$: “the exposed group has half the probability of surviving to $t$, ${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = 0.4$.”

> **NOTE:**
>
> *Solution*. ${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = 0.8^2$, which is 0.64, so the ratio of survival probabilities is $0.64/0.8 = 0.8$, and the ratio of cumulative risks is $\frac{1-0.64}{1-0.8} = \frac{0.36}{0.2} = 1.8$. Neither ratio equals the hazard ratio of 2.

## 2.5 Censored observations are not event-free

A [right-censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) observation tells us only that the event had not occurred by the end of that subject’s follow-up; the subject might have had the event later.

> **WARNING:**
>
> Of 100 participants, 20 had the event and 30 were censored before 5 years: “the 5-year risk is $20/100 = 0.2$, since the censored participants did not have the event.”

> **NOTE:**
>
> *Solution*. Counting censored participants as event-free for the whole period [biases the estimated risk downward](../chapters/intro-to-survival-analysis.llms.md#prp-observed-event-risk). Use a survival-analysis method that keeps each censored participant in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) only until their censoring time, such as the [Kaplan-Meier estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) or a proportional hazards model, under the assumption of [non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring).

# 3 Models and likelihoods

A single long equation for a model or a [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is hard to read and hard to check. Instead, write several short equations. [Lee’s guide](https://sites.math.washington.edu/~lee/Writing/writing-proofs.pdf) gives more advice about mathematical writing [\[1\]](#ref-lee2019writing).

> **NOTE:**
>
> **Definition 3.1 (Equation cascade)**
>
> An **equation cascade** is a list of short equations that states a model or a function one quantity at a time [\[2\]](#ref-wiktionary_equation), [\[3\]](#ref-wiktionary_cascade). Each equation gives one quantity on its left-hand side. Its right-hand side uses only [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), parameters, and quantities that the next equations give. The list ends when no undefined symbol is left.

> **NOTE:**
>
> **Example 3.1 (A logistic regression model as a cascade)** In the Western Collaborative Group Study (WCGS), let $Y_i$ indicate whether man $i$ developed coronary heart disease (CHD), and let $a_i$ be his age in years. Here is a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for CHD by age:
>
> $$\begin{aligned}
> Y_i\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i&\ \sim_{\perp\!\!\!\perp}\ \operatorname{Ber}(\pi_i)
> && \text{(outcome distribution)}
> \\
> \pi_i&= {\operatorname{expit}\mathopen{}\left\{\eta_i\right\}\mathclose{}}
> && \text{(inverse link)}
> \\
> \eta_i&= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(linear predictor)}
> \\
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i&= {\mathopen{}\left(1, a_i\right)\mathclose{}}^{\top}
> && \text{(covariates)}
> \end{aligned}
> \tag{3.1}$$
>
> A later line explains each new quantity, until only the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $a_i$ and the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ are left.
>
> Each line of [Equation 3.1](#eq-cascade-model) is one modeling choice, and we can change one line without rewriting the others. For a [count](https://morrison-lab.github.io/sds/data.html#def-count) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), we would change the first two lines. To add cholesterol to the model, we would add it to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ in the last line, and add its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.
>
> [Figure 3.1](#fig-cascade-model) shows two lines of the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs <- readRDS(here::here("inst/extdata/wcgs.rds"))
> > wcgs$chd <- as.numeric(wcgs$chd69 == "Yes")
> > chd_fit <- glm(chd ~ age, data = wcgs, family = binomial)
> > stopifnot(chd_fit$converged)
> >
> > ages <- data.frame(age = seq(min(wcgs$age), max(wcgs$age), by = 0.5))
> > panels <- c("Linear predictor", "Probability of CHD")
> > cascade_curves <- data.frame(
> >   age = rep(ages$age, 2),
> >   value = c(
> >     predict(chd_fit, ages, type = "link"),
> >     predict(chd_fit, ages, type = "response")
> >   ),
> >   line = rep(factor(panels, levels = panels), each = nrow(ages))
> > )
> > ggplot2::ggplot(cascade_curves) +
> >   ggplot2::aes(x = age, y = value) +
> >   ggplot2::geom_line(linewidth = 1, color = "steelblue") +
> >   ggplot2::facet_wrap(~line, scales = "free_y") +
> >   ggplot2::labs(x = "Age (years)", y = "Estimate")
> > ```
> >
> > [![Two panels against age from 39 to 59 years. In the left panel, the estimated linear predictor rises along a straight line from about -3.0 to -1.5. In the right panel, the estimated probability of coronary heart disease rises along a slightly upward-bending curve from about 0.05 to 0.18.](common-mistakes_files/figure-revealjs/cascade-model-fit-1.png)](common-mistakes_files/figure-revealjs/cascade-model-fit-1.png "Figure 3.1: Estimated linear predictor and probability of CHD by age in the WCGS data. The linear predictor is linear in age, and the inverse link turns it into a probability.")
> >
> > Figure 3.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of CHD by age in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The linear predictor is linear in age, and the [inverse link](../chapters/Intro-to-GLMs.llms.md#def-link-function) turns it into a probability.

> **NOTE:**
>
> **Example 3.2 (A log-likelihood as a cascade)** The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the model in [Example 3.1](#exm-cascade-model) fits on one line:
>
> $$\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \sum_{i=1}^n\mathopen{}\left\{
> y_i{\operatorname{log}\mathopen{}\left\{\frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}\right\}\mathclose{}}
> + \mathopen{}\left(1 - y_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}\right\}\mathclose{}}
> \right\}\mathclose{}
> \tag{3.2}$$
>
> That line is correct, but it writes $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ four times, and it doesn’t show which part comes from which assumption. Here is the same function as a cascade:
>
> $$\begin{aligned}
> \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \sum_{i=1}^n\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> && \text{(independent outcomes)}
> \\
> \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= {\operatorname{log}\mathopen{}\left\{\mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> && \text{(definition)}
> \\
> \mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \pi_i^{y_i} {\mathopen{}\left(1 - \pi_i\right)\mathclose{}}^{1 - y_i} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(Bernoulli outcome)}
> \\
> \pi_i&= {\operatorname{expit}\mathopen{}\left\{\eta_i\right\}\mathclose{}}
> && \text{(inverse link)}
> \\
> \eta_i&= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(linear predictor)}
> \end{aligned}
> \tag{3.3}$$
>
> Code can follow the same steps, with one short function for each equation, starting from the last one:
>
> Show R code
>
> ``` downlit
> eta <- function(beta) as.vector(model.matrix(chd_fit) %*% beta)
> prob <- function(beta) plogis(eta(beta))
> lik_i <- function(beta) prob(beta)^wcgs$chd * (1 - prob(beta))^(1 - wcgs$chd)
> loglik_i <- function(beta) log(lik_i(beta))
> loglik <- function(beta) sum(loglik_i(beta))
> ```
>
> At the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from [Example 3.1](#exm-cascade-model), `loglik()` returns -869.18, and R’s own [`logLik()`](https://rdrr.io/r/stats/logLik.html) returns -869.18. If the two numbers had differed, we could have checked each short function separately to find the mistake.
>
> [Figure 3.2](#fig-cascade-loglik) uses `loglik()` to draw the log-likelihood.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beta_hat <- coef(chd_fit)
> > loglik_curve <- data.frame(beta_age = seq(0.06, 0.09, length.out = 61))
> > loglik_curve$loglik <- vapply(
> >   loglik_curve$beta_age,
> >   function(b) loglik(c(beta_hat[1], b)),
> >   numeric(1)
> > )
> > ggplot2::ggplot(loglik_curve) +
> >   ggplot2::aes(x = beta_age, y = loglik) +
> >   ggplot2::geom_line(linewidth = 1, color = "steelblue") +
> >   ggplot2::geom_vline(xintercept = beta_hat[2], linetype = "dashed") +
> >   ggplot2::labs(x = "Coefficient of age", y = "Log-likelihood")
> > ```
> >
> > [![Curve of the log-likelihood against the coefficient of age, from 0.06 to 0.09. The curve is a smooth hill with its peak at the maximum likelihood estimate, 0.074, marked by a dashed vertical line.](common-mistakes_files/figure-revealjs/cascade-loglik-graph-1.png)](common-mistakes_files/figure-revealjs/cascade-loglik-graph-1.png "Figure 3.2: Log-likelihood of the coefficient of age in the WCGS model, with the intercept held at its estimate. The dashed line marks the maximum likelihood estimate.")
> >
> > Figure 3.2: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of age in the WCGS model, with the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) held at its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate). The dashed line marks the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).

> **NOTE:**
>
> *Remark 3.1* (Choosing which quantities to name).
>
> Lee [\[1, p. 3\]](#ref-lee2019writing) suggests two questions to ask about every mathematical [statement](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-proposition): “What does it mean?” and “Why is it true?” In an [equation cascade](#def-equation-cascade), the next lines answer the first question, and the note beside each line answers the second.
>
> Lee also asks for the meaning of each symbol to be clear before its first use, “or at the very latest, within the same sentence in which it first appears.” We read a whole cascade as one sentence, which is why a line may use a symbol from the line after it.
>
> The reader also has to remember each new name. Name a quantity if it has its own interpretation, such as a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) or a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), or if you will use it again. A short [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) that appears only once doesn’t need a name.

> **NOTE:**
>
> **Exercise 3.1 (Rewrite a Poisson log-likelihood as a cascade)** Let $y_i$ be the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) for person $i$, and let $t_i$ be that person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) for these [counts](https://morrison-lab.github.io/sds/data.html#def-count) is:
>
> $$\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \sum_{i=1}^n\mathopen{}\left\{
> y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> - t_i{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \right\}\mathclose{}
> \tag{3.4}$$
>
> Rewrite [Equation 3.4](#eq-poisson-loglik-one-line) as an [equation cascade](#def-equation-cascade) that names the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-obs) of one person, the [expected count](https://morrison-lab.github.io/pds/expectation.html#def-expectation), the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), and the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> *Solution 3.1* (Rewrite a Poisson log-likelihood as a cascade). Let $\mu_i$ be the [expected count](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and ${\lambda}_i$ the [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) for person $i$:
>
> $$\begin{aligned}
> \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \sum_{i=1}^n\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> && \text{(independent outcomes)}
> \\
> \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= {\operatorname{log}\mathopen{}\left\{\mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> && \text{(definition)}
> \\
> \mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \frac{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}}{y_i!}
> && \text{(Poisson outcome)}
> \\
> \mu_i&= t_i{\lambda}_i
> && \text{(count = time} \times \text{rate)}
> \\
> {\lambda}_i&= {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}
> && \text{(inverse link)}
> \\
> \eta_i&= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(linear predictor)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> **Exercise 3.2 (Recover the one-line log-likelihood)** Derive [Equation 3.4](#eq-poisson-loglik-one-line) by substituting the lines of [Equation 3.5](#eq-poisson-cascade) into each other.

> **NOTE:**
>
> *Solution 3.2* (Recover the one-line log-likelihood).
>
> Start with the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of one person:
>
> $$\begin{aligned}
> \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= {\operatorname{log}\mathopen{}\left\{\mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})\right\}\mathclose{}}
> \\ &\quad \text{(line 2)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\frac{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}}{y_i!}\right\}\mathclose{}}
> \\ &\quad \text{(line 3)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log of ratio)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mu_i^{y_i}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log of product)}
> \\
> &= y_i{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log of power)}
> \\
> &= y_i{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log undoes exp)}
> \\
> &= y_i{\operatorname{log}\mathopen{}\left\{t_i{\lambda}_i\right\}\mathclose{}} - t_i{\lambda}_i- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(line 4)}
> \\
> &= y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\lambda}_i\right\}\mathclose{}}\right)\mathclose{} - t_i{\lambda}_i- {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log of product)}
> \\
> &= y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}\right\}\mathclose{}}\right)\mathclose{} - t_i{\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(line 5)}
> \\
> &= y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + \eta_i\right)\mathclose{} - t_i{\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(log undoes exp)}
> \\
> &= y_i\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t_i\right\}\mathclose{}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} - t_i{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y_i!\right\}\mathclose{}}
> \\ &\quad \text{(line 6)}
> \end{aligned}
> \tag{3.6}$$
>
> Adding up the $n$ people, by line 1, gives [Equation 3.4](#eq-poisson-loglik-one-line).

# 4 R

## 4.1 Don’t copy-paste code

Successful programmers don’t use copy-paste! [Write functions instead.](https://r4ds.hadley.nz/functions#introduction)

# 5 Quarto

## 5.1 Separate divs and slide breaks

Make sure not to put a div `:::` on the next line after a slide break `---`:

    ---
    ::: notes
    :::

There needs to be an empty line between them:

    ---

    ::: notes
    :::

## 5.2 `library(printr)` currently breaks `df-print: paged`

See <https://github.com/yihui/printr/issues/41>

# 6 LaTeX

- don’t use `align*` or `align*` in quarto; only `aligned`

Double superscript issues: <https://www.overleaf.com/learn/latex/Errors/Double_superscript>

# References

\[1\]

J. M. Lee, “Some remarks on writing mathematical proofs.” University of Washington Mathematics Department, 2019. Available: <https://sites.math.washington.edu/~lee/Writing/writing-proofs.pdf>

\[2\]

Wiktionary contributors, “Equation — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/equation>

\[3\]

Wiktionary contributors, “Cascade — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/cascade>

Back to top
