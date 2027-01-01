# Automated Predictor Selection

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Stepwise, criterion-based, and penalized methods

Published

Last modified: 2027-01-01: 16:36:35 (UTC)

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

# Acknowledgments

This content is adapted from:

- [\[1, Ch. 10\]](#ref-vittinghoff2e)
- [\[2\]](#ref-heinze2018variable)

# 1 Introduction

The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can choose the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) in three ways:

- by [test statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic)
- by criteria such as [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic)
- by penalized regression

Whether any of the three is a good idea depends on [the purpose of the model](../chapters/predictor-selection.llms.md#sec-pred-sel-goals-chapter).

# 2 Testing-based selection

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Variable Selection and Model Choice*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-08.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-4%20Variable%20Selection%20and%20Model%20Choice.pdf)) covers comparing logistic models with [`drop1()`](https://rdrr.io/r/stats/add1.html), [`add1()`](https://rdrr.io/r/stats/add1.html), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), stepwise selection with [`step()`](https://rdrr.io/r/stats/step.html), and how heavy variable selection produces spurious findings and [overfitting](../chapters/predictor-selection.llms.md#def-overfitting) [\[3\]](#ref-rocke2021epi204).

Testing-based selection methods use statistical tests (such as [F-tests](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) or [likelihood ratio tests](../chapters/multiple-logistic-regression.llms.md#def-lrt)) to decide which predictors to include in a model.

## 2.1 Stepwise regression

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
> Consider using [subject-matter knowledge](../chapters/causal-inference.llms.md#sec-pred-sel-dag), [cross-validation](../chapters/predictor-selection.llms.md#sec-pred-sel-cv), or penalized methods (such as the [LASSO](#sec-pred-sel-lasso)) instead. See Harrell [\[4\]](#ref-rms2e) and Heinze et al. [\[2\]](#ref-heinze2018variable) for more discussion.

The basic idea of stepwise selection:

- **Forward selection**: Start with no predictors; add the predictor that most improves model fit at each step.
- **Backward elimination**: Start with all predictors; remove the predictor that least worsens model fit at each step.
- **Bidirectional stepwise**: Combine forward and backward steps.

## 2.2 Example: backward selection for LDL

> **NOTE:**
>
> **Example 2.1 (Backward selection of predictors of LDL cholesterol)**
>
> The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is LDL cholesterol at the first HERS visit, and there are seven [candidate predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). [Backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) starts from the model with all seven:
>
> Show R code
>
> ``` downlit
> # Full model with all candidate predictors
> full_model_ldl <- lm(
>   LDL ~ HT + age + BMI + diabetes + smoking + statins + SBP,
>   data = hers_ldl
> )
>
> # Backward elimination using AIC
> step_model_ldl <- step(
>   full_model_ldl,
>   direction = "backward",
>   trace = 0
> )
>
> summary(step_model_ldl)
> #> 
> #> Call:
> #> lm(formula = LDL ~ age + BMI + diabetes + statins + SBP, data = hers_ldl)
> #> 
> #> Residuals:
> #>     Min      1Q  Median      3Q     Max 
> #> -103.69  -24.08   -3.45   19.33  241.89 
> #> 
> #> Coefficients:
> #>             Estimate Std. Error t value Pr(>|t|)    
> #> (Intercept) 142.6424     9.2977   15.34   <2e-16 ***
> #> age          -0.2881     0.1087   -2.65   0.0081 ** 
> #> BMI           0.4349     0.1337    3.25   0.0012 ** 
> #> diabetesYes  -5.3946     1.6742   -3.22   0.0013 ** 
> #> statinsYes  -16.6397     1.4603  -11.40   <2e-16 ***
> #> SBP           0.1232     0.0379    3.25   0.0012 ** 
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #> Residual standard error: 36.8 on 2741 degrees of freedom
> #>   (5 observations deleted due to missingness)
> #> Multiple R-squared:  0.0565, Adjusted R-squared:  0.0548 
> #> F-statistic: 32.8 on 5 and 2741 DF,  p-value: <2e-16
> ```
>
> The selected model drops hormone therapy and smoking. This LDL value is the baseline measurement of the HERS trial [\[1, p. 106\]](#ref-vittinghoff2e), so hormone therapy cannot have changed it.

> **NOTE:**
>
> **Example 2.2 (Backward selection gives different models in different bootstrap samples)**
>
> [Predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) selection can change when a few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are added or removed. Repeating the selection in [bootstrap samples](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample) shows how much the selected model changes [\[1, p. 426\]](#ref-vittinghoff2e).
>
> Here the selection of [Example 2.1](#exm-stepwise-ldl) is repeated in many bootstrap samples:
>
> Show R code
>
> ``` downlit
> hers_ldl_candidates <- hers_ldl |>
>   dplyr::select(LDL, HT, age, BMI, diabetes, smoking, statins, SBP) |>
>   tidyr::drop_na()
>
> select_in_bootstrap_sample <- function(sample_number) {
>   bootstrap_sample <- hers_ldl_candidates |>
>     dplyr::slice_sample(prop = 1, replace = TRUE)
>   lm(LDL ~ ., data = bootstrap_sample) |>
>     step(direction = "backward", trace = 0) |>
>     terms() |>
>     attr("term.labels")
> }
>
> # the samples are random, so fix them
> set.seed(204)
> n_bootstrap <- 200
> bootstrap_selections <- seq_len(n_bootstrap) |>
>   purrr::map(select_in_bootstrap_sample)
> bootstrap_models <- bootstrap_selections |>
>   purrr::map_chr(paste, collapse = " + ")
> dplyr::n_distinct(bootstrap_models)
> #> [1] 20
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > selection_frequency <- bootstrap_selections |>
> >   purrr::list_c() |>
> >   tibble::as_tibble_col("predictor") |>
> >   dplyr::count(predictor, sort = TRUE) |>
> >   dplyr::mutate(percent = 100 * n / n_bootstrap)
> >
> > step_model_label <- step_model_ldl |>
> >   terms() |>
> >   attr("term.labels") |>
> >   paste(collapse = " + ")
> > is_same_model <- bootstrap_models == step_model_label
> > percent_same_model <- 100 * mean(is_same_model)
> > model_counts <- table(bootstrap_models)
> > stopifnot(sum(is_same_model) == max(model_counts))
> > percent_smoking <- selection_frequency |>
> >   dplyr::filter(predictor == "smoking") |>
> >   dplyr::pull(percent)
> > percent_statins <- selection_frequency |>
> >   dplyr::filter(predictor == "statins") |>
> >   dplyr::pull(percent)
> > stopifnot(percent_statins == 100)
> >
> > frequency_headings <- c("Predictor", "Samples", "Percent")
> > selection_frequency |>
> >   knitr::kable(digits = 1, col.names = frequency_headings)
> > ```
> >
> > | Predictor | Samples | Percent |
> > |:----------|--------:|--------:|
> > | statins   |     200 |   100.0 |
> > | BMI       |     196 |    98.0 |
> > | SBP       |     192 |    96.0 |
> > | diabetes  |     189 |    94.5 |
> > | age       |     165 |    82.5 |
> > | smoking   |      76 |    38.0 |
> > | HT        |      17 |     8.5 |
> >
> > Table 2.1: Number of [bootstrap samples](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample), out of 200, in which [backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) keeps each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) of LDL cholesterol.
>
> The 200 bootstrap samples lead to 20 different models. The model that [Example 2.1](#exm-stepwise-ldl) selects is the most common one, but it appears in only 45% of the bootstrap samples. [Table 2.1](#tbl-backward-selection-frequency) shows which choices are stable. Statins are selected in every bootstrap sample. Smoking, which [Example 2.1](#exm-stepwise-ldl) drops, is selected in 38% of the bootstrap samples.

# 3 Criterion-based selection

## 3.1 AIC and BIC

When comparing non-nested models, we can use information criteria:

- **AIC** ([Akaike Information Criterion](https://morrison-lab.github.io/sds/model-validation.html#def-aic)):

  $$\operatorname{AIC}\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*}% <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
  \tag{3.1}$$

- **BIC** ([Bayesian Information Criterion](https://morrison-lab.github.io/sds/model-validation.html#def-bic)):

  $$\operatorname{BIC}\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
  \tag{3.2}$$

Here ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}}$ is the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), $p^{*}$ is the number of [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and $n$ is the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).

Lower values of AIC or BIC indicate a better model. With at least 8 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$ is greater than 2, so BIC adds more per [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) than AIC does [\[5, p. 234\]](#ref-james2021islr2e). The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2$ grows with $n$.

> **NOTE:**
>
> **Example 3.1 (Comparing two models by AIC and BIC)**
>
> Suppose that two candidate models are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same $n= 100$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> - Model A has 3 [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) and [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\hat{\ell}_A = -120.0$.
> - Model B has 5 parameters and maximized log-likelihood $\hat{\ell}_B = -118.5$.
>
> The [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) of model A is
>
> $$\begin{aligned}
> \operatorname{AIC}_A
> &= -2 \mathopen{}\left(-120.0\right)\mathclose{} + 2 \cdot 3
> && \text{(AIC, with 3 parameters)}
> \\
> &= 240 + 6
> && \text{(multiply)}
> \\
> &= 246
> && \text{(add)}
> \end{aligned}
> \tag{3.3}$$
>
> and the AIC of model B is
>
> $$\begin{aligned}
> \operatorname{AIC}_B
> &= -2 \mathopen{}\left(-118.5\right)\mathclose{} + 2 \cdot 5
> && \text{(AIC, with 5 parameters)}
> \\
> &= 237 + 10
> && \text{(multiply)}
> \\
> &= 247
> && \text{(add)}
> \end{aligned}
> \tag{3.4}$$
>
> The [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) replaces the factor 2 in the penalty with ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$. Here, ${\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} \approx 4.605$. The BIC of model A is
>
> $$\begin{aligned}
> \operatorname{BIC}_A
> &= 240 + 3 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}
> && \text{(BIC, with 3 parameters)}
> \\
> &\approx 240 + 13.82
> && \text{(multiply)}
> \\
> &= 253.82
> && \text{(add)}
> \end{aligned}
> \tag{3.5}$$
>
> and the BIC of model B is
>
> $$\begin{aligned}
> \operatorname{BIC}_B
> &= 237 + 5 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}
> && \text{(BIC, with 5 parameters)}
> \\
> &\approx 237 + 23.03
> && \text{(multiply)}
> \\
> &= 260.03
> && \text{(add)}
> \end{aligned}
> \tag{3.6}$$
>
> Each criterion prefers the model with the smaller value, so both criteria prefer model A. Model B fits better ($\hat{\ell}_B > \hat{\ell}_A$), but the penalty for its two extra parameters is larger than the gain from that better fit. The AIC [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is only 1, which is negligible. The BIC [difference of](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) about 6.2 favors model A more clearly, because BIC charges ${\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}$ for each parameter instead of 2.

> **NOTE:**
>
> **Theorem 3.1 (AIC compares nested models as a likelihood ratio test does)** Suppose that model $M_0$ is [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) in model $M_1$, which has $k$ more [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and that both are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) to the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let $\Lambda$ be their [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic). Then $M_1$ has the smaller [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) exactly when $\Lambda$ is greater than twice $k$:
>
> $$\mathopen{}\left(\operatorname{AIC}_1 < \operatorname{AIC}_0\right)\mathclose{} \iff \mathopen{}\left(\Lambda> 2k\right)\mathclose{} \tag{3.7}$$

> **NOTE:**
>
> *Proof*. Let $p$ be the number of [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) in $M_0$, so that $M_1$ has $p + k$, and let $\hat{\ell}_0$ and $\hat{\ell}_1$ be the two maximized [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).
>
> $$\begin{aligned}
> &\operatorname{AIC}_0 - \operatorname{AIC}_1
> \\ &\stackrel{\text{def}}{=}\mathopen{}\left(-2 \hat{\ell}_0 + 2p\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + 2(p + k)\right)\mathclose{}
> \\ &\quad \text{(definition of AIC)}
> \\ &= \mathopen{}\left(-2 \hat{\ell}_0 + 2p\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + 2p + 2k\right)\mathclose{}
> \\ &\quad \text{(multiply out the penalty of } M_1 \text{)}
> \\ &= -2 \hat{\ell}_0 + 2p + 2 \hat{\ell}_1 - 2p - 2k
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= 2 \hat{\ell}_1 - 2 \hat{\ell}_0 - 2k
> \\ &\quad \text{(} 2p - 2p = 0 \text{)}
> \\ &= 2 {\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{}} - 2k
> \\ &\quad \text{(factor out 2)}
> \\ &\stackrel{\text{def}}{=}\Lambda- 2k
> \\ &\quad \text{(definition of the likelihood ratio test statistic)}
> \end{aligned}
> \tag{3.8}$$
>
> $M_1$ has the smaller [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) exactly when this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is positive. The difference is positive exactly when $\Lambda$ is greater than $2k$.

> **NOTE:**
>
> **Example 3.2 (The significance level implied by AIC)**
>
> Suppose that model A in [Example 3.1](#exm-aic-bic-compare) is [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) in model B, which adds $k = 2$ [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). Their [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) is
>
> $$\begin{aligned}
> \Lambda
> &\stackrel{\text{def}}{=}2 {\mathopen{}\left(\hat{\ell}_B - \hat{\ell}_A\right)\mathclose{}}
> && \text{(definition of } \Lambda\text{)}
> \\
> &= 2 \mathopen{}\left(-118.5 - (-120.0)\right)\mathclose{}
> && \text{(substitute)}
> \\
> &= 2 \cdot 1.5
> && \text{(subtract)}
> \\
> &= 3
> && \text{(multiply)}
> \end{aligned}
> \tag{3.9}$$
>
> According to [Theorem 3.1](#thm-aic-lrt), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) prefers model B only if $\Lambda$ is greater than $2k = 4$. It is 3, so AIC prefers model A, as in [Example 3.1](#exm-aic-bic-compare).
>
> Suppose that the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) holds, so that the two extra parameters are 0. Then [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks) says that $\Lambda$ approximately follows a $\chi^2$ distribution with 2 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist). That distribution is the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 2. Choosing model B whenever AIC prefers it therefore acts like a [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) at this [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level):
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(\Lambda> 4\right)\mathclose{}}
> &\approx {\operatorname{exp}\mathopen{}\left\{-4/2\right\}\mathclose{}}
> && \text{(exponential survival function)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}
> && \text{(divide)}
> \\
> &\approx 0.135
> && \text{(evaluate)}
> \end{aligned}
> \tag{3.10}$$
>
> This level is higher than the usual 0.05, which is one reason that AIC often selects [larger models](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models).

> **NOTE:**
>
> **Corollary 3.1 (Adding a parameter raises AIC by at most 2)** The [bound](https://morrison-lab.github.io/mds/algebra-basics.html#def-non-strict-inequality) follows from the proof of [Theorem 3.1](#thm-aic-lrt). Suppose that model $M_0$ is [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) in model $M_1$, which has $k$ more [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and that both are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) to the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Then the [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) of $M_1$ exceeds the AIC of $M_0$ by at most $2k$:
>
> $$\operatorname{AIC}_1 - \operatorname{AIC}_0 \le 2k \tag{3.11}$$

> **NOTE:**
>
> *Proof*. Let $\hat{\ell}_0$ and $\hat{\ell}_1$ be the two [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), and let $\Lambda\stackrel{\text{def}}{=}2 {\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{}}$ be the [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic). Every [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) in $M_0$ is also in $M_1$, so $\hat{\ell}_1 \ge \hat{\ell}_0$, and $\Lambda\ge 0$.
>
> $$\begin{aligned}
> \operatorname{AIC}_1 - \operatorname{AIC}_0
> &= -\mathopen{}\left(\operatorname{AIC}_0 - \operatorname{AIC}_1\right)\mathclose{}
> && \text{(factor out } -1 \text{)}
> \\
> &= -\mathopen{}\left(\Lambda- 2k\right)\mathclose{}
> && \text{(} \operatorname{AIC}_0 - \operatorname{AIC}_1 = \Lambda- 2k \text{)}
> \\
> &= 2k - \Lambda
> && \text{(distribute the minus sign)}
> \\
> &\le 2k
> && \text{(} \Lambda\ge 0 \text{)}
> \end{aligned}
> \tag{3.12}$$
>
> The substitution in the second line of the proof comes from [Equation 3.8](#eq-prf-aic-lrt).

> **NOTE:**
>
> **Example 3.3 (A predictor unrelated to LDL never raises AIC by more than 2)**
>
> We start from a model of LDL cholesterol with age and BMI in the [HERS data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Then we add a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) that we [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) from the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) without using LDL, and compute the change in [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic). We repeat this [step](https://morrison-lab.github.io/pds/probability-basics.html#def-step) 1,000 times:
>
> Show R code
>
> ``` downlit
> n_noise_predictors <- 1000
> hers_complete <- tidyr::drop_na(hers_ldl, LDL, age, BMI)
> n_women <- nrow(hers_complete)
> aic_without_noise <- lm(LDL ~ age + BMI, data = hers_complete) |>
>   AIC()
>
> set.seed(204)
> aic_change <- function(repetition) {
>   with_noise <- dplyr::mutate(hers_complete, noise = rnorm(n_women))
>   aic_with_noise <- lm(LDL ~ age + BMI + noise, data = with_noise) |>
>     AIC()
>   aic_with_noise - aic_without_noise
> }
> aic_changes <- purrr::map_dbl(1:n_noise_predictors, aic_change)
> share_raised <- mean(aic_changes > 0)
> largest_change <- max(aic_changes)
> c(share_raised = share_raised, largest_change = largest_change) |>
>   round(3)
> #>   share_raised largest_change 
> #>          0.847          2.000
> ```
>
> AIC rose in 85% of the repetitions, and never by more than 2, as [Corollary 3.1](#cor-aic-increase) says. In the other 15%, AIC preferred the model with the simulated predictor.
>
> Therefore, an AIC that is less than 2 units higher does not show that the added predictor of a [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) matters: adding a predictor that is unrelated to the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) raised AIC in 85% of the repetitions, and it never raised AIC by more than 2 units.

> **NOTE:**
>
> **Theorem 3.2 (BIC compares nested models as a likelihood ratio test does)** Suppose that model $M_0$ is [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) in model $M_1$, which has $k$ more [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and that both are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) to the same $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let $\Lambda$ be their [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic). Then $M_1$ has the smaller [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) exactly when $\Lambda$ is greater than $k$ times the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $n$:
>
> $$\mathopen{}\left(\operatorname{BIC}_1 < \operatorname{BIC}_0\right)\mathclose{} \iff \mathopen{}\left(\Lambda> k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{} \tag{3.13}$$

> **NOTE:**
>
> *Proof*. Let $p$ be the number of [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) in $M_0$, so that $M_1$ has $p + k$, and let $\hat{\ell}_0$ and $\hat{\ell}_1$ be the two maximized [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).
>
> $$\begin{aligned}
> &\operatorname{BIC}_0 - \operatorname{BIC}_1
> \\ &\stackrel{\text{def}}{=}\mathopen{}\left(-2 \hat{\ell}_0 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + (p + k) {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(definition of BIC)}
> \\ &= \mathopen{}\left(-2 \hat{\ell}_0 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} + k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(multiply out the penalty of } M_1 \text{)}
> \\ &= -2 \hat{\ell}_0 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} + 2 \hat{\ell}_1 - p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= 2 \hat{\ell}_1 - 2 \hat{\ell}_0 - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(} p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} = 0 \text{)}
> \\ &= 2 {\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{}} - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(factor out 2)}
> \\ &\stackrel{\text{def}}{=}\Lambda- k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(definition of the likelihood ratio test statistic)}
> \end{aligned}
> \tag{3.14}$$
>
> $M_1$ has the smaller [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) exactly when this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is positive. The difference is positive exactly when $\Lambda$ is greater than $k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$.

> **NOTE:**
>
> **Example 3.4 (The significance level implied by BIC)** Compare models A and B from [Example 3.1](#exm-aic-bic-compare) again, now by [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic). They were [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to $n= 100$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and model B adds $k = 2$ [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter). According to [Theorem 3.2](#thm-bic-lrt), BIC prefers model B only if the [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) $\Lambda$ is greater than $2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}$, about 9.21. It is 3, so BIC prefers model A too.
>
> As in [Example 3.2](#exm-aic-lrt), $\Lambda$ approximately follows the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 2 if the two extra parameters are 0. Choosing model B whenever BIC prefers it therefore acts like a [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) at this [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level):
>
> $$\begin{aligned}
> &{\Pr\mathopen{}\left(\Lambda> 2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\approx {\operatorname{exp}\mathopen{}\left\{-2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} / 2\right\}\mathclose{}}
> \\ &\quad \text{(exponential survival function)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(} 2 / 2 = 1 \text{)}
> \\ &= \frac{1}{{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}\right\}\mathclose{}}}
> \\ &\quad \text{(negative exponent)}
> \\ &= \frac{1}{100}
> \\ &\quad \text{(exponential undoes logarithm)}
> \end{aligned}
> \tag{3.15}$$
>
> For two extra parameters, the same steps with any number of observations give the level $1/n$, so the level that BIC implies shrinks as $n$ grows. [Figure 3.1](#fig-aic-bic-lrt-thresholds) shows both thresholds.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > criterion_thresholds <- c(AIC = 4, BIC = bic_threshold)
> > chi_square_args <- list(df = 2)
> > plot_range <- c(0, 12)
> > threshold_labels <- tibble::enframe(
> >   criterion_thresholds,
> >   name = "criterion",
> >   value = "threshold"
> > )
> >
> > ggplot() +
> >   geom_function(fun = dchisq, args = chi_square_args, xlim = plot_range) +
> >   geom_vline(
> >     data = threshold_labels,
> >     aes(xintercept = threshold),
> >     linetype = "dashed"
> >   ) +
> >   geom_text(
> >     data = threshold_labels,
> >     aes(x = threshold, y = 0.4, label = criterion),
> >     hjust = -0.2
> >   ) +
> >   annotate("point", x = 3, y = 0, size = 3) +
> >   labs(x = "Likelihood ratio test statistic", y = "Density")
> > ```
> >
> > [![A density curve that falls from 0.5 at a statistic of 0 toward 0 at 12. A point on the horizontal axis marks the observed statistic, 3. Dashed vertical lines mark the AIC threshold at 4 and the BIC threshold at about 9.2, both to the right of the point.](automated-predictor-selection_files/figure-revealjs/aic-bic-lrt-thresholds-plot-1.png)](automated-predictor-selection_files/figure-revealjs/aic-bic-lrt-thresholds-plot-1.png "Figure 3.1: Approximate density of the likelihood ratio test statistic when the two extra parameters are 0. The dot marks the value for models A and B, 3. Each dashed line marks the value that it must pass before that criterion prefers model B, for n= 100.")
> >
> > Figure 3.1: Approximate [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) when the two extra [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) are 0. The dot marks the value for models A and B, 3. Each dashed line marks the value that it must pass before that criterion prefers model B, for $n= 100$.

## 3.2 Grouped and ungrouped binary data

[Binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) can be stored in two formats, and software reports a different [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) for each. Compare models only if they were [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row).

> **NOTE:**
>
> **Definition 3.1 (Grouped binomial data)** **Grouped binomial data** have one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). Row $i$ holds the number of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with pattern $i$, $n_i$, and the number of those with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 1, $y_i$.

> **NOTE:**
>
> **Example 3.5 (The beetle data in two formats)**
>
> Bliss exposed 481 beetles to one of eight doses of a poison and recorded which beetles died. The grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have eight [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row), one for each dose ([Table 3.1](#tbl-grouped-binomial-data)). The same data in ungrouped form have 481 rows, one for each beetle.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data(BeetleMortality, package = "glmx")
> > beetles_grouped <- BeetleMortality
> > beetles_ungrouped <- beetles_grouped |>
> >   dplyr::mutate(alive = n - died) |>
> >   tidyr::pivot_longer(
> >     c(died, alive),
> >     names_to = "outcome",
> >     values_to = "beetles"
> >   ) |>
> >   tidyr::uncount(beetles) |>
> >   dplyr::mutate(dead = as.numeric(outcome == "died"))
> > knitr::kable(beetles_grouped)
> > ```
> >
> > |   dose | died |   n |
> > |-------:|-----:|----:|
> > | 1.6907 |    6 |  59 |
> > | 1.7242 |   13 |  60 |
> > | 1.7552 |   18 |  62 |
> > | 1.7842 |   28 |  56 |
> > | 1.8113 |   52 |  63 |
> > | 1.8369 |   53 |  59 |
> > | 1.8610 |   61 |  62 |
> > | 1.8839 |   60 |  60 |
> >
> > Table 3.1: Grouped beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set): [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) dose, number that died, and number exposed.

> **NOTE:**
>
> **Theorem 3.3 (Grouping binary data adds a constant to the log-likelihood)** Suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and binary, and that the $n_i$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $i$ share the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of outcome 1, $\pi_i$, for patterns $i = 1, \ldots, G$. Let $y_i$ be the number of those observations with outcome 1. Let $\ell_{\text{grouped}}$ be the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count) $y_1, \ldots, y_G$, and let $\ell_{\text{ungrouped}}$ be the log-likelihood of the single outcomes. The two log-likelihoods differ by a constant that does not depend on the probabilities $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}$:
>
> $$\ell_{\text{grouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}) = \ell_{\text{ungrouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}) + \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} \tag{3.16}$$

> **NOTE:**
>
> *Proof*. Let $y_{ij}$ be [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $j$ with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $i$, so that $y_i = \sum_{j=1}^{n_i} y_{ij}$ and $n_i - y_i = \sum_{j=1}^{n_i} (1 - y_{ij})$. Each [count](https://morrison-lab.github.io/sds/data.html#def-count) $y_i$ is [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial), so:
>
> $$\begin{aligned}
> \ell_{\text{grouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}})
> &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^{G} {\binom{n_i}{y_i}} \pi_i^{y_i} (1 - \pi_i)^{n_i - y_i}\right\}\mathclose{}}
> \\
> &= \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}} \pi_i^{y_i} (1 - \pi_i)^{n_i - y_i}\right\}\mathclose{}}
> \\
> &= \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} + \sum_{i=1}^{G} \mathopen{}\left(y_i {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + (n_i - y_i) {\operatorname{log}\mathopen{}\left\{1 - \pi_i\right\}\mathclose{}}\right)\mathclose{}
> \\
> &= \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} + \sum_{i=1}^{G} \sum_{j=1}^{n_i} \mathopen{}\left(y_{ij} {\operatorname{log}\mathopen{}\left\{\pi_i\right\}\mathclose{}} + (1 - y_{ij}) {\operatorname{log}\mathopen{}\left\{1 - \pi_i\right\}\mathclose{}}\right)\mathclose{}
> \\
> &= \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} + \ell_{\text{ungrouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}})
> \end{aligned}
> \tag{3.17}$$
>
> The counts are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the first line multiplies their binomial [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). The second line uses the rule that the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of factors multiplied together is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of their logs. The third line uses the same rule within each pattern, and it brings each [exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) down as a factor. The fourth line writes the counts as sums over the single outcomes. The last line recognizes the sum of [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).

> **NOTE:**
>
> **Example 3.6 (Two beetle models in two formats)** We fit two [logistic models](../chapters/logistic-regression.llms.md#def-logistic-regression) for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death, one linear in the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) dose and one that adds its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square), to the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and to the ungrouped data ([Table 3.2](#tbl-grouped-binomial-criteria)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > grouped_linear <- glm(
> >   cbind(died, n - died) ~ dose,
> >   data = beetles_grouped, family = binomial
> > )
> > ungrouped_linear <- glm(
> >   dead ~ dose,
> >   data = beetles_ungrouped, family = binomial
> > )
> > beetle_fits <- list(
> >   grouped_linear,
> >   update(grouped_linear, . ~ . + I(dose^2)),
> >   ungrouped_linear,
> >   update(ungrouped_linear, . ~ . + I(dose^2))
> > )
> > tibble::tibble(
> >   Data = rep(c("Grouped", "Ungrouped"), each = 2),
> >   Model = rep(c("Linear", "Quadratic"), 2),
> >   Rows = sapply(beetle_fits, nobs),
> >   "Log-likelihood" = sapply(beetle_fits, logLik),
> >   AIC = sapply(beetle_fits, AIC),
> >   BIC = sapply(beetle_fits, BIC)
> > ) |>
> >   knitr::kable(digits = 1)
> > ```
> >
> > | Data      | Model     | Rows | Log-likelihood |   AIC |   BIC |
> > |:----------|:----------|-----:|---------------:|------:|------:|
> > | Grouped   | Linear    |    8 |          -18.7 |  41.4 |  41.6 |
> > | Grouped   | Quadratic |    8 |          -14.7 |  35.4 |  35.6 |
> > | Ungrouped | Linear    |  481 |         -186.2 | 376.5 | 384.8 |
> > | Ungrouped | Quadratic |  481 |         -182.2 | 370.4 | 383.0 |
> >
> > Table 3.2: Criteria for two [logistic models](../chapters/logistic-regression.llms.md#def-logistic-regression) of the beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), in each format.
>
> Show R code
>
> ``` downlit
> beetle_loglik <- sapply(beetle_fits, logLik)
> beetle_aic <- sapply(beetle_fits, AIC)
> beetle_bic <- sapply(beetle_fits, BIC)
> log_choose_total <- sum(lchoose(beetles_grouped$n, beetles_grouped$died))
> ```
>
> - The [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of each model differ by $\sum_{i=1}^{8} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} = 167.5$ between formats. [Figure 3.2](#fig-grouped-binomial-loglik) shows that the whole curve shifts by this constant, so the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are the same.
> - Within either format, the [likelihood ratio statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) is 8.0, and the [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-cubic) model’s [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) is smaller by 6.0. The constant cancels.
> - The [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) gap depends on the format. It is 6.0 for the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and 1.9 for the ungrouped data. R uses the number of [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) as the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) size in the BIC penalty, which is 8 in one format and 481 in the other.
> - Comparing across formats is not valid. The linear model on the grouped data has an AIC of 41.4, and the quadratic model on the ungrouped data has an AIC of 370.4, but the quadratic model fits better if both models use the same format.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > slopes <- seq(25, 45, by = 0.5)
> > profile_loglik <- function(slope, fit) {
> >   refit <- glm.fit(
> >     x = rep(1, length(fit$y)), y = fit$y,
> >     weights = fit$prior.weights,
> >     offset = slope * fit$data$dose,
> >     family = binomial()
> >   )
> >   # glm.fit() returns the AIC, which includes a penalty of 2 per coefficient
> >   refit$rank - refit$aic / 2
> > }
> > tibble::tibble(
> >   slope = rep(slopes, 2),
> >   data = rep(c("Grouped", "Ungrouped"), each = length(slopes)),
> >   loglik = c(
> >     sapply(slopes, profile_loglik, fit = grouped_linear),
> >     sapply(slopes, profile_loglik, fit = ungrouped_linear)
> >   )
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = slope, y = loglik) +
> >   ggplot2::geom_vline(
> >     xintercept = coef(grouped_linear)[["dose"]],
> >     linetype = "dashed", color = "gray50"
> >   ) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Slope for log dose",
> >     y = "Log-likelihood"
> >   ) +
> >   ggplot2::facet_wrap(~data, scales = "free_y")
> > ```
> >
> > [![Log-likelihood against the slope for log dose, from 25 to 45, in two panels: grouped data on the left and ungrouped data on the right. The two curves have the same shape and peak at a slope of 34.3, marked by a dashed vertical line. The vertical axes differ: the grouped curve peaks near -19 and the ungrouped curve near -186.](automated-predictor-selection_files/figure-revealjs/grouped-binomial-loglik-1.png)](automated-predictor-selection_files/figure-revealjs/grouped-binomial-loglik-1.png "Figure 3.2: Log-likelihood of the linear beetle model by slope, with the best intercept term for each slope. The panels have different vertical axes.")
> >
> > Figure 3.2: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the linear beetle model by [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), with the best [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) for each slope. The panels have different vertical axes.

## 3.3 Leave-one-out prediction error

[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) judge a model by its maximized [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik), less a penalty for its size. [PRESS](#def-press) instead is based on how far the model’s [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) fall from [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) that were not used to fit it.

> **NOTE:**
>
> **Definition 3.2 (Prediction sum of squares (predicted residual sum of squares, PRESS))** Let ${\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ be the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) of the [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) $y_i$ from the model [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) without [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. The **prediction sum of squares** (**PRESS**), also called the **predicted residual sum of squares**, is
>
> $$\text{PRESS} \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(y_i - {\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right)\mathclose{}}^{2}. \tag{3.18}$$
>
> A smaller PRESS is better [\[6\]](#ref-allen1974relationship).

> **NOTE:**
>
> *Remark 3.1* (PRESS is leave-one-out cross-validation). Dividing [PRESS](#def-press) by $n$ gives the [leave-one-out cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-loocv) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [mean squared error](https://morrison-lab.github.io/lds/chapters/first-regression-model.html#def-prediction-mse): $k$-fold cross-validation with $k = n$, so that each [fold](https://morrison-lab.github.io/sds/model-validation.html#def-folds) holds one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Models [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same $n$ observations therefore have the same ranking by PRESS and by leave-one-out cross-validation.

> **NOTE:**
>
> **Theorem 3.4 (PRESS shortcut: each left-out error is the residual divided by one minus the leverage)** For a linear model whose [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent) [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), with [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\hat{\varepsilon}_i$ and [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii} < 1$, each left-out error is the residual divided by one minus the leverage, and [PRESS](#def-press) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of their [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square):
>
> $$\text{PRESS} = \sum_{i=1}^n{\mathopen{}\left(\frac{\hat{\varepsilon}_i}{1 - h_{ii}}\right)\mathclose{}}^{2}. \tag{3.19}$$
>
> The right side of [Equation 3.19](#eq-press-shortcut) needs only the fit to all $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [\[5, Sec. 5.1.2\]](#ref-james2021islr2e).

> **NOTE:**
>
> *Proof*. Choose an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, and let $u \stackrel{\text{def}}{=}{\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ be its [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) from the fit without it.
>
> First, replace $y_i$ by $u$ and leave the other [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) as they are. The [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit to these modified [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is the fit without observation $i$: that fit minimizes the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) over the other $n- 1$ observations, and it makes the added term for observation $i$, ${\mathopen{}\left(u - u\right)\mathclose{}}^{2}$, equal to zero. So the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) for observation $i$ in the modified data is $u$.
>
> Next, a least squares fitted value is a sum of the outcomes, each multiplied by $h_{ij}$ from [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) $i$ of the [hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix). These multipliers depend only on the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so they are the same for both [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). In the modified data, outcome $i$ is $u$ and so is its fitted value:
>
> $$u = \sum_{j \ne i} h_{ij} y_j + h_{ii} u
> \tag{3.20}$$
>
> In the original data, the fitted value is:
>
> $$\begin{aligned}
> \hat{y}_i
> &= \sum_{j=1}^{n} h_{ij} y_j
> \\ &\quad \text{(row } i \text{ of the hat matrix)}
> \\ &= \sum_{j \ne i} h_{ij} y_j + h_{ii} y_i
> \\ &\quad \text{(separate the term with } j = i \text{)}
> \\ &= u - h_{ii} u + h_{ii} y_i
> \\ &\quad \text{(solve the modified-data equation for the sum)}
> \\ &= u + h_{ii} {\mathopen{}\left(y_i - u\right)\mathclose{}}
> \\ &\quad \text{(factor out } h_{ii} \text{)}
> \end{aligned}
> \tag{3.21}$$
>
> Subtract both sides of [Equation 3.21](#eq-press-shortcut-fitted) from $y_i$:
>
> $$\begin{aligned}
> y_i - \hat{y}_i
> &= y_i - u - h_{ii} {\mathopen{}\left(y_i - u\right)\mathclose{}}
> \\ &\quad \text{(subtract from } y_i \text{)}
> \\ \hat{\varepsilon}_i
> &= y_i - u - h_{ii} {\mathopen{}\left(y_i - u\right)\mathclose{}}
> \\ &\quad \text{(definition of the residual)}
> \\ &= {\mathopen{}\left(1 - h_{ii}\right)\mathclose{}} {\mathopen{}\left(y_i - u\right)\mathclose{}}
> \\ &\quad \text{(factor out } y_i - u \text{)}
> \\ \frac{\hat{\varepsilon}_i}{1 - h_{ii}}
> &= y_i - u
> \\ &\quad \text{(divide by } 1 - h_{ii} > 0 \text{)}
> \end{aligned}
> \tag{3.22}$$
>
> Squaring both sides of [Equation 3.22](#eq-press-shortcut-deleted) and summing over $i$ gives [Equation 3.19](#eq-press-shortcut).

> **NOTE:**
>
> **Example 3.7 (PRESS for a line through four points)**
>
> Show R code
>
> ``` downlit
> press_data <- tibble::tibble(x = 0:3, y = c(1, 3, 2, 6))
> press_fit <- lm(y ~ x, data = press_data)
> press_fit_first_three <- lm(y ~ x, data = press_data[-4, ])
> press_table <- tibble::tibble(
>   x = press_data$x,
>   y = press_data$y,
>   fitted = fitted(press_fit),
>   residual = resid(press_fit),
>   leverage = hatvalues(press_fit),
>   left_out_error = residual / (1 - leverage)
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(
> >   press_table,
> >   digits = 2,
> >   col.names = c("x", "y", "Fitted", "Residual", "Leverage", "Left-out error")
> > )
> > ```
> >
> > |   x |   y | Fitted | Residual | Leverage | Left-out error |
> > |----:|----:|-------:|---------:|---------:|---------------:|
> > |   0 |   1 |    0.9 |      0.1 |      0.7 |           0.33 |
> > |   1 |   3 |    2.3 |      0.7 |      0.3 |           1.00 |
> > |   2 |   2 |    3.7 |     -1.7 |      0.3 |          -2.43 |
> > |   3 |   6 |    5.1 |      0.9 |      0.7 |           3.00 |
> >
> > Table 3.3: Fit of a line to the four [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) of [Example 3.7](#exm-press), with the error for each point when it is left out of the fit.
>
> The last [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) [Table 3.3](#tbl-press-points) is the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) divided by one minus the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage). Its [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to a [PRESS](#def-press) of 16.01, larger than the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), 4.2, because every leverage is between 0 and 1.
>
> The fourth [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) can be checked directly. The line [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the first three [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) is $1.5 + 0.5x$, which [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) $1.5 + 0.5 \cdot 3 = 3$ at $x = 3$. The [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) there is 6, so the [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) misses by 3, the same as $0.9 / (1 - 0.7)$ from the single fit to all four points. [Figure 3.3](#fig-press) shows that miss as a dotted line. The fourth point pulls the solid line toward itself, so its residual there is smaller than the miss.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > press_lines <- tibble::tibble(
> >   fit = c("all four points", "without the fourth point"),
> >   intercept = c(coef(press_fit)[1], coef(press_fit_first_three)[1]),
> >   slope = c(coef(press_fit)[2], coef(press_fit_first_three)[2])
> > )
> > ggplot2::ggplot(press_data) +
> >   ggplot2::geom_abline(
> >     data = press_lines,
> >     ggplot2::aes(
> >       intercept = intercept, slope = slope, colour = fit, linetype = fit
> >     )
> >   ) +
> >   ggplot2::annotate(
> >     "segment",
> >     x = 3, xend = 3, y = 3, yend = 6, linetype = "dotted"
> >   ) +
> >   ggplot2::geom_point(ggplot2::aes(x = x, y = y), size = 2) +
> >   ggplot2::labs(
> >     x = "Covariate, x", y = "Outcome, y", colour = "Fitted to",
> >     linetype = "Fitted to"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Four points with two fitted lines. The solid line, fitted to all four points, passes close to the fourth point at x = 3, y = 6. The dashed line, fitted without the fourth point, is flatter and passes 3 units below it.](automated-predictor-selection_files/figure-revealjs/press-four-points-plot-1.png)](automated-predictor-selection_files/figure-revealjs/press-four-points-plot-1.png "Figure 3.3: Least squares lines for the data in Example 3.7: one fitted to all four points, the other to the first three. The dotted segment is the error made when the fourth point is predicted by the line fitted without it.")
> >
> > Figure 3.3: [Least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) lines for the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in [Example 3.7](#exm-press): one [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to all four [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space), the other to the first three. The dotted segment is the error made when the fourth point is predicted by the line fitted without it.

## 3.4 Mallows’s $C_p$

[Mallows’s](https://morrison-lab.github.io/sds/model-validation.html#def-mallows-cp) $C_p$ is the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) divided by $n$, plus a penalty of $2 \hat{\sigma}^2 / n$ for each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Here $\hat{\sigma}^2$ is the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) of the largest model under consideration. A smaller value is better. If the residual variance is treated as known, it [ranks linear models in the same order as AIC](https://morrison-lab.github.io/sds/model-validation.html#rem-criteria-training-error).

> **NOTE:**
>
> *Remark 3.2* (Two scales for Mallows’s $C_p$). Many books and programs report
>
> $$C_p^* \stackrel{\text{def}}{=}\frac{\operatorname{RSS}}{\hat{\sigma}^2} - n+ 2 \mathopen{}\left(p + 1\right)\mathclose{} \tag{3.23}$$
>
> for a model with an [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and $p$ [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), where $\operatorname{RSS}$ is its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) and $\hat{\sigma}^2$ is the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) of the largest model under consideration [\[7\]](#ref-mallows1973some). The two versions are related by $C_p^* = nC_p / \hat{\sigma}^2 - n+ 2$. The candidate models share the same $n$ and $\hat{\sigma}^2$, so both versions put the models in the same order.

> **NOTE:**
>
> *Remark 3.3* ($C_p^*$ is close to $p + 1$ for a model that leaves out nothing that matters). If a model leaves out no predictor that affects the mean [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) is $n- p - 1$ times the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) on average, so $C_p^*$ is close to $\mathopen{}\left(n- p - 1\right)\mathclose{} - n+ 2 \mathopen{}\left(p + 1\right)\mathclose{} = p + 1$.

## 3.5 Comparing models for LDL

Every criterion in [Table 3.4](#tbl-model-comparison) compares fits to the same [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), so all five models use the participants whose body mass index was recorded.

Show R code

``` downlit
hers_ldl_bmi <- hers_ldl |> dplyr::filter(!is.na(BMI))

models_ldl <- list(
  "HT only" = lm(LDL ~ HT, data = hers_ldl_bmi),
  "HT + age" = lm(LDL ~ HT + age, data = hers_ldl_bmi),
  "HT + statins" = lm(LDL ~ HT + statins, data = hers_ldl_bmi),
  "HT + age + BMI + diabetes + statins" = lm(
    LDL ~ HT + age + BMI + diabetes + statins,
    data = hers_ldl_bmi
  ),
  "Full model" = lm(
    LDL ~ HT + age + BMI + diabetes + smoking + statins + SBP,
    data = hers_ldl_bmi
  )
)

press <- function(model) {
  sum((resid(model) / (1 - hatvalues(model)))^2)
}

# residual variance of the largest model
full_sigma2 <- sigma(models_ldl[["Full model"]])^2

mallows_cp <- function(model) {
  n_predictors <- length(coef(model)) - 1
  (deviance(model) + 2 * n_predictors * full_sigma2) / nobs(model)
}

model_comparison <- tibble::tibble(
  Model = names(models_ldl),
  AIC = sapply(models_ldl, AIC),
  BIC = sapply(models_ldl, BIC),
  PRESS = sapply(models_ldl, press),
  Cp = sapply(models_ldl, mallows_cp),
  Adj_R2 = sapply(
    models_ldl,
    function(m) summary(m)$adj.r.squared
  )
)
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> knitr::kable(model_comparison, digits = c(0, 1, 1, 0, 1, 4))
> ```
>
> | Model                               |     AIC |     BIC |   PRESS |     Cp |  Adj_R2 |
> |:------------------------------------|--------:|--------:|--------:|-------:|--------:|
> | HT only                             | 27757.8 | 27775.5 | 3931052 | 1429.9 | -0.0004 |
> | HT + age                            | 27752.1 | 27775.7 | 3923011 | 1426.9 |  0.0021 |
> | HT + statins                        | 27632.3 | 27656.0 | 3755508 | 1366.1 |  0.0447 |
> | HT + age + BMI + diabetes + statins | 27616.6 | 27658.1 | 3734441 | 1358.4 |  0.0511 |
> | Full model                          | 27609.0 | 27662.2 | 3724279 | 1354.6 |  0.0545 |
>
> Table 3.4: Comparison of LDL models by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), [PRESS](#def-press), [Mallows’s](https://morrison-lab.github.io/sds/model-validation.html#def-mallows-cp) $C_p$, and adjusted $R^2$, for the 2747 participants with recorded body mass index.

[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [PRESS](#def-press), $C_p$, and adjusted $R^2$ all favor the model with all seven [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) charges more per predictor, and it favors the model with only hormone therapy and statins. [Theorem 3.5](#thm-bic-aic-size) shows that this order is not specific to these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Theorem 3.5 (BIC never chooses a larger model than AIC)** Suppose that several candidate models are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) to the same $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and that $n$ is at least 8. The models do not need to be [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models). Let $p_a$ be the number of [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) in a model with the smallest [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and let $p_b$ be the number of parameters in a model with the smallest [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic). If several models tie for the smallest value, either choice can be any one of them. Then $p_b$ is no greater than $p_a$:
>
> $$p_b \le p_a \tag{3.24}$$

> **NOTE:**
>
> *Proof*. Let $\hat{\ell}_a$ and $\hat{\ell}_b$ be the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the two chosen models. The first model has the smallest [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), so its AIC is no greater than the AIC of the second model:
>
> $$-2 \hat{\ell}_a + 2 p_a \le -2 \hat{\ell}_b + 2 p_b \tag{3.25}$$
>
> The second model has the smallest [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), so its BIC is no greater than the BIC of the first model:
>
> $$-2 \hat{\ell}_b + p_b {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} \le -2 \hat{\ell}_a + p_a {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} \tag{3.26}$$
>
> Add the left sides of [Equation 3.25](#eq-prf-bic-aic-size-aic) and [Equation 3.26](#eq-prf-bic-aic-size-bic), and add their right sides:
>
> $$\begin{aligned}
> -2 \hat{\ell}_a + 2 p_a - 2 \hat{\ell}_b + p_b {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> &\le -2 \hat{\ell}_b + 2 p_b - 2 \hat{\ell}_a + p_a {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(add the two inequalities)}
> \\ 2 p_a + p_b {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> &\le 2 p_b + p_a {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> \\ &\quad \text{(add } 2 \hat{\ell}_a + 2 \hat{\ell}_b \text{ to both sides)}
> \\ p_b {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> &\le 2 p_b + p_a {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2 p_a
> \\ &\quad \text{(subtract } 2 p_a \text{ from both sides)}
> \\ p_b {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2 p_b
> &\le p_a {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2 p_a
> \\ &\quad \text{(subtract } 2 p_b \text{ from both sides)}
> \\ p_b \mathopen{}\left({\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2\right)\mathclose{} % <!-- check-macro-expansions: allow: a difference of two penalties, not a deviation -->
> &\le p_a \mathopen{}\left({\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - 2\right)\mathclose{} % <!-- check-macro-expansions: allow: a difference of two penalties, not a deviation -->
> \\ &\quad \text{(factor each side)}
> \end{aligned}
> \tag{3.27}$$
>
> The [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is an increasing [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function), and $n$ is at least 8, so ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$ is at least ${\operatorname{log}\mathopen{}\left\{8\right\}\mathclose{}}$, about 2.08. The common factor in [Equation 3.27](#eq-prf-bic-aic-size-sum) is therefore positive. Dividing both sides by it gives [Equation 3.24](#eq-bic-aic-size).

> **NOTE:**
>
> **Example 3.8 (The size of each criterion’s choice for LDL)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > count_parameters <- function(model) {
> >   model |>
> >     logLik() |>
> >     attr("df")
> > }
> > criterion_sizes <- model_comparison |>
> >   dplyr::mutate(Parameters = purrr::map_dbl(models_ldl, count_parameters)) |>
> >   dplyr::select(Model, Parameters, AIC, BIC)
> > size_aic_choice <- criterion_sizes$Parameters[which.min(criterion_sizes$AIC)]
> > size_bic_choice <- criterion_sizes$Parameters[which.min(criterion_sizes$BIC)]
> > stopifnot(size_bic_choice <= size_aic_choice)
> > knitr::kable(criterion_sizes, digits = 1)
> > ```
> >
> > | Model                               | Parameters |     AIC |     BIC |
> > |:------------------------------------|-----------:|--------:|--------:|
> > | HT only                             |          3 | 27757.8 | 27775.5 |
> > | HT + age                            |          4 | 27752.1 | 27775.7 |
> > | HT + statins                        |          4 | 27632.3 | 27656.0 |
> > | HT + age + BMI + diabetes + statins |          7 | 27616.6 | 27658.1 |
> > | Full model                          |          9 | 27609.0 | 27662.2 |
> >
> > Table 3.5: Number of [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) of five models for LDL cholesterol. The number of parameters includes the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance).
>
> In [Table 3.5](#tbl-bic-aic-size-ldl), the model with age and the model with statins are not [nested](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models): neither contains every [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) of the other. [Theorem 3.5](#thm-bic-aic-size) still applies, because it needs only that the models share their 2747 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) chooses a model with 9 [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) chooses one with 4. Each parameter adds 2 to AIC and 7.92 to BIC.

> **NOTE:**
>
> **Example 3.9 (Seven observations reverse the order)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > small_sample_choice <- tibble::tribble(
> >   ~Parameters, ~`Log-likelihood`,
> >   2, -10,
> >   4, -8.02
> > ) |>
> >   dplyr::mutate(
> >     AIC = -2 * `Log-likelihood` + 2 * Parameters,
> >     BIC = -2 * `Log-likelihood` + log(7) * Parameters
> >   )
> > knitr::kable(small_sample_choice, digits = 2)
> > ```
> >
> > | Parameters | Log-likelihood |   AIC |   BIC |
> > |-----------:|---------------:|------:|------:|
> > |          2 |         -10.00 | 24.00 | 23.89 |
> > |          4 |          -8.02 | 24.04 | 23.82 |
> >
> > Table 3.6: [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) of two models with chosen [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), for 7 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).
>
> [Theorem 3.5](#thm-bic-aic-size) needs at least 8 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Suppose that two models are [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to only 7. The [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of 7 is about 1.946, so each [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) adds less to [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) than to [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic). In [Table 3.6](#tbl-bic-aic-size-small), AIC chooses the model with 2 parameters, and BIC chooses the model with 4.

## 3.6 Other ways to validate a model

- A single [validation set](https://morrison-lab.github.io/sds/model-validation.html#def-validation-set) is the simplest check: fit each model to one part of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and compare their errors on the other part. The answer depends on how the data happened to be split.
- $k$-fold cross-validation uses every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) for both jobs, but it fits each model $k$ times. It works for any kind of model, not only for [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols).
- [Nested cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-nested-cv) is for estimating the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) of a model that was itself chosen by cross-validation.
- The [bootstrap](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample) refits the model to [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) drawn with replacement, and compares its [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) with the observations that each sample left out [\[8, Sec. 7.11\]](#ref-hastie2009esl2e).

# 4 Penalized regression

Penalized [regression](../chapters/Intro-to-GLMs.llms.md#def-regression-model) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a model while a [penalty](https://morrison-lab.github.io/sds/constructing-estimators.html#def-penalty) on their size pulls all of them toward zero. Whether it also selects [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) depends on the penalty:

- **[LASSO](#def-lasso):** the penalty can set some coefficients to exactly zero, so the LASSO also selects predictors [\[5, p. 242\]](#ref-james2021islr2e).
- **[Ridge regression](https://morrison-lab.github.io/lds/chapters/regularization.html#def-ridge-regression):** the penalty shrinks every coefficient but sets none of them to exactly zero, so the model keeps every predictor [\[5, p. 241\]](#ref-james2021islr2e).

## 4.1 The LASSO

> **NOTE:**
>
> **Definition 4.1 (LASSO estimate)** The **LASSO** (Least Absolute Shrinkage and Selection Operator) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {\mathopen{}\left(\beta_1, \dots, \beta_p\right)\mathclose{}}^{\top}$ [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) minus an $\ell_{1}$ penalty:
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\lambda} \stackrel{\text{def}}{=}\arg \max_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\mathopen{}\left\{
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> \right\}\mathclose{}}
> \tag{4.1}$$
>
> where $\lambda\ge 0$ is a [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter). The [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), if any, is not penalized.

The [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ controls the strength of the penalty:

- $\lambda = 0$: no penalty, so $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_0$ is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) ([ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) for a Gaussian linear model).
- Large $\lambda$: every penalized [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is exactly zero. For a model with no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), [Theorem 4.2](#thm-lasso-all-zero) says how large $\lambda$ has to be.
- $\lambda$ between these two: some coefficients may be exactly zero, which drops their [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) from the model.

[Cross-validation](../chapters/predictor-selection.llms.md#def-kfold) is one way to choose $\lambda$ [\[5, p. 250\]](#ref-james2021islr2e).

> **NOTE:**
>
> **Theorem 4.1 (The LASSO with one predictor soft-thresholds)** Consider a [Gaussian linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x$. Suppose that $x$ is scaled, with $\sum_{i=1}^n{\mathopen{}\left(x_i\right)\mathclose{}}^{2} = 1$, and that the [error variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) is $\sigma^2= 1$. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is then ${\ell\mathopen{}\left(\beta\right)\mathclose{}} = c - \frac{1}{2} \sum_{i=1}^n{\mathopen{}\left(y_{i}- x_i \beta\right)\mathclose{}}^{2}$ for a constant $c$ that does not depend on $\beta$. Let $z \stackrel{\text{def}}{=}\sum_{i=1}^nx_i y_{i}$, the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of $\beta$ in this model. Then the [LASSO estimate](#def-lasso) $\hat{\beta}_{\lambda}$ is
>
> $$\hat{\beta}_{\lambda} =
> \begin{cases}
> z - \lambda& \text{if } z > \lambda\\
> 0 & \text{if } \mathopen{}\left|z\right|\mathclose{} \le \lambda\\
> z + \lambda& \text{if } z < -\lambda
> \end{cases}
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. Maximizing ${\ell\mathopen{}\left(\beta\right)\mathclose{}} - \lambda\mathopen{}\left|\beta\right|\mathclose{}$ is the same as minimizing its negative with $c$ dropped. Expanding the sum of squares:
>
> $$\begin{aligned}
> & \frac{1}{2} \sum_{i=1}^n{\mathopen{}\left(y_{i}- x_i \beta\right)\mathclose{}}^{2} + \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \\ &\quad = \frac{1}{2} \sum_{i=1}^n\mathopen{}\left(y_{i}^2 - 2 x_i y_{i}\beta+ {\mathopen{}\left(x_i\right)\mathclose{}}^{2} \beta^2\right)\mathclose{} + \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \\ &\quad \quad \text{(expand the square)}
> \\ &\quad = \frac{1}{2} \sum_{i=1}^ny_{i}^2 - \beta\sum_{i=1}^nx_i y_{i}+ \frac{\beta^2}{2} \sum_{i=1}^n{\mathopen{}\left(x_i\right)\mathclose{}}^{2} + \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \\ &\quad \quad \text{(distribute the sum over the terms)}
> \\ &\quad = \frac{1}{2} \sum_{i=1}^ny_{i}^2 - z \beta+ \frac{\beta^2}{2} \sum_{i=1}^n{\mathopen{}\left(x_i\right)\mathclose{}}^{2} + \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \\ &\quad \quad \text{(definition of } z \text{)}
> \\ &\quad = \frac{1}{2} \sum_{i=1}^ny_{i}^2 - z \beta+ \frac{\beta^2}{2} + \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \\ &\quad \quad \text{(scaled predictor)}
> \end{aligned}
> \tag{4.3}$$
>
> The first term does not depend on $\beta$, so $\hat{\beta}_{\lambda}$ [minimizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) the rest of [Equation 4.3](#eq-lasso-soft-threshold-expand):
>
> $$\psi(\beta) = \frac{1}{2} \beta^2 - z \beta+ \lambda\mathopen{}\left|\beta\right|\mathclose{}
> \tag{4.4}$$
>
> The [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) $\psi$ is [strictly convex](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-convex) (a strictly convex [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) plus the [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) $\lambda\mathopen{}\left|\beta\right|\mathclose{}$), so it has exactly one minimizer. On each side of $0$, $\psi$ is a smooth quadratic:
>
> $$\begin{aligned}
> \psi'(\beta) &= \beta- (z - \lambda)
> && \text{for } \beta> 0
> && \text{(} \mathopen{}\left|\beta\right|\mathclose{} = \beta\text{)} \\
> \psi'(\beta) &= \beta- (z + \lambda)
> && \text{for } \beta< 0
> && \text{(} \mathopen{}\left|\beta\right|\mathclose{} = -\beta\text{)}
> \end{aligned}
> \tag{4.5}$$
>
> - **If** $z > \lambda$: the value $z - \lambda> 0$ lies in the region $\beta> 0$, and $\psi'(z - \lambda) = 0$ there. The unique minimizer is $\hat{\beta}_{\lambda} = z - \lambda$.
> - **If** $z < -\lambda$: the value $z + \lambda< 0$ lies in the region $\beta< 0$, and $\psi'(z + \lambda) = 0$ there. The unique minimizer is $\hat{\beta}_{\lambda} = z + \lambda$.
> - **If** $\mathopen{}\left|z\right|\mathclose{} \le \lambda$: both $z - \lambda\le 0$ and $z + \lambda\ge 0$ hold.
>   - For every $\beta> 0$, $\psi'(\beta) = \beta- (z - \lambda)$ is positive.
>   - For every $\beta< 0$, $\psi'(\beta) = \beta- (z + \lambda)$ is negative.
>   - The function $\psi$ decreases up to $0$ and increases after it. The unique minimizer is $\hat{\beta}_{\lambda} = 0$.
>
> Together, these three cases give [Equation 4.2](#eq-lasso-soft-threshold).

> **NOTE:**
>
> **Example 4.1 (Soft-thresholding three estimates)**
>
> Under the conditions of [Theorem 4.1](#thm-lasso-soft-threshold) with $\lambda= 1$:
>
> - If $z = 3$, then $z > \lambda$, so $\hat{\beta}_1 = 3 - 1 = 2$: the predictor stays in the model, with its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) shrunk toward zero by $\lambda= 1$.
> - If $z = -2.5$, then $z < -\lambda$, so $\hat{\beta}_1 = -2.5 + 1 = -1.5$: again shrunk toward zero by 1.
> - If $z = 0.5$, then $\mathopen{}\left|z\right|\mathclose{} \le \lambda$, so $\hat{\beta}_1 = 0$: the predictor is dropped from the model.
>
> With $\lambda= 0$, all three estimates equal their least squares values $z$. Raising $\lambda$ to $3$ would set all three to zero, since then $\mathopen{}\left|z\right|\mathclose{} \le 3$ in every case.

## 4.2 Example: LASSO for LDL

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(glmnet)
> library(ggfortify)
>
> hers_ldl_complete <-
>   hers_ldl |>
>   dplyr::select(LDL, HT, age, BMI, diabetes, smoking, statins, SBP) |>
>   tidyr::drop_na()
>
> y_ldl <- hers_ldl_complete$LDL
> x_ldl <-
>   hers_ldl_complete |>
>   dplyr::select(-LDL) |>
>   mutate(
>     HT = as.integer(HT == "HT"),
>     statins = as.integer(statins == "Yes"),
>     diabetes = as.integer(diabetes == "Yes"),
>     smoking = as.integer(smoking == "Yes")
>   ) |>
>   as.matrix()
>
> lasso_fit <- glmnet(x_ldl, y_ldl)
> autoplot(lasso_fit, xvar = "lambda") +
>   theme_bw()
> ```
>
> [![Line plot of seven LASSO coefficients against the log of the penalty, from -4 to 2. At the smallest penalty, the statins coefficient is about -16.5, the diabetes coefficient about -5, and the smoking coefficient about 2. The BMI, SBP, age, and hormone therapy coefficients all lie between -0.5 and 0.5. Every line moves toward zero as the penalty grows. The hormone therapy line reaches zero first, near -3, then smoking near 0, and diabetes, age, SBP, and BMI between 0.3 and 0.8. The statins line is the last to reach zero, near 2.](automated-predictor-selection_files/figure-revealjs/unnamed-chunk-2-1.png)](automated-predictor-selection_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 4.1: LASSO coefficient paths for LDL predictors in HERS. Each line traces one predictor’s coefficient as \lambda increases. Coefficients shrink toward zero as the penalty grows. Some reach exactly zero (variables excluded from the model). The numbers along the top say how many predictors are still in the model.")
>
> Figure 4.1: LASSO coefficient paths for LDL predictors in HERS. Each line traces one predictor’s coefficient as $\lambda$ increases. Coefficients shrink toward zero as the penalty grows. Some reach exactly zero (variables excluded from the model). The numbers along the top say how many predictors are still in the model.

[Figure 4.2](#fig-lasso-cv) shows that the [cross-validation error](https://morrison-lab.github.io/sds/model-validation.html#def-cv-estimate) barely changes from the smallest penalty up to `lambda.min`, and rises at larger penalties.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # the folds are random, so fix them
> set.seed(204)
> cv_lasso <- cv.glmnet(x_ldl, y_ldl)
> plot(cv_lasso, sign.lambda = 1)
> ```
>
> [![Plot of cross-validated mean squared error against the log of the penalty, from -4 to 2, with an error bar on each dot. The error stays level near 1355 for log penalties below 0, then climbs to about 1430 at the largest penalty. The error bars reach about 60 above and below each dot. One dashed line stands on the level stretch, below -1, and the other on the climb, a little below 2. Counts along the top fall from 7 predictors at the left to 1 near the right.](automated-predictor-selection_files/figure-revealjs/unnamed-chunk-3-1.png)](automated-predictor-selection_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 4.2: Cross-validated LASSO for LDL: mean squared error vs. \log(\lambda). The left dashed line marks lambda.min (minimum CV error); the right dashed line marks lambda.1se (largest \lambda within 1 SE of the minimum).")
>
> Figure 4.2: Cross-validated LASSO for LDL: mean squared error vs. $\log(\lambda)$. The left dashed line marks `lambda.min` (minimum CV error); the right dashed line marks `lambda.1se` (largest $\lambda$ within 1 SE of the minimum).

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
> fit_min <- coef(cv_lasso, s = "lambda.min")
> fit_sparse <- coef(cv_lasso, s = "lambda.1se")
>
> term <- rownames(fit_min)
> coef_min <- as.vector(fit_min)
> coef_sparse <- as.vector(fit_sparse)
> tibble::tibble(term, lambda.min = coef_min, lambda.1se = coef_sparse)
> ```
>
> Table 4.1: LASSO coefficients at two values of the regularization parameter. `lambda.min` minimizes cross-validation error; `lambda.1se` uses a more conservative (larger) $\lambda$, within one standard error of the minimum, producing a sparser model.

`statins` is the last [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) that the [LASSO](#def-lasso) drops as the penalty grows ([Figure 4.1](#fig-lasso-ldl)), and the only one it keeps at `lambda.1se` ([Table 4.1](#tbl-lasso-coefs)). This result agrees with the arrow from `statins` to `LDL` in [the HERS DAG](../chapters/causal-inference.llms.md#fig-hers-dag).

`HT` is the first predictor that the LASSO drops. `LDL` was measured before treatment started, so hormone therapy cannot have changed it. The [hormone therapy and LDL example](../chapters/causal-inference.llms.md#sec-pred-sel-hers-ldl) uses the year 1 value instead.

## 4.3 Penalties that remove every predictor

> **NOTE:**
>
> **Theorem 4.2 (The LASSO estimate is the zero vector when the penalty is large)** Consider a [model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). Suppose that its [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) ${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}$ is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) and has [continuous](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-continuous-several) first [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) $\frac{\partial \ell}{\partial \beta_j}$. Let $\ell'_j$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the value of $\frac{\partial \ell}{\partial \beta_j}$ at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathbf{0}_{p \times 1}$. Suppose that $\lambda\ge \mathopen{}\left|\ell'_j\right|\mathclose{}$ for every $j$.
>
> Then the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector) [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the penalized log-likelihood in [Equation 4.1](#eq-lasso). Every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ satisfies
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{} \le {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}}
> \tag{4.6}$$

> **NOTE:**
>
> *Proof*. First, we use the [concavity](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). According to [Theorem 1 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-first-order) for the [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) $-\ell$,
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \le {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}} + \sum_{j=1}^{p} \ell'_j \beta_j
> \tag{4.7}$$
>
> Next, we find an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) for each term of the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation):
>
> $$\begin{aligned}
> \ell'_j \beta_j
> &\le \mathopen{}\left|\ell'_j \beta_j\right|\mathclose{}
> && \text{(property of absolute values)}
> \\ &= \mathopen{}\left|\ell'_j\right|\mathclose{} \mathopen{}\left|\beta_j\right|\mathclose{}
> && \text{(absolute value of a product)}
> \\ &\le \lambda\mathopen{}\left|\beta_j\right|\mathclose{}
> && \text{(the penalty is large)}
> \end{aligned}
> \tag{4.8}$$
>
> Finally, we subtract the penalty from both sides of [Equation 4.7](#eq-lasso-all-zero-tangent) and apply [Equation 4.8](#eq-lasso-all-zero-term):
>
> $$\begin{aligned}
> & {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> \\ &\quad \le {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}} + \sum_{j=1}^{p} \ell'_j \beta_j - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> && \text{(tangent plane)}
> \\ &\quad \le {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}} + \sum_{j=1}^{p} \lambda\mathopen{}\left|\beta_j\right|\mathclose{} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> && \text{(bound on each term)}
> \\ &\quad = {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}} + \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> && \text{(constant factor)}
> \\ &\quad = {\ell\mathopen{}\left(\mathbf{0}_{p \times 1}\right)\mathclose{}}
> && \text{(equal terms)}
> \end{aligned}
> \tag{4.9}$$

> **NOTE:**
>
> **Example 4.2 (The penalty that removes every predictor of LDL)**
>
> [`glmnet()`](https://glmnet.stanford.edu/reference/glmnet.html) [standardizes](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-standardization) each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) before it fits the [LASSO](#def-lasso). Let $x_{ij}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [standardized value](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-standardization) of predictor $j$ for woman $i$. For a [Gaussian linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), [`glmnet()`](https://glmnet.stanford.edu/reference/glmnet.html) [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the penalized average ([`glmnet` vignette](https://cran.r-project.org/web/packages/glmnet/vignettes/glmnet.pdf))
>
> $$-\frac{1}{2 n} \sum_{i=1}^n{\mathopen{}\left(y_{i}- {\bar{y}}- \sum_{j=1}^{p} x_{ij} \beta_j\right)\mathclose{}}^{2} - \lambda\sum_{j=1}^{p} \mathopen{}\left|\beta_j\right|\mathclose{}
> \tag{4.10}$$
>
> The first part of [Equation 4.10](#eq-lasso-glmnet) is a [concave function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. It takes the place of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) in [Theorem 4.2](#thm-lasso-all-zero). Its [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathbf{0}_{p \times 1}$ are
>
> $$\ell'_j = \frac{1}{n} \sum_{i=1}^nx_{ij} \mathopen{}\left(y_{i}- {\bar{y}}\right)\mathclose{}
> \tag{4.11}$$
>
> [Table 4.2](#tbl-lasso-all-zero) gives them for the seven predictors in [Figure 4.1](#fig-lasso-ldl).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > n_ldl <- nrow(x_ldl)
> > # scale() divides by n - 1 inside its standard deviation, and glmnet() by n
> > x_scaled <- scale(x_ldl) * sqrt(n_ldl / (n_ldl - 1))
> > y_centered <- y_ldl - mean(y_ldl)
> > score_at_zero <- colMeans(x_scaled * y_centered)
> >
> > zero_table <-
> >   tibble::enframe(score_at_zero, name = "predictor", value = "derivative") |>
> >   mutate(size = abs(derivative)) |>
> >   arrange(-size)
> >
> > largest_score <- max(zero_table$size)
> > path_start <- max(lasso_fit$lambda)
> > stopifnot(abs(largest_score - path_start) < 1e-6)
> >
> > zero_names <- c("Predictor", "Derivative at zero", "Absolute value")
> > knitr::kable(zero_table, digits = 2, col.names = zero_names)
> > ```
> >
> > | Predictor | Derivative at zero | Absolute value |
> > |:----------|-------------------:|---------------:|
> > | statins   |              -8.05 |           8.05 |
> > | BMI       |               2.29 |           2.29 |
> > | age       |              -2.00 |           2.00 |
> > | SBP       |               1.95 |           1.95 |
> > | smoking   |               1.60 |           1.60 |
> > | diabetes  |              -1.01 |           1.01 |
> > | HT        |               0.13 |           0.13 |
> >
> > Table 4.2: [Partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) of the first part of [Equation 4.10](#eq-lasso-glmnet) at zero [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), for LDL in HERS.
>
> The largest [absolute value](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) is 8.05, for `statins`. According to [Theorem 4.2](#thm-lasso-all-zero), all seven [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are zero at a penalty of 8.05 or more. [`glmnet()`](https://glmnet.stanford.edu/reference/glmnet.html) starts at the same penalty: `max(lasso_fit$lambda)` is 8.05.

## 4.4 Leave-one-out error of a penalized fit

The [LASSO](#def-lasso) needs a new fit for every [fold](https://morrison-lab.github.io/sds/model-validation.html#def-kfold) of a [cross-validation](../chapters/predictor-selection.llms.md#def-kfold). Fits with a [quadratic](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) penalty do not, because the [PRESS shortcut](#thm-press-shortcut) extends to them. Two examples are [ridge regression](https://morrison-lab.github.io/lds/chapters/regularization.html#def-ridge-regression) and [smoothing splines](../chapters/generalized-additive-models.llms.md#def-smoothing-spline).

> **NOTE:**
>
> **Theorem 4.3 (The left-out error of a penalized fit is its residual divided by one minus a diagonal entry of the smoother matrix)** Let $\mathbf{X}$ be an $n\times p$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) whose [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) $i$ is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, let $\mathbf{P}$ be a [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), [positive semidefinite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite) $p \times p$ penalty [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix), and let $\lambda$ be a nonnegative [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\lambda}$ minimize the penalized [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square)
>
> $$\sum_{i=1}^n{\mathopen{}\left(y_{i}- {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{2} + \lambda\, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} \mathbf{P} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{4.12}$$
>
> and suppose that this [minimizer](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) is unique. The [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{y}_1, \ldots, \hat{y}_{n}$ are then the entries of [the product](../chapters/generalized-additive-models.llms.md#thm-penalized-least-squares) $\mathbf{S}_{\lambda} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ for a smoother matrix $\mathbf{S}_{\lambda}$. Choose an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ whose [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) $(\mathbf{S}_{\lambda})_{ii}$ is less than one. Suppose that the minimizer without observation $i$ is unique too.
>
> Then the left-out [error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $y_{i}- {\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ is the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $y_{i}- \hat{y}_i$ divided by one minus that diagonal entry:
>
> $$y_{i}- {\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}} = \frac{y_{i}- \hat{y}_i}{1 - (\mathbf{S}_{\lambda})_{ii}} \tag{4.13}$$
>
> [\[9, pp. 256–257\]](#ref-wood2017generalized).

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}{\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ be the [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ from the fit without it. Replace $y_{i}$ by $u$ and leave the other [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) as they are.
>
> The penalized fit to these modified [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is the fit without observation $i$. That fit minimizes the other $n- 1$ [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) plus the penalty, which does not depend on the number of observations. It also makes the added term for observation $i$, ${\mathopen{}\left(u - u\right)\mathclose{}}^{2}$, equal to zero. So the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) for observation $i$ in the modified data is $u$.
>
> The smoother [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) does not depend on the outcomes, so both [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have the same one. Let $s_{ij}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its entry $(\mathbf{S}_{\lambda})_{ij}$. The two data sets have different values only for outcome $i$, so the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two fitted values for observation $i$ is
>
> $$\begin{aligned}
> \hat{y}_i - u
> &= \sum_{j=1}^{n} s_{ij} y_j
> - \mathopen{}\left(\sum_{j \ne i} s_{ij} y_j + s_{ii} u\right)\mathclose{}
> \\ &\quad \text{(row } i \text{ of the smoother matrix, for each data set)}
> \\ &= s_{ii} y_{i}- s_{ii} u
> \\ &\quad \text{(subtract the equal terms with } j \ne i \text{)}
> \\ &= s_{ii} {\mathopen{}\left(y_{i} - u\right)\mathclose{}}
> \\ &\quad \text{(factor out } s_{ii} \text{)}
> \end{aligned}
> \tag{4.14}$$
>
> The [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) is then
>
> $$\begin{aligned}
> y_{i}- \hat{y}_i
> &= y_{i}- \mathopen{}\left(u + s_{ii} {\mathopen{}\left(y_{i} - u\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(solve the previous equation for } \hat{y}_i \text{)}
> \\ &= y_{i}- u - s_{ii} {\mathopen{}\left(y_{i} - u\right)\mathclose{}}
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= {\mathopen{}\left(1 - s_{ii}\right)\mathclose{}} {\mathopen{}\left(y_{i} - u\right)\mathclose{}}
> \\ &\quad \text{(factor out } y_{i}- u \text{)}
> \end{aligned}
> \tag{4.15}$$
>
> Dividing both sides of [Equation 4.15](#eq-penalized-leave-one-out-residual) by $1 - s_{ii}$, which is not zero, gives [Equation 4.13](#eq-penalized-leave-one-out).

> **NOTE:**
>
> **Example 4.3 (Leaving out one of three observations)**
>
> A [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), $(x_{i}, y_{i})$: $(-1, 1)$, $(0, 0)$, and $(1, 2)$. Fit a line with a penalty on its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) only, and take $\lambda= 2$. The [penalized fit](../chapters/generalized-additive-models.llms.md#exm-penalized-least-squares) is $1 + x/4$, and the [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of its [smoother matrix](../chapters/generalized-additive-models.llms.md#exm-edf-sensitivity) are $1/3 + x_{i}^2/4$.
>
> For the third observation, $\hat{y}_3 = 5/4$ and $(\mathbf{S}_2)_{33} = 7/12$. [Theorem 4.3](#thm-penalized-leave-one-out) gives its left-out [error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error):
>
> $$\begin{aligned}
> y_3 - {\hat{y}^{(-3)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_3\right)\mathclose{}}
> &= \frac{2 - 5/4}{1 - 7/12}
> && \text{(residual over one minus the diagonal entry)}
> \\ &= \frac{3/4}{5/12}
> && \text{(subtract)}
> \\ &= \frac{9}{5}
> && \text{(divide)}
> \end{aligned}
> \tag{4.16}$$
>
> To check this value, fit the line to the first two observations alone, with the same penalty:
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{2}
> &= {\mathopen{}\left(\begin{bmatrix}2 & -1 \\ -1 & 1 + 2\end{bmatrix}\right)\mathclose{}}^{-1} \begin{bmatrix}1 \\ -1\end{bmatrix}
> && \text{(closed form of the penalized fit)}
> \\ &= \frac{1}{5} \begin{bmatrix}3 & 1 \\ 1 & 2\end{bmatrix} \begin{bmatrix}1 \\ -1\end{bmatrix}
> && \text{(invert the matrix)}
> \\ &= \begin{bmatrix}2/5 \\ -1/5\end{bmatrix}
> && \text{(multiply)}
> \end{aligned}
> \tag{4.17}$$
>
> Its [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) at $x= 1$ is $2/5 - 1/5 = 1/5$, and $2 - 1/5 = 9/5$ again.

> **NOTE:**
>
> **Example 4.4 (Choosing the smoothness of a curve for LDL)** Fit a [smoothing spline](../chapters/generalized-additive-models.llms.md#def-smoothing-spline) of LDL cholesterol on body mass index to the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), at several values of $\lambda$. At each value, [Theorem 4.3](#thm-penalized-leave-one-out) gives the [leave-one-out cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-loocv) [error](https://morrison-lab.github.io/sds/model-validation.html#def-cv-estimate) from one fit, with the same [basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) and penalty [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) for every fit:
>
> $$\text{CV}(\lambda) \stackrel{\text{def}}{=}\frac{1}{n} \sum_{i=1}^n{\mathopen{}\left(\frac{y_{i}- \hat{y}_i}{1 - (\mathbf{S}_{\lambda})_{ii}}\right)\mathclose{}}^{2}
> \tag{4.18}$$
>
> [Generalized cross-validation](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-gcv) replaces every $(\mathbf{S}_{\lambda})_{ii}$ by their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), which is the [effective degrees of freedom](../chapters/generalized-additive-models.llms.md#def-effective-degrees-of-freedom) divided by $n$.
>
> Show R code
>
> ``` downlit
> library(mgcv)
>
> # from almost no smoothing to almost a straight line
> penalties <- 10^seq(-4, 6, by = 0.25)
> n_penalties <- length(penalties)
>
> score_penalty <- function(penalty) {
>   smooth_fit <- gam(LDL ~ s(BMI, k = 20), data = hers_ldl_bmi, sp = penalty)
>   stopifnot(smooth_fit$converged)
>   error <- resid(smooth_fit)
>   diagonal <- smooth_fit$hat
>   edf <- sum(diagonal)
>   residual_mean_square <- mean(error^2)
>   leave_one_out <- mean((error / (1 - diagonal))^2)
>   generalized <- residual_mean_square / (1 - mean(diagonal))^2
>   tibble::tibble(
>     edf,
>     `Residual mean square` = residual_mean_square,
>     `Leave-one-out` = leave_one_out,
>     `Generalized cross-validation` = generalized
>   )
> }
>
> smooth_scores <- penalties |>
>   purrr::map(score_penalty) |>
>   purrr::list_rbind()
> best_loo <- smooth_scores |>
>   dplyr::slice_min(`Leave-one-out`, n = 1)
> best_gcv <- smooth_scores |>
>   dplyr::slice_min(`Generalized cross-validation`, n = 1)
>
> best_loo
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > smooth_scores |>
> >   tidyr::pivot_longer(-edf, names_to = "score", values_to = "value") |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = edf, y = value, color = score, linetype = score) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::labs(
> >     x = "Effective degrees of freedom",
> >     y = "Mean squared error (mg²/dL²)",
> >     color = "",
> >     linetype = ""
> >   )
> > ```
> >
> > [![Three curves of mean squared error against effective degrees of freedom, from 2 to 20. The residual mean square falls the whole way, from about 1424 to 1413. The leave-one-out and generalized cross-validation curves both start near 1426, dip to about 1424 between 3 and 4, and then climb past 1430. They stay close together, with the generalized one slightly higher.](automated-predictor-selection_files/figure-revealjs/penalized-leave-one-out-plot-1.png)](automated-predictor-selection_files/figure-revealjs/penalized-leave-one-out-plot-1.png "Figure 4.3: Residual mean square and two cross-validation scores for smoothing splines of LDL cholesterol on body mass index in HERS,  fitted with 41 values of the smoothing parameter.")
> >
> > Figure 4.3: [Residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) mean [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) and two [cross-validation](../chapters/predictor-selection.llms.md#def-kfold) scores for [smoothing splines](../chapters/generalized-additive-models.llms.md#def-smoothing-spline) of LDL cholesterol on body mass index in HERS, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) with 41 values of the smoothing parameter.
>
> In [Figure 4.3](#fig-penalized-leave-one-out), the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) mean [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) always prefers a more flexible curve, so it cannot choose $\lambda$. Both [cross-validation](../chapters/predictor-selection.llms.md#def-kfold) scores can: the leave-one-out score is smallest at 3.3 effective degrees of freedom, and the generalized score at 3.3.
>
> The 41 scores needed 41 fits. Without [Theorem 4.3](#thm-penalized-leave-one-out), each score would need 2747 fits of its own.

# Learning Objectives

After completing this chapter, students should be able to:

1.  **Use [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic)** to compare alternative models.
2.  **Apply and interpret the [LASSO](#def-lasso)**, including cross-validated selection of $\lambda$.
3.  **Explain why stepwise selection is problematic** and describe its known pitfalls.

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

G. Heinze, C. Wallisch, and D. Dunkler, “Variable selection – A review and recommendations for the practicing statistician,” *Biometrical Journal*, vol. 60, no. 3, pp. 431–449, 2018, doi: [10.1002/bimj.201700067](https://doi.org/10.1002/bimj.201700067).

\[3\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[4\]

F. E. Harrell, *Regression modeling strategies: With applications to linear models, logistic regression, and survival analysis*, 2nd ed. Springer, 2015. doi: [10.1007/978-3-319-19425-7](https://doi.org/10.1007/978-3-319-19425-7).

\[5\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[6\]

D. M. Allen, “The relationship between variable selection and data agumentation and a method for prediction,” *Technometrics*, vol. 16, no. 1, pp. 125–127, 1974, doi: [10.1080/00401706.1974.10489157](https://doi.org/10.1080/00401706.1974.10489157).

\[7\]

C. L. Mallows, “Some comments on $C_p$,” *Technometrics*, vol. 15, no. 4, pp. 661–675, 1973, doi: [10.1080/00401706.1973.10489103](https://doi.org/10.1080/00401706.1973.10489103).

\[8\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[9\]

S. N. Wood, *Generalized additive models: An introduction with r*, 2nd ed. Chapman; Hall/CRC, 2017.

Back to top
