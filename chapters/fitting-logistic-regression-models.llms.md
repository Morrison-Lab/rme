# Fitting Logistic Regression Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 7:13:17 (UTC)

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

[Maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) gives [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression). Those estimates lead to [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the coefficients, the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), and the [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR).

> **NOTE:**
>
> From the [Models for Binary Outcomes](../chapters/logistic-regression.llms.md) chapter:
>
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and how to interpret its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)
> - [odds ratios in logistic regression models](../chapters/logistic-regression.llms.md#thm-logistic-OR)
> - [derivatives of logistic regression functions](../chapters/logistic-regression.llms.md#derivatives-of-logistic-regression-functions)

# 1 Estimating logistic regression models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Logistic Regression and Likelihood*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-01.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2%20Logistic%20Regression%20and%20Likelihood.pdf)) covers [maximum likelihood estimation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) for [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance), and comparing models with [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [deviance tests](../chapters/multiple-logistic-regression.llms.md#def-deviance-test) [\[1\]](#ref-rocke2021epi204).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Maximum Likelihood, clearly explained!!!*](https://www.youtube.com/watch?v=XepXtl9YKwc) introduces the idea of maximum likelihood estimation [\[2\]](#ref-starmer-statquest).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Logistic Regression Details Pt 2: Maximum Likelihood*](https://www.youtube.com/watch?v=BfKanl1aSG0) shows how maximum likelihood estimation fits a logistic regression curve [\[2\]](#ref-starmer-statquest).

## 1.1 Model

We estimate the coefficients $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), which has three parts:

- $Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Bernoulli}({\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i\right)\mathclose{}})$
- ${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{expit}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$
- $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$

## 1.2 Likelihood function

> **NOTE:**
>
> **Exercise 1.1** Compute and graph the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) for the `beetles` data model:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(glmx)
> > library(dplyr)
> > data(BeetleMortality)
> > beetles <- BeetleMortality |>
> >   mutate(
> >     pct = died / n,
> >     survived = n - died,
> >     dose_c = dose - mean(dose)
> >   )
> > beetles_long <-
> >   beetles |>
> >   reframe(
> >     .by = everything(),
> >     outcome = c(
> >       rep(1, times = died),
> >       rep(0, times = survived)
> >     )
> >   )
> > beetles
> > ```
> >
> > Table 1.1: Mortality rates of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [\[3\]](#ref-bliss1935beetles)
>
> Show R code
>
> ``` downlit
> beetles_glm <-
>   beetles |>
>   glm(
>     formula = cbind(died, survived) ~ dose,
>     family = "binomial"
>   )
> equatiomatic::extract_eq(beetles_glm)
> ```
>
> $$\log\left[ \frac { P( \operatorname{died} = \operatorname{60} ) }{ 1 - P( \operatorname{died} = \operatorname{60} ) } \right] = \alpha + \beta_{1}(\operatorname{dose})$$
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetles_glm |>
> >   parameters::parameters() |>
> >   parameters::print_md()
> > ```
> >
> > | Parameter   | Log-Odds |  SE  |      95% CI      |   z    |    p    |
> > |:------------|:--------:|:----:|:----------------:|:------:|:-------:|
> > | (Intercept) |  -60.72  | 5.18 | (-71.44, -51.08) | -11.72 | \< .001 |
> > | dose        |  34.27   | 2.91 |  (28.85, 40.30)  | 11.77  | \< .001 |
> >
> > Table 1.2: Fitted [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for `beetles` data

> **NOTE:**
>
> *Solution 1.1* (Likelihood of the `beetles` data). `lik_beetles()` multiplies the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) contributions of the dose groups at each pair of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Its `x` [argument](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument) holds the doses, so that a later solution can pass centered doses to it:
>
> Show R code
>
> ``` downlit
> lik_beetles <- function(beta_0, beta_1, x = beetles$dose) {
>   purrr::map2_dbl(beta_0, beta_1, function(b0, b1) {
>     pi <- plogis(b0 + b1 * x)
>     prod(pi^beetles$died * (1 - pi)^beetles$survived)
>   })
> }
> ```
>
> Two more [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) make a grid of coefficients around the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) and draw a function of the coefficients over that grid:
>
> Show R code
>
> ``` downlit
> library(ggplot2)
>
> # Every pair of 25 intercepts and 25 slopes from a model's confidence intervals
> coef_grid <- function(model, level, n_points = 25) {
>   ranges <- confint.default(model, level = level)
>   tidyr::expand_grid(
>     beta_0 = seq(ranges[1, 1], ranges[1, 2], length.out = n_points),
>     beta_1 = seq(ranges[2, 1], ranges[2, 2], length.out = n_points)
>   )
> }
>
> # plotly draws a surface from a matrix with one row for each slope
> surface_matrix <- function(grid, value) {
>   matrix(grid[[value]], nrow = n_distinct(grid$beta_1))
> }
>
> # Axis titles, and a first view that keeps the whole box in the frame
> coef_scene <- function(title) {
>   list(
>     xaxis = list(title = "intercept"),
>     yaxis = list(title = "slope"),
>     zaxis = list(title = title),
>     camera = list(
>       eye = list(x = 0.9, y = -2, z = 0.9),
>       center = list(x = 0, y = 0, z = -0.2)
>     )
>   )
> }
>
> # A surface that the reader can rotate
> plot_coef_surface <- function(grid, model, value, title) {
>   plotly::plot_ly(x = unique(grid$beta_0), y = unique(grid$beta_1)) |>
>     plotly::add_surface(
>       z = surface_matrix(grid, value),
>       colorscale = "Viridis",
>       colorbar = list(title = title)
>     ) |>
>     plotly::add_markers(
>       x = coef(model)[[1]],
>       y = coef(model)[[2]],
>       z = max(grid[[value]]),
>       marker = list(color = "black", size = 5),
>       name = "estimate",
>       showlegend = FALSE
>     ) |>
>     plotly::layout(scene = c(coef_scene(title), aspectmode = "cube"))
> }
>
> # The same function as contours, for the PDF
> plot_coef_contours <- function(grid, model, value, title) {
>   mle <- tibble(beta_0 = coef(model)[[1]], beta_1 = coef(model)[[2]])
>   ggplot(grid) +
>     aes(x = beta_0, y = beta_1) +
>     geom_contour_filled(aes(z = .data[[value]])) +
>     geom_point(data = mle, size = 3) +
>     labs(x = "intercept", y = "slope", fill = title) +
>     theme(legend.key.height = unit(0.4, "cm"))
> }
>
> plot_coef <- if (knitr::is_html_output()) {
>   plot_coef_surface
> } else {
>   plot_coef_contours
> }
> ```
>
> In [Figure 1.1](#fig-beetles-likelihood), the likelihood forms a ridge. A steeper [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) fits almost as well when the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is smaller to match, since every dose in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is far from 0. The ridge is narrow compared with the 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) of the coefficients, and a 25 by 25 grid that covered them would have only a few places on the ridge. So the figure covers the 5% confidence intervals instead. The small bumps along the top of the ridge come from the grid, not from the likelihood.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetles_glm |>
> >   coef_grid(level = 0.05) |>
> >   mutate(lik = lik_beetles(beta_0, beta_1)) |>
> >   plot_coef(beetles_glm, "lik", "likelihood")
> > ```
> >
> > Figure 1.1: [Likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as a function of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black

## 1.3 Log-likelihood function

> **NOTE:**
>
> **Lemma 1.1 (Per-observation log-likelihood component)** Let $\pi_i$ be the [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, let $\omega_i$ be its [odds](../chapters/binary-outcome-associations.llms.md#def-odds), and let $\eta_i$ be its [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds). The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) component of that observation is its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) times its log-odds, minus the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of one plus its odds:
>
> $$\ell_i(\pi_i) = y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}} \tag{1.1}$$

> **NOTE:**
>
> *Proof*. Using [log-odds as a function of probability](../chapters/binary-outcome-associations.llms.md#thm-logodds-pi) and [one plus odds in terms of non-event probability](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent):
>
> $$\begin{aligned}
> {{\color{red}{\ell_i}}}(\pi_i)
>    &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathcal{L}_i(\pi_i)\right\}\mathclose{}}
> \\ &\quad \text{(definition of the log-likelihood component)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\pi_i^{y_i}(1-\pi_i)^{1-y_i}\right\}\mathclose{}}
> \\ &\quad \text{(Bernoulli likelihood)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\pi_i^{y_i}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{(1-\pi_i)^{1-y_i}\right\}\mathclose{}}
> \\ &\quad \text{(log of a product is the sum of the logs)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + (1 - y_i) {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(log of a power, twice)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + 1 \cdot{\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}} - y_i \cdot{\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(distribute } (1-y_i) \text{)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}} - y_i {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(multiplicative identity: } 1 \cdot{\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}} \text{)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} - y_i {\operatorname{log}\mathopen{}\left\{{{\color{teal}{1-\pi_i}}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(commute the addition)}
> \\ &= y_i \mathopen{}\left({\operatorname{log}\mathopen{}\left\{{{\color{red}{\pi_i}}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{\color{teal}{1-\pi_i}}}\right\}\mathclose{}}\right)\mathclose{} + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(factor out } y_i \text{)}
> \\ &= y_i {\operatorname{log}\mathopen{}\left\{\frac{{{\color{red}{\pi_i}}}}{{{\color{teal}{1-\pi_i}}}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(difference of logs is the log of the quotient)}
> \\ &= y_i \operatorname{logit}(\pi_i) + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(log-odds identity: } \operatorname{logit}(\pi) = {\operatorname{log}\mathopen{}\left\{\pi/(1-\pi)\right\}\mathclose{}} \text{)}
> \\ &= y_i \eta_i + {\operatorname{log}\mathopen{}\left\{1-\pi_i\right\}\mathclose{}}
> \\ &\quad \text{(definition: } \eta_i \stackrel{\text{def}}{=}\operatorname{logit}(\pi_i) \text{)}
> \\ &= y_i \eta_i + {\operatorname{log}\mathopen{}\left\{{\mathopen{}\left(1+\omega_i\right)\mathclose{}}^{-1}\right\}\mathclose{}}
> \\ &\quad \text{(non-event probability: } 1-\pi_i = {\mathopen{}\left(1+\omega_i\right)\mathclose{}}^{-1} \text{)}
> \\ &= y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}}
> \\ &\quad \text{(log of a reciprocal)}
> \end{aligned}
> \tag{1.2}$$

> **NOTE:**
>
> **Exercise 1.2** Find the [log-likelihood function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) for the general [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression).

> **NOTE:**
>
> *Solution 1.2*. $$\begin{aligned}
> \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}})
>    &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathcal{L}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}) \right\}\mathclose{}}
> && \text{(definition of log-likelihood)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^n\mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, y_i)\right\}\mathclose{}}
> && \text{(likelihood factors, by independence)}
> \\ &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{\mathcal{L}_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, y_i)\right\}\mathclose{}}
> && \text{(log of a product is the sum of the logs)}
> \\ &= \sum_{i=1}^n{{\color{red}{\ell_i}}}(\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i))
> && \text{(definition: } {{\color{red}{\ell_i}}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathcal{L}_i\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.3}$$
>
> Substituting the component from [Lemma 1.1](#lem-logistic-loglik-component):
>
> $$\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}) = \sum_{i=1}^n\mathopen{}\left(y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}}\right)\mathclose{}
> \tag{1.4}$$

> **NOTE:**
>
> **Exercise 1.3** Compute and graph the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) for the `beetles` data.

> **NOTE:**
>
> *Solution 1.3* (Log-likelihood of the `beetles` data). `llik_beetles()` adds up the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) contributions of the dose groups. It has the same [arguments](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument) as `lik_beetles()`:
>
> Show R code
>
> ``` downlit
> llik_beetles <- function(beta_0, beta_1, x = beetles$dose) {
>   purrr::map2_dbl(beta_0, beta_1, function(b0, b1) {
>     eta <- b0 + b1 * x
>     sum(beetles$died * eta - beetles$n * log(1 + exp(eta)))
>   })
> }
> ```
>
> At the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), it agrees with R’s log-likelihood for the model that is [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each beetle:
>
> Show R code
>
> ``` downlit
> beetles_glm_long <- glm(outcome ~ dose, family = binomial, data = beetles_long)
> stopifnot(beetles_glm_long$converged)
> llik_beetles(coef(beetles_glm)[[1]], coef(beetles_glm)[[2]])
> #> [1] -186.235
> logLik(beetles_glm_long)
> #> 'log Lik.' -186.235 (df=2)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetles_glm |>
> >   coef_grid(level = 0.05) |>
> >   mutate(llik = llik_beetles(beta_0, beta_1)) |>
> >   plot_coef(beetles_glm, "llik", "log-likelihood")
> > ```
> >
> > Figure 1.2: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as a function of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black
>
> [Figure 1.2](#fig-beetles-llik) shows the same ridge as [Figure 1.1](#fig-beetles-likelihood).

Subtracting the average dose from `dose` makes the intercept the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death at the average dose. It also moves the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) surface closer to the origin, which makes the surface easier to plot.

Show R code

``` downlit
beetles_glm_grouped_centered <- beetles |>
  glm(
    formula = cbind(died, survived) ~ dose_c,
    family = "binomial"
  )

beetles_glm_ungrouped_centered <- beetles_long |>
  mutate(died = outcome) |>
  glm(
    formula = died ~ dose_c,
    family = "binomial"
  )

equatiomatic::extract_eq(beetles_glm_ungrouped_centered)
```

$$\log\left[ \frac { P( \operatorname{died} = \operatorname{1} ) }{ 1 - P( \operatorname{died} = \operatorname{1} ) } \right] = \alpha + \beta_{1}(\operatorname{dose\_c})$$

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_grouped_centered |>
>   parameters::parameters() |>
>   parameters::print_md()
> ```
>
> | Parameter   | Log-Odds |  SE  |     95% CI     |   z   |    p    |
> |:------------|:--------:|:----:|:--------------:|:-----:|:-------:|
> | (Intercept) |   0.74   | 0.14 |  (0.48, 1.02)  | 5.40  | \< .001 |
> | dose c      |  34.27   | 2.91 | (28.85, 40.30) | 11.77 | \< .001 |
>
> Table 1.3: Fitted [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for `beetles` data, with `dose` centered

With centered doses, [Figure 1.3](#fig-beetles-lik-centered) covers the 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # coef_grid() and plot_coef() come from the chunk beetles-surface-functions
> beetles_glm_grouped_centered |>
>   coef_grid(level = 0.95) |>
>   mutate(lik = lik_beetles(beta_0, beta_1, x = beetles$dose_c)) |>
>   plot_coef(beetles_glm_grouped_centered, "lik", "likelihood")
> ```
>
> Figure 1.3: [Likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as a function of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the centered model, with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # coef_grid() and plot_coef() come from the chunk beetles-surface-functions
> beetles_glm_grouped_centered |>
>   coef_grid(level = 0.95) |>
>   mutate(llik = llik_beetles(beta_0, beta_1, x = beetles$dose_c)) |>
>   plot_coef(beetles_glm_grouped_centered, "llik", "log-likelihood")
> ```
>
> Figure 1.4: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as a function of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the centered model, with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black

[Figure 1.4](#fig-beetles-llik-centered) has its peak at the same [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) as [Figure 1.3](#fig-beetles-lik-centered), since the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) is an increasing function.

## 1.4 Score function

> **NOTE:**
>
> **Lemma 1.2 (Score function decomposes over observations)** If the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), then the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of one score component for each observation:
>
> $$\underbrace{{{\color{brown}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times 1} = \sum_{i=1}^n\underbrace{{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times 1},
> \qquad {{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}} \stackrel{\text{def}}{=}\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \tag{1.5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\color{brown}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
>    &\stackrel{\text{def}}{=}\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(definition of the score function)}
> \\ &=      \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(the log-likelihood decomposes over observations, by independence)}
> \\ &=      \sum_{i=1}^n\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(linearity of differentiation)}
> \\ &=      \sum_{i=1}^n{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
> \\ &\quad \text{(definition of the score component)}
> \end{aligned}
> \tag{1.6}$$

> **NOTE:**
>
> **Lemma 1.3 (Chain rule applied to the score component)** The [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) component of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of its [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta_i$ times its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$, minus the derivative of its [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega_i$ divided by one plus those odds:
>
> $$\underbrace{{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times 1}
> = \underbrace{{{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}}_{(p+1) \times 1} \underbrace{y_i}_{1 \times 1}
> - \underbrace{{{\color{purple}{\frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}}_{(p+1) \times 1} \underbrace{\frac{1}{1+\omega_i}}_{1 \times 1}
> \tag{1.7}$$

> **NOTE:**
>
> *Proof*. Start from [Lemma 1.1](#lem-logistic-loglik-component), and apply the [vector chain rule](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-chain-vec):
>
> $$\begin{aligned}
> {{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
>    &\stackrel{\text{def}}{=}\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(definition of the score component)}
> \\ &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mathopen{}\left(y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(per-observation log-likelihood)}
> \\ &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mathopen{}\left(y_i\eta_i\right)\mathclose{} - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}}
> \\ &\quad \text{(linearity of differentiation)}
> \\ &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\operatorname{log}\mathopen{}\left\{1+\omega_i\right\}\mathclose{}}
> \\ &\quad \text{(constant-factor rule: } y_i \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\ &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - \frac{\partial u_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left(\frac{d }{d u_i}{\operatorname{log}\mathopen{}\left\{u_i\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(vector chain rule, with } u_i \stackrel{\text{def}}{=}1+\omega_i \text{)}
> \\ &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - \frac{\partial u_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \frac{1}{u_i}
> \\ &\quad \text{(derivative of the natural log: } \frac{d }{d u}{\operatorname{log}\mathopen{}\left\{u\right\}\mathclose{}} = 1/u \text{)}
> \\ &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - {{\color{purple}{\frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}} \frac{1}{u_i}
> \\ &\quad \text{(} \frac{\partial u_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} = \frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \text{: the constant 1 has derivative } \mathbf{0}_{(p+1) \times 1} \text{)}
> \\ &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - {{\color{purple}{\frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}\frac{1}{1+\omega_i}
> \\ &\quad \text{(substitute back } u_i = 1+\omega_i \text{)}
> \end{aligned}
> \tag{1.8}$$

> **NOTE:**
>
> **Lemma 1.4 (Derivative of log-odds with respect to coefficients)** The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ with respect to the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\underbrace{{{\color{red}{\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}}_{(p+1) \times 1} = \underbrace{{{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}_{(p+1) \times 1}
> \tag{1.9}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\color{red}{\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}} &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> && \text{(the log-odds is a linear combination: } \eta= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> && \text{(derivative of a linear combination)}
> \end{aligned}
> \tag{1.10}$$
>
> The second step is [the derivative of a linear combination](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-deriv-lincom).

[Lemma 1.4](#lem-d_logodds-d_vb) resembles [the formula for the derivative of log-odds with respect to a covariate pattern](../chapters/logistic-regression.llms.md#lem-d_logodds-d_x), but the two are not the same. The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) here is with respect to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, and the derivative in that formula is with respect to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

> **NOTE:**
>
> **Theorem 1.1 (The derivative of the odds with respect to the coefficients is the covariate vector times the odds)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ with respect to the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ times the odds:
>
> $$\underbrace{\frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{(p+1) \times 1}
> = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{(p+1) \times 1} \cdot \omega
> \tag{1.11}$$

> **NOTE:**
>
> *Proof*. The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ only through the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$. The [vector chain rule](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-chain-vec) therefore gives:
>
> $$\begin{aligned}
> \frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= {{\color{red}{\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}} {{\color{teal}{\frac{\partial \omega}{\partial \eta}}}}
> && \text{(vector chain rule, through } \eta\text{)}
> \\[0.5em]
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} {{\color{teal}{\frac{\partial \omega}{\partial \eta}}}}
> && \text{(derivative of the log-odds: } \frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \\[0.5em]
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} \cdot {{\color{teal}{\omega}}}
> && \text{(derivative of the odds: } \frac{\partial \omega}{\partial \eta} = \omega\text{)}
> \end{aligned}
> \tag{1.12}$$
>
> The second step is [Lemma 1.4](#lem-d_logodds-d_vb), and the third is the [derivative of the odds with respect to the log-odds](../chapters/logistic-regression.llms.md#lem-deriv-invodds).

> **NOTE:**
>
> **Example 1.1 (Derivative of the odds when the odds are 1)**
>
> Consider a subject with [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 2)}^{\top}$, whose first number, 1, belongs to the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). Suppose that the subject’s [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) are $\eta= 0$. Because ${\operatorname{exp}\mathopen{}\left\{0\right\}\mathclose{}} = 1$, the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are $\omega= 1$. Then [Theorem 1.1](#thm-d_odds_d_beta) gives:
>
> $$\begin{aligned}
> \frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \omega
> && \text{(derivative of the odds)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 2\end{pmatrix}}_{2 \times 1} \cdot 1
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ and } \omega\text{)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 2\end{pmatrix}}_{2 \times 1}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.13}$$
>
> So the odds increase at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of 1 per unit increase in $\beta_0$, and at a rate of 2 per unit increase in $\beta_1$.

> **NOTE:**
>
> **Corollary 1.1 (The derivative of the odds is the covariate vector times the probability over its complement)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) for [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. Then [Theorem 1.1](#thm-d_odds_d_beta) implies that the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ with respect to the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ times $\pi$, divided by $1 - \pi$:
>
> $$\underbrace{\frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{(p+1) \times 1}
> = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{(p+1) \times 1} \cdot \frac{\pi}{1-\pi}
> \tag{1.14}$$

> **NOTE:**
>
> *Proof*. The first step is [Theorem 1.1](#thm-d_odds_d_beta), and the second writes the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in terms of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $$\begin{aligned}
> \frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} \cdot {{\color{teal}{\omega}}}
> && \text{(derivative of the odds)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} \cdot {{\color{teal}{\frac{\pi}{1-\pi}}}}
> && \text{(definition of odds)}
> \end{aligned}
> \tag{1.15}$$

> **NOTE:**
>
> **Example 1.2 (Derivative of the odds when the probability is 0.5)**
>
> Consider a subject with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 0.5$ and [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 3)}^{\top}$. Then [Corollary 1.1](#cor-d_odds_d_beta) gives the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [odds](../chapters/binary-outcome-associations.llms.md#def-odds):
>
> $$\begin{aligned}
> \frac{\partial \omega}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \frac{\pi}{1-\pi}
> && \text{(derivative of the odds, from the probability)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 3\end{pmatrix}}_{2 \times 1} \cdot \frac{0.5}{1-0.5}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ and } \pi\text{)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 3\end{pmatrix}}_{2 \times 1} \cdot 1
> && \text{(simplify the fraction)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 3\end{pmatrix}}_{2 \times 1}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.16}$$

> **NOTE:**
>
> **Theorem 1.2 (An observation’s score component is its covariate vector times its error)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\varepsilon_i \stackrel{\text{def}}{=}\varepsilon\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}$ be the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, which is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) and that outcome’s [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation). Then the [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) component of observation $i$ is its [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ times its error:
>
> $$\underbrace{{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times 1} = \underbrace{{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}}}_{(p+1) \times 1} \underbrace{{{\color{magenta}{\varepsilon_i}}}}_{1 \times 1}
> \tag{1.17}$$

> **NOTE:**
>
> *Proof*. Combine [Lemma 1.3](#lem-logistic-score-comp), [Lemma 1.4](#lem-d_logodds-d_vb), and [Theorem 1.1](#thm-d_odds_d_beta):
>
> $$\begin{aligned}
> {{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
> &= {{\color{red}{\frac{\partial \eta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}y_i - {{\color{purple}{\frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}\frac{1}{1+\omega_i}
> \\ &\quad \text{(chain rule applied to the score component)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}}y_i - {{\color{purple}{\frac{\partial \omega_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}}\frac{1}{1+\omega_i}
> \\ &\quad \text{(the gradient of the log-odds is } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}}y_i - {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}} {{\color{teal}{\omega_i}}}\frac{1}{1+\omega_i}
> \\ &\quad \text{(the gradient of the odds is } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \omega_i \text{)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}}y_i - {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}}} \frac{{{\color{teal}{\omega_i}}}}{1+\omega_i}
> \\ &\quad \text{(combine the scalar factors into one fraction)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i y_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \pi_i
> \\ &\quad \text{(inverse-odds identity: } \frac{\omega_i}{1+\omega_i} = \pi_i \text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathopen{}\left(y_i - \pi_i\right)\mathclose{}}
> \\ &\quad \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> \\ &\quad \text{(Bernoulli conditional mean: } \pi_i = \mu_i \text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathopen{}\left(y_i - {{\mathbb{E}\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the conditional mean } \mu_i \text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot\varepsilon\mathopen{}\left(y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}
> \\ &\quad \text{(definition of the error)}
> \\ &= {{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i}}}
> \\ &\quad \text{(abbreviation } \varepsilon_i \text{)}
> \end{aligned}
> \tag{1.18}$$

This last expression is essentially the same as we found in [linear regression](../chapters/Linear-models-overview.llms.md#eq-scorefun-linreg).

> **NOTE:**
>
> **Example 1.3 (Score components of two observations)**
>
> Consider a model with an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and one [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). Evaluate its score at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathbf{0}_{2 \times 1}$. Then each [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) is $\eta_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= 0$, so each [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is $\mu_i = \pi_i = {\operatorname{expit}\mathopen{}\left\{0\right\}\mathclose{}} = 1/2$.
>
> [Observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1 has [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 = {(1, 2)}^{\top}$ and an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) ($y_1 = 1$). Its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) is $\varepsilon_1 = 1 - 1/2$, which is $1/2$. By [Theorem 1.2](#thm-logistic-score-comp):
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_1'}}\vphantom{\ell_1'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 \varepsilon_1
> && \text{(score component for one observation)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 2\end{pmatrix}}_{2 \times 1} \cdot \frac{1}{2}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 \text{ and } \varepsilon_1 \text{)}
> \\
> &= \underbrace{\begin{pmatrix}1/2 \\ 1\end{pmatrix}}_{2 \times 1}
> && \text{(scalar multiplication)}
> \end{aligned}
> \tag{1.19}$$
>
> Observation 2 has covariate vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2 = {(1, 3)}^{\top}$ and no event ($y_2 = 0$). Its error is $\varepsilon_2 = 0 - 1/2$, which is $-1/2$. Again by [Theorem 1.2](#thm-logistic-score-comp):
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_2'}}\vphantom{\ell_2'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2 \varepsilon_2
> && \text{(score component for one observation)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 3\end{pmatrix}}_{2 \times 1} \cdot \mathopen{}\left(-\frac{1}{2}\right)\mathclose{}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2 \text{ and } \varepsilon_2 \text{)}
> \\
> &= \underbrace{\begin{pmatrix}-1/2 \\ -3/2\end{pmatrix}}_{2 \times 1}
> && \text{(scalar multiplication)}
> \end{aligned}
> \tag{1.20}$$
>
> The event contributes positive elements, which favor larger [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The non-event contributes negative elements, which favor smaller ones.

> **NOTE:**
>
> **Theorem 1.3 (The logistic score function is the transposed design matrix times the error vector)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, and let $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i$. Then the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [covariate vectors](../chapters/Intro-to-GLMs.llms.md#def-predictors), each times its observation’s error. This sum is the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) design matrix times the vector of errors:
>
> $$\begin{aligned}
> {{\color{brown}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
> &= \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{\varepsilon_i}_{1 \times 1}
> \\
> &= {{\color{brown}{\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}}}}
> \end{aligned}
> \tag{1.21}$$

> **NOTE:**
>
> *Proof*. Combine [Lemma 1.2](#lem-score-logistic) and [Theorem 1.2](#thm-logistic-score-comp):
>
> $$\begin{aligned}
> {{\color{brown}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}} &= \sum_{i=1}^n{{\color{magenta}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
> \\ &\quad \text{(the score decomposes over observations)}
> \\
> &= \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{\varepsilon_i}_{1 \times 1}
> \\ &\quad \text{(score component for one observation)}
> \\
> &= \underbrace{\begin{pmatrix}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 & \cdots & \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}\end{pmatrix}}_{(p+1) \times n} \underbrace{\begin{pmatrix}\varepsilon_1 \\ \vdots \\ \varepsilon_{n}\end{pmatrix}}_{n\times 1}
> \\ &\quad \text{(definition of matrix-vector multiplication)}
> \\
> &= {{\color{brown}{\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}}}}
> \\ &\quad \text{(the columns of } {\mathbf{X}}^{\top} \text{ are the rows of } \mathbf{X}\text{)}
> \end{aligned}
> \tag{1.22}$$

> **NOTE:**
>
> **Example 1.4 (Score function of two observations)**
>
> Take the two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) of [Example 1.3](#exm-logistic-score-comp) as the whole [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), again at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathbf{0}_{2 \times 1}$. The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) form of [Theorem 1.3](#thm-logistic-score-fn) gives:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> \\ &\quad \text{(logistic-model score function)}
> \\
> &= \underbrace{\begin{pmatrix}1 & 1 \\ 2 & 3\end{pmatrix}}_{2 \times 2} \underbrace{\begin{pmatrix}1/2 \\ -1/2\end{pmatrix}}_{2 \times 1}
> \\ &\quad \text{(substitute the covariate vectors and the errors)}
> \\
> &= \underbrace{\begin{pmatrix}1/2 - 1/2 \\ 1 - 3/2\end{pmatrix}}_{2 \times 1}
> \\ &\quad \text{(matrix-vector multiplication)}
> \\
> &= \underbrace{\begin{pmatrix}0 \\ -1/2\end{pmatrix}}_{2 \times 1}
> \\ &\quad \text{(subtraction)}
> \end{aligned}
> \tag{1.23}$$
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the two [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) in [Example 1.3](#exm-logistic-score-comp) is the same vector. The second element is negative, so lowering the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) a little increases the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).

> **NOTE:**
>
> **Theorem 1.4 (At the maximum likelihood estimate, the residuals times each covariate sum to zero)** Suppose that a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) has [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Let $x_{ij}$ be the value of [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $j$ for observation $i$, with $x_{i0} = 1$ for the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and let $\hat{\varepsilon}_i$ be the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of observation $i$, which is its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$ minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\pi}_i$. Then for every $j$ from 0 to $p$, the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the residuals, each times its value of covariate $j$, is zero:
>
> $$\sum_{i=1}^nx_{ij} \hat{\varepsilon}_i = 0 \tag{1.24}$$

> **NOTE:**
>
> *Proof*. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is [differentiable](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-differentiable) everywhere, so its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) is a [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point), and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation). The [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) holds one [partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) for each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> = \begin{pmatrix}
> \frac{\partial \ell}{\partial \beta_0}
> \\
> \frac{\partial \ell}{\partial \beta_1}
> \\
> \vdots
> \\
> \frac{\partial \ell}{\partial \beta_p}
> \end{pmatrix}
> \tag{1.25}$$
>
> At $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) of each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in [Theorem 1.3](#thm-logistic-score-fn) is its [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the residuals:
>
> $$\begin{aligned}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})
> && \text{(score equation)}
> \\
> &= \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}}_{n\times 1}
> && \text{(logistic score function at } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \\
> &= \underbrace{\begin{pmatrix}
> \sum_{i=1}^n1 \hat{\varepsilon}_i
> \\
> \sum_{i=1}^nx_{i1} \hat{\varepsilon}_i
> \\
> \vdots
> \\
> \sum_{i=1}^nx_{ip} \hat{\varepsilon}_i
> \end{pmatrix}}_{(p+1) \times 1}
> && \text{(matrix-vector multiplication)}
> \end{aligned}
> \tag{1.26}$$
>
> Every entry of the last vector is zero. Entry $j$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) $\mathbf{X}_{\cdot j} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$, where $\mathbf{X}_{\cdot j} \stackrel{\text{def}}{=}\mathopen{}\left(x_{1j}, \ldots, x_{nj}\right)\mathclose{}$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the $j$th [column of the design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$.

> **NOTE:**
>
> **Example 1.5 (The two score equations of the beetles model)**
>
> The [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has an [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), the gas concentration $c_i$ that beetle $i$ received, which is `dose` in the data. Its [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) has two entries: the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), and the sum of the errors times the concentrations. At the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), the errors are the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\hat{\varepsilon}_i$, and [Theorem 1.4](#thm-logistic-score-equations) says that both sums are zero:
>
> $$\begin{aligned}
> \sum_{i=1}^n\hat{\varepsilon}_i &= 0
> \\
> \sum_{i=1}^nc_i \hat{\varepsilon}_i &= 0
> \end{aligned}
> \tag{1.27}$$
>
> This code [fits](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the model to one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per beetle and computes both sums. It also shows that the fitting algorithm converged:
>
> Show R code
>
> ``` downlit
> beetles_model <- glm(outcome ~ dose, family = "binomial", data = beetles_long)
> beetles_scores <-
>   beetles_long |>
>   dplyr::mutate(
>     fitted = fitted(beetles_model),
>     residual = outcome - fitted
>   )
> beetles_scores |>
>   dplyr::summarize(
>     residual_sum = sum(residual),
>     dose_residual_sum = sum(dose * residual)
>   ) |>
>   round(6) |>
>   dplyr::mutate(converged = beetles_model$converged)
> ```

> **NOTE:**
>
> **Corollary 1.2 (With an intercept term, the average fitted probability of a logistic regression model is the observed proportion of events)** Suppose that a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) has [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, with [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\pi}_1, \ldots, \hat{\pi}_{n}$. According to [Theorem 1.4](#thm-logistic-score-equations), the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the fitted values $\hat{\pi}_i$ is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$ that are 1:
>
> $$\frac{1}{n}\sum_{i=1}^{n} \hat{\pi}_i = \frac{1}{n}\sum_{i=1}^{n} y_i \tag{1.28}$$

> **NOTE:**
>
> *Proof*. The [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) with $j = 0$ is the constant 1, so [Equation 1.24](#eq-logistic-score-equations) says that the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to zero:
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^n\hat{\varepsilon}_i
> && \text{(score equation for the intercept)}
> \\
> &= \sum_{i=1}^n{\mathopen{}\left(y_i - \hat{\pi}_i\right)\mathclose{}}
> && \text{(definition of the residual)}
> \\
> &= \sum_{i=1}^ny_i - \sum_{i=1}^n\hat{\pi}_i
> && \text{(sum of a difference)}
> \end{aligned}
> \tag{1.29}$$
>
> Adding $\sum_{i=1}^n\hat{\pi}_i$ to both sides and dividing both sides by $n$ gives [Equation 1.28](#eq-logistic-mean-fitted). Every [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is 0 or 1, so the average of the outcomes is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) that are 1.

> **NOTE:**
>
> **Example 1.6 (The beetles model predicts the observed proportion of deaths)**
>
> The model of [Example 1.5](#exm-score-beetles) has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), so [Corollary 1.2](#cor-logistic-mean-fitted) applies to it. This code uses `beetles_scores` from that example:
>
> Show R code
>
> ``` downlit
> beetles_scores |>
>   dplyr::summarize(
>     mean_fitted = mean(fitted),
>     proportion_dead = mean(outcome)
>   )
> ```
>
> The [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) and the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of beetles that died are the same number. This agreement does not show that the model describes the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) well: every [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with an intercept term has it.

> **NOTE:**
>
> **Exercise 1.4** Implement and graph the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for the beetles data

> **NOTE:**
>
> *Solution 1.4* (Score function of the centered `beetles` data). By [Example 1.5](#exm-score-beetles), the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) holds two [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative): the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) for the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and the sum of the errors times the doses for the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope). Each error in this code is the observed number of deaths in a dose group minus the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) number:
>
> Show R code
>
> ``` downlit
> beetles_errors <- function(beta_0, beta_1, x) {
>   beetles$died - beetles$n * plogis(beta_0 + beta_1 * x)
> }
>
> # partial derivative with respect to the intercept
> score_beetles_0 <- function(beta_0, beta_1, x) {
>   purrr::map2_dbl(beta_0, beta_1, function(b0, b1) {
>     sum(beetles_errors(b0, b1, x))
>   })
> }
>
> # partial derivative with respect to the slope
> score_beetles_1 <- function(beta_0, beta_1, x) {
>   purrr::map2_dbl(beta_0, beta_1, function(b0, b1) {
>     sum(x * beetles_errors(b0, b1, x))
>   })
> }
> ```
>
> [Figure 1.5](#fig-beetles-score-zero) draws the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) that make each partial derivative 0. Its contour breaks are at 0 alone, rather than at evenly spaced values, because the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) sets both partial derivatives to 0. The two curves cross only at the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beta_mle <- coef(beetles_glm_grouped_centered)
> > score_grid <-
> >   beetles_glm_grouped_centered |>
> >   coef_grid(level = 0.95) |>
> >   mutate(
> >     intercept = score_beetles_0(beta_0, beta_1, beetles$dose_c),
> >     slope = score_beetles_1(beta_0, beta_1, beetles$dose_c)
> >   )
> >
> > score_grid |>
> >   tidyr::pivot_longer(
> >     cols = c(intercept, slope),
> >     names_to = "derivative",
> >     values_to = "score"
> >   ) |>
> >   ggplot() +
> >   aes(x = beta_0, y = beta_1) +
> >   geom_contour(
> >     aes(z = score, color = derivative, linetype = derivative),
> >     breaks = 0,
> >     linewidth = 1
> >   ) +
> >   annotate("point", x = beta_mle[[1]], y = beta_mle[[2]], size = 3) +
> >   labs(
> >     x = "intercept",
> >     y = "slope",
> >     color = "partial derivative equal to 0",
> >     linetype = "partial derivative equal to 0"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Graph with the intercept on the horizontal axis and the slope on the vertical axis. Two curves show where each partial derivative is zero. They cross once, at a black dot that marks the maximum likelihood estimate.](fitting-logistic-regression-models_files/figure-revealjs/beetles-score-zero-1.png)](fitting-logistic-regression-models_files/figure-revealjs/beetles-score-zero-1.png "Figure 1.5: Coefficients of the centered beetles model that make each partial derivative in the score function equal to 0, with the maximum likelihood estimate in black")
> >
> > Figure 1.5: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the centered `beetles` model that make each [partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) in the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) equal to 0, with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black
>
> [Figure 1.6](#fig-beetles-score-centered) draws both [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) as surfaces. Each surface has a line where it crosses 0.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # The line where a surface crosses 0, drawn at height 0.
> > # Both surfaces cross 0, since the grid is centered on the estimate.
> > add_zero_line <- function(plot, grid, value) {
> >   zero <- contourLines(
> >     x = unique(grid$beta_0),
> >     y = unique(grid$beta_1),
> >     z = t(surface_matrix(grid, value)),
> >     levels = 0
> >   )[[1]]
> >   plotly::add_paths(
> >     plot,
> >     x = zero$x,
> >     y = zero$y,
> >     z = 0,
> >     line = list(color = "black", width = 5),
> >     showlegend = FALSE
> >   )
> > }
> >
> > add_score_surface <- function(plot, value, color) {
> >   plot |>
> >     plotly::add_surface(
> >       z = surface_matrix(score_grid, value),
> >       colorscale = list(c(0, 1), c(color, color)),
> >       opacity = 0.75,
> >       showscale = FALSE,
> >       name = value,
> >       showlegend = TRUE
> >     ) |>
> >     add_zero_line(score_grid, value)
> > }
> >
> > plotly::plot_ly(
> >   x = unique(score_grid$beta_0),
> >   y = unique(score_grid$beta_1)
> > ) |>
> >   add_score_surface("intercept", color = "#E69F00") |>
> >   add_score_surface("slope", color = "#0072B2") |>
> >   plotly::add_markers(
> >     x = beta_mle[[1]],
> >     y = beta_mle[[2]],
> >     z = 0,
> >     marker = list(color = "black", size = 5),
> >     name = "estimate"
> >   ) |>
> >   plotly::layout(
> >     legend = list(orientation = "h"),
> >     scene = c(coef_scene("partial derivative"), aspectmode = "cube")
> >   )
> > ```
> >
> > Figure 1.6: [Partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) in the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) of the centered `beetles` model, with the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in black

## 1.5 Hessian function

> **NOTE:**
>
> **Theorem 1.5 (Gradient of fitted probability w.r.t. coefficients)** The gradient $\frac{\partial \pi}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ with respect to the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ times $\pi(1-\pi)$:
>
> $$\underbrace{\frac{\partial \pi}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{(p+1) \times 1}
> = \underbrace{{{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}_{(p+1) \times 1} \underbrace{{{\color{teal}{\pi(1-\pi)}}}}_{1 \times 1}
> \tag{1.30}$$

> **NOTE:**
>
> *Proof*. By [Lemma 1.4](#lem-d_logodds-d_vb) and [the derivative](../chapters/logistic-regression.llms.md#thm-d_prob-d_logodds) $\frac{d \pi}{d \eta}$ of the probability $\pi$ with respect to the log-odds $\eta$:
>
> $$\begin{aligned}
> \frac{\partial \pi}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= {{\color{red}{\frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}}} {{\color{teal}{\frac{d \pi}{d \eta}}}}
> \\ &\quad \text{(vector chain rule, through } \eta\text{)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} {{\color{teal}{\frac{d \pi}{d \eta}}}}
> \\ &\quad \text{(gradient of log-odds w.r.t. coefficients: } \frac{\partial \eta}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \\
> &= {{\color{red}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}} {{\color{teal}{\pi(1-\pi)}}}
> \\ &\quad \text{(derivative of probability w.r.t. log-odds: } \frac{d \pi}{d \eta} = \pi(1-\pi) \text{)}
> \end{aligned}
> \tag{1.31}$$

> **NOTE:**
>
> **Example 1.7 (Gradient of a fitted probability)**
>
> Consider a model with an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and one [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), and a person with a covariate value of 2. That person has [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 2)}^{\top}$. Suppose that the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) give the person [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta= 0$, so that $\pi= {\operatorname{expit}\mathopen{}\left\{0\right\}\mathclose{}} = 1/2$. By [Theorem 1.5](#thm-d_pi_d_beta):
>
> $$\begin{aligned}
> \frac{\partial \pi}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\pi(1-\pi)
> && \text{(gradient of fitted probability w.r.t. coefficients)}
> \\
> &= \underbrace{\begin{pmatrix}1 \\ 2\end{pmatrix}}_{2 \times 1} \cdot \frac{1}{2} \cdot \frac{1}{2}
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ and } \pi\text{)}
> \\
> &= \underbrace{\begin{pmatrix}1/4 \\ 1/2\end{pmatrix}}_{2 \times 1}
> && \text{(multiplication)}
> \end{aligned}
> \tag{1.32}$$
>
> To first order, an increase of 0.01 in the coefficient of the covariate raises this person’s [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) by $0.01 \cdot 1/2 = 0.005$.

> **NOTE:**
>
> **Theorem 1.6 (The Hessian of one observation’s log-likelihood is minus its variance times an outer product)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\ell''_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ be the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. This Hessian is minus the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) ${{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}$ of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) times the [outer product](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) of the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ with itself:
>
> $$\underbrace{{{\color{olive}{\ell''_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times (p+1)}
> = {{\color{olive}{-\underbrace{{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}}_{1 \times 1} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{(p+1) \times (p+1)}}}}
> \tag{1.33}$$

> **NOTE:**
>
> *Proof*. Start with the [row vector derivative](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-row-vector-derivative) of the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. The step for the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_i$ [transposes](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) [Theorem 1.5](#thm-d_pi_d_beta):
>
> $$\begin{aligned}
> {{\color{violet}{\frac{\partial \varepsilon_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}}}}
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}{\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(definition of the error)}
> \\
> &= \frac{\partial y_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} - \frac{\partial \mu_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(linearity of differentiation)}
> \\
> &= \mathbf{0}_{1 \times (p+1)} - \frac{\partial \mu_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(} y_i \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -\frac{\partial \mu_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(additive identity)}
> \\
> &= -{{\color{purple}{\frac{\partial \pi_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}}}}
> && \text{(Bernoulli conditional mean: } \mu_i = \pi_i \text{)}
> \\
> &= -\pi_i (1-\pi_i) {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}
> && \text{(transposed gradient of } \pi_i \text{)}
> \\
> &= {{\color{violet}{-{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}}} % <!-- check-macro-expansions: allow: a scalar times a row vector, not an outer product -->
> && \text{(Bernoulli conditional variance)}
> \end{aligned}
> \tag{1.34}$$
>
> The [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) is the row vector [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ of observation $i$, which [Theorem 1.2](#thm-logistic-score-comp) gives:
>
> $$\begin{aligned}
> {{\color{olive}{\ell''_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(definition of the Hessian)}
> \\
> &= \frac{\partial \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\varepsilon_i\right)\mathclose{}}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(score of one observation)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {{\color{violet}{\frac{\partial \varepsilon_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}}}}
> && \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \mathopen{}\left({{\color{violet}{-{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> && \text{(derivative of the error)}
> \\
> &= {{\color{olive}{-{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}}}
> && \text{(move the scalar first)}
> \end{aligned}
> \tag{1.35}$$

> **NOTE:**
>
> **Example 1.8 (Hessian of one observation’s log-likelihood)**
>
> Take the person in [Example 1.7](#exm-d-pi-d-beta), who has [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i = {(1, 2)}^{\top}$ and [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_i = 1/2$. The [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) ${{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} = \pi_i \mathopen{}\left(1 - \pi_i\right)\mathclose{}$ of this person’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is 1/4. By [Theorem 1.6](#thm-logistic-hess-comp):
>
> $$\begin{aligned}
> \ell''_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= -{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}
> && \text{(Hessian of one observation)}
> \\
> &= -\frac{1}{4} \underbrace{\begin{pmatrix}1 \\ 2\end{pmatrix}}_{2 \times 1} \underbrace{\begin{pmatrix}1 & 2\end{pmatrix}}_{1 \times 2}
> && \text{(substitute the variance and } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{)}
> \\
> &= -\frac{1}{4} \underbrace{\begin{pmatrix}1 & 2 \\ 2 & 4\end{pmatrix}}_{2 \times 2}
> && \text{(outer product)}
> \\
> &= \underbrace{\begin{pmatrix}-1/4 & -1/2 \\ -1/2 & -1\end{pmatrix}}_{2 \times 2}
> && \text{(scalar multiplication)}
> \end{aligned}
> \tag{1.36}$$

> **NOTE:**
>
> **Theorem 1.7 (The logistic Hessian is minus a matrix product of the design matrix and the outcome variances)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, and let $\mathbf{D} \stackrel{\text{def}}{=}{\operatorname{diag}\mathopen{}\left({{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}\right)\mathclose{}}$ be the [diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) whose $i^{th}$ [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) is the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) of [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $i$. Then the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the Hessians of the observations, which is minus the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) design matrix times $\mathbf{D}$ times the design matrix:
>
> $$\begin{aligned}
> \ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= -\sum_{i=1}^n\underbrace{{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}}_{1 \times 1} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{(p+1) \times (p+1)}
> \\
> &= -\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{D}}_{n\times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
> \end{aligned}
> \tag{1.37}$$

> **NOTE:**
>
> *Proof*. Combine [Lemma 1.2](#lem-score-logistic) and [Theorem 1.6](#thm-logistic-hess-comp):
>
> $$\begin{aligned}
> \ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> \\ &\quad \text{(definition of the Hessian)}
> \\ &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}\sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(the score decomposes over observations)}
> \\ &= \sum_{i=1}^n\frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> \\ &\quad \text{(linearity of differentiation)}
> \\ &= \sum_{i=1}^n\underbrace{{{\color{olive}{\ell''_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}}}}_{(p+1) \times (p+1)}
> \\ &\quad \text{(definition of the Hessian of one observation)}
> \\ &= \sum_{i=1}^n\mathopen{}\left({{\color{olive}{-{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> \\ &\quad \text{(formula for the Hessian of one observation)}
> \\ &= -\sum_{i=1}^n{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i=\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}
> \\ &\quad \text{(factor out } -1 \text{)}
> \\ &= -\underbrace{\begin{pmatrix}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1 & \cdots & \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}\end{pmatrix}}_{(p+1) \times n} \underbrace{\mathbf{D}}_{n\times n} \underbrace{\begin{pmatrix}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1}^{\top} \\ \vdots \\ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}}^{\top}\end{pmatrix}}_{n\times (p+1)} % <!-- check-macro-expansions: allow: the stacked rows of the design matrix, not a product -->
> \\ &\quad \text{(definition of matrix multiplication, with } \mathbf{D} \text{ diagonal)}
> \\ &= -\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{D}}_{n\times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
> \\ &\quad \text{(the columns of } {\mathbf{X}}^{\top} \text{ are the rows of } \mathbf{X}\text{)}
> \end{aligned}
> \tag{1.38}$$

> **NOTE:**
>
> **Example 1.9 (Hessian of the beetles log-likelihood at the estimated coefficients)**
>
> This code applies [Theorem 1.7](#thm-logistic-hess) to the `beetles` [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model). In the code, `hess_variances` holds the [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of $\mathbf{D}$:
>
> Show R code
>
> ``` downlit
> hess_design <- model.matrix(~dose, data = beetles_long)
> hess_probs <- predict(
>   beetles_glm,
>   newdata = beetles_long,
>   type = "response"
> )
> hess_variances <- hess_probs * (1 - hess_probs)
> hess_beetles <- -1 * crossprod(hess_design, hess_variances * hess_design)
> round(hess_beetles, 1)
> #>             (Intercept)   dose
> #> (Intercept)       -58.5 -104.0
> #> dose             -104.0 -185.1
> ```
>
> R’s [`vcov()`](https://rdrr.io/r/stats/vcov.html) returns the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of minus the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian). So minus the inverse of [`vcov()`](https://rdrr.io/r/stats/vcov.html) gives the same [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix):
>
> Show R code
>
> ``` downlit
> hess_vcov <- vcov(beetles_glm)
> hess_from_vcov <- -1 * solve(hess_vcov)
> round(hess_from_vcov, 1)
> #>             (Intercept)   dose
> #> (Intercept)       -58.5 -104.0
> #> dose             -104.0 -185.1
> ```

> **NOTE:**
>
> **Theorem 1.8 (The logistic log-likelihood is concave)** The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) is a [concave function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. [For all](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2 \in \mathbb{R}^{p+1}$ and every $t \in \mathopen{}\left[0, 1\right]\mathclose{}$:
>
> $${\ell\mathopen{}\left((1-t)\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1 + t\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2\right)\mathclose{}} \geq (1-t){\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1\right)\mathclose{}} + t{\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2\right)\mathclose{}}
> \tag{1.39}$$

> **NOTE:**
>
> *Proof*. By [Equation 1.37](#eq-logistic-hess), the [Hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) is $\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = -\mathbf{X}^{\top}\mathbf{D}\mathbf{X}$. The [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of $\mathbf{D}$ are $\pi_i(1-\pi_i) \geq 0$, so $\mathbf{D}^{1/2} \stackrel{\text{def}}{=}{\operatorname{diag}\mathopen{}\left(\sqrt{\pi_i(1-\pi_i)}\right)\mathclose{}}$ is well-defined. For any [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\in \mathbb{R}^{p+1}$:
>
> $$\begin{aligned}
> &\underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top}}_{1 \times (p+1)} \mathopen{}\left(-\underbrace{\mathbf{X}^{\top}}_{(p+1) \times n}\underbrace{\mathbf{D}}_{n\times n}\underbrace{\mathbf{X}}_{n\times (p+1)}\right)\mathclose{} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}_{(p+1) \times 1}
> \\ &\quad= -{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathbf{X}^{\top}\mathbf{D}\mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> && \text{(scalar factor)}
> \\ &\quad= -{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \mathbf{X}^{\top}\mathbf{D}^{1/2}\mathbf{D}^{1/2}\mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> && \text{(} \mathbf{D} = \mathbf{D}^{1/2}\mathbf{D}^{1/2} \text{)}
> \\ &\quad= -{\mathopen{}\left(\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right)\mathclose{}
> && \text{(transpose of a product)}
> \\ &\quad= -{\mathopen{}\left\lVert\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right\rVert\mathclose{}}^2
> && \text{(squared norm)}
> \\ &\quad\leq 0
> && \text{(squares are} \geq 0 \text{)}
> \end{aligned}
> \tag{1.40}$$
>
> The third step uses that $\mathbf{D}^{1/2}$ is diagonal, hence [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix). So $-\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ is [positive semidefinite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite) for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Its entries are [continuous](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-continuous-several) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, because each $\pi_i = {\operatorname{expit}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ is. Then $\ell$ is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) by the [second-derivative test for concavity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian) see also [\[4, Sec. 3.1.4\]](#ref-boyd2004convex).

> **NOTE:**
>
> **Example 1.10 (A chord of the beetles log-likelihood)** [Figure 1.7](#fig-beetles-llik-chord) holds the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) of the centered `beetles` model at its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and varies the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_1$. The [chord](https://morrison-lab.github.io/mds/algebra-convexity.html#def-chord) between two places on the curve lies below the curve, as [Theorem 1.8](#thm-logistic-loglik-concave) says that every chord does.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > beta_mle <- coef(beetles_glm_grouped_centered)
> >
> > slice_beetles <-
> >   tibble(beta_1 = seq(10, 70, by = 0.5)) |>
> >   mutate(
> >     llik = llik_beetles(beta_mle[[1]], beta_1, x = beetles$dose_c)
> >   )
> >
> > chord_beetles <- slice_beetles |> filter(beta_1 %in% c(20, 60))
> > peak_beetles <-
> >   tibble(beta_1 = beta_mle[["dose_c"]]) |>
> >   mutate(
> >     llik = llik_beetles(beta_mle[[1]], beta_1, x = beetles$dose_c)
> >   )
> >
> > ggplot(slice_beetles) +
> >   aes(x = beta_1, y = llik) +
> >   geom_line() +
> >   geom_line(data = chord_beetles, linetype = "dashed", color = "blue") +
> >   geom_point(data = chord_beetles, color = "blue") +
> >   geom_point(data = peak_beetles, size = 3) +
> >   labs(x = expression("slope," ~ beta[1]), y = "log-likelihood") +
> >   theme_bw()
> > ```
> >
> > [![Line graph of the beetles log-likelihood against the slope, from 10 to 70. The curve rises steeply from the left, peaks at the marked maximum likelihood estimate near 34, and falls more slowly on the right. A dashed straight line joins the points of the curve at slopes 20 and 60 and lies below the curve everywhere between them.](fitting-logistic-regression-models_files/figure-revealjs/beetles-llik-chord-1.png)](fitting-logistic-regression-models_files/figure-revealjs/beetles-llik-chord-1.png "Figure 1.7: Log-likelihood of the centered beetles model as a function of the slope (solid), with a chord (dashed) and the maximum likelihood estimate (large black dot)")
> >
> > Figure 1.7: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the centered `beetles` model as a function of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) (solid), with a [chord](https://morrison-lab.github.io/mds/algebra-convexity.html#def-chord) (dashed) and the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) (large black dot)

> **NOTE:**
>
> **Corollary 1.3 (Every solution of the logistic score equation is a global maximum)** Suppose that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression). Then $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is a [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle): no other [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) give a higher [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).
>
> $${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} \geq {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \qquad \text{for every } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\in \mathbb{R}^{p+1}
> \tag{1.41}$$

> **NOTE:**
>
> *Proof*. A [solution of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) is a [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) of $\ell$, so it is also a stationary point of $-\ell$. By [Theorem 1.8](#thm-logistic-loglik-concave), $\ell$ is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave), so $-\ell$ is a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function). Every stationary point of a convex function is a [global minimizer](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary) see also [\[4, Sec. 4.2.2\]](#ref-boyd2004convex), so $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ minimizes $-\ell$, and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ maximizes $\ell$.

> **NOTE:**
>
> **Example 1.11 (The fitted beetles coefficients solve the score equation)**
>
> This code evaluates the `beetles` [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) at the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Both of its entries round to zero.
>
> Show R code
>
> ``` downlit
> beta_mle <- coef(beetles_glm_grouped_centered)
> c(
>   score_beta_0 = score_beetles_0(beta_mle[[1]], beta_mle[[2]], beetles$dose_c),
>   score_beta_1 = score_beetles_1(beta_mle[[1]], beta_mle[[2]], beetles$dose_c)
> ) |>
>   round(6)
> #> score_beta_0 score_beta_1 
> #>            0            0
> ```
>
> By [Corollary 1.3](#cor-logistic-score-global-max), no other coefficients give a higher [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). No search over other starting values is needed.

> **NOTE:**
>
> **Corollary 1.4 (A logistic model with full column rank has at most one maximum likelihood estimate)** If the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), then the model has at most one [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). If $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ maximizes the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell$, all other [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) give a smaller log-likelihood:
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} < {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} \qquad \text{for every } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\neq \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \tag{1.42}$$

> **NOTE:**
>
> *Proof*. By [Equation 1.40](#eq-logistic-hess-quadratic-form), ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} = -{\mathopen{}\left\lVert\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right\rVert\mathclose{}}^2$. This [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) is zero only if $\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$.
>
> Each $\pi_i = {\operatorname{expit}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ is strictly between 0 and 1, so every [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) $\sqrt{\pi_i(1-\pi_i)}$ of $\mathbf{D}^{1/2}$ is positive. If $\mathbf{D}^{1/2}\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$, then $\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ too. Because $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), the only such [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ itself.
>
> So ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} < 0$ for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\neq \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$, which makes $-\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ [positive definite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-definite) for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Then $\ell$ is [strictly concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-concave) by the [second-derivative test for concavity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian).
>
> Suppose that two different [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2$ both reached the [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) $m$. Strict concavity would put the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) at their midpoint above the [chord](https://morrison-lab.github.io/mds/algebra-convexity.html#def-chord) between them:
>
> $${\ell\mathopen{}\left(\frac{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1 + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2}{2}\right)\mathclose{}} > \frac{{\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_1\right)\mathclose{}} + {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_2\right)\mathclose{}}}{2} = m
> \tag{1.43}$$
>
> No value of $\ell$ exceeds the maximum $m$, so two such vectors cannot exist.

> **NOTE:**
>
> **Example 1.12 (Two copies of the dose leave the maximum likelihood estimate undetermined)** The `dose` variable is the base-10 [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of the carbon disulphide concentration. Suppose that we also add the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the concentration, centered, as a second [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), with [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_2$. It equals the first predictor times ${\operatorname{log}\mathopen{}\left\{10\right\}\mathclose{}}$, the natural logarithm of 10, so the [columns of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{X}$ are not [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent), $\mathbf{X}$ does not have [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), and [Corollary 1.4](#cor-logistic-mle-unique) does not apply.
>
> [Figure 1.8](#fig-beetles-llik-ridge) shows the consequence: every pair of coefficients on a line gives the same, highest [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beta_mle <- coef(beetles_glm_grouped_centered)
> >
> > ridge_beetles <-
> >   tidyr::expand_grid(
> >     beta_1 = seq(0, 70, by = 1),
> >     beta_2 = seq(0, 30, by = 0.5)
> >   ) |>
> >   mutate(
> >     slope = beta_1 + log(10) * beta_2,
> >     llik = llik_beetles(beta_mle[[1]], slope, x = beetles$dose_c)
> >   )
> >
> > ggplot(ridge_beetles) +
> >   aes(x = beta_1, y = beta_2) +
> >   geom_contour_filled(aes(z = llik)) +
> >   geom_abline(
> >     intercept = beta_mle[["dose_c"]] / log(10),
> >     slope = -1 / log(10),
> >     color = "red",
> >     linewidth = 1
> >   ) +
> >   labs(
> >     x = expression(beta[1] ~ "(base-10 log dose)"),
> >     y = expression(beta[2] ~ "(natural log dose)"),
> >     fill = "log-likelihood"
> >   )
> > ```
> >
> > [![Contour plot of the beetles log-likelihood against the coefficient of the base-10 log dose, from 0 to 70, and the coefficient of the natural log dose, from 0 to 30. The contours are parallel straight bands that run from the upper left to the lower right. A solid red line along the middle of the highest band marks the coefficients that all maximize the log-likelihood.](fitting-logistic-regression-models_files/figure-revealjs/beetles-llik-ridge-1.png)](fitting-logistic-regression-models_files/figure-revealjs/beetles-llik-ridge-1.png "Figure 1.8: Log-likelihood of the beetles model with two copies of the dose, with the intercept term held at its estimate and a red line at the coefficients that maximize the log-likelihood")
> >
> > Figure 1.8: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the `beetles` model with two copies of the dose, with the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) held at its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and a red line at the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) that maximize the log-likelihood
>
> This code fits the model with both copies. R drops the second copy and reports `NA` for its coefficient:
>
> Show R code
>
> ``` downlit
> beetles_glm_redundant <-
>   beetles |>
>   mutate(ln_dose_c = log(10) * dose_c) |>
>   glm(
>     formula = cbind(died, survived) ~ dose_c + ln_dose_c,
>     family = "binomial"
>   )
> stopifnot(beetles_glm_redundant$converged)
> coef(beetles_glm_redundant)
> #> (Intercept)      dose_c   ln_dose_c 
> #>    0.743804   34.270326          NA
> ```

> **NOTE:**
>
> *Remark 1.1* (Every solution that Newton-Raphson reaches is a global maximum). By [Corollary 1.3](#cor-logistic-score-global-max), when the [Newton-Raphson algorithm](https://morrison-lab.github.io/sds/mle-data-examples.html#sec-newton-raphson) reaches a [solution of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation), that solution is a global [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), not merely a local optimum.

> **NOTE:**
>
> *Remark 1.2* (The linear and logistic Hessians have the same form).
>
> The [linear regression Hessian](#eq-lm-hess) is also minus the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) times a [diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) times the design matrix:
>
> $$\begin{aligned}
> \ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= -\frac{1}{\sigma^2} \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{(p+1) \times (p+1)}
> \\ &\quad \text{(linear-model Hessian)}
> \\
> &= -\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathopen{}\left(\frac{1}{\sigma^2} \mathbb{I}_{n}\right)\mathclose{}}_{n\times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
> \\ &\quad \text{(express the sum as a matrix product)}
> \end{aligned}
> \tag{1.44}$$
>
> The diagonal matrix in [Equation 1.44](#eq-linear-hess) does not depend on the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. In [Equation 1.37](#eq-logistic-hess) it does, because each [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) $\pi_i \cdot \mathopen{}\left(1 - \pi_i\right)\mathclose{}$ changes with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> **Exercise 1.5** Consider a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0, \ldots, \beta_p$, where $x_{i0} = 1$ for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$.
>
> Find the entry $\frac{\partial^2 \ell}{\partial \beta_j \partial \beta_k}$ of the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) ${\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}$.

> **NOTE:**
>
> *Solution 1.5* (Each entry of the logistic Hessian is a weighted sum of covariate products). The [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) holds the second [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell$:
>
> $$\begin{aligned}
> \underbrace{{\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}}_{(p+1) \times (p+1)}
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}_{(p+1) \times 1} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(the Hessian is the derivative of the score)}
> \\
> &= \begin{bmatrix}
> \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial \beta_0}
> & \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial \beta_1}
> & \cdots
> & \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial \beta_p}
> \end{bmatrix}
> \\ &\quad \text{(differentiate one column at a time)}
> \\
> &= \underbrace{\begin{bmatrix}
> \frac{\partial^2 \ell}{\partial \beta_0^2}
> & \frac{\partial^2 \ell}{\partial \beta_0 \partial \beta_1}
> & \cdots
> & \frac{\partial^2 \ell}{\partial \beta_0 \partial \beta_p}
> \\
> \frac{\partial^2 \ell}{\partial \beta_1 \partial \beta_0}
> & \frac{\partial^2 \ell}{\partial \beta_1^2}
> & \cdots
> & \frac{\partial^2 \ell}{\partial \beta_1 \partial \beta_p}
> \\
> \vdots
> & \vdots
> & \ddots
> & \vdots
> \\
> \frac{\partial^2 \ell}{\partial \beta_p \partial \beta_0}
> & \frac{\partial^2 \ell}{\partial \beta_p \partial \beta_1}
> & \cdots
> & \frac{\partial^2 \ell}{\partial \beta_p^2}
> \end{bmatrix}}_{(p+1) \times (p+1)}
> \\ &\quad \text{(each score entry is a partial derivative of } \ell\text{)}
> \end{aligned}
> \tag{1.45}$$
>
> Let $\pi_i$ be the [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. According to [Theorem 1.7](#thm-logistic-hess), each entry of the Hessian is:
>
> $$\begin{aligned}
> \frac{\partial^2 \ell}{\partial \beta_j \partial \beta_k}
> &= -\sum_{i=1}^n{{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}} \cdot x_{ij} \cdot x_{ik}
> \\ &\quad \text{(one entry of each outer product } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \text{)}
> \\
> &= -\sum_{i=1}^n\pi_i \cdot \mathopen{}\left(1 - \pi_i\right)\mathclose{} \cdot x_{ij} \cdot x_{ik} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(Bernoulli conditional variance)}
> \end{aligned}
> \tag{1.46}$$

> **NOTE:**
>
> **Exercise 1.6** In the `beetles` model, the [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors) of beetle $i$ is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i = {(1, c_i)}^{\top}$, where $c_i$ is the beetle’s centered dose.
>
> Find the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) ${\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}$.

> **NOTE:**
>
> *Solution 1.6* (The beetles Hessian is a two-by-two matrix of weighted sums). Let $\pi_i$ be the [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of beetle $i$. Each beetle has weight $w_i \stackrel{\text{def}}{=}\pi_i \cdot \mathopen{}\left(1 - \pi_i\right)\mathclose{}$, its [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance). According to [Theorem 1.7](#thm-logistic-hess):
>
> $$\begin{aligned}
> \underbrace{{\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}}_{2 \times 2}
> &= -\sum_{i=1}^n\underbrace{w_i}_{1 \times 1} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{2 \times 2}
> \\ &\quad \text{(logistic Hessian)}
> \\
> &= -\sum_{i=1}^n\underbrace{w_i}_{1 \times 1} \underbrace{\begin{pmatrix}1 \\ c_i\end{pmatrix}}_{2 \times 1} \underbrace{\begin{pmatrix}1 & c_i\end{pmatrix}}_{1 \times 2}
> \\ &\quad \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i = {(1, c_i)}^{\top} \text{)}
> \\
> &= -\sum_{i=1}^nw_i \underbrace{\begin{pmatrix}1 & c_i \\ c_i & c_i^2\end{pmatrix}}_{2 \times 2}
> \\ &\quad \text{(multiply the two vectors)}
> \\
> &= \begin{bmatrix}
> -\sum_{i=1}^nw_i
> & -\sum_{i=1}^nw_i c_i
> \\
> -\sum_{i=1}^nw_i c_i
> & -\sum_{i=1}^nw_i c_i^2
> \end{bmatrix}
> \\ &\quad \text{(sum each entry)}
> \end{aligned}
> \tag{1.47}$$

Setting the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) to zero gives the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation):

$$\sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{{\mathopen{}\left(y_i - {\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}\right)\mathclose{}}}_{1 \times 1} = \mathbf{0}_{(p+1) \times 1}
\tag{1.48}$$

> **NOTE:**
>
> *Remark 1.3* (Why the logistic score equation has no closed-form solution).
>
> In [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) is [linear in](../chapters/Linear-models-overview.llms.md#eq-scorefun-linreg) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Rearranging a linear system isolates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, which gives the [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations).
>
> In [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ appears inside ${\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ in every term of [Equation 1.48](#eq-score-logistic). The equations are therefore non-linear in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. No rearrangement isolates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ on one side. A system of $p+1$ non-linear equations in $p+1$ unknowns has no general solution formula.
>
> The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is [concave](#thm-logistic-loglik-concave), so every [solution of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) the score equation is a [global maximum](#cor-logistic-score-global-max). Concavity does not give a formula for such a solution.
>
> Some models do have closed-form solutions. In the intercept-only model, the [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) is the log-odds of the [sample proportion](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) of the $y_i$ that equal 1.

The [Newton-Raphson algorithm](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) solves the score equation in steps instead. Each step replaces the current guess ${\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*$ by a new one, using the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) ([Equation 1.37](#eq-logistic-hess)) and the score function ([Equation 1.21](#eq-logit-score)) at the current guess:

$${\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*
\leftarrow {\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^* - {\mathopen{}\left(\ell''({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)
\tag{1.49}$$

> **NOTE:**
>
> **Example 1.13 (Newton-Raphson steps for the beetles model)** This code starts with both [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) at 0 and applies [Equation 1.49](#eq-logistic-newton-step) six times to the `beetles` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> Show R code
>
> ``` downlit
> beetles_design <- model.matrix(~dose, data = beetles_long)
>
> fitted_probs_at <- function(coefficients, design = beetles_design) {
>   linear_predictors <- design %*% coefficients
>   linear_predictors |>
>     drop() |>
>     plogis()
> }
>
> newton_step <- function(coefficients) {
>   probs <- fitted_probs_at(coefficients)
>   errors <- beetles_long$outcome - probs
>   variances <- probs * (1 - probs)
>   score <- crossprod(beetles_design, errors)
>   hessian <- -1 * crossprod(beetles_design, variances * beetles_design)
>   change <- solve(hessian, score) |> drop()
>   coefficients - change
> }
>
> loglik_at <- function(coefficients) {
>   probs <- fitted_probs_at(coefficients)
>   dbinom(beetles_long$outcome, size = 1, prob = probs, log = TRUE) |> sum()
> }
>
> start <- c(0, 0)
> newton_guesses <- purrr::accumulate(
>   1:6,
>   \(guess, step) newton_step(guess),
>   .init = start
> )
> intercepts <- purrr::map_dbl(newton_guesses, 1)
> slopes <- purrr::map_dbl(newton_guesses, 2)
> logliks <- purrr::map_dbl(newton_guesses, loglik_at)
> newton_steps <- tibble::tibble(
>   step = 0:6,
>   beta_0 = intercepts,
>   beta_1 = slopes,
>   loglik = logliks
> )
> tail(newton_steps, 1)
> ```
>
> [Table 1.4](#tbl-newton-raphson-beetles) lists every step. In this example, the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) rises at each step until it stops changing. The last step agrees with [`glm()`](https://rdrr.io/r/stats/glm.html), whose [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is -60.7175 and whose [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is 34.2703.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > newton_names <- c("Step", "$\\esttmp{\\beta}_0$", "$\\esttmp{\\beta}_1$", "$\\ell$")
> > knitr::kable(newton_steps, digits = 4, col.names = newton_names)
> > ```
> >
> > | Step | ${\widehat{\beta}}^*_0$ | ${\widehat{\beta}}^*_1$ |   $\ell$ |
> > |-----:|------------------------:|------------------------:|---------:|
> > |    0 |                  0.0000 |                  0.0000 | -333.404 |
> > |    1 |                -37.8564 |                 21.3374 | -200.010 |
> > |    2 |                -53.8532 |                 30.3835 | -187.274 |
> > |    3 |                -59.9652 |                 33.8442 | -186.247 |
> > |    4 |                -60.7078 |                 34.2648 | -186.235 |
> > |    5 |                -60.7175 |                 34.2703 | -186.235 |
> > |    6 |                -60.7175 |                 34.2703 | -186.235 |
> >
> > Table 1.4: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the `beetles` model after each [Newton-Raphson](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) step
>
> [Figure 1.9](#fig-newton-raphson-beetles) shows the [fitted curve](../chapters/Linear-models-overview.llms.md#def-fitted-value) after each step. The first three steps make almost all of the change.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dose_grid <- seq(1.65, 1.9, by = 0.002)
> > grid_design <- cbind(1, dose_grid)
> > newton_curves <- newton_guesses[1:4] |>
> >   purrr::map(\(guess) {
> >     grid_probs <- fitted_probs_at(guess, design = grid_design)
> >     tibble::tibble(dose = dose_grid, prob = grid_probs)
> >   }) |>
> >   purrr::set_names(0:3) |>
> >   dplyr::bind_rows(.id = "step")
> > ggplot2::ggplot(newton_curves) +
> >   ggplot2::aes(x = dose, y = prob) +
> >   ggplot2::geom_line(ggplot2::aes(color = step, linetype = step)) +
> >   ggplot2::geom_point(ggplot2::aes(y = pct), data = beetles) +
> >   ggplot2::labs(
> >     x = "log10 of the dose (mg/L)",
> >     y = "Probability of death",
> >     color = "Step",
> >     linetype = "Step"
> >   )
> > ```
> >
> > [![Proportion of beetles killed against log10 dose. The curve for step 0 is flat at one half. The curves for steps 1, 2 and 3 are S-shaped and get steeper, and the curve for step 3 passes close to the observed proportions.](fitting-logistic-regression-models_files/figure-revealjs/newton-raphson-beetles-plot-1.png)](fitting-logistic-regression-models_files/figure-revealjs/newton-raphson-beetles-plot-1.png "Figure 1.9: Fitted curves after the first three Newton-Raphson steps, with the observed proportions as dots. Step 0 is the starting guess.")
> >
> > Figure 1.9: [Fitted curves](../chapters/Linear-models-overview.llms.md#def-fitted-value) after the first three [Newton-Raphson](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) steps, with the [observed proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as dots. Step 0 is the starting guess.

[`glm()`](https://rdrr.io/r/stats/glm.html) takes [the same kind of step](https://morrison-lab.github.io/sds/logistic-inference.html#thm-irls-newton) from a different starting guess. Setting `glm.control(trace = TRUE)` prints the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) after each iteration:

``` downlit
beetles_glm_ungrouped <-
  beetles_long |>
  glm(
    control = glm.control(trace = TRUE),
    formula = outcome ~ dose,
    family = "binomial"
  )
#> Deviance = 383.249 Iterations - 1
#> Deviance = 372.921 Iterations - 2
#> Deviance = 372.472 Iterations - 3
#> Deviance = 372.471 Iterations - 4
#> Deviance = 372.471 Iterations - 5
```

`beetles_long` has one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each beetle, so the printed deviance compares the model with a [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) that has one mean for each beetle. That saturated model fits every 0 and 1 exactly, so its [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is 0, and the printed deviance is $-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$. The algorithm stops once the deviance changes very little between iterations.

[Table 1.5](#tbl-beetles-glm-ungrouped) and [Table 1.6](#tbl-beetles-glm-ungrouped-vcov) show the fitted model and the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the estimates, respectively.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_ungrouped |> summary()
> #> 
> #> Call:
> #> glm(formula = outcome ~ dose, family = "binomial", data = beetles_long, 
> #>     control = glm.control(trace = TRUE))
> #> 
> #> Coefficients:
> #>             Estimate Std. Error z value Pr(>|z|)    
> #> (Intercept)   -60.72       5.18   -11.7   <2e-16 ***
> #> dose           34.27       2.91    11.8   <2e-16 ***
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #> (Dispersion parameter for binomial family taken to be 1)
> #> 
> #>     Null deviance: 645.44  on 480  degrees of freedom
> #> Residual deviance: 372.47  on 479  degrees of freedom
> #> AIC: 376.5
> #> 
> #> Number of Fisher Scoring iterations: 5
> ```
>
> Table 1.5: Fitted model for `beetles` data

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_ungrouped |> vcov()
> #>             (Intercept)      dose
> #> (Intercept)     26.8393 -15.08189
> #> dose           -15.0819   8.48041
> ```
>
> Table 1.6: Parameter estimate covariance matrix for `beetles` data

# 2 Inference for logistic regression models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Inference for Logistic Regression*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-06.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-3%20Inference%20for%20Logistic%20Regression.pdf)) covers [likelihood ratio tests](../chapters/multiple-logistic-regression.llms.md#def-lrt) for [nested models](../chapters/linear-models-fit-and-selection.llms.md#def-nested-lm), [Wald tests](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), and [interaction terms](../chapters/Intro-to-GLMs.llms.md#def-interaction), using the Evans County heart disease data [\[1\]](#ref-rocke2021epi204).

## 2.1 Inference for individual predictor coefficients

### 2.1.1 Wald tests and confidence intervals

By [the central limit theorem for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle), the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}_{k}$ of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). See also the [table of Gaussian vs. MLE-based tests](https://morrison-lab.github.io/sds/intro-MLEs.html#tbl-gaussian-vs-mle-tests).

#### Wald test statistic

To [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) $H_0: \beta_{k} = \beta_{k,0}$ (typically $\beta_{k,0} = 0$), we use the [Wald statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test):

$$z_k = \frac{\hat{\beta}_{k} - \beta_{k,0}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_{k}\right)\mathclose{}}}
\tag{2.1}$$

Under $H_0$, this [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) has approximately a [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample):

$$z_k \; \dot\sim \; {\operatorname{N}\mathopen{}\left(0, 1\right)\mathclose{}}
\tag{2.2}$$

#### Confidence intervals for regression coefficients

The ends of the approximate 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for $\beta_{k}$ are:

$$\hat{\beta}_{k} \pm 1.96 \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_{k}\right)\mathclose{}}
\tag{2.3}$$

[The sds result for a logistic coefficient](https://morrison-lab.github.io/sds/logistic-inference.html#cor-logistic-wald) gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_{k}\right)\mathclose{}}$ in terms of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) and the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value).

#### Confidence intervals for exponentiated coefficients

By the invariance property of [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) [\[5, p. 14\]](#ref-dobson4e), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$ is ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_{k}\right\}\mathclose{}}$.

The interpretation of ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$ depends on the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

- **Coefficient of a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) (**$k \ne 0$): if $x_k$ is in no other term of the model, then ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$ is an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR). It is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) at two values of $x_k$ that are one unit apart, with the same values of every other covariate.
- **[Intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) (**$k = 0$): ${\operatorname{exp}\mathopen{}\left\{\beta_{0}\right\}\mathclose{}}$ is the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) when every covariate equals zero. These baseline odds are not an odds ratio.

To get a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$, we [exponentiate](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) the two ends of a 95% confidence interval for $\beta_{k}$. [Theorem 2.1](#thm-ci-exp-coef) shows that the new [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) keeps the [coverage](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) of the old one.

> **NOTE:**
>
> **Theorem 2.1 (Exponentiating an interval for a coefficient keeps its coverage)** Let $\mathopen{}\left[L, U\right]\mathclose{}$ be a [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for $\beta_{k}$, where $\beta_{k}$ is a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). [Exponentiating](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) this [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) keeps its [coverage](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability): the interval between the [exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) covers ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$ as often as $\mathopen{}\left[L, U\right]\mathclose{}$ covers $\beta_{k}$:
>
> $${\Pr\mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}} \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}} = {\Pr\mathopen{}\left(\beta_{k} \in \mathopen{}\left[L, U\right]\mathclose{}\right)\mathclose{}} \tag{2.4}$$

> **NOTE:**
>
> *Proof*. The [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is strictly increasing, so ${\operatorname{exp}\mathopen{}\left\{\beta_{k}\right\}\mathclose{}}$ is between ${\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}$ and ${\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}$ [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) $\beta_{k}$ is between $L$ and $U$. The two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in [Equation 2.4](#eq-ci-exp-coef-coverage) are therefore the same event, which has one [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).

> **NOTE:**
>
> **Example 2.1 (Wald interval for the beetle dose coefficient, by hand)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), this code computes the 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of dose, and then [exponentiates](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) as in [Theorem 2.1](#thm-ci-exp-coef):
>
> Show R code
>
> ``` downlit
> dose_coef <- coef(beetles_glm_ungrouped)[["dose"]]
> dose_se <- vcov(beetles_glm_ungrouped)["dose", "dose"] |> sqrt()
> dose_lower <- dose_coef - 1.96 * dose_se
> dose_upper <- dose_coef + 1.96 * dose_se
> or_lower <- exp(dose_lower)
> or_upper <- exp(dose_upper)
> c(lower = dose_lower, upper = dose_upper)
> #>   lower   upper 
> #> 28.5626 39.9781
> c(lower = or_lower, upper = or_upper)
> #>       lower       upper 
> #> 2.53847e+12 2.30280e+17
> ```
>
> The exponentiated endpoints are very large. They compare the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of death at two doses that are one unit apart, but the doses in the experiment run only from 1.69 to 1.88. A comparison of two doses between these values, as in [Example 2.6](#exm-ci-OR), is more useful.

### 2.1.2 Wald tests and confidence intervals in R

In R, [`parameters()`](https://easystats.github.io/parameters/reference/model_parameters.html) from the `parameters` package computes [Wald tests](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) for the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression). Its `ci_method` setting chooses the kind of [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval):

- **`ci_method = "wald"`** gives the [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) in [Equation 2.3](#eq-logistic-wald-ci), as in [Table 2.1](#tbl-beetles-wald-tests).
- **`ci_method = "profile"`**, the default for a [`glm()`](https://rdrr.io/r/stats/glm.html) fit, finds the [interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from the [profile log-likelihood](https://morrison-lab.github.io/sds/mle-models.html#def-profile-loglik) instead.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_ungrouped |>
>   parameters(ci_method = "wald") |>
>   print_md()
> ```
>
> | Parameter   | Log-Odds |  SE  |      95% CI      |   z    |    p    |
> |:------------|:--------:|:----:|:----------------:|:------:|:-------:|
> | (Intercept) |  -60.72  | 5.18 | (-70.87, -50.56) | -11.72 | \< .001 |
> | dose        |  34.27   | 2.91 |  (28.56, 39.98)  | 11.77  | \< .001 |
>
> Table 2.1: [Wald tests](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and 95% [Wald confidence intervals](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for beetle deaths by dose.

Pass `exponentiate = TRUE` to [`parameters()`](https://easystats.github.io/parameters/reference/model_parameters.html) to report exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), as in [Table 2.2](#tbl-beetles-wald-tests-OR).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_ungrouped |>
>   parameters(ci_method = "wald", exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter   | Odds Ratio |    SE    |        95% CI        |   z    |    p    |
> |:------------|:----------:|:--------:|:--------------------:|:------:|:-------:|
> | (Intercept) |  4.27e-27  | 2.21e-26 | (1.66e-31, 1.10e-22) | -11.72 | \< .001 |
> | dose        |  7.65e+14  | 2.23e+15 | (2.54e+12, 2.30e+17) | 11.77  | \< .001 |
>
> Table 2.2: Exponentiated [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and their 95% [Wald confidence intervals](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci), for the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for beetle deaths by dose.

## 2.2 Inference for predicted probabilities

> **NOTE:**
>
> **Exercise 2.1** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathopen{}\left[L, U\right]\mathclose{}$ be a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) ${\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.
>
> Derive a 95% confidence interval for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\Pr\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$.

> **NOTE:**
>
> *Solution 2.1*. One approach is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) plus or minus 1.96 [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE). That approach needs the standard error of the estimated probability, which the [delta method](https://en.wikipedia.org/wiki/Delta_method) approximates, and its [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) can extend below 0 or above 1.
>
> Transforming the given interval for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) avoids both problems. The [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) has a positive [derivative](../chapters/logistic-regression.llms.md#cor-deriv-expit), so it is strictly increasing and keeps values in the same order:
>
> $$\mathopen{}\left({\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \mathopen{}\left[L, U\right]\mathclose{}\right)\mathclose{}
> \iff
> \mathopen{}\left({\operatorname{expit}\mathopen{}\left\{{\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} \in \mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{expit}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}
> \tag{2.5}$$
>
> Therefore:
>
> $$\begin{aligned}
> &{\Pr\mathopen{}\left({\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{expit}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}}
> \\ &= {\Pr\mathopen{}\left({\operatorname{expit}\mathopen{}\left\{{\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} \in \mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{expit}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(the probability is the expit of the log-odds)}
> \\ &= {\Pr\mathopen{}\left({\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \mathopen{}\left[L, U\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(the two events are the same)}
> \\ &\ge 0.95
> \\ &\quad \text{(definition of a 95\% confidence interval)}
> \end{aligned}
> \tag{2.6}$$
>
> A 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the probability is therefore:
>
> $${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{expit}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{} \tag{2.7}$$

> **NOTE:**
>
> **Theorem 2.2 (Applying expit to an interval for the log-odds gives an interval for the probability)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathopen{}\left[L, U\right]\mathclose{}$ be a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) ${\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. Then the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) between the [expits](../chapters/binary-outcome-associations.llms.md#def-expit) of its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is a 95% confidence interval for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$:
>
> $${\Pr\mathopen{}\left({\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{expit}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}} \ge 0.95 \tag{2.8}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.1](#exr-ci-prob), worked in [Solution 2.1](#sol-ci-prob).

> **NOTE:**
>
> **Example 2.2 (Confidence interval for a beetle mortality probability)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), this code first computes a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at dose 1.8. Then it applies the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) to the two [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), according to [Theorem 2.2](#thm-ci-prob):
>
> Show R code
>
> ``` downlit
> ex_pred <- predict(
>   beetles_glm_ungrouped,
>   newdata = data.frame(dose = 1.8),
>   type = "link",
>   se.fit = TRUE
> )
> ex_ci_logodds_exact <- ex_pred$fit + c(-1, 1) * 1.96 * ex_pred$se.fit
> ex_ci_logodds <- round(ex_ci_logodds_exact, 3)
> ex_ci_prob <- plogis(ex_ci_logodds_exact) |> round(3)
> ex_prob <- plogis(ex_pred$fit) |> round(3)
> rbind(ex_ci_logodds, ex_ci_prob)
> #>                [,1]  [,2]
> #> ex_ci_logodds 0.685 1.253
> #> ex_ci_prob    0.665 0.778
> ```
>
> - The 95% confidence interval for the log-odds is $\mathopen{}\left[0.685, 1.253\right]\mathclose{}$.
> - The 95% confidence interval for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death is $\mathopen{}\left[0.665, 0.778\right]\mathclose{}$. It lies between 0 and 1, and it contains the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) probability, 0.725.

> **NOTE:**
>
> **Exercise 2.2** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}$.
>
> Derive an approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the log-odds ${\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ from a large [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).

> **NOTE:**
>
> *Solution 2.2*. According to the [central limit theorem for maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle), $\hat{\beta}$ has approximately a [Gaussian distribution](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn) centered at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the entries of $\hat{\beta}$, and [a linear combination of jointly Gaussian variables is Gaussian](https://en.wikipedia.org/wiki/Multivariate_normal_distribution#Affine_transformation). So $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}$ is approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), centered at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} = {\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$.
>
> Dividing its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) by its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) gives approximately a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variable, which lies between $-1.96$ and $1.96$ with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) about 0.95:
>
> $$\begin{aligned}
> 0.95
> &\approx {\Pr\mathopen{}\left(\frac{{\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} - {\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}} \in \mathopen{}\left[-1.96, 1.96\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(standard Gaussian quantiles)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} - {\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}} \in 0 \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by the estimated standard error)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left({\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} - \widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}} \in 0 \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by } -1 \text{; the interval is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left({\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \in \widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(add the estimated log-odds)}
> \end{aligned}
> \tag{2.9}$$
>
> An approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the log-odds is therefore:
>
> $$\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} \pm 1.96 \, {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}} \tag{2.10}$$

> **NOTE:**
>
> **Theorem 2.3 (An approximate interval for the log-odds is the estimate plus or minus 1.96 standard errors)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}$.
>
> For large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), an approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the log-odds ${\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ is the estimated log-odds plus or minus 1.96 estimated standard errors:
>
> $$\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}} \tag{2.11}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.2](#exr-logodds-ci), worked in [Solution 2.2](#sol-logodds-ci).

> **NOTE:**
>
> **Example 2.3 (Confidence interval for a beetle log-odds)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), this code applies [Theorem 2.3](#thm-ci-logodds) at dose 1.8. It uses the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) from [`predict()`](https://rdrr.io/r/stats/predict.html). As a check, it also computes the standard error from the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x):
>
> Show R code
>
> ``` downlit
> ex_pred <- predict(
>   beetles_glm_ungrouped,
>   newdata = data.frame(dose = 1.8),
>   type = "link",
>   se.fit = TRUE
> )
> ex_logodds <- round(ex_pred$fit, 3)
> ex_ci_predict <- round(ex_pred$fit + c(-1, 1) * 1.96 * ex_pred$se.fit, 3)
> ex_x <- c(1, 1.8)
> ex_logodds_vcov <- sum(ex_x * coef(beetles_glm_ungrouped))
> ex_se_vcov <- sqrt(drop(t(ex_x) %*% vcov(beetles_glm_ungrouped) %*% ex_x))
> ex_ci_vcov <- round(ex_logodds_vcov + c(-1, 1) * 1.96 * ex_se_vcov, 3)
> rbind(ex_ci_predict, ex_ci_vcov)
> #>                [,1]  [,2]
> #> ex_ci_predict 0.685 1.253
> #> ex_ci_vcov    0.685 1.253
> ```
>
> The estimated [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) is 0.969, with 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) $\mathopen{}\left[0.685, 1.253\right]\mathclose{}$. The covariance matrix gives the same [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).

> **NOTE:**
>
> **Exercise 2.3** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}$, and let $\hat{\Sigma}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\Sigma$. Let $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.
>
> Express the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}$ in terms of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\hat{\Sigma}$.

> **NOTE:**
>
> *Solution 2.3*. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $${{\color{green}{{\operatorname{SE}\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}} =
> \sqrt{{{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}}}
> \tag{2.12}$$
>
> Since $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), the [variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) result gives:
>
> $$\begin{aligned}
> {{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}}
> &= {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}\right)\mathclose{}}
> && \text{(estimated log-odds)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> && \text{(variance of a linear combination)}
> \\
> &= {{\color{red}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> && \text{(notation } \Sigma= {\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{2.13}$$
>
> Expanding [Equation 2.13](#eq-var-logodds) out of matrix-vector notation, we have:
>
> $$\begin{aligned}
> {{\color{red}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> &= \sum_{j=1}^{p}\sum_{k=1}^{p} x_j \Sigma_{jk} x_k
> && \text{(matrix multiplication)}
> \\
> &= {{\color{red}{\sum_{j=1}^{p}\sum_{k=1}^{p} x_j {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_j,\hat{\beta}_k\right)\mathclose{}} x_k}}}
> && \text{(entries of } \Sigma\text{)}
> \end{aligned}
> \tag{2.14}$$
>
> We do not know $\Sigma$. By the invariance property of [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), we replace it in [Equation 2.13](#eq-var-logodds) with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\Sigma}$:
>
> $${{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}}
> = {{\color{orange}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> \tag{2.15}$$
>
> Then [Equation 2.12](#eq-se-sqrt-var-logodds) gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):
>
> $$\begin{aligned}
> {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}}
> &= \sqrt{{{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}}}
> && \text{(take the square root)}
> \\
> &= {{\color{teal}{\sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}
> && \text{(substitute the estimated variance)}
> \end{aligned}
> \tag{2.16}$$

> **NOTE:**
>
> **Theorem 2.4 (The variance of the estimated log-odds is a quadratic form in the covariate pattern)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}$ of the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}$. Let $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}$ is a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${\operatorname{Var}\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \tag{2.17}$$

> **NOTE:**
>
> *Proof*. [Equation 2.13](#eq-var-logodds) in the solution to [Exercise 2.3](#exr-se-logodds) proves this result.

> **NOTE:**
>
> **Example 2.4 (Variance of an estimated beetle log-odds)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), this code applies [Theorem 2.4](#thm-var-logodds) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$, with the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\hat{\Sigma}$ in place of $\Sigma$. As a check, it also [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) from [`predict()`](https://rdrr.io/r/stats/predict.html):
>
> Show R code
>
> ``` downlit
> ex_x <- c(1, 1.8)
> ex_var_exact <- drop(t(ex_x) %*% vcov(beetles_glm_ungrouped) %*% ex_x)
> ex_pred <- predict(
>   beetles_glm_ungrouped,
>   newdata = data.frame(dose = 1.8),
>   type = "link",
>   se.fit = TRUE
> )
> ex_var_quadratic <- round(ex_var_exact, 5)
> ex_var_predict <- round(ex_pred$se.fit^2, 5)
> c(quadratic_form = ex_var_quadratic, predict = ex_var_predict)
> #> quadratic_form        predict 
> #>        0.02104        0.02104
> ```
>
> Both calculations give an estimated [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of 0.02104.

> **NOTE:**
>
> **Theorem 2.5 (The estimated standard error of log-odds is the square root of a quadratic form)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\Sigma}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}$. Let $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}$ is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}}}} =
> {{\color{teal}{\sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}
> \tag{2.18}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.3](#exr-se-logodds), worked in [Solution 2.3](#sol-se-logodds).

> **NOTE:**
>
> **Example 2.5 (Standard error and confidence interval for a beetle log-odds)**
>
> This example applies [Theorem 2.5](#thm-est-se-logodds) to the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) ([fitted here](../chapters/logistic-regression.llms.md#tbl-beetles-model-ungrouped)). Consider the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$, for the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and a dose of 1.8:
>
> Show R code
>
> ``` downlit
> x_vec <- c(1, 1.8)
> sigma_hat <- vcov(beetles_glm_ungrouped)
> logodds_hat <- sum(x_vec * coef(beetles_glm_ungrouped))
> var_logodds <- t(x_vec) %*% sigma_hat %*% x_vec
> se_logodds <- drop(var_logodds) |> sqrt()
> ci_logodds <- logodds_hat + c(-1, 1) * 1.96 * se_logodds
> logodds_rounded <- round(logodds_hat, 3)
> se_logodds_rounded <- round(se_logodds, 3)
> ci_logodds_rounded <- round(ci_logodds, 3)
> ci_prob_rounded <- plogis(ci_logodds) |> round(3)
> rbind(ci_logodds_rounded, ci_prob_rounded)
> #>                     [,1]  [,2]
> #> ci_logodds_rounded 0.685 1.253
> #> ci_prob_rounded    0.665 0.778
> ```
>
> - The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) is $\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta} \approx 0.969$.
> - Its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}} = \sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}} \approx 0.145$.
> - The 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the log-odds is $\mathopen{}\left[0.685, 1.253\right]\mathclose{}$.
> - According to [Theorem 2.2](#thm-ci-prob), the [expits](../chapters/binary-outcome-associations.llms.md#def-expit) of its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) give a 95% confidence interval for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$: $\mathopen{}\left[0.665, 0.778\right]\mathclose{}$.
>
> These values match the dose of 1.8 in [Table 2.3](#tbl-beetles-pred-logodds). That table uses [`predict()`](https://rdrr.io/r/stats/predict.html) with `type = "link"` and `se.fit = TRUE`. It has the estimated log-odds and its estimated standard error for each covariate pattern.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(dplyr)
> > dose_values <- c(1.7, 1.8, 1.9)
> > new_doses <- tibble(dose = dose_values)
> >
> > pred_logodds <-
> >   beetles_glm_ungrouped |>
> >   predict(
> >     newdata = new_doses,
> >     type = "link",
> >     se.fit = TRUE
> >   )
> >
> > new_doses |>
> >   mutate(
> >     logodds_hat = pred_logodds$fit,
> >     se = pred_logodds$se.fit,
> >     ci_lower_logodds = logodds_hat - 1.96 * se,
> >     ci_upper_logodds = logodds_hat + 1.96 * se,
> >     pi_hat = plogis(logodds_hat),
> >     ci_lower_prob = plogis(ci_lower_logodds),
> >     ci_upper_prob = plogis(ci_upper_logodds)
> >   ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | dose | logodds_hat | se | ci_lower_logodds | ci_upper_logodds | pi_hat | ci_lower_prob | ci_upper_prob |
> > |---:|---:|---:|---:|---:|---:|---:|---:|
> > | 1.7 | -2.458 | 0.263 | -2.974 | -1.942 | 0.079 | 0.049 | 0.125 |
> > | 1.8 | 0.969 | 0.145 | 0.685 | 1.253 | 0.725 | 0.665 | 0.778 |
> > | 1.9 | 4.396 | 0.377 | 3.656 | 5.136 | 0.988 | 0.975 | 0.994 |
> >
> > Table 2.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) and [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death at three beetle doses, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 2.3 Inference for odds ratios

> **NOTE:**
>
> **Exercise 2.4** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathopen{}\left[L, U\right]\mathclose{}$ be a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}$ of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
>
> Derive a 95% confidence interval for the odds ratio $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$.

> **NOTE:**
>
> *Solution 2.4*. One approach is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) plus or minus 1.96 [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error), which the [central limit theorem for maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle) justifies in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample):
>
> $$\hat{\text{ϙ}}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\text{ϙ}}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right)\mathclose{}} \tag{2.19}$$
>
> That approach needs the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the estimated odds ratio, which the [delta method](https://en.wikipedia.org/wiki/Delta_method) approximates, and its [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) can extend below 0.
>
> Exponentiating the given interval for the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the odds ratio avoids both problems. The [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is strictly increasing, so it keeps values in the same order:
>
> $$\mathopen{}\left({\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} \in \mathopen{}\left[L, U\right]\mathclose{}\right)\mathclose{}
> \iff
> \mathopen{}\left({\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}\right\}\mathclose{}} \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}
> \tag{2.20}$$
>
> Therefore:
>
> $$\begin{aligned}
> &{\Pr\mathopen{}\left(\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}}
> \\ &= {\Pr\mathopen{}\left({\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}\right\}\mathclose{}} \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(the exponential undoes the logarithm)}
> \\ &= {\Pr\mathopen{}\left({\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} \in \mathopen{}\left[L, U\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(the two events are the same)}
> \\ &\ge 0.95
> \\ &\quad \text{(definition of a 95\% confidence interval)}
> \end{aligned}
> \tag{2.21}$$
>
> A 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the odds ratio is therefore:
>
> $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{} \tag{2.22}$$

> **NOTE:**
>
> **Theorem 2.6 (Exponentiating an interval for the log odds ratio gives an interval for the odds ratio)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathopen{}\left[L, U\right]\mathclose{}$ be a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}$ of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. Then the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) between the [exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is a 95% confidence interval for the odds ratio $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$:
>
> $${\Pr\mathopen{}\left(\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}\right)\mathclose{}} \ge 0.95 \tag{2.23}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.4](#exr-ci-OR), worked in [Solution 2.4](#sol-ci-OR).

> **NOTE:**
>
> **Example 2.6 (Confidence interval for a beetle odds ratio)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), compare a dose of 1.8 with a dose of 1.7: $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= {(1, 1.7)}^{\top}$, so $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(0, 0.1)}^{\top}$. This code computes a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}$, then exponentiates its [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) as in [Theorem 2.6](#thm-ci-OR):
>
> Show R code
>
> ``` downlit
> ex_dx <- c(0, 1.8 - 1.7)
> ex_logor <- sum(ex_dx * coef(beetles_glm_ungrouped))
> ex_se <- sqrt(drop(t(ex_dx) %*% vcov(beetles_glm_ungrouped) %*% ex_dx))
> ex_ci_logor <- ex_logor + c(-1, 1) * 1.96 * ex_se
> ex_or <- exp(ex_logor) |> round(2)
> ex_ci_or <- exp(ex_ci_logor) |> round(2)
> c(estimate = ex_or, lower = ex_ci_or[1], upper = ex_ci_or[2])
> #> estimate    lower    upper 
> #>    30.79    17.40    54.48
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 30.79, with 95% confidence interval $\mathopen{}\left[17.4, 54.48\right]\mathclose{}$. Every value in this [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is above 1, which reflects the higher [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of death at the higher dose.

> **NOTE:**
>
> **Exercise 2.5** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}$.
>
> Derive an approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}$, from a large [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).

> **NOTE:**
>
> *Solution 2.5*. According to [Corollary: Log odds ratio equals the difference in log-odds](../chapters/logistic-regression.llms.md#cor-log-or), the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds):
>
> $${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} = \Delta\eta \tag{2.24}$$
>
> So we need an [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) for $\Delta\eta$.
>
> According to the [central limit theorem for maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle), $\hat{\beta}$ has approximately a [Gaussian distribution](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn) centered at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) difference in log-odds $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the entries of $\hat{\beta}$, and [a linear combination of jointly Gaussian variables is Gaussian](https://en.wikipedia.org/wiki/Multivariate_normal_distribution#Affine_transformation). So $\widehat{\Delta\eta}$ is approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), centered at $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} = \Delta\eta$.
>
> Dividing its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) by its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) gives approximately a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variable, which lies between $-1.96$ and $1.96$ with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) about 0.95:
>
> $$\begin{aligned}
> 0.95
> &\approx {\Pr\mathopen{}\left(\frac{{\mathopen{}\left(\widehat{\Delta\eta} - \Delta\eta\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}} \in \mathopen{}\left[-1.96, 1.96\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(standard Gaussian quantiles)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\widehat{\Delta\eta} - \Delta\eta\right)\mathclose{}} \in 0 \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by the estimated standard error)}
> \\ &= {\Pr\mathopen{}\left(\mathopen{}\left(\Delta\eta- \widehat{\Delta\eta}\right)\mathclose{} \in 0 \pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: the estimand minus the estimate, not a deviation -->
> \\ &\quad \text{(multiply by } -1 \text{; the interval is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left(\Delta\eta\in \widehat{\Delta\eta}\pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(add the estimated difference)}
> \\ &= {\Pr\mathopen{}\left({\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} \in \widehat{\Delta\eta}\pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(the log odds ratio is the difference in log-odds)}
> \end{aligned}
> \tag{2.25}$$
>
> An approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the odds ratio is therefore:
>
> $$\widehat{\Delta\eta}\pm 1.96 \, {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}} \tag{2.26}$$

> **NOTE:**
>
> **Theorem 2.7 (An approximate interval for the log odds ratio is the estimate plus or minus 1.96 standard errors)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}$.
>
> For large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), an approximate 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), ${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}$, is the estimated difference in log-odds plus or minus 1.96 estimated standard errors:
>
> $$\widehat{\Delta\eta}\pm 1.96 \, {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}} \tag{2.27}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.5](#exr-or-diff-logodds), worked in [Solution 2.5](#sol-or-diff-logodds).

> **NOTE:**
>
> **Example 2.7 (Confidence interval for a beetle log odds ratio)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), compare a dose of 1.8 with a dose of 1.7: $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= {(1, 1.7)}^{\top}$, so $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(0, 0.1)}^{\top}$. This code applies [Theorem 2.7](#thm-ci-log-OR). Only the dose [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) enters $\widehat{\Delta\eta}$, so the same [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) should equal 0.1 times the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for that coefficient:
>
> Show R code
>
> ``` downlit
> ex_dx <- c(0, 1.8 - 1.7)
> ex_est <- sum(ex_dx * coef(beetles_glm_ungrouped))
> ex_se <- sqrt(drop(t(ex_dx) %*% vcov(beetles_glm_ungrouped) %*% ex_dx))
> ex_ci <- round(ex_est + c(-1, 1) * 1.96 * ex_se, 3)
> ex_ci_dose <- confint.default(beetles_glm_ungrouped)["dose", ]
> ex_ci_scaled <- round(0.1 * ex_ci_dose, 3)
> ex_logor_rounded <- round(ex_est, 3)
> rbind(ex_ci, ex_ci_scaled)
> #>              2.5 % 97.5 %
> #> ex_ci        2.856  3.998
> #> ex_ci_scaled 2.856  3.998
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 3.427, with 95% confidence interval $\mathopen{}\left[2.856, 3.998\right]\mathclose{}$. The interval for the dose coefficient, times 0.1, is $\mathopen{}\left[2.856, 3.998\right]\mathclose{}$.

> **NOTE:**
>
> **Exercise 2.6** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\beta}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}$, and let $\hat{\Sigma}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\Sigma$. Let $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
>
> Express the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}$ in terms of $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\hat{\Sigma}$.

> **NOTE:**
>
> *Solution 2.6*. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $${{\color{green}{{\operatorname{SE}\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}} =
> \sqrt{{{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}}}
> \tag{2.28}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ puts $\hat{\beta}$ in place of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in [Lemma: The difference in log-odds is linear in the covariates](../chapters/logistic-regression.llms.md#lem-diff-logodds). It is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). Therefore, the [variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) result gives:
>
> $$\begin{aligned}
> {{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}}
> &= {\operatorname{Var}\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}\right)\mathclose{}}
> && \text{(estimated difference)}
> \\
> &= {\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
> && \text{(variance of a linear combination)}
> \\
> &= {{\color{red}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> && \text{(notation } \Sigma= {\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{2.29}$$
>
> Expanding [Equation 2.29](#eq-var-diff-logodds) out of matrix-vector notation, we have:
>
> $$\begin{aligned}
> {{\color{red}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> &= \sum_{j=1}^{p}\sum_{k=1}^{p} \Delta x_j\, \Sigma_{jk}\, \Delta x_k
> \\ &\quad \text{(matrix multiplication)}
> \\
> &= {{\color{red}{\sum_{j=1}^{p}\sum_{k=1}^{p} {\mathopen{}\left(x_j - x^*_j\right)\mathclose{}} {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_j,\hat{\beta}_k\right)\mathclose{}} {\mathopen{}\left(x_k - x^*_k\right)\mathclose{}}}}}
> \\ &\quad \text{(entries of } \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ and } \Sigma\text{)}
> \end{aligned}
> \tag{2.30}$$
>
> We do not know $\Sigma$. By the invariance property of [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), we replace it in [Equation 2.29](#eq-var-diff-logodds) with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\Sigma}$:
>
> $${{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}}
> = {{\color{orange}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> \tag{2.31}$$
>
> Then [Equation 2.28](#eq-se-sqrt-var) gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):
>
> $$\begin{aligned}
> {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}}
> &= \sqrt{{{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}}}
> && \text{(take the square root)}
> \\
> &= {{\color{teal}{\sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
> && \text{(substitute the estimated variance)}
> \end{aligned}
> \tag{2.32}$$

> **NOTE:**
>
> **Theorem 2.8 (The variance of an estimated difference in log-odds is a quadratic form)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}\right)\mathclose{}}$ of the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}$. Let $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\widehat{\Delta\eta}$ is a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${\operatorname{Var}\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}} = {\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} \tag{2.33}$$

> **NOTE:**
>
> *Proof*. [Equation 2.29](#eq-var-diff-logodds) in the solution to [Exercise 2.6](#exr-se-diff-logodds) proves this result.

> **NOTE:**
>
> **Example 2.8 (Variance of an estimated difference in beetle log-odds)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), compare a dose of 1.8 with a dose of 1.7: $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= {(1, 1.7)}^{\top}$, so $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(0, 0.1)}^{\top}$. This code applies [Theorem 2.8](#thm-var-diff-logodds), using the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\hat{\Sigma}$ in place of $\Sigma$:
>
> Show R code
>
> ``` downlit
> ex_dx <- c(0, 1.8 - 1.7)
> ex_sigma <- vcov(beetles_glm_ungrouped)
> ex_var_quadratic <- drop(t(ex_dx) %*% ex_sigma %*% ex_dx) |> round(4)
> ex_var_slope <- round(0.1^2 * ex_sigma["dose", "dose"], 4)
> c(quadratic_form = ex_var_quadratic, from_dose = ex_var_slope)
> #> quadratic_form      from_dose 
> #>         0.0848         0.0848
> ```
>
> The [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) gives 0.0848. Because $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has a zero in the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) position, this [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) equals $0.1^2$ times the estimated variance of the dose [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), which is 0.0848.

> **NOTE:**
>
> **Theorem 2.9 (The estimated standard error of a difference in log-odds is the square root of a quadratic form)** In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\hat{\Sigma}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}$. Let $\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}$ is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}}}} =
> {{\color{teal}{\sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
> \tag{2.34}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2.6](#exr-se-diff-logodds), worked in [Solution 2.6](#sol-se-diff-logodds).

Compare [Theorem 2.9](#thm-est-se-diff-logodds) with [confidence intervals](../chapters/linear-models-inference.llms.md#sec-se-fitted).

> **NOTE:**
>
> **Example 2.9 (Standard error of an estimated difference in beetle log-odds)**
>
> For the `beetles` [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (`beetles_glm_ungrouped`), compare a dose of 1.8 with a dose of 1.7: $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}= {(1, 1.7)}^{\top}$, so $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(0, 0.1)}^{\top}$. This code applies [Theorem 2.9](#thm-est-se-diff-logodds):
>
> Show R code
>
> ``` downlit
> ex_dx <- c(0, 1.8 - 1.7)
> ex_est <- sum(ex_dx * coef(beetles_glm_ungrouped))
> ex_sigma <- vcov(beetles_glm_ungrouped)
> ex_var <- drop(t(ex_dx) %*% ex_sigma %*% ex_dx)
> ex_se <- sqrt(ex_var)
> ex_se_dose <- sqrt(ex_sigma["dose", "dose"])
> c(estimate = ex_est, std_error = ex_se, from_dose = 0.1 * ex_se_dose)
> #>  estimate std_error from_dose 
> #>  3.427033  0.291211  0.291211
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) is
>
> $$\widehat{\Delta\eta}= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\beta} \approx 3.427 \tag{2.35}$$
>
> and its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is
>
> $${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}} = \sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \approx 0.291 \tag{2.36}$$
>
> Because $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has a zero in the [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) position, this [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is also 0.1 times the estimated standard error of the dose [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). [Example 2.6](#exm-ci-OR) and [Example 2.7](#exm-ci-log-OR) use the same two numbers to compute 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) and its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log).

# Summary of definitions and results

## Log-likelihood and score function

Throughout this summary:

- $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(\beta_0, \beta_1, \ldots, \beta_p)}^{\top}$ is the $(p+1) \times 1$ [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), including the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)
- $\mathbf{X}$ is the $n\times (p+1)$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$
- $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ is the $n\times 1$ [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i \stackrel{\text{def}}{=}{\mathopen{}\left(y_i - \pi_i\right)\mathclose{}}$

[Log-likelihood component of one observation](#lem-logistic-loglik-component)

$$\ell_i(\pi_i) = y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1 + \omega_i\right\}\mathclose{}} \tag{2.37}$$

[Score function as a sum over observations](#lem-score-logistic), and [the score component of one observation](#thm-logistic-score-comp)

$$\begin{aligned}
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
\\
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
\end{aligned}
\tag{2.38}$$

**[Score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score)** ([thm](#thm-logistic-score-fn))

$$\begin{aligned}
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
&= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
\\
&= \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}
\end{aligned}
\tag{2.39}$$

## Maximum likelihood estimation

**Estimating equation** ([eq](#eq-score-logistic))

The [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation):

$$\sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{{\mathopen{}\left(y_i - {\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}\right)\mathclose{}}}_{1 \times 1}
= \mathbf{0}_{(p+1) \times 1}
\tag{2.40}$$

This estimating equation has no closed-form solution in general, so software computes $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ by numerical iteration.

**[Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian)** ([thm](#thm-logistic-hess), [eq](#eq-logistic-hess))

$$\begin{aligned}
\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
&= -\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{D}}_{n\times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
\\
\mathbf{D}
&= {\operatorname{diag}\mathopen{}\left({{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}\right)\mathclose{}}
\\
&= {\operatorname{diag}\mathopen{}\left(\pi_i \cdot \mathopen{}\left(1 - \pi_i\right)\mathclose{}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
\end{aligned}
\tag{2.41}$$

**[Concavity](#thm-logistic-loglik-concave)**: the Hessian is negative semi-definite for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ (negative definite when $\mathbf{X}$ has full column rank), so the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-convex) and every solution of the score equation is a [global maximum](#cor-logistic-score-global-max). When $\mathbf{X}$ has full column rank, there is [at most one](#cor-logistic-mle-unique) solution.

**Newton-Raphson update** ([Newton-Raphson method](https://morrison-lab.github.io/sds/mle-data-examples.html#sec-newton-raphson))

$$\underbrace{{\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*}_{(p+1) \times 1}
\leftarrow \underbrace{{\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*}_{(p+1) \times 1}
- \underbrace{{\mathopen{}\left(\ell''({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)\right)\mathclose{}}^{-1}}_{(p+1) \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)}_{(p+1) \times 1}
\tag{2.42}$$

**One-sample MLE for odds** ([thm](../chapters/binary-outcome-associations.llms.md#thm-est-odds)) $$\hat{\omega}= \frac{s}{n- s} \tag{2.43}$$

## Wald tests and confidence intervals for coefficients

**Wald test statistic** for $H_0: \beta_k = \beta_{k,0}$ ([CLT for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle)) $$z_k = \frac{\hat{\beta}_k - \beta_{k,0}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}} \tag{2.44}$$

$$z_k \ \dot{\sim} \ N(0,1) \text{ under } H_0 \tag{2.45}$$

**95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for** $\beta_k$ $$\hat{\beta}_k \pm 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}} \tag{2.46}$$

**95% confidence interval for** $\text{e}^{\beta_k}$ ([MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) invariance) $$\text{e}^{\hat{\beta}_k \pm 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}} \tag{2.47}$$

For $k \neq 0$, $e^{\beta_k}$ is an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR); for $k = 0$, $e^{\beta_0}$ is the baseline [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

## Inference for log-odds and odds ratios

[Estimated standard error of the log-odds](#thm-est-se-logodds)

$$\begin{aligned}
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}
&= \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}}_{1 \times (p+1)} \underbrace{\hat{\Sigma}}_{(p+1) \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{(p+1) \times 1}
\\
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}
&= \sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}
\end{aligned}
\tag{2.48}$$

[Estimated standard error of a difference in log-odds](#thm-est-se-diff-logodds)

$$\begin{aligned}
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
&= \underbrace{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top}}_{1 \times (p+1)} \underbrace{\hat{\Sigma}}_{(p+1) \times (p+1)} \underbrace{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}_{(p+1) \times 1}
\\
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
&= \sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
\end{aligned}
\tag{2.49}$$

**95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR)** ([eq](#eq-ci-OR-exp); details in [sec](#sec-or-inference))

[Exponentiate](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) the [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $L$ and $U$ of the confidence interval for $\Delta\eta$:

$$\begin{aligned}
L&= \widehat{\Delta\eta}- 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
\\
U&= \widehat{\Delta\eta}+ 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
\\
\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) &\in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}
\end{aligned}
\tag{2.50}$$

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

J. Starmer, “StatQuest with Josh Starmer.” YouTube channel. Available: <https://statquest.org/>

\[3\]

C. I. Bliss, “The calculation of the dosage-mortality curve,” *Annals of Applied Biology*, vol. 22, no. 1, pp. 134–167, 1935, doi: [10.1111/j.1744-7348.1935.tb07713.x](https://doi.org/10.1111/j.1744-7348.1935.tb07713.x).

\[4\]

S. Boyd and L. Vandenberghe, *Convex optimization*. Cambridge, UK: Cambridge University Press, 2004. Available: <https://web.stanford.edu/~boyd/cvxbook/>

\[5\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

Back to top
