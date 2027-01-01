# Summary of Regression Modeling Concepts

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 16:55:19 (UTC)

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

# 1 We use different probability models for different data types

- Binary outcomes: [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) models
- [Event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) outcomes: [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson)/[Negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) models
- Time-to-event outcomes: Survival models
- Catch-all: [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) models

# 2 We use different link functions to connect these models with covariates

- Bernoulli models: [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) link
- Count models: log link + [offset](https://morrison-lab.github.io/pds/distributions.html#def-offset)
- Survival models: log link
- Gaussian models: identity link

[Figure 2.1](#fig-model-diagrams) shows how the various models we have studied have analogous structures: each row uses model-specific transformations to connect the modeled quantity to a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \eta_0$.

> **NOTE:**
>
> [Linear](../chapters/Linear-models-overview.llms.md#def-lm-general-form) (Gaussian):
>
> $$\underbrace{\mu}_{\text{mean}}
> \underset{\xleftarrow[]{=}}{\xrightarrow[]{=}}
> \underbrace{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) }_{\substack{\text{linear}\\\text{predictor}}}
> = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \mu(0)$$
>
> [Logistic](../chapters/logistic-regression.llms.md#def-logistic-regression) (Binomial):
>
> $$\underbrace{\mu}_{\text{mean}}
> \underset{
>   \xleftarrow[\pi \cdot n]{}
> }{
>   \xrightarrow{\frac{\mu}{n}}
> }
> \underbrace{\pi}_{\text{probability}}
> \underset{
>   \xleftarrow[\frac{\omega}{1+\omega}]{}
> }{
>   \xrightarrow{\frac{\pi}{1-\pi}}
> }
> \underbrace{\omega}_{\text{odds}}
> \underset{
>   \xleftarrow[{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}]{}
> }{
>   \xrightarrow{{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}}
> }
> \underbrace{\eta}_{\text{log-odds}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \eta(0)$$
>
> Count ([Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson)):
>
> $$\underbrace{\mu}_{\text{mean}}
> \underset{
>   \xleftarrow[{\lambda}\cdot t]{}
> }{
>   \xrightarrow{\mu / t}
> }
> \underbrace{{\lambda}}_{\text{rate}}
> \underset{
>   \xleftarrow[{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}]{}
> }{
>   \xrightarrow{{\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}}}
> }
> \underbrace{\eta}_{\text{log-rate}}
> = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\operatorname{log}\mathopen{}\left\{{\lambda}(0)\right\}\mathclose{}}$$
>
> Survival ([Cox PH](../chapters/proportional-hazards-models.llms.md#def-ph-model)):
>
> $$\underbrace{\mu}_{\text{mean}}
> \xleftarrow[\int_{t=0}^{\infty}{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}dt}]{}
> \underbrace{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}_{\text{survival}}
> \underset{
>   \xleftarrow[{\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}]{}
> }{
>   \xrightarrow{-{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}}
> }
> \underbrace{{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}_{\text{cumulative hazard}}
> \underset{
>   \xleftarrow[\int_0^t {{\mathbb{h}}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\,du]{}
> }{
>   \xrightarrow{{\mathbb{H}}'\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> }
> \underbrace{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}_{\text{hazard}}
> \underset{
>   \xleftarrow[{\operatorname{exp}\mathopen{}\left\{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}]{}
> }{
>   \xrightarrow{{\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}}
> }
> \underbrace{{\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}_{\text{log-hazard}}
> = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {{\eta_0}\mathopen{}\left(t\right)\mathclose{}}
> \tag{2.1}$$
>
> Figure 2.1: Parallel structures of [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm) and survival models. Each row shows the transformation chain from the modeled quantity to the linear predictor $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \eta_0$, where $\eta_0$ denotes the model-specific intercept term, and $\eta_0(t)$ denotes the Cox PH baseline log-hazard term.

# 3 We use maximum likelihood estimation to fit models to data

- [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik)
- [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik)
- [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score)
- [hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian)

# 4 We use asymptotic normality of MLEs to quantify uncertainty about models

- [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf)
- [expected information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf)
- [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE)
- [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)
- [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value)

# 5 We use (log) likelihood ratios to compare models

Sometimes we adjust these comparisons for model size ([AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic))

# 6 The right analysis depends on the context

No single model fits every problem. Statistical models are tools that people built for particular purposes, so ask of each one when it is appropriate and when it is not. Answering that question takes knowledge of the subject, common sense, and experience, as well as statistics.

Many questions in this course have the same answer: “it depends”.

- The interpretation of a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) depends on the structure of the model.
- The reliability of a result depends on how close the model’s assumptions are to correct.
- A comparison between two groups depends on the values of any [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that [interact](../chapters/Intro-to-GLMs.llms.md#def-interaction) with the grouping variable.
- The choice of analysis depends on the research question, and on whether the goal is [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) or [causal inference](../chapters/causal-inference.llms.md).

# References

Back to top
