# Checking MCMC Output

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 10:45:53 (UTC)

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

An inference from the draws of a [Markov chain Monte Carlo (MCMC)](../chapters/mcmc.llms.md#def-mcmc) method is valid only when its chains have [converged](../chapters/mcmc.llms.md#def-mcmc) to the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [\[1, in Chapter 13, p. 302\]](#ref-dobson4e). We check several chains against each other and repair a sampler that fails the check. Then we use its draws to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and compare models. One [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) serves throughout: deaths of beetles after five hours of [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to a gas.

# 1 Several chains

The [Metropolis–Hastings algorithm](../chapters/mcmc.llms.md#def-mh) and the [Gibbs sampler](../chapters/mcmc.llms.md#def-gibbs-sampler) produce draws that depend on each other, and a chain can take many iterations to reach its [stationary distribution](../chapters/mcmc.llms.md#def-stationary-distribution). We therefore start several chains at different values. Chains that have [converged](../chapters/mcmc.llms.md#def-mcmc) move over the same region, whatever their starting values were.

> **NOTE:**
>
> **Example 1.1 (Two chains for the beetle mortality data)** The `beetle` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has eight groups of beetles [\[1, Table 7.2\]](#ref-dobson4e). In group $i$, $n_i$ beetles were [exposed](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to dose $x_i$, the base-10 [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of a gas concentration. By the end of the experiment, $y_i$ of the $n_i$ beetles had died. Our model is a [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), in which the death [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_i$ of group $i$ satisfies
>
> $${\operatorname{logit}\mathopen{}\left\{\pi_i\right\}\mathclose{}} = \beta_0 + \beta_1 x_i.
> \tag{1.1}$$
>
> We give $(\beta_0, \beta_1)$ a [flat prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-flat-prior), so the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) is [proportional to the likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#cor-flat-prior-posterior). The [proposal](../chapters/mcmc.llms.md#def-proposal-distribution) adds [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) to both entries. It is [symmetric](../chapters/mcmc.llms.md#def-symmetric-proposal), so the [acceptance ratio](../chapters/mcmc.llms.md#def-acceptance-ratio) is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two [likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik).
>
> The code runs this sampler for three versions of the model. Here we look at the first, `Logit, raw dose`. Its two chains start with [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 10 and 60.
>
> Show R code
>
> ``` downlit
> beetle <- dobson::beetle |>
>   dplyr::rename(
>     dose = x,
>     exposed = n,
>     died = y
>   )
> mean_dose <- mean(beetle$dose)
> model_runs <- tibble::tribble(
>   ~version, ~link, ~centre,
>   "Logit, raw dose", "logit", 0,
>   "Logit, centered dose", "logit", mean_dose,
>   "Complementary log-log, centered dose", "cloglog", mean_dose
> )
> n_iterations <- 10000
> start_slopes <- c(10, 60)
> step_sd <- c(0.2, 4)
> set.seed(1)
> iterations <- seq_len(n_iterations)
> run_draws <- list()
> # nolint start: base_subset_linter.
> for (run in seq_along(model_runs$version)) {
>   inverse_link <- stats::make.link(model_runs$link[run])$linkinv
>   centred_dose <- beetle$dose - model_runs$centre[run]
>   design <- stats::model.matrix(~centred_dose)
>   # each starting line has linear predictor 0 at the mean dose
>   start_intercepts <- start_slopes * (model_runs$centre[run] - mean_dose)
>   start_values <- c(start_intercepts, start_slopes)
>   current <- matrix(
>     data = start_values,
>     nrow = 2,
>     byrow = TRUE
>   )
>   # the first candidate is the starting line, so -Inf accepts it for certain
>   current_log_lik <- c(-Inf, -Inf)
>   intercepts <- matrix(
>     data = NA_real_,
>     nrow = n_iterations,
>     ncol = 2
>   )
>   slopes <- intercepts
>   deviances <- intercepts
>   for (iteration in iterations) {
>     steps <- stats::rnorm(4)
>     candidate <- current + (iteration > 1) * step_sd * steps
>     linear_predictor <- design %*% candidate
>     death_probability <- inverse_link(linear_predictor)
>     log_masses <- stats::dbinom(
>       x = beetle$died,
>       size = beetle$exposed,
>       prob = death_probability,
>       log = TRUE
>     )
>     candidate_log_lik <- matrix(log_masses, ncol = 2) |>
>       colSums()
>     uniform_draws <- stats::runif(2)
>     log_uniform <- log(uniform_draws)
>     usable <- is.finite(candidate_log_lik)
>     stopifnot(usable)
>     accepted <- log_uniform < candidate_log_lik - current_log_lik
>     current[, accepted] <- candidate[, accepted]
>     current_log_lik[accepted] <- candidate_log_lik[accepted]
>     intercepts[iteration, ] <- current[1, ]
>     slopes[iteration, ] <- current[2, ]
>     deviances[iteration, ] <- -2 * current_log_lik
>   }
>   run_draws[[run]] <- tidyr::expand_grid(
>     start_slope = start_slopes,
>     iteration = iterations
>   ) |>
>     dplyr::mutate(
>       version = model_runs$version[run],
>       intercept = as.vector(intercepts),
>       slope = as.vector(slopes),
>       deviance = as.vector(deviances)
>     )
> }
> # nolint end
> beetle_draws <- dplyr::bind_rows(run_draws)
> beetle_draws |>
>   dplyr::summarize(
>     acceptance_rate = mean(slope != dplyr::lag(slope), na.rm = TRUE),
>     .by = c(version, start_slope)
>   )
> ```
>
> With the raw dose, both chains accept less than 4% of the candidates. [Figure 1.1](#fig-beetle-raw-trace) shows both chains.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `beetle_draws`, made in _code-beetle-chains.qmd.
> > iteration_label <- "Iteration"
> > slope_label <- "Slope"
> > start_label <- "Starting slope"
> > # nolint start: object_usage_linter.
> > raw_draws <- beetle_draws |>
> >   dplyr::filter(version == "Logit, raw dose") |>
> >   dplyr::mutate(start = factor(start_slope))
> > # nolint end
> > raw_draws |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = iteration,
> >     y = slope,
> >     colour = start
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = iteration_label,
> >     y = slope_label,
> >     colour = start_label
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Trace plots of the slope against the iteration number for two chains. The chain that starts at 10 stays below 16 and the chain that starts at 60 stays above 57 for all 10,000 iterations, so they never meet.](mcmc-diagnostics_files/figure-revealjs/beetle-raw-trace-1.png)](mcmc-diagnostics_files/figure-revealjs/beetle-raw-trace-1.png "Figure 1.1: Trace plots of the slope with the raw dose.")
> >
> > Figure 1.1: [Trace plots](../chapters/mcmc.llms.md#def-trace-plot) of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with the raw dose.
>
> After 10,000 iterations, the two chains still have not met. At least one of them is far from the posterior, so neither can be used.

# 2 The potential scale reduction factor

> **NOTE:**
>
> **Definition 2.1 (Potential scale reduction factor)**
>
> Suppose that $m$ chains each give $n$ draws of a [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\theta$ after [burn-in](../chapters/mcmc.llms.md#def-burnin). Let chain $j$ have [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${{\bar{\theta}}_{j}}$ and [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) $s_j^2$, and let ${\bar{\theta}}$ be the mean of all the draws. The **potential scale reduction factor** is the number $\hat{R}$ that this calculation gives at its end [\[2, Sec. 3.1\]](#ref-vehtari2021rank):
>
> $$\begin{aligned}
> W &\stackrel{\text{def}}{=}\frac{1}{m}\sum_{j=1}^{m} s_j^2
> && \text{(within chains)}\\
> B &\stackrel{\text{def}}{=}\frac{n}{m - 1} \sum_{j=1}^{m} {\mathopen{}\left({{\bar{\theta}}_{j}} - {\bar{\theta}}\right)\mathclose{}}^{2}
> && \text{(between chains)}\\
> \hat{V} &\stackrel{\text{def}}{=}\frac{n - 1}{n} W + \frac{1}{n} B
> && \text{(pooled)}\\
> \hat{R}&\stackrel{\text{def}}{=}\sqrt{\frac{\hat{V}}{W}}.
> \end{aligned}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Potential scale reduction factor for the beetle chains)**
>
> Take the two chains of [Example 1.1](#exm-beetle-chains). We discard the first 1,000 iterations as [burn-in](../chapters/mcmc.llms.md#def-burnin). The code computes the four quantities of [Equation 2.1](#eq-psrf) for the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).
>
> Show R code
>
> ``` downlit
> # Uses `beetle_draws`, made in _code-beetle-chains.qmd.
> # nolint start: object_usage_linter.
> kept_draws <- beetle_draws |>
>   dplyr::filter(iteration > 1000)
> # nolint end
> psrf_table <- kept_draws |>
>   dplyr::summarize(
>     n = dplyr::n(),
>     chain_mean = mean(slope),
>     chain_variance = stats::var(slope),
>     .by = c(version, start_slope)
>   ) |>
>   dplyr::summarize(
>     n = dplyr::first(n),
>     w = mean(chain_variance),
>     b = n * stats::var(chain_mean),
>     .by = version
>   ) |>
>   dplyr::mutate(
>     v = (n - 1) / n * w + b / n,
>     r = sqrt(v / w)
>   )
> psrf_table |>
>   dplyr::filter(version == "Logit, raw dose")
> ```
>
> The [potential scale reduction factor](#def-psrf) is about 24. [Figure 2.1](#fig-psrf-means) shows why: the chain [means](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-mean) are far apart, and each chain barely varies around its own mean.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > chain_label <- "Starting slope"
> > mean_label <- "Slope (mean and 1 standard deviation each way)"
> > raw_summaries <- kept_draws |>
> >   dplyr::filter(version == "Logit, raw dose") |>
> >   dplyr::summarize(
> >     chain_mean = mean(slope),
> >     chain_sd = stats::sd(slope),
> >     .by = start_slope
> >   ) |>
> >   dplyr::mutate(
> >     start = factor(start_slope),
> >     low = chain_mean - chain_sd,
> >     high = chain_mean + chain_sd
> >   )
> > raw_summaries |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = chain_mean,
> >     y = start,
> >     xmin = low,
> >     xmax = high
> >   ) +
> >   ggplot2::geom_pointrange() +
> >   ggplot2::labs(
> >     x = mean_label,
> >     y = chain_label
> >   )
> > ```
> >
> > [![Two short horizontal bars on an axis of slopes from about 10 to 60. The bar of the first chain runs from 11 to 14 and the bar of the second chain from 58 to 60, so a wide gap separates them.](mcmc-diagnostics_files/figure-revealjs/psrf-means-1.png)](mcmc-diagnostics_files/figure-revealjs/psrf-means-1.png "Figure 2.1: The mean of each chain, with one standard deviation on each side.")
> >
> > Figure 2.1: The mean of each chain, with one [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) on each side.

The [potential scale reduction factor](#def-psrf) compares two [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). If all the chains have [converged](../chapters/mcmc.llms.md#def-mcmc), both $\hat{V}$ and $W$ estimate it, so $\hat{R}$ is close to 1. If the chains are in different regions, their [means](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-mean) [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference), so $B$ is large and $\hat{R}$ is well above 1.

A value near 1 does not prove [convergence](../chapters/mcmc.llms.md#def-mcmc): chains that are all stuck in the same wrong region also agree. So the starting values should be spread more widely than the posterior [\[3, p. 436\]](#ref-brooks1998general).

- **Split chains:** current software cuts each chain in half and treats the halves as separate chains, which also detects a chain that is still drifting [\[2, Sec. 3.1\]](#ref-vehtari2021rank).
- **Names:** the factor is also called the Gelman–Rubin [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic). Software prints it as `psrf` or `Rhat`.
- **Small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample):** [`coda::gelman.diag()`](https://rdrr.io/pkg/coda/man/gelman.diag.html) uses the version of Brooks and Gelman. It adds a further $B / (m n)$ to $\hat{V}$ [\[3, p. 437\]](#ref-brooks1998general). It then corrects for the uncertainty in the variance estimates [\[3, Sec. 1.3\]](#ref-brooks1998general). Its value therefore differs slightly from [Equation 2.1](#eq-psrf).

# 3 The importance of parameterization

Two ways to write the same model can give chains that move very differently [\[1, in Chapter 13, pp. 299–302\]](#ref-dobson4e). A strong [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) in the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) slows a sampler down. Its candidates then mostly miss the narrow band that holds most of the [posterior probability](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior), as in the [Gibbs sampler](../chapters/mcmc.llms.md#def-gibbs-sampler) of [Example: Gibbs sampling from a correlated Gaussian target](../chapters/mcmc.llms.md#exm-gibbs-bivariate-normal) with correlation 0.99.

Subtracting the mean of a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is called *centering*. If the values of the covariate are far from 0 compared with their spread, then centering removes most of the correlation between its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) and the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), as [Theorem 3.1](#thm-centering-correlation) shows. Centering changes the interpretation of the intercept term. The slope and every [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) stay the same.

> **NOTE:**
>
> **Example 3.1 (Centering the dose repairs the beetle sampler)** The model of [Example 1.1](#exm-beetle-chains) has another form, with the centered dose $x_i - {\bar{x}}$:
>
> $${\operatorname{logit}\mathopen{}\left\{\pi_i\right\}\mathclose{}} = \beta_0^* + \beta_1 \mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}.
> \tag{3.1}$$
>
> The two models give the same [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) when $\beta_0^* = \beta_0 + \beta_1 {\bar{x}}$. The second version in the code is `Logit, centered dose`. Its [proposal](../chapters/mcmc.llms.md#def-proposal-distribution) and its starting lines are those of the first version. [Figure 3.1](#fig-beetle-centered-trace) shows its two chains.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `beetle_draws`, made in _code-beetle-chains.qmd, and the axis labels
> > # of _exm-beetle-chains.qmd.
> > # nolint start: object_usage_linter.
> > centred_draws <- beetle_draws |>
> >   dplyr::filter(
> >     version == "Logit, centered dose",
> >     iteration <= 500
> >   ) |>
> >   dplyr::mutate(start = factor(start_slope))
> > centred_trace <- centred_draws |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = iteration,
> >     y = slope,
> >     colour = start
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = iteration_label,
> >     y = slope_label,
> >     colour = start_label
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > # nolint end
> > centred_trace
> > ```
> >
> > [![Trace plots of the slope for the first 500 iterations of two chains. One starts at 10 and the other at 60. Both are between 25 and 45 after 50 iterations, and then they move over the same region.](mcmc-diagnostics_files/figure-revealjs/beetle-centered-trace-1.png)](mcmc-diagnostics_files/figure-revealjs/beetle-centered-trace-1.png "Figure 3.1: Trace plots of the slope with the centered dose: the first 500 iterations.")
> >
> > Figure 3.1: [Trace plots](../chapters/mcmc.llms.md#def-trace-plot) of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with the centered dose: the first 500 iterations.
>
> Now both chains accept about 40% of the candidates, and they meet within 50 iterations. The [potential scale reduction factor](#def-psrf) of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) falls from about 24 to 1.001.

> **NOTE:**
>
> **Theorem 3.1 (Centering at the weighted mean makes the two estimated coefficients uncorrelated)** Let a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) have one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0^* + \beta_1 \mathopen{}\left(x_i - c\right)\mathclose{}$ for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, where the center $c$ is a number that we choose. Let the [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) of the two [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_0^*$ and $\hat{\beta}_1$ be
>
> $$\underbrace{\mathbf{J}}_{2 \times 2}
> = \sum_{i=1}^{n} w_i
> \begin{pmatrix}1 & x_i - c \\ x_i - c & {\mathopen{}\left(x_i - c\right)\mathclose{}}^{2}\end{pmatrix}
> \tag{3.2}$$
>
> where the weight $w_i$ is minus the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) $\ell_i''$ of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of observation $i$ with respect to its linear predictor, and every weight is positive. Let ${\bar{x}}_w$ be the [weighted mean](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the covariate, and let $v$ be its weighted [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $$\begin{aligned}
> {\bar{x}}_w &\stackrel{\text{def}}{=}\frac{\sum_{i=1}^{n} w_i x_i}{\sum_{i=1}^{n} w_i}
> \\
> v &\stackrel{\text{def}}{=}\frac{\sum_{i=1}^{n} w_i {\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{}}^{2}}{\sum_{i=1}^{n} w_i}
> \end{aligned}
> \tag{3.3}$$
>
> If the covariate takes at least two values, then the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $r$ that the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\mathopen{}\left(\mathbf{J}\right)\mathclose{}}^{-1}$ gives for the two estimates is:
>
> $$r = \frac{c - {\bar{x}}_w}{\sqrt{{\mathopen{}\left(c - {\bar{x}}_w\right)\mathclose{}}^{2} + v}}
> \tag{3.4}$$
>
> This correlation is 0 if the center is the weighted mean.

> **NOTE:**
>
> *Proof*. **The form of** $\mathbf{J}$: the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ depends on the two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) only through its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of that linear predictor with respect to $\beta_0^*$ and $\beta_1$ are 1 and $x_i - c$, and its [second derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) are 0. So, by the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule), [Equation 3.2](#eq-centering-information) holds for every [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function).
>
> Let $A \stackrel{\text{def}}{=}\sum_{i=1}^{n} w_i$ be the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the weights. By [Equation 3.3](#eq-centering-weighted-moments), $\sum_{i=1}^{n} w_i x_i = A {\bar{x}}_w$, and $\sum_{i=1}^{n} w_i {\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{}}^{2} = A v$.
>
> **The [off-diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-off-diagonal-entry) of** $\mathbf{J}$:
>
> $$\begin{aligned}
> \sum_{i=1}^{n} w_i \mathopen{}\left(x_i - c\right)\mathclose{}
> &= \sum_{i=1}^{n} w_i x_i - c \sum_{i=1}^{n} w_i
> && \text{(split the sum)}
> \\
> &= A {\bar{x}}_w - c A
> && \text{(substitute the two sums)}
> \\
> &= A \mathopen{}\left({\bar{x}}_w - c\right)\mathclose{}
> && \text{(factor out } A \text{)}
> \end{aligned}
> \tag{3.5}$$
>
> With $c = {\bar{x}}_w$, this calculation gives:
>
> $$\sum_{i=1}^{n} w_i \mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{} = 0
> \tag{3.6}$$
>
> **The lower-right entry of** $\mathbf{J}$: let $d \stackrel{\text{def}}{=}{\bar{x}}_w - c$. Then $x_i - c$ equals $\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{} + d$, and:
>
> $$\begin{aligned}
> \sum_{i=1}^{n} w_i {\mathopen{}\left(x_i - c\right)\mathclose{}}^{2}
> &= \sum_{i=1}^{n} w_i {\mathopen{}\left(\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{} + d\right)\mathclose{}}^{2}
> \\
> &\quad \text{(substitute)}
> \\
> &= \sum_{i=1}^{n} w_i \mathopen{}\left[{\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{}}^{2} + 2 d \mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{} + d^2\right]\mathclose{}
> \\
> &\quad \text{(expand the square)}
> \\
> &= \sum_{i=1}^{n} w_i {\mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{}}^{2}
> \\
> &\quad + 2 d \sum_{i=1}^{n} w_i \mathopen{}\left(x_i - {\bar{x}}_w\right)\mathclose{}
> \\
> &\quad + d^2 \sum_{i=1}^{n} w_i
> \\
> &\quad \text{(split the sum)}
> \\
> &= A v + 2 d \cdot 0 + d^2 A
> \\
> &\quad \text{(substitute the three sums)}
> \\
> &= A \mathopen{}\left(v + d^2\right)\mathclose{}
> \\
> &\quad \text{(factor out } A \text{)}
> \end{aligned}
> \tag{3.7}$$
>
> **The [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse):** the three entries are $A$, $A d$, and $A \mathopen{}\left(v + d^2\right)\mathclose{}$, so the [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant) is
>
> $$\begin{aligned}
> &A \cdot A \mathopen{}\left(v + d^2\right)\mathclose{} - A d \cdot A d
> \\
> &\quad = A^2 v + A^2 d^2 - A^2 d^2
> && \text{(distribute)}
> \\
> &\quad = A^2 v
> && \text{(subtract the equal terms)}
> \end{aligned}
> \tag{3.8}$$
>
> It is positive, because the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) takes at least two values and every weight is positive. The inverse is:
>
> $$\underbrace{{\mathopen{}\left(\mathbf{J}\right)\mathclose{}}^{-1}}_{2 \times 2}
> = \frac{1}{A^2 v}
> \begin{pmatrix}A \mathopen{}\left(v + d^2\right)\mathclose{} & -A d \\ -A d & A\end{pmatrix}
> \tag{3.9}$$
>
> **The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation):**
>
> $$\begin{aligned}
> r
> &= \frac{-A d / \mathopen{}\left(A^2 v\right)\mathclose{}}{\sqrt{\mathopen{}\left[A \mathopen{}\left(v + d^2\right)\mathclose{} / \mathopen{}\left(A^2 v\right)\mathclose{}\right]\mathclose{} \cdot \mathopen{}\left[A / \mathopen{}\left(A^2 v\right)\mathclose{}\right]\mathclose{}}}
> \\
> &\quad \text{(covariance over the square root of the product of variances)}
> \\
> &= \frac{-A d / \mathopen{}\left(A^2 v\right)\mathclose{}}{\sqrt{A^2 \mathopen{}\left(v + d^2\right)\mathclose{} / {\mathopen{}\left(A^2 v\right)\mathclose{}}^{2}}}
> \\
> &\quad \text{(multiply the fractions)}
> \\
> &= \frac{-A d / \mathopen{}\left(A^2 v\right)\mathclose{}}{\sqrt{A^2 \mathopen{}\left(v + d^2\right)\mathclose{}} / \mathopen{}\left(A^2 v\right)\mathclose{}}
> \\
> &\quad \text{(take } A^2 v \text{ out of the square root)}
> \\
> &= \frac{-A d}{\sqrt{A^2 \mathopen{}\left(v + d^2\right)\mathclose{}}}
> \\
> &\quad \text{(multiply the top and bottom by } A^2 v \text{)}
> \\
> &= \frac{-A d}{A \sqrt{v + d^2}}
> \\
> &\quad \text{(} A > 0 \text{)}
> \\
> &= \frac{-d}{\sqrt{v + d^2}}
> \\
> &\quad \text{(divide the top and bottom by } A \text{)}
> \\
> &= \frac{c - {\bar{x}}_w}{\sqrt{{\mathopen{}\left(c - {\bar{x}}_w\right)\mathclose{}}^{2} + v}}
> \\
> &\quad \text{(substitute } -d = c - {\bar{x}}_w \text{)}
> \end{aligned}
> \tag{3.10}$$

> **NOTE:**
>
> **Example 3.2 (Three centers for the beetle dose give three correlations)**
>
> [Table 3.1](#tbl-centering-correlation) compares three centers for the dose in the model of [Example 3.1](#exm-centered-dose). The model is a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for groups of beetles. The weight of group $i$ in [Theorem 3.1](#thm-centering-correlation) is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of its number of deaths, where $n_i$ is the number of beetles in the group and $\hat{\pi}_i$ is its estimated [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death:
>
> $$w_i = n_i \hat{\pi}_i \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}
> \tag{3.11}$$
>
> The table also gives the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) in the draws of the model with the centered dose. A draw has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_0^*$ and a [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_1$ for the dose centered at its mean ${\bar{x}}$. Its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) at dose $x$ can also be centered at $c$:
>
> $$\begin{aligned}
> \beta_0^* + \beta_1 \mathopen{}\left(x- {\bar{x}}\right)\mathclose{}
> &= \beta_0^* + \beta_1 \mathopen{}\left(\mathopen{}\left(c - {\bar{x}}\right)\mathclose{} + \mathopen{}\left(x- c\right)\mathclose{}\right)\mathclose{}
> \\ &\quad \text{(add } c - c = 0 \text{ inside the parentheses)}
> \\
> &= {{\color{teal}{\beta_0^* + \beta_1 \mathopen{}\left(c - {\bar{x}}\right)\mathclose{}}}} + \beta_1 \mathopen{}\left(x- c\right)\mathclose{}
> \\ &\quad \text{(distribute } \beta_1 \text{)}
> \end{aligned}
> \tag{3.12}$$
>
> So the draw has the same slope at the center $c$, and its intercept term there is ${{\color{teal}{\beta_0^* + \beta_1 \mathopen{}\left(c - {\bar{x}}\right)\mathclose{}}}}$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `beetle` and `mean_dose`, made in _code-beetle-chains.qmd, and
> > # `kept_draws`, made in _exm-psrf.qmd.
> > # nolint start: object_usage_linter.
> > dose_fit <- beetle |>
> >   dplyr::mutate(death_proportion = died / exposed) |>
> >   glm(
> >     formula = death_proportion ~ dose,
> >     family = "binomial",
> >     weights = exposed
> >   )
> > stopifnot("the fit converged" = dose_fit$converged)
> > dose_weights <- weights(dose_fit, type = "working")
> > weighted_mean <- weighted.mean(beetle$dose, dose_weights)
> > squared_deviations <- (beetle$dose - weighted_mean)^2
> > weighted_variance <- weighted.mean(squared_deviations, dose_weights)
> > centered_draws <- kept_draws |>
> >   dplyr::filter(version == "Logit, centered dose")
> > posterior_correlation <- function(center) {
> >   moved <- centered_draws$intercept +
> >     centered_draws$slope * (center - mean_dose)
> >   cor(moved, centered_draws$slope)
> > }
> > # nolint end
> > centering_table <- tibble::tribble(
> >   ~center, ~value,
> >   "0 (raw dose)", 0,
> >   "Mean dose", mean_dose,
> >   "Weighted mean dose", weighted_mean
> > ) |>
> >   dplyr::mutate(
> >     gap = value - weighted_mean,
> >     theorem = gap / sqrt(gap^2 + weighted_variance),
> >     posterior = purrr::map_dbl(value, posterior_correlation)
> >   )
> > centering_table |>
> >   dplyr::select(
> >     Center = center,
> >     Value = value,
> >     Theorem = theorem,
> >     Posterior = posterior
> >   ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Center             |  Value | Theorem | Posterior |
> > |:-------------------|-------:|--------:|----------:|
> > | 0 (raw dose)       | 0.0000 | -0.9997 |   -0.9997 |
> > | Mean dose          | 1.7934 |  0.3166 |    0.3170 |
> > | Weighted mean dose | 1.7784 |  0.0000 |   -0.0019 |
> >
> > Table 3.1: The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), from [Theorem 3.1](#thm-centering-correlation) and from the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) draws.
>
> With the raw dose, the correlation is almost $-1$, because the doses are far from 0 compared with their spread. Centering at the mean dose leaves a correlation of about 0.32, and centering at the [weighted mean](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) leaves none, by [Theorem 3.1](#thm-centering-correlation).

How much [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) remains after centering at the ordinary [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) depends on the model:

- **[Linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression):** the correlation is 0. Every weight is 1 divided by the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance), by [the formula for the Fisher information](../chapters/linear-models-inference.llms.md#thm-lm-fisher-info). Equal weights make the [weighted mean](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) in [Theorem 3.1](#thm-centering-correlation) the ordinary mean.
- **[Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression):** some correlation can remain, as in [Example 3.2](#exm-centering-correlation), because the weights can be unequal.

In large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) is close to a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) whose [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) is the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of an [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) [\[4, pp. 83–84\]](#ref-gelman2013bda). The correlation in the draws is then close to the one in [Theorem 3.1](#thm-centering-correlation).

# 4 Comparing MCMC estimates to maximum likelihood

With a weak [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) and enough [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the mean of the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) is close to the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), and its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is close to the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE). So a comparison of the two checks an [MCMC](../chapters/mcmc.llms.md#def-mcmc) analysis. A large gap has three common causes:

- a prior that does carry information,
- a chain that has not [converged](../chapters/mcmc.llms.md#def-mcmc),
- a mistake in the code.

> **NOTE:**
>
> **Example 4.1 (Posterior and maximum likelihood estimates for the beetle data)**
>
> [Figure 4.1](#fig-mcmc-vs-mle) compares the draws of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) in [Example 3.1](#exm-centered-dose) with the fit of [`glm()`](https://rdrr.io/r/stats/glm.html) to the same model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `beetle` and `mean_dose`, made in _code-beetle-chains.qmd, and
> > # `kept_draws`, made in _exm-psrf.qmd.
> > # nolint start: object_usage_linter.
> > centred_beetle <- beetle |>
> >   dplyr::mutate(
> >     death_proportion = died / exposed,
> >     centred_dose = dose - mean_dose
> >   )
> > beetle_fit <- stats::glm(
> >   formula = death_proportion ~ centred_dose,
> >   family = "binomial",
> >   weights = exposed,
> >   data = centred_beetle
> > )
> > stopifnot(beetle_fit$converged)
> > fit_summary <- summary(beetle_fit)
> > slope_estimate <- fit_summary$coefficients["centred_dose", "Estimate"]
> > slope_se <- fit_summary$coefficients["centred_dose", "Std. Error"]
> > centred_kept <- kept_draws |>
> >   dplyr::filter(version == "Logit, centered dose")
> > # nolint end
> > density_label <- "Density"
> > curve_settings <- list(
> >   mean = slope_estimate,
> >   sd = slope_se
> > )
> > centred_kept |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = slope) +
> >   ggplot2::geom_histogram(
> >     ggplot2::aes(y = ggplot2::after_stat(density)),
> >     bins = 40,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::stat_function(
> >     fun = stats::dnorm,
> >     args = curve_settings,
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::labs(
> >     x = slope_label,
> >     y = density_label
> >   )
> > ```
> >
> > [![A histogram of slopes with one peak near 34, from about 24 to 47. A Gaussian curve with mean 34.3 and standard deviation 2.9 follows the tops of the bars closely, slightly to the left of them.](mcmc-diagnostics_files/figure-revealjs/mcmc-vs-mle-1.png)](mcmc-diagnostics_files/figure-revealjs/mcmc-vs-mle-1.png "Figure 4.1: A histogram of the draws of the slope. It has 40 bars, rather than the default 30, so that each bar is narrow compared with the peak. The curve is the Gaussian density centered at the maximum likelihood estimate, with the standard error as its standard deviation.")
> >
> > Figure 4.1: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of the draws of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope). It has 40 bars, rather than the default 30, so that each bar is narrow compared with the peak. The curve is the [Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#def-normal) centered at the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), with the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) as its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd).
>
> - **Center:** the mean of the draws is 34.5, and the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) is 34.3.
> - **Spread:** the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the draws is 2.96, and the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is 2.91.

# 5 Deviance information criterion

[Akaike’s information criterion](https://morrison-lab.github.io/sds/model-validation.html#def-aic) compares models that were [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). The [deviance information criterion](#def-dic) does the same job for models whose [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) we have drawn from [\[1, in Chapter 13, p. 306\]](#ref-dobson4e). It is built from three quantities, each computed from the draws. This section defines them first, and then the criterion.

> **NOTE:**
>
> **Definition 5.1 (Bayesian deviance)**
>
> The **Bayesian deviance** of a value $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}$ of the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) is $-2$ times its [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) for the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ [\[5\]](#ref-spiegelhalter2002bayesian):
>
> $${\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}} \stackrel{\text{def}}{=}-2 {\operatorname{log}\mathopen{}\left\{\mathbb{p}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}})\right\}\mathclose{}}.
> \tag{5.1}$$

> **NOTE:**
>
> **Example 5.1 (Bayesian deviance of the beetle model)** [Figure 5.1](#fig-bayes-deviance) shows the [Bayesian deviance](#def-bayes-deviance) of the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Example 3.1](#exm-centered-dose) against its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope). The [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is held at its [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `centred_beetle` and `beetle_fit`, made in _exm-mcmc-vs-mle.qmd.
> > deviance_label <- "Bayesian deviance"
> > # nolint start: object_usage_linter.
> > fitted_intercept <- stats::coef(beetle_fit)[["(Intercept)"]]
> > slope_grid <- seq(24, 46, by = 0.1)
> > deviance_curve <- tidyr::expand_grid(
> >   slope = slope_grid,
> >   centred_beetle
> > ) |>
> >   dplyr::mutate(
> >     probability = stats::plogis(fitted_intercept + slope * centred_dose),
> >     log_mass = stats::dbinom(
> >       x = died,
> >       size = exposed,
> >       prob = probability,
> >       log = TRUE
> >     )
> >   ) |>
> >   dplyr::summarize(
> >     deviance = -2 * sum(log_mass),
> >     .by = slope
> >   )
> > deviance_plot <- deviance_curve |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = slope,
> >     y = deviance
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = slope_label,
> >     y = deviance_label
> >   )
> > # nolint end
> > deviance_plot
> > ```
> >
> > [![A bowl-shaped curve of the Bayesian deviance against the slope, from slope 24 to 46. Its lowest point is at slope 34.3 and deviance 37.4. It rises to more than 50 at both ends.](mcmc-diagnostics_files/figure-revealjs/bayes-deviance-1.png)](mcmc-diagnostics_files/figure-revealjs/bayes-deviance-1.png "Figure 5.1: The Bayesian deviance of the logistic model as the slope changes.")
> >
> > Figure 5.1: The [Bayesian deviance](#def-bayes-deviance) of the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) as the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) changes.
>
> The [deviance](#def-bayes-deviance) is smallest at the slope that [`glm()`](https://rdrr.io/r/stats/glm.html) gives, because the smallest deviance goes with the largest [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik).

> **NOTE:**
>
> *Remark 5.1* (The Bayesian deviance and the deviance of a generalized linear model differ by a constant).
>
> The [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) also subtracts the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model). That part does not depend on the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), so it cancels when we compare models of the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Definition 5.2 (Posterior mean deviance)**
>
> The **posterior mean deviance** $\overline{\operatorname{dev}_{\mathrm{DIC}}}$ is the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [Bayesian deviance](#def-bayes-deviance) ${\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}}$:
>
> $$\overline{\operatorname{dev}_{\mathrm{DIC}}}\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[{\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right]\mathclose{}}}.
> \tag{5.2}$$

> **NOTE:**
>
> **Example 5.2 (Posterior mean deviance of the beetle model)** The [mean](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-mean) [deviance](#def-bayes-deviance) of the kept draws is the [Monte Carlo estimate](../chapters/mcmc.llms.md#def-monte-carlo-estimate) of the [posterior mean deviance](#def-mean-bayes-deviance). [Figure 5.2](#fig-mean-bayes-deviance) shows it for the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Example 3.1](#exm-centered-dose).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `centred_kept`, made in _exm-mcmc-vs-mle.qmd, `centred_beetle` and
> > # `deviance_label`.
> > count_label <- "Number of draws"
> > # nolint start: object_usage_linter.
> > deviance_summary <- kept_draws |>
> >   dplyr::filter(version != "Logit, raw dose") |>
> >   dplyr::summarize(
> >     mean_deviance = mean(deviance),
> >     mean_intercept = mean(intercept),
> >     mean_slope = mean(slope),
> >     .by = version
> >   ) |>
> >   dplyr::left_join(
> >     y = model_runs,
> >     by = "version",
> >     relationship = "one-to-one"
> >   )
> > deviance_at_mean <- tidyr::expand_grid(
> >   deviance_summary,
> >   centred_beetle
> > ) |>
> >   dplyr::mutate(
> >     linear_predictor = mean_intercept + mean_slope * centred_dose,
> >     probability = dplyr::if_else(
> >       condition = link == "logit",
> >       true = stats::plogis(linear_predictor),
> >       false = 1 - exp(-exp(linear_predictor))
> >     ),
> >     log_mass = stats::dbinom(
> >       x = died,
> >       size = exposed,
> >       prob = probability,
> >       log = TRUE
> >     )
> >   ) |>
> >   dplyr::summarize(
> >     deviance_at_mean = -2 * sum(log_mass),
> >     .by = c(version, mean_deviance)
> >   )
> > logit_summary <- deviance_at_mean |>
> >   dplyr::filter(version == "Logit, centered dose")
> > deviance_histogram <- centred_kept |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = deviance) +
> >   ggplot2::geom_histogram(
> >     boundary = 37,
> >     binwidth = 0.25,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::geom_vline(xintercept = logit_summary$deviance_at_mean) +
> >   ggplot2::geom_vline(
> >     xintercept = logit_summary$mean_deviance,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::labs(
> >     x = deviance_label,
> >     y = count_label
> >   )
> > # nolint end
> > deviance_histogram
> > ```
> >
> > [![A histogram of deviances that starts abruptly at 37.4, is highest near its left end, and falls off to the right, with few draws beyond 45. A solid line at 37.4 marks the deviance at the mean of the draws. A dashed line at 39.5 marks the mean of the deviances.](mcmc-diagnostics_files/figure-revealjs/mean-bayes-deviance-1.png)](mcmc-diagnostics_files/figure-revealjs/mean-bayes-deviance-1.png "Figure 5.2: A histogram of the deviances of the draws. Its bars are 0.25 wide, so that the steep left end shows. The solid line marks the deviance at the mean of the draws, and the dashed line marks the mean deviance.")
> >
> > Figure 5.2: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of the [deviances](#def-bayes-deviance) of the draws. Its bars are 0.25 wide, so that the steep left end shows. The solid line marks the deviance at the mean of the draws, and the dashed line marks the mean deviance.
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 39.5.

> **NOTE:**
>
> **Definition 5.3 (Effective number of parameters)**
>
> Let ${\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}} \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right]\mathclose{}}}$ be the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) mean of the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). The **effective number of parameters** is the [posterior mean deviance](#def-mean-bayes-deviance) minus the [Bayesian deviance](#def-bayes-deviance) of the posterior mean [\[5\]](#ref-spiegelhalter2002bayesian):
>
> $$p_{\mathrm{DIC}}\stackrel{\text{def}}{=}\overline{\operatorname{dev}_{\mathrm{DIC}}}- {\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left({\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}}\right)\mathclose{}}.
> \tag{5.3}$$

> **NOTE:**
>
> **Example 5.3 (The beetle model has about two effective parameters)**
>
> The two lines of [Figure 5.2](#fig-mean-bayes-deviance) are at 37.439 and 39.466. The [effective number of parameters](#def-effective-parameters) is the gap between them, 2.027. The model has two [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter): an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and a [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).

> **NOTE:**
>
> **Definition 5.4 (Deviance information criterion)**
>
> The **deviance information criterion** of a model is the [Bayesian deviance](#def-bayes-deviance) of the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) mean ${\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}}$ plus twice the [effective number of parameters](#def-effective-parameters) $p_{\mathrm{DIC}}$ [\[5\]](#ref-spiegelhalter2002bayesian), [\[6\]](#ref-wikipedia_deviance_information_criterion):
>
> $$\operatorname{DIC}\stackrel{\text{def}}{=}{\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left({\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}}\right)\mathclose{}} + 2 p_{\mathrm{DIC}}.
> \tag{5.4}$$

> **NOTE:**
>
> **Example 5.4 (The deviance information criterion of two link functions for the beetle data)** The third version in the code of [Example 1.1](#exm-beetle-chains) replaces the [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn) with the [complementary log-log link](../chapters/Intro-to-GLMs.llms.md#def-cloglog-link). [Table 5.1](#tbl-dic-beetles) compares the two models, and [Figure 5.3](#fig-dic-beetles) shows their curves.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `deviance_at_mean`, made in _exm-mean-bayes-deviance.qmd.
> > # nolint start: object_usage_linter.
> > dic_table <- deviance_at_mean |>
> >   dplyr::mutate(
> >     effective_parameters = mean_deviance - deviance_at_mean,
> >     dic = deviance_at_mean + 2 * effective_parameters
> >   )
> > # nolint end
> > dic_table |>
> >   dplyr::select(
> >     Model = version,
> >     `Deviance at the posterior mean` = deviance_at_mean,
> >     `Effective parameters` = effective_parameters,
> >     DIC = dic
> >   ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Model | Deviance at the posterior mean | Effective parameters | DIC |
> > |:---|---:|---:|---:|
> > | Logit, centered dose | 37.439 | 2.027 | 41.493 |
> > | Complementary log-log, centered dose | 29.661 | 2.014 | 33.688 |
> >
> > Table 5.1: The parts of the [deviance information criterion](#def-dic) for two models of the beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dose_label <- "Log dose"
> > death_label <- "Proportion that died"
> > link_label <- "Link"
> > # nolint start: object_usage_linter.
> > dose_grid <- seq(1.68, 1.9, by = 0.001)
> > link_curves <- deviance_summary |>
> >   tidyr::expand_grid(dose = dose_grid) |>
> >   dplyr::mutate(
> >     linear_predictor = mean_intercept + mean_slope * (dose - mean_dose),
> >     probability = dplyr::if_else(
> >       condition = link == "logit",
> >       true = stats::plogis(linear_predictor),
> >       false = 1 - exp(-exp(linear_predictor))
> >     ),
> >     link_name = dplyr::if_else(
> >       condition = link == "logit",
> >       true = "Logit",
> >       false = "Complementary log-log"
> >     )
> >   )
> > observed_shares <- beetle |>
> >   dplyr::mutate(share = died / exposed)
> > # nolint end
> > link_curves |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = dose,
> >     y = probability,
> >     colour = link_name,
> >     linetype = link_name
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(
> >     data = observed_shares,
> >     mapping = ggplot2::aes(
> >       x = dose,
> >       y = share
> >     ),
> >     inherit.aes = FALSE
> >   ) +
> >   ggplot2::labs(
> >     x = dose_label,
> >     y = death_label,
> >     colour = link_label,
> >     linetype = link_label
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two S-shaped curves of the death probability against dose, with eight points for the observed proportions. The logit curve is above the complementary log-log curve in the middle of the doses and below it at the highest doses, where the points follow the complementary log-log curve more closely.](mcmc-diagnostics_files/figure-revealjs/dic-beetles-curves-1.png)](mcmc-diagnostics_files/figure-revealjs/dic-beetles-curves-1.png "Figure 5.3: The fitted curves of the two models at their posterior means. The points are the proportions of beetles that died.")
> >
> > Figure 5.3: The [fitted curves](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of the two models at their [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation). The [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) are the [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of beetles that died.
>
> Both models have about two effective [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). The complementary log-log model has the smaller [deviance information criterion](#def-dic), by about 8.

> **NOTE:**
>
> **Proposition 5.1 (The deviance information criterion is the posterior mean deviance plus the effective number of parameters)** The [deviance information criterion](#def-dic) equals the [posterior mean deviance](#def-mean-bayes-deviance) $\overline{\operatorname{dev}_{\mathrm{DIC}}}$ plus the [effective number of parameters](#def-effective-parameters) $p_{\mathrm{DIC}}$:
>
> $$\operatorname{DIC}= \overline{\operatorname{dev}_{\mathrm{DIC}}}+ p_{\mathrm{DIC}}.
> \tag{5.5}$$

> **NOTE:**
>
> *Proof*. Rearranging the [effective number of parameters](#def-effective-parameters) gives the [deviance](#def-bayes-deviance) of the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) mean, ${\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left({\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}}\right)\mathclose{}} = \overline{\operatorname{dev}_{\mathrm{DIC}}}- p_{\mathrm{DIC}}$. Put it into the [deviance information criterion](#def-dic):
>
> $$\begin{aligned}
> \operatorname{DIC}
> &= {\operatorname{dev}_{\mathrm{DIC}}\mathopen{}\left({\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}}\right)\mathclose{}} + 2 p_{\mathrm{DIC}}
> && \text{(definition)}\\
> &= \mathopen{}\left(\overline{\operatorname{dev}_{\mathrm{DIC}}}- p_{\mathrm{DIC}}\right)\mathclose{} + 2 p_{\mathrm{DIC}}
> && \text{(substitute)}\\
> &= \overline{\operatorname{dev}_{\mathrm{DIC}}}+ p_{\mathrm{DIC}}
> && \text{(collect terms)}.
> \end{aligned}
> \tag{5.6}$$

> **NOTE:**
>
> **Example 5.5 (The second form gives the same number for the beetle data)**
>
> For the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) model of [Example 5.4](#exm-dic-beetles), [Proposition 5.1](#prp-dic-mean-deviance) adds the [posterior mean deviance](#def-mean-bayes-deviance), 39.466, and the [effective number of parameters](#def-effective-parameters), 2.027. The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is 41.493. The [deviance information criterion](#def-dic) from its definition is 41.493 too.

The [deviance](#def-bayes-deviance) at the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) mean describes the fit, and the [effective number of parameters](#def-effective-parameters) is a penalty for complexity. The model with the smaller criterion is preferred [\[1, in Chapter 13, p. 306\]](#ref-dobson4e). Only a comparison between models of the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has a meaning.

> **NOTE:**
>
> *Remark 5.2* (Cautions about the deviance information criterion).
>
> The [deviance information criterion](#def-dic) is a guide, not a rule [\[1, in Chapter 13, pp. 307–308\]](#ref-dobson4e):
>
> - **Several [minima](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum):** if the [Bayesian deviance](#def-bayes-deviance) has more than one minimum, the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) mean can be far from all of them, so its [deviance](#def-bayes-deviance) does not describe the best fit.
> - **[Informative priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-informative-prior):** a [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) that restricts the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) changes the criterion.
> - **Small gaps:** a gap of less than about 5 is small, and one above 10 is large.

# 6 Further reading

- The [Markov-chain Monte Carlo Interactive Gallery](https://chi-feng.github.io/mcmc-demo/) by Chi Feng animates samplers that draw from [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of two [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). One of them is a random-walk [Metropolis–Hastings](../chapters/mcmc.llms.md#def-mh) sampler.
- [MATH 457, Bayesian Statistics](https://catalog.wwu.edu/preview_course_nopop.php?catoid=23&coid=165979), at Western Washington University, covers Monte Carlo methods for [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm), including [Gibbs sampling](../chapters/mcmc.llms.md#def-gibbs-sampler).
- [MATH 458, Stochastic Processes](https://catalog.wwu.edu/preview_course_nopop.php?catoid=23&coid=165980), at the same university, covers random walks, [Markov chains](../chapters/mcmc.llms.md#def-markov-chain), Poisson processes, and Brownian motion.

Back to top

## References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

A. Vehtari, A. Gelman, D. Simpson, B. Carpenter, and P.-C. Bürkner, “Rank-normalization, folding, and localization: An improved $\widehat{R}$ for assessing convergence of MCMC,” *Bayesian Analysis*, vol. 16, no. 2, pp. 667–718, 2021, doi: [10.1214/20-BA1221](https://doi.org/10.1214/20-BA1221).

\[3\]

S. P. Brooks and A. Gelman, “General methods for monitoring convergence of iterative simulations,” *Journal of Computational and Graphical Statistics*, vol. 7, no. 4, pp. 434–455, 1998, doi: [10.1080/10618600.1998.10474787](https://doi.org/10.1080/10618600.1998.10474787).

\[4\]

A. Gelman, J. B. Carlin, H. S. Stern, D. B. Dunson, A. Vehtari, and D. B. Rubin, *Bayesian data analysis*, 3rd ed. in Chapman & hall/CRC texts in statistical science. Boca Raton, FL: CRC Press, 2013. doi: [10.1201/b16018](https://doi.org/10.1201/b16018).

\[5\]

D. J. Spiegelhalter, N. G. Best, B. P. Carlin, and A. van der Linde, “Bayesian measures of model complexity and fit,” *Journal of the Royal Statistical Society: Series B (Statistical Methodology)*, vol. 64, no. 4, pp. 583–639, 2002, doi: [10.1111/1467-9868.00353](https://doi.org/10.1111/1467-9868.00353).

\[6\]

Wikipedia contributors, “Deviance information criterion — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Deviance_information_criterion>
