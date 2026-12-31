# Marginal Models and Generalized Estimating Equations

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Models for the average over a population of clusters

Published

Last modified: 2026-12-31: 11:01:34 (UTC)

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

The [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a [mixed-effects](../chapters/intro-multilevel-models.llms.md#def-mixed-model) [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) compare [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) within one group. Some questions are about the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) instead, such as how much an intervention would reduce the average [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) across all herds.

> **NOTE:**
>
> From the [Multilevel Models](../chapters/intro-multilevel-models.llms.md) chapter:
>
> - [mixed models](../chapters/intro-multilevel-models.llms.md#def-mixed-model) and their [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect)
> - the [cattle data](../chapters/intro-multilevel-models.llms.md#exm-cbpp), which every example on this page uses

# 1 Marginal models

> **NOTE:**
>
> **Definition 1.1 (Marginal model, population-averaged model)** Let $Y_{ij}$ be the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ in cluster $i$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}$ be its [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), and let $g$ be a [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function). A **marginal model** (or **[population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population)-averaged model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the mean outcome averaged over the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of clusters, with no [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect):
>
> $${g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y_{ij} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_{ij} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}\right]\mathclose{}}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{1.1}$$
>
> [\[1\]](#ref-gallis2020xtgeebcv), [\[2\]](#ref-wikipedia_marginal_model).

> **NOTE:**
>
> **Example 1.1 (A typical herd and the average herd)** The [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) in [Example: Contagious bovine pleuropneumonia](../chapters/intro-multilevel-models.llms.md#exm-cbpp) has a separate [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new case for each herd. A typical herd has $\alpha_j = 0$.
>
> Show R code
>
> ``` downlit
> cbpp_eta <- fixef(cbpp_glmer)[1] + c(0, fixef(cbpp_glmer)[-1])
> cbpp_sd <- attr(VarCorr(cbpp_glmer)$herd, "stddev")
> average_prob <- function(eta, herd_sd) {
>   integrand <- function(a) plogis(eta + a) * dnorm(a, sd = herd_sd)
>   integrate(integrand, -Inf, Inf)$value
> }
> cbpp_typical <- plogis(cbpp_eta)
> cbpp_average <- vapply(cbpp_eta, average_prob, numeric(1), herd_sd = cbpp_sd)
> odds_ratio <- function(prob, reference) {
>   exp(qlogis(prob) - qlogis(reference))
> }
> cbpp_average_or <- odds_ratio(cbpp_average[4], cbpp_average[1])
> ```
>
> In period 1, its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) probability is ${\operatorname{expit}\mathopen{}\left\{-1.398\right\}\mathclose{}} = 0.198$. Averaging the probability over the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the herd effects, ${\operatorname{N}\mathopen{}\left(0, 0.642^2\right)\mathclose{}}$, gives 0.216. The average is larger because the [inverse logit function](../chapters/binary-outcome-associations.llms.md#def-expit) is not linear: a herd with a large positive effect gains more probability than a herd with an equally negative effect loses.
>
> In period 4, the two probabilities are 0.048 and 0.057. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for period 4 versus period 1 is therefore 0.206 for a typical herd, and 0.221 for the population-averaged probabilities. [Figure 1.1](#fig-marginal-model) shows both sets of probabilities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cbpp_probs <- tibble::tibble(
> >   period = rep(1:4, times = 2),
> >   version = rep(c("Typical herd", "Population average"), each = 4),
> >   prob = c(cbpp_typical, cbpp_average)
> > )
> > cbpp_herds <- tidyr::expand_grid(herd = 1:15, period = 1:4) |>
> >   dplyr::mutate(
> >     prob = plogis(cbpp_eta[period] + ranef(cbpp_glmer)$herd[herd, 1])
> >   )
> > ggplot2::ggplot(cbpp_probs) +
> >   ggplot2::aes(x = period, y = prob) +
> >   ggplot2::geom_line(
> >     data = cbpp_herds,
> >     ggplot2::aes(group = herd),
> >     colour = "grey75"
> >   ) +
> >   ggplot2::geom_line(ggplot2::aes(linetype = version), linewidth = 1) +
> >   ggplot2::scale_linetype_manual(
> >     values = c("Typical herd" = "solid", "Population average" = "dashed")
> >   ) +
> >   ggplot2::labs(x = "Period", y = "Probability of a new case", linetype = "") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Probability of a new case against period, 1 to 4. Fifteen thin gray lines, one per herd, start between 0.11 and 0.39 in period 1 and fall to between 0.02 and 0.12 in period 4. A solid line for a typical herd falls from 0.20 to 0.05, and a dashed line for the population average lies just above it, from 0.22 to 0.06.](marginal-models_files/figure-revealjs/marginal-model-plot-1.png)](marginal-models_files/figure-revealjs/marginal-model-plot-1.png "Figure 1.1: Estimated probability of a new case by period. Each thin line is one herd.")
> >
> > Figure 1.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new case by period. Each thin line is one herd.

> **NOTE:**
>
> **Lemma 1.1 (The averaged log-odds have a slope between 0 and 1)**
>
> Suppose that in every cluster $j$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at the [linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta$ is ${\operatorname{expit}\mathopen{}\left\{\eta+ \alpha_j\right\}\mathclose{}}$, as in the [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) of [Example: Contagious bovine pleuropneumonia](../chapters/intro-multilevel-models.llms.md#exm-cbpp). The [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect) $\alpha_j$ may have any [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with a positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(\alpha_j\right)\mathclose{}}$. Let $\bar{\pi}(\eta)$ be the average of this probability over the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of clusters:
>
> $$\bar{\pi}(\eta) = {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta+ \alpha_j\right\}\mathclose{}}\right]\mathclose{}} \tag{1.2}$$
>
> Let $\pi_j$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the probability ${\operatorname{expit}\mathopen{}\left\{\eta+ \alpha_j\right\}\mathclose{}}$ in cluster $j$. Then the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) of the average has this [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative), which is greater than 0 and less than 1:
>
> $$\frac{d }{d \eta} {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}
> = \frac{{\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{1.3}$$

> **NOTE:**
>
> *Proof*. **Part 1: the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the average.** The derivative of the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) is positive and never more than $1/4$, whatever the [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) is. With such a bound, the Leibniz [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) rule [\[3\]](#ref-wikipedia_leibniz_integral_rule) lets us [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) inside the [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> \frac{d }{d \eta} \bar{\pi}(\eta)
> &= \frac{d }{d \eta} {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta+ \alpha_j\right\}\mathclose{}}\right]\mathclose{}}
> && \text{(the average)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{d }{d \eta} {\operatorname{expit}\mathopen{}\left\{\eta+ \alpha_j\right\}\mathclose{}}\right]\mathclose{}}
> && \text{(differentiate inside)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(derivative of expit)}
> \end{aligned}
> \tag{1.4}$$
>
> The last [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) uses [Corollary: Derivative of expit](../chapters/logistic-regression.llms.md#cor-deriv-expit).
>
> **Part 2: the average times one minus the average.**
>
> $$\begin{aligned}
> &\bar{\pi}(\eta) \mathopen{}\left(1 - \bar{\pi}(\eta)\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}} \mathopen{}\left(1 - {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(the average is } {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}} \text{)}
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}} - {\mathopen{}\left({\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(expand the product)}
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}} - \mathopen{}\left({\mathbb{E}\mathopen{}\left[\pi_j^2\right]\mathclose{}} - {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}}\right)\mathclose{}
> && \text{(formula for the variance)}
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\pi_j^2\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}}
> && \text{(remove the parentheses)}
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j - \pi_j^2\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}}
> && \text{(the mean is linear)}
> \\
> &\quad = {\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(take out the factor } \pi_j \text{)}
> \end{aligned}
> \tag{1.5}$$
>
> The fourth row uses the [simplified expression for variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-variance).
>
> **Part 3: the derivative of the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) at the average.**
>
> $$\begin{aligned}
> &\frac{d }{d \eta} {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}
> \\
> &\quad = \operatorname{logit}'\mathopen{}\left(\bar{\pi}(\eta)\right)\mathclose{} \cdot\frac{d }{d \eta} \bar{\pi}(\eta)
> && \text{(chain rule)}
> \\
> &\quad = \frac{1}{\bar{\pi}(\eta) \mathopen{}\left(1 - \bar{\pi}(\eta)\right)\mathclose{}} \cdot\frac{d }{d \eta} \bar{\pi}(\eta) % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(derivative of logit)}
> \\
> &\quad = \frac{\frac{d }{d \eta} \bar{\pi}(\eta)}{\bar{\pi}(\eta) \mathopen{}\left(1 - \bar{\pi}(\eta)\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(one fraction)}
> \\
> &\quad = \frac{{\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\pi_j\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(parts 1 and 2)}
> \end{aligned}
> \tag{1.6}$$
>
> The third row uses [Corollary: Derivative of logit function](../chapters/logistic-regression.llms.md#cor-deriv-logit).
>
> **Part 4: the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is between 0 and 1.** Every $\pi_j$ is greater than 0 and less than 1, so the mean of $\pi_j \mathopen{}\left(1 - \pi_j\right)\mathclose{}$ is positive. The [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect) are not all equal, and different random effects give different [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), so the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\pi_j$ is positive too. The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) is therefore positive and smaller than the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator).

> **NOTE:**
>
> **Theorem 1.1 (The population-averaged log odds ratio is closer to zero than the cluster-specific one)** Compare two [covariate patterns](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ in the model of [Lemma 1.1](#lem-averaged-logit-slope). Let $\eta$ and $\eta^*$ be their [linear components](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and suppose that $\eta$ is greater than $\eta^*$.
>
> - In every cluster, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is $\eta- \eta^*$.
> - For the averaged [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), the logarithm of the odds ratio is ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta^*)\right\}\mathclose{}}$.
>
> The second logarithm is positive, and it is less than the first:
>
> $${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta^*)\right\}\mathclose{}} < \eta- \eta^* \tag{1.7}$$
>
> Neuhaus et al. [\[4\]](#ref-neuhaus1991comparison) report this direction for any [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect).

> **NOTE:**
>
> *Proof*. In cluster $j$, the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is $\eta+ \alpha_j$ for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\eta^* + \alpha_j$ for $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. The [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) cancels from their [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference), which leaves $\eta- \eta^*$.
>
> For the averaged probabilities, let $h(t)$ be the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(t)\right\}\mathclose{}}$ with respect to $t$. According to [Lemma 1.1](#lem-averaged-logit-slope), $h(t)$ is greater than 0 and less than 1 for every $t$.
>
> $$\begin{aligned}
> &{\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta^*)\right\}\mathclose{}}
> \\
> &\quad = \int_{\eta^*}^{\eta} h(t) \, dt
> && \text{(integral of a derivative)}
> \\
> &\quad < \int_{\eta^*}^{\eta} 1 \, dt
> && \text{(} h(t) \text{ is less than 1)}
> \\
> &\quad = \eta- \eta^*
> && \text{(integral of a constant)}
> \end{aligned}
> \tag{1.8}$$
>
> The second [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) uses the [fundamental theorem of calculus](https://morrison-lab.github.io/mds/calculus-ftc.html#cor-ftc-integral-of-deriv). The [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) in that row is positive because $h(t)$ is positive, so the averaged [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is positive too.

> **NOTE:**
>
> **Example 1.2 (Two sets of odds ratios for the cattle data)**
>
> [Table 1.1](#tbl-averaged-odds-ratio) compares periods 2 to 4 with period 1 in the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) from [Example: Contagious bovine pleuropneumonia](../chapters/intro-multilevel-models.llms.md#exm-cbpp). The table uses the averaged [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) from [Example 1.1](#exm-marginal-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > herd_log_or <- unname(cbpp_eta[-1] - cbpp_eta[1])
> > averaged_logit <- cbpp_average |> unname() |> qlogis()
> > averaged_log_or <- averaged_logit[-1] - averaged_logit[1]
> > stopifnot(abs(averaged_log_or) < abs(herd_log_or))
> > averaged_or_columns <- c(
> >   "Period", "Log odds ratio in each herd", "Averaged log odds ratio",
> >   "Odds ratio in each herd", "Averaged odds ratio"
> > )
> > averaged_or_table <- tibble::tibble(
> >   period = 2:4,
> >   herd = herd_log_or,
> >   averaged = averaged_log_or
> > ) |>
> >   dplyr::mutate(
> >     herd_or = exp(herd),
> >     averaged_or = exp(averaged)
> >   )
> > knitr::kable(averaged_or_table, digits = 3, col.names = averaged_or_columns)
> > ```
> >
> > | Period | Log odds ratio in each herd | Averaged log odds ratio | Odds ratio in each herd | Averaged odds ratio |
> > |---:|---:|---:|---:|---:|
> > | 2 | -0.992 | -0.942 | 0.371 | 0.390 |
> > | 3 | -1.128 | -1.073 | 0.324 | 0.342 |
> > | 4 | -1.580 | -1.511 | 0.206 | 0.221 |
> >
> > Table 1.1: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a new case versus period 1, in each herd and for the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) averaged over herds.
>
> Every [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) in [Table 1.1](#tbl-averaged-odds-ratio) is negative, since the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) is highest in period 1. Comparing period 1 with each later period changes every sign, so [Theorem 1.1](#thm-averaged-odds-ratio) applies to that comparison. In every [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row), the averaged logarithm is closer to zero than the logarithm for each herd, and the averaged [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is closer to 1.
>
> The two sets of odds ratios answer different questions. A farmer who asks about one herd needs the odds ratio in each herd. A veterinary service that plans for the whole region needs the averaged odds ratio.

> **NOTE:**
>
> **Theorem 1.2 (The averaged probability is closer to one half than the probability in a typical cluster)** In the setting of [Lemma 1.1](#lem-averaged-logit-slope), suppose that $-\alpha_j$ has the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) as $\alpha_j$. A [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean 0 has this property. In a typical cluster, the [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) is 0, and the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is ${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}$. If this probability is not one half, then the averaged probability $\bar{\pi}(\eta)$ is on the same side of one half, and it is closer to one half on the [logit scale](../chapters/binary-outcome-associations.llms.md#def-logit-fn):
>
> $$\mathopen{}\left|{\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}\right|\mathclose{} < \mathopen{}\left|\eta\right|\mathclose{} \tag{1.9}$$
>
> If the probability in a typical cluster is one half, then the averaged probability is one half too.

> **NOTE:**
>
> *Proof*. **Part 1: a typical [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of one half.** The [linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta$ is then 0. For every value $a$ of the [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect), changing its sign exchanges the probabilities of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) and of its [complement](https://morrison-lab.github.io/pds/probability-basics.html#def-complement):
>
> $$\begin{aligned}
> 1 - {\operatorname{expit}\mathopen{}\left\{a\right\}\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> &= 1 - \frac{{\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(expit of } a \text{)}
> \\
> &= \frac{1 + {\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}} - \frac{{\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}
> && \text{(common denominator)}
> \\
> &= \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{a\right\}\mathclose{}}}
> && \text{(subtract)}
> \\
> &= {\operatorname{expit}\mathopen{}\left\{-a\right\}\mathclose{}}
> && \text{(expit of } -a \text{)}
> \end{aligned}
> \tag{1.10}$$
>
> The first and last lines use [Theorem: The expit function has two equivalent expressions](../chapters/binary-outcome-associations.llms.md#thm-expit-expressions). The averaged probability at 0 is therefore one minus itself:
>
> $$\begin{aligned}
> \bar{\pi}(0)
> &= {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\alpha_j\right\}\mathclose{}}\right]\mathclose{}}
> && \text{(the average)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{-\alpha_j\right\}\mathclose{}}\right]\mathclose{}}
> && \text{(same distribution)}
> \\
> &= {\mathbb{E}\mathopen{}\left[1 - {\operatorname{expit}\mathopen{}\left\{\alpha_j\right\}\mathclose{}}\right]\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(change the sign)}
> \\
> &= 1 - {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\alpha_j\right\}\mathclose{}}\right]\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(the mean is linear)}
> \\
> &= 1 - \bar{\pi}(0) % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(the average)}
> \end{aligned}
> \tag{1.11}$$
>
> One half is the only number that equals one minus itself, so $\bar{\pi}(0) = 1/2$, and ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(0)\right\}\mathclose{}} = 0$.
>
> **Part 2: a typical probability that is not one half.** Compare the linear components $\eta$ and 0 with [Theorem 1.1](#thm-averaged-odds-ratio):
>
> - **If** $\eta$ is positive: the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(0)\right\}\mathclose{}}$ is positive and less than $\eta- 0$. So ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}$ is positive and less than $\eta$.
> - **If** $\eta$ is negative: the difference ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(0)\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}$ is positive and less than $0 - \eta$. So ${\operatorname{logit}\mathopen{}\left\{\bar{\pi}(\eta)\right\}\mathclose{}}$ is negative and greater than $\eta$.
>
> For either sign of $\eta$, the two [logits](../chapters/binary-outcome-associations.llms.md#def-logit-fn) have the same sign, which puts the two probabilities on the same side of one half, and [Equation 1.9](#eq-averaged-toward-half) holds.

> **NOTE:**
>
> **Example 1.3 (Averaged and typical probabilities for the cattle data)**
>
> The [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) from [Example: Contagious bovine pleuropneumonia](../chapters/intro-multilevel-models.llms.md#exm-cbpp) has [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect) with mean 0. [Table 1.2](#tbl-averaged-toward-half) compares the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) in a typical herd with the averaged probability, both from [Example 1.1](#exm-marginal-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > toward_half <- tibble::tibble(
> >   period = 1:4,
> >   typical = cbpp_typical |> unname(),
> >   averaged = cbpp_average |> unname()
> > ) |>
> >   dplyr::mutate(
> >     typical_logit = qlogis(typical),
> >     averaged_logit = qlogis(averaged)
> >   )
> > stopifnot(toward_half$averaged > toward_half$typical)
> > stopifnot(toward_half$averaged < 0.5)
> > toward_half_columns <- c(
> >   "Period", "Typical herd", "Averaged",
> >   "Logit, typical herd", "Logit, averaged"
> > )
> > knitr::kable(toward_half, digits = 3, col.names = toward_half_columns)
> > ```
> >
> > | Period | Typical herd | Averaged | Logit, typical herd | Logit, averaged |
> > |-------:|-------------:|---------:|--------------------:|----------------:|
> > |      1 |        0.198 |    0.216 |              -1.398 |          -1.288 |
> > |      2 |        0.084 |    0.097 |              -2.390 |          -2.230 |
> > |      3 |        0.074 |    0.086 |              -2.527 |          -2.361 |
> > |      4 |        0.048 |    0.057 |              -2.978 |          -2.800 |
> >
> > Table 1.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) by period, in a typical herd and averaged over herds, with their [logits](../chapters/binary-outcome-associations.llms.md#def-logit-fn).
>
> Every probability for a typical herd is less than one half. As [Theorem 1.2](#thm-averaged-toward-half) says, the averaged probability is larger in every period, and it is still less than one half.

# 2 Working correlation

> **NOTE:**
>
> **Definition 2.1 (Working correlation)** A **working [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)** is an assumed [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) for the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in one cluster. The analyst chooses its form before fitting the model, and the form may be wrong [\[1\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 2.1 (Two working correlations for four repeated measurements)** Suppose that each person is measured four times. An [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation) assumes that the four measurements are [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated). A first-order autoregressive working correlation assumes that measurements closer in time are more alike. In [Figure 2.1](#fig-working-correlation), neighboring measurements have a [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of 0.5, and each further step in time multiplies the correlation by 0.5 again.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > correlation_layers <- list(
> >   ggplot2::aes(x = column, y = row, fill = correlation),
> >   ggplot2::geom_tile(colour = "white"),
> >   ggplot2::geom_text(
> >     ggplot2::aes(label = correlation, colour = correlation > 0.6)
> >   ),
> >   ggplot2::scale_fill_gradient(low = "grey90", high = "steelblue4"),
> >   ggplot2::scale_colour_manual(values = c("FALSE" = "black", "TRUE" = "white")),
> >   ggplot2::scale_y_reverse(),
> >   ggplot2::coord_equal(),
> >   ggplot2::theme_minimal(),
> >   ggplot2::theme(legend.position = "none")
> > )
> > tidyr::expand_grid(
> >   version = c("Independence", "Autoregressive"),
> >   row = 1:4,
> >   column = 1:4
> > ) |>
> >   dplyr::mutate(
> >     base = ifelse(version == "Independence", 0, 0.5),
> >     correlation = base^abs(row - column),
> >     version = factor(version, levels = c("Independence", "Autoregressive"))
> >   ) |>
> >   ggplot2::ggplot() +
> >   correlation_layers +
> >   ggplot2::facet_wrap(~version) +
> >   ggplot2::labs(x = "Measurement", y = "Measurement")
> > ```
> >
> > [![Two four by four grids of correlations between measurements 1 to 4. In the independence grid the diagonal cells hold 1 and all others hold 0. In the autoregressive grid the diagonal cells hold 1 and the others hold 0.5 one step from the diagonal, 0.25 two steps away, and 0.125 three steps away.](marginal-models_files/figure-revealjs/working-correlation-plot-1.png)](marginal-models_files/figure-revealjs/working-correlation-plot-1.png "Figure 2.1: Independence and first-order autoregressive working correlations for four measurements of one person.")
> >
> > Figure 2.1: [Independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) and first-order autoregressive [working correlations](#def-working-correlation) for four measurements of one person.

> **NOTE:**
>
> **Definition 2.2 (Exchangeable working correlation)** An **[exchangeable](https://morrison-lab.github.io/sds/permutation-tests.html#def-exchangeable) working [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)** is a [working correlation](#def-working-correlation) that gives any two [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in a cluster the same [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $\rho$. For [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ and $k$ of cluster $i$, with $j \ne k$:
>
> $${\operatorname{Cor}\mathopen{}\left(Y_{ij}, Y_{ik}\right)\mathclose{}} \stackrel{\text{def}}{=}\rho \tag{2.1}$$
>
> [\[1\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 2.2 (Animals in the same herd)** The cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) give [counts](https://morrison-lab.github.io/sds/data.html#def-count) of animals, so they do not say which animals were seen in more than one period. We therefore assume the same [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) for every pair of animals in a herd, whether or not the two were observed in the same period. [Figure 2.2](#fig-exchangeable-correlation) shows the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) for four animals with a [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of 0.03.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # correlation_layers comes from the figure in @exm-working-correlation
> > tidyr::expand_grid(row = 1:4, column = 1:4) |>
> >   dplyr::mutate(correlation = ifelse(row == column, 1, 0.03)) |>
> >   ggplot2::ggplot() +
> >   correlation_layers +
> >   ggplot2::labs(x = "Animal", y = "Animal")
> > ```
> >
> > [![Four by four grid of correlations between animals 1 to 4. The diagonal cells are dark and hold 1. All other cells are light and hold 0.03.](marginal-models_files/figure-revealjs/exchangeable-correlation-plot-1.png)](marginal-models_files/figure-revealjs/exchangeable-correlation-plot-1.png "Figure 2.2: Exchangeable working correlation for four animals in one herd.")
> >
> > Figure 2.2: [Exchangeable working correlation](#def-exchangeable-correlation) for four animals in one herd.

> **NOTE:**
>
> **Definition 2.3 (Working covariance matrix)** Let cluster $i$ have ${n_{i}}$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) with [working correlation](#def-working-correlation) [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{R}_i$. Let $\mathbf{S}_i$ be the [diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) of the [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) that the outcomes’ [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) family gives. The **working covariance matrix** $\mathbf{V}_i$ of the cluster is the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) that has these standard deviations and this [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation):
>
> $$\underbrace{\mathbf{V}_i}_{{n_{i}} \times {n_{i}}}
> \stackrel{\text{def}}{=}
> \underbrace{\mathbf{S}_i}_{{n_{i}} \times {n_{i}}}
> \underbrace{\mathbf{R}_i}_{{n_{i}} \times {n_{i}}}
> \underbrace{\mathbf{S}_i}_{{n_{i}} \times {n_{i}}}
> \tag{2.2}$$
>
> [\[5, p. 258\]](#ref-dobson4e).

> **NOTE:**
>
> **Example 2.3 (Two animals of one herd)**
>
> Take two animals of one herd in the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), one seen in period 1 and one seen in period 4. [Example 1.1](#exm-marginal-model) gives their population-averaged [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case). Each one is an average over all herds, not a value for this herd. We use the [exchangeable working correlation](#def-exchangeable-correlation) from [Example 2.2](#exm-exchangeable-correlation).
>
> Show R code
>
> ``` downlit
> pair_prob <- cbpp_average[c(1, 4)]
> pair_sd <- sqrt(pair_prob * (1 - pair_prob))
> sd_matrix <- diag(pair_sd)
> pair_correlation <- 0.03
> correlation_matrix <- diag(2)
> correlation_matrix[1, 2] <- pair_correlation
> correlation_matrix[2, 1] <- pair_correlation
> working_covariance <- sd_matrix %*% correlation_matrix %*% sd_matrix
> working_covariance |> round(digits = 4)
> #>        [,1]   [,2]
> #> [1,] 0.1694 0.0029
> #> [2,] 0.0029 0.0540
> ```
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) is 0.1694 in period 1, and it is 0.0540 in period 4. The other two entries are the working [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov), which is 0.03 times the two [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd).

# 3 Generalized estimating equations

> **NOTE:**
>
> **Definition 3.1 (Generalized estimating equations)** Let cluster $i$ have ${n_{i}}$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i$ and mean [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i$ from a [marginal model](#def-marginal-model) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\mathbf{V}_i$ be the [working covariance matrix](#def-working-covariance) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i$. The **generalized estimating equations** (GEE) for $n$ clusters are the equations for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\sum_{i=1}^n
> \underbrace{{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top}}_{p \times {n_{i}}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> \underbrace{{\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1}}_{{n_{i}} \times {n_{i}}}
> \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}}_{{n_{i}} \times 1}
> = \mathbf{0}_{p \times 1}
> \tag{3.1}$$
>
> [\[1\]](#ref-gallis2020xtgeebcv), [\[5, p. 258\]](#ref-dobson4e), [\[6\]](#ref-wiktionary_generalized_estimating_equations).

> **NOTE:**
>
> **Example 3.1 (Period effects averaged over herds)** We fit a [marginal model](#def-marginal-model) to the `cbpp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with `geeglm()` from the `geepack` package [\[7\]](#ref-halekoh2006geepack). The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) is between animals, so the data need one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per animal. We therefore first expand the herd [counts](https://morrison-lab.github.io/sds/data.html#def-count) into 842 rows. Each row is one animal in one period.
>
> Show R code
>
> ``` downlit
> cbpp_animals <-
>   cbpp |>
>   dplyr::mutate(healthy = size - incidence) |>
>   tidyr::pivot_longer(
>     c(incidence, healthy),
>     names_to = "status",
>     values_to = "animals"
>   ) |>
>   tidyr::uncount(animals) |>
>   dplyr::mutate(case = as.numeric(status == "incidence")) |>
>   dplyr::arrange(herd, period)
>
> cbpp_gee <- geepack::geeglm(
>   case ~ period,
>   id = herd,
>   data = cbpp_animals,
>   family = binomial,
>   corstr = "exchangeable"
> )
> summary(cbpp_gee)$coefficients
> ```
>
> Show R code
>
> ``` downlit
> cbpp_gee$geese$alpha
> #>     alpha 
> #> 0.0298793
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two animals in the same herd is 0.030, the value that we used in [Figure 2.2](#fig-exchangeable-correlation). Averaged over herds, the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of a new case in period 4 are ${\operatorname{exp}\mathopen{}\left\{-1.489\right\}\mathclose{}} = 0.23$ times the odds in period 1. Averaging the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) from the [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) in [Example 1.1](#exm-marginal-model) gave nearly the same [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), 0.22. For a given herd, the mixed model [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) an odds ratio of 0.21. [Figure 3.1](#fig-gee) compares the two models for every period.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wald_or <- function(estimate, se, model) {
> >   tibble::tibble(
> >     period = 2:4,
> >     model = model,
> >     or = exp(estimate),
> >     lower = exp(estimate - qnorm(0.975) * se),
> >     upper = exp(estimate + qnorm(0.975) * se)
> >   )
> > }
> > cbpp_glmer_coef <- summary(cbpp_glmer)$coefficients[-1, ]
> > cbpp_gee_coef <- summary(cbpp_gee)$coefficients[-1, ]
> > dplyr::bind_rows(
> >   wald_or(cbpp_glmer_coef[, 1], cbpp_glmer_coef[, 2], "Mixed model"),
> >   wald_or(cbpp_gee_coef[, 1], cbpp_gee_coef[, 2], "Marginal model (GEE)")
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = or, y = factor(period), colour = model, shape = model) +
> >   ggplot2::geom_pointrange(
> >     ggplot2::aes(xmin = lower, xmax = upper),
> >     position = ggplot2::position_dodge(width = 0.5)
> >   ) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = "Odds ratio versus period 1 (log scale)",
> >     y = "Period",
> >     colour = "",
> >     shape = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Odds ratios with 95% confidence intervals for periods 2, 3 and 4 versus period 1, on a log scale from about 0.09 to 0.81. In each period the marginal estimate, 0.38, 0.34 and 0.23, is slightly larger than the mixed model estimate, 0.37, 0.32 and 0.21.](marginal-models_files/figure-revealjs/cbpp-gee-plot-1.png)](marginal-models_files/figure-revealjs/cbpp-gee-plot-1.png "Figure 3.1: Odds ratios for a new case versus period 1, from the mixed model and the marginal model, with 95% confidence intervals.")
> >
> > Figure 3.1: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a new case versus period 1, from the [mixed model](../chapters/intro-multilevel-models.llms.md#def-mixed-model) and the [marginal model](#def-marginal-model), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> **Theorem 3.1 (The generalized estimating equations have mean zero under any working correlation)** Let the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{X}_i$ hold the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) of every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in cluster $i$, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i$ be the cluster’s [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector). Suppose that the [marginal model](#def-marginal-model) is right at the true [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so that each cluster’s outcome vector has mean $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i$ given the covariates $\mathbf{X}$ of all the clusters:
>
> $${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i \mid\mathbf{X}\right]\mathclose{}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i \tag{3.2}$$
>
> Suppose also that each working [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\mathbf{V}_i$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix) and depends only on $\mathbf{X}_i$. It does not have to be the true covariance matrix.
>
> Then, at the true coefficients, the left side of the [generalized estimating equations](#def-gee) has mean zero given $\mathbf{X}$:
>
> $${{\mathbb{E}\mathopen{}\left[\sum_{i=1}^n{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}} \mid\mathbf{X}\right]\mathclose{}}} % <!-- check-macro-expansions: allow: the derivative of the mean, not a product -->
> = \mathbf{0}_{p \times 1}
> \tag{3.3}$$
>
> [\[8\]](#ref-liang1986longitudinal), [\[9, p. 281\]](#ref-vittinghoff2e).

> **NOTE:**
>
> *Proof*. Let $\mathbf{A}_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the $p \times {n_{i}}$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1}$. It depends only on $\mathbf{X}_i$ and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so it is a constant given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). Every [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in these steps is [conditional on](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) the covariates $\mathbf{X}$ of all the clusters.
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}\right]\mathclose{}}
> &= \sum_{i=1}^n{\mathbb{E}\mathopen{}\left[\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}\right]\mathclose{}}
> && \text{(the mean is linear)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right]\mathclose{}}
> && \text{(} \mathbf{A}_i \text{ is constant)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left({\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i\right]\mathclose{}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}
> && \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i \text{ is constant)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}
> && \text{(the marginal model is right)}
> \\ &= \mathbf{0}_{p \times 1}
> && \text{(every term is zero)}
> \end{aligned}
> \tag{3.4}$$
>
> No step used the true [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i$.

> **NOTE:**
>
> **Example 3.2 (Two working correlations for the cattle data)**
>
> We refit the [marginal model](#def-marginal-model) in [Example 3.1](#exm-gee) with an [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation), which ignores the herds.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cbpp_gee_indep <- update(cbpp_gee, corstr = "independence")
> > gee_fits <- list(
> >   Independence = cbpp_gee_indep,
> >   Exchangeable = cbpp_gee
> > )
> > gee_columns <- c(
> >   "Working correlation", "Period", "Odds ratio", "Log odds ratio",
> >   "Robust standard error"
> > )
> > gee_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "correlation") |>
> >   dplyr::filter(term != "(Intercept)") |>
> >   dplyr::mutate(
> >     period = readr::parse_number(term),
> >     odds_ratio = exp(estimate)
> >   ) |>
> >   dplyr::select(correlation, period, odds_ratio, estimate, std.error) |>
> >   knitr::kable(
> >     digits = 2,
> >     col.names = gee_columns
> >   )
> > ```
> >
> > | Working correlation | Period | Odds ratio | Log odds ratio | Robust standard error |
> > |:--------------------|-------:|-----------:|---------------:|----------------------:|
> > | Independence        |      2 |       0.31 |          -1.17 |                  0.44 |
> > | Independence        |      3 |       0.27 |          -1.30 |                  0.50 |
> > | Independence        |      4 |       0.17 |          -1.78 |                  0.39 |
> > | Exchangeable        |      2 |       0.38 |          -0.97 |                  0.39 |
> > | Exchangeable        |      3 |       0.34 |          -1.09 |                  0.44 |
> > | Exchangeable        |      4 |       0.23 |          -1.49 |                  0.30 |
> >
> > Table 3.1: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a new case versus period 1, from two [generalized estimating equations](#def-gee) fits to the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> The [exchangeable](#def-exchangeable-correlation) fit [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a positive [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between animals in the same herd, so the [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) version is probably wrong. [Theorem 3.1](#thm-gee-mean-zero) says that its equations still have mean zero if the model for the mean is right, so the true [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the true [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are the same for both versions. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) odds ratios in [Table 3.1](#tbl-gee-working-correlations) are not equal, because the two versions weight the herds differently, and the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have only 15 herds.

> **NOTE:**
>
> **Theorem 3.2 (With an independence working correlation, the equations of a logistic marginal model are the logistic score equations)** Consider a [marginal model](#def-marginal-model) with the [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn) for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var). Let $y_{ij}$ be the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ in cluster $i$, let $\mu_{ij}$ be its mean, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}$ be its [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector). Suppose that the [working correlation](#def-working-correlation) assumes [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt), so that $\mathbf{R}_i$ is the [identity matrix](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-identity-matrix).
>
> Then the left side of the [generalized estimating equations](#def-gee) is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over every observation in every cluster. Each term is the observation’s covariate vector times its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) ${\mathopen{}\left(y_{ij} - \mu_{ij}\right)\mathclose{}}$:
>
> $$\sum_{i=1}^n{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}} % <!-- check-macro-expansions: allow: the derivative of the mean, not a product -->
> = \sum_{i=1}^n\sum_{j=1}^{{n_{i}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} {\mathopen{}\left(y_{ij} - \mu_{ij}\right)\mathclose{}}
> \tag{3.5}$$
>
> The right side of [Equation 3.5](#eq-gee-independence) is the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) that treats all the observations as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) ([Theorem: The logistic score function is the transposed design matrix times the error vector](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-fn)). A [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ solves the generalized estimating equations [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) it solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) of that logistic regression model.

> **NOTE:**
>
> *Proof*. First, we find the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) one mean. The mean is $\mu_{ij} = {\operatorname{expit}\mathopen{}\left\{\eta_{ij}\right\}\mathclose{}}$, where $\eta_{ij} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mu_{ij}
> &= \mathopen{}\left(\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \eta_{ij}\right)\mathclose{} {\operatorname{expit}'\mathopen{}\left\{\eta_{ij}\right\}\mathclose{}}
> && \text{(chain rule)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} {\operatorname{expit}'\mathopen{}\left\{\eta_{ij}\right\}\mathclose{}}
> && \text{(derivative of a dot product)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} \mu_{ij} \mathopen{}\left(1 - \mu_{ij}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(derivative of expit)}
> \end{aligned}
> \tag{3.6}$$
>
> Next, we find the [working covariance matrix](#def-working-covariance):
>
> $$\begin{aligned}
> \mathbf{V}_i
> &= \mathbf{S}_i \mathbf{R}_i \mathbf{S}_i
> && \text{(working covariance matrix)}
> \\ &= \mathbf{S}_i \mathbb{I}_{{n_{i}}} \mathbf{S}_i
> && \text{(independence)}
> \\ &= \mathbf{S}_i \mathbf{S}_i
> && \text{(identity matrix)}
> \end{aligned}
> \tag{3.7}$$
>
> The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{S}_i$ is [diagonal](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix), and it holds the [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), so $\mathbf{V}_i$ is diagonal and holds the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). According to [Theorem 2 in Key distributions (Probability for Data Science)](https://morrison-lab.github.io/pds/distributions.html#thm-binomial-moments) with one trial, the variance of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) is $\mu_{ij} \mathopen{}\left(1 - \mu_{ij}\right)\mathclose{}$. This variance is positive, because the values of the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) are greater than 0 and less than 1. The [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of $\mathbf{V}_i$ is therefore diagonal, and it holds the [reciprocals](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the variances.
>
> Finally, we multiply the three factors for cluster $i$. [Column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $j$ in the first factor ${\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top}$ is $\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mu_{ij}$, so the product is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) of the cluster:
>
> $$\begin{aligned}
> &{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}} % <!-- check-macro-expansions: allow: the derivative of the mean, not a product -->
> \\[1.5ex] &= \sum_{j=1}^{{n_{i}}} \mathopen{}\left(\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mu_{ij}\right)\mathclose{} \frac{1}{\mu_{ij} \mathopen{}\left(1 - \mu_{ij}\right)\mathclose{}} {\mathopen{}\left(y_{ij} - \mu_{ij}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(product with a diagonal matrix)}
> \\ &= \sum_{j=1}^{{n_{i}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} \mu_{ij} \mathopen{}\left(1 - \mu_{ij}\right)\mathclose{} \frac{1}{\mu_{ij} \mathopen{}\left(1 - \mu_{ij}\right)\mathclose{}} {\mathopen{}\left(y_{ij} - \mu_{ij}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(derivative of one mean)}
> \\ &= \sum_{j=1}^{{n_{i}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij} {\mathopen{}\left(y_{ij} - \mu_{ij}\right)\mathclose{}}
> \\ &\quad \text{(a number times its reciprocal is 1)}
> \end{aligned}
> \tag{3.8}$$
>
> Adding the clusters gives [Equation 3.5](#eq-gee-independence). The left side of the [generalized estimating equations](#def-gee) equals the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so both are zero for the same values of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> **Example 3.3 (Logistic regression and an independence working correlation for the cattle data)**
>
> [Example 3.2](#exm-gee-mean-zero) fits the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with an [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation). [Table 3.2](#tbl-gee-independence) compares that fit with ordinary [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) on the same data, which have 842 [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cbpp_glm <- glm(case ~ period, data = cbpp_animals, family = "binomial")
> > stopifnot(cbpp_glm$converged)
> > independence_fits <- list(
> >   `Logistic regression` = cbpp_glm,
> >   `Estimating equations` = cbpp_gee_indep
> > )
> > independence_columns <- c(
> >   "Coefficient", "Logistic regression, estimate",
> >   "Estimating equations, estimate", "Logistic regression, standard error",
> >   "Estimating equations, robust standard error"
> > )
> > gee_independence_table <- independence_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "method") |>
> >   dplyr::select(method, term, estimate, std.error) |>
> >   tidyr::pivot_wider(
> >     names_from = method,
> >     values_from = estimate:std.error
> >   )
> > gee_independence_table |>
> >   knitr::kable(digits = 3, col.names = independence_columns)
> > ```
> >
> > | Coefficient | Logistic regression, estimate | Estimating equations, estimate | Logistic regression, standard error | Estimating equations, robust standard error |
> > |:---|---:|---:|---:|---:|
> > | (Intercept) | -1.269 | -1.269 | 0.145 | 0.275 |
> > | period2 | -1.171 | -1.171 | 0.291 | 0.440 |
> > | period3 | -1.301 | -1.301 | 0.313 | 0.496 |
> > | period4 | -1.782 | -1.782 | 0.413 | 0.388 |
> >
> > Table 3.2: [Estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) and from [generalized estimating equations](#def-gee) with an [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation).
>
> The two [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in each row are equal, as [Theorem 3.2](#thm-gee-independence) says. The [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are not equal. Logistic regression treats the animals of one herd as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). The [robust standard errors](../chapters/overdispersion-excess-zeros.llms.md#def-robust-se) do not.

> **NOTE:**
>
> *Remark 3.1* (Robust standard errors need many clusters). GEE software reports a robust (“sandwich”) [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) by default, which uses the spread of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) in each cluster instead of trusting the [working correlation](#def-working-correlation). If the clusters are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of each other, the model for the mean is correct, and there are many clusters, then the coefficient [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and the robust standard errors remain valid even if the [working correlation](#def-working-correlation) is wrong [\[1\]](#ref-gallis2020xtgeebcv). With fewer than 30 to 40 clusters, the robust [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) estimate tends to be too small, so true [null hypotheses](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) are rejected too often [\[1\]](#ref-gallis2020xtgeebcv). The `cbpp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have only 15 herds, so the [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [marginal model](#def-marginal-model) in [Figure 3.1](#fig-gee) are probably too narrow.

> **NOTE:**
>
> *Remark 3.2* (Sort the rows by cluster first). Both packages treat each run of consecutive [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) with the same `id` as one cluster. If the rows of a cluster are not together, the software [counts](https://morrison-lab.github.io/sds/data.html#def-count) too many clusters, as [Example 3.4](#exm-gee-row-order) shows.

> **NOTE:**
>
> **Example 3.4 (The cattle data sorted by period)**
>
> Sorting the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by period instead of by herd changes how many clusters `geeglm()` finds:
>
> Show R code
>
> ``` downlit
> cbpp_unsorted <- update(
>   cbpp_gee,
>   data = dplyr::arrange(cbpp_animals, period, herd)
> )
> length(cbpp_unsorted$geese$clusz)
> #> [1] 56
> length(cbpp_gee$geese$clusz)
> #> [1] 15
> ```
>
> It finds 56 clusters instead of 15, with no error or warning.

> **NOTE:**
>
> *Remark 3.3* (Choosing between `gee` and `geepack`). Two long-standing R packages fit GEE models: [`geepack`](https://cran.r-project.org/package=geepack) and [`gee`](https://cran.r-project.org/package=gee). For the model in [Example 3.1](#exm-gee), their [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) differ by less than 0.002, and their robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) by less than 0.001. We use `geepack` because its output works with more of the tools in this book ([Table 3.3](#tbl-gee-packages)).
>
> Avoid [`broom::tidy()`](https://generics.r-lib.org/reference/tidy.html) on a `gee` fit. The function warns that its `gee` method is not maintained, and the [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) named `p.value` holds the robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE).

> **NOTE:**
>
> | Comparison | `geepack` | `gee` |
> |----|----|----|
> | Function | `geeglm()` | `gee()` |
> | [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) in [`summary()`](https://rdrr.io/r/base/summary.html) | yes | no, only [z statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) |
> | [`anova()`](https://rdrr.io/r/stats/anova.html) | yes | no |
> | Jackknife [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) | yes | no |
> | Criterion for comparing [correlations](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) | `QIC()` | none |
> | Autoregressive correlation | order 1 | any order |
> | `tbl_regression()` | works | cannot list the variables |
>
> Table 3.3: Comparison of `geepack` 1.3.13 and `gee` 4.13-31. The `tbl_regression()` function is from the `gtsummary` package.

# References

\[1\]

J. A. Gallis, F. Li, and E. L. Turner, “Xtgeebcv: A command for bias-corrected sandwich variance estimation for GEE analyses of cluster randomized trials,” *The Stata Journal*, vol. 20, no. 2, pp. 363–381, 2020, doi: [10.1177/1536867X20931001](https://doi.org/10.1177/1536867X20931001).

\[2\]

Wikipedia contributors, “Marginal model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Marginal_model>

\[3\]

Wikipedia contributors, “Leibniz integral rule — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Leibniz_integral_rule>

\[4\]

J. M. Neuhaus, J. D. Kalbfleisch, and W. W. Hauck, “A comparison of cluster-specific and population-averaged approaches for analyzing correlated binary data,” *International Statistical Review*, vol. 59, no. 1, pp. 25–35, 1991, doi: [10.2307/1403572](https://doi.org/10.2307/1403572).

\[5\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[6\]

Wiktionary contributors, “Generalized estimating equations — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/generalized_estimating_equations>

\[7\]

U. Halekoh, S. Højsgaard, and J. Yan, “The R package geepack for generalized estimating equations,” *Journal of Statistical Software*, vol. 15, no. 2, pp. 1–11, 2006, doi: [10.18637/jss.v015.i02](https://doi.org/10.18637/jss.v015.i02).

\[8\]

K.-Y. Liang and S. L. Zeger, “Longitudinal data analysis using generalized linear models,” *Biometrika*, vol. 73, no. 1, pp. 13–22, 1986, doi: [10.1093/biomet/73.1.13](https://doi.org/10.1093/biomet/73.1.13).

\[9\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

Back to top
