# Fitting Models with JAGS

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 16:43:13 (UTC)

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

This page fits four models by [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) with the program JAGS, driven from R:

- a single [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion),
- a [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression),
- a [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) model,
- a [random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re).

Chapter 14 of Dobson and Barnett [\[1\]](#ref-dobson4e) has more examples of the same kind. The page uses [priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) and [posteriors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior), the samplers of the [Markov Chain Monte Carlo](../chapters/mcmc.llms.md) page and the [convergence](../chapters/mcmc.llms.md#def-mcmc) checks of the [Checking MCMC Output](../chapters/mcmc-diagnostics.llms.md) page.

# 1 A first example: a single proportion

JAGS (“Just Another [Gibbs Sampler](../chapters/mcmc.llms.md#def-gibbs-sampler)”) builds an [MCMC](../chapters/mcmc.llms.md#def-mcmc) sampler from a text description of a model [\[1, Ch. 13\]](#ref-dobson4e), [\[2\]](#ref-plummer2003jags). The `rjags` package runs it from R. We begin with a model whose [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) we can work out by hand, so that we can check the output. Every later example has the same five parts:

1.  Describe the model as text.
2.  Give JAGS the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
3.  Run a [burn-in](../chapters/mcmc.llms.md#def-burnin).
4.  Draw from the posterior.
5.  Check that the chains have [converged](../chapters/mcmc.llms.md#def-mcmc), and summarize the draws.

> **NOTE:**
>
> **Example 1.1 (A single proportion fitted with JAGS)**
>
> We use the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [the Beta-Bernoulli example](https://morrison-lab.github.io/sds/bayesian-inference.html#exm-beta-bernoulli):
>
> Show R code
>
> ``` downlit
> proportion_data <- tibble::tibble(
>   successes = 55,
>   trials = 91
> )
> proportion_data
> ```
>
> The [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) for the success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ is uniform on $(0, 1)$. That prior is a ${\operatorname{Beta}\mathopen{}\left(1, 1\right)\mathclose{}}$ [distribution](https://morrison-lab.github.io/pds/beta-distribution.html#def-beta-dist). The [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) is then a ${\operatorname{Beta}\mathopen{}\left(56, 37\right)\mathclose{}}$ distribution. Here is the same model in JAGS. Each chain gets its own [seed](https://morrison-lab.github.io/sds/model-validation.html#def-random-seed), so the output is reproducible.
>
> Show R code
>
> ``` downlit
> proportion_model <- "
> model {
>   successes ~ dbin(p, trials)
>   p ~ dbeta(1, 1)
> }
> "
> first_chain <- list(
>   .RNG.name = "base::Mersenne-Twister",
>   .RNG.seed = 1
> )
> second_chain <- list(
>   .RNG.name = "base::Mersenne-Twister",
>   .RNG.seed = 2
> )
> chain_seeds <- list(first_chain, second_chain)
> proportion_file <- textConnection(proportion_model)
> proportion_fit <- rjags::jags.model(
>   file = proportion_file,
>   data = proportion_data,
>   inits = chain_seeds,
>   n.chains = 2,
>   quiet = TRUE
> )
> # the burn-in
> stats::update(
>   object = proportion_fit,
>   n.iter = 1000,
>   progress.bar = "none"
> )
> proportion_draws <- rjags::coda.samples(
>   model = proportion_fit,
>   variable.names = "p",
>   n.iter = 10000,
>   progress.bar = "none"
> )
> coda::gelman.diag(proportion_draws)
> #> Potential scale reduction factors:
> #> 
> #>   Point est. Upper C.I.
> #> p          1          1
> ```
>
> The [potential scale reduction factor](../chapters/mcmc-diagnostics.llms.md#def-psrf) is close to 1, so the two chains agree. [Figure 1.1](#fig-bayes-proportion) compares the draws with the posterior.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > exact_shapes <- list(
> >   shape1 = proportion_data$successes + 1,
> >   shape2 = proportion_data$trials - proportion_data$successes + 1
> > )
> > proportion_table <- proportion_draws |>
> >   as.matrix() |>
> >   tibble::as_tibble()
> > proportion_label <- "Success probability"
> > density_label <- "Density"
> > proportion_table |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = p) +
> >   ggplot2::geom_histogram(
> >     ggplot2::aes(y = ggplot2::after_stat(density)),
> >     bins = 40,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::stat_function(
> >     fun = stats::dbeta,
> >     args = exact_shapes,
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::labs(
> >     x = proportion_label,
> >     y = density_label
> >   )
> > ```
> >
> > [![A histogram of the draws of p from about 0.4 to 0.8, with one peak near 0.6. The curve of the exact Beta density follows the tops of the bars.](bayesian-examples_files/figure-html/jags-proportion-plot-1.png)](bayesian-examples_files/figure-html/jags-proportion-plot-1.png "Figure 1.1: A histogram of 20,000 JAGS draws and the Beta density of the posterior. It has 40 bars, rather than the default 30, so that each bar is narrow compared with the peak.")
> >
> > Figure 1.1: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of 20,000 JAGS draws and the [Beta density](https://morrison-lab.github.io/pds/beta-distribution.html#def-beta-dist) of the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior). It has 40 bars, rather than the default 30, so that each bar is narrow compared with the peak.
>
> - **Mean:** the draws give 0.602, and the value found by hand is 0.602.
> - **95% [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval):** the draws give 0.503 to 0.698. The values found by hand are 0.501 to 0.699.

# 2 Stan, another program for the same task

Stan is another widely used program of the same kind [\[3\]](#ref-carpenter2017stan). Both programs read a model in their own language, take [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from R and return draws from the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior). They [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in how they draw:

- *JAGS* updates one unknown at a time, as a [Gibbs sampler](../chapters/mcmc.llms.md#def-gibbs-sampler) does [\[4\]](#ref-plummer2017jagsmanual). It draws from the [full conditional](../chapters/mcmc.llms.md#def-full-conditional) directly where it recognizes a [conjugate prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-conjugate-prior), and uses slice or Metropolis sampling otherwise.
- *Stan* uses Hamiltonian Monte Carlo, which moves all the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) together along the [gradient](https://morrison-lab.github.io/lds/chapters/linear-regression-derivation.html#def-gradient) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [posterior density](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior). Its adaptive form is the No-U-Turn sampler [\[5\]](#ref-hoffman2014nuts).

A [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) parameter has no gradient, so Stan cannot draw one. A Stan model [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) such a parameter out of the [joint density](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-pdf) instead [\[6, Ch. “Latent Discrete Parameters”\]](#ref-stanusersguide). [Table 2.1](#tbl-stan-vs-jags) compares the two in other ways, from the JAGS manual [\[4\]](#ref-plummer2017jagsmanual) and the Stan User’s Guide [\[6\]](#ref-stanusersguide).

> **NOTE:**
>
> | Feature | JAGS | Stan |
> |:---|:---|:---|
> | Model language | A description of a graphical model, in which the order of the statements does not matter | A typed program in blocks, whose statements run in order and add up the log density |
> | Gaussian distribution | `dnorm(mean, precision)`, where the precision is 1 over the variance | `normal(mean, sd)` |
> | Discrete parameters | Allowed | Not allowed |
> | Execution | Interpreted by the JAGS library | Translated to C++ and compiled before it draws |
> | R packages | `rjags`, `runjags` | `rstan`, `cmdstanr` |
> | Official site | [mcmc-jags.sourceforge.io](https://mcmc-jags.sourceforge.io/) | [mc-stan.org](https://mc-stan.org/) |
>
> Table 2.1: JAGS and Stan compared.

> **NOTE:**
>
> **Example 2.1 (The single proportion as a Stan program)**
>
> Here is the model of [Example 1.1](#exm-bayes-proportion) in Stan:
>
> ``` stan
> data {
>   int<lower=0> trials;
>   int<lower=0, upper=trials> successes;
> }
> parameters {
>   real<lower=0, upper=1> p;
> }
> model {
>   p ~ beta(1, 1);
>   successes ~ binomial(trials, p);
> }
> ```
>
> The last part of the program states the same [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) and the same [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) as the JAGS model. The programs are not the same in two ways:
>
> - **Declarations:** Stan needs the type and the allowed values of every variable. JAGS infers them.
> - **Order of the [arguments](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument):** Stan has `binomial(trials, p)`. JAGS has `dbin(p, trials)`.

# 3 Logistic regression

A [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) adds a [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) for its [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) and draws them from their [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) [\[1, Sec. 14.2\]](#ref-dobson4e). The draws give two quantities directly:

- A [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) comes straight from the [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the draws, with no large-sample approximation.
- The posterior of any [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the coefficients, such as an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), comes from applying the function to every draw.

Richard McElreath’s lecture [*Modeling Events*](https://www.youtube.com/watch?v=RuBUVQELw-c) is a video introduction.

> **NOTE:**
>
> **Example 3.1 (Symptoms of senility and a cognitive score)**
>
> The `senility` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) records 54 elderly people [\[1, Sec. 7.8, Table 7.8\]](#ref-dobson4e). For person $i$, $x_i$ is the score on part of the Wechsler Adult Intelligence Scale, and $Y_i$ is 1 if a psychiatric examination found symptoms of senility and 0 otherwise. With $\bar{x}$ the [average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-mean) score, the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) for the symptom [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_i$ is
>
> $${\operatorname{logit}\mathopen{}\left\{\pi_i\right\}\mathclose{}} = \beta_0 + \beta_1 \mathopen{}\left(x_i - \bar{x}\right)\mathclose{}.
> \tag{3.1}$$
>
> As in [Example: Centering the dose repairs the beetle sampler](../chapters/mcmc-diagnostics.llms.md#exm-centered-dose), subtracting the average helps the sampler: its draws depend less on each other. Each [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) has a [Gaussian prior](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with mean 0 and [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 10. JAGS takes the [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) $1/10^2 = 0.01$ in place of the standard deviation. The JAGS model also computes the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ for a score higher by 1.
>
> Show R code
>
> ``` downlit
> senility <- dobson::senility |>
>   dplyr::rename(
>     score = x,
>     symptoms = s
>   )
> mean_score <- mean(senility$score)
> logistic_model <- "
> model {
>   for (i in 1:n_people) {
>     symptoms[i] ~ dbern(p[i])
>     logit(p[i]) <- intercept + slope * centered_score[i]
>   }
>   intercept ~ dnorm(0, 0.01)
>   slope ~ dnorm(0, 0.01)
>   odds_ratio <- exp(slope)
> }
> "
> n_people <- nrow(senility)
> logistic_data <- list(
>   symptoms = senility$symptoms,
>   centered_score = senility$score - mean_score,
>   n_people = n_people
> )
> logistic_file <- textConnection(logistic_model)
> # Uses `chain_seeds`, made in _exm-bayes-proportion.qmd.
> # nolint start: object_usage_linter.
> logistic_fit <- rjags::jags.model(
>   file = logistic_file,
>   data = logistic_data,
>   inits = chain_seeds,
>   n.chains = 2,
>   quiet = TRUE
> )
> # nolint end
> stats::update(
>   object = logistic_fit,
>   n.iter = 1000,
>   progress.bar = "none"
> )
> logistic_names <- c("intercept", "slope", "odds_ratio")
> logistic_draws <- rjags::coda.samples(
>   model = logistic_fit,
>   variable.names = logistic_names,
>   n.iter = 10000,
>   progress.bar = "none"
> )
> coda::gelman.diag(
>   x = logistic_draws,
>   multivariate = FALSE
> )
> #> Potential scale reduction factors:
> #> 
> #>            Point est. Upper C.I.
> #> intercept           1          1
> #> odds_ratio          1          1
> #> slope               1          1
> ```
>
> The [potential scale reduction factors](../chapters/mcmc-diagnostics.llms.md#def-psrf) are close to 1. [Table 3.1](#tbl-bayes-logistic) compares the draws with the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) from [`glm()`](https://rdrr.io/r/stats/glm.html).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > logistic_table <- logistic_draws |>
> >   as.matrix() |>
> >   tibble::as_tibble()
> > logistic_summary <- logistic_table |>
> >   tidyr::pivot_longer(
> >     cols = dplyr::everything(),
> >     names_to = "quantity",
> >     values_to = "draw"
> >   ) |>
> >   dplyr::summarize(
> >     posterior_mean = mean(draw),
> >     lower = stats::quantile(draw, 0.025),
> >     upper = stats::quantile(draw, 0.975),
> >     .by = quantity
> >   )
> > centred_senility <- senility |>
> >   dplyr::mutate(centred_score = score - mean_score)
> > senility_glm <- stats::glm(
> >   formula = symptoms ~ centred_score,
> >   family = "binomial",
> >   data = centred_senility
> > )
> > stopifnot(senility_glm$converged)
> > glm_coefficients <- stats::coef(senility_glm)
> > glm_slope <- glm_coefficients[["centred_score"]]
> > glm_odds_ratio <- exp(glm_slope)
> > glm_estimates <- c(
> >   intercept = glm_coefficients[["(Intercept)"]],
> >   slope = glm_slope,
> >   odds_ratio = glm_odds_ratio
> > )
> > row_labels <- c(
> >   intercept = "Intercept term",
> >   slope = "Slope",
> >   odds_ratio = "Odds ratio"
> > )
> > logistic_summary |>
> >   dplyr::mutate(
> >     maximum_likelihood = glm_estimates[quantity],
> >     label = row_labels[quantity],
> >     row_order = match(quantity, logistic_names)
> >   ) |>
> >   dplyr::arrange(row_order) |>
> >   dplyr::select(
> >     Quantity = label,
> >     `Posterior mean` = posterior_mean,
> >     `Lower 95% limit` = lower,
> >     `Upper 95% limit` = upper,
> >     `Maximum likelihood` = maximum_likelihood
> >   ) |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > | Quantity | Posterior mean | Lower 95% limit | Upper 95% limit | Maximum likelihood |
> > |:---|---:|---:|---:|---:|
> > | Intercept term | -1.42 | -2.29 | -0.68 | -1.34 |
> > | Slope | -0.35 | -0.60 | -0.13 | -0.32 |
> > | Odds ratio | 0.71 | 0.55 | 0.88 | 0.72 |
> >
> > Table 3.1: [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) and [maximum likelihood fits](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of [Equation 3.1](#eq-senility-logistic) to the senility [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> Every increase of 1 in the score multiplies the [odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds) of symptoms by about 0.71. The [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) for this [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is below 1. [Figure 3.1](#fig-bayes-logistic) shows the symptom [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) at every score.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > score_label <- "Score"
> > symptom_label <- "Probability of symptoms"
> > people_label <- "People"
> > people_counts <- c(1, 3, 5, 7)
> > curve_summary |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = score) +
> >   ggplot2::geom_ribbon(
> >     ggplot2::aes(
> >       ymin = lower,
> >       ymax = upper
> >     ),
> >     fill = "#0072B2",
> >     alpha = 0.2
> >   ) +
> >   ggplot2::geom_line(
> >     ggplot2::aes(y = posterior_mean),
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::geom_point(
> >     data = observed_symptoms,
> >     mapping = ggplot2::aes(
> >       y = share,
> >       size = people
> >     )
> >   ) +
> >   ggplot2::scale_size_area(
> >     max_size = 4,
> >     breaks = people_counts
> >   ) +
> >   ggplot2::labs(
> >     x = score_label,
> >     y = symptom_label,
> >     size = people_label
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![A curve of the symptom probability that falls from about 0.8 at a score of 4 to near 0 at a score of 20, inside a shaded band. The band is wide at low scores and narrow at high ones. Dots for the observed shares scatter around the curve.](bayesian-examples_files/figure-html/jags-logistic-plot-1.png)](bayesian-examples_files/figure-html/jags-logistic-plot-1.png "Figure 3.1: The posterior mean of the symptom probability, with 95% credible intervals. Each dot is the share of the people with that score who had symptoms. The legend shows every other number of people, so that it stays short.")
> >
> > Figure 3.1: The [posterior mean](https://morrison-lab.github.io/sds/constructing-estimators.html#def-posterior-mean) of the symptom [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), with 95% [credible intervals](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval). Each dot is the share of the people with that score who had symptoms. The legend shows every other number of people, so that it stays short.

# 4 Distributional regression

The [`bamlss`](https://cran.r-project.org/package=bamlss) package fits [distributional regression models](../chapters/generalized-additive-models.llms.md#def-distributional-regression) by [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) methods [\[7\]](#ref-umlauf2021bamlss). It finds the [mode](https://morrison-lab.github.io/pds/random-variables.html#def-mode) of the [posterior distribution](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) first, and then draws [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from the posterior distribution by [Markov chain Monte Carlo](../chapters/mcmc.llms.md#def-mcmc). A model is an R `formula` for each [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), with the same smooth terms as in the [`mgcv`](https://cran.r-project.org/package=mgcv) package. No JAGS or Stan code is needed.

> **NOTE:**
>
> **Example 4.1 (Blood pressure varies more among older men, with a credible interval)**
>
> [Example: Blood pressure varies more among older men](../chapters/generalized-additive-models.llms.md#exm-distributional-sbp) fits a [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model to the systolic blood pressures in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with one [smooth function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function) of age for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and another for the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd). Here is the same model in `bamlss`:
>
> Show R code
>
> ``` downlit
> library(bamlss)
> sbp_bayes <- bamlss(
>   list(sbp ~ s(age), sigma ~ s(age)),
>   data = wcgs,
>   family = "gaussian",
>   n.iter = 6000,
>   burnin = 1000,
>   thin = 5
> )
> ```
>
> The default is only 1200 iterations, which the authors chose for speed [\[7, Sec. 2\]](#ref-umlauf2021bamlss). So we ask for 6000, drop the first 1000 as [burn-in](../chapters/mcmc.llms.md#def-burnin), and keep every fifth one of the rest.
>
> Each draw gives one value of the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the standard deviation at age 59 to the standard deviation at age 39:
>
> Show R code
>
> ``` downlit
> # sd_draws has one row per age and one column per draw
> two_ages <- data.frame(age = c(39, 59))
> sd_draws <- sbp_bayes |>
>   predict(
>     newdata = two_ages,
>     model = "sigma",
>     type = "parameter",
>     FUN = identity
>   ) |>
>   as.matrix()
> sd_ratio <- sd_draws[2, ] / sd_draws[1, ]
> quantile(sd_ratio, c(0.025, 0.975))
> ```
>
> The two [quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) are the ends of a 95% [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) for the ratio. When we ran this code, the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) went from about 1.3 to about 1.7, so blood pressure varies more at age 59 than at age 39.

# 5 Survival analysis

JAGS can fit parametric [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) models too [\[1, Sec. 14.5\]](#ref-dobson4e). The [priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) go on the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) enters through the [likelihood with censoring](../chapters/intro-to-survival-analysis.llms.md#sec-likelihood-with-censoring).

JAGS has no built-in [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for a [follow-up time](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) that may be [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). The *zeros trick* gets around this gap. We give JAGS made-up [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), all equal to 0, and choose their [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) so that the zeros have the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) we want.

> **NOTE:**
>
> **Proposition 5.1 (A Poisson variable is zero with a probability proportional to a chosen likelihood)** Let $\ell_i$ be the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). Let $C$ be a [constant](https://morrison-lab.github.io/mcs/chapters/functions.html#def-constant) that is larger than every value of $\ell_i$. Let $Z_i$ have a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with mean $C - \ell_i$. Then the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(Z_i = 0\right)\mathclose{}}$ is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) ${\operatorname{exp}\mathopen{}\left\{\ell_i\right\}\mathclose{}}$ of observation $i$, as a function of the parameters:
>
> $${\Pr\mathopen{}\left(Z_i = 0\right)\mathclose{}} \propto {\operatorname{exp}\mathopen{}\left\{\ell_i\right\}\mathclose{}}
> \tag{5.1}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\Pr\mathopen{}\left(Z_i = 0\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(C - \ell_i\right)\mathclose{}\right\}\mathclose{}}
> && \text{(Poisson probability of 0)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\ell_i - C\right\}\mathclose{}}
> && \text{(distribute the minus sign)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-C\right\}\mathclose{}}\, {\operatorname{exp}\mathopen{}\left\{\ell_i\right\}\mathclose{}}
> && \text{(split the exponent)}
> \\
> &\propto {\operatorname{exp}\mathopen{}\left\{\ell_i\right\}\mathclose{}}
> && \text{($C$ is a constant)}
> \end{aligned}
> \tag{5.2}$$

> **NOTE:**
>
> **Example 5.1 (Remission times of children with leukemia)**
>
> The `drug6mp` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) records 42 children with leukemia, half of them on the drug 6-MP and half on a placebo [\[8\]](#ref-freireich1963effect). For child $i$, $t_i$ is the [follow-up time](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) in weeks, $\delta_i$ is 1 if the leukemia came back then and 0 if the time is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), and $x_i$ is 1 for the drug and 0 for the placebo. The study matched each child on the drug with one on the placebo. Our model ignores the matching. Our model is an [exponential regression](../chapters/parametric-survival-models.llms.md#def-exp-reg), with [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard)
>
> $${\mathbb{h}}_i = {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}.
> \tag{5.3}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of the drug is ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$. An [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) time has [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) ${\operatorname{exp}\mathopen{}\left\{-{\mathbb{h}}_i t\right\}\mathclose{}}$ at time $t$, so child $i$ contributes this [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik):
>
> $$\ell_i = \delta_i {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_i\right\}\mathclose{}} - {\mathbb{h}}_i t_i
> \tag{5.4}$$
>
> The code gives JAGS [Equation 5.4](#eq-6mp-loglik) with the zeros trick of [Proposition 5.1](#prp-zeros-trick), with $C = 100$. Both [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) have the same [priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) as in [Example 3.1](#exm-bayes-logistic).
>
> Show R code
>
> ``` downlit
> utils::data(
>   list = "drug6mp",
>   package = "KMsurv"
> )
> # `t1` holds the placebo times, all of which end in a relapse
> placebo_children <- drug6mp |>
>   dplyr::transmute(
>     drug = 0,
>     weeks = t1,
>     relapsed = 1
>   )
> drug_children <- drug6mp |>
>   dplyr::transmute(
>     drug = 1,
>     weeks = t2,
>     relapsed = relapse
>   )
> remission <- placebo_children |>
>   dplyr::bind_rows(drug_children)
> n_children <- nrow(remission)
> survival_model <- "
> model {
>   for (i in 1:n_children) {
>     log(hazard[i]) <- intercept + slope * drug[i]
>     log_lik[i] <- relapsed[i] * log(hazard[i]) - hazard[i] * weeks[i]
>     zeros[i] ~ dpois(100 - log_lik[i])
>   }
>   intercept ~ dnorm(0, 0.01)
>   slope ~ dnorm(0, 0.01)
>   hazard_ratio <- exp(slope)
> }
> "
> survival_data <- list(
>   drug = remission$drug,
>   weeks = remission$weeks,
>   relapsed = remission$relapsed,
>   zeros = 0 * remission$weeks,
>   n_children = n_children
> )
> survival_file <- textConnection(survival_model)
> # Uses `chain_seeds`, made in _exm-bayes-proportion.qmd.
> # nolint start: object_usage_linter.
> survival_fit <- rjags::jags.model(
>   file = survival_file,
>   data = survival_data,
>   inits = chain_seeds,
>   n.chains = 2,
>   quiet = TRUE
> )
> # nolint end
> stats::update(
>   object = survival_fit,
>   n.iter = 1000,
>   progress.bar = "none"
> )
> survival_names <- c("intercept", "slope", "hazard_ratio")
> survival_draws <- rjags::coda.samples(
>   model = survival_fit,
>   variable.names = survival_names,
>   n.iter = 10000,
>   progress.bar = "none"
> )
> coda::gelman.diag(
>   x = survival_draws,
>   multivariate = FALSE
> )
> #> Potential scale reduction factors:
> #> 
> #>              Point est. Upper C.I.
> #> hazard_ratio          1       1.00
> #> intercept             1       1.01
> #> slope                 1       1.01
> ```
>
> The [potential scale reduction factors](../chapters/mcmc-diagnostics.llms.md#def-psrf) are close to 1. [Figure 5.1](#fig-bayes-survival) shows the draws of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > survival_table <- survival_draws |>
> >   as.matrix() |>
> >   tibble::as_tibble()
> > ratio_label <- "Hazard ratio, drug to placebo"
> > # Uses `density_label`, made in _exm-bayes-proportion.qmd.
> > # nolint start: object_usage_linter.
> > ratio_plot <- survival_table |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = hazard_ratio) +
> >   ggplot2::geom_histogram(
> >     ggplot2::aes(y = ggplot2::after_stat(density)),
> >     bins = 50,
> >     fill = "grey80",
> >     colour = "white"
> >   ) +
> >   ggplot2::geom_vline(
> >     xintercept = 1,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::labs(
> >     x = ratio_label,
> >     y = density_label
> >   )
> > # nolint end
> > ratio_plot
> > ```
> >
> > [![A histogram of hazard ratios with one peak near 0.2 and a longer tail to the right. Nearly all the draws are below 0.6, far to the left of the dashed vertical line at 1.](bayesian-examples_files/figure-html/jags-survival-plot-1.png)](bayesian-examples_files/figure-html/jags-survival-plot-1.png "Figure 5.1: A histogram of 20,000 draws of the hazard ratio. It has 50 bars, rather than the default 30, so that the shape of the narrow peak shows. The dashed line marks a hazard ratio of 1: no effect.")
> >
> > Figure 5.1: A [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) of 20,000 draws of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio). It has 50 bars, rather than the default 30, so that the shape of the narrow peak shows. The dashed line marks a hazard ratio of 1: no effect.
>
> - **[Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate):** the [posterior mean](https://morrison-lab.github.io/sds/constructing-estimators.html#def-posterior-mean) is 0.23, with a 95% [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) from 0.09 to 0.45.
> - **[Maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle):** [Theorem: The estimated hazard of an exponential distribution is events divided by follow-up time](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp) divides the number of relapses by the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the weeks. The hazard is 9/359 with the drug and 21/182 with the placebo. The first divided by the second is 0.22.

# 6 Random effects

A [random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re) already treats the group effects as [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable). A [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) analysis also puts [priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) on the overall mean and on the [variance components](../chapters/intro-multilevel-models.llms.md#def-variance-components). JAGS then draws all of these unknowns together with the group effects [\[1, Sec. 14.6\]](#ref-dobson4e). So the uncertainty about the variance components carries over to the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for every group. Such a model is an example of a [hierarchical model](https://morrison-lab.github.io/sds/bayesian-inference.html#def-hierarchical-model).

> **NOTE:**
>
> **Example 6.1 (Batches of dyestuff, fitted with JAGS)**
>
> [Example: Batches of dyestuff](../chapters/intro-multilevel-models.llms.md#exm-dyestuff) has the yields of 30 preparations from six batches of a product. We fit the [one-way random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re) $Y_{ij} = \mu+ \alpha_i + \epsilon_{ij}$ again. The JAGS model names the mean of batch $i$, $\mu+ \alpha_i$, `batch_mean[i]`. The [priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) are uniform:
>
> - from 0 to 5,000 grams for the overall mean $\mu$,
> - from 0 to 1,000 grams for each of the two [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) $\sigma_\alpha$ and $\sigma$.
>
> Show R code
>
> ``` downlit
> dyestuff_model <- "
> model {
>   for (k in 1:n_yields) {
>     yield[k] ~ dnorm(batch_mean[batch[k]], 1 / sd_within^2)
>   }
>   for (i in 1:n_batches) {
>     batch_mean[i] ~ dnorm(overall_mean, 1 / sd_between^2)
>   }
>   overall_mean ~ dunif(0, 5000)
>   sd_between ~ dunif(0, 1000)
>   sd_within ~ dunif(0, 1000)
> }
> "
> dyestuff <- lme4::Dyestuff
> batch_numbers <- as.integer(dyestuff$Batch)
> n_yields <- nrow(dyestuff)
> dyestuff_data <- list(
>   yield = dyestuff$Yield,
>   batch = batch_numbers,
>   n_yields = n_yields,
>   n_batches = 6
> )
> dyestuff_file <- textConnection(dyestuff_model)
> # Uses `chain_seeds`, made in _exm-bayes-proportion.qmd.
> # nolint start: object_usage_linter.
> dyestuff_fit <- rjags::jags.model(
>   file = dyestuff_file,
>   data = dyestuff_data,
>   inits = chain_seeds,
>   n.chains = 2,
>   quiet = TRUE
> )
> # nolint end
> stats::update(
>   object = dyestuff_fit,
>   n.iter = 2000,
>   progress.bar = "none"
> )
> dyestuff_names <- c(
>   "overall_mean", "sd_between", "sd_within", "batch_mean"
> )
> dyestuff_draws <- rjags::coda.samples(
>   model = dyestuff_fit,
>   variable.names = dyestuff_names,
>   n.iter = 20000,
>   progress.bar = "none"
> )
> dyestuff_psrf <- coda::gelman.diag(
>   x = dyestuff_draws,
>   multivariate = FALSE
> )
> max(dyestuff_psrf$psrf)
> #> [1] 1.00477
> ```
>
> Even the largest [potential scale reduction factor](../chapters/mcmc-diagnostics.llms.md#def-psrf) is close to 1. [Table 6.1](#tbl-bayes-random-effects) compares the draws of the two [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) with the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that `lmer()` finds by [restricted maximum likelihood](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dyestuff_summary <- dyestuff_draws |>
> >   as.matrix() |>
> >   tibble::as_tibble() |>
> >   tidyr::pivot_longer(
> >     cols = dplyr::everything(),
> >     names_to = "quantity",
> >     values_to = "draw"
> >   ) |>
> >   dplyr::summarize(
> >     posterior_mean = mean(draw),
> >     posterior_median = stats::median(draw),
> >     lower = stats::quantile(draw, 0.025),
> >     upper = stats::quantile(draw, 0.975),
> >     .by = quantity
> >   )
> > dyestuff_reml <- lme4::lmer(
> >   formula = Yield ~ 1 + (1 | Batch),
> >   data = dyestuff
> > )
> > converged <- is.null(dyestuff_reml@optinfo$conv$lme4$code)
> > stopifnot(converged)
> > reml_table <- lme4::VarCorr(dyestuff_reml) |>
> >   as.data.frame()
> > sd_rows <- tibble::tribble(
> >   ~quantity, ~label, ~grp,
> >   "sd_between", "Between batches", "Batch",
> >   "sd_within", "Within a batch", "Residual"
> > )
> > sd_summary <- sd_rows |>
> >   dplyr::left_join(
> >     dyestuff_summary,
> >     by = "quantity",
> >     relationship = "one-to-one"
> >   ) |>
> >   dplyr::left_join(
> >     reml_table,
> >     by = "grp",
> >     relationship = "one-to-one"
> >   )
> > sd_summary |>
> >   dplyr::select(
> >     `Standard deviation (grams)` = label,
> >     `Posterior mean` = posterior_mean,
> >     `Posterior median` = posterior_median,
> >     `Lower 95% limit` = lower,
> >     `Upper 95% limit` = upper,
> >     `Restricted maximum likelihood` = sdcor
> >   ) |>
> >   knitr::kable(digits = 0)
> > ```
> >
> > | Standard deviation (grams) | Posterior mean | Posterior median | Lower 95% limit | Upper 95% limit | Restricted maximum likelihood |
> > |:---|---:|---:|---:|---:|---:|
> > | Between batches | 58 | 50 | 13 | 151 | 42 |
> > | Within a batch | 53 | 52 | 40 | 73 | 50 |
> >
> > Table 6.1: [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) and [restricted maximum likelihood](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of dyestuff yields.
>
> The [credible interval](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval) between batches is wide, because six batches say little about how much batches vary. Restricted maximum likelihood gives one number and hides this uncertainty.
>
> [Figure 6.1](#fig-bayes-random-effects) shows the mean of each batch. The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of batch B is already near the overall mean. In every other batch, the [posterior mean](https://morrison-lab.github.io/sds/constructing-estimators.html#def-posterior-mean) is between the sample mean and the overall mean. This pull toward the overall mean is the [shrinkage](../chapters/intro-multilevel-models.llms.md#def-shrinkage) of a [random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sample_means <- dyestuff |>
> >   dplyr::summarize(
> >     sample_mean = mean(Yield),
> >     .by = Batch
> >   )
> > batch_rows <- sample_means |>
> >   dplyr::mutate(
> >     quantity = paste0("batch_mean[", as.integer(Batch), "]")
> >   )
> > batch_summary <- batch_rows |>
> >   dplyr::left_join(
> >     dyestuff_summary,
> >     by = "quantity",
> >     relationship = "one-to-one"
> >   )
> > overall_row <- dyestuff_summary |>
> >   dplyr::filter(quantity == "overall_mean")
> > yield_label <- "Mean yield (grams of standard color)"
> > batch_label <- "Batch"
> > batch_summary |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(y = Batch) +
> >   ggplot2::geom_vline(
> >     xintercept = overall_row$posterior_mean,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(
> >       x = lower,
> >       xend = upper,
> >       yend = Batch
> >     ),
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::geom_point(
> >     ggplot2::aes(x = posterior_mean),
> >     colour = "#0072B2",
> >     size = 3
> >   ) +
> >   ggplot2::geom_point(
> >     ggplot2::aes(x = sample_mean),
> >     shape = "circle open",
> >     size = 3
> >   ) +
> >   ggplot2::labs(
> >     x = yield_label,
> >     y = batch_label
> >   )
> > ```
> >
> > [![Six rows, one for each batch, with a vertical dashed line at the overall mean near 1530 grams. In each row the filled dot of the posterior mean is nearer the line than the open dot of the sample mean, or level with it. Each filled dot sits on a horizontal 95% interval 80 to 110 grams wide.](bayesian-examples_files/figure-html/jags-random-effects-plot-1.png)](bayesian-examples_files/figure-html/jags-random-effects-plot-1.png "Figure 6.1: Estimates of the mean yield of each of the six batches. Open dots are sample means. Filled dots are posterior means, with 95% credible intervals. The dashed line is the posterior mean of \mu.")
> >
> > Figure 6.1: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the mean yield of each of the six batches. Open dots are [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). Filled dots are [posterior means](https://morrison-lab.github.io/sds/constructing-estimators.html#def-posterior-mean), with 95% [credible intervals](https://morrison-lab.github.io/sds/bayesian-inference.html#def-credible-interval). The dashed line is the posterior mean of $\mu$.

Back to top

## References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

M. Plummer, “JAGS: A program for analysis of Bayesian graphical models using Gibbs sampling,” in *Proceedings of the 3rd international workshop on distributed statistical computing*, 2003. Available: <https://www.r-project.org/conferences/DSC-2003/Proceedings/Plummer.pdf>

\[3\]

B. Carpenter *et al.*, “Stan: A probabilistic programming language,” *Journal of Statistical Software*, vol. 76, no. 1, pp. 1–32, 2017, doi: [10.18637/jss.v076.i01](https://doi.org/10.18637/jss.v076.i01).

\[4\]

M. Plummer, *JAGS version 4.3.0 user manual*. 2017. Available: <https://sourceforge.net/projects/mcmc-jags/files/Manuals/4.x/>

\[5\]

M. D. Hoffman and A. Gelman, “The No-U-Turn sampler: Adaptively setting path lengths in Hamiltonian Monte Carlo.” 2011. doi: [10.48550/arXiv.1111.4246](https://doi.org/10.48550/arXiv.1111.4246).

\[6\]

Stan Development Team, *Stan user’s guide*. 2026. Available: <https://mc-stan.org/docs/stan-users-guide/>

\[7\]

N. Umlauf, N. Klein, T. Simon, and A. Zeileis, “bamlss: A Lego toolbox for flexible Bayesian regression (and beyond),” *Journal of Statistical Software*, vol. 100, no. 4, pp. 1–53, 2021, doi: [10.18637/jss.v100.i04](https://doi.org/10.18637/jss.v100.i04).

\[8\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.
