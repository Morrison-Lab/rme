# Goodness of Fit and Model Selection for Linear Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 6:44:37 (UTC)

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
include_reference_lines <- FALSE
```

This chapter measures how well a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md) describes the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and compares competing models.

> **NOTE:**
>
> From the [Linear (Gaussian) Models](../chapters/Linear-models-overview.llms.md) chapter:
>
> - the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#sec-understand-LMs) and how to [fit it](../chapters/Linear-models-overview.llms.md#sec-est-LMs)

# 1 Goodness of fit

## 1.1 AIC and BIC

Our discussion of [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) is adapted from Vittinghoff et al. [\[1, p. 398\]](#ref-vittinghoff2e) and Kleinbaum et al. [\[2, p. 861\]](#ref-kleinbaum2014applied).

When we use [likelihood ratio tests](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles), we are comparing how well different models fit the data.

Likelihood ratio tests require **nested** models: one must be a special case of the other.

[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) can be used to compare both nested and non-nested models.

### 1.1.1 Formulas

The [Akaike information criterion](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and the [Bayesian information criterion](https://morrison-lab.github.io/sds/model-validation.html#def-bic) are defined in the [statistics notes](https://morrison-lab.github.io/sds/):

$$\begin{aligned}
\operatorname{AIC}&\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*}% <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
\\
\operatorname{BIC}&\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
\end{aligned}
\tag{1.1}$$

- ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}}$ is the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) evaluated at the [maximum-likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}$.
- $p^{*}$ is the number of [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), including $\hat{\sigma}^2$ for [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) models.
- $n$ is the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).

### 1.1.2 Conceptual basis

Each criterion has two components:

- The fit term ($-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}}$): measures lack of fit — lower is better. A model with more parameters will always achieve a higher (or equal) log-likelihood on the observed data.

- The penalty term ($2 p^{*}$ for [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and $p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$ for [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic)): penalizes model complexity to guard against [overfitting](../chapters/predictor-selection.llms.md#def-overfitting).

Together, they balance **goodness of fit** against **parsimony**.

The AIC was introduced by Akaike [\[3\]](#ref-akaike1974new) and is grounded in information theory (specifically, the Kullback-Leibler divergence). The BIC was introduced by Schwarz [\[4\]](#ref-schwarz1978estimating) as an approximation to the Bayes factor for model comparison.

### 1.1.3 AIC vs. BIC

[Table 1.1](#tbl-aic-bic) compares the two criteria.

> **NOTE:**
>
> | Criterion | Penalty per parameter | Tends to select |
> |:---|:--:|:---|
> | [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) | $2$ | larger models |
> | [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) | ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$ | smaller models |
>
> Table 1.1: Penalties of [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), and the size of model that each one tends to select.

The [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) penalty exceeds the [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) penalty whenever ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} > 2$, i.e., when $n> \text{e}^{2} \approx 7.4$. In practice, BIC almost always penalizes additional [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) more heavily than AIC [\[1, p. 398\]](#ref-vittinghoff2e). With at least 8 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), BIC never chooses a model with more parameters than the model that AIC chooses, according to [Theorem: BIC never chooses a larger model than AIC](../chapters/automated-predictor-selection.llms.md#thm-bic-aic-size).

#### AIC in R

Show R code

``` downlit
-2 * logLik(bw_lm2) |> as.numeric() +
  2 * (length(coef(bw_lm2)) + 1) # sigma counts as a parameter here
#> [1] 323.159

AIC(bw_lm2)
#> [1] 323.159
```

#### BIC in R

Show R code

``` downlit
-2 * logLik(bw_lm2) |> as.numeric() +
  (length(coef(bw_lm2)) + 1) * log(nobs(bw_lm2))
#> [1] 329.049

BIC(bw_lm2)
#> [1] 329.049
```

### 1.1.4 Interpretation

- **Lower values are better.** There are no [hypothesis tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) or [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) associated with these criteria.

- To compare models, calculate the criterion for each model and choose the model with the **smallest value**.

- Burnham and Anderson’s guidelines for [nested models](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) compare each model’s [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) with the smallest AIC. A model has “substantial support” when its AIC is 1 to 2 units higher than the smallest AIC, “less support” when its AIC is 4 to 7 units higher, and “no support” when its AIC is more than 10 units higher. The guidelines might not fit non-nested models or a very large number of models [\[5\]](#ref-portet2020primer).

- Adding one [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) raises AIC by at most 2 units, even when the added [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is unrelated to the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) ([Corollary: Adding a parameter raises AIC by at most 2](../chapters/automated-predictor-selection.llms.md#cor-aic-increase) and [Example: A predictor unrelated to LDL never raises AIC by more than 2](../chapters/automated-predictor-selection.llms.md#exm-aic-noise-predictor)). An AIC that is less than 2 units higher therefore does not show that the added predictor matters.

- BIC tends to favor simpler models than AIC, especially when the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) is large: for each added [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), the BIC penalty is larger than the AIC penalty by ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2$.

## 1.2 (Residual) Deviance

Let $q$ be the number of distinct covariate combinations in a data set.

Show R code

``` downlit
bw_X_unique <-
  bw |>
  count(sex, age, sort = TRUE)

n_unique_bw <- nrow(bw_X_unique)
```

For example, in the `birthweight` data, there are $q = 12$ unique patterns ([Table 1.2](#tbl-bw-x-combos)).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_X_unique
> ```
>
> Table 1.2: Unique covariate combinations in the `birthweight` data, with replicate counts

> **NOTE:**
>
> **Definition 1.1 (Replicates)**
>
> If a given [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) has more than one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in a dataset, those observations are called **[replicates](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-replicates)** [\[6\]](#ref-wiktionary_replicates).

> **NOTE:**
>
> **Example 1.1 (Replicates in the `birthweight` data)** In the `birthweight` dataset, there are 2 [replicates](#def-replicates) of the combination “female, age 36” ([Table 1.2](#tbl-bw-x-combos)).

> **NOTE:**
>
> **Exercise 1.1 (Replicates in the `birthweight` data)** Which covariate pattern(s) in the `birthweight` data has the most replicates?

> **NOTE:**
>
> *Solution 1.1* (Replicates in the `birthweight` data). Two covariate patterns are tied for most replicates: males at age 40 weeks and females at age 40 weeks. 40 weeks is the usual length for human pregnancy (Polin et al. [\[7\]](#ref-polin2011fetal)), so this result makes sense.
>
> Show R code
>
> ``` downlit
> bw_X_unique |> dplyr::filter(n == max(n))
> ```

------------------------------------------------------------------------

### 1.2.1 Saturated models

The most complicated model we could fit would have one parameter (a mean) for each covariate pattern, plus a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) parameter. For the `birthweight` data, each covariate pattern is a combination $(s, a)$ of sex $S$ and gestational age $A$ that appears in the data, so this model has the structure:

$$\begin{aligned}
Y\mid S=s, A=a &\sim {\operatorname{N}\mathopen{}\left(\mu_{s,a}, \sigma^2\right)\mathclose{}}
\\
\mu_{s,a} &\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid S=s, A=a\right]\mathclose{}}} % <!-- check-informal-definitions: allow: names the means of this one model -->
\end{aligned}
\tag{1.2}$$

Each [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) pattern $(s, a)$ has its own mean parameter $\mu_{s,a}$, and all patterns share one variance parameter $\sigma^2$.

Written as a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with no [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) terms. There is one term for each pattern $(s', a')$ in the [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) set of patterns, $\mathcal{R}(S, A)$:

$${{\mathbb{E}\mathopen{}\left[Y \mid S=s, A=a\right]\mathclose{}}}
= \sum_{(s', a') \in \mathcal{R}(S, A)} \mu_{s',a'} {\mathbb{1}\mathopen{}\left(s=s', a=a'\right)\mathclose{}}
\tag{1.3}$$

The [R formula](https://cran.r-project.org/doc/manuals/r-release/R-intro.html#Formulae-for-statistical-models) `weight ~ sex:age - 1` fits that model, after converting `age` to a factor ([Table 1.3](#tbl-bw-model-sat)). Exactly one indicator equals 1 for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). So the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mu_{s,a}$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of $Y$ among the observations with pattern $(s, a)$.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> lm_max <-
>   bw |>
>   mutate(age = factor(age)) |>
>   lm(
>     formula = weight ~ sex:age - 1,
>     data = _
>   )
>
> lm_max |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter            | Coefficient |   SE   |       95% CI       | t(12) |    p    |
> |:---------------------|:-----------:|:------:|:------------------:|:-----:|:-------:|
> | sex (male) × age35   |   2925.00   | 187.92 | (2515.55, 3334.45) | 15.56 | \< .001 |
> | sex (female) × age36 |   2570.50   | 132.88 | (2280.98, 2860.02) | 19.34 | \< .001 |
> | sex (male) × age36   |   2625.00   | 187.92 | (2215.55, 3034.45) | 13.97 | \< .001 |
> | sex (female) × age37 |   2539.00   | 187.92 | (2129.55, 2948.45) | 13.51 | \< .001 |
> | sex (male) × age37   |   2737.50   | 132.88 | (2447.98, 3027.02) | 20.60 | \< .001 |
> | sex (female) × age38 |   2872.50   | 132.88 | (2582.98, 3162.02) | 21.62 | \< .001 |
> | sex (male) × age38   |   2982.00   | 108.50 | (2745.60, 3218.40) | 27.48 | \< .001 |
> | sex (female) × age39 |   2846.00   | 132.88 | (2556.48, 3135.52) | 21.42 | \< .001 |
> | sex (female) × age40 |   3152.25   | 93.96  | (2947.52, 3356.98) | 33.55 | \< .001 |
> | sex (male) × age40   |   3256.25   | 93.96  | (3051.52, 3460.98) | 34.66 | \< .001 |
> | sex (male) × age41   |   3292.00   | 187.92 | (2882.55, 3701.45) | 17.52 | \< .001 |
> | sex (female) × age42 |   3210.00   | 187.92 | (2800.55, 3619.45) | 17.08 | \< .001 |
>
> Table 1.3: Saturated model for the `birthweight` data

We call this model the **full**, **maximal**, or **saturated** model for this dataset.

> **NOTE:**
>
> **Definition 1.2 (Saturated model (full model, maximal model))**
>
> Consider a [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with $q$ distinct [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_q$, and an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) family (for example, Gaussian, Bernoulli, or Poisson). The **[saturated model](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-saturated-model)** for that dataset and family, also called the **full model** or **maximal model**, gives each distinct covariate pattern its own free [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) [\[8, p. 86\]](#ref-dobson4e):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right]\mathclose{}}} \stackrel{\text{def}}{=}\mu_k,
> \quad k = 1, \ldots, q
> \tag{1.4}$$
>
> Any [dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) of the family, such as $\sigma^2$ for the Gaussian family, is shared by all patterns.

The term “full model” has a second use: in model selection, it often means the model that includes all candidate predictors [\[8, Ch. 6\]](#ref-dobson4e). That model is generally smaller than the saturated model, which has one free mean parameter per covariate pattern.

[Definition 1.2](#def-saturated-model) describes a model structure. It does not say how to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean parameters.

> **NOTE:**
>
> **Example 1.2 (Saturated model for a small dataset)** Take six hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) at three [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), $x\in {\mathopen{}\left\{0, 1, 2\right\}\mathclose{}}$, with two [replicates](#def-replicates) per pattern. [Table 1.4](#tbl-saturated-model) and [Figure 1.1](#fig-saturated-model) show them.
>
> > **NOTE:**
> >
> > | $x$ | [Outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) | Mean outcome, $\hat{\mu}_{x}$ |
> > |:--:|:--:|:--:|
> > | 0 | 1, 3 | $(1 + 3)/2 = 2$ |
> > | 1 | 5, 7 | $(5 + 7)/2 = 6$ |
> > | 2 | 6, 8 | $(6 + 8)/2 = 7$ |
> >
> > Table 1.4: [Outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of six hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) at each of the three [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > saturated_example <- tibble::tribble(
> >   ~x, ~y,
> >   0, 1,
> >   0, 3,
> >   1, 5,
> >   1, 7,
> >   2, 6,
> >   2, 8
> > )
> > saturated_example |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = x, y = y) +
> >   ggplot2::geom_smooth(
> >     method = "lm", formula = y ~ x, se = FALSE,
> >     color = "black", linetype = "dashed", linewidth = 0.5
> >   ) +
> >   ggplot2::stat_summary(
> >     fun = mean, geom = "crossbar", width = 0.3, color = "#D55E00"
> >   ) +
> >   ggplot2::geom_point(size = 2) +
> >   ggplot2::labs(x = "Covariate x", y = "Outcome y")
> > ```
> >
> > [![Six dots, two at each covariate value 0, 1, and 2. A short horizontal bar halfway between each pair marks its mean. The bars are at 2, 6, and 7, and a dashed straight line misses all three.](linear-models-fit-and-selection_files/figure-revealjs/saturated-model-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/saturated-model-plot-1.png "Figure 1.1: Six hypothetical observations (dots). The bars mark the fitted values of the saturated model, and the dashed line is the least-squares straight line.")
> >
> > Figure 1.1: Six hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) (dots). The bars mark the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the [saturated model](#def-saturated-model), and the dashed line is the [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) straight line.
>
> The Gaussian [saturated model](#def-saturated-model) for these data has three mean parameters, $\mu_0$, $\mu_1$, and $\mu_2$, plus one [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) parameter $\sigma^2$. The [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of each mean parameter is the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of its pattern in [Table 1.4](#tbl-saturated-model).

> **NOTE:**
>
> **Example 1.3 (A model that is not saturated (counterexample))**
>
> For the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as [Example 1.2](#exm-saturated-model), the [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) ${{\mathbb{E}\mathopen{}\left[Y \mid X= x\right]\mathclose{}}} = \beta_0 + \beta_1 x$ has only two mean [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), fewer than the three [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The three [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) in [Table 1.4](#tbl-saturated-model) do not lie on a straight line: the first two [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) by 4, and the last two differ by 1. So no choice of $\beta_0$ and $\beta_1$ reproduces all three means, and this model is not saturated. The dashed line in [Figure 1.1](#fig-saturated-model) shows its [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit.

> **NOTE:**
>
> **Theorem 1.1 (The Gaussian saturated model estimates each pattern’s mean by its sample mean)** Suppose that the [saturated model](#def-saturated-model) for a [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) with a common [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let $y_{k1}, \ldots, y_{km_k}$ be the outcomes of the $m_k$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k$. Then the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu_k$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${{\bar{y}}_{k}}$ of those outcomes:
>
> $$\hat{\mu}_k = {{\bar{y}}_{k}} \tag{1.5}$$

> **NOTE:**
>
> *Proof*. For [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) with a common [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) are the values that [minimize the residual sum of squares](https://morrison-lab.github.io/sds/least-squares-likelihood.html#cor-mle-ols). In the [saturated model](#def-saturated-model), that [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) has one part for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern):
>
> $$\operatorname{RSS}\mathopen{}\left(\mu_1, \ldots, \mu_q\right)\mathclose{} = \sum_{k=1}^{q} \sum_{j=1}^{m_k} {\mathopen{}\left(y_{kj} - \mu_k\right)\mathclose{}}^{2} \tag{1.6}$$
>
> Each part contains only its own mean $\mu_k$, so each part can be minimized separately. Part $k$ has this [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative):
>
> $$\begin{aligned}
> &\frac{\partial}{\partial \mu_k} \sum_{j=1}^{m_k} {\mathopen{}\left(y_{kj} - \mu_k\right)\mathclose{}}^{2}
> \\
> &= \sum_{j=1}^{m_k} \frac{\partial}{\partial \mu_k} {\mathopen{}\left(y_{kj} - \mu_k\right)\mathclose{}}^{2}
> && \text{(derivative of a sum)}
> \\
> &= \sum_{j=1}^{m_k} \mathopen{}\left(-2\right)\mathclose{} {\mathopen{}\left(y_{kj} - \mu_k\right)\mathclose{}}
> && \text{(chain rule)}
> \\
> &= -2 \sum_{j=1}^{m_k} {\mathopen{}\left(y_{kj} - \mu_k\right)\mathclose{}}
> && \text{(factor out } -2 \text{)}
> \\
> &= -2 \mathopen{}\left(\sum_{j=1}^{m_k} y_{kj} - m_k \mu_k\right)\mathclose{}
> && \text{(sum of a difference)}
> \\
> &= -2 \mathopen{}\left(m_k {{\bar{y}}_{k}} - m_k \mu_k\right)\mathclose{}
> && \text{(definition of the sample mean)}
> \\
> &= 2 m_k \mathopen{}\left(\mu_k - {{\bar{y}}_{k}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a subtraction whose sign matters, not a deviation -->
> && \text{(factor out } -m_k \text{)}
> \end{aligned}
> \tag{1.7}$$
>
> This derivative is negative when $\mu_k$ is less than ${{\bar{y}}_{k}}$, zero when they are equal, and positive when $\mu_k$ is greater. So part $k$ is smallest at $\mu_k = {{\bar{y}}_{k}}$.

> **NOTE:**
>
> **Example 1.4 (The saturated birthweight model reproduces every pattern’s mean weight)** [Table 1.3](#tbl-bw-model-sat) shows the [saturated model](#def-saturated-model) for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), `lm_max`. This code compares its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) with the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) weight at each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) of sex and gestational age:
>
> Show R code
>
> ``` downlit
> bw_fitted <- fitted(lm_max)
> bw_saturated <-
>   bw |>
>   dplyr::mutate(fitted_value = bw_fitted)
> bw_saturated |>
>   dplyr::summarize(
>     .by = c(sex, age),
>     babies = dplyr::n(),
>     mean_weight = mean(weight),
>     fitted_value = dplyr::first(fitted_value)
>   ) |>
>   dplyr::arrange(sex, age)
> ```
>
> The mean weight and the fitted value agree at every pattern, as [Theorem 1.1](#thm-saturated-gaussian-mle) says. [Figure 1.2](#fig-bw-saturated-means) shows the fitted values among the weights they average.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(bw_saturated) +
> >   ggplot2::aes(x = age) +
> >   ggplot2::geom_errorbar(
> >     ggplot2::aes(ymin = fitted_value, ymax = fitted_value),
> >     color = "#D55E00",
> >     linewidth = 1
> >   ) +
> >   ggplot2::geom_point(ggplot2::aes(y = weight)) +
> >   ggplot2::facet_wrap(~sex) +
> >   ggplot2::labs(x = "Gestational age (weeks)", y = "Birth weight (g)")
> > ```
> >
> > [![Two panels, one for each sex, with birth weight against gestational age. Dots show single babies. A short bar at each age sits at the middle of that age's dots, and the heights of the bars do not follow a straight line.](linear-models-fit-and-selection_files/figure-revealjs/bw-saturated-means-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/bw-saturated-means-plot-1.png "Figure 1.2: Weights of the birthweight babies (dots). Each bar marks the fitted value of the saturated model for one covariate pattern.")
> >
> > Figure 1.2: Weights of the `birthweight` babies (dots). Each bar marks the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the [saturated model](#def-saturated-model) for one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).

> **NOTE:**
>
> *Remark 1.1* (Bernoulli and Poisson saturated models also estimate each mean by a sample mean). [Theorem 1.1](#thm-saturated-gaussian-mle) is about the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) family, but the same [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) in two other families:
>
> - **[Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli):** the estimate for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) is its [observed proportion of events](../chapters/multiple-logistic-regression.llms.md#thm-saturated-mle), which is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) that are 0 or 1.
> - **[Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson):** the outcomes with one covariate pattern are a Poisson [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) with one mean, and the [estimate of that mean](https://morrison-lab.github.io/sds/intro-MLEs.html#exm-dist-mle-poisson) is the sample mean.
>
> So in all three families, the [saturated model](#def-saturated-model) reproduces every [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) pattern mean exactly.

------------------------------------------------------------------------

[Figure 1.3](#fig-max-vs-intxn-fits) compares the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model ([Figure 1.3 (a)](#fig-max-vs-intxn-fits-intxn)) with the [saturated model](#def-saturated-model) ([Figure 1.3 (b)](#fig-max-vs-intxn-fits-max)) for the `birthweight` data.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, bw_lm2)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. Each panel has a straight rising fitted line inside a dark confidence band and a lighter, wider prediction band.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-10-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-10-1.png "Figure 1.3 (a): Model (linear with age:sex interaction)")
>
> \(a\) [Model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) (linear with age:sex [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction))
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw |> mutate(age = factor(age)), lm_max)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. The fitted values are joined by a jagged line that bends at each observed age. The dark confidence band and the lighter prediction band are also jagged, and both are wider than those of the straight-line model.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-11-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-11-1.png "Figure 1.3 (b): Saturated model")
>
> \(b\) Saturated model
>
> Figure 1.3: [Model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) and [saturated model](#def-saturated-model) for `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with confidence and [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval)

------------------------------------------------------------------------

> **NOTE:**
>
> **Example 1.5 (Likelihood ratio test of the birthweight model with interactions against the saturated model)**
>
> The [saturated model](#def-saturated-model) has this [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_{\mathrm{sat}}$:
>
> Show R code
>
> ``` downlit
> logLik(lm_max)
> #> 'log Lik.' -151.402 (df=13)
> ```
>
> The [model with interactions](#eq-BW-lm-interact), with two [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) and two [intercept terms](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), has the maximized log-likelihood $\ell$:
>
> Show R code
>
> ``` downlit
> logLik(bw_lm2)
> #> 'log Lik.' -156.579 (df=5)
> ```
>
> [`lrtest()`](https://rdrr.io/pkg/lmtest/man/lrtest.html) compares the two models with a [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat):
>
> Show R code
>
> ``` downlit
> library(lmtest)
> lrtest(lm_max, bw_lm2)
> ```
>
> Its [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) is:
>
> $$\begin{aligned}
> \Lambda
> &= 2\mathopen{}\left(\ell_{\mathrm{sat}}- \ell\right)\mathclose{} % <!-- check-macro-expansions: allow: one log-likelihood minus another, not a deviation from a mean -->
> && \text{(definition)}
> \\
> &\approx 2\mathopen{}\left((-151.4) - (-156.58)\right)\mathclose{}
> && \text{(substitute)}
> \\
> &\approx 10.36
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.8}$$
>
> The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) tells us how much [evidence](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) we have that the model with interactions fits worse than the saturated model. In other words, it tells us whether we have evidence that we missed an important pattern.
>
> A large p-value has two possible explanations. We may have missed nothing, so that a more complicated model is unnecessary. Or we may not have enough [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) to tell the two models apart.

> **NOTE:**
>
> **Definition 1.3 (Deviance and residual deviance)**
>
> Let $\ell_{\mathrm{sat}}$ be the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](#def-saturated-model), and let ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ be the maximized log-likelihood of a model $M$ with the same [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) family. The **[deviance](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-deviance)** of model $M$, also called the **residual deviance**, is:
>
> $$D \stackrel{\text{def}}{=}2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}
> \tag{1.9}$$
>
> When the family has a dispersion parameter (such as $\sigma^2$ in a Gaussian model), both log-likelihoods are evaluated at the same value of that dispersion parameter.

> **NOTE:**
>
> *Remark 1.2* (For a Gaussian model, [`lrtest()`](https://rdrr.io/pkg/lmtest/man/lrtest.html) does not compute the deviance).
>
> The [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) in [Example 1.5](#exm-lrt-saturated-bw) is not the [deviance](#def-deviance) of the [model with interactions](#eq-BW-lm-interact). [`lrtest()`](https://rdrr.io/pkg/lmtest/man/lrtest.html) uses each model’s own [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error), while the deviance uses one common value for both models.
>
> With separate estimates, the [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) depends on the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), as [the theorem on nested Gaussian models](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-nested-lrt) states:
>
> $$\Lambda= n{\operatorname{log}\mathopen{}\left\{\frac{\operatorname{RSS}}{\operatorname{RSS}_{\text{sat}}}\right\}\mathclose{}}
> \tag{1.10}$$
>
> With one common estimate, [the deviance depends on their difference](#thm-gaussian-deviance) instead. For the model with interactions, the statistic is 10.36, and the deviance at that model’s [variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) estimate is 7.01.

> **NOTE:**
>
> **Definition 1.4 (Null model)**
>
> The **null model** is the [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) in which every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) has the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\beta_0$, the model’s [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) [\[8, p. 126\]](#ref-dobson4e):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \beta_0 \tag{1.11}$$

> **NOTE:**
>
> **Definition 1.5 (Null deviance)**
>
> The **[null deviance](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-null-deviance)** $D_0$ is the [deviance](#def-deviance) of the [null model](#def-null-model):
>
> $$D_0 \stackrel{\text{def}}{=}2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell_0\right)\mathclose{}}
> \tag{1.12}$$
>
> where $\ell_0$ is the maximized log-likelihood of the null model [\[8, Ch. 5\]](#ref-dobson4e), [\[9\]](#ref-wiktionary_null), [\[10\]](#ref-wiktionary_deviance).

> **NOTE:**
>
> **Example 1.6 (Residual and null deviance for a small dataset)** Use the six [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) from [Example 1.2](#exm-saturated-model), and suppose that the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) is known to be $\sigma^2= 1$. [Figure 1.4](#fig-deviance-small-data) shows the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of three models for them: the [saturated model](#def-saturated-model), a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr), and the [null model](#def-null-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > model_names <- c("Saturated", "Straight line", "Null")
> > deviance_example <- tibble::tribble(
> >   ~x, ~y, ~fit_saturated, ~fit_line, ~fit_null,
> >   0, 1, 2, 2.5, 5,
> >   0, 3, 2, 2.5, 5,
> >   1, 5, 6, 5, 5,
> >   1, 7, 6, 5, 5,
> >   2, 6, 7, 7.5, 5,
> >   2, 8, 7, 7.5, 5
> > )
> > deviance_fits <- deviance_example |>
> >   tidyr::pivot_longer(
> >     cols = tidyselect::starts_with("fit_"),
> >     names_to = "model",
> >     values_to = "fitted"
> >   ) |>
> >   dplyr::mutate(
> >     model = dplyr::case_match(
> >       model,
> >       "fit_saturated" ~ "Saturated",
> >       "fit_line" ~ "Straight line",
> >       "fit_null" ~ "Null"
> >     ),
> >     model = model |> factor(levels = model_names)
> >   )
> > dodge <- position_dodge2(width = 0.3)
> >
> > deviance_fits |>
> >   ggplot() +
> >   aes(x = x, y = y) +
> >   geom_linerange(
> >     aes(ymin = pmin(y, fitted), ymax = pmax(y, fitted)),
> >     position = dodge,
> >     color = "gray50"
> >   ) +
> >   geom_point(aes(y = fitted), shape = 95, size = 8, color = "#D55E00") +
> >   geom_point(position = dodge, size = 2) +
> >   facet_wrap(~model) +
> >   labs(x = "Covariate x", y = "Outcome y")
> > ```
> >
> > [![Three panels with the same six dots, two at each covariate value. A vertical line joins each dot to its fitted value. The lines are short in the saturated panel, where the fitted values are 2, 6, and 7, a little longer for the straight line, and longest in the null panel, where every fitted value is 5.](linear-models-fit-and-selection_files/figure-revealjs/deviance-small-data-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/deviance-small-data-plot-1.png "Figure 1.4: Six hypothetical observations (dots) and their fitted values in three models (bars). The residual sum of squares of a model adds the squared lengths of its vertical lines.")
> >
> > Figure 1.4: Six hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) (dots) and their [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) in three models (bars). The [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of a model adds the squared lengths of its vertical lines.
>
> For a fixed $\sigma^2$, the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) depends on the model only through its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$, as [Theorem 1 in Least Squares and Maximum Likelihood (Statistics for Data Science)](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-gaussian-loglik-rss) says:
>
> $$\ell= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{\operatorname{RSS}}{2\sigma^2}
> \tag{1.13}$$
>
> So the [deviance](#def-deviance) of each model is:
>
> $$\begin{aligned}
> D
> &= 2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(definition of deviance)}
> \\
> &= 2{\mathopen{}\left(\mathopen{}\left[-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{\operatorname{RSS}_{\mathrm{sat}}}{2\sigma^2}\right]\mathclose{} - \mathopen{}\left[-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{\operatorname{RSS}}{2\sigma^2}\right]\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(substitute)}
> \\
> &= 2\mathopen{}\left(\frac{\operatorname{RSS}}{2\sigma^2} - \frac{\operatorname{RSS}_{\mathrm{sat}}}{2\sigma^2}\right)\mathclose{}
> \\ &\quad \text{(subtract the equal logarithms)}
> \\
> &= \frac{\operatorname{RSS}- \operatorname{RSS}_{\mathrm{sat}}}{\sigma^2}
> \\ &\quad \text{(} 2 / 2 = 1 \text{)}
> \end{aligned}
> \tag{1.14}$$
>
> **Saturated model:** the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are the pattern [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) $2$, $6$, and $7$:
>
> $$\begin{aligned}
> \operatorname{RSS}_{\mathrm{sat}}
> &= {\mathopen{}\left(1 - 2\right)\mathclose{}}^{2} + {\mathopen{}\left(3 - 2\right)\mathclose{}}^{2} + {\mathopen{}\left(5 - 6\right)\mathclose{}}^{2} + {\mathopen{}\left(7 - 6\right)\mathclose{}}^{2} + {\mathopen{}\left(6 - 7\right)\mathclose{}}^{2} + {\mathopen{}\left(8 - 7\right)\mathclose{}}^{2}
> \\ &\quad \text{(add the squared residuals)}
> \\
> &= 1 + 1 + 1 + 1 + 1 + 1
> \\ &\quad \text{(square each residual)}
> \\
> &= 6
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{1.15}$$
>
> **Simple linear regression model:** the [least-squares estimates](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) use ${\bar{x}}= 1$ and ${\bar{y}}= 30/6$, which is 5:
>
> $$\begin{aligned}
> \hat{\beta}_1
> &= \frac{\sum_{i=1}^n{\mathopen{}\left(x_{i} - {\bar{x}}\right)\mathclose{}} {\mathopen{}\left(y_{i} - {\bar{y}}\right)\mathclose{}}}{\sum_{i=1}^n{\mathopen{}\left(x_{i} - {\bar{x}}\right)\mathclose{}}^2}
> \\ &\quad \text{(least-squares slope)}
> \\
> &= \frac{(-1)(-4) + (-1)(-2) + 0 + 0 + (1)(1) + (1)(3)}{1 + 1 + 0 + 0 + 1 + 1}
> \\ &\quad \text{(substitute the data)}
> \\
> &= \frac{10}{4}
> \\ &\quad \text{(add)}
> \\
> &= 2.5
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.16}$$
>
> $$\begin{aligned}
> \hat{\beta}_0
> &= {\bar{y}}- \hat{\beta}_1 {\bar{x}}
> \\ &\quad \text{(least-squares intercept)}
> \\
> &= 5 - 2.5 \cdot 1
> \\ &\quad \text{(substitute)}
> \\
> &= 2.5
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.17}$$
>
> The [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are $2.5$, $5$, and $7.5$ at $x= 0, 1, 2$:
>
> $$\begin{aligned}
> \operatorname{RSS}
> &= {\mathopen{}\left(1 - 2.5\right)\mathclose{}}^{2} + {\mathopen{}\left(3 - 2.5\right)\mathclose{}}^{2} + {\mathopen{}\left(5 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(7 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(6 - 7.5\right)\mathclose{}}^{2} + {\mathopen{}\left(8 - 7.5\right)\mathclose{}}^{2}
> \\ &\quad \text{(add the squared residuals)}
> \\
> &= 2.25 + 0.25 + 0 + 4 + 2.25 + 0.25
> \\ &\quad \text{(square each residual)}
> \\
> &= 9
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{1.18}$$
>
> According to [Equation 1.14](#eq-exm-deviance-rss), the [residual deviance](#def-deviance) is $(9 - 6)/1$, which is 3.
>
> **Null model:** the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) is ${\bar{y}}= 5$ for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> $$\begin{aligned}
> \operatorname{RSS}_0
> &= {\mathopen{}\left(1 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(3 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(5 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(7 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(6 - 5\right)\mathclose{}}^{2} + {\mathopen{}\left(8 - 5\right)\mathclose{}}^{2}
> \\ &\quad \text{(add the squared residuals)}
> \\
> &= 16 + 4 + 0 + 4 + 1 + 9
> \\ &\quad \text{(square each residual)}
> \\
> &= 34
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{1.19}$$
>
> According to [Equation 1.14](#eq-exm-deviance-rss), the [null deviance](#def-null-deviance) is $(34 - 6)/1$, which is 28.
>
> The straight line’s [residual deviance](#def-deviance) (3) is much smaller than the [null deviance](#def-null-deviance) (28): the straight line captures most of the variation in pattern [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) that the [null model](#def-null-model) misses.

### 1.2.2 Null Deviance

Similarly, the *least* complicated model we could fit is the [null model](#def-null-model) in [Equation 1.11](#eq-null-model), which has only one mean [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), an [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term).

We can fit this model in R like so:

Show R code

``` downlit
lm0 <- lm(weight ~ 1, data = bw)

lm0 |>
  parameters() |>
  print_md()
```

| Parameter   | Coefficient |  SE   |       95% CI       | t(23) |    p    |
|:------------|:-----------:|:-----:|:------------------:|:-----:|:-------:|
| (Intercept) |   2967.67   | 57.58 | (2848.56, 3086.77) | 51.54 | \< .001 |

------------------------------------------------------------------------

[Figure 1.5](#fig-null-model) compares the [null model](#def-null-model) ([Figure 1.5 (a)](#fig-fit-null-only)) with the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model ([Figure 1.5 (b)](#fig-fit-intxn-null-compare)).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, lm0)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. The fitted line is flat at about 2,970 grams in both panels, with flat confidence and prediction bands, so most points at young ages lie below the line and most points at old ages lie above it.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-18-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-18-1.png "Figure 1.5 (a): Null model")
>
> \(a\) Null model
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, bw_lm2)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. Each panel has a straight rising fitted line inside a dark confidence band and a lighter, wider prediction band.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-19-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-19-1.png "Figure 1.5 (b): Model (linear with age:sex interaction)")
>
> \(b\) [Model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) (linear with age:sex [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction))
>
> Figure 1.5: [Null model](#def-null-model) and [model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) for `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 95% confidence and prediction intervals.

------------------------------------------------------------------------

The null model has this [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik):

Show R code

``` downlit
logLik(lm0)
#> 'log Lik.' -168.955 (df=2)
```

A [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) compares the null model with the model with interactions:

Show R code

``` downlit
lrtest(bw_lm2, lm0)
```

> **NOTE:**
>
> **Example 1.7 (Likelihood ratio test of the null birthweight model against the saturated model)**
>
> [`lrtest()`](https://rdrr.io/pkg/lmtest/man/lrtest.html) compares the [null model](#def-null-model) with the [saturated model](#def-saturated-model):
>
> Show R code
>
> ``` downlit
> lrtest(lm_max, lm0)
> ```
>
> Let $\ell_0$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the null model, and let $\ell_{\mathrm{sat}}$ denote that of the saturated model. The [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) is:
>
> $$\begin{aligned}
> \Lambda
> &= 2\mathopen{}\left(\ell_{\mathrm{sat}}- \ell_0\right)\mathclose{} % <!-- check-macro-expansions: allow: one log-likelihood minus another, not a deviation from a mean -->
> && \text{(definition)}
> \\
> &\approx 2\mathopen{}\left((-151.4) - (-168.95)\right)\mathclose{}
> && \text{(substitute)}
> \\
> &\approx 35.11
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.20}$$
>
> The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) tells us whether we have enough [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) to tell the two models apart. As [Remark 1.2](#rem-lrtest-not-deviance) explains, this [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) is not equal to the [null deviance](#def-null-deviance), although both compare the same two models.

------------------------------------------------------------------------

[Figure 1.6](#fig-four-panel-bw-fits) shows four models for the `birthweight` data: the [null model](#def-null-model) ([Figure 1.6 (a)](#fig-fit-null)), the no-[interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) model ([Figure 1.6 (b)](#fig-fit-nointxn)), the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model ([Figure 1.6 (c)](#fig-fit-intxn)), and the [saturated model](#def-saturated-model) ([Figure 1.6 (d)](#fig-fit-max)).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, lm0)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. The fitted line is flat at about 2,970 grams in both panels, with flat confidence and prediction bands, so most points at young ages lie below the line and most points at old ages lie above it.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-24-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-24-1.png "Figure 1.6 (a): Null model")
>
> \(a\) Null model
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, bw_lm1)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. The fitted lines rise with the same slope in both panels, and the line for males is higher. Each line has a dark confidence band and a lighter, wider prediction band.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-25-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-25-1.png "Figure 1.6 (b): No-interactions model (parallel slopes)")
>
> \(b\) No-interactions model (parallel slopes)
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, bw_lm2)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. Each panel has a straight rising fitted line inside a dark confidence band and a lighter, wider prediction band.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-26-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-26-1.png "Figure 1.6 (c): Model (linear with age:sex interaction)")
>
> \(c\) [Model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) (linear with age:sex [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction))
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw |> mutate(age = factor(age)), lm_max)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age. The fitted values are joined by a jagged line that bends at each observed age. The dark confidence band and the lighter prediction band are also jagged, and both are wider than those of the straight-line model.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-27-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-27-1.png "Figure 1.6 (d): Saturated model")
>
> \(d\) Saturated model
>
> Figure 1.6: Four models for `birthweight` data, with 95% confidence and prediction intervals. The spectrum from null to saturated includes many other possible models, such as quadratic [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) models (with or without interactions) and generalized additive models (GAMs).

### 1.2.3 Gaussian Deviance vs. GLM Deviance

The residual deviance is a general concept that applies to all [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm), including Gaussian linear regression. For any GLM, the [residual deviance](#def-deviance) is:

$$D = 2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}} \tag{1.21}$$

where $\ell_{\mathrm{sat}}$ is the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](#def-saturated-model) and ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ is the maximized log-likelihood of the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model). However, [Equation 1.21](#eq-deviance-general) simplifies differently for each [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) family, and the resulting [test statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) have different null distributions.

#### Gaussian linear regression deviance

The maximized [Gaussian log-likelihood](../chapters/Linear-models-overview.llms.md#eq-linreg-loglik) is:

$${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}, \hat{\sigma}^2\right)\mathclose{}}
= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\hat{\sigma}^2\right\}\mathclose{}}
- \frac{1}{2\hat{\sigma}^2} \sum_{i=1}^n{\mathopen{}\left(y_i - \hat{y}_i\right)\mathclose{}}^{2}
\tag{1.22}$$

The [saturated model](#def-saturated-model) has the same form, with its own [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss).

> **NOTE:**
>
> **Theorem 1.2 (The deviance of a Gaussian linear model is its residual sum of squares in excess of the saturated model’s, divided by the variance)** Take a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$, and let $\operatorname{RSS}_{\text{sat}}$ be the residual sum of squares of the [saturated model](#def-saturated-model) for the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Evaluate both [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) at the same value $\hat{\sigma}^2$ of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error). Then the [deviance](#def-deviance) of the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) is its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) in excess of the [saturated model](#def-saturated-model)’s, divided by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$:
>
> $$D = \frac{\operatorname{RSS}- \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> \tag{1.23}$$

> **NOTE:**
>
> *Proof*. For a fixed [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$, the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is a [decreasing linear function of the residual sum of squares](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-gaussian-loglik-rss). So the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in each model are its [least squares estimates](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), and the two maximized log-likelihoods contain $\operatorname{RSS}$ and $\operatorname{RSS}_{\text{sat}}$:
>
> $$\begin{aligned}
> D
> &= 2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(definition of deviance)}
> \\
> &= 2\mathopen{}\left(
> \mathopen{}\left[-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\hat{\sigma}^2\right\}\mathclose{}} - \frac{\operatorname{RSS}_{\text{sat}}}{2\hat{\sigma}^2}\right]\mathclose{}
> - \mathopen{}\left[-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\hat{\sigma}^2\right\}\mathclose{}} - \frac{\operatorname{RSS}}{2\hat{\sigma}^2}\right]\mathclose{}
> \right)\mathclose{}
> \\ &\quad \text{(substitute both log-likelihoods)}
> \\
> &= 2\mathopen{}\left(
> -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\hat{\sigma}^2\right\}\mathclose{}} - \frac{\operatorname{RSS}_{\text{sat}}}{2\hat{\sigma}^2}
> + \frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\hat{\sigma}^2\right\}\mathclose{}} + \frac{\operatorname{RSS}}{2\hat{\sigma}^2}
> \right)\mathclose{}
> \\ &\quad \text{(distribute the minus sign)}
> \\
> &= 2\mathopen{}\left(\frac{\operatorname{RSS}}{2\hat{\sigma}^2} - \frac{\operatorname{RSS}_{\text{sat}}}{2\hat{\sigma}^2}\right)\mathclose{}
> \\ &\quad \text{(subtract the equal logarithms)}
> \\
> &= \frac{\operatorname{RSS}}{\hat{\sigma}^2} - \frac{\operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> \\ &\quad \text{(distribute the 2)}
> \\
> &= \frac{\operatorname{RSS}- \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> \\ &\quad \text{(combine the fractions)}
> \end{aligned}
> \tag{1.24}$$

> **NOTE:**
>
> **Example 1.8 (Deviances of the birthweight models)**
>
> Show R code
>
> ``` downlit
> bw_models <- list(
>   "Null" = lm0,
>   "No interaction" = bw_lm1,
>   "Interaction" = bw_lm2,
>   "Saturated" = lm_max
> )
> rss_bw <- purrr::map_dbl(bw_models, deviance)
> rss_bw_sat <- rss_bw[["Saturated"]]
> var_bw <- sigma(bw_lm2)^2
> dev_bw <- (rss_bw - rss_bw_sat) / var_bw
> tex_num <- function(x) {
>   round(x) |> format(big.mark = "{,}", scientific = FALSE)
> }
> round(dev_bw, 2)
> #>           Null No interaction    Interaction      Saturated 
> #>          43.10           7.20           7.01           0.00
> ```
>
> In the birthweight [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), some babies have the same sex and gestational age, so the [saturated model](#def-saturated-model) does not fit every baby exactly: its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is 423,783 squared grams. The [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) has a [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of 652,425 and a [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of 32,621. By [Equation 1.23](#eq-gaussian-deviance), its [deviance](#def-deviance) is:
>
> $$D
> = \frac{652{,}425 - 423{,}783}{32{,}621}
> = 7.01
> \tag{1.25}$$
>
> [Figure 1.7](#fig-gaussian-deviance-bw) splits the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of four models into the two parts in [Theorem 1.2](#thm-gaussian-deviance). Only the upper part, which is $\hat{\sigma}^2 D$, differs between the models.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rss_parts <- c("Saturated model's RSS", "Excess over the saturated model")
> > rss_model_names <- names(rss_bw)
> > bar_model <- rep(rss_model_names, 2) |> factor(levels = rss_model_names)
> > parts_top_first <- rev(rss_parts)
> > bar_part <- rep(rss_parts, each = 4) |> factor(levels = parts_top_first)
> > saturated_heights <- rep(rss_bw_sat, 4)
> > bar_heights <- c(saturated_heights, rss_bw - rss_bw_sat) / 1000
> > tibble::tibble(model = bar_model, part = bar_part, rss = bar_heights) |>
> >   ggplot2::ggplot(ggplot2::aes(x = model, y = rss, fill = part)) +
> >   ggplot2::geom_col() +
> >   ggplot2::labs(
> >     x = "Model",
> >     y = "Residual sum of squares\n(thousands of squared grams)",
> >     fill = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Stacked bar chart of the residual sum of squares of four birthweight models, in thousands of squared grams. Each bar has the same lower part, 424, for the saturated model. The whole bars are 1830, 659, 652, 424 for the null, no-interaction, interaction and saturated models.](linear-models-fit-and-selection_files/figure-revealjs/gaussian-deviance-bw-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/gaussian-deviance-bw-plot-1.png "Figure 1.7: Residual sums of squares of four birthweight models, split into the saturated model’s residual sum of squares and the excess over it")
> >
> > Figure 1.7: [Residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of four birthweight models, split into the [saturated model](#def-saturated-model)’s [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) and the excess over it

> **NOTE:**
>
> **Corollary 1.1 (Without replicates, the deviance of a Gaussian linear model is its residual sum of squares divided by the variance)** If no two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in [Theorem 1.2](#thm-gaussian-deviance) have the same [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), then the [deviance](#def-deviance) of the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) is its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) divided by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$:
>
> $$D = \frac{\operatorname{RSS}}{\hat{\sigma}^2}
> \tag{1.26}$$

> **NOTE:**
>
> *Proof*. The [saturated model](#def-saturated-model) then has one [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), so it fits every [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) exactly. Its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is therefore zero. Substituting this value into [Equation 1.23](#eq-gaussian-deviance):
>
> $$\begin{aligned}
> D
> &= \frac{\operatorname{RSS}- \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> && \text{(deviance of a Gaussian linear model)}
> \\
> &= \frac{\operatorname{RSS}- 0}{\hat{\sigma}^2}
> && \text{(substitute } \operatorname{RSS}_{\text{sat}} = 0 \text{)}
> \\
> &= \frac{\operatorname{RSS}}{\hat{\sigma}^2}
> && \text{(subtract zero)}
> \end{aligned}
> \tag{1.27}$$

> **NOTE:**
>
> **Example 1.9 (The deviance of a line fitted to three points)**
>
> Fit a line to the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $(x, y) = (0, 1), (1, 3), (2, 2)$, which have no [replicates](#def-replicates). The [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line is $\hat{y}= 1.5 + 0.5x$, so the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) are $1.5$, $2$, and $2.5$, and:
>
> $$\begin{aligned}
> \operatorname{RSS}
> &= (1 - 1.5)^2 + (3 - 2)^2 + (2 - 2.5)^2
> && \text{(square and add the residuals)}
> \\
> &= 0.25 + 1 + 0.25
> && \text{(square each residual)}
> \\
> &= 1.5
> && \text{(add)}
> \end{aligned}
> \tag{1.28}$$
>
> If the known [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is $\sigma^2= 1$, then by [Equation 1.26](#eq-gaussian-deviance-no-replicates) the [deviance](#def-deviance) is $D = 1.5/1 = 1.5$.

> **NOTE:**
>
> **Corollary 1.2 (The difference of two Gaussian deviances is the difference of the residual sums of squares divided by the variance)** Let two [Gaussian linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) have [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}_1$ and $\operatorname{RSS}_2$. Measure both models against one [saturated model](#def-saturated-model), with one [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) of all the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in the two models, and let their [deviances](#def-deviance) $D_1$ and $D_2$ use the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$. By [Theorem 1.2](#thm-gaussian-deviance), the difference of the two [deviances](#def-deviance) is the difference of the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), divided by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$:
>
> $$D_1 - D_2 = \frac{\operatorname{RSS}_1 - \operatorname{RSS}_2}{\hat{\sigma}^2}
> \tag{1.29}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> D_1 - D_2
> &= \frac{\operatorname{RSS}_1 - \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2} - \frac{\operatorname{RSS}_2 - \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> \\ &\quad \text{(deviance of each model)}
> \\
> &= \frac{\operatorname{RSS}_1 - \operatorname{RSS}_{\text{sat}} - \operatorname{RSS}_2 + \operatorname{RSS}_{\text{sat}}}{\hat{\sigma}^2}
> \\ &\quad \text{(combine the fractions)}
> \\
> &= \frac{\operatorname{RSS}_1 - \operatorname{RSS}_2}{\hat{\sigma}^2}
> \\ &\quad \text{(} {-\operatorname{RSS}_{\text{sat}}} + \operatorname{RSS}_{\text{sat}} = 0 \text{)}
> \end{aligned}
> \tag{1.30}$$

> **NOTE:**
>
> **Example 1.10 (The deviances of the birthweight models without and with an interaction)**
>
> The birthweight models in [Example 1.8](#exm-gaussian-deviance-bw) without and with the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) have [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of 658,771 and 652,425 [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) grams. By [Equation 1.29](#eq-gaussian-deviance-difference):
>
> $$\begin{aligned}
> D_1 - D_2
> &= \frac{658{,}771 - 652{,}425}{32{,}621}
> && \text{(substitute)}
> \\
> &\approx 0.195
> && \text{(calculate)}
> \end{aligned}
> \tag{1.31}$$
>
> The [saturated model](#def-saturated-model)’s [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is not needed.

Because $\sigma^2$ is unknown and must be [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate), we compare two [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) Gaussian models with an [F-test](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test), which is exact under Gaussian assumptions. [Theorem 2.3](#thm-partial-F-from-deviance) gives its [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) in terms of $D_1 - D_2$, with the two models numbered 0 and 1 there.

In R, [`deviance()`](https://rdrr.io/r/stats/deviance.html) applied to an `lm` object returns the **[RSS](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss)**. It does not subtract $\operatorname{RSS}_{\text{sat}}$ or divide by $\hat{\sigma}^2$:

``` downlit
deviance(bw_lm2)
#> [1] 652425
sum(residuals(bw_lm2)^2)
#> [1] 652425
```

The two expressions return the same value.

The Gaussian linear regression model can equivalently be fit as a GLM with `family = gaussian`, which also returns RSS as the deviance:

``` downlit
bw_glm2 <- glm(
  weight ~ sex + age + sex:age,
  data = bw,
  family = gaussian
)

deviance(bw_lm2)
#> [1] 652425
deviance(bw_glm2)
#> [1] 652425
```

`deviance(bw_lm2)` and `deviance(bw_glm2)` return the same value, confirming that Gaussian linear regression is a special case of the GLM framework where R’s [`deviance()`](https://rdrr.io/r/stats/deviance.html) returns the [RSS](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss).

#### Non-Gaussian GLM deviance

For non-Gaussian GLMs, the [deviance](#def-deviance) does **not** simplify to a function of [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). The formula depends on the distribution family:

**Poisson:** Let $\hat{\mu}_i$ be the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the [count](https://morrison-lab.github.io/sds/data.html#def-count) $y_i$. The deviance is:

$$D = 2\sum_{i=1}^n
\mathopen{}\left[y_i {\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}} - {\mathopen{}\left(y_i - \hat{\mu}_i\right)\mathclose{}}\right]\mathclose{}
\tag{1.32}$$

If the model has an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the [differences](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $y_i - \hat{\mu}_i$ add up to zero, and [only the log terms are left](../chapters/count-regression.llms.md#thm-pois-deviance).

**Binomial:** Let $y_i$ be the number of successes among the $n_i$ trials in group $i$, and let $\hat{\pi}_i$ be the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). The fitted mean is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) number of successes:

$$\hat{\mu}_i \stackrel{\text{def}}{=}n_i \hat{\pi}_i \tag{1.33}$$

The deviance compares the observed and [expected counts](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) of successes, and the observed and expected counts of failures:

$$D = 2\sum_{i=1}^n
\mathopen{}\left[y_i {\operatorname{log}\mathopen{}\left\{\frac{y_i}{\hat{\mu}_i}\right\}\mathclose{}}
+ (n_i - y_i){\operatorname{log}\mathopen{}\left\{\frac{n_i - y_i}{n_i - \hat{\mu}_i}\right\}\mathclose{}}\right]\mathclose{}
\tag{1.34}$$

This formula is [proved from grouped counts](../chapters/multiple-logistic-regression.llms.md#thm-saturated-deviance) for [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression).

> **NOTE:**
>
> **Example 1.11 (Binomial deviance for the beetle mortality data)** In an experiment on flour beetles, groups of beetles were exposed to different doses of carbon disulphide. The number that died in each group is in the [beetle mortality data](../chapters/Intro-to-GLMs.llms.md#fig-beetles-mortality). [Figure 1.8](#fig-binomial-deviance) shows the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) and a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to them. We compute the [deviance](#def-deviance) from [Equation 1.34](#eq-binomial-deviance), and compare it with the deviance that R reports:
>
> Show R code
>
> ``` downlit
> data(BeetleMortality, package = "glmx")
> beetle_fit <- glm(
>   cbind(died, n - died) ~ dose,
>   family = binomial,
>   data = BeetleMortality
> )
> stopifnot(beetle_fit$converged)
>
> # a term with a zero count contributes zero
> dev_term <- function(observed, expected) {
>   ifelse(observed == 0, 0, observed * log(observed / expected))
> }
> beetle_dev <- BeetleMortality |>
>   dplyr::mutate(
>     survived = n - died,
>     expected_died = n * fitted(beetle_fit),
>     expected_survived = n - expected_died,
>     term = 2 * (
>       dev_term(died, expected_died) +
>         dev_term(survived, expected_survived)
>     )
>   )
>
> sum(beetle_dev$term)
> #> [1] 11.2322
> deviance(beetle_fit)
> #> [1] 11.2322
> ```
>
> Both calculations give $D = 11.23$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetle_grid <- data.frame(
> >   dose = seq(
> >     min(BeetleMortality$dose),
> >     max(BeetleMortality$dose),
> >     length.out = 200
> >   )
> > )
> > beetle_grid$p_hat <- predict(beetle_fit, beetle_grid, type = "response")
> > ggplot(BeetleMortality) +
> >   aes(x = dose) +
> >   geom_line(aes(y = p_hat), data = beetle_grid, color = "#D55E00") +
> >   geom_point(aes(y = died / n)) +
> >   labs(x = "Dose (log10 CS2 mg/L)", y = "Proportion that died")
> > ```
> >
> > [![Scatter plot of the proportion of beetles that died against dose, for eight dose groups, with an S-shaped fitted curve. The proportion rises from about 0.1 at the lowest dose to 1 at the highest dose. The points lie close to the curve. The third and fourth points lie below the curve, and the last four lie on or very near it.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-30-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-30-1.png "Figure 1.8: The fitted logistic regression curve follows  the observed proportions of beetles that died.")
> >
> > Figure 1.8: The [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) curve follows the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of beetles that died.

For Poisson and Binomial models, the dispersion parameter $\phi = 1$ is **fixed** rather than estimated. Consequently, if the smaller of two [nested models](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) is correct, the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between their [deviances](#def-deviance) [approximately follows](../chapters/multiple-logistic-regression.llms.md#def-lrt) a [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist):

$$D_1 - D_2 \ \dot{\sim} \ \chi^2_{p_2 - p_1} \tag{1.35}$$

This asymptotic result replaces the exact F-test used for Gaussian models.

#### Two kinds of saturated model for data with replicates

When some covariate patterns appear more than once (i.e., when there are **replicates**), it is important to distinguish between two special models:

- The [saturated model](#def-saturated-model) has one free mean parameter per distinct covariate pattern ($q$ parameters, where $q \leq n$ is the number of unique patterns).
- The [subject-specific saturated model](#def-subject-specific-saturated-model) has one free mean parameter per [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) ($n$ parameters).

> **NOTE:**
>
> **Definition 1.6 (Subject-specific saturated model)**
>
> Consider a dataset with $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and an [outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) family. The **subject-specific saturated model** for that dataset and family gives each observation its own free mean parameter [\[11, Ch. 9, p. 311\]](#ref-kleinbaum2010logistic), [\[12\]](#ref-wikipedia_saturated_model):
>
> $${\mathbb{E}\mathopen{}\left[Y_i\right]\mathclose{}} \stackrel{\text{def}}{=}\mu_i,
> \quad i = 1, \ldots, n
> \tag{1.36}$$
>
> Any [dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) of the family is shared by all observations.

> **NOTE:**
>
> **Example 1.12 (Subject-specific saturated model for a small dataset)** [Figure 1.9](#fig-subject-specific-saturated-model) compares two models for the $n= 6$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in [Example 1.2](#exm-saturated-model). The [saturated model](#def-saturated-model) has 3 mean parameters, one for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The [subject-specific saturated model](#def-subject-specific-saturated-model) has 6 mean parameters, one for each observation. The [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of each mean is the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of that observation:
>
> $$\hat{\mu}_i = y_i \tag{1.37}$$
>
> The two models differ here because each covariate pattern has two [replicates](#def-replicates).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > small_data <- data.frame(
> >   x = c(0, 0, 1, 1, 2, 2),
> >   y = c(1, 3, 5, 7, 6, 8)
> > )
> > model_names <- c("Saturated", "Subject-specific saturated")
> > small_fits <- rbind(
> >   transform(small_data, model = model_names[1], fit = ave(y, x)),
> >   transform(small_data, model = model_names[2], fit = y)
> > )
> > small_fits$model <- factor(small_fits$model, levels = model_names)
> > ggplot(small_fits) +
> >   aes(x = x) +
> >   geom_point(aes(y = y, shape = "Observed", color = "Observed"), size = 2) +
> >   geom_point(aes(y = fit, shape = "Fitted", color = "Fitted"), size = 5) +
> >   facet_wrap(~model) +
> >   scale_shape_manual(values = c(Observed = 16, Fitted = 4)) +
> >   scale_color_manual(values = c(Observed = "black", Fitted = "#D55E00")) +
> >   scale_x_continuous(breaks = 0:2) +
> >   labs(x = "Covariate, x", y = "Outcome, y", shape = NULL, color = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels plotting y against x at x equal to 0, 1 and 2. Both panels show the same six observations as black dots, two at each value of x. In the left panel, a single orange cross at each value of x lies halfway between its two dots. In the right panel, an orange cross lies on every dot.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-31-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-31-1.png "Figure 1.9: The saturated model fits the mean of each covariate pattern, and the subject-specific saturated model fits every observation exactly. The horizontal axis is marked only at the three covariate patterns.")
> >
> > Figure 1.9: The [saturated model](#def-saturated-model) fits the mean of each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and the [subject-specific saturated model](#def-subject-specific-saturated-model) fits every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) exactly. The horizontal axis is marked only at the three covariate patterns.

When there are no replicates ($q = n$), these two coincide. When there are replicates ($q < n$), the saturated model constrains all observations sharing a covariate pattern to have the same mean, but places no constraint on means across different patterns.

Our [deviance](#def-deviance) uses the [saturated model](#def-saturated-model), not the [subject-specific saturated model](#def-subject-specific-saturated-model). R’s [`deviance()`](https://rdrr.io/r/stats/deviance.html) uses the subject-specific one for ungrouped binary [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), as [Theorem 1.3](#thm-ungrouped-binary-deviance) describes.

> **NOTE:**
>
> *Remark 1.3* (Other names for the two models). Books disagree about which model to call “saturated”. Our [saturated model](#def-saturated-model) follows Dobson and Barnett [\[8, Sec. 5.5, p. 86\]](#ref-dobson4e). Kleinbaum and Klein [\[11, Ch. 9, pp. 306–311\]](#ref-kleinbaum2010logistic) use different names, which [Table 1.5](#tbl-saturated-model-names) compares with ours.
>
> > **NOTE:**
> >
> > | Mean parameters | These notes | Kleinbaum and Klein |
> > |----|----|----|
> > | One for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) | [Saturated model](#def-saturated-model) | Fully parameterized model |
> > | One for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) | [Subject-specific saturated model](#def-subject-specific-saturated-model) | Saturated model |
> >
> > Table 1.5: Kleinbaum and Klein use the name “saturated model” for the model with one mean per observation.

##### Gaussian deviance with replicates

When [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ has ${n_{k}}$ [replicates](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-replicates) with [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{y}}_k$, the [saturated model](#def-saturated-model) fits $\hat{\mu}_k = {\bar{y}}_k$ for each pattern $k$, so its residual sum of squares equals the **within-group (pure error) SS**:

$$\operatorname{RSS}_{\mathrm{sat}}
= \sum_{k=1}^{q} \sum_{i:\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k} {\mathopen{}\left(y_i - {\bar{y}}_k\right)\mathclose{}}^{2}
\tag{1.38}$$

This within-group residual sum of squares is nonzero whenever any covariate pattern has replicates with different response values. This within-group [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the part that [Theorem 1.2](#thm-gaussian-deviance) subtracts from the model’s own [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss).

> **NOTE:**
>
> R’s [`deviance()`](https://rdrr.io/r/stats/deviance.html) applied to an `lm` object returns the **total fitted-model RSS**, not the deviance relative to the saturated model. To compute the deviance relative to the saturated model, subtract the saturated model’s RSS: `deviance(lm_fit) - deviance(lm_saturated)`. Then divide by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\hat{\sigma}^2$, as in [Equation 1.23](#eq-gaussian-deviance).

For the `birthweight` data, we can verify this directly using `bw_lm2` (the interaction model) and `lm_max` (the saturated model):

``` downlit
deviance(bw_lm2)                      # total RSS of fitted model
#> [1] 652425
deviance(lm_max)                      # within-group (pure error) SS
#> [1] 423783
deviance(bw_lm2) - deviance(lm_max)   # lack-of-fit SS (variance times deviance)
#> [1] 228642
```

The lack-of-fit SS (`deviance(bw_lm2) - deviance(lm_max)`) measures how much additional unexplained variation remains after accounting for pure measurement error within covariate patterns.

##### GLM deviance with replicates

For a Binomial GLM fit to data **grouped by covariate pattern** (with $y_k$ [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) and ${n_{k}}$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) for pattern $k$), the [saturated model](#def-saturated-model) sets $\hat{\pi}_k^{\text{sat}} = y_k / {n_{k}}$ for each pattern $k$. R’s [`deviance()`](https://rdrr.io/r/stats/deviance.html) correctly computes $2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}$ using this grouping:

$$D = 2\sum_{k=1}^{q}
\mathopen{}\left[
  y_k {\operatorname{log}\mathopen{}\left\{\frac{y_k / {n_{k}}}{\hat{\pi}_k}\right\}\mathclose{}}
  + {\mathopen{}\left({n_{k}} - y_k\right)\mathclose{}}{\operatorname{log}\mathopen{}\left\{\frac{1 - y_k/{n_{k}}}{1 - \hat{\pi}_k}\right\}\mathclose{}}
\right]\mathclose{}
\tag{1.39}$$

By convention, terms with $y_k = 0$ or $y_k = n_k$ contribute zero to the sum, since $0\log(0) = 0$ in the limit.

When the binomial [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are ungrouped, with one [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) per [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), R uses the [subject-specific saturated model](#def-subject-specific-saturated-model) as its reference.

> **NOTE:**
>
> **Theorem 1.3 (The deviance of ungrouped binary data is minus twice the log-likelihood)** Let $y_1, \ldots, y_{n}$ be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var), each with the value 0 or the value 1. Let ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ be the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for them. Let $\ell_{\mathrm{ss}}$ be the maximized log-likelihood of the [subject-specific saturated model](#def-subject-specific-saturated-model).
>
> If we use the subject-specific saturated model as the reference, the [deviance](#def-deviance) of the regression model is minus twice its log-likelihood:
>
> $$2{\mathopen{}\left(\ell_{\mathrm{ss}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}} = -2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \tag{1.40}$$

> **NOTE:**
>
> *Proof*. The [subject-specific saturated model](#def-subject-specific-saturated-model) gives [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ its own [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_i$ that $y_i = 1$. The [likelihood factor](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) of that observation is $\pi_i$ if $y_i = 1$, and $1 - \pi_i$ if $y_i = 0$. Either one is a probability, so it is at most 1. It equals 1 when $\pi_i = y_i$, so every maximized likelihood factor is 1. The maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is therefore
>
> $$\begin{aligned}
> \ell_{\mathrm{ss}}
> &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}
> && \text{(add the logs of the factors)}
> \\ &= \sum_{i=1}^n0
> && \text{(the log of 1 is 0)}
> \\ &= 0
> && \text{(add)}
> \end{aligned}
> \tag{1.41}$$
>
> Substituting $\ell_{\mathrm{ss}}= 0$ into $2{\mathopen{}\left(\ell_{\mathrm{ss}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}$ gives [Equation 1.40](#eq-ungrouped-binary-deviance).

> **NOTE:**
>
> **Example 1.13 (Deviance of six binary outcomes)**
>
> Six [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) have one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), which is 0 for three of them and 1 for the other three. By default, [`glm()`](https://rdrr.io/r/stats/glm.html) uses the [subject-specific saturated model](#def-subject-specific-saturated-model) as the reference for ungrouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the [deviance](#def-deviance) that R reports is the one in [Theorem 1.3](#thm-ungrouped-binary-deviance):
>
> Show R code
>
> ``` downlit
> ungrouped_x <- c(0, 0, 0, 1, 1, 1)
> ungrouped_y <- c(0, 1, 0, 1, 1, 0)
> fit_ug <- glm(ungrouped_y ~ ungrouped_x, family = binomial)
> stopifnot(fit_ug$converged)
> fit_ug_loglik <- logLik(fit_ug) |> as.numeric()
> fit_ug_deviance <- deviance(fit_ug)
> c(deviance = fit_ug_deviance, minus_twice_loglik = -2 * fit_ug_loglik)
> #>           deviance minus_twice_loglik 
> #>            7.63817            7.63817
> ```

> **NOTE:**
>
> **Corollary 1.3 (Ungrouping binary data adds a constant to the deviance)** Let $D$ be the [deviance](#def-deviance) of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var), measured against the [saturated model](#def-saturated-model), which has the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_{\mathrm{sat}}$. [Theorem 1.3](#thm-ungrouped-binary-deviance) implies that the deviance against the [subject-specific saturated model](#def-subject-specific-saturated-model) is $D$ plus $-2\ell_{\mathrm{sat}}$:
>
> $$-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} = D - 2\ell_{\mathrm{sat}}
> \tag{1.42}$$
>
> The added constant $-2\ell_{\mathrm{sat}}$ is the same for two models that have the same [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). It is zero if all [replicates](#def-replicates) of each pattern have the same [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), and positive otherwise.

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> D - 2\ell_{\mathrm{sat}}
> &= 2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}} - 2\ell_{\mathrm{sat}}
> && \text{(definition of the deviance)}
> \\ &= 2\ell_{\mathrm{sat}}- 2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} - 2\ell_{\mathrm{sat}}
> && \text{(distribute the 2)}
> \\ &= -2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> && \text{(} 2\ell_{\mathrm{sat}}- 2\ell_{\mathrm{sat}}= 0 \text{)}
> \end{aligned}
> \tag{1.43}$$
>
> [Theorem 1.3](#thm-ungrouped-binary-deviance) says that $-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ is the [deviance](#def-deviance) against the [subject-specific saturated model](#def-subject-specific-saturated-model).
>
> The [saturated model](#def-saturated-model) fits pattern $k$ with its [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of 1s. If that proportion is 0 or 1, every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with that pattern adds ${\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0$ to $\ell_{\mathrm{sat}}$. If the proportion is between 0 and 1, every observation with that pattern adds the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of a number between 0 and 1, which is negative.

> **NOTE:**
>
> **Example 1.14 (Grouped and ungrouped deviances for the beetle mortality data)**
>
> We fit the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Example 1.11](#exm-binomial-deviance) again, and a model that adds the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the dose. This time the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have one row for each beetle:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetles_died <- BeetleMortality |>
> >   tidyr::uncount(died) |>
> >   dplyr::mutate(dead = 1)
> > beetles_survived <- BeetleMortality |>
> >   dplyr::mutate(survived = n - died) |>
> >   tidyr::uncount(survived) |>
> >   dplyr::mutate(dead = 0)
> > beetles_each <- dplyr::bind_rows(beetles_died, beetles_survived)
> >
> > beetle_each_line <- glm(dead ~ dose, family = binomial, data = beetles_each)
> > beetle_each_curve <- update(beetle_each_line, . ~ . + I(dose^2))
> > beetle_curve <- update(beetle_fit, . ~ . + I(dose^2))
> > stopifnot(beetle_each_line$converged, beetle_each_curve$converged)
> > stopifnot(beetle_curve$converged)
> >
> > beetle_deviances <- tibble::tribble(
> >   ~model, ~grouped, ~ungrouped,
> >   "Dose", beetle_fit$deviance, beetle_each_line$deviance,
> >   "Dose and its square", beetle_curve$deviance, beetle_each_curve$deviance
> > ) |>
> >   dplyr::mutate(excess = ungrouped - grouped)
> > beetle_deviance_columns <- c("Model", "Grouped", "Ungrouped", "Excess")
> > beetle_deviances |>
> >   knitr::kable(digits = 2, col.names = beetle_deviance_columns)
> > ```
> >
> > | Model               | Grouped | Ungrouped | Excess |
> > |:--------------------|--------:|----------:|-------:|
> > | Dose                |   11.23 |    372.47 | 361.24 |
> > | Dose and its square |    3.19 |    364.43 | 361.24 |
> >
> > Table 1.6: [Deviances](#def-deviance) of two [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) for the beetle mortality [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to dose groups in one column and to single beetles in the next. The excess is the ungrouped deviance minus the grouped deviance.
>
> In [Table 1.6](#tbl-ungrouped-deviance-excess), both models have the same excess, as [Corollary 1.3](#cor-ungrouped-deviance-excess) says. So the two forms of the data give the same [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two models’ [deviances](#def-deviance), 8.04, and the same [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles). Only the grouped deviance can [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) the fit of one model against the [saturated model](#def-saturated-model).

> **NOTE:**
>
> This reference model is the [subject-specific saturated model](#def-subject-specific-saturated-model) (one parameter per [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)), not the [**saturated model**](#def-saturated-model) (one parameter per distinct [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern)). They coincide only when there are no repeated covariate patterns ($q = n$). When patterns do repeat ($q < n$), the saturated model sets $\hat{\pi}_k = y_k / {n_{k}}$ per pattern, giving $\ell_{\mathrm{sat}}< 0$ if any pattern has both [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome).
>
> [`deviance()`](https://rdrr.io/r/stats/deviance.html) for ungrouped data **cannot** be used as a goodness-of-fit test against the $\chi^{2}$ [distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) when $q < n$. The correct [goodness-of-fit statistic](#def-deviance) is $2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}$, but R’s [`deviance()`](https://rdrr.io/r/stats/deviance.html) for ungrouped data returns $-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ (using $\ell_{\mathrm{ss}}= 0$). [Corollary 1.3](#cor-ungrouped-deviance-excess) says that R’s ungrouped [deviance](#def-deviance) is the goodness-of-fit statistic plus $-2\ell_{\mathrm{sat}}$. Even if each covariate pattern has many [replicates](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-replicates) (large ${n_{k}}$), R’s ungrouped deviance is the wrong [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) to compare against $\chi^{2}_{q - p}$. To obtain a valid GOF test when patterns repeat, fit the model using [**grouped data**](../chapters/automated-predictor-selection.llms.md#def-grouped-binomial-data) (one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per pattern with $y_k$ and ${n_{k}}$), so that R uses the saturated model as its reference.
>
> For further discussion, see Dunn and Smyth [\[13, Ch. 9\]](#ref-dunn2018generalized) and [this Stats Stack Exchange thread](https://stats.stackexchange.com/questions/626597/is-there-a-justification-for-the-bernoulli-deviance-in-the-r-stats-package).

#### Summary

[Table 1.7](#tbl-lm-glm-deviance) compares [Gaussian linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with other [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm).

> **NOTE:**
>
> | Topic | [Gaussian linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form) | Non-Gaussian [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm) (such as [Poisson](../chapters/count-regression.llms.md#def-poisson-reg) and [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial)) |
> |:---|:---|:---|
> | [Deviance](#def-deviance) | $(\operatorname{RSS}- \operatorname{RSS}_{\mathrm{sat}})/\hat{\sigma}^2$ | $2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}$ |
> | [`deviance()`](https://rdrr.io/r/stats/deviance.html) in R | Returns the [RSS](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) | Returns $2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}$ |
> | Saturated model reference | Per covariate pattern | Per covariate pattern (grouped) or per observation (ungrouped) |
> | Dispersion $\phi$ | Unknown, and [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) as $\operatorname{RSS}/(n-p)$ | Known ($\phi = 1$) |
> | Test for nested models | F-test (exact) | $\chi^2$-test (asymptotic) |
>
> Table 1.7: [Deviance](#def-deviance) in [Gaussian linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) and in other [generalized linear models](../chapters/Intro-to-GLMs.llms.md#def-glm).

# 2 Model selection

We follow Dobson and Barnett [\[8, pp. 111–118\]](#ref-dobson4e) here. For more about [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), see James et al. [\[14\]](#ref-james2021islr2e) and Harrell [\[15\]](#ref-rms2e).

If we have a lot of [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) in our dataset, we might want to choose a small subset to use in our model.

There are a few possible metrics to consider for choosing a “best” model.

## 2.1 DAGs for variable selection

For explanatory models, variable inclusion should not rely on automated algorithms alone. Directed acyclic graphs (DAGs) can help us encode substantive assumptions about which variables are [confounders](../chapters/causal-inference.llms.md#def-confounder), [mediators](../chapters/causal-inference.llms.md#def-mediator), or [colliders](../chapters/causal-inference.llms.md#def-collider).

A DAG describes the time order of the variables and their hypothesized associations, which helps us decide which [explanatory variables](../chapters/Intro-to-GLMs.llms.md#def-predictors) to include [\[8, p. 116\]](#ref-dobson4e). We recommend two stages:

1.  Use the DAG to choose which variables to adjust for.
2.  Compare candidate [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) that adjust for those variables, using predictive or [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik)-based criteria.

With this order, the adjustment variables come from the study question, not from the fit. We also recommend drawing the DAG before running any [stepwise](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-stepwise), subset, or penalized selection method.

A variable can improve the fit of a model and still distort the effect that we want to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate):

- **Mediator:** adjusting for it removes the part of the effect that passes through it, as [Example 2.2](#exm-mediator-improves-fit) shows.
- **Collider:** adjusting for it can open a [backdoor path](../chapters/causal-inference.llms.md#def-backdoor-criterion) between the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), which [biases](https://morrison-lab.github.io/sds/estimation.html#def-bias) the estimate [\[1, pp. 413–414\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 2.1 (high temperatures and mortality)** Suppose the research question is: “What is the effect of high temperatures on deaths?”
>
> [Figure 2.1](#fig-dag-heat-deaths) shows a plausible DAG [\[8, pp. 116–117\]](#ref-dobson4e). High temperatures affect deaths in three ways:
>
> - **Directly:** high temperatures $\rightarrow$ deaths.
> - **Through blackouts:** high temperatures $\rightarrow$ blackouts $\rightarrow$ deaths.
> - **Through forest fires:** high temperatures $\rightarrow$ forest fires $\rightarrow$ deaths. Forest fires also act through air pollution: forest fires $\rightarrow$ air pollution $\rightarrow$ deaths.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > node_x <- c(T = 1, D = 1, B = 0, F = 2, P = 2.4)
> > node_y <- c(T = 3, D = 0, B = 1.5, F = 2, P = 1)
> > node_positions <- list(x = node_x, y = node_y)
> >
> > dag_heat_deaths <- ggdag::dagify(
> >   D ~ T + B + F + P,
> >   B ~ T,
> >   F ~ T,
> >   P ~ F,
> >   exposure = "T",
> >   outcome = "D",
> >   labels = c(
> >     T = "High temperatures",
> >     D = "Deaths",
> >     B = "Blackouts",
> >     F = "Forest fires",
> >     P = "Air pollution"
> >   ),
> >   coords = node_positions
> > )
> >
> > dag_heat_deaths |>
> >   ggdag::tidy_dagitty() |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = x, y = y, xend = xend, yend = yend) +
> >   ggdag::geom_dag_edges() +
> >   ggdag::geom_dag_label(
> >     ggplot2::aes(label = label),
> >     colour = "black", fill = "white", size = 4.5
> >   ) +
> >   ggplot2::xlim(-0.6, 3) +
> >   ggdag::theme_dag()
> > ```
> >
> > [![Causal diagram with five variables. High temperatures, at the top, has arrows to deaths, blackouts, and forest fires. Forest fires has arrows to air pollution and deaths. Blackouts and air pollution each have an arrow to deaths, at the bottom.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-33-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-33-1.png "Figure 2.1: DAG for the high temperatures and mortality example. Each cause is drawn higher than its effects.")
> >
> > Figure 2.1: DAG for the high temperatures and mortality example. Each cause is drawn higher than its effects.
>
> If our [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) is the total effect of high temperatures on deaths, then blackouts, forest fires, and air pollution are [mediators](../chapters/causal-inference.llms.md#def-mediator). Adjusting for them would remove part of the effect we are trying to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> But if the estimand changes to the effect of blackouts on deaths, then high temperatures become a [confounder](../chapters/causal-inference.llms.md#def-confounder) because they are a common cause of both blackouts and deaths. So the same variable can be “adjust for” or “do not adjust for” depending on the causal question.

> **NOTE:**
>
> **Example 2.2 (Adding blackouts improves the fit and halves the temperature effect)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 1,000 days of [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that follow the blackout part of [Figure 2.1](#fig-dag-heat-deaths). One unit of temperature raises the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by 1 directly, and by another 1 through blackouts, so the total effect of temperature is 2. [Table 2.1](#tbl-mediator-improves-fit) compares two [linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form), both [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(1)
> > n_days <- 1000
> > heat_days <- tibble::tibble(day = 1:n_days) |>
> >   dplyr::mutate(
> >     temperature = rnorm(n_days),
> >     blackouts = temperature + rnorm(n_days),
> >     deaths = temperature + blackouts + rnorm(n_days)
> >   )
> > fit_heat <- lm(deaths ~ temperature, data = heat_days)
> > fit_heat_blackouts <- lm(deaths ~ temperature + blackouts, data = heat_days)
> > effect_heat <- coef(fit_heat)[["temperature"]]
> > effect_heat_blackouts <- coef(fit_heat_blackouts)[["temperature"]]
> > aic_heat <- AIC(fit_heat)
> > aic_heat_blackouts <- AIC(fit_heat_blackouts)
> > summary_heat <- summary(fit_heat)
> > summary_heat_blackouts <- summary(fit_heat_blackouts)
> > stopifnot(
> >   "the model with blackouts has the lower AIC" =
> >     aic_heat_blackouts < aic_heat
> > )
> > heat_models <- tibble::tribble(
> >   ~Covariates, ~`Temperature effect`, ~`Adjusted R-squared`, ~AIC,
> >   "Temperature", effect_heat, summary_heat$adj.r.squared, aic_heat,
> >   "Temperature, blackouts", effect_heat_blackouts,
> >   summary_heat_blackouts$adj.r.squared, aic_heat_blackouts
> > )
> > table_digits <- c(NA, 2, 2, 0)
> > heat_models |>
> >   knitr::kable(digits = table_digits)
> > ```
> >
> > | Covariates             | Temperature effect | Adjusted R-squared |  AIC |
> > |:-----------------------|-------------------:|-------------------:|-----:|
> > | Temperature            |               2.06 |               0.67 | 3627 |
> > | Temperature, blackouts |               1.03 |               0.84 | 2903 |
> >
> > Table 2.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) temperature effect and fit of two models for one simulated [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The true effect through both routes is 2.
>
> The model with blackouts has the higher [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ and the [lower](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), so both criteria prefer it. But its temperature [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is 1.03, about half of the total effect, because it leaves out the part of the effect that passes through blackouts. The model without blackouts [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the effect through both routes as 2.06.

> **NOTE:**
>
> **Example 2.3 (salmonellosis and weather)** [Figure 2.2](#fig-dag-salmonellosis-weather) shows plausible causes of the daily number of salmonellosis [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) in a city [\[8, pp. 116–118\]](#ref-dobson4e). High temperatures and heavy rainfall each make food poisoning more common, and both increase humidity. There is no reason why humidity itself would cause food poisoning, so no arrow joins humidity to salmonellosis.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > node_x <- c(Se = 1.5, C = 0, T = 1, R = 2, S = 0.8, H = 2.2)
> > node_y <- c(Se = 3, C = 1.5, T = 1.5, R = 1.5, S = 0, H = 0)
> > node_positions <- list(x = node_x, y = node_y)
> >
> > dag_salmonellosis_weather <- ggdag::dagify(
> >   S ~ T + R + C,
> >   H ~ T + R,
> >   T ~ Se,
> >   R ~ Se,
> >   labels = c(
> >     S = "Salmonellosis",
> >     T = "Temperature",
> >     R = "Rainfall",
> >     H = "Humidity",
> >     C = "Test change",
> >     Se = "Season"
> >   ),
> >   coords = node_positions
> > )
> >
> > dag_salmonellosis_weather |>
> >   ggdag::tidy_dagitty() |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = x, y = y, xend = xend, yend = yend) +
> >   ggdag::geom_dag_edges() +
> >   ggdag::geom_dag_label(
> >     ggplot2::aes(label = label),
> >     colour = "black", fill = "white", size = 4.5
> >   ) +
> >   ggplot2::xlim(-0.6, 3) +
> >   ggdag::theme_dag()
> > ```
> >
> > [![Causal diagram with six variables. Season, at the top, has arrows to temperature and rainfall. Temperature and rainfall each have an arrow to salmonellosis and an arrow to humidity. Test change has one arrow, to salmonellosis. No arrow joins humidity and salmonellosis.](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-34-1.png)](linear-models-fit-and-selection_files/figure-revealjs/unnamed-chunk-34-1.png "Figure 2.2: DAG for the salmonellosis and weather example. Each cause is drawn higher than its effects.")
> >
> > Figure 2.2: DAG for the salmonellosis and weather example. Each cause is drawn higher than its effects.
>
> Suppose that we want the effects of temperature and rainfall. The diagram helps us decide about the other variables:
>
> - **Humidity:** leave it out. Humidity is a [collider](../chapters/causal-inference.llms.md#def-collider) of temperature and rainfall, and it is associated with salmonellosis only through them. If rainfall is in the model, adding humidity only makes the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) less [precise](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision). If rainfall is not in the model, adding humidity can [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) the temperature effect, as [Example 2.4](#exm-humidity-adjustment) shows.
> - **Change in [test](https://morrison-lab.github.io/sds/classification.html#def-diagnostic-test):** including it is optional. During the study, the laboratories switched to a more sensitive test, so this variable [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the number of cases. It is separate from the weather, so leaving it out does not invalidate the estimates of the weather effects [\[8, p. 117\]](#ref-dobson4e).
> - **Season:** leave it out if temperature and rainfall are both in the model. Season causes both of them but has no arrow of its own to salmonellosis [\[8, pp. 117–118\]](#ref-dobson4e).
>
> Finally, DAG-informed variable definitions matter. In one intensive-care example, a “nutrition score” looked highly predictive of mortality until investigators clarified that people near death were often coded as zero because no assessment was completed. So the recorded variable combined nutrition with prognosis, and naive selection would overstate its scientific meaning [\[8, p. 118\]](#ref-dobson4e).

> **NOTE:**
>
> **Example 2.4 (Humidity biases the temperature effect only if rainfall is missing from the model)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) a year of daily [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that follow the diagram in [Figure 2.2](#fig-dag-salmonellosis-weather). The day-to-day [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of temperature and of rainfall within a season is 1, and one unit of temperature raises the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by 0.5. [Table 2.2](#tbl-humidity-adjustment) gives the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) temperature effect from four [linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Each call makes one new year of data. The argument only numbers the years.
> > simulate_weather <- function(year) {
> >   # Half of the days are in the warm season, in every year.
> >   warm <- rep(0:1, length.out = 365)
> >   tibble::tibble(warm) |>
> >     dplyr::mutate(
> >       temperature = warm + rnorm(365),
> >       rainfall = warm + rnorm(365),
> >       humidity = temperature + rainfall + rnorm(365),
> >       salmonellosis = 0.5 * temperature + 0.5 * rainfall + rnorm(365)
> >     )
> > }
> > temperature_estimate <- function(formula, data) {
> >   fit <- formula |>
> >     as.formula() |>
> >     lm(data = data)
> >   coef(fit)[["temperature"]]
> > }
> > weather_models <- tibble::tribble(
> >   ~covariates, ~formula,
> >   "Temperature, rainfall",
> >   "salmonellosis ~ temperature + rainfall",
> >   "Temperature, rainfall, humidity",
> >   "salmonellosis ~ temperature + rainfall + humidity",
> >   "Temperature, season",
> >   "salmonellosis ~ temperature + warm",
> >   "Temperature, season, humidity",
> >   "salmonellosis ~ temperature + warm + humidity"
> > )
> > set.seed(1)
> > n_years <- 500
> > years <- seq_len(n_years)
> > simulated_years <- purrr::map(years, simulate_weather)
> > weather_estimates <- weather_models |>
> >   tidyr::expand_grid(year = years) |>
> >   dplyr::mutate(
> >     data = simulated_years[year],
> >     estimate = purrr::map2_dbl(formula, data, temperature_estimate)
> >   ) |>
> >   dplyr::summarize(
> >     mean_estimate = mean(estimate),
> >     sd_estimate = sd(estimate),
> >     .by = covariates
> >   )
> > weather_estimates |>
> >   dplyr::rename(
> >     "Covariates" = covariates,
> >     "Mean" = mean_estimate,
> >     "SD" = sd_estimate
> >   ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Covariates                      |  Mean |    SD |
> > |:--------------------------------|------:|------:|
> > | Temperature, rainfall           | 0.502 | 0.047 |
> > | Temperature, rainfall, humidity | 0.498 | 0.075 |
> > | Temperature, season             | 0.504 | 0.054 |
> > | Temperature, season, humidity   | 0.250 | 0.067 |
> >
> > Table 2.2: [Mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) and [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) temperature effect in 500 simulated years. The true effect is 0.5. The last two models leave rainfall out.
>
> - **Rainfall is in the model:** the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is correct on average with or without humidity, because temperature and rainfall account for everything that humidity has in common with salmonellosis. Adding humidity makes the standard deviation of the estimate 1.6 times as large.
> - **Rainfall was not recorded:** adding season gives a correct estimate on average, because temperature and rainfall are related only through season. Adding humidity as well gives 0.25 on average, which is about half the true effect. Among days of one season with equal humidity, the warmer days tend to have less rain.

## 2.2 Mean squared error

We might want to [minimize](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) the [expected squared prediction error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) for new observations that weren’t in our data set when we fit the model. This quantity is also called the [population mean squared error (pMSE)](https://morrison-lab.github.io/sds/estimation.html#def-mse) of the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction):

$$\operatorname{pMSE}= {\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y- \hat{y}\right)\mathclose{}}^{2}\right]\mathclose{}}
\tag{2.1}$$

We could average the [squared errors](https://morrison-lab.github.io/lds/chapters/first-regression-model.html#def-squared-prediction-error) over the $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) that we used to fit the model:

$$\frac{1}{n}\sum_{i=1}^{n} {\mathopen{}\left(y_{i}- \hat{y}_i\right)\mathclose{}}^{2}
\tag{2.2}$$

Unfortunately, [Equation 2.2](#eq-in-sample-mse) gives a [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of [Equation 2.1](#eq-pmse-new-observation). If we want an [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) estimate, we will have to be clever.

This optimism in sample fit is one reason that $R^2$ is not enough for model selection. [Corollary 2.1](#cor-r2-added-predictors) says that $R^2$ never decreases when we add [explanatory variables](../chapters/Intro-to-GLMs.llms.md#def-predictors), even if those variables do not improve out-of-sample [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction). So selecting a model by maximizing $R^2$ alone can lead to [overfitting](https://morrison-lab.github.io/lds/chapters/bias-variance.html#def-overfitting).

> **NOTE:**
>
> **Theorem 2.1 (Adding predictors never increases the RSS)** Let one [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) contain every [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) of another one, and possibly more. [Fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) both to the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). The [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models)’s [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}_2$ is never greater than the smaller model’s $\operatorname{RSS}_1$:
>
> $$\operatorname{RSS}_2 \le \operatorname{RSS}_1
> \tag{2.3}$$

> **NOTE:**
>
> *Proof*. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ hold the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) of the smaller model for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i$ hold the added ones. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$ be their [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let $\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}\right)\mathclose{}$ be the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) at any values of these coefficients:
>
> $$\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}\right)\mathclose{} \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(y_{i}- {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}\right)\mathclose{}}^{2}
> \tag{2.4}$$
>
> [Ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) chooses the coefficients that make $\operatorname{RSS}$ as small as possible, so $\operatorname{RSS}_2$ is the [minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) of $\operatorname{RSS}$. Setting $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ removes the added predictors, so $\operatorname{RSS}$ at the smaller model’s [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_1$ is $\operatorname{RSS}_1$:
>
> $$\begin{aligned}
> \operatorname{RSS}_2
> &\le \operatorname{RSS}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}
> \\ &\quad \text{(a minimum is no greater than any other value)}
> \\
> &= \sum_{i=1}^n{\mathopen{}\left(y_{i}- {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_1\right)\mathclose{}}^{2}
> \\ &\quad \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}} \text{)}
> \\
> &= \operatorname{RSS}_1
> \\ &\quad \text{(definition of the RSS)}
> \end{aligned}
> \tag{2.5}$$

> **NOTE:**
>
> **Example 2.5 (RSS of two models for birthweight)**
>
> The model `bw_lm1` has sex and gestational age as [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). The model `bw_lm2` adds their [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction):
>
> Show R code
>
> ``` downlit
> list(smaller = bw_lm1, larger = bw_lm2) |> map_dbl(deviance)
> #> smaller  larger 
> #>  658771  652425
> ```
>
> The [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) does not have the greater [RSS](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), as [Theorem 2.1](#thm-rss-added-predictors) says.

> **NOTE:**
>
> **Corollary 2.1 (Adding predictors never decreases** $R^2$) Make the assumptions of [Theorem 2.1](#thm-rss-added-predictors), and suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are not all equal. Let $R^2_1$ and $R^2_2$ be the [coefficients of determination](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-r-squared) of the smaller model and the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models). The larger model’s $R^2$ is never less than the smaller model’s:
>
> $$R^2_2 \ge R^2_1
> \tag{2.6}$$
>
> [\[14, p. 235\]](#ref-james2021islr2e)

> **NOTE:**
>
> *Proof*. The [total sum of squares](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-tss) $\operatorname{TSS}$ depends only on the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), so it is the same positive number for both models. [Theorem 2.1](#thm-rss-added-predictors) gives the second step:
>
> $$\begin{aligned}
> R^2_2
> &= 1 - \frac{\operatorname{RSS}_2}{\operatorname{TSS}}
> && \text{(definition of } R^2 \text{)}
> \\
> &\ge 1 - \frac{\operatorname{RSS}_1}{\operatorname{TSS}}
> && \text{(the larger model's RSS is no greater)}
> \\
> &= R^2_1
> && \text{(definition of } R^2 \text{)}
> \end{aligned}
> \tag{2.7}$$

> **NOTE:**
>
> **Example 2.6 (Pure noise raises** $R^2$) We add [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), one at a time, to the `birthweight` model with sex and gestational age. Each one holds [random](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) numbers that have nothing to do with birthweight. [Figure 2.3](#fig-r2-added-predictors) shows $R^2$ and [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ after each addition.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(1)
> > n_noise <- 15
> > n_babies <- nrow(bw)
> > noise_values <- rnorm(n_babies * n_noise)
> > noise <- matrix(noise_values, ncol = n_noise)
> > r2_after_noise <- function(k) {
> >   noise_used <- noise[, seq_len(k), drop = FALSE]
> >   noise_fit <- if (k == 0) {
> >     bw_lm1
> >   } else {
> >     lm(weight ~ sex + age + noise_used, data = bw)
> >   }
> >   noise_summary <- summary(noise_fit)
> >   tribble(
> >     ~k, ~measure, ~value,
> >     k, "R-squared", noise_summary$r.squared,
> >     k, "Adjusted R-squared", noise_summary$adj.r.squared
> >   )
> > }
> > r2_noise <- 0:n_noise |>
> >   map(r2_after_noise) |>
> >   list_rbind()
> > r2_noise |>
> >   ggplot() +
> >   aes(x = k, y = value, color = measure, linetype = measure) +
> >   geom_line() +
> >   geom_point() +
> >   labs(
> >     x = "Number of noise predictors added",
> >     y = "Value of the measure",
> >     color = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two lines against the number of noise predictors. The line for R-squared rises at every step. The line for adjusted R-squared goes up and down.](linear-models-fit-and-selection_files/figure-revealjs/r2-added-predictors-1.png)](linear-models-fit-and-selection_files/figure-revealjs/r2-added-predictors-1.png "Figure 2.3: R^2 and adjusted R^2 of the birthweight model as noise predictors are added")
> >
> > Figure 2.3: $R^2$ and [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ of the `birthweight` model as [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) are added
>
> $R^2$ goes from 0.64 to 0.87, although the added predictors carry no information about birthweight. Adjusted $R^2$ goes from 0.61 to 0.51, because it charges for each added predictor.

With a training/test split, we estimate coefficients in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) and compute [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) in [held-out data](https://morrison-lab.github.io/sds/model-validation.html#def-held-out-set).

First, we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) from the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}_{\text{train}}$ and the [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_{\text{train}}$ of the [training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set):

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{train}} =
{\mathopen{}\left({\mathbf{X}_{\text{train}}}^{\top} \mathbf{X}_{\text{train}}\right)\mathclose{}}^{-1}
{\mathbf{X}_{\text{train}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_{\text{train}}
\tag{2.8}$$

Next, we find the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $\hat{\varepsilon}_i$ of each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in the [test set](https://morrison-lab.github.io/sds/model-validation.html#def-test-set), which has [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_{i}$ and [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_{i1}, \ldots, x_{ip}$:

$$\hat{\varepsilon}_i =
y_{i}-
\mathopen{}\left(
\hat{\beta}_{0,\text{train}} +
\sum_{j=1}^{p} \hat{\beta}_{j,\text{train}} x_{ij}
\right)\mathclose{}
\tag{2.9}$$

Finally, we combine the [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) of the $n_{\text{test}}$ observations in the [test set](https://morrison-lab.github.io/sds/model-validation.html#def-test-set). Let $I_{\text{test}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [set](https://morrison-lab.github.io/mcs/chapters/sets.html#def-set) of indices of these observations. The [sample root mean squared error (sRMSE)](https://morrison-lab.github.io/sds/model-validation.html#def-prediction-rmse) of these [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) is:

$$\operatorname{sRMSE}= \sqrt{
\frac{1}{n_{\text{test}}}
\sum_{i \in I_{\text{test}}} \hat{\varepsilon}_i^2
}
\tag{2.10}$$

## 2.3 Train/validation/test splits

In many applications, we split the data into training, validation, and [test sets](https://morrison-lab.github.io/sds/model-validation.html#def-test-set). This validation approach extends the basic train/test split by separating model tuning from final model assessment. This framework follows [\[14, pp. 198–201\]](#ref-james2021islr2e).

- Use the **[training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set)** to estimate model parameters.
- Use the **[validation set](https://morrison-lab.github.io/sds/model-validation.html#def-validation-set)** to compare candidate models, choose transformations, or tune hyperparameters.
- Use the **test set** once at the end to estimate final out-of-sample performance.

Keeping the test set untouched during model building helps avoid optimistic bias from repeatedly trying many models. If data are limited, $k$-fold cross-validation can replace a single validation split for more stable tuning.

An [example with one random split](https://morrison-lab.github.io/sds/model-validation.html#exm-train-validation-test-split) [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) fuel efficiency from vehicle weight, with the 32 cars of R’s `mtcars` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). It fits four models to the [training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set):

- The [linear fit](https://morrison-lab.github.io/sds/model-validation.html#fig-linear-model-superimposed) falls at a constant [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) and passes below the heaviest cars.
- The [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) [fit](https://morrison-lab.github.io/sds/model-validation.html#fig-quadratic-model-superimposed) levels off for heavy cars.
- The [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial) [fit](https://morrison-lab.github.io/sds/model-validation.html#fig-cubic-model-superimposed) turns slightly upward at the largest weights.
- The [quartic fit](https://morrison-lab.github.io/sds/model-validation.html#fig-quartic-model-superimposed) is similar to the cubic fit.

The [validation set](https://morrison-lab.github.io/sds/model-validation.html#def-validation-set) chooses among the four models. The [test set](https://morrison-lab.github.io/sds/model-validation.html#def-test-set) then [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) of the chosen model.

## 2.4 Cross-validation

Rather than one arbitrary split, $k$-fold cross-validation repeatedly partitions the data into training and test folds. For each split we compute [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), then summarize errors across folds and replications. The preferred model has lower prediction error, with simpler models favored when errors are similar.

When the number of candidate explanatory variables is small, we can compare all $2^p$ possible [subsets](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-subset) using the same cross-validation metric.

Show R code

``` downlit
data("carbohydrate", package = "dobson")
library(cvTools)
set.seed(1)
full_model <- lm(carbohydrate ~ ., data = carbohydrate)
cv_full <-
  full_model |> cvFit(
    data = carbohydrate, K = 5, R = 10,
    y = carbohydrate$carbohydrate
  )

reduced_model <- full_model |> update(formula = ~ . - age)

cv_reduced <-
  reduced_model |> cvFit(
    data = carbohydrate, K = 5, R = 10,
    y = carbohydrate$carbohydrate
  )

results_reduced <-
  tibble(
    model = "wgt+protein",
    errs = cv_reduced$reps[]
  )
results_full <-
  tibble(
    model = "wgt+age+protein",
    errs = cv_full$reps[]
  )

cv_results <-
  bind_rows(results_reduced, results_full)

cv_results |>
  summarize(.by = model, mean_error = mean(errs))
```

[Figure 2.4](#fig-cv-carbohydrate) compares the two models. Each of the 10 repeats divides the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) into five folds again, and gives one [root mean squared error](https://morrison-lab.github.io/sds/model-validation.html#def-prediction-rmse) for each model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> cv_results |>
>   ggplot(aes(y = model, x = errs)) +
>   geom_boxplot() +
>   labs(
>     x = "Cross-validated root mean squared error",
>     y = "Predictors"
>   )
> ```
>
> [![Two horizontal boxplots of cross-validated root mean squared error, one for the model with weight and protein and one for the model that also has age. The two boxes overlap.](linear-models-fit-and-selection_files/figure-revealjs/cv-carbohydrate-boxplots-1.png)](linear-models-fit-and-selection_files/figure-revealjs/cv-carbohydrate-boxplots-1.png "Figure 2.4: Cross-validated root mean squared error of two linear models for the carbohydrate data [@dobson4e], from 10 repeats with five folds each.")
>
> Figure 2.4: [Cross-validated](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) [root mean squared error](https://morrison-lab.github.io/sds/model-validation.html#def-prediction-rmse) of two [linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for the `carbohydrate` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[8\]](#ref-dobson4e), from 10 repeats with five [folds](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) each.

## 2.5 Comparing metrics

Show R code

``` downlit
compare_results <- tribble(
  ~model, ~cv_sRMSE, ~r.squared, ~adj.r.squared, ~train_sRMSE, ~loglik,
  "full",
  cv_full$cv,
  summary(full_model)$r.squared,
  summary(full_model)$adj.r.squared,
  sigma(full_model),
  logLik(full_model) |> as.numeric(),
  "reduced",
  cv_reduced$cv,
  summary(reduced_model)$r.squared,
  summary(reduced_model)$adj.r.squared,
  sigma(reduced_model),
  logLik(reduced_model) |> as.numeric()
)

compare_results
```

In this table, `train_sRMSE` is the [residual standard error](https://morrison-lab.github.io/lds/chapters/linear-regression-error.html#def-residual-standard-error). It divides the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) by $n$ minus the [number](https://morrison-lab.github.io/sds/data.html#def-count) of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), not by $n$.

The [partial F-test](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) compares the same two models on the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) used to fit them:

Show R code

``` downlit
anova(full_model, reduced_model)
```

## 2.6 Automated selection

### 2.6.1 Best subset selection

When the number of candidate [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) is modest, we can use **best subset selection**. For each model size $k = 0, 1, \ldots, p$, we fit all $\binom{p}{k}$ models and keep the best model of size $k$ (e.g., by lowest RSS in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set)).

Best subset selection yields at most $p+1$ candidate models to compare across model sizes, using criteria such as cross-validated [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), $C_p$, [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic)/BIC, or adjusted $R^2$. In that sense, best subset selection is more exhaustive than one-path methods like forward or backward [stepwise selection](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-stepwise).

For the whole [algorithm](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-algorithm), including how to compare the best models of different sizes, see James et al. [\[14, pp. 227–228\]](#ref-james2021islr2e).

Show R code

``` downlit
hers_subset <- rmb::hers |> haven::zap_labels() |>
  dplyr::select(LDL, age, weight, BMI, HDL, TG, SBP) |>
  tidyr::drop_na()

hers_lm_subset <- lm(
  LDL ~ age + weight + BMI + HDL + TG + SBP,
  data = hers_subset
)

hers_best_subset <- olsrr::ols_step_best_subset(hers_lm_subset)

hers_best_subset$metrics |>
  dplyr::arrange(dplyr::desc(adjr)) |>
  dplyr::slice_head(n = 5)
```

### 2.6.2 Stepwise regression

[Stepwise](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-stepwise) methods are another common approach. Forward selection adds variables one at a time. Backward selection starts with the full model and removes variables sequentially. The two approaches can select different variables from the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[8, p. 113\]](#ref-dobson4e).

> **WARNING:**
>
> Selecting [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) by their [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) causes several problems. They arise when software does the selection, and also when a person does it by hand [\[1, pp. 425–426\]](#ref-vittinghoff2e):
>
> - **[False positives](https://morrison-lab.github.io/sds/classification.html#def-false-positive):** the chance of at least one false positive can be much larger than the [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) of each [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests).
> - **Overconfident inference:** the p-values are too small and the [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are too narrow, because their [formulas](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) assume that the predictors were chosen before anyone saw the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
> - **[Testimation bias](../chapters/predictor-selection.llms.md#def-testimation-bias):** the [estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) can be too far from zero.
> - **Wrong predictors:** small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) often lead to a model that omits important predictors, and large ones to a model that includes unimportant predictors.
> - **Instability:** adding or deleting a few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can change which predictors are selected.
>
> Consider using [subject-matter knowledge](../chapters/causal-inference.llms.md#sec-pred-sel-dag), [cross-validation](../chapters/predictor-selection.llms.md#sec-pred-sel-cv), or penalized methods (such as the [LASSO](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso)) instead. See Harrell [\[15\]](#ref-rms2e) and Heinze et al. [\[16\]](#ref-heinze2018variable) for more discussion.

Show R code

``` downlit
olsrr::ols_step_both_aic(full_model)
#> 
#> 
#>                              Stepwise Summary                              
#> -------------------------------------------------------------------------
#> Step    Variable         AIC        SBC       SBIC       R2       Adj. R2 
#> -------------------------------------------------------------------------
#>  0      Base Model     140.773    142.764    83.068    0.00000    0.00000 
#>  1      protein (+)    137.950    140.937    80.438    0.21427    0.17061 
#>  2      weight (+)     132.981    136.964    77.191    0.44544    0.38020 
#> -------------------------------------------------------------------------
#> 
#> Final Model Output 
#> ------------------
#> 
#>                          Model Summary                          
#> ---------------------------------------------------------------
#> R                       0.667       RMSE                 5.505 
#> R-Squared               0.445       MSE                 30.301 
#> Adj. R-Squared          0.380       Coef. Var           15.879 
#> Pred R-Squared          0.236       AIC                132.981 
#> MAE                     4.593       SBC                136.964 
#> ---------------------------------------------------------------
#>  RMSE: Root Mean Square Error 
#>  MSE: Mean Square Error 
#>  MAE: Mean Absolute Error 
#>  AIC: Akaike Information Criteria 
#>  SBC: Schwarz Bayesian Criteria 
#> 
#>                                ANOVA                                
#> -------------------------------------------------------------------
#>                 Sum of                                             
#>                Squares        DF    Mean Square      F        Sig. 
#> -------------------------------------------------------------------
#> Regression     486.778         2        243.389    6.827    0.0067 
#> Residual       606.022        17         35.648                    
#> Total         1092.800        19                                   
#> -------------------------------------------------------------------
#> 
#>                                   Parameter Estimates                                    
#> ----------------------------------------------------------------------------------------
#>       model      Beta    Std. Error    Std. Beta      t        Sig      lower     upper 
#> ----------------------------------------------------------------------------------------
#> (Intercept)    33.130        12.572                  2.635    0.017     6.607    59.654 
#>     protein     1.824         0.623        0.534     2.927    0.009     0.509     3.139 
#>      weight    -0.222         0.083       -0.486    -2.662    0.016    -0.397    -0.046 
#> ----------------------------------------------------------------------------------------
```

### 2.6.3 Lasso

[Lasso](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso) is a penalized regression method that shrinks coefficient estimates toward zero. It adds an $\ell_{1}$ penalty term to the objective function, creating a trade-off between model fit and parsimony. The intercept is not penalized.

As the [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ increases, more coefficients are shrunken strongly, and some become exactly zero. So lasso both regularizes the model and performs variable selection. In practice, $\lambda$ is usually chosen by [cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) to minimize [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error).

For [Gaussian linear models](../chapters/Linear-models-overview.llms.md#def-lm-general-form), each penalized method minimizes the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) plus its own penalty. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ hold the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_0$ and the $p$ [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_1, \ldots, \beta_p$. The [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is:

$$\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} =
\sum_{i=1}^n
{\mathopen{}\left(
y_{i}- \beta_0 - \sum_{j=1}^{p} \beta_j x_{ij}
\right)\mathclose{}}^{2}
\tag{2.11}$$

The lasso penalizes the [absolute values](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) of the slopes:

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\text{lasso}} =
\arg \min_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
\mathopen{}\left\{
\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
+
\lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
\right\}\mathclose{}
\tag{2.12}$$

[Ridge regression](https://morrison-lab.github.io/lds/chapters/regularization.html#def-ridge-regression) penalizes their [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square):

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\text{ridge}} =
\arg \min_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
\mathopen{}\left\{
\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
+
\lambda\sum_{j=1}^{p} \beta_j^2
\right\}\mathclose{}
\tag{2.13}$$

The [elastic net](https://morrison-lab.github.io/lds/chapters/elastic-net.html#def-elastic-net) mixes the two penalties, with a weight $\alpha$ from 0 to 1:

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\text{elastic-net}} =
\arg \min_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
\mathopen{}\left\{
\operatorname{RSS}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
+
\lambda
\mathopen{}\left(
\alpha\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
+
\frac{1-\alpha}{2} \sum_{j=1}^{p} \beta_j^2
\right)\mathclose{}
\right\}\mathclose{}
\tag{2.14}$$

Show R code

``` downlit
library(glmnet)
y <- carbohydrate$carbohydrate
x <- carbohydrate |>
  select(age, weight, protein) |>
  as.matrix()
fit <- glmnet(x, y)
```

[Figure 2.5](#fig-carbs-lasso) shows how the lasso [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for the `carbohydrate` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) change as $\lambda$ increases from left to right. All three coefficients shrink to zero: `age` gets there first, then `weight`, and finally `protein`.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> autoplot(fit, xvar = "lambda")
> ```
>
> [![Three lines, one for each coefficient, plotted against the log of lambda. All three move toward zero from left to right. The age line reaches zero first, then weight, then protein.](linear-models-fit-and-selection_files/figure-revealjs/carbs-lasso-path-1.png)](linear-models-fit-and-selection_files/figure-revealjs/carbs-lasso-path-1.png "Figure 2.5: Lasso coefficients of the three predictors in the carbohydrate data [@dobson4e], at different values of \lambda. The numbers along the top say how many coefficients are not zero.")
>
> Figure 2.5: [Lasso](https://morrison-lab.github.io/lds/chapters/lasso.html#def-lasso) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the three [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the `carbohydrate` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[8\]](#ref-dobson4e), at different values of $\lambda$. The numbers along the top say how many coefficients are not zero.

Show R code

``` downlit
set.seed(1)
cvfit <- cv.glmnet(x, y)
cvfit
#> 
#> Call:  cv.glmnet(x = x, y = y) 
#> 
#> Measure: Mean-Squared Error 
#> 
#>     Lambda Index Measure   SE Nonzero
#> min  0.017    58    48.8 10.9       3
#> 1se  2.149     6    58.2 13.7       2
```

[Figure 2.6](#fig-carbs-lasso-cv) shows the [cross-validated](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) at each value of $\lambda$. Its horizontal axis is $-{\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}$, so $\lambda$ decreases from left to right.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot(cvfit)
> ```
>
> [![Dots with error bars for the cross-validated mean squared error of the lasso, plotted against minus the log of lambda. The dots fall steeply at the left and are nearly flat after that. Dotted vertical lines mark two choices of lambda.](linear-models-fit-and-selection_files/figure-revealjs/carbs-lasso-cv-1.png)](linear-models-fit-and-selection_files/figure-revealjs/carbs-lasso-cv-1.png "Figure 2.6: Cross-validated mean squared error of the lasso for the carbohydrate data [@dobson4e]. Each bar is two standard errors long, with its dot in the middle. The right dotted line marks the \lambda with the smallest mean squared error. The left dotted line marks the \lambda that the one-standard-error rule chooses. The numbers along the top say how many coefficients are not zero.")
>
> Figure 2.6: [Cross-validated](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) of the [lasso](https://morrison-lab.github.io/lds/chapters/lasso.html#def-lasso) for the `carbohydrate` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[8\]](#ref-dobson4e). Each bar is two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) long, with its dot in the middle. The right dotted line marks the $\lambda$ with the smallest mean squared error. The left dotted line marks the $\lambda$ that the [one-standard-error rule](https://morrison-lab.github.io/sds/model-validation.html#def-one-se-rule) chooses. The numbers along the top say how many [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are not zero.

Show R code

``` downlit
coef(cvfit, s = "lambda.1se")
#> 4 x 1 sparse Matrix of class "dgCMatrix"
#>             lambda.1se
#> (Intercept)  34.424097
#> age           .       
#> weight       -0.066205
#> protein       0.660679
```

## 2.7 Comparing nested models

### 2.7.1 Likelihood ratio test for nested models

For a general MLE-focused discussion of likelihood-ratio tests, see [Likelihood ratio tests for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles).

A **[likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) (LRT)** compares two [nested models](#def-nested-lm) by computing twice the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) their [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). Let $\ell_1$ and $\ell_0$ be the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) log-likelihoods of the [full model](#def-nested-lm) and the [reduced model](#def-nested-lm). In large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), if the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is true, then:

$$2 \mathopen{}\left(\ell_1 - \ell_0\right)\mathclose{} \;\dot\sim\; \chi^{2}_q
\tag{2.15}$$

Here $q = p_2 - p_1$ is the [number](https://morrison-lab.github.io/sds/data.html#def-count) of extra [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) in the full model.

Show R code

``` downlit
logLik(bw_lm2)
#> 'log Lik.' -156.579 (df=5)
logLik(bw_lm1)
#> 'log Lik.' -156.695 (df=4)

log_LR <- (logLik(bw_lm2) - logLik(bw_lm1)) |> as.numeric()
delta_df <- (bw_lm1$df.residual - df.residual(bw_lm2))


x_max <- 1
```

[Figure 2.7](#fig-chisq-plot) shows the [chi-square](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) for this [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt). The red line marks the observed [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat). The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is the area under the curve to the right of that line. The gray region shows the part of that area that fits in the plot.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> d_log_LR <- function(x, df = delta_df) dchisq(x, df = df)
>
> shaded_range <- c(2 * log_LR, x_max)
>
> chisq_plot <-
>   ggplot() +
>   geom_function(fun = d_log_LR) +
>   stat_function(
>     fun = d_log_LR,
>     xlim = shaded_range,
>     geom = "area",
>     fill = "gray"
>   ) +
>   geom_segment(
>     aes(
>       x = 2 * log_LR,
>       xend = 2 * log_LR,
>       y = 0,
>       yend = d_log_LR(2 * log_LR)
>     ),
>     col = "red"
>   ) +
>   xlim(0.0001, x_max) +
>   ylim(0, 4) +
>   ylab("Density, p(X=x)") +
>   xlab("Likelihood-ratio test statistic [x] = 2 * log(likelihood ratio)") +
>   theme_classic()
> chisq_plot |> print()
> ```
>
> [![A chi-square density curve that falls steeply from left to right. A red vertical line marks the observed test statistic. The area under the curve to the right of the line is gray.](linear-models-fit-and-selection_files/figure-revealjs/chisq-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/chisq-plot-1.png "Figure 2.7: Chi-square density with 1 degree of freedom.  The red line is at the likelihood ratio statistic of these data, 0.232. The gray area is the part of the p-value that fits in the plot.")
>
> Figure 2.7: [Chi-square](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) with 1 degree of freedom. The red line is at the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) of these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), 0.232. The gray area is the part of the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) that fits in the plot.

Now we can get the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value):

Show R code

``` downlit
pchisq(
  q = 2 * log_LR,
  df = delta_df,
  lower = FALSE
) |>
  print()
#> [1] 0.629806
```

In practice you don’t have to do this by hand; there are functions to do it for you:

Show R code

``` downlit
# built in
lmtest::lrtest(bw_lm2, bw_lm1)
```

### 2.7.2 Partial F-test for nested linear models

See Vittinghoff et al. [\[1, p. 81\]](#ref-vittinghoff2e) and Dobson and Barnett [\[8, pp. 99–100\]](#ref-dobson4e) for further discussion.

#### Setup

Suppose we have a [reduced](#def-reduced-model) and a [full](#def-full-model) [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) that are [nested](#def-nested-lm) (defined in this section):

> **NOTE:**
>
> **Definition 2.1 (Reduced model)**
>
> In a comparison of two [linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form), the **reduced model** is the one with fewer [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[17\]](#ref-wiktionary_reduced), [\[18\]](#ref-wiktionary_model). The reduced model ([Equation 2.16](#eq-lm-reduced)) has $p_1$ parameters:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\
> &= \beta_0 + \beta_1 x_1 + \cdots + \beta_{p_1 - 1} x_{p_1 - 1}
> \end{aligned}
> \tag{2.16}$$

> **NOTE:**
>
> **Definition 2.2 (Full model)**
>
> The **full model** ([Equation 2.17](#eq-lm-full)) adds a [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$ of $q$ extra [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), with [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$, to the [reduced model](#def-reduced-model), so it has $p_2 = p_1 + q$ parameters [\[18\]](#ref-wiktionary_model), [\[19\]](#ref-wiktionary_full):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right]\mathclose{}}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}
> \\
> &= \beta_0 + \beta_1 x_1 + \cdots + \beta_{p_1 - 1} x_{p_1 - 1}
>   + \gamma_1 z_1 + \cdots + \gamma_q z_q
> \end{aligned}
> \tag{2.17}$$

> **NOTE:**
>
> **Definition 2.3 (Nested linear models)**
>
> A [reduced model](#def-reduced-model) and a [full model](#def-full-model) are **nested** when the reduced model is a special case of the full model. Imposing the constraint $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ on [Equation 2.17](#eq-lm-full) gives [Equation 2.16](#eq-lm-reduced).

The [null](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) and [alternative hypotheses](https://morrison-lab.github.io/sds/inference.html#def-alternative-hypothesis) are:

$$\begin{aligned}
H_0 &: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
&& \text{(reduced model)}
\\
H_A &: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} \neq \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
&& \text{(full model)}
\end{aligned}
\tag{2.18}$$

> **NOTE:**
>
> **Example 2.7 (Nested models: `birthweight` data)**
>
> This example applies the [reduced model](#def-reduced-model), [full model](#def-full-model), and [nested models](#def-nested-lm) definitions to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The reduced model has $p_1 = 3$ parameters:
>
> $${{\mathbb{E}\mathopen{}\left[\text{weight} \mid\text{sex}, \text{age}\right]\mathclose{}}} = \beta_0 + \beta_{\text{sex}} \cdot \text{sex} + \beta_A \cdot \text{age} \tag{2.19}$$
>
> The **full model** adds an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) ($q = 1$ extra parameter, $p_2 = 4$):
>
> $${{\mathbb{E}\mathopen{}\left[\text{weight} \mid\text{sex}, \text{age}\right]\mathclose{}}} = \beta_0 + \beta_{\text{sex}} \cdot \text{sex} + \beta_A \cdot \text{age} + \beta_{AM} \cdot \text{sex} \cdot \text{age} \tag{2.20}$$
>
> The [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is $H_0: \beta_{AM} = 0$, and the [alternative hypothesis](https://morrison-lab.github.io/sds/inference.html#def-alternative-hypothesis) is $H_A: \beta_{AM} \neq 0$.

------------------------------------------------------------------------

#### F-statistic

> **NOTE:**
>
> **Definition 2.4 (Partial F-statistic)** Let $\operatorname{RSS}_0$ and $\operatorname{RSS}_1$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of the [reduced model](#def-reduced-model) and the [full model](#def-full-model), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). The **partial F-statistic** is the decrease in the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) per extra [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), divided by the full model’s residual sum of squares per [residual degree of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist):
>
> $$F
> \stackrel{\text{def}}{=}\frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1) \,/\, q}
>        {\operatorname{RSS}_1 \,/\, (n- p_2)}
> \tag{2.21}$$
>
> where:
>
> - $\operatorname{RSS}_0 = \sum_{i=1}^n{\mathopen{}\left(y_i - \hat{y}_i^{(0)}\right)\mathclose{}}^{2}$, with the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_i^{(0)}$ of the reduced model;
> - $\operatorname{RSS}_1 = \sum_{i=1}^n{\mathopen{}\left(y_i - \hat{y}_i^{(1)}\right)\mathclose{}}^{2}$, with the fitted values $\hat{y}_i^{(1)}$ of the full model;
> - $q = p_2 - p_1$ is the number of extra coefficients in the full model, which is the number of constraints that $H_0$ imposes;
> - $n- p_2$ is the [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) of the full model.

> **NOTE:**
>
> **Example 2.8 (The partial F-statistic of the birthweight interaction)**
>
> Show R code
>
> ``` downlit
> pf_rss_0 <- deviance(bw_lm1)
> pf_rss_1 <- deviance(bw_lm2)
> pf_df <- df.residual(bw_lm2)
> pf_mean_square <- pf_rss_1 / pf_df
> pf_drop <- pf_rss_0 - pf_rss_1
> pf_stat <- pf_drop / pf_mean_square
> pf_anova <- anova(bw_lm1, bw_lm2)$F[2]
> pf_agrees <- all.equal(pf_stat, pf_anova) |> isTRUE()
> stopifnot(pf_agrees, pf_stat < 1)
> pf_show <- function(x) round(x) |> format(scientific = FALSE)
> tibble::tibble(pf_rss_0, pf_rss_1, pf_df, pf_stat)
> ```
>
> The models in [Example 2.7](#exm-nested-lm-bw) have $p_1 = 3$ and $p_2 = 4$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so $q = 1$. With $n= 24$ babies, the [full model](#def-nested-lm) has 20 [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist). The [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) are $\operatorname{RSS}_0 = 658771 \text{ g}^2$ and $\operatorname{RSS}_1 = 652425 \text{ g}^2$. So the [partial F-statistic](#def-partial-F-statistic) is
>
> $$\begin{aligned}
> F
> &= \frac{(658771 - 652425) \,/\, 1}{652425 \,/\, 20}
> && \text{(substitute)}
> \\
> &\approx \frac{6346}{32621}
> && \text{(subtract and divide)}
> \\
> &\approx 0.195
> && \text{(divide)}
> \end{aligned}
> \tag{2.22}$$
>
> `anova(bw_lm1, bw_lm2)` gives the same value.
>
> This value is less than 1: the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) decreases the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) by 6346 $\text{g}^2$, which is less than the full model’s residual sum of squares per [degree of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist).

To find the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [partial F-statistic](#def-partial-F-statistic) when $H_0$ is true, we rotate the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) so that each model’s [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) becomes a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of squared terms.

> **NOTE:**
>
> **Lemma 2.1 (Rotating independent Gaussian errors gives independent standard Gaussian variables)** Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ be a [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0 and the same positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let $\mathbf{U}$ be an $n\times n$ [orthogonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-orthogonal-matrix), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}\stackrel{\text{def}}{=}\frac{1}{\sigma} {\mathbf{U}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$. Then the entries of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variables:
>
> $$Z_1, \ldots, Z_{n} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, 1\right)\mathclose{}}
> \tag{2.23}$$

> **NOTE:**
>
> *Proof*. First, we solve for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$:
>
> $$\begin{aligned}
> \sigma\mathbf{U} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}
> &= \sigma\mathbf{U} \cdot \frac{1}{\sigma} {\mathbf{U}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}\text{)}
> \\
> &= \mathbf{U} {\mathbf{U}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}} % <!-- check-macro-expansions: allow: this step only simplifies the scalar -->
> && \text{(} \sigma\cdot 1 / \sigma= 1 \text{)}
> \\
> &= \mathbf{I}_{n\times n}\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(} \mathbf{U} \text{ is orthogonal)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(multiply by the identity matrix)}
> \end{aligned}
> \tag{2.24}$$
>
> The [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so their [joint density](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-density-mass) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} = {(w_1, \ldots, w_{n})}^{\top}$ is the product of $n$ [Gaussian densities](https://morrison-lab.github.io/pds/random-variables.html#def-normal):
>
> $$\begin{aligned}
> \mathbb{p}_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}})
> &= \prod_{i=1}^{n} (2\pi\sigma^2)^{-1/2} {\operatorname{exp}\mathopen{}\left\{-\frac{w_i^2}{2\sigma^2}\right\}\mathclose{}}
> && \text{(independence)}
> \\
> &= (2\pi\sigma^2)^{-n/2} \prod_{i=1}^{n} {\operatorname{exp}\mathopen{}\left\{-\frac{w_i^2}{2\sigma^2}\right\}\mathclose{}}
> && \text{(collect the constant factors)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2} \sum_{i=1}^nw_i^2\right\}\mathclose{}}
> && \text{(add the exponents)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}\right\rVert\mathclose{}}^2}{2\sigma^2}\right\}\mathclose{}}
> && \text{(squared length)}
> \end{aligned}
> \tag{2.25}$$
>
> According to [Equation 2.24](#eq-rotated-errors-inverse), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$ [exactly when](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}= \sigma\mathbf{U}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$. This change of variables multiplies volumes by the [absolute value](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) of a [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant):
>
> $$\begin{aligned}
> \mathopen{}\left|{\det\mathopen{}\left(\sigma\mathbf{U}\right)\mathclose{}}\right|\mathclose{}
> &= \mathopen{}\left|\sigma^{n}{\det\mathopen{}\left(\mathbf{U}\right)\mathclose{}}\right|\mathclose{}
> && \text{(determinant of a scalar multiple)}
> \\
> &= \sigma^{n}\mathopen{}\left|{\det\mathopen{}\left(\mathbf{U}\right)\mathclose{}}\right|\mathclose{}
> && \text{(} \sigma\text{ is positive)}
> \\
> &= \sigma^{n}
> && \text{(} \mathbf{U} \text{ is orthogonal, so } \mathopen{}\left|{\det\mathopen{}\left(\mathbf{U}\right)\mathclose{}}\right|\mathclose{} = 1 \text{)}
> \end{aligned}
> \tag{2.26}$$
>
> So the [joint density](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-density-mass) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}$ is:
>
> $$\begin{aligned}
> \mathbb{p}_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}})
> &= \mathbb{p}_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}(\sigma\mathbf{U}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}) \cdot \sigma^{n}
> \\ &\quad \text{(change of variables)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\sigma\mathbf{U}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2\sigma^2}\right\}\mathclose{}} \cdot \sigma^{n}
> \\ &\quad \text{(density of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}\text{)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{\sigma^2{\mathopen{}\left\lVert\mathbf{U}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2\sigma^2}\right\}\mathclose{}} \cdot \sigma^{n}
> \\ &\quad \text{(move } \sigma\text{ out of the squared length)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\mathbf{U}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2}\right\}\mathclose{}} \cdot \sigma^{n}
> \\ &\quad \text{(} \sigma^2/\sigma^2= 1 \text{)}
> \\
> &= (2\pi\sigma^2)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2}\right\}\mathclose{}} \cdot \sigma^{n}
> \\ &\quad \text{(orthogonal matrices preserve length)}
> \\
> &= (2\pi)^{-n/2}\, \sigma^{-n} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2}\right\}\mathclose{}} \cdot \sigma^{n}
> \\ &\quad \text{(split the power)}
> \\
> &= (2\pi)^{-n/2} {\operatorname{exp}\mathopen{}\left\{-\frac{{\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\right\rVert\mathclose{}}^2}{2}\right\}\mathclose{}}
> \\ &\quad \text{(} \sigma^{-n} \cdot \sigma^{n} = 1 \text{)}
> \\
> &= \prod_{j=1}^{n} (2\pi)^{-1/2} {\operatorname{exp}\mathopen{}\left\{-\frac{z_j^2}{2}\right\}\mathclose{}}
> \\ &\quad \text{(split the sum of squares into factors)}
> \end{aligned}
> \tag{2.27}$$
>
> The fifth step uses the [theorem](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) [Orthogonal matrices preserve length](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#thm-orthogonal-norm). The last line is a product of $n$ [standard Gaussian densities](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), one for each $z_j$, so the $Z_j$ are [independent standard Gaussian variables](https://morrison-lab.github.io/pds/independence.html#thm-indpt-density).

> **NOTE:**
>
> **Example 2.9 (Two errors, rotated by 30 degrees)** Take two [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) with a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of 2. Let the first [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{U}$ be the horizontal [unit vector](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-unit-vector), and let the second be the vertical one, both turned by 30 degrees:
>
> $$\mathbf{U} = \begin{pmatrix}\cos 30^\circ & -\sin 30^\circ \\ \sin 30^\circ & \cos 30^\circ\end{pmatrix}
> \tag{2.28}$$
>
> [Figure 2.8](#fig-rotated-errors) shows 1,000 simulated [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise), before and after the rotation. The cloud on the left has no preferred direction, so turning it changes nothing about its shape. Dividing by $\sigma$ then gives each coordinate a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of about 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(204)
> > angle <- pi / 6
> > cos_angle <- cos(angle)
> > sin_angle <- sin(angle)
> > # matrix() fills one column at a time
> > rot_entries <- c(cos_angle, sin_angle, -sin_angle, cos_angle)
> > rot <- matrix(rot_entries, nrow = 2)
> > sim_errors <- rnorm(2000, sd = 2) |> matrix(ncol = 2)
> > sim_z <- sim_errors %*% rot / 2
> > sd_z1 <- sd(sim_z[, 1])
> > sd_z2 <- sd(sim_z[, 2])
> > cor_z <- cor(sim_z[, 1], sim_z[, 2])
> > panels <- c("Errors", "Rotated and divided by \u03c3")
> > first_coord <- c(sim_errors[, 1], sim_z[, 1])
> > second_coord <- c(sim_errors[, 2], sim_z[, 2])
> > point_panel <- rep(panels, each = 1000) |> factor(levels = panels)
> > rot_data <- tibble::tibble(
> >   x = first_coord, y = second_coord, panel = point_panel
> > )
> > arrow_panel <- factor(panels[1], levels = panels)
> > arrows <- tibble::tibble(
> >   xend = 4 * rot[1, ], yend = 4 * rot[2, ], panel = arrow_panel
> > )
> > arrow_head_size <- grid::unit(0.1, "inches")
> > arrow_head <- grid::arrow(length = arrow_head_size)
> > ggplot2::ggplot(rot_data, ggplot2::aes(x = x, y = y)) +
> >   ggplot2::geom_point(alpha = 0.25) +
> >   ggplot2::geom_segment(
> >     data = arrows,
> >     ggplot2::aes(x = 0, y = 0, xend = xend, yend = yend),
> >     arrow = arrow_head,
> >     color = "red", linewidth = 1
> >   ) +
> >   ggplot2::facet_wrap(~panel) +
> >   ggplot2::coord_equal() +
> >   ggplot2::labs(x = "First coordinate", y = "Second coordinate")
> > ```
> >
> > [![Two scatterplots of the same 1,000 simulated points. On the left, the two errors form a round cloud around zero, mostly within 6 units, with two arrows at a right angle, turned 30 degrees counterclockwise from the axes. On the right, the rotated and rescaled errors form a round cloud mostly within 3 units.](linear-models-fit-and-selection_files/figure-revealjs/rotated-errors-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/rotated-errors-plot-1.png "Figure 2.8: 1,000 simulated pairs of independent Gaussian errors (left, with arrows along the columns of \mathbf{U}) and the matching pairs (Z_1, Z_2) (right)")
> >
> > Figure 2.8: 1,000 simulated [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) (left, with arrows along the [columns of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{U}$) and the matching pairs $(Z_1, Z_2)$ (right)
>
> In this [simulation](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study), the [sample standard deviations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) of $Z_1$ and $Z_2$ are 0.97 and 0.98, and their [sample correlation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-pearson-r) is 0.

> **NOTE:**
>
> **Lemma 2.2 (If the reduced model holds, each model’s residual sum of squares is a sum of squared rotated errors)** Let $\mathbf{X}_0$ be the $n\times p_1$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the [reduced model](#def-nested-lm), and let $\mathbf{X}_1$ be the $n\times p_2$ design matrix of the [full model](#def-nested-lm), whose first $p_1$ [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) are $\mathbf{X}_0$. Suppose that the [rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-rank) of $\mathbf{X}_1$ is $p_2$, that $p_2$ is less than the number $n$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and that the [reduced model](#def-nested-lm) holds:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}= \mathbf{X}_0 \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> \tag{2.29}$$
>
> where $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ is the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise), with positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Then there is an [orthogonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-orthogonal-matrix) $\mathbf{U}$, which depends only on $\mathbf{X}_1$, such that both [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) are [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of entries of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}\stackrel{\text{def}}{=}\frac{1}{\sigma}{\mathbf{U}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$. For either model, with $r$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) ($p_1$ or $p_2$ of them):
>
> $$\operatorname{RSS}= \sigma^2\sum_{j=r+1}^{n} Z_j^2
> \tag{2.30}$$

> **NOTE:**
>
> *Proof*. *Choosing* $\mathbf{U}$. The $p_2$ [columns of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{X}_1$ are [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent), because $\mathbf{X}_1$ has [rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-rank) $p_2$. So we can [add vectors to them](https://morrison-lab.github.io/lads/linear-algebra-bases.html#thm-extend-basis) to get a [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) of $\mathbb{R}^{n}$. Apply the [Gram-Schmidt process](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-gram-schmidt) to this basis, in order, and call the resulting [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_{n}$. These vectors are [orthonormal](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthonormal-vectors), so the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{U}$ with these [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) is [orthogonal](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-orthogonal-matrix). [At every step](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#thm-gram-schmidt), the vectors so far have the same [span](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-span) as the columns they came from. Therefore, $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_{p_1}$ span the [column space](https://morrison-lab.github.io/lads/linear-algebra-column-null-space.html#def-column-space) of $\mathbf{X}_0$, and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_{p_2}$ span the column space of $\mathbf{X}_1$.
>
> *Subtracting the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) from* $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$. In a model with $r$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the vector of [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}$ is the [orthogonal projection of](https://morrison-lab.github.io/sds/correlation-regression.html#thm-hat-matrix-projects) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ onto the column space of its [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_r$ is an [orthonormal basis](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-orthonormal-basis) of that [column space](https://morrison-lab.github.io/lads/linear-algebra-column-null-space.html#def-column-space). So we can use the [theorem](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) [Projecting with an orthonormal basis](https://morrison-lab.github.io/lads/linear-algebra-projections.html#thm-projector-onb) and the theorem [Coordinates in an orthonormal basis are dot products](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#thm-orthonormal-expansion):
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}- \sum_{j=1}^{r} (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}})\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(project onto the column space)}
> \\
> &= \sum_{j=1}^{n} (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}})\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> - \sum_{j=1}^{r} (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}})\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(coordinates of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\text{ in the basis)}
> \\
> &= \sum_{j=r+1}^{n} (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}})\, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(subtract the first } r \text{ terms)}
> \end{aligned}
> \tag{2.31}$$
>
> *The coordinates.* Take any $j$ greater than $r$. Since $r$ is at least $p_1$, the vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ is [orthogonal](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthogonal-vectors) to each of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_{p_1}$, and so to every vector in the [column space](https://morrison-lab.github.io/lads/linear-algebra-column-null-space.html#def-column-space) of $\mathbf{X}_0$, including $\mathbf{X}_0\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathopen{}\left(\mathbf{X}_0\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}\right)\mathclose{}
> && \text{(the reduced model holds)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathbf{X}_0\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(distribute)}
> \\
> &= 0 + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(orthogonal)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(drop the zero)}
> \\
> &= \sigma Z_j
> && \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Z}}\vphantom{Z}}\text{)}
> \end{aligned}
> \tag{2.32}$$
>
> *The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square).*
>
> $$\begin{aligned}
> \operatorname{RSS}
> &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(definition of } \operatorname{RSS}\text{)}
> \\
> &= {\mathopen{}\left\lVert\sum_{j=r+1}^{n} \sigma Z_j \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right\rVert\mathclose{}}^2
> \\ &\quad \text{(substitute the previous two results)}
> \\
> &= \mathopen{}\left(\sum_{i=r+1}^{n} \sigma Z_i \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_i\right)\mathclose{} \cdot \mathopen{}\left(\sum_{j=r+1}^{n} \sigma Z_j \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{} % <!-- check-macro-expansions: allow: a dot product of two sums, not a power -->
> \\ &\quad \text{(squared length as a dot product)}
> \\
> &= \sum_{i=r+1}^{n} \sum_{j=r+1}^{n} \sigma^2Z_i Z_j \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}
> \\ &\quad \text{(distribute)}
> \\
> &= \sum_{j=r+1}^{n} \sigma^2Z_j^2 \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j = 0 \text{ when } i \ne j \text{)}
> \\
> &= \sum_{j=r+1}^{n} \sigma^2Z_j^2
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j = 1 \text{)}
> \\
> &= \sigma^2\sum_{j=r+1}^{n} Z_j^2
> \\ &\quad \text{(factor out } \sigma^2\text{)}
> \end{aligned}
> \tag{2.33}$$

> **NOTE:**
>
> **Example 2.10 (Splitting the squared errors of a simulated birthweight sample)** In [Example 2.7](#exm-nested-lm-bw), the [reduced model](#def-nested-lm) has $p_1 = 3$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [full model](#def-nested-lm) has $p_2 = 4$. We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 24 birthweights for which the reduced model holds, because then we know the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise): the true [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) are the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of `bw_lm1`, and $\sigma$ is its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), 177 grams.
>
> Show R code
>
> ``` downlit
> x_full <- model.matrix(bw_lm2)
> n_bw <- nrow(x_full)
> sigma_sim <- sigma(bw_lm1)
> u_mat <- qr(x_full) |> qr.Q(complete = TRUE)
> set.seed(204)
> err_sim <- rnorm(n_bw, sd = sigma_sim)
> # predict() follows the rows of bw, which was sorted after fitting bw_lm1
> mean_sim <- predict(bw_lm1, newdata = bw)
> y_sim <- mean_sim + err_sim
> err_rotated <- t(u_mat) %*% err_sim
> z_sim <- drop(err_rotated) / sigma_sim
>
> sim_fit_reduced <- lm(y_sim ~ sex + age, data = bw)
> sim_fit_full <- lm(y_sim ~ sex + age + sex:age, data = bw)
> sim_rss_reduced <- deviance(sim_fit_reduced)
> sim_rss_full <- deviance(sim_fit_full)
> z_sum_reduced <- sum(z_sim[4:n_bw]^2)
> z_sum_full <- sum(z_sim[5:n_bw]^2)
>
> model_sizes <- c("reduced", "full")
> rss_by_lm <- c(sim_rss_reduced, sim_rss_full)
> z_sums <- c(z_sum_reduced, z_sum_full)
> rss_sim <- data.frame(
>   model = model_sizes,
>   by_lm = rss_by_lm,
>   by_rotation = sigma_sim^2 * z_sums
> )
> rss_agrees <- all.equal(rss_sim$by_lm, rss_sim$by_rotation) |> isTRUE()
> stopifnot(rss_agrees)
> rss_sim
> ```
>
> The two calculations agree, as [Lemma 2.2](#lem-rss-rotated) says. [Figure 2.9](#fig-rss-rotated-bw) shows every term $\sigma^2Z_j^2$. The two [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) differ by exactly one term, the one with $j = 4$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rot_groups <- c("neither", "reduced model only", "both models")
> > rot_group_sizes <- c(3, 1, n_bw - 4)
> > rot_included <- rep(rot_groups, times = rot_group_sizes) |>
> >   factor(levels = rot_groups)
> > rot_index <- seq_len(n_bw)
> > tibble::tibble(
> >   j = rot_index,
> >   term = sigma_sim^2 * z_sim^2 / 1000,
> >   included = rot_included
> > ) |>
> >   ggplot2::ggplot(ggplot2::aes(x = j, y = term, fill = included)) +
> >   ggplot2::geom_col() +
> >   ggplot2::labs(
> >     x = "Rotated coordinate, j",
> >     y = "Squared rotated error\n(thousands of squared grams)",
> >     fill = "In the RSS of"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Bar chart of 24 squared rotated errors, in thousands of squared grams, in the order of the rotated coordinates. Bars 1 to 3 are in neither residual sum of squares, bar 4, with height 99, is only in that of the reduced model, and bars 5 to 24 are in both.](linear-models-fit-and-selection_files/figure-revealjs/rss-rotated-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/rss-rotated-plot-1.png "Figure 2.9: Squared rotated errors \sigma^2Z_j^2 in one simulated birthweight sample, by the residual sums of squares that contain them")
> >
> > Figure 2.9: Squared rotated [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\sigma^2Z_j^2$ in one simulated birthweight [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), by the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) that contain them

> **NOTE:**
>
> **Theorem 2.2 (If the reduced model holds, the partial F-statistic has an F-distribution)** Suppose that the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon_i$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0 and the same positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Suppose that the [rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-rank) of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the [full model](#def-nested-lm) is $p_2$, which is less than the number $n$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). If $H_0$ is true, so that the [reduced model](#def-nested-lm) holds, then the [partial F-statistic](#def-partial-F-statistic) has an [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist). Its [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-f-dist) are the number $q$ of extra [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) $n- p_2$ of the [full model](#def-nested-lm) [\[20, Sec. 3.2, p. 49\]](#ref-hastie2009esl2e):
>
> $$F \ \sim \ F_{q,\; n- p_2}
> \tag{2.34}$$

> **NOTE:**
>
> *Proof*. Let $\operatorname{RSS}_0$ and $\operatorname{RSS}_1$ be the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of the [reduced and full models](#def-nested-lm), and let $V_1 \stackrel{\text{def}}{=}(\operatorname{RSS}_0 - \operatorname{RSS}_1)/\sigma^2$ and $V_2 \stackrel{\text{def}}{=}\operatorname{RSS}_1/\sigma^2$. By [Lemma 2.2](#lem-rss-rotated), with $r = p_1$ for the [reduced model](#def-nested-lm) and $r = p_2$ for the [full model](#def-nested-lm):
>
> $$\begin{aligned}
> V_1
> &= \frac{\operatorname{RSS}_0 - \operatorname{RSS}_1}{\sigma^2}
> \\ &\quad \text{(definition of } V_1 \text{)}
> \\
> &= \frac{1}{\sigma^2}\mathopen{}\left(\sigma^2\sum_{j=p_1+1}^{n} Z_j^2 - \sigma^2\sum_{j=p_2+1}^{n} Z_j^2\right)\mathclose{}
> \\ &\quad \text{(substitute both sums of squares)}
> \\
> &= \sum_{j=p_1+1}^{n} Z_j^2 - \sum_{j=p_2+1}^{n} Z_j^2
> \\ &\quad \text{(distribute } 1 / \sigma^2\text{ over the difference)}
> \\
> &= \sum_{j=p_1+1}^{p_2} Z_j^2
> \\ &\quad \text{(subtract the terms with } j > p_2 \text{)}
> \end{aligned}
> \tag{2.35}$$
>
> $$\begin{aligned}
> V_2
> &= \frac{\operatorname{RSS}_1}{\sigma^2}
> && \text{(definition of } V_2 \text{)}
> \\
> &= \frac{1}{\sigma^2} \cdot \sigma^2\sum_{j=p_2+1}^{n} Z_j^2
> && \text{(substitute the sum of squares)}
> \\
> &= \sum_{j=p_2+1}^{n} Z_j^2
> && \text{(} 1 / \sigma^2\cdot \sigma^2= 1 \text{)}
> \end{aligned}
> \tag{2.36}$$
>
> By [Lemma 2.1](#lem-rotated-errors), the $Z_j$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variables. So each of these [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) has a [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#thm-chi-square-sum-squares), with as many [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) as it has terms: $p_2 - p_1 = q$ for $V_1$, and $n- p_2$ for $V_2$. No $Z_j$ appears in both sums, so $V_1$ and $V_2$ are [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of separate groups of [independent variables](https://morrison-lab.github.io/pds/independence.html#def-indpt), and such functions are [independent](https://morrison-lab.github.io/pds/independence.html#thm-indpt-groups), also [for continuous variables](https://morrison-lab.github.io/pds/independence.html#rem-indpt-groups).
>
> Then:
>
> $$\begin{aligned}
> F
> &= \frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1)/q}{\operatorname{RSS}_1/(n- p_2)}
> && \text{(definition of } F \text{)}
> \\
> &= \frac{\sigma^2V_1/q}{\sigma^2V_2/(n- p_2)}
> && \text{(definitions of } V_1 \text{ and } V_2 \text{)}
> \\
> &= \frac{V_1/q}{V_2/(n- p_2)}
> && \text{(divide top and bottom by } \sigma^2\text{)}
> \end{aligned}
> \tag{2.37}$$
>
> This [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) is a [ratio of independent chi-square variables, each divided by its degrees of freedom](https://morrison-lab.github.io/sds/inference.html#thm-f-ratio), so it has the [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) with $q$ and $n- p_2$ degrees of freedom.

This exact distribution is non-asymptotic: it holds for any number of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $n> p_2$ when the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$.

The proof uses the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) assumption in [Lemma 2.1](#lem-rotated-errors): for [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) with other [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), the rotated errors are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated), but they need not be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

> **NOTE:**
>
> **Example 2.11 (Partial F-statistics in 10,000 simulated birthweight samples)** We repeat the [simulation](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) in [Example 2.10](#exm-rss-rotated-bw) 10,000 times. The [reduced model](#def-nested-lm) holds in every simulated [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), so each rejection of $H_0$ is a false positive: a rejection of a [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that is true.
>
> Show R code
>
> ``` downlit
> set.seed(204)
> n_sim <- 10000
> err_null <- rnorm(n_bw * n_sim, sd = sigma_sim) |> matrix(nrow = n_bw)
> y_null <- mean_sim + err_null
> resid0_null <- qr(x_full[, 1:3]) |> qr.resid(y_null)
> resid1_null <- qr(x_full) |> qr.resid(y_null)
> rss0_null <- colSums(resid0_null^2)
> rss1_null <- colSums(resid1_null^2)
> df_full <- n_bw - ncol(x_full)
> f_null <- (rss0_null - rss1_null) / (rss1_null / df_full)
> f_crit <- qf(0.95, 1, df_full)
> f_false_pos <- mean(f_null > f_crit)
> f_false_pos
> #> [1] 0.0499
> ```
>
> [Figure 2.10](#fig-partial-F-null-bw) compares the simulated [F-statistics](#def-partial-F-statistic) with the [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) in [Theorem 2.2](#thm-partial-F-null-dist). The bars are 0.5 wide, because narrower bars would be uneven in the tail, where few simulated values fall.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_null_stats <- function(stats, density_fn, crit, x_label) {
> >   last_break <- max(stats) |> ceiling()
> >   bar_breaks <- seq(0, last_break, by = 0.5)
> >   curve_range <- c(0.02, 10)
> >   shown_x <- c(0, 10)
> >   shown_y <- c(0, 0.3)
> >   stats_data <- tibble::tibble(value = stats)
> >   ggplot2::ggplot(stats_data, ggplot2::aes(x = value)) +
> >     ggplot2::geom_histogram(
> >       ggplot2::aes(y = ggplot2::after_stat(density)),
> >       breaks = bar_breaks,
> >       fill = "gray75", color = "white"
> >     ) +
> >     ggplot2::geom_function(
> >       fun = density_fn, xlim = curve_range, n = 500, color = "blue"
> >     ) +
> >     ggplot2::geom_vline(xintercept = crit, linetype = "dashed") +
> >     ggplot2::coord_cartesian(xlim = shown_x, ylim = shown_y) +
> >     ggplot2::labs(x = x_label, y = "Density")
> > }
> > plot_null_stats(
> >   f_null, \(x) df(x, 1, df_full), f_crit, "Partial F-statistic"
> > )
> > ```
> >
> > [![Histogram of 10,000 simulated F-statistics with a density curve and a dashed line at the 5% critical value, 4.35. The bars fall steeply from zero and follow the curve closely, also to the right of the dashed line.](linear-models-fit-and-selection_files/figure-revealjs/partial-F-null-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/partial-F-null-plot-1.png "Figure 2.10: Partial F-statistics from 10,000 simulated birthweight samples in which the reduced model holds, with the density of the F-distribution with 1 and 20 degrees of freedom (curve) and its 5% critical value (dashed line). The vertical axis stops at 0.3, to show the tail.")
> >
> > Figure 2.10: [Partial F-statistics](#def-partial-F-statistic) from 10,000 simulated birthweight [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) in which the [reduced model](#def-nested-lm) holds, with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) with 1 and 20 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-f-dist) (curve) and its 5% critical value (dashed line). The vertical axis stops at 0.3, to show the tail.
>
> At the 5% [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level), the [partial F-test](#sec-partial-F-test) rejects $H_0$ in 5% of the simulated [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).

------------------------------------------------------------------------

#### Connection to deviance

> **NOTE:**
>
> **Theorem 2.3 (The partial F-statistic is the deviance drop per extra coefficient, divided by the full model’s scaled residual sum of squares)** Let $D_0$ and $D_1$ be the [deviances](#def-deviance) of the [reduced and full models](#def-nested-lm), computed from the same [saturated model](#def-saturated-model) and with the same positive value $\hat{\sigma}^2$ of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$. Then the [partial F-statistic](#def-partial-F-statistic) is $D_0 - D_1$ per extra [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), divided by $\operatorname{RSS}_1 / \hat{\sigma}^2$ per [residual degree of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) of the [full model](#def-nested-lm):
>
> $$F = \frac{(D_0 - D_1) / q}{\operatorname{RSS}_1 / \mathopen{}\left[(n- p_2)\,\hat{\sigma}^2\right]\mathclose{}}
> \tag{2.38}$$

> **NOTE:**
>
> *Proof*. Models 0 and 1 here take the place of models 1 and 2 in [Corollary 1.2](#cor-gaussian-deviance-difference), which says that $D_0 - D_1 = (\operatorname{RSS}_0 - \operatorname{RSS}_1)/\hat{\sigma}^2$. Start from [Definition 2.4](#def-partial-F-statistic):
>
> $$\begin{aligned}
> F
> &= \frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1) / q}{\operatorname{RSS}_1 / (n- p_2)}
> && \text{(definition of } F \text{)}
> \\
> &= \frac{\mathopen{}\left[(\operatorname{RSS}_0 - \operatorname{RSS}_1) / \hat{\sigma}^2\right]\mathclose{} / q}{\operatorname{RSS}_1 / \mathopen{}\left[(n- p_2)\,\hat{\sigma}^2\right]\mathclose{}}
> && \text{(divide both parts by } \hat{\sigma}^2 \text{)}
> \\
> &= \frac{(D_0 - D_1) / q}{\operatorname{RSS}_1 / \mathopen{}\left[(n- p_2)\,\hat{\sigma}^2\right]\mathclose{}}
> && \text{(substitute } D_0 - D_1 \text{)}
> \end{aligned}
> \tag{2.39}$$

> **NOTE:**
>
> **Example 2.12 (The F-statistic of the birthweight interaction, from deviances)**
>
> Show R code
>
> ``` downlit
> df_bw <- df.residual(bw_lm2)
> dev_drop_bw <- dev_bw[["No interaction"]] - dev_bw[["Interaction"]]
> f_bw_right <- dev_drop_bw / (rss_bw[["Interaction"]] / var_bw / df_bw)
> f_bw_wrong <- dev_drop_bw / (dev_bw[["Interaction"]] / df_bw)
> f_bw_anova <- anova(bw_lm1, bw_lm2)$F[2]
> f_bw_agrees <- all.equal(f_bw_right, f_bw_anova) |> isTRUE()
> stopifnot(f_bw_agrees)
> ```
>
> For the birthweight models without and with the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), the difference of the [deviances](#def-deviance) is 0.195. The [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) has one extra [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Here $n- p_2 = 24 - 4 = 20$. Substituting into [Equation 2.38](#eq-gaussian-f-from-deviances):
>
> $$\begin{aligned}
> F
> &= \frac{(D_0 - D_1)/1}{\operatorname{RSS}_1/(20\,\hat{\sigma}^2)}
> && \text{(substitute } q \text{ and } n- p_2 \text{)}
> \\
> &\approx 0.195
> && \text{(calculate)}
> \end{aligned}
> \tag{2.40}$$
>
> The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) is exactly 1 here, because $\hat{\sigma}^2$ is the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models)’s own [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error).
>
> `anova(bw_lm1, bw_lm2)` gives the same value. If we put $D_1$ in the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) instead of $\operatorname{RSS}_1/\hat{\sigma}^2$, we get 0.555, which is wrong, because these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have [replicates](#def-replicates).

> **NOTE:**
>
> **Corollary 2.2 (Without replicates, the partial F-statistic depends only on the two deviances)** If no two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in [Theorem 2.3](#thm-partial-F-from-deviance) have the same [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), then $D_1$ takes the place of $\operatorname{RSS}_1/\hat{\sigma}^2$ in the [partial F-statistic](#def-partial-F-statistic):
>
> $$F = \frac{(D_0 - D_1) / q}{D_1 / (n- p_2)}
> \tag{2.41}$$

> **NOTE:**
>
> *Proof*. [Corollary 1.1](#cor-gaussian-deviance-no-replicates) says that $D_1 = \operatorname{RSS}_1/\hat{\sigma}^2$. Start from [Theorem 2.3](#thm-partial-F-from-deviance), which gives $F$ for any [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> $$\begin{aligned}
> F
> &= \frac{(D_0 - D_1) / q}{\operatorname{RSS}_1 / \mathopen{}\left[(n- p_2)\,\hat{\sigma}^2\right]\mathclose{}}
> && \text{(partial F-statistic from deviances)}
> \\
> &= \frac{(D_0 - D_1) / q}{(\operatorname{RSS}_1 / \hat{\sigma}^2) / (n- p_2)}
> && \text{(divide by } \hat{\sigma}^2 \text{ first)}
> \\
> &= \frac{(D_0 - D_1) / q}{D_1 / (n- p_2)}
> && \text{(substitute } D_1 \text{)}
> \end{aligned}
> \tag{2.42}$$

> **NOTE:**
>
> **Example 2.13 (The F-statistic of a line fitted to three points, from deviances)**
>
> The line in [Example 1.9](#exm-gaussian-deviance-no-replicates) has $\operatorname{RSS}_1 = 1.5$. The [null model](#def-null-model) gives each of the three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) the same [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value), the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) 2, so $\operatorname{RSS}_0 = (1 - 2)^2 + (3 - 2)^2 + (2 - 2)^2$, which is 2. With $\hat{\sigma}^2 = 1$, the [deviances](#def-deviance) are $D_0 = 2$ and $D_1 = 1.5$. The line has $p_2 = 2$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), one more than the [null model](#def-null-model). By [Corollary 2.2](#cor-partial-F-from-deviance-no-replicates):
>
> $$\begin{aligned}
> F
> &= \frac{(2 - 1.5) / 1}{1.5 / (3 - 2)}
> && \text{(substitute)}
> \\
> &= \frac{0.5}{1.5}
> && \text{(simplify both parts)}
> \\
> &= \frac{1}{3}
> && \text{(divide)}
> \end{aligned}
> \tag{2.43}$$
>
> Another value of $\hat{\sigma}^2$ would divide $D_0$ and $D_1$ by the same number, so $F$ would not change.

In [Equation 2.21](#eq-partial-F), the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) $\operatorname{RSS}_1/(n- p_2)$ is an [unbiased estimator](https://morrison-lab.github.io/sds/linear-regression-inference.html#thm-residual-variance-unbiased) of $\sigma^2$ under both $H_0$ and $H_A$.

------------------------------------------------------------------------

#### Connection to the likelihood ratio test

The **approximate [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles)** (LRT) for [MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) (see the [table of Gaussian and MLE-based tests](https://morrison-lab.github.io/sds/intro-MLEs.html#tbl-gaussian-vs-mle-tests) and [Section 1.2.3](#sec-compare-lm-glm-deviance)) uses the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) of the two [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_0$ and $\ell_1$:

$$\Lambda= 2\mathopen{}\left(\ell_1 - \ell_0\right)\mathclose{} % <!-- check-macro-expansions: allow: a difference of two log-likelihoods, neither a fixed reference -->
\tag{2.44}$$

If $H_0$ is true and $n$ is large, [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks) gives its approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution):

$$\Lambda\ \dot{\sim} \ \chi^{2}_q
\tag{2.45}$$

For Gaussian linear regression, the [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\sigma^2$ under model $k$ is $\operatorname{RSS}_k / n$, and the [maximized log-likelihood](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-max-gaussian-loglik) is:

$$\ell_k = -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{\frac{2\pi\, \operatorname{RSS}_k}{n}\right\}\mathclose{}} - \frac{n}{2}
\tag{2.46}$$

Substituting it into [Equation 2.44](#eq-LRT-stat) leaves only the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). The sds notes [prove this step](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-nested-lrt):

$$\Lambda= n{\operatorname{log}\mathopen{}\left\{\frac{\operatorname{RSS}_0}{\operatorname{RSS}_1}\right\}\mathclose{}}
\tag{2.47}$$

> **NOTE:**
>
> **Theorem 2.4 (The likelihood ratio statistic of two nested linear models is an increasing function of their partial F-statistic)** Let $\Lambda$ be the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) that compares the [reduced and full models](#def-nested-lm), where each model has its own [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\sigma^2$. Suppose that the [full model](#def-nested-lm) has a positive number $q$ of extra [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), that $n$ is greater than $p_2$, and that the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}_1$ of the [full model](#def-nested-lm) is positive. Then the [partial F-statistic](#def-partial-F-statistic) $F$ determines $\Lambda$, and a larger $F$ gives a larger $\Lambda$:
>
> $$\Lambda= n{\operatorname{log}\mathopen{}\left\{1 + \frac{q}{n- p_2} F\right\}\mathclose{}}
> \tag{2.48}$$

> **NOTE:**
>
> *Proof*. First simplify the value inside the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log):
>
> $$\begin{aligned}
> 1 + \frac{q}{n- p_2} F
> &= 1 + \frac{q}{n- p_2} \cdot\frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1)/q}{\operatorname{RSS}_1/(n- p_2)}
> \\ &\quad \text{(definition of } F \text{)}
> \\
> &= 1 + \frac{\operatorname{RSS}_0 - \operatorname{RSS}_1}{\operatorname{RSS}_1}
> \\ &\quad \text{(divide out } q \text{ and } n- p_2 \text{)}
> \\
> &= \frac{\operatorname{RSS}_1 + \operatorname{RSS}_0 - \operatorname{RSS}_1}{\operatorname{RSS}_1}
> \\ &\quad \text{(add the fractions)}
> \\
> &= \frac{\operatorname{RSS}_0}{\operatorname{RSS}_1}
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{2.49}$$
>
> Substitute this [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) into [Equation 2.47](#eq-gaussian-LRT):
>
> $$\begin{aligned}
> \Lambda
> &= n{\operatorname{log}\mathopen{}\left\{\frac{\operatorname{RSS}_0}{\operatorname{RSS}_1}\right\}\mathclose{}}
> && \text{(formula from the two models)}
> \\
> &= n{\operatorname{log}\mathopen{}\left\{1 + \frac{q}{n- p_2} F\right\}\mathclose{}}
> && \text{(substitute the ratio)}
> \end{aligned}
> \tag{2.50}$$
>
> The [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is increasing, and $q/(n- p_2)$ is positive, so $\Lambda$ increases with $F$.

> **NOTE:**
>
> **Example 2.14 (The likelihood ratio statistic of a line fitted to three points)**
>
> The line in [Example 2.13](#exm-partial-F-from-deviance-no-replicates) has two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), one more than the [null model](#def-null-model). It is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Its [partial F-statistic](#def-partial-F-statistic) is $F = 1/3$. By [Theorem 2.4](#thm-lrt-from-partial-F):
>
> $$\begin{aligned}
> \Lambda
> &= 3 {\operatorname{log}\mathopen{}\left\{1 + \frac{1}{3 - 2} \cdot\frac{1}{3}\right\}\mathclose{}}
> && \text{(substitute)}
> \\
> &= 3 {\operatorname{log}\mathopen{}\left\{\frac{4}{3}\right\}\mathclose{}}
> && \text{(simplify)}
> \\
> &\approx 0.863
> && \text{(calculate)}
> \end{aligned}
> \tag{2.51}$$
>
> The [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}_0 = 2$ and $\operatorname{RSS}_1 = 1.5$ have the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) $4/3$, so [Equation 2.47](#eq-gaussian-LRT) gives the same value.

> **NOTE:**
>
> **Corollary 2.3 (In large samples, the likelihood ratio statistic is close to the partial F-statistic times the number of extra coefficients)** Let the [partial F-statistic](#def-partial-F-statistic) have the value $f \ge 0$, and let $f$, $q$, and $p_2$ stay the same as $n$ grows. Then the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) in [Theorem 2.4](#thm-lrt-from-partial-F) [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) to $q f$:
>
> $$\lim_{n\to \infty} n{\operatorname{log}\mathopen{}\left\{1 + \frac{q f}{n- p_2}\right\}\mathclose{}} = q f
> \tag{2.52}$$

> **NOTE:**
>
> *Proof*. **If** $f = 0$: the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is ${\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}$, which is 0, for every $n$. So the [limit](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) is 0, which is $q f$.
>
> **If** $f > 0$: let $u \stackrel{\text{def}}{=}q f / (n- p_2)$. It is positive, and it [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) to 0 as $n$ grows. Multiply and divide by $u$:
>
> $$\begin{aligned}
> n{\operatorname{log}\mathopen{}\left\{1 + u\right\}\mathclose{}}
> &= nu \cdot\frac{{\operatorname{log}\mathopen{}\left\{1 + u\right\}\mathclose{}}}{u}
> && \text{(multiply and divide by } u \text{)}
> \\
> &= \frac{n}{n- p_2} \cdot q f \cdot\frac{{\operatorname{log}\mathopen{}\left\{1 + u\right\}\mathclose{}}}{u}
> && \text{(substitute } u \text{)}
> \end{aligned}
> \tag{2.53}$$
>
> The first factor converges to 1, because $p_2$ stays the same. Since ${\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0$, the last factor is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) between 1 and $1 + u$. It converges to the [derivative of the logarithm](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-deriv-log) at 1, which is 1. So the product converges to $1 \cdot q f \cdot 1$, which is $q f$.

> **NOTE:**
>
> **Example 2.15 (The likelihood ratio statistic when the partial F-statistic is 4)**
>
> Show R code
>
> ``` downlit
> lrt_of_n <- function(n, f = 4, q = 1, p2 = 4) {
>   n * log(1 + q * f / (n - p2))
> }
> lrt_24 <- lrt_of_n(24)
> lrt_200 <- lrt_of_n(200)
> c(n_24 = lrt_24, n_200 = lrt_200)
> #>    n_24   n_200 
> #> 4.37572 4.04054
> ```
>
> Take $q = 1$ and $p_2 = 4$, as in the birthweight [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model, and suppose that $F = 4$. [Figure 2.11](#fig-lrt-partial-F-limit) shows $\Lambda$ from [Equation 2.48](#eq-lrt-from-partial-F) for each [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > shown_n <- c(12, 200)
> > ggplot2::ggplot() +
> >   ggplot2::geom_function(fun = lrt_of_n, xlim = shown_n, color = "blue") +
> >   ggplot2::geom_hline(yintercept = 4, linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Number of observations",
> >     y = "Likelihood ratio statistic"
> >   )
> > ```
> >
> > [![A curve that falls from about 4.9 at 12 observations to about 4.0 at 200 observations, always above a dashed horizontal line at 4.](linear-models-fit-and-selection_files/figure-revealjs/lrt-partial-F-limit-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/lrt-partial-F-limit-plot-1.png "Figure 2.11: Likelihood ratio statistic \Lambda of two nested linear models whose partial F-statistic is 4 (curve), with one extra coefficient in a full model of four, and its limit q F (dashed line)")
> >
> > Figure 2.11: [Likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) $\Lambda$ of two [nested linear models](#def-nested-lm) whose [partial F-statistic](#def-partial-F-statistic) is 4 (curve), with one extra [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in a [full model](#def-nested-lm) of four, and its [limit](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) $q F$ (dashed line)
>
> With 24 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), as in the birthweight [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), $\Lambda$ is 4.38. With 200, it is 4.04.

So $\Lambda$ and $q F$ have the same approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) $\chi^{2}_q$ when $H_0$ is true and $n$ is large.

> **NOTE:**
>
> **Example 2.16 (False positives of the likelihood ratio test at the birthweight sample size)** We compute the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) in [Equation 2.47](#eq-gaussian-LRT) for the 10,000 simulated [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) in [Example 2.11](#exm-partial-F-null-bw), in which $H_0$ is true.
>
> Show R code
>
> ``` downlit
> lrt_null <- n_bw * log(rss0_null / rss1_null)
> lrt_crit <- qchisq(0.95, 1)
> lrt_false_pos <- mean(lrt_null > lrt_crit)
> lrt_crit_as_f <- df_full * (exp(lrt_crit / n_bw) - 1)
> lrt_false_pos_exact <- pf(lrt_crit_as_f, 1, df_full, lower.tail = FALSE)
> c(simulated = lrt_false_pos, exact = lrt_false_pos_exact)
> #> simulated     exact 
> #> 0.0761000 0.0771815
> ```
>
> [Figure 2.12](#fig-lrt-false-positives-bw) compares them with the [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) that the approximate [test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) uses. The bars are 0.5 wide, because [Figure 2.10](#fig-partial-F-null-bw) uses the same width.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_null_stats(
> >   lrt_null, \(x) dchisq(x, 1), lrt_crit, "Likelihood ratio statistic"
> > )
> > ```
> >
> > [![Histogram of 10,000 simulated likelihood ratio statistics with a density curve and a dashed line at the 5% critical value, 3.84. The bars fall steeply from zero. To the right of the dashed line, most bars reach above the curve.](linear-models-fit-and-selection_files/figure-revealjs/lrt-null-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/lrt-null-plot-1.png "Figure 2.12: Likelihood ratio statistics from the simulated samples in Figure 2.10, with the density of the chi-square distribution with 1 degree of freedom (curve) and its 5% critical value (dashed line). The vertical axis stops at 0.3, to show the tail.")
> >
> > Figure 2.12: [Likelihood ratio statistics](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) from the simulated [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) in [Figure 2.10](#fig-partial-F-null-bw), with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) with 1 [degree of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) (curve) and its 5% critical value (dashed line). The vertical axis stops at 0.3, to show the tail.
>
> The [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) rejects $H_0$ in 7.6% of the simulated [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), instead of the intended 5%.
>
> We can also find this [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) without a [simulation](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study). Let $c$ be the critical value, 3.84. [Theorem 2.4](#thm-lrt-from-partial-F) gives $\Lambda$ in terms of $F$, so:
>
> $$\begin{aligned}
> \Lambda> c
> &\iff n{\operatorname{log}\mathopen{}\left\{1 + \frac{q}{n- p_2} F\right\}\mathclose{}} > c
> && \text{(substitute } \Lambda\text{)}
> \\
> &\iff {\operatorname{log}\mathopen{}\left\{1 + \frac{q}{n- p_2} F\right\}\mathclose{}} > \frac{c}{n}
> && \text{(divide by } n\text{)}
> \\
> &\iff 1 + \frac{q}{n- p_2} F > {\operatorname{exp}\mathopen{}\left\{\frac{c}{n}\right\}\mathclose{}}
> && \text{(exponentiate)}
> \\
> &\iff \frac{q}{n- p_2} F > {\operatorname{exp}\mathopen{}\left\{\frac{c}{n}\right\}\mathclose{}} - 1
> && \text{(subtract 1)}
> \\
> &\iff F > \frac{n- p_2}{q}\mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\frac{c}{n}\right\}\mathclose{}} - 1\right)\mathclose{}
> && \text{(multiply by } (n- p_2)/q \text{)}
> \end{aligned}
> \tag{2.54}$$
>
> By [Theorem 2.2](#thm-partial-F-null-dist), the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the last line is an area under the [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) with 1 and 20 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-f-dist): 7.7%.

> **NOTE:**
>
> For Gaussian linear regression:
>
> - The [F-test](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) is **exact**. If the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) are [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) and $H_0$ is true, then [Theorem 2.2](#thm-partial-F-null-dist) gives the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of its [statistic](#def-partial-F-statistic), which is $F_{q,\, n- p_2}$ in every [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) with $n> p_2$. The [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) account for the [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\sigma^2$.
>
> - The **LRT** is **approximate** — it relies on the asymptotic $\chi^2_q$ distribution, which requires large $n$ and ignores the uncertainty in the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\sigma^2$. In small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), it therefore rejects a true $H_0$ too often ([Example 2.16](#exm-lrt-false-positives-bw)).
>
> Both tests give similar [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) for large $n$. For small to moderate $n$, the F-test is preferred because it is exact.
>
> For non-Gaussian GLMs (Poisson, Binomial), the F-test is not applicable; the LRT (or [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test)) is the standard approach.

------------------------------------------------------------------------

#### In R

In R, the [partial F-test](#sec-partial-F-test) for two nested `lm` models is performed with [`anova()`](https://rdrr.io/r/stats/anova.html), as in [Table 2.3](#tbl-partial-F-bw).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> anova(bw_lm1, bw_lm2) |>
>   knitr::kable(digits = 3)
> ```
>
> | Res.Df |    RSS |  Df | Sum of Sq |     F | Pr(\>F) |
> |-------:|-------:|----:|----------:|------:|--------:|
> |     21 | 658771 |  NA |        NA |    NA |      NA |
> |     20 | 652425 |   1 |   6346.23 | 0.195 |   0.664 |
>
> Table 2.3: [Partial F-test](#sec-partial-F-test) of the parallel-slopes model (row 1) against the model with a sex-by-age [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction), for the birth weights of 24 babies. The first model has no [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests), so its last four cells are `NA`.

`anova(bw_lm1, bw_lm2)` performs the partial F-test comparing the reduced model `bw_lm1` (parallel slopes, no interaction) against the full model `bw_lm2` (with sex-age interaction). The output shows the RSS for each model, the difference, the F-statistic, and the p-value.

------------------------------------------------------------------------

For comparison, [Table 2.4](#tbl-LRT-bw-compare) shows the approximate [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) from the `lmtest` package.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> lmtest::lrtest(bw_lm1, bw_lm2) |>
>   knitr::kable(digits = 3)
> ```
>
> | \#Df |   LogLik |  Df | Chisq | Pr(\>Chisq) |
> |-----:|---------:|----:|------:|------------:|
> |    4 | -156.695 |  NA |    NA |          NA |
> |    5 | -156.579 |   1 | 0.232 |        0.63 |
>
> Table 2.4: Approximate [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) of the parallel-slopes model (row 1) against the model with a sex-by-age [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction), for the birth weights of 24 babies. The first model has no [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests), so its last three cells are `NA`.

Compare the p-values from [`anova()`](https://rdrr.io/r/stats/anova.html) (exact F-test) and [`lmtest::lrtest()`](https://rdrr.io/pkg/lmtest/man/lrtest.html) (approximate LRT). They are similar but not identical: the F-test uses the [F-distribution with](https://morrison-lab.github.io/sds/inference.html#def-f-dist) $1$ and $n- 4$ degrees of freedom, while the LRT uses the asymptotic $\chi^{2}_1$ [distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist). The two p-values get closer together as $n$ grows.

------------------------------------------------------------------------

##### Extracting F-test components by hand

To understand the computation, we can compute the [F-statistic](#def-partial-F-statistic) by hand, as in [Table 2.5](#tbl-F-manual).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> rss0 <- deviance(bw_lm1)   # RSS of reduced model
> rss1 <- deviance(bw_lm2)   # RSS of full model
> n    <- nobs(bw_lm2)
> p1   <- bw_lm1 |> coef() |> length()
> p2   <- bw_lm2 |> coef() |> length()
> q    <- p2 - p1
> s2   <- rss1 / (n - p2)    # residual variance estimate from full model
>
> F_stat <- ((rss0 - rss1) / q) / s2
> p_val  <- pf(F_stat, df1 = q, df2 = n - p2, lower.tail = FALSE)
>
> tibble::tribble(
>   ~Quantity, ~Value,
>   "$\\RSS_0$", rss0,
>   "$\\RSS_1$", rss1,
>   "$q$", q,
>   "$s^2$", s2,
>   "$F$", F_stat,
>   "p-value", p_val
> ) |>
>   knitr::kable(digits = 3)
> ```
>
> | Quantity               |      Value |
> |:-----------------------|-----------:|
> | $\operatorname{RSS}_0$ | 658770.747 |
> | $\operatorname{RSS}_1$ | 652424.522 |
> | $q$                    |      1.000 |
> | $s^2$                  |  32621.226 |
> | $F$                    |      0.195 |
> | p-value                |      0.664 |
>
> Table 2.5: Parts of the [partial F-statistic](#def-partial-F-statistic), computed by hand, for the sex-by-age [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) in the birth weights of 24 babies.

The [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) is $\Lambda= n{\operatorname{log}\mathopen{}\left\{\operatorname{RSS}_0 / \operatorname{RSS}_1\right\}\mathclose{}}$, by [Equation 2.47](#eq-gaussian-LRT). For large $n$, it is close to $q \cdot F$.

[Table 2.6](#tbl-LRT-manual) does the same for the [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> lambda <- n * log(rss0 / rss1)
> lrt_p_val <- pchisq(lambda, df = q, lower.tail = FALSE)
>
> tibble::tribble(
>   ~Quantity, ~Value,
>   "$\\lrstat$", lambda,
>   "$q \\cdot F$", q * F_stat,
>   "p-value of $\\lrstat$ from $\\chi^2_q$", lrt_p_val
> ) |>
>   knitr::kable(digits = 3)
> ```
>
> | Quantity                             | Value |
> |:-------------------------------------|------:|
> | $\Lambda$                            | 0.232 |
> | $q \cdot F$                          | 0.195 |
> | p-value of $\Lambda$ from $\chi^2_q$ | 0.630 |
>
> Table 2.6: [Likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat), computed by hand, beside $q \cdot F$, for the sex-by-age [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) in the birth weights of 24 babies.

The [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) $\Lambda$ and $q \cdot F$ are close in value, in agreement with [Corollary 2.3](#cor-lrt-partial-F-limit).

### 2.7.3 F-tests and t-tests

A [t-test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) checks one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The [partial F-test](#sec-partial-F-test) checks $q$ coefficients at once. When $q = 1$, they agree.

> **NOTE:**
>
> **Lemma 2.3 (Setting one coefficient to a chosen value raises the residual sum of squares)** Suppose that the $n\times p_2$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ of the [full model](#def-nested-lm) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [least-squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) in that model, let $\operatorname{RSS}_1$ be its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), and let $v_j$ be the $j$th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of ${\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$. If we set the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ to a value $c$ and [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the others again, the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) goes up by the squared change in $\beta_j$, divided by $v_j$:
>
> $$\min_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}:\, \beta_j = c} \operatorname{RSS}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> = \operatorname{RSS}_1 + \frac{{\mathopen{}\left(\hat{\beta}_j - c\right)\mathclose{}}^2}{v_j}
> \tag{2.55}$$

> **NOTE:**
>
> *Proof*. Let $\mathbf{A} \stackrel{\text{def}}{=}{\mathbf{X}}^{\top} \mathbf{X}$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) with 1 in position $j$ and 0 elsewhere. Both $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ are $p_2 \times 1$, $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}$ is $n\times 1$, and $\mathbf{A}$ is $p_2 \times p_2$. Because $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), $\mathbf{A}$ [is positive definite](https://morrison-lab.github.io/lads/linear-algebra-cholesky.html#thm-pd-gram).
>
> First, we split the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) into two parts:
>
> $$\begin{aligned}
> \operatorname{RSS}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(definition)}
> \\ &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \text{)}
> \\ &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(distribute } {-\mathbf{X}} \text{)}
> \\ &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\text{)}
> \\ &= {\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\right\rVert\mathclose{}}^2 - 2 \, \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}} + {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(squared length of a difference)}
> \\ &= \operatorname{RSS}_1 - 2 \, \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}} + {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(definition of } \operatorname{RSS}_1 \text{)}
> \\ &= \operatorname{RSS}_1 - 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathopen{}\left({\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}}\right)\mathclose{} + {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(dot product as a matrix product)}
> \\ &= \operatorname{RSS}_1 - 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}_{p_2 \times 1} + {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(normal equations)}
> \\ &= \operatorname{RSS}_1 + {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right\rVert\mathclose{}}^2
> \\ &\quad \text{(drop the zero)}
> \\ &= \operatorname{RSS}_1 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(squared length as a quadratic form)}
> \\ &= \operatorname{RSS}_1 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(definition of } \mathbf{A} \text{)}
> \end{aligned}
> \tag{2.56}$$
>
> The [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) say that ${\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\hat{\varepsilon}}}\vphantom{\hat{\varepsilon}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}_{p_2 \times 1}$.
>
> Next, we find the smallest possible value of ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ when $\beta_j = c$. Then the $j$th entry of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ is $c - \hat{\beta}_j$, and:
>
> $$\begin{aligned}
> {\mathopen{}\left(c - \hat{\beta}_j\right)\mathclose{}}^2 &= {\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}}^2
> \\ &\quad \text{(entry } j \text{ of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \text{)}
> \\ &= {\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} {\mathbf{A}^{-1}} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}}^2
> \\ &\quad \text{(insert } {\mathbf{A}^{-1}} \mathbf{A} \text{)}
> \\ &\le \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} {\mathbf{A}^{-1}} \mathbf{A} {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}
> \\ &\quad \text{(Cauchy-Schwarz)}
> \\ &= \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}
> \\ &\quad \text{(} \mathbf{A} {\mathbf{A}^{-1}} \text{ is the identity matrix)}
> \\ &= v_j \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(definition of } v_j \text{)}
> \end{aligned}
> \tag{2.57}$$
>
> The third line uses the [Cauchy-Schwarz inequality](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#thm-cauchy-schwarz) for the [inner product induced by](https://morrison-lab.github.io/lads/linear-algebra-mahalanobis.html#def-matrix-induced-inner-product) $\mathbf{A}$. We apply it to ${\mathbf{A}^{-1}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$. The number $v_j$ is positive, because ${\mathbf{A}^{-1}}$ [is positive definite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#thm-pd-inverse) and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ is not the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector). Dividing [Equation 2.57](#eq-rss-one-coef-bound) by $v_j$ gives a [lower bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-lower-bound) for ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$:
>
> $${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \ge \frac{{\mathopen{}\left(c - \hat{\beta}_j\right)\mathclose{}}^2}{v_j}
> \tag{2.58}$$
>
> Finally, we show that one choice of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ makes the two sides of [Equation 2.58](#eq-rss-one-coef-lower) equal. The two sides of the [Cauchy-Schwarz inequality](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#thm-cauchy-schwarz) are equal when $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ is a multiple of ${\mathbf{A}^{-1}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$. The $j$th entry of ${\mathbf{A}^{-1}}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j$ is $v_j$, so the multiple with $j$th entry $c - \hat{\beta}_j$ is:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} = \frac{c - \hat{\beta}_j}{v_j} \, {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \tag{2.59}$$
>
> We substitute this choice of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ into ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j} \, {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}}^{\top} \mathbf{A} \mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j} \, {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}
> \\ &\quad \text{(substitute for } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \text{)}
> \\ &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j}\right)\mathclose{}}^2 \, {\mathopen{}\left({\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}}^{\top} \mathbf{A} {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(move the two equal numbers to the front)}
> \\ &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j}\right)\mathclose{}}^2 \, {\mathopen{}\left({\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(} \mathbf{A} {\mathbf{A}^{-1}} \text{ is the identity matrix)}
> \\ &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j}\right)\mathclose{}}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} {\mathopen{}\left({\mathbf{A}^{-1}}\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(transpose of a product)}
> \\ &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j}\right)\mathclose{}}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j}^{\top} {\mathbf{A}^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}_j
> \\ &\quad \text{(} {\mathbf{A}^{-1}} \text{ is symmetric)}
> \\ &= {\mathopen{}\left(\frac{c - \hat{\beta}_j}{v_j}\right)\mathclose{}}^2 \, v_j
> \\ &\quad \text{(definition of } v_j \text{)}
> \\ &= \frac{{\mathopen{}\left(c - \hat{\beta}_j\right)\mathclose{}}^2}{v_j^2} \, v_j
> \\ &\quad \text{(square of a fraction)}
> \\ &= \frac{{\mathopen{}\left(c - \hat{\beta}_j\right)\mathclose{}}^2}{v_j}
> \\ &\quad \text{(divide top and bottom by } v_j \text{)}
> \end{aligned}
> \tag{2.60}$$
>
> The smallest value of ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ is therefore the right side of [Equation 2.58](#eq-rss-one-coef-lower). Because ${\mathopen{}\left(c - \hat{\beta}_j\right)\mathclose{}}^2 = {\mathopen{}\left(\hat{\beta}_j - c\right)\mathclose{}}^2$, substituting it into [Equation 2.56](#eq-rss-split) gives [Equation 2.55](#eq-rss-one-coef).

> **NOTE:**
>
> **Example 2.17 (Setting the interaction coefficient to 0 in the birthweight model)** The [full model](#def-nested-lm) in [Example 2.7](#exm-nested-lm-bw) has a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), $\beta_{AM}$.
>
> Show R code
>
> ``` downlit
> j <- length(coef(bw_lm2)) # the interaction is the last coefficient
> b_j <- coef(bw_lm2)[[j]]
> v_j <- summary(bw_lm2)$cov.unscaled[j, j]
> rss_full <- deviance(bw_lm2)
> rss_reduced <- deviance(bw_lm1)
> ```
>
> Its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is -18.42, and $v_j$ is 0.05345. If we set the coefficient to 0, [Lemma 2.3](#lem-rss-one-coef) says that the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) goes up by 6,346. The two [fitted models](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) agree: the [reduced model](#def-nested-lm) has a residual sum of squares of 658,771, and the full model has 652,425. [Figure 2.13](#fig-rss-one-coef) shows the residual sum of squares for other values of the coefficient.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rss_curve <- data.frame(chosen_value = seq(-60, 20, by = 0.5))
> > rss_curve$rss <- rss_full + (b_j - rss_curve$chosen_value)^2 / v_j
> > rss_models <- data.frame(
> >   chosen_value = c(b_j, 0),
> >   rss = c(rss_full, rss_reduced),
> >   model = c("Full model", "Reduced model")
> > )
> > ggplot(rss_curve) +
> >   aes(x = chosen_value, y = rss / 1000) +
> >   geom_line(linewidth = 1) +
> >   geom_point(aes(color = model, shape = model), data = rss_models, size = 3) +
> >   labs(
> >     x = "Chosen value of the interaction coefficient (g/week)",
> >     y = "RSS (thousands)", color = "", shape = ""
> >   )
> > ```
> >
> > [![Residual sum of squares in thousands against the chosen value of the interaction coefficient, from -60 to 20 grams per week. The curve is a parabola with its lowest point at the estimate, about -18. A second point marks the value 0, where the curve is slightly higher.](linear-models-fit-and-selection_files/figure-revealjs/rss-one-coef-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/rss-one-coef-plot-1.png "Figure 2.13: Residual sum of squares after setting the interaction coefficient to a chosen value and estimating the others again. The line comes from Equation 2.55, and the two dots come from the fitted models.")
> >
> > Figure 2.13: [Residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) after setting the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) to a chosen value and [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the others again. The line comes from [Equation 2.55](#eq-rss-one-coef), and the two dots come from the [fitted models](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).

> **NOTE:**
>
> **Theorem 2.5 (With one extra coefficient, the partial F-statistic is the squared t-statistic)** Suppose that the [full model](#def-nested-lm) has one more [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) than the [reduced model](#def-nested-lm), and call that coefficient $\beta_j$. Let $T$ be the [t-statistic](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) for $H_0: \beta_j = 0$ in the full model. Then the [partial F-statistic](#def-partial-F-statistic) is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of $T$, and the F-test and the two-sided [t-test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) have the same [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) ([sds remark](https://morrison-lab.github.io/sds/linear-regression-inference.html#rem-partial-f-test-special-cases)):
>
> $$F = T^2
> \tag{2.61}$$

> **NOTE:**
>
> *Proof*. Here $q = 1$. Let $s^2 \stackrel{\text{def}}{=}\operatorname{RSS}_1 / (n- p_2)$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{\beta}_j$ is $s \sqrt{v_j}$, where $v_j$ is the $j$th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of ${\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$. Then:
>
> $$\begin{aligned}
> F
> &= \frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1) / q}{\operatorname{RSS}_1 / (n- p_2)}
> && \text{(definition of } F\text{)}
> \\
> &= \frac{(\operatorname{RSS}_0 - \operatorname{RSS}_1) / q}{s^2}
> && \text{(definition of } s^2\text{)}
> \\
> &= \frac{\operatorname{RSS}_0 - \operatorname{RSS}_1}{s^2}
> && (q = 1)
> \\
> &= \frac{\hat{\beta}_j^2 / v_j}{s^2}
> && \text{(lemma, with } c = 0\text{)}
> \\
> &= \frac{\hat{\beta}_j^2}{s^2 v_j}
> && \text{(combine fractions)}
> \\
> &= {\mathopen{}\left(\frac{\hat{\beta}_j}{s \sqrt{v_j}}\right)\mathclose{}}^{2}
> && \text{(factor out the square)}
> \\
> &= T^2
> && \text{(definition of } T\text{)}
> \end{aligned}
> \tag{2.62}$$
>
> The fourth equality uses [Lemma 2.3](#lem-rss-one-coef).
>
> For the [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value), let $T_\nu$ have the [t-distribution](https://morrison-lab.github.io/sds/inference.html#def-t-dist) with $\nu = n- p_2$ df. Its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) has the [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) with $1$ and $\nu$ df ([sds example](https://morrison-lab.github.io/sds/inference.html#exm-f-dist)). Let $t$ be the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of $T$, and let $f \stackrel{\text{def}}{=}t^2$. Then:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T_\nu^2 \ge f\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T_\nu^2 \ge t^2\right)\mathclose{}}
> && \text{(definition of } f \text{)}
> \\
> &= {\Pr\mathopen{}\left(\mathopen{}\left|T_\nu\right|\mathclose{} \ge \mathopen{}\left|t\right|\mathclose{}\right)\mathclose{}}
> && \text{(take square roots of both sides)}
> \end{aligned}
> \tag{2.63}$$
>
> The left side is the p-value of the F-test, and the right side is the p-value of the two-sided [t-test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test).

> **NOTE:**
>
> **Example 2.18 (The two tests of the birthweight interaction)**
>
> Show R code
>
> ``` downlit
> t_test <- summary(bw_lm2)$coefficients[j, ]
> f_test <- anova(bw_lm1, bw_lm2)[2, ]
> nu <- df.residual(bw_lm2)
> ```
>
> For the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) in [Example 2.17](#exm-rss-one-coef), the [t-statistic](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) is -0.441 with 20 df. Its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) is 0.195, and the [partial F-statistic](#def-partial-F-statistic) is 0.195. The [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) are 0.6639 from the [t-test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) and 0.6639 from the F-test.
>
> [Figure 2.14](#fig-partial-f-t) shows the two p-values as areas.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > t_obs <- abs(t_test[["t value"]])
> > panel_names <- c("t-test: two tails", "F-test: one tail")
> > densities <- rbind(
> >   data.frame(x = seq(-4, 4, by = 0.01), panel = panel_names[1]),
> >   data.frame(x = seq(0.05, 8, by = 0.01), panel = panel_names[2])
> > )
> > is_t <- densities$panel == panel_names[1]
> > densities$panel <- factor(densities$panel, levels = panel_names)
> > densities$density <- ifelse(
> >   is_t,
> >   dt(densities$x, df = nu),
> >   df(pmax(densities$x, 0.05), df1 = 1, df2 = nu)
> > )
> > tails <- subset(densities, ifelse(is_t, abs(x) >= t_obs, x >= t_obs^2))
> > tails$side <- tails$x > 0
> > ggplot(densities) +
> >   aes(x = x, y = density) +
> >   geom_area(aes(group = side), data = tails, fill = "steelblue", alpha = 0.5) +
> >   geom_line() +
> >   facet_wrap(~panel, scales = "free") +
> >   labs(x = "Value of the test statistic", y = "Density")
> > ```
> >
> > [![Two density curves with shaded areas. In the left panel, the t density is a symmetric bell curve, and both tails beyond plus and minus 0.44 are shaded. In the right panel, the F density falls steeply from its highest values near 0, and the right tail beyond 0.19 is shaded.](linear-models-fit-and-selection_files/figure-revealjs/partial-f-t-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/partial-f-t-plot-1.png "Figure 2.14: Null distributions of the t-statistic and the F-statistic. In each panel, the shaded area is the p-value.")
> >
> > Figure 2.14: Null [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [t-statistic](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) and the F-statistic. In each panel, the shaded area is the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value).

> **NOTE:**
>
> **Example 2.19 (An F-test that no single t-test can replace)** R includes a [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) called `PlantGrowth`, which gives the dry mass of 30 plants ([Figure 2.15](#fig-f-not-t)). Ten plants had no treatment, ten had treatment 1, and ten had treatment 2.
>
> Show R code
>
> ``` downlit
> plant_lm <- lm(weight ~ group, data = PlantGrowth)
> plant_t <- summary(plant_lm)$coefficients
> plant_f <- anova(plant_lm)
> ```
>
> The model has two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for the groups, and each one compares a treatment with no treatment. The [t-tests](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) give [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.194 for treatment 1 and 0.088 for treatment 2. The F-test of both coefficients ($q = 2$) gives a p-value of 0.016.
>
> The two treatments differ from each other the most, and neither t-test compares them. The F-test does, because it asks whether all three group [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) are equal.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plants <- transform(
> >   PlantGrowth,
> >   group = factor(
> >     group,
> >     levels = c("trt1", "ctrl", "trt2"),
> >     labels = c("Treatment 1", "No treatment", "Treatment 2")
> >   )
> > )
> > ggplot(plants) +
> >   aes(x = group, y = weight) +
> >   geom_point(alpha = 0.5) +
> >   stat_summary(
> >     fun = mean, geom = "point",
> >     shape = "diamond", size = 5, color = "steelblue"
> >   ) +
> >   labs(x = "", y = "Dry mass")
> > ```
> >
> > [![Dot plot of dry plant mass in three groups, with group means marked. The mean of treatment 1 is about 4.7, below the mean without treatment, about 5.0, and the mean of treatment 2 is about 5.5, above it. The groups overlap.](linear-models-fit-and-selection_files/figure-revealjs/f-not-t-plot-1.png)](linear-models-fit-and-selection_files/figure-revealjs/f-not-t-plot-1.png "Figure 2.15: Dry mass in the PlantGrowth data. Diamonds mark the group means.")
> >
> > Figure 2.15: Dry mass in the `PlantGrowth` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Diamonds mark the group [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).

> **NOTE:**
>
> *Remark 2.1* (The same pattern in large samples).
>
> The z-test and the [chi-square test](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) have the same relationship ([Table 2.7](#tbl-t-f-z-chisq)). We use them when the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is known, or in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).
>
> > **NOTE:**
> >
> > | [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) | One [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) | $q$ coefficients | Link when $q = 1$ |
> > |:---|:---|:---|:---|
> > | [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate), [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) errors | [t-test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test), $\nu$ df | F-test, $q$ and $\nu$ df | $F = T^2$ |
> > | Known, or large [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) | z-test | [chi-square test](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist), $q$ df | $\chi^2 = Z^2$ |
> >
> > Table 2.7: Methods for one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) or several.
>
> As $\nu$ grows, the [t-distribution](https://morrison-lab.github.io/sds/inference.html#def-t-dist) approaches the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal), and the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $q$ times the F-statistic approaches the [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) with $q$ df. With $q = 1$, the 5% critical value of the F-test is 4.96 for $\nu = 10$, 3.94 for $\nu = 100$, and 3.84 for $\nu = 10{,}000$. The [chi-square](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) critical value is 3.84, which is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the z critical value, 1.96.

# Exercises

> **NOTE:**
>
> **Exercise 2.1 (Coefficient of determination)** (adapted from Kleinbaum et al. [\[2\]](#ref-kleinbaum2014applied), Chapter 6)
>
> In the [simple linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) of $Y$ on $x$, define:
>
> $$\operatorname{TSS}= \sum_{i=1}^{n} (y_i - {\bar{y}})^2, \qquad
> \operatorname{RSS}= \sum_{i=1}^{n} (y_i - \hat{y}_i)^2, \qquad
> R^2 = 1 - \frac{\operatorname{RSS}}{\operatorname{TSS}}.
> \tag{2.64}$$
>
> Explain in words what $\operatorname{TSS}$, $\operatorname{RSS}$, and $R^2$ measure.

> **NOTE:**
>
> *Solution*.
>
> - The [total sum of squares](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-tss) $\operatorname{TSS}$ is the total variability in $Y$ around its sample mean ${\bar{y}}$, ignoring the predictor $x$.
> - The [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$ is the residual variability in $Y$ remaining after accounting for the linear regression on $x$. Smaller values indicate a better-fitting model.
> - $R^2$: the proportion of the total variability in $Y$ explained by the linear regression on $x$. $R^2 = 0$ means $x$ explains none of the variation. $R^2 = 1$ means $x$ perfectly predicts $Y$.

> **NOTE:**
>
> **Exercise 2.2 (Computing the residual sum of squares)** Consider the quantities of [Exercise 2.1](#exr-prac-r2) with
>
> $$\begin{aligned}
> n&= 20 \\
> \operatorname{TSS}&= 400 \\
> R^2 &= 0.75.
> \end{aligned}
> \tag{2.65}$$
>
> Compute the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$.

> **NOTE:**
>
> *Solution*. $$\operatorname{RSS}= \operatorname{TSS}\times (1 - R^2) = 400 \times (1 - 0.75) = 400 \times 0.25 = 100
> \tag{2.66}$$

> **NOTE:**
>
> **Exercise 2.3 (Interpreting a large coefficient of determination)** Consider the [coefficient of determination](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-r-squared) $R^2$ of [Exercise 2.1](#exr-prac-r2).
>
> Explain briefly whether a large $R^2$ is sufficient to conclude the model is correct.

> **NOTE:**
>
> *Solution*. No: a large $R^2$ is not sufficient to conclude the model is correct. A high $R^2$ indicates good fit in terms of [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) explained, but does not guarantee the model is correctly specified. For example:
>
> - The true relationship may be nonlinear, and a high $R^2$ can still be achieved with a linear model over a limited range.
> - Important [confounders](../chapters/causal-inference.llms.md#def-confounder) or [interaction terms](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) may be omitted.
> - The [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) may violate the model assumptions (non-normality, [heteroscedasticity](https://morrison-lab.github.io/pds/variance-covariance.html#def-heterosked), dependence), which would invalidate inference even with high $R^2$.

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

D. G. Kleinbaum, L. L. Kupper, A. Nizam, K. Muller, and E. Rosenberg, *Applied regression analysis and other multivariable methods*, 5th ed. Cengage Learning, 2014. Available: <https://www.cengage.com/c/applied-regression-analysis-and-other-multivariable-methods-5e-kleinbaum/9781285051086/>

\[3\]

H. Akaike, “A new look at the statistical model identification,” *IEEE Transactions on Automatic Control*, vol. 19, no. 6, pp. 716–723, 1974, Available: <https://doi.org/10.1109/TAC.1974.1100705>

\[4\]

G. Schwarz, “Estimating the dimension of a model,” *The Annals of Statistics*, vol. 6, no. 2, pp. 461–464, 1978, Available: <https://doi.org/10.1214/aos/1176344136>

\[5\]

S. Portet, “A primer on model selection using the Akaike information criterion,” *Infectious Disease Modelling*, vol. 5, pp. 111–128, 2020, doi: [10.1016/j.idm.2019.12.010](https://doi.org/10.1016/j.idm.2019.12.010).

\[6\]

Wiktionary contributors, “Replicates — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/replicates>

\[7\]

R. A. Polin, W. W. Fox, and S. H. Abman, *Fetal and neonatal physiology*, 4th ed. Elsevier health sciences, 2011.

\[8\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[9\]

Wiktionary contributors, “Null — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/null>

\[10\]

Wiktionary contributors, “Deviance — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/deviance>

\[11\]

D. G. Kleinbaum and M. Klein, *Logistic regression: A self-learning text*, 3rd ed. Springer, 2010. Available: <https://link.springer.com/book/10.1007/978-1-4419-1742-3>

\[12\]

Wikipedia contributors, “Saturated model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Saturated_model>

\[13\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[14\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[15\]

F. E. Harrell, *Regression modeling strategies: With applications to linear models, logistic regression, and survival analysis*, 2nd ed. Springer, 2015. doi: [10.1007/978-3-319-19425-7](https://doi.org/10.1007/978-3-319-19425-7).

\[16\]

G. Heinze, C. Wallisch, and D. Dunkler, “Variable selection – A review and recommendations for the practicing statistician,” *Biometrical Journal*, vol. 60, no. 3, pp. 431–449, 2018, doi: [10.1002/bimj.201700067](https://doi.org/10.1002/bimj.201700067).

\[17\]

Wiktionary contributors, “Reduced — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/reduced>

\[18\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[19\]

Wiktionary contributors, “Full — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/full>

\[20\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

Back to top
