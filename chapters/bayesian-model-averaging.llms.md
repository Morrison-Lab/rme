# Bayesian Model Averaging

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 15:59:26 (UTC)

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

Several candidate models can fit the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) about equally well. Choosing one “best” model then hides the uncertainty about which model is right. [Bayesian model averaging](#def-bma) keeps that uncertainty. It [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) the inferences of the candidate models and weights each model by its [posterior probability](#def-posterior-model-probability) [\[1, Sec. 14.8, pp. 338–339\]](#ref-dobson4e).

This page starts with the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a model. It then averages over models. The methods on the [Predictor Selection](../chapters/predictor-selection.llms.md) page choose a single model instead.

# 1 The probability of a model

> **NOTE:**
>
> **Definition 1.1 (Posterior model probability)**
>
> Let $M_1, \ldots, M_K$ be candidate models, with [prior probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-prior-probability) ${\mathbb{p}\mathopen{}\left(M_k\right)\mathclose{}}$ that add up to 1. Let ${{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid M_k\right)\mathclose{}}}$ be the [marginal likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood) of the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ under model $M_k$. The **posterior model probability** of $M_k$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of that model given the data [\[1, Sec. 14.8, p. 339\]](#ref-dobson4e):
>
> $${{\mathbb{p}\mathopen{}\left(M_k \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}} \stackrel{\text{def}}{=}
> \frac{{{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid M_k\right)\mathclose{}}} \, {\mathbb{p}\mathopen{}\left(M_k\right)\mathclose{}}}{\sum_{l=1}^{K} {{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid M_l\right)\mathclose{}}} \, {\mathbb{p}\mathopen{}\left(M_l\right)\mathclose{}}}.
> \tag{1.1}$$

> **NOTE:**
>
> **Example 1.1 (Two models for a proportion)**
>
> We use the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [the Beta-Bernoulli example](https://morrison-lab.github.io/sds/bayesian-inference.html#exm-beta-bernoulli):
>
> Show R code
>
> ``` downlit
> bernoulli_data <- tibble::tibble(
>   successes = 55,
>   failures = 36
> )
> bernoulli_data
> ```
>
> Let $\pi$ be the success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). We compare two models:
>
> - *Model* $M_1$ fixes the success probability at 0.5.
> - *Model* $M_2$ gives the success probability a [uniform prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-flat-prior).
>
> Model $M_1$ has no unknown [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), so its [marginal likelihood](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood) is the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of 0.5. The marginal likelihood of $M_2$ is the average of the likelihood over the [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior), which is a value of the [Beta function](https://morrison-lab.github.io/pds/beta-distribution.html#def-beta-function):
>
> $$\begin{aligned}
> {{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid M_1\right)\mathclose{}}} &= 0.5^{91} \\
> {{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid M_2\right)\mathclose{}}} &= \int_0^1 \pi^{55} \mathopen{}\left(1 - \pi\right)\mathclose{}^{36} d\pi\\
> &= B(56, 37)
> \end{aligned}
> \tag{1.2}$$
>
> Give each model the [prior probability](https://morrison-lab.github.io/pds/probability-basics.html#def-prior-probability) 0.5.
>
> Show R code
>
> ``` downlit
> fixed_likelihood <- 0.5^(
>   bernoulli_data$successes + bernoulli_data$failures
> )
> average_likelihood <- beta(
>   a = bernoulli_data$successes + 1,
>   b = bernoulli_data$failures + 1
> )
> likelihood_total <- fixed_likelihood + average_likelihood
> model_names <- c("M1: fixed at 0.5", "M2: uniform prior")
> marginal_likelihoods <- c(fixed_likelihood, average_likelihood)
> two_models <- tibble::tibble(
>   model = model_names,
>   marginal_likelihood = marginal_likelihoods,
>   posterior_probability = marginal_likelihood / likelihood_total
> )
> two_models
> ```
>
> The equal prior probabilities cancel, so the marginal likelihoods alone set the [posterior probabilities](#def-posterior-model-probability). Model $M_1$ ends slightly ahead, at 0.515. [Figure 1.1](#fig-two-models) shows the reason. The likelihood near the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) share of successes is much larger than at 0.5. Model $M_2$ also spreads its prior over values that fit badly. Those values pull its average down.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > success_label <- "Success probability"
> > ratio_label <- "Likelihood relative to 0.5"
> > success_grid <- seq(0, 1, by = 0.002)
> > likelihood_curve <- tibble::tibble(
> >   success = success_grid,
> >   likelihood = success^n_successes * (1 - success)^n_failures,
> >   relative = likelihood / fixed_likelihood
> > )
> > fixed_point <- tibble::tibble(
> >   success = 0.5,
> >   relative = 1
> > )
> > likelihood_curve |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = success,
> >     y = relative
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_hline(
> >     yintercept = average_ratio,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_point(
> >     data = fixed_point,
> >     size = 2.5
> >   ) +
> >   ggplot2::labs(
> >     x = success_label,
> >     y = ratio_label
> >   )
> > ```
> >
> > [![A bell-shaped curve of the relative likelihood against the success probability. It is near 0 below 0.4 and above 0.8 and peaks at about 7.4 near 0.6. A dashed horizontal line at 0.94 marks its average, just below the height 1 of a dot at the success probability 0.5.](bayesian-model-averaging_files/figure-revealjs/two-models-plot-1.png)](bayesian-model-averaging_files/figure-revealjs/two-models-plot-1.png "Figure 1.1: The likelihood of each success probability, divided by the likelihood of 0.5. The dot is model M_1. The dashed line is the average height of the curve, which is model M_2.")
> >
> > Figure 1.1: The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of each success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), divided by the likelihood of 0.5. The dot is model $M_1$. The dashed line is the average height of the curve, which is model $M_2$.

# 2 Model probabilities from the BIC

Most [marginal likelihoods](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood) are hard to compute. The [Bayesian information criterion (BIC)](https://morrison-lab.github.io/sds/model-validation.html#def-bic) gives a way around that work. When the models have equal [prior probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-prior-probability), a large-sample approximation to the [posterior model probability](#def-posterior-model-probability) is [\[1, Sec. 14.8, p. 340\]](#ref-dobson4e), [\[2\]](#ref-schwarz1978estimating)

$${{\mathbb{p}\mathopen{}\left(M_k \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}} \approx
\frac{{\operatorname{exp}\mathopen{}\left\{-\frac{1}{2} \operatorname{BIC}_k\right\}\mathclose{}}}{\sum_{l=1}^{K} {\operatorname{exp}\mathopen{}\left\{-\frac{1}{2} \operatorname{BIC}_l\right\}\mathclose{}}}.
\tag{2.1}$$

Here $\operatorname{BIC}_k$ is the criterion of model $M_k$, one of the $K$ candidates. The code of [Example 2.1](#exm-bic-weights) subtracts the smallest BIC from every BIC first. Doing so divides the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) by the same number, and it keeps the [exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) from rounding to 0.

> **NOTE:**
>
> **Example 2.1 (Eight models for the carbohydrate data)** The `carbohydrate` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) records 20 men with diabetes [\[1, Sec. 6.3.1, Table 6.3\]](#ref-dobson4e). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the percentage of their calories that came from complex carbohydrates. The three [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) are age, body weight relative to the ideal, and the percentage of calories from protein. Each covariate can be in the model or not, which makes eight [linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form).
>
> Show R code
>
> ``` downlit
> model_terms <- c(
>   "1", "age", "weight", "protein",
>   "age + weight", "age + protein", "weight + protein",
>   "age + weight + protein"
> )
> model_formulas <- paste("carbohydrate ~", model_terms)
> model_fits <- purrr::map(
>   .x = model_formulas,
>   .f = \(formula_text) {
>     stats::lm(
>       formula = formula_text,
>       data = dobson::carbohydrate
>     )
>   }
> )
> bic_values <- purrr::map_dbl(
>   .x = model_fits,
>   .f = stats::BIC
> )
> bic_gaps <- bic_values - min(bic_values)
> bic_terms <- exp(-bic_gaps / 2)
> bic_table <- tibble::tibble(
>   model = model_terms,
>   bic = bic_values,
>   weight = bic_terms / sum(bic_terms)
> )
> bic_table
> ```
>
> The model named `1` has no covariates. The model with weight and protein has the largest weight, 0.57. The model that adds age has 0.24. Choosing the first model alone would ignore the other 0.43 of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). With only 20 men, the approximation in [Equation 2.1](#eq-bic-weights) is rough. [Figure 2.1](#fig-bic-weights) shows all eight weights.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > weight_label <- "Approximate posterior model probability"
> > ranked_models |>
> >   dplyr::mutate(
> >     model = dplyr::if_else(
> >       condition = model == "1",
> >       true = "(no covariates)",
> >       false = model
> >     )
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = weight,
> >     y = stats::reorder(model, weight)
> >   ) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::labs(
> >     x = weight_label,
> >     y = NULL
> >   )
> > ```
> >
> > [![Eight horizontal bars, one for each model, from the largest weight at the top to the smallest at the bottom. The model with weight and protein is at 0.57 and the model with all three covariates at 0.24. The other six bars are all below 0.1.](bayesian-model-averaging_files/figure-revealjs/bma-weights-plot-1.png)](bayesian-model-averaging_files/figure-revealjs/bma-weights-plot-1.png "Figure 2.1: The approximate posterior model probabilities of the eight models.")
> >
> > Figure 2.1: The approximate [posterior model probabilities](#def-posterior-model-probability) of the eight models.

# 3 Averaging over models

> **NOTE:**
>
> **Definition 3.1 (Bayesian model averaging)**
>
> Let $M_1, \ldots, M_K$ be candidate models, and let $\Delta$ be a quantity that has the same meaning in every one of them. **Bayesian model averaging** is the use of the [posterior distribution](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) of $\Delta$ averaged over the models, with the [posterior model probabilities](#def-posterior-model-probability) as weights [\[1, Sec. 14.8, p. 339\]](#ref-dobson4e):
>
> $${{\mathbb{p}\mathopen{}\left(\Delta \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}} \stackrel{\text{def}}{=}\sum_{k=1}^{K} {{\mathbb{p}\mathopen{}\left(\Delta \mid M_k, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}} \, {{\mathbb{p}\mathopen{}\left(M_k \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}.
> \tag{3.1}$$
>
> Source: Wikipedia contributors [\[3\]](#ref-wikipedia_bayesian_model_averaging).

> **NOTE:**
>
> **Example 3.1 (Averaging the expected carbohydrate intake over eight models)**
>
> We continue [Example 2.1](#exm-bic-weights). Take one man at his ideal weight:
>
> Show R code
>
> ``` downlit
> new_man <- tibble::tibble(
>   age = 40,
>   weight = 100,
>   protein = 15
> )
> new_man
> ```
>
> Let $\Delta$ be the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) carbohydrate percentage of men like him. Every one of the eight models has a value for it. A [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) would be a poor choice, because its meaning depends on the other [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in the model.
>
> Give the coefficients and the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) [flat priors](https://morrison-lab.github.io/sds/bayesian-inference.html#def-flat-prior). In each model, the [posterior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) of $\Delta$ is then a [Student’s t distribution](https://morrison-lab.github.io/sds/inference.html#def-t-dist). It is centered at the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) and scaled by the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE).
>
> Show R code
>
> ``` downlit
> model_estimates <- model_fits |>
>   purrr::map(\(fit) {
>     prediction <- stats::predict(
>       object = fit,
>       newdata = new_man,
>       se.fit = TRUE
>     )
>     tibble::tibble(
>       estimate = prediction$fit,
>       std_error = prediction$se.fit,
>       df = prediction$df
>     )
>   }) |>
>   purrr::list_rbind() |>
>   dplyr::bind_cols(bic_table) |>
>   dplyr::mutate(
>     variance = std_error^2 * df / (df - 2),
>     second_moment = variance + estimate^2
>   )
> averaged <- model_estimates |>
>   dplyr::summarize(
>     posterior_mean = sum(weight * estimate),
>     mean_square = sum(weight * second_moment),
>     posterior_sd = sqrt(mean_square - posterior_mean^2)
>   )
> averaged |>
>   dplyr::select(posterior_mean, posterior_sd)
> ```
>
> The eight [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) run from 36.2 to 39.9. The averaged [posterior mean](https://morrison-lab.github.io/sds/constructing-estimators.html#def-posterior-mean) is 38.3, the same to one decimal place as in the model with weight and protein. The averaged standard deviation is 1.99, against 1.76 in that model. It is larger because it includes the uncertainty about the model. [Figure 3.1](#fig-bma-density) shows the averaged posterior and the eight parts that add up to it.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > intake_label <- "Expected percentage of calories from carbohydrates"
> > density_label <- "Density"
> > intake_values <- seq(30, 48, by = 0.05)
> > intake_grid <- tibble::tibble(intake = intake_values)
> > density_parts <- model_estimates |>
> >   tidyr::expand_grid(intake_grid) |>
> >   dplyr::mutate(
> >     standardized = (intake - estimate) / std_error,
> >     part = weight * stats::dt(standardized, df = df) / std_error
> >   )
> > density_total <- density_parts |>
> >   dplyr::summarize(
> >     total = sum(part),
> >     .by = intake
> >   )
> > density_parts |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = intake) +
> >   ggplot2::geom_line(
> >     ggplot2::aes(
> >       y = part,
> >       group = model
> >     ),
> >     colour = "#0072B2"
> >   ) +
> >   ggplot2::geom_line(
> >     data = density_total,
> >     mapping = ggplot2::aes(y = total),
> >     linewidth = 1
> >   ) +
> >   ggplot2::labs(
> >     x = intake_label,
> >     y = density_label
> >   )
> > ```
> >
> > [![One tall black bell-shaped curve centered near 38 and eight blue curves below it. The tallest blue curve has about two thirds of the height of the black one. Its center is almost the same. The second tallest is centered a little to the right, at about 39. The other six stay close to the axis.](bayesian-model-averaging_files/figure-revealjs/bma-density-plot-1.png)](bayesian-model-averaging_files/figure-revealjs/bma-density-plot-1.png "Figure 3.1: The averaged posterior density (thick black) and its eight parts (blue). Each part is the posterior density in one model times the weight of that model.")
> >
> > Figure 3.1: The averaged [posterior density](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) (thick black) and its eight parts (blue). Each part is the posterior density in one model times the weight of that model.

# 4 Inclusion probabilities of the covariates

> **NOTE:**
>
> **Definition 4.1 (Posterior inclusion probability)**
>
> Let each of the candidate models $M_1, \ldots, M_K$ include its own set of [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). The **posterior inclusion probability** of the covariate $x_j$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [posterior model probabilities](#def-posterior-model-probability) of the models that include it [\[1, Sec. 14.8.2, p. 341\]](#ref-dobson4e):
>
> $$\text{PIP}_j \stackrel{\text{def}}{=}\sum_{k:\, x_j \in M_k} {{\mathbb{p}\mathopen{}\left(M_k \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\right)\mathclose{}}}.
> \tag{4.1}$$

> **NOTE:**
>
> **Example 4.1 (Inclusion probabilities for age, weight, and protein)** Each [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is in four of the eight models of [Example 2.1](#exm-bic-weights). Its [posterior inclusion probability](#def-pip) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of their weights:
>
> Show R code
>
> ``` downlit
> covariate_names <- c("age", "weight", "protein")
> inclusion <- tibble::tibble(covariate = covariate_names) |>
>   tidyr::expand_grid(bic_table) |>
>   dplyr::filter(
>     stringr::str_detect(
>       string = model,
>       pattern = covariate
>     )
>   ) |>
>   dplyr::summarize(
>     models = dplyr::n(),
>     probability = sum(weight),
>     .by = covariate
>   )
> inclusion
> ```
>
> Each covariate starts at 0.5, because it is in four of eight equally likely models. The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) raise the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) for weight and for protein. They reduce it for age, as [Figure 4.1](#fig-inclusion) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > inclusion_label <- "Posterior inclusion probability"
> > inclusion |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = probability,
> >     y = stats::reorder(covariate, probability)
> >   ) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::geom_vline(
> >     xintercept = 0.5,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::labs(
> >     x = inclusion_label,
> >     y = NULL
> >   )
> > ```
> >
> > [![Three horizontal bars with a dashed line at 0.5. The bars for protein, at 0.91, and weight, at 0.86, go past the line. The bar for age stops at 0.28.](bayesian-model-averaging_files/figure-revealjs/bma-inclusion-plot-1.png)](bayesian-model-averaging_files/figure-revealjs/bma-inclusion-plot-1.png "Figure 4.1: The posterior inclusion probabilities of the three covariates. The dashed line is the prior value, 0.5.")
> >
> > Figure 4.1: The [posterior inclusion probabilities](#def-pip) of the three [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). The dashed line is the [prior](https://morrison-lab.github.io/sds/bayesian-inference.html#def-prior) value, 0.5.

# 5 Further reading

- Chapter 7 of [*An Introduction to Bayesian Thinking*](https://statswithr.github.io/book/bayesian-model-choice.html), by Merlise Clyde and others, covers the [Bayesian information criterion](https://morrison-lab.github.io/sds/model-validation.html#def-bic). It also covers model uncertainty, with [model averaging](#def-bma) in R.

Back to top

## References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

G. Schwarz, “Estimating the dimension of a model,” *The Annals of Statistics*, vol. 6, no. 2, pp. 461–464, 1978, Available: <https://doi.org/10.1214/aos/1176344136>

\[3\]

Wikipedia contributors, “Bayesian model averaging, in Ensemble learning — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Ensemble_learning#Bayesian_model_averaging>
