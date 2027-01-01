# Markov Chain Monte Carlo

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-31: 22:54:23 (UTC)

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

Most [posterior distributions](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) in [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) have no closed form. We study them through draws that a computer [simulates](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) [\[1, Ch. 13\]](#ref-dobson4e). For a video introduction, see Richard McElreath’s lecture [*MCMC and Item Response Models*](https://www.youtube.com/watch?v=N_LRQUrdHag) (Statistical Rethinking 2026, Lecture A08).

# 1 Foundations of MCMC

When the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) has a known closed form, as in [the Beta-Bernoulli example](https://morrison-lab.github.io/sds/bayesian-inference.html#exm-beta-bernoulli), we can compute its summaries exactly or draw from it directly. In most real-world models, however, we cannot compute the [marginal likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood) ${\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}$ that normalizes the posterior. We then cannot compute the posterior’s summaries either. The methods on this page get around this problem. Instead of [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from the posterior, they generate a [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of draws that depend on one another [\[1, in Chapter 13, p. 287\]](#ref-dobson4e).

> **NOTE:**
>
> **Definition 1.1 (Markov chain Monte Carlo)**
>
> A **Markov chain Monte Carlo (MCMC)** method for a target [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) $\pi$ is a method that generates a [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of draws ${{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(1)}}, {{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(2)}}, \ldots$ with two properties:
>
> - The distribution of each draw depends on the draw before it.
> - For every [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that draw $t$ is in $A$ [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to the probability of $A$ under $\pi$ as $t$ grows:
>
> $${\Pr\mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t)}} \in A\right)\mathclose{}} \to \pi\mathopen{}\left(A\right)\mathclose{}.
> \tag{1.1}$$
>
> Source: Wikipedia contributors [\[2\]](#ref-wikipedia_markov_chain_monte_carlo).

> **NOTE:**
>
> **Example 1.1 (A sequence that converges to the standard Gaussian)**
>
> Start at ${{\theta}^{(1)}} = 4$. For each $t \ge 1$, let
>
> $${{\theta}^{(t+1)}} = 0.5 \, {{\theta}^{(t)}} + {{\varepsilon}^{(t+1)}},
> \tag{1.2}$$
>
> where the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) terms ${{\varepsilon}^{(2)}}, {{\varepsilon}^{(3)}}, \ldots$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from ${\operatorname{N}\mathopen{}\left(0, 0.75\right)\mathclose{}}$. Each draw depends on the draw before it. Its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is half of the previous mean. Its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is a quarter of the previous variance, plus $0.75$. These two rules give
>
> $${{\theta}^{(t)}} \sim {\operatorname{N}\mathopen{}\left(4 \cdot 0.5^{t-1}, 1 - 0.25^{t-1}\right)\mathclose{}}.
> \tag{1.3}$$
>
> As $t$ grows, the mean [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to 0 and the variance converges to 1. [Figure 1.1](#fig-mcmc-convergence) shows the [densities](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) moving to the [standard Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). The [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) is therefore an [MCMC](#def-mcmc) method for the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > shown_draws <- c(2, 3, 5, 9)
> > value_grid <- seq(-4, 6, by = 0.02)
> > value_label <- "Value of the parameter"
> > draw_label <- "Draw number"
> > density_label <- "Density"
> > draw_densities <- tidyr::expand_grid(
> >   draw = shown_draws,
> >   value = value_grid
> > ) |>
> >   dplyr::mutate(
> >     center = 4 * 0.5^(draw - 1),
> >     spread = sqrt(1 - 0.25^(draw - 1)),
> >     density = stats::dnorm(
> >       x = value,
> >       mean = center,
> >       sd = spread
> >     ),
> >     draw = factor(draw)
> >   )
> > draw_densities |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = value,
> >     y = density
> >   ) +
> >   ggplot2::geom_line(ggplot2::aes(colour = draw)) +
> >   ggplot2::stat_function(
> >     fun = stats::dnorm,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::labs(
> >     x = value_label,
> >     y = density_label,
> >     colour = draw_label
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Four bell-shaped density curves and a dashed standard Gaussian curve. The curve for draw 2 is centered at 2, the one for draw 3 at 1, and the one for draw 5 at 0.25. The curve for draw 9 lies on the dashed curve.](mcmc_files/figure-revealjs/mcmc-convergence-1.png)](mcmc_files/figure-revealjs/mcmc-convergence-1.png "Figure 1.1: The densities of draws 2, 3, 5, and 9 of the sequence that starts at 4. The dashed curve is the standard Gaussian density.")
> >
> > Figure 1.1: The [densities](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of draws 2, 3, 5, and 9 of the [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) that starts at 4. The dashed curve is the [standard Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal).

# 2 The normalizing constant

Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}$ be a [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) with [parameter space](https://morrison-lab.github.io/sds/bayesian-inference.html#def-parameter-space) $\Theta$. The [normalizing constant](https://morrison-lab.github.io/pds/random-variables.html#def-normalizing-constant) of its [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) is the [marginal likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood):

$${\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}} = \int_{\Theta} {{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}}} \, {\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}} \, d\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}.
\tag{2.1}$$

This [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) runs over the whole parameter space and typically has no closed form. Computing it numerically becomes infeasible as $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}$ gets longer [\[1, in Chapter 13, p. 287\]](#ref-dobson4e).

[MCMC](#def-mcmc) methods avoid the integral. They use the posterior only through [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) at two parameter values $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}^*$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}$. The normalizing constant divides both densities, so the ratio does not contain it:

$$\frac{{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}^* \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}}{{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}}
=
\frac{{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}^*\right)\mathclose{}}} \, {\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}^*\right)\mathclose{}}}{{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}}} \, {\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}}}.
\tag{2.2}$$

# 3 Monte Carlo integration

> **NOTE:**
>
> **Definition 3.1 (Monte Carlo estimate)**
>
> Let ${{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(1)}}, \ldots, {{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(M)}}$ be $M$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from a [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) ${{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}$, and let $g$ be a function of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}$. The **Monte Carlo estimate** of the posterior [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of ${g\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}}$ is the average of $g$ over the draws:
>
> $$\widehat{{{\mathbb{E}\mathopen{}\left[{g\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}\right)\mathclose{}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right]\mathclose{}}}} \stackrel{\text{def}}{=}\frac{1}{M}\sum_{m=1}^{M} {g\mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(m)}}\right)\mathclose{}}.
> \tag{3.1}$$
>
> Source: Wikipedia contributors [\[3\]](#ref-wikipedia_monte_carlo_method).

> **NOTE:**
>
> **Example 3.1 (Monte Carlo posterior summaries for a Bernoulli model)**
>
> The [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) in [the Beta-Bernoulli example](https://morrison-lab.github.io/sds/bayesian-inference.html#exm-beta-bernoulli) is ${\operatorname{Beta}\mathopen{}\left(56, 37\right)\mathclose{}}$. We take $M = 5{,}000$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from it. [Figure 3.1](#fig-mc-bernoulli) compares the draws with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of that [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). Its [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) has 40 bars, rather than the default 30, so that each bar is narrow compared with the peak.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(42)
> > beta_draws <- stats::rbeta(
> >   n = 5000,
> >   shape1 = 56,
> >   shape2 = 37
> > )
> > curve_settings <- list(
> >   shape1 = 56,
> >   shape2 = 37
> > )
> > probability_label <- "Probability of success"
> > density_label <- "Density"
> > tibble::tibble(draw = beta_draws) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = draw) +
> >   ggplot2::geom_histogram(
> >     ggplot2::aes(y = ggplot2::after_stat(density)),
> >     bins = 40,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::stat_function(
> >     fun = stats::dbeta,
> >     args = curve_settings,
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::labs(
> >     x = probability_label,
> >     y = density_label
> >   )
> > ```
> >
> > [![A histogram of the 5,000 draws, with one peak near 0.6 and almost all of its bars between 0.45 and 0.75. The exact Beta density curve follows the tops of the bars.](mcmc_files/figure-revealjs/mc-bernoulli-draws-1.png)](mcmc_files/figure-revealjs/mc-bernoulli-draws-1.png "Figure 3.1: A histogram of 5,000 independent draws from the posterior. The curve is the density of the posterior.")
> >
> > Figure 3.1: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of 5,000 [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior). The curve is the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the posterior.
>
> The [Monte Carlo estimates](#def-monte-carlo-estimate) come from the draws alone:
>
> Show R code
>
> ``` downlit
> tail_levels <- c(0.025, 0.975)
> exact_limits <- stats::qbeta(
>   p = tail_levels,
>   shape1 = 56,
>   shape2 = 37
> )
> draw_limits <- stats::quantile(
>   x = beta_draws,
>   probs = tail_levels
> )
> exact_mean <- 56 / (56 + 37)
> draw_mean <- mean(beta_draws)
> summary_names <- c("mean", "2.5% quantile", "97.5% quantile")
> exact_values <- c(exact_mean, exact_limits)
> draw_values <- c(draw_mean, draw_limits)
> tibble::tibble(
>   summary = summary_names,
>   exact = exact_values,
>   monte_carlo = draw_values
> )
> ```
>
> Each value under `monte_carlo` is within 0.005 of the one under `exact`.

As the number of draws $M$ grows, a [Monte Carlo estimate](#def-monte-carlo-estimate) [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) that it [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), by the [law of large numbers](https://morrison-lab.github.io/pds/limit-theorems.html#thm-wlln) [\[1, in Chapter 13, p. 288\]](#ref-dobson4e). Different [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) $g$ give different summaries of the posterior:

- **Posterior mean:** take ${g\mathopen{}\left(\theta\right)\mathclose{}} = \theta$, so that the average of the draws is the estimate.
- **[Posterior probability](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) of a value at most** $c$: take the [indicator](https://morrison-lab.github.io/mds/indicator-functions.html#def-indicator-function) ${g\mathopen{}\left(\theta\right)\mathclose{}} = \mathbb{1}_{\theta\le c}$, so that the share of the draws that are at most $c$ is the estimate.

A posterior [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) is not an expectation. The same [quantile of the draws](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) estimates it. The ends of a [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) are posterior quantiles, so this rule covers them too.

# 4 Markov chains

> **NOTE:**
>
> **Definition 4.1 (Markov chain)**
>
> A **Markov chain** is a [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) ${{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(1)}}, {{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(2)}}, \ldots$ in which the next value depends on the past only through the current value. For every $t$, the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of ${{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t+1)}}$ given all the earlier values is its conditional distribution given ${{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t)}}$ alone:
>
> $${{\mathbb{p}\mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t+1)}} \mid{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t)}}, {{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t-1)}}, \ldots, {{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(1)}}\right)\mathclose{}}}
> =
> {{\mathbb{p}\mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t+1)}} \mid{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t)}}\right)\mathclose{}}}.
> \tag{4.1}$$
>
> Sources: Wiktionary contributors [\[4\]](#ref-wiktionary_markov_chain) and Wikipedia contributors [\[5\]](#ref-wikipedia_markov_chain).

> **NOTE:**
>
> **Example 4.1 (A two-state weather chain)**
>
> Each day is dry or wet. A dry day is followed by a dry day with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.9. A wet day is followed by a dry day with probability 0.5. The weather on earlier days changes neither probability, so the daily weather is a [Markov chain](#def-markov-chain). Its [transition matrix](https://morrison-lab.github.io/pds/markov-chains.html#def-transition-matrix) lists these two probabilities and the probabilities of a wet day after each. [Figure 4.1](#fig-two-state-chain) shows a [simulation](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) of the chain.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(7)
> > n_days <- 10000
> > dry <- logical(n_days)
> > for (day in seq(2, n_days)) {
> >   was_dry <- dry[day - 1]
> >   dry_chance <- if (was_dry) 0.9 else 0.5
> >   dry[day] <- stats::runif(1) < dry_chance
> > }
> > day_numbers <- seq_len(n_days)
> > day_label <- "Day"
> > weather_label <- "Weather"
> > weather_days <- tibble::tibble(
> >   day = day_numbers,
> >   is_dry = dry
> > ) |>
> >   dplyr::mutate(
> >     weather = dplyr::if_else(
> >       condition = is_dry,
> >       true = "Dry",
> >       false = "Wet"
> >     )
> >   )
> > weather_days |>
> >   dplyr::filter(day <= 60) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = day,
> >     y = weather
> >   ) +
> >   ggplot2::geom_line(
> >     ggplot2::aes(group = 1),
> >     colour = "grey70"
> >   ) +
> >   ggplot2::geom_point() +
> >   ggplot2::labs(
> >     x = day_label,
> >     y = weather_label
> >   )
> > ```
> >
> > [![Sixty points in two rows, one row for dry days and one for wet days, joined in order of the day. Most points are in the dry row, in long runs, and the wet runs are short.](mcmc_files/figure-revealjs/two-state-chain-1.png)](mcmc_files/figure-revealjs/two-state-chain-1.png "Figure 4.1: The first 60 days of a simulated weather chain that starts on a wet day.")
> >
> > Figure 4.1: The first 60 days of a simulated weather chain that starts on a wet day.

> **NOTE:**
>
> **Definition 4.2 (Stationary distribution)**
>
> A **stationary distribution** of a [Markov chain](#def-markov-chain) is a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) $\pi$ that does not change from one draw of the chain to the next. For every $t$, it satisfies
>
> $$\mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t)}} \sim \pi\right)\mathclose{} \implies \mathopen{}\left({{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}^{(t+1)}} \sim \pi\right)\mathclose{}.
> \tag{4.2}$$
>
> Sources: Wiktionary contributors [\[6\]](#ref-wiktionary_stationary_distribution) and Wikipedia contributors [\[7\]](#ref-wikipedia_stationary_distribution).

> **NOTE:**
>
> **Example 4.2 (The long-run share of dry days)** Take the weather chain of [Example 4.1](#exm-two-state-chain). Let $\pi_{\text{dry}}$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that today is dry. Tomorrow is dry after a dry day or after a wet day, so its probability of being dry is
>
> $$\begin{aligned}
> 0.9 \, \pi_{\text{dry}} + 0.5 \, (1 - \pi_{\text{dry}})
> &= 0.9 \, \pi_{\text{dry}} + 0.5 - 0.5 \, \pi_{\text{dry}}
> && \text{(multiply out)}
> \\
> &= 0.5 + 0.4 \, \pi_{\text{dry}}.
> && \text{(collect terms)}
> \end{aligned}
> \tag{4.3}$$
>
> For a [stationary distribution](#def-stationary-distribution), this probability equals $\pi_{\text{dry}}$ again:
>
> $$\pi_{\text{dry}} = 0.5 + 0.4 \, \pi_{\text{dry}}.
> \tag{4.4}$$
>
> The only solution is $\pi_{\text{dry}} = 5/6$. The stationary distribution gives probability $5/6$ to dry and $1/6$ to wet. In [Figure 4.2](#fig-two-state-share), the share of dry days in the simulated chain settles near $5/6$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `weather_days`, made in _exm-two-state-chain.qmd.
> > share_label <- "Share of dry days so far"
> > day_label <- "Day (log scale)"
> > # nolint start: object_usage_linter.
> > dry_shares <- weather_days |>
> >   dplyr::mutate(
> >     dry_so_far = cumsum(is_dry),
> >     share = dry_so_far / day
> >   )
> > # nolint end
> > dry_shares |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = day,
> >     y = share
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_hline(
> >     yintercept = 5 / 6,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = day_label,
> >     y = share_label
> >   )
> > ```
> >
> > [![A curve of the share of dry days up to each day, for 10,000 days, on a logarithmic day axis. It starts at 0, rises, and swings less and less around a dashed horizontal line at five sixths, which it ends on.](mcmc_files/figure-revealjs/two-state-share-1.png)](mcmc_files/figure-revealjs/two-state-share-1.png "Figure 4.2: The share of dry days up to each day of the simulated weather chain. The dashed line is at 5/6, the probability of a dry day in the stationary distribution.")
> >
> > Figure 4.2: The share of dry days up to each day of the simulated weather chain. The dashed line is at $5/6$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a dry day in the [stationary distribution](#def-stationary-distribution).

> **NOTE:**
>
> **Definition 4.3 (First-order autoregressive chain)** Let $\rho$ and $\sigma > 0$ be [constants](https://morrison-lab.github.io/mcs/chapters/functions.html#def-constant). Let the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) terms ${{\varepsilon}^{(2)}}, {{\varepsilon}^{(3)}}, \ldots$ be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws from ${\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$, and let the starting value ${{\theta}^{(1)}}$ be independent of them. The **first-order autoregressive chain** with these constants is the [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) in which, for each $t \ge 1$,
>
> $${{\theta}^{(t+1)}} \stackrel{\text{def}}{=}\rho\, {{\theta}^{(t)}} + {{\varepsilon}^{(t+1)}}.
> \tag{4.5}$$

> **NOTE:**
>
> **Example 4.3 (An autoregressive chain is a Markov chain)**
>
> [Figure 4.3](#fig-ar1-chain) shows a [first-order autoregressive chain](#def-ar1-chain) with $\rho= 0.9$ and $\sigma = 1$ that starts at ${{\theta}^{(1)}} = 10$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(11)
> > n_draws <- 100000
> > carry_over <- 0.9
> > chain_values <- numeric(n_draws)
> > chain_values[1] <- 10
> > for (draw in seq(2, n_draws)) {
> >   new_noise <- stats::rnorm(1)
> >   chain_values[draw] <- carry_over * chain_values[draw - 1] + new_noise
> > }
> > draw_numbers <- seq_len(n_draws)
> > draw_label <- "Draw number"
> > value_label <- "Value"
> > chain_draws <- tibble::tibble(
> >   draw = draw_numbers,
> >   value = chain_values
> > )
> > chain_draws |>
> >   dplyr::filter(draw <= 200) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = draw,
> >     y = value
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = draw_label,
> >     y = value_label
> >   )
> > ```
> >
> > [![A jagged curve of the first 200 draws. It starts at 10, falls toward 0 within about 20 draws, and then wanders above and below 0, mostly between -5 and 5.](mcmc_files/figure-revealjs/ar1-chain-1.png)](mcmc_files/figure-revealjs/ar1-chain-1.png "Figure 4.3: The first 200 draws of a first-order autoregressive chain that starts at 10.")
> >
> > Figure 4.3: The first 200 draws of a [first-order autoregressive chain](#def-ar1-chain) that starts at 10.
>
> Suppose that draw $t$ has the value $s$. Then draw $t + 1$ is $0.9 \, s$ plus a [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) term that is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of draws 1 to $t$. Its [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) given all of those draws is
>
> $${\operatorname{N}\mathopen{}\left(0.9 \, s, 1\right)\mathclose{}}.
> \tag{4.6}$$
>
> It depends on the current value $s$ alone, so the chain is a [Markov chain](#def-markov-chain). Unlike the weather in [Example 4.1](#exm-two-state-chain), its value can be any [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers).

> **NOTE:**
>
> **Exercise 4.1 (Stationary distribution of the autoregressive chain)**
>
> Take a [first-order autoregressive chain](#def-ar1-chain) with $\mathopen{}\left|\rho\right|\mathclose{} < 1$.
>
> Find the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $v > 0$ for which ${\operatorname{N}\mathopen{}\left(0, v\right)\mathclose{}}$ is a [stationary distribution](#def-stationary-distribution) of the chain.

> **NOTE:**
>
> *Solution 4.1*.
>
> Suppose that draw $t$ of the chain satisfies ${{\theta}^{(t)}} \sim {\operatorname{N}\mathopen{}\left(0, v\right)\mathclose{}}$. Draw $t$ is a function of ${{\theta}^{(1)}}, {{\varepsilon}^{(2)}}, \ldots, {{\varepsilon}^{(t)}}$, so the next [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) term ${{\varepsilon}^{(t+1)}}$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of it. A [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of independent [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) is Gaussian [\[8, Corollary 4.6.10\]](#ref-CaseBerg01). The next draw is therefore Gaussian.
>
> Its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) follows from the [linearity of expectation](https://morrison-lab.github.io/pds/expectation.html#thm-linearity-expectation):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[{{\theta}^{(t+1)}}\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\rho\, {{\theta}^{(t)}} + {{\varepsilon}^{(t+1)}}\right]\mathclose{}}
> && \text{(definition of the chain)}
> \\
> &= \rho\, {\mathbb{E}\mathopen{}\left[{{\theta}^{(t)}}\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[{{\varepsilon}^{(t+1)}}\right]\mathclose{}}
> && \text{(linearity)}
> \\
> &= \rho\cdot 0 + 0
> && \text{(both means are 0)}
> \\
> &= 0.
> && \text{(compute)}
> \end{aligned}
> \tag{4.7}$$
>
> Its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) follows from two rules:
>
> - [The variances of independent variables add](https://morrison-lab.github.io/pds/covariance-matrix.html#cor-var-sum-indpt).
> - [A constant factor comes out of a variance squared](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom).
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left({{\theta}^{(t+1)}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\rho\, {{\theta}^{(t)}} + {{\varepsilon}^{(t+1)}}\right)\mathclose{}}
> && \text{(definition of the chain)}
> \\
> &= {\operatorname{Var}\mathopen{}\left(\rho\, {{\theta}^{(t)}}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\varepsilon}^{(t+1)}}\right)\mathclose{}}
> && \text{(variances add)}
> \\
> &= \rho^2 \, {\operatorname{Var}\mathopen{}\left({{\theta}^{(t)}}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\varepsilon}^{(t+1)}}\right)\mathclose{}}
> && \text{(factor squared)}
> \\
> &= \rho^2 \, v + \sigma^2.
> && \text{(both variances)}
> \end{aligned}
> \tag{4.8}$$
>
> The [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) ${\operatorname{N}\mathopen{}\left(0, v\right)\mathclose{}}$ is [stationary](#def-stationary-distribution) when this variance equals $v$. Solve for $v$:
>
> $$\begin{aligned}
> v &= \rho^2 \, v + \sigma^2
> && \text{(equal variances)}
> \\
> v - \rho^2 \, v &= \sigma^2
> && \text{(subtract $\rho^2 \, v$)}
> \\
> \mathopen{}\left(1 - \rho^2\right)\mathclose{} \, v &= \sigma^2
> && \text{(factor out $v$)}
> \\
> v &= \frac{\sigma^2}{1 - \rho^2}.
> && \text{(divide by $1 - \rho^2$)}
> \end{aligned}
> \tag{4.9}$$
>
> The number $1 - \rho^2$ is positive, because $\mathopen{}\left|\rho\right|\mathclose{} < 1$.

> **NOTE:**
>
> **Theorem 4.1 (An autoregressive chain with coefficient between** $-1$ and $1$ has a Gaussian stationary distribution)
>
> For a [first-order autoregressive chain](#def-ar1-chain) whose [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) is between $-1$ and $1$, that is, $\mathopen{}\left|\rho\right|\mathclose{} < 1$, the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean 0 and this [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is a [stationary distribution](#def-stationary-distribution):
>
> $$\frac{\sigma^2}{1 - \rho^2}.
> \tag{4.10}$$

> **NOTE:**
>
> *Proof*. This [result](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-result) is the solution to [Exercise 4.1](#exr-ar1-stationary).

> **NOTE:**
>
> **Example 4.4 (The simulated chain settles into its stationary distribution)** For the chain of [Example 4.3](#exm-ar1-chain), with $\rho= 0.9$ and $\sigma = 1$, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Theorem 4.1](#thm-ar1-stationary) is
>
> $$\begin{aligned}
> \frac{1^2}{1 - 0.9^2}
> &= \frac{1}{0.19}
> && \text{(compute the squares)}
> \\
> &\approx 5.26.
> && \text{(divide)}
> \end{aligned}
> \tag{4.11}$$
>
> The chain starts at 10, far from the mean 0 of its [stationary distribution](#def-stationary-distribution). [Figure 4.4](#fig-ar1-stationary) leaves out the first 1,000 draws. Its [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) has 60 bars, rather than the default 30, so that each bar is narrow compared with the peak.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Uses `chain_draws`, made in _exm-ar1-chain.qmd.
> > stationary_sd <- sqrt(1 / (1 - 0.9^2))
> > curve_settings <- list(
> >   mean = 0,
> >   sd = stationary_sd
> > )
> > value_label <- "Value"
> > density_label <- "Density"
> > # nolint start: object_usage_linter.
> > later_draws <- chain_draws |>
> >   dplyr::filter(draw > 1000)
> > # nolint end
> > later_draws |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = value) +
> >   ggplot2::geom_histogram(
> >     ggplot2::aes(y = ggplot2::after_stat(density)),
> >     bins = 60,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::stat_function(
> >     fun = stats::dnorm,
> >     args = curve_settings,
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::labs(
> >     x = value_label,
> >     y = density_label
> >   )
> > ```
> >
> > [![A histogram of the later draws, with one peak at 0 and almost all of its bars between -7 and 7. The Gaussian density curve with variance 5.26 follows the tops of the bars.](mcmc_files/figure-revealjs/ar1-stationary-1.png)](mcmc_files/figure-revealjs/ar1-stationary-1.png "Figure 4.4: A histogram of draws 1,001 to 100,000 of the simulated chain. The curve is the density of the stationary distribution.")
> >
> > Figure 4.4: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of draws 1,001 to 100,000 of the simulated chain. The curve is the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the [stationary distribution](#def-stationary-distribution).
>
> These draws have a [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of 0.05 and a [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of 5.07.

# 5 Drawing from the posterior with a Markov chain

A [Markov chain](#def-markov-chain) has a unique [stationary distribution](#def-stationary-distribution) when its transition [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) meet three requirements: irreducibility, aperiodicity, and positive recurrence. For a [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) that can take any [real](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) value, the third one is Harris positive recurrence. Under these requirements, the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of draw $t$ [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to the stationary distribution as $t$ grows [\[9, Sec. 11.2, p. 279\]](#ref-gelman2013bda), [\[10, Sec. 6.6.1, Theorem 6.51, p. 234\]](#ref-robert2004mcsm).

The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of a function along the chain also converges to its [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) under that distribution, even though the draws depend on one another [\[10, Sec. 6.7.1, Theorem 6.63, p. 241\]](#ref-robert2004mcsm), [\[10, Sec. 7.2, p. 269\]](#ref-robert2004mcsm).

An [MCMC](#def-mcmc) method builds a Markov chain whose stationary distribution is the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) ${{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}$ [\[9, in Chapter 11, p. 275\]](#ref-gelman2013bda). The [Monte Carlo estimates](#def-monte-carlo-estimate) then use the draws of the chain in place of [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) draws.

Back to top

## References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

Wikipedia contributors, “Markov chain monte carlo — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Markov_chain_Monte_Carlo>

\[3\]

Wikipedia contributors, “Monte carlo method — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Monte_Carlo_method>

\[4\]

Wiktionary contributors, “Markov chain — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/Markov_chain>

\[5\]

Wikipedia contributors, “Markov chain — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Markov_chain>

\[6\]

Wiktionary contributors, “Stationary distribution — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/stationary_distribution>

\[7\]

Wikipedia contributors, “Stationary distribution — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Stationary_distribution>

\[8\]

G. Casella and R. Berger, *Statistical inference*, 2nd ed. Cengage Learning, 2002. Available: <https://www.cengage.com/c/statistical-inference-2e-casella-berger/9780534243128/>

\[9\]

A. Gelman, J. B. Carlin, H. S. Stern, D. B. Dunson, A. Vehtari, and D. B. Rubin, *Bayesian data analysis*, 3rd ed. in Chapman & hall/CRC texts in statistical science. Boca Raton, FL: CRC Press, 2013. doi: [10.1201/b16018](https://doi.org/10.1201/b16018).

\[10\]

C. P. Robert and G. Casella, *Monte carlo statistical methods*, 2nd ed. in Springer texts in statistics. New York: Springer, 2004. doi: [10.1007/978-1-4757-4145-2](https://doi.org/10.1007/978-1-4757-4145-2).
