# Introduction to GLMs

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 12:59:45 (UTC)

# 1 Introduction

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

# 2 Welcome

Welcome to Epidemiology 204: Quantitative Epidemiology III (Statistical Models).

Epi 204 is a course on **regression modeling**.

# 3 What you should already know

> **WARNING:**
>
> Epi 202, Epi 203, and Sta 108 are prerequisites for this course. If you haven’t passed all three of these courses, talk to me ASAP.

## 3.1 Epi 202: probability models

- Probability distributions
  - [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial)
  - [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson)
  - [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal)
  - [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential)

------------------------------------------------------------------------

- Characteristics of probability distributions
  - [Mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), median, mode, [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function)
  - [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), [overdispersion](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion)

------------------------------------------------------------------------

- Characteristics of samples
  - [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt), dependence, [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov), [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)
  - ranks, [order statistics](https://morrison-lab.github.io/sds/nonparametric-models.html#def-order-statistics)
  - [identical](https://morrison-lab.github.io/pds/independence.html#def-ident) vs nonidentical distribution (homogeneity vs heterogeneity)
  - Laws of Large Numbers
  - [Central Limit Theorem](https://morrison-lab.github.io/pds/limit-theorems.html#thm-clt) for the mean of an iid sample

## 3.2 Epi 203: inference for one or several homogeneous populations

- the [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs) inference framework:
  - [likelihood functions](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik)
  - [log-likelihood functions](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik)
  - [score functions](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score)
  - [estimating equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation)
  - [information matrices](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf)
  - [point estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate)
  - [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE)
  - [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)
  - [hypothesis tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests)
  - [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value)

------------------------------------------------------------------------

- Hypothesis tests for one, two, and \>2 groups:
  - [t-tests](https://morrison-lab.github.io/sds/basic-statistical-methods.html#sec-two-sample-t-test)/[ANOVA](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) for Gaussian models
  - [chi-square tests](https://morrison-lab.github.io/sds/categorical-tests.html#def-chi-square-test) for binomial and Poisson models
  - nonparametric tests:
    - Wilcoxon signed-rank test for matched pairs
    - Mann–Whitney/Kruskal-Wallis rank sum test for $\geq 2$ independent samples
    - [Fisher’s exact test](https://morrison-lab.github.io/sds/categorical-tests.html#def-fishers-exact) for [contingency tables](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-contingency-table)
    - Cochran–Mantel–Haenszel-Cox [log-rank test](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test)

------------------------------------------------------------------------

For all of these prerequisite concepts and quantities, and especially for confidence intervals and p-values, you should know **both**:

- how to compute them
- how to interpret them

## 3.3 Sta 108: linear regression models

- building models for Gaussian outcomes
  - multiple predictors
  - interactions
- [regression diagnostics](../chapters/linear-model-diagnostics.llms.md#sec-diagnose-LMs)
- fundamentals of R programming; e.g.:
  - Wickham et al. [\[1\]](#ref-r4ds)
  - Dalgaard [\[2\]](#ref-dalgaardintroductory)
- [RMarkdown or Quarto for formatting homework](https://r4ds.hadley.nz/quarto)
  - LaTeX for writing math in RMarkdown/Quarto

# 4 What we will cover in this course

- Linear (Gaussian) regression models (review and more details)

- Regression models for non-Gaussian outcomes

  - binary
  - count
  - time to event

- Statistical analysis using R

We will start where Epi 203 left off: with linear regression models.

The type of the outcome variable $Y$ largely determines which regression model we use ([Table 4.1](#tbl-outcome-types)).

> **NOTE:**
>
> | Outcome | Examples | Analysis |
> |----|----|----|
> | [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) | diseased/not; died/survived | [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) |
> | [count](https://morrison-lab.github.io/sds/data.html#def-count) | number of infections per month; number of follow-up visits per patient | Poisson regression |
> | time to event | time from exposure until disease onset; time from onset until recurrence; time from disease onset until disease progression; time from onset until death | survival analysis |
> | [ordered levels](https://morrison-lab.github.io/sds/data.html#def-ordinal-var)[^1] | pain level (0 to 10 scale); approval rating (0 to 5 stars) | ordinal regression |
>
> Table 4.1: Outcome types, examples, and the regression analyses that match them

# 5 The scientific method and models

As scientists, we attempt to answer factual questions about the world and universe in the past, present, and/or future. In this course, we follow the steps of the [scientific method](https://en.wikipedia.org/wiki/Scientific_method), with a statistical model standing in for the hypothesis:

- conceive a question
- propose a statistical model whose [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) or [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) would answer the question
- propose a study design that would provide data relevant to the model
- collect the data
- analyze the data:
  - [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the model’s parameters
  - quantify the uncertainty of those estimates
  - draw conclusions (“inference”)

Regression models are the family of models we use for these steps.

# 6 Motivations for regression models

> **NOTE:**
>
> **Exercise 6.1** Why do we need regression models?

> **NOTE:**
>
> *Solution 6.1*.
>
> - when there’s not enough data to analyze every subgroup of interest individually
>
> - especially when subgroups are defined using continuous predictors

## 6.1 Uses of regression models

Vittinghoff et al. [\[3, pp. 3–4\]](#ref-vittinghoff2e) identify three broad motivations for using multipredictor regression models:

> Multipredictor regression can be a powerful tool for addressing three important practical questions. … \[These\] include prediction, isolating the effect of a single predictor, and understanding multiple predictors.
>
> 1.  **Prediction**: “Multipredictor regression is a powerful and general tool for using multiple measured predictors to make useful predictions for future observations.”
>
> 2.  **Isolating the Effect of a Single Predictor**: “In settings where multiple, related predictors contribute to study outcomes, it will be important to consider multiple predictors even when a single predictor is of interest.” (e.g., to minimize confounding and support causal interpretation)
>
> 3.  **Understanding Multiple Predictors**: “Multipredictor regression can also be used when our aim is to identify multiple independent predictors of a study outcome — independent in the sense that they appear to have an effect over and above other measured variables.” (including mediation and interaction)

Kleinbaum et al. [\[4, pp. 41–42\]](#ref-kleinbaum2014applied) provide a more granular account of eight overlapping applications of regression analysis:

> In practice, a regression analysis is appropriate for several possibly overlapping situations, including the following:
>
> 1.  **Characterize the association**: “You want to characterize the relationship between the dependent and independent variables by determining the extent, direction, and strength of the association.”
>
> 2.  **Prediction**: “You seek a quantitative formula or equation to describe (e.g., predict) the dependent variable $Y$ as a function of the independent variables $X_1, X_2, \ldots, X_k$.”
>
> 3.  **Controlled description**: “You want to describe quantitatively or qualitatively the relationship between $X_1, X_2, \ldots, X_k$ and $Y$ but control for the effects of still other variables $X_{k+1}, X_{k+2}, \ldots, X_{k+p}$, which you believe have an important relationship with the dependent variable.”
>
> 4.  **Variable selection**: “You want to determine which of several independent variables are important and which are not for describing or predicting a dependent variable. You may want to control for other variables. You may also want to rank independent variables in their order of importance.”
>
> 5.  **Model selection**: “You want to determine the best mathematical model for describing the relationship between a dependent variable and one or more independent variables.”
>
> 6.  **Comparing regression relationships**: “You want to compare several derived regression relationships.” (e.g., whether a relationship between two variables differs across subgroups)
>
> 7.  **Interaction**: “You want to assess the interactive effects of two or more independent variables with regard to a dependent variable.”
>
> 8.  **Adjusted coefficient estimation**: “You want to obtain a valid and precise estimate of one or more regression coefficients from a larger set of regression coefficients in a given model.” (i.e., estimating the effect of one variable after adjusting for others)

### 6.1.1 Relating the two lists

The two lists use different levels of granularity to describe the same landscape of regression uses. Vittinghoff et al. [\[3\]](#ref-vittinghoff2e) provides three broad categories, while Kleinbaum et al. [\[4\]](#ref-kleinbaum2014applied) identifies eight more specific applications.

> **NOTE:**
>
> | Vittinghoff et al. [\[3\]](#ref-vittinghoff2e) category | Kleinbaum et al. [\[4\]](#ref-kleinbaum2014applied) application(s) |
> |----|----|
> | Prediction | Application 2 (prediction) |
> | Isolating the Effect of a Single Predictor | Application 8 (adjusted coefficient estimation) |
> | Understanding Multiple Predictors | Application 1 (characterize association), Application 3 (controlled description), Application 4 (variable selection), Application 5 (model selection), Application 6 (comparing regression relationships), Application 7 (interaction) |
>
> Table 6.1: Comparing the categorizations of [regression model](#def-regression-model) uses in Vittinghoff et al. [\[3, pp. 3–4\]](#ref-vittinghoff2e) and Kleinbaum et al. [\[4, pp. 41–42\]](#ref-kleinbaum2014applied)

Applications 6 and 7 are related but distinct: Application 6 asks whether a derived regression relationship (e.g., a coefficient or the overall model) differs across pre-defined groups, typically by comparing models fit separately for each group. Application 7 asks whether two predictors interact within a single model — that is, whether the effect of one predictor on the outcome depends on the value of another predictor. In that sense, Application 6 can be viewed as a special case of Application 7 where the grouping variable is the effect modifier.

The key conceptual distinction made by Vittinghoff et al. [\[3\]](#ref-vittinghoff2e) — but not explicitly highlighted by Kleinbaum et al. [\[4\]](#ref-kleinbaum2014applied) — is between **prediction** (forecasting future outcomes) and **[causal inference](../chapters/causal-inference.llms.md)** (estimating the effect of a specific predictor). This distinction has important implications for model building strategy: prediction models can include any variables that improve predictive accuracy, while causal inference requires careful consideration of [confounding](../chapters/causal-inference.llms.md#def-confounding-obs), [mediation](../chapters/causal-inference.llms.md#def-mediator), and the causal structure of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

### 6.1.2 Prediction, Inference, and Causal Inference

An analysis with a [regression model](#def-regression-model) can have one of three goals. [Table 6.2](#tbl-pred-inf-causal) compares the questions that they answer.

> **NOTE:**
>
> | Goal | Question | What the analysis must get right |
> |:---|:---|:---|
> | [Prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) | What will the [outcome](#def-outcome) be? | The [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) |
> | [Statistical inference](https://morrison-lab.github.io/sds/inference.html#def-inference) | How is the outcome associated with each [predictor](#def-predictors)? | The size of each association, and its uncertainty |
> | [Causal inference](#def-causal-inference) | What would the outcome be if we changed one [predictor](#def-predictors)? | The effect of the change |
>
> Table 6.2: Three goals of an analysis with a [regression model](#def-regression-model), and the question that each goal answers about an [outcome](#def-outcome)

The goal of **[prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction)** is to forecast an [outcome](#def-outcome) $Y$ for [new observations](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation), given their [predictors](#def-predictors) $X_1, \ldots, X_p$. We often treat the model as a “black box”: we care whether its predictions are accurate, not what form the model has [\[5, p. 17\]](#ref-james2021islr2e).

We want the [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) to be as small as possible. To make them smaller, we can include more predictors that help and combine them flexibly.

> **NOTE:**
>
> **Example 6.1 (Prediction: hospital readmission)**
>
> A clinical [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) model might identify the patients with the highest [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of returning to the hospital. It can use demographics, diagnoses, and laboratory values. None of these [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has to be a cause of the return.

**[Statistical inference](https://morrison-lab.github.io/sds/inference.html#def-inference)** also studies how $Y$ depends on $X_1, \ldots, X_p$, but its goal is to understand the association, not to forecast [outcomes](#def-outcome). It asks these questions [\[5, p. 19\]](#ref-james2021islr2e):

- Which [predictors](#def-predictors) are associated with the outcome?
- Is each association positive or negative?
- How large is each association?

Here we do not only try to make the uncertainty small. We also describe it, for example with [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> **Example 6.2 (Statistical inference: smoking and lung cancer)**
>
> A study that follows smokers and non-smokers might [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the association between smoking and the [incidence rate](../chapters/intro-to-survival-analysis.llms.md#def-incidence-rate) of lung cancer. A [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) would show how uncertain that [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is.

The third goal, [causal inference](#def-causal-inference), asks about a change that we make.

> **NOTE:**
>
> **Definition 6.1 (Causal inference)**
>
> **Causal inference** is the use of [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and assumptions to find out what would happen to an [outcome](#def-outcome) $Y$ if we *set* a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $X$ to a chosen value, rather than only [observing](https://morrison-lab.github.io/pds/random-variables.html#def-realization) it [\[3, Ch. 9\]](#ref-vittinghoff2e), [\[6\]](#ref-wikipedia_causal_inference).

> **NOTE:**
>
> **Example 6.3 (Causal inference: getting people to stop smoking)**
>
> Suppose that smokers have lung cancer more often than non-smokers in observational [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). [Causal inference](#def-causal-inference) asks whether fewer people would get lung cancer if fewer people smoked. The association alone does not answer this question. We also need assumptions about how the data came about.

An association between $X$ and $Y$ does not imply that changing $X$ would change $Y$.

Causal inference is also a kind of [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), about **[counterfactual](../chapters/causal-inference.llms.md#def-potential-outcomes)** worlds: it [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the [outcomes](#def-outcome) that would have happened under [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that people did not receive. The [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes) framework makes this idea precise [\[3, p. 332\]](#ref-vittinghoff2e), [\[7\]](#ref-neyman1923application), [\[8, pp. 688–701\]](#ref-rubin1974estimating):

- Each person has one potential outcome for each treatment, and it is not [random](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable). So their [individual causal effect](../chapters/causal-inference.llms.md#def-individual-causal-effect) is not random either.
- We are uncertain about that effect because we can [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization) only one potential outcome per person, and because the effect can vary from person to person.

Causal inference usually has to account for **[confounding](../chapters/causal-inference.llms.md#def-confounding-obs)**. In observational [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the people who receive a treatment are often unlike the people who do not, in ways that also affect the [outcome](#def-outcome). Then confounding can make an association misleading as an answer to a causal question.

To read more:

- James et al. [\[5, Ch. 2\]](#ref-james2021islr2e) introduces prediction and statistical inference.
- Vittinghoff et al. [\[3, Ch. 9\]](#ref-vittinghoff2e) and Hernán and Robins [\[9, Pt. I\]](#ref-hernan2020causal) cover causal inference for epidemiology.
- [The Causal Inference chapter](../chapters/causal-inference.llms.md) of these notes covers it in depth.

## 6.2 Example: Adelie penguins

[Figure 6.1](#fig-palmer-1) shows the body mass and bill length of Adelie penguins. Heavier penguins tend to have longer bills.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> library(plotly)
> library(dplyr)
> ggpenguins <-
>   palmerpenguins::penguins |>
>   dplyr::filter(species == "Adelie") |>
>   ggplot() +
>   aes(x = bill_length_mm, y = body_mass_g) +
>   geom_point(na.rm = TRUE) +
>   xlab("Bill length (mm)") +
>   ylab("Body mass (g)")
>
> print(ggpenguins)
> ```
>
> [![Scatterplot of body mass against bill length for Adelie penguins. Bill length runs from about 32 to 46 millimeters, and body mass from about 2,850 to 4,775 grams. The dots rise from left to right with a wide spread.](Intro-to-GLMs_files/figure-revealjs/palmer-scatter-1.png)](Intro-to-GLMs_files/figure-revealjs/palmer-scatter-1.png "Figure 6.1: Body mass and bill length of Adelie penguins that were measured in Antarctica [@palmerpenguins].")
>
> Figure 6.1: Body mass and bill length of Adelie penguins that were measured in Antarctica [\[10\]](#ref-palmerpenguins).

## 6.3 Linear regression

[Figure 6.2](#fig-palmer-2) adds a straight line, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggpenguins2 <-
>   ggpenguins +
>   stat_smooth(
>     method = "lm",
>     formula = y ~ x,
>     geom = "smooth",
>     na.rm = TRUE
>   )
>
> ggpenguins2 |> print()
> ```
>
> [![The scatterplot of body mass against bill length for Adelie penguins, with a straight line that rises from about 3,070 grams at a bill length of 32 millimeters to about 4,380 grams at 46 millimeters. A gray band around the line is narrowest in the middle.](Intro-to-GLMs_files/figure-revealjs/palmer-line-1.png)](Intro-to-GLMs_files/figure-revealjs/palmer-line-1.png "Figure 6.2: Body mass and bill length of Adelie penguins [@palmerpenguins], with a fitted straight line and its pointwise 95% confidence band.")
>
> Figure 6.2: Body mass and bill length of Adelie penguins [\[10\]](#ref-palmerpenguins), with a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) straight line and its pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.4 Curved regression lines

A regression line can also be curved. [Figure 6.3](#fig-palmer-3) uses the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of bill length in place of bill length. For the bill lengths in these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the curve is close to the straight line in [Figure 6.2](#fig-palmer-2).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggpenguins2 <- ggpenguins +
>   stat_smooth(
>     method = "lm",
>     formula = y ~ log(x),
>     geom = "smooth",
>     na.rm = TRUE
>   )
> ggpenguins2
> ```
>
> [![The scatterplot of body mass against bill length for Adelie penguins, with a curve that rises from about 3,020 grams at a bill length of 32 millimeters to about 4,330 grams at 46 millimeters. The curve bends down slightly and is close to a straight line.](Intro-to-GLMs_files/figure-revealjs/palmer-curve-1.png)](Intro-to-GLMs_files/figure-revealjs/palmer-curve-1.png "Figure 6.3: Body mass and bill length of Adelie penguins [@palmerpenguins], with the fitted regression curve that is linear in the logarithm of bill length and its pointwise 95% confidence band.")
>
> Figure 6.3: Body mass and bill length of Adelie penguins [\[10\]](#ref-palmerpenguins), with the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) regression curve that is linear in the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of bill length and its pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.5 Multiple regression

A regression can use more than one [predictor](#def-predictors). [Figure 6.4](#fig-palmer-4) uses bill length and species, and each species gets its own line.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggpenguins <-
>   palmerpenguins::penguins |>
>   ggplot(
>     aes(
>       x = bill_length_mm,
>       y = body_mass_g,
>       color = species
>     )
>   ) +
>   geom_point(na.rm = TRUE) +
>   stat_smooth(
>     method = "lm",
>     formula = y ~ x,
>     geom = "smooth",
>     na.rm = TRUE
>   ) +
>   labs(
>     x = "Bill length (mm)",
>     y = "Body mass (g)",
>     color = "Species"
>   )
> ggpenguins |> print()
> ```
>
> [![Scatterplot of body mass against bill length for three penguin species, each in its own color with its own rising straight line and gray band. Adelie penguins have the shortest bills. Gentoo penguins are the heaviest, and their line is well above the Chinstrap line at the same bill lengths.](Intro-to-GLMs_files/figure-revealjs/palmer-species-1.png)](Intro-to-GLMs_files/figure-revealjs/palmer-species-1.png "Figure 6.4: Body mass and bill length of three penguin species [@palmerpenguins], with a fitted straight line for each species and its pointwise 95% confidence band.")
>
> Figure 6.4: Body mass and bill length of three penguin species [\[10\]](#ref-palmerpenguins), with a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) straight line for each species and its pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.6 Modeling non-Gaussian outcomes

[Figure 6.5](#fig-beetles-mortality) shows an [outcome](#def-outcome) that a straight line fits badly: the share of beetles that died rises in an S shape with the dose, and cannot pass 100%.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(glmx)
> data(BeetleMortality)
> beetles <- BeetleMortality |>
>   mutate(
>     pct = died / n,
>     survived = n - died
>   )
>
> plot1 <-
>   beetles |>
>   ggplot(aes(x = 10^dose, y = pct)) +
>   geom_point(aes(size = n)) +
>   scale_x_log10(breaks = c(40, 50, 60, 70, 80, 100)) +
>   xlab("Dose of CS2 (mg/L)") +
>   ylab("Mortality rate (%)") +
>   scale_y_continuous(labels = scales::percent) +
>   scale_size(range = c(1, 2))
>
> print(plot1)
> ```
>
> [![Eight points of beetle mortality rate against dose, on a log-spaced axis. Mortality rises from 10% at 49 mg/L to 100% at 77 mg/L, and rises fastest between 57 and 65 mg/L.](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-1-1.png)](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-1-1.png "Figure 6.5: Mortality rates of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [@bliss1935beetles]. The dose column holds the base-10 logarithm of the dose in mg/L, and the models use this logarithm. The figures show the dose itself, in mg/L, on a log-spaced axis.")
>
> Figure 6.5: Mortality [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of adult flour beetles after five hours’ [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to gaseous carbon disulphide [\[11\]](#ref-bliss1935beetles). The `dose` column holds the base-10 logarithm of the dose in mg/L, and the models use this logarithm. The figures show the dose itself, in mg/L, on a log-spaced axis.

## 6.7 Why don’t we use linear regression?

In [Figure 6.6](#fig-beetles-plot1), the observed percentages follow an S shape around the straight line.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # one row for each beetle: outcome 1 for a death, 0 for a survival
> deaths <- beetles |>
>   tidyr::uncount(died, .remove = FALSE) |>
>   mutate(outcome = 1)
> survivals <- beetles |>
>   tidyr::uncount(survived, .remove = FALSE) |>
>   mutate(outcome = 0)
> beetles_long <- bind_rows(deaths, survivals) |>
>   arrange(dose, desc(outcome)) |>
>   as_tibble()
>
> # `dose` is log10 of the dose in mg/L, and the models use it as is;
> # the figures show the dose itself, in mg/L
> mg_per_l_grid <- seq(40, 100, by = 0.5)
> dose_grid <- tibble::tibble(mg_per_l = mg_per_l_grid) |>
>   mutate(dose = log10(mg_per_l))
>
> lm1 <- beetles_long |> lm(formula = outcome ~ dose)
> line_band <- lm1 |>
>   predict(newdata = dose_grid, interval = "confidence") |>
>   as_tibble() |>
>   bind_cols(dose_grid, model = "Straight line")
>
> # the "smooth" geom draws a fitted curve and its band from these columns
> band_aes <- aes(
>   x = mg_per_l, y = fit, ymin = lwr, ymax = upr,
>   colour = model, fill = model
> )
>
> # one color per model, the same in every figure
> model_colours <- c(
>   "Straight line" = "#D55E00",
>   "Log-transform dose" = "#0072B2",
>   "Logistic regression" = "#009E73"
> )
> colour_scales <- c("colour", "fill")
>
> plot2 <- plot1 +
>   stat_identity(band_aes, line_band, geom = "smooth", inherit.aes = FALSE) +
>   scale_colour_manual(values = model_colours, aesthetics = colour_scales) +
>   labs(colour = "Model", fill = "Model", size = "") +
>   theme(legend.box = "vertical")
>
> study_doses <- c(49, 77)
> shown_risks <- c(0, 1.1)
> plot2 + coord_cartesian(xlim = study_doses, ylim = shown_risks)
> ```
>
> [![Percent of beetles that died against dose, for doses of 49 to 77 mg/L, with a rising straight line and a narrow shaded band around it. The eight points follow an S shape around the line: above it at the lowest dose, below it at the third and fourth doses, above it at the fifth to seventh doses, and below it at the highest dose, where the line is above 100%.](Intro-to-GLMs_files/figure-revealjs/beetles-straight-line-1.png)](Intro-to-GLMs_files/figure-revealjs/beetles-straight-line-1.png "Figure 6.6: Straight-line model for the mortality of adult flour beetles after five hours’ exposure to gaseous carbon disulphide [@bliss1935beetles], with a pointwise 95% confidence band.")
>
> Figure 6.6: Straight-line model for the mortality of adult flour beetles after five hours’ [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to gaseous carbon disulphide [\[11\]](#ref-bliss1935beetles), with a pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.8 Zoom out

In [Figure 6.7](#fig-beetles2), the line is below 0% at low doses and above 100% at high doses.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot2
> ```
>
> [![The same straight line and band, drawn for doses of 40 to 100 mg/L. At 40 mg/L the whole band is below 0%, near minus 40%. At 100 mg/L the whole band is above 100%, near 170%.](Intro-to-GLMs_files/figure-revealjs/beetles-zoom-out-1.png)](Intro-to-GLMs_files/figure-revealjs/beetles-zoom-out-1.png "Figure 6.7: The straight-line model of beetle mortality [@bliss1935beetles] in Figure 6.6, drawn for doses from 40 to 100 mg/L, with its pointwise 95% confidence band.")
>
> Figure 6.7: The straight-line model of beetle mortality [\[11\]](#ref-bliss1935beetles) in [Figure 6.6](#fig-beetles-plot1), drawn for doses from 40 to 100 mg/L, with its pointwise 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.9 log transformation of dose?

The straight line already uses the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of the dose. Taking the logarithm a second time barely changes the curve in [Figure 6.8](#fig-beetles3), and both curves still go below 0% and above 100%.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> lm2 <- beetles_long |> lm(formula = outcome ~ log(dose))
> log_dose_band <- lm2 |>
>   predict(newdata = dose_grid, interval = "confidence") |>
>   as_tibble() |>
>   bind_cols(dose_grid, model = "Log-transform dose")
>
> plot3 <- plot2 +
>   stat_identity(band_aes, log_dose_band, geom = "smooth", inherit.aes = FALSE)
> plot3
> ```
>
> [![Two fitted curves with shaded bands for doses of 40 to 100 mg/L. The curve for the log-transformed dose lies almost on top of the straight line, and both bands leave the range from 0% to 100% at both ends.](Intro-to-GLMs_files/figure-revealjs/beetles-log-dose-1.png)](Intro-to-GLMs_files/figure-revealjs/beetles-log-dose-1.png "Figure 6.8: Models of beetle mortality [@bliss1935beetles] that are linear in the dose variable, which is already a base-10 logarithm, and in the natural logarithm of that variable, with pointwise 95% confidence bands.")
>
> Figure 6.8: Models of beetle mortality [\[11\]](#ref-bliss1935beetles) that are linear in the `dose` variable, which is already a base-10 [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm), and in the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of that variable, with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 6.10 Logistic regression

The curve that this section adds in [Figure 6.9](#fig-beetles4b) follows the S shape, and its band stays between 0% and 100%.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_glm_grouped <- beetles |>
>   glm(formula = cbind(died, survived) ~ dose, family = "binomial")
> stopifnot(beetles_glm_grouped$converged)
>
> # the interval is computed on the log-odds scale,
> # and plogis() converts its limits to probabilities
> logistic_link <- beetles_glm_grouped |>
>   predict(newdata = dose_grid, type = "link", se.fit = TRUE)
> logistic_band <- dose_grid |>
>   mutate(
>     model = "Logistic regression",
>     fit = plogis(logistic_link$fit),
>     lwr = plogis(logistic_link$fit - qnorm(0.975) * logistic_link$se.fit),
>     upr = plogis(logistic_link$fit + qnorm(0.975) * logistic_link$se.fit)
>   )
>
> plot4 <- plot3 +
>   stat_identity(band_aes, logistic_band, geom = "smooth", inherit.aes = FALSE)
> plot4
> ```
>
> [![The two nearly straight curves of the linear models, and an S-shaped logistic regression curve, each with a shaded band. The logistic curve starts near 0% at 40 mg/L, rises steeply between 50 and 70 mg/L, and levels off near 100%. Its band stays between 0% and 100%, and narrows to almost nothing at both ends.](Intro-to-GLMs_files/figure-revealjs/beetles-logistic-1.png)](Intro-to-GLMs_files/figure-revealjs/beetles-logistic-1.png "Figure 6.9: S-shaped model of beetle mortality [@bliss1935beetles] beside the two linear models from Figure 6.8, with pointwise 95% confidence bands.")
>
> Figure 6.9: S-shaped model of beetle mortality [\[11\]](#ref-bliss1935beetles) beside the two linear models from [Figure 6.8](#fig-beetles3), with pointwise 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

# 7 Structure of regression models

> **NOTE:**
>
> **Exercise 7.1** What is a regression model?

> **NOTE:**
>
> **Definition 7.1 (Regression model)**
>
> A **regression model** is a model for the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of one [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), denoted $Y$, given the values of other variables, denoted $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ [\[12\]](#ref-wikipedia_regression_analysis):
>
> $${{\Pr\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\right)\mathclose{}}}
> \tag{7.1}$$

> **NOTE:**
>
> **Example 7.1 (Body mass given bill length)**
>
> Let $Y$ be the body mass of an Adelie penguin in grams, and let $X$ be its bill length in millimeters. One [regression model](#def-regression-model) says that among penguins with bill length $x$, body mass has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) whose [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is on a straight line in $x$. [Figure 6.2](#fig-palmer-2) shows that line, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> A model for the body mass of all Adelie penguins together is not a regression model, because it does not condition on another variable.

> **NOTE:**
>
> **Exercise 7.2 (Names for the variables)** What are some of the names used for the variables $Y$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ in a [regression model](#def-regression-model) ${{\Pr\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\right)\mathclose{}}}$?

> **NOTE:**
>
> **Definition 7.2 (Outcome (response variable, regressand, predicted variable, explained variable, experimental variable, output variable, dependent variable, endogenous variable, target, label))**
>
> The **outcome variable** in a regression model is the variable whose [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is being described. It is the variable on the left-hand side of the “\|” (“pipe”) symbol.
>
> It is also called the **response variable**, **regressand**, **predicted variable**, **explained variable**, **experimental variable**, **output variable**, **dependent variable**, **endogenous variable**, **target**, or **label**, and is typically denoted $Y$.

> **NOTE:**
>
> **Definition 7.3 (Outcome event)**
>
> An **outcome event** is something that can happen to a person (or to another unit) during a study, such as a diagnosis, an injury, or a death, and whose occurrence, number, or timing we record in an [outcome variable](#def-outcome) [\[13\]](#ref-wiktionary_outcome), [\[14\]](#ref-wiktionary_event).

> **NOTE:**
>
> **Example 7.2 (Three outcome variables from one outcome event)**
>
> Show R code
>
> ``` downlit
> wcgs_events <- readRDS(here::here("inst/extdata/wcgs.rds"))
> n_chd <- sum(wcgs_events$chd69 == "Yes")
> table(wcgs_events$chd69)
> #> 
> #>   No  Yes 
> #> 2897  257
> ```
>
> The Western Collaborative Group Study followed 3,154 men for coronary heart disease (CHD) [\[15\]](#ref-rosenman1975coronary). The [outcome event](#def-outcome-event) is the first appearance of CHD, such as a heart attack. It happened to 257 of the men during the study.
>
> The study’s [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) records this one [event](#def-outcome-event) in three [outcome variables](#def-outcome):
>
> - `chd69`, a [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var): whether the event happened
> - `typchd69`, a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var): which type of event happened, if any
> - `time169`, a number of days: the time until the event, or until the end of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) for a man without one
>
> [Table 7.1](#tbl-outcome-event-wcgs) shows three of the men. The method that we need depends on which outcome variable we choose. For instance, we could use:
>
> - [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) for `chd69`
> - [survival analysis](../chapters/intro-to-survival-analysis.llms.md) for `time169`, with `chd69` to say whether each time ends in an event
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_events |>
> >   dplyr::filter(typchd69 %in% c("None", "infdeath", "angina")) |>
> >   dplyr::slice_head(n = 1, by = typchd69) |>
> >   dplyr::mutate(
> >     typchd69 = dplyr::case_when(
> >       typchd69 == "None" ~ "none",
> >       typchd69 == "infdeath" ~ "heart attack or CHD death",
> >       typchd69 == "angina" ~ "angina"
> >     )
> >   ) |>
> >   dplyr::select(id, chd69, typchd69, time169) |>
> >   knitr::kable()
> > ```
> >
> > |    id | chd69 | typchd69                  | time169 |
> > |------:|:------|:--------------------------|--------:|
> > |  2343 | No    | none                      |    1367 |
> > | 12191 | Yes   | heart attack or CHD death |    2550 |
> > |  2014 | Yes   | angina                    |    1528 |
> >
> > Table 7.1: Three [outcome variables](#def-outcome) that record one [outcome event](#def-outcome-event), CHD, for three men in the Western Collaborative Group Study.

> **NOTE:**
>
> **Example 7.3 (An outcome variable with no outcome event (counterexample))**
>
> In a study of birthweight, the [outcome variable](#def-outcome) is the weight of each baby in grams. This variable records how heavy a baby is, not whether, how often, or when something happened, so the study has no [outcome event](#def-outcome-event).
>
> We could make one by choosing a cutoff, such as 2,500 grams. Being born below that weight is an outcome event, and the [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var) that records it is a second outcome variable.

> **NOTE:**
>
> *Remark 7.1* (“Outcome” can mean the variable or the event).
>
> An [outcome event](#def-outcome-event) happens to a person. An [outcome variable](#def-outcome) takes a value for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) records those values. People use “outcome” alone for both:
>
> - “The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of the outcome” refers to the [event](#def-outcome-event), because a risk is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that something happens.
> - “The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the outcome” refers to the variable, because only a numeric variable has a mean.
>
> If an [outcome variable](#def-outcome) $Y$ is a [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var), coded 1 for people who have the event during the study and 0 for everyone else, the two phrases describe the same number. The [mean of the variable is the risk of the event](https://morrison-lab.github.io/pds/expectation.html#thm-bernoulli-mean) over the time that the study covers: ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = {\Pr\mathopen{}\left(Y= 1\right)\mathclose{}}$.
>
> When you read “outcome” alone, use the sentence around it to decide which one it refers to: a “rare outcome” is an event, and an “outcome of 2,500 grams” is a value of a variable. In probability, the word has a third meaning: [one way that a random procedure can end](https://morrison-lab.github.io/pds/probability-basics.html#def-experiment-outcome).

> **NOTE:**
>
> **Definition 7.4 (Predictors (regressors, covariates, independent variables, explanatory variables, risk factors, exposure variables, input variables, exogenous variables, candidate variables, carriers, manipulated variables, features))**
>
> The **predictor variables** in a [regression model](#def-regression-model) are the conditioning variables defining [subpopulations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) among which the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [outcome](#def-outcome) might vary [\[16\]](#ref-wiktionary_predictor_variable), [\[17\]](#ref-wikipedia_dependent_independent_variables). They are the variables on the right-hand side of the “\|” (“pipe”) symbol.
>
> Predictors are also called **regressors**, **covariates**, **independent variables**, **explanatory variables**, **risk factors**, **exposure variables**, **input variables**, **exogenous variables**, **candidate variables**, **carriers**, **manipulated variables**, or **features** and are typically denoted $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$. [^2] The names *candidate variables* and *carriers* are from Dunn and Smyth [\[18\]](#ref-dunn2018generalized).

> **NOTE:**
>
> **Example 7.4 (Predictors of coronary heart disease)**
>
> Investigators in the [Western Collaborative Group Study](#exm-outcome-event-wcgs) recorded each man’s behavior pattern (`dibpat`), age (`age`), and cholesterol level (`chol`) at the start of the study, and whether he later had coronary heart disease (`chd69`) [\[15\]](#ref-rosenman1975coronary).
>
> - In a [regression model](#def-regression-model) for `chd69` given `dibpat`, `age`, and `chol`, the [outcome](#def-outcome) $Y$ is `chd69`. The [predictors](#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ are `dibpat`, `age`, and `chol`. One [subpopulation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) is the men aged 50 with a Type A behavior pattern and a cholesterol level of 200 mg/dL.
> - In a regression model for `chol` given `age`, the outcome is `chol`, and the only predictor is `age`.
>
> The variable `chol` is a predictor in the first model and the outcome in the second: the model gives a variable its role, not the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> | $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ | $Y$ | usual context |
> |----|----|----|
> | input | output |  |
> | independent | dependent |  |
> | predictor | predicted or response |  |
> | explanatory | explained |  |
> | exogenous | endogenous | econometrics |
> | manipulated | measured | randomized controlled experiments |
> | exposure | outcome | epidemiology |
> | feature | label or target | machine learning |
>
> Table 7.2: Common pairings of names for the variables $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ and $Y$ in a [regression model](#def-regression-model) ${{\Pr\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\right)\mathclose{}}}$, adapted from Wikipedia contributors [\[17\]](#ref-wikipedia_dependent_independent_variables)

> **NOTE:**
>
> **Exercise 7.3** What is the general structure of a generalized linear model?

> **NOTE:**
>
> *Solution 7.1*. Generalized linear models have three components:
>
> 1.  The **[outcome distribution](#def-outcome-distribution)** family, [conditional on](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) the [covariates](#def-predictors): ${{\mathbb{p}\mathopen{}\left(y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$, with mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$
>
> 2.  The **[link function](#def-link-function)**: ${g\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
>
> 3.  The **[linear component](#def-linear-predictor)**: $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$
>
> &nbsp;
>
> 1.  The **outcome distribution** family (a.k.a. the **[random component](#def-outcome-distribution)** of the model), [conditional on](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) the [covariates](#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> - [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) (normal)
> - [Binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial)
> - [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson)
> - [Exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential)
> - [Gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma)
> - [Negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb), when its [overdispersion parameter](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) is known
>
> 2.  The **linear component** (a.k.a. the *[linear predictor](#def-linear-predictor)* or *linear functional form*) describing how the [covariates](#def-predictors) combine to define [subpopulations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $$\begin{aligned}
> \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(linear component)}
> \\
> &= \beta_0 + \beta_1 x_1 + \cdots + \beta_p x_p
> && \text{(write out the sum)}
> \end{aligned}
> \tag{7.2}$$
>
> 3.  The **link function** relating the outcome distribution to the linear component, typically through the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation-function) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$:
>
> - identity: $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
> - [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn): ${\operatorname{log}\mathopen{}\left\{\frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{1-\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}\right\}\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
> - [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log): ${\operatorname{log}\mathopen{}\left\{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
> - inverse: ${\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}^{-1} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
> - [complementary log-log link](#def-cloglog-link): ${\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{1-\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}\right\}\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$
>
> Later in this chapter, [Figure 10.1](#fig-glm-links) draws the inverses of these [links](#def-link-function) and of the `probit`, `cauchit`, `sqrt`, and `1/mu^2` links.
>
> Components 2 and 3 together are sometimes called the **systematic component** of the model (for example, in Dunn and Smyth [\[18\]](#ref-dunn2018generalized)).

> **NOTE:**
>
> **Definition 7.5 (Linear predictor (linear component))** Consider a [regression model](#def-regression-model) with [covariates](#def-predictors) $x_1, \ldots, x_p$ and coefficients $\beta_0, \beta_1, \ldots, \beta_p$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\stackrel{\text{def}}{=}{(1, x_1, \ldots, x_p)}^{\top}$ be the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), with a leading 1 for the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **linear predictor** (also called the **linear component**) is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the numbers in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [\[18, Ch. 5\]](#ref-dunn2018generalized), [\[19\]](#ref-wikipedia_linear_predictor_function), [\[20, p. 36\]](#ref-dobson4e):
>
> $$\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\beta_0 + \beta_1 x_1 + \cdots + \beta_p x_p
> \tag{7.3}$$

> **NOTE:**
>
> **Example 7.5 (Computing a linear predictor)** Suppose a [regression model](#def-regression-model) has one [covariate](#def-predictors), dose $x$, with [coefficients](#def-linear-predictor) $\beta_0 = -60$ and $\beta_1 = 34$. At dose $x= 1.8$:
>
> $$\begin{aligned}
> \eta(1.8)
> &= \beta_0 + \beta_1 \cdot 1.8
> && \text{(definition of } \eta\text{, with } p = 1\text{)}
> \\ &= -60 + 34 \cdot 1.8
> && \text{(substitute the coefficients)}
> \\ &= -60 + 61.2
> && \text{(multiply)}
> \\ &= 1.2
> && \text{(add)}
> \end{aligned}
> \tag{7.4}$$
>
> [Figure 7.1](#fig-linear-predictor-dose) shows this [linear predictor](#def-linear-predictor) as the dose rises.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dose_values <- c(1.69, 1.8, 1.88)
> > doses <- tibble::tibble(dose = dose_values) |>
> >   dplyr::mutate(eta = -60 + 34 * dose)
> >
> > dose_of_interest <- doses |>
> >   dplyr::filter(dose == 1.8)
> >
> > doses |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = dose, y = eta) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = dose_of_interest, size = 3) +
> >   ggplot2::labs(x = "Dose", y = "Linear predictor")
> > ```
> >
> > [![A straight line rising from about -2.5 at dose 1.69 to about 4 at dose 1.88, with a point at dose 1.8 and height 1.2.](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-2-1.png)](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 7.1: The linear predictor with coefficients \beta_0 = -60 and \beta_1 = 34. The point marks dose 1.8, where the linear predictor is 1.2.")
> >
> > Figure 7.1: The [linear predictor](#def-linear-predictor) with [coefficients](#def-linear-predictor) $\beta_0 = -60$ and $\beta_1 = 34$. The [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) marks dose 1.8, where the linear predictor is 1.2.

> **NOTE:**
>
> **Theorem 7.1 (The linear predictor is a product of two vectors)** Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\stackrel{\text{def}}{=}{(1, x_1, \ldots, x_p)}^{\top}$ be a [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\stackrel{\text{def}}{=}{(\beta_0, \beta_1, \ldots, \beta_p)}^{\top}$ be the [column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [coefficients](#def-linear-predictor). Then the [linear predictor](#def-linear-predictor) is the product of the [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}$ and the [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}}_{1 \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(p+1) \times 1}
> \tag{7.5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> &= 1 \cdot \beta_0 + x_1 \beta_1 + \cdots + x_p \beta_p
> && \text{(row times column)}
> \\ &= \beta_0 + \beta_1 x_1 + \cdots + \beta_p x_p
> && \text{(reorder each product)}
> \\ &= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> && \text{(definition of the linear predictor)}
> \end{aligned}
> \tag{7.6}$$

> **NOTE:**
>
> **Example 7.6 (The same linear predictor as a product)**
>
> In [Example 7.5](#exm-linear-predictor), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1.8)}^{\top}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(-60, 34)}^{\top}$. By [Theorem 7.1](#thm-linear-predictor-product):
>
> $$\begin{aligned}
> \eta(1.8)
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(product form)}
> \\ &= 1 \cdot (-60) + 1.8 \cdot 34
> && \text{(row times column)}
> \\ &= -60 + 61.2
> && \text{(multiply)}
> \\ &= 1.2
> && \text{(add)}
> \end{aligned}
> \tag{7.7}$$

> **NOTE:**
>
> *Remark 7.2* (Linear in the coefficients, not in the covariates). The [linear predictor](#def-linear-predictor) must be linear in the [**coefficients**](#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. It need not be linear in the original [covariates](#def-predictors), because each $x_j$ can itself be a transformation of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), such as ${\operatorname{log}\mathopen{}\left\{\text{dose}\right\}\mathclose{}}$, $\text{age}^2$, or a product of two covariates.

> **NOTE:**
>
> **Example 7.7 (A linear predictor with transformed covariates)**
>
> The [regression model](#def-regression-model) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \beta_0 + \beta_1 {\operatorname{log}\mathopen{}\left\{x\right\}\mathclose{}} + \beta_2 x^2$ has a [linear predictor](#def-linear-predictor) with [covariates](#def-predictors) $x_1 \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{x\right\}\mathclose{}}$ and $x_2 \stackrel{\text{def}}{=}x^2$: it is a weighted sum of covariates with weights $\beta_0, \beta_1, \beta_2$.

> **NOTE:**
>
> **Example 7.8 (A function that is not a linear predictor)**
>
> The function $\eta(x) = \beta_0 + x^{\beta_1}$ is not a [linear predictor](#def-linear-predictor), because $\beta_1$ enters as an exponent rather than as a multiplier of a [covariate](#def-predictors). For example, at $x= 2$, increasing $\beta_1$ from 1 to 2 changes $x^{\beta_1}$ from $2$ to $4$, an increase of 2, but increasing $\beta_1$ from 2 to 3 changes $x^{\beta_1}$ from $4$ to $8$, an increase of 4. A linear function of $\beta_1$ would change by the same amount for each equal step in $\beta_1$.

> **NOTE:**
>
> **Definition 7.6 (Link function)**
>
> Consider a [regression model](#def-regression-model) with [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. Let $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$ be the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [outcome](#def-outcome). A **[link function](https://morrison-lab.github.io/sds/exponential-families.html#def-link-function)** is a monotone, [differentiable function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-differentiable) that takes this conditional mean to the linear predictor [\[18, Ch. 5\]](#ref-dunn2018generalized), [\[20, p. 57\]](#ref-dobson4e), [\[21\]](#ref-wikipedia_link_function). It is denoted $g$:
>
> $${g\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> \tag{7.8}$$

> **NOTE:**
>
> **Definition 7.7 (Inverse link, inverse link function)** Let $g$ be a [link function](#def-link-function) that is strictly monotone on the set of possible [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation). The **inverse link** (also called the **inverse link function**) is the [inverse function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) of $g$ [\[22\]](#ref-wiktionary_inverse), [\[23\]](#ref-wiktionary_link). It is denoted ${g^{-1}}$, and it takes the [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ back to the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$:
>
> $$\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{g^{-1}}\mathopen{}\left(\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}
> \tag{7.9}$$

> **NOTE:**
>
> **Example 7.9 (Logit and log links)** Take the [linear predictor](#def-linear-predictor) value $\eta= 1.2$ from [Example 7.5](#exm-linear-predictor).
>
> The [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) is a [link function](#def-link-function) for a [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ between 0 and 1:
>
> $$\begin{aligned}
> {g\mathopen{}\left(\mu\right)\mathclose{}} &= {\operatorname{logit}\mathopen{}\left\{\mu\right\}\mathclose{}}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{\mu}{1-\mu}\right\}\mathclose{}}
> \end{aligned}
> \tag{7.10}$$
>
> Its [inverse link](#def-inverse-link) is the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit):
>
> $$\begin{aligned}
> {{g^{-1}}\mathopen{}\left(\eta\right)\mathclose{}} &= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> \\ &= \frac{1}{1 + \text{e}^{-\eta}}
> \end{aligned}
> \tag{7.11}$$
>
> By [Equation 7.11](#eq-exm-inverse-logit-link), the mean is:
>
> $$\begin{aligned}
> \mu
> &= {{g^{-1}}\mathopen{}\left(1.2\right)\mathclose{}}
> && \text{(apply the inverse link function)}
> \\ &= \frac{1}{1 + \text{e}^{-1.2}}
> && \text{(substitute 1.2 for } \eta\text{)}
> \\ &\approx \frac{1}{1 + 0.3012}
> && \text{(evaluate } \text{e}^{-1.2}\text{)}
> \\ &= \frac{1}{1.3012}
> && \text{(add)}
> \\ &\approx 0.7685
> && \text{(divide)}
> \end{aligned}
> \tag{7.12}$$
>
> Applying [Equation 7.10](#eq-exm-logit-link) to the mean in [Equation 7.12](#eq-exm-logit-link-mean) recovers the linear predictor. First find the mean divided by one minus the mean:
>
> $$\begin{aligned}
> \frac{\mu}{1-\mu}
> &= \frac{1/(1 + \text{e}^{-1.2})}{\text{e}^{-1.2}/(1 + \text{e}^{-1.2})}
> && \text{(since } 1 - \mu= \text{e}^{-1.2}/(1 + \text{e}^{-1.2})\text{)}
> \\ &= \frac{1}{\text{e}^{-1.2}}
> && \text{(multiply top and bottom by } 1 + \text{e}^{-1.2} \text{)}
> \\ &= \text{e}^{1.2}
> && \text{(reciprocal of an exponential)}
> \end{aligned}
> \tag{7.13}$$
>
> Then take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) in [Equation 7.13](#eq-exm-logit-link-ratio):
>
> $$\begin{aligned}
> {g\mathopen{}\left(\mu\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\text{e}^{1.2}\right\}\mathclose{}}
> && \text{(take the logarithm of the ratio)}
> \\ &= 1.2
> && \text{(the logarithm inverts the exponential function)}
> \end{aligned}
> \tag{7.14}$$
>
> With the [log link](#def-link-function) ${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$ instead, the inverse link is ${{g^{-1}}\mathopen{}\left(\eta\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$. The same linear predictor then gives the mean $\text{e}^{1.2} \approx 3.320$.
>
> [Figure 7.2](#fig-exm-inverse-links) draws both inverse links.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > link_eta <- seq(-3, 3, by = 0.1)
> > link_means <- dplyr::bind_rows(
> >   Logit = tibble::tibble(eta = link_eta) |>
> >     dplyr::mutate(mean = plogis(eta)),
> >   Log = tibble::tibble(eta = link_eta) |>
> >     dplyr::mutate(mean = exp(eta)),
> >   .id = "link"
> > )
> > link_points <- link_means |>
> >   dplyr::filter(abs(eta - 1.2) < 0.005)
> >
> > ggplot2::ggplot(link_means) +
> >   ggplot2::aes(x = eta, y = mean) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = link_points, size = 3) +
> >   ggplot2::facet_wrap("link", scales = "free_y") +
> >   ggplot2::labs(x = "Linear predictor", y = "Mean of the outcome")
> > ```
> >
> > [![Two panels of the mean against the linear predictor from -3 to 3. Left, with the log link, an exponential curve rises to about 20, with a point at linear predictor 1.2 and mean 3.32. Right, with the logit link, an S-shaped curve stays between 0 and 1, with a point at linear predictor 1.2 and mean 0.77.](Intro-to-GLMs_files/figure-revealjs/exm-inverse-links-1.png)](Intro-to-GLMs_files/figure-revealjs/exm-inverse-links-1.png "Figure 7.2: Inverse links of the log link (left) and the logit link (right). The points mark the linear predictor value 1.2.")
> >
> > Figure 7.2: [Inverse links](#def-inverse-link) of the [log link](#def-link-function) (left) and the [logit link](#def-link-function) (right). The [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) mark the [linear predictor](#def-linear-predictor) value 1.2.

> **NOTE:**
>
> **Example 7.10 (A function that is not a link function)** Suppose that the [outcome](#def-outcome) is [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), so its [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ can be any [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers). The [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) function ${g\mathopen{}\left(\mu\right)\mathclose{}} = \mu^2$ is then not a [link function](#def-link-function), because it is not monotone: it falls for negative values of $\mu$ and rises for positive values.
>
> Both $\mu= -1$ and $\mu= 1$ have the square 1. A [linear predictor](#def-linear-predictor) value of 1 therefore does not determine the mean, and the square function has no [inverse link](#def-inverse-link). [Figure 7.3](#fig-not-link-function) marks these two values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > square_mean <- seq(-2, 2, by = 0.05)
> > square_values <- tibble::tibble(mean = square_mean, square = square_mean^2)
> > square_points <- tibble::tribble(
> >   ~mean, ~square,
> >   -1, 1,
> >   1, 1
> > )
> >
> > ggplot2::ggplot(square_values) +
> >   ggplot2::aes(x = mean, y = square) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_hline(yintercept = 1, linetype = "dashed") +
> >   ggplot2::geom_point(data = square_points, size = 3) +
> >   ggplot2::labs(x = "Mean of the outcome", y = "Square of the mean")
> > ```
> >
> > [![A U-shaped curve of the square of the mean, for means from -2 to 2. A dashed horizontal line at height 1 crosses the curve at two points, where the mean is -1 and 1.](Intro-to-GLMs_files/figure-revealjs/not-link-function-1.png)](Intro-to-GLMs_files/figure-revealjs/not-link-function-1.png "Figure 7.3: The square of the mean. The points mark the two values of the mean whose square is 1.")
> >
> > Figure 7.3: The [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation). The [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) mark the two values of the mean whose square is 1.

> **NOTE:**
>
> **Definition 7.8 (Complementary log-log link, cloglog link)**
>
> The **complementary log-log link** (also called the **cloglog link**) is a [link function](#def-link-function) for a [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ between 0 and 1. It takes the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $1 - \mu$, changes the sign, and takes the logarithm again [\[18, p. 336\]](#ref-dunn2018generalized), [\[20, p. 153\]](#ref-dobson4e):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{1 - \mu\right\}\mathclose{}}\right\}\mathclose{}}
> \tag{7.15}$$

> **NOTE:**
>
> **Example 7.11 (A complementary log-log link for the flour beetles)** By [Equation 7.15](#eq-cloglog-link), a [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of 0.5 has this [linear predictor](#def-linear-predictor):
>
> $$\begin{aligned}
> {g\mathopen{}\left(0.5\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{1 - 0.5\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(substitute 0.5 for } \mu\text{)}
> \\ &= {\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(subtract)}
> \\ &\approx {\operatorname{log}\mathopen{}\left\{0.6931\right\}\mathclose{}}
> && \text{(evaluate the inner logarithm)}
> \\ &\approx -0.367
> && \text{(evaluate the outer logarithm)}
> \end{aligned}
> \tag{7.16}$$
>
> The [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn) gives the same mean a linear predictor of 0.
>
> We fit the flour beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in [Figure 6.5](#fig-beetles-mortality) with each of the two [links](#def-link-function):
>
> Show R code
>
> ``` downlit
> beetles_logit_link <- glm(
>   formula = cbind(died, survived) ~ dose,
>   family = "binomial",
>   data = beetles
> )
> cloglog_link <- binomial(link = "cloglog")
> beetles_cloglog_link <- update(beetles_logit_link, family = cloglog_link)
> stopifnot(beetles_logit_link$converged, beetles_cloglog_link$converged)
> logit_deviance <- deviance(beetles_logit_link)
> cloglog_deviance <- deviance(beetles_cloglog_link)
> c(logit = logit_deviance, cloglog = cloglog_deviance)
> #>    logit  cloglog 
> #> 11.23223  3.44644
> ```
>
> The [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) is smaller with the [complementary log-log link](#def-cloglog-link), so that link fits these data better. [Figure 7.4](#fig-exm-cloglog-link) shows the two curves.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dose_ends <- range(beetles$dose)
> > link_doses <- seq(dose_ends[1], dose_ends[2], length.out = 200)
> > link_grid <- tibble::tibble(dose = link_doses)
> > link_curves <- dplyr::bind_rows(
> >   Logit = link_grid |>
> >     dplyr::mutate(
> >       mean = predict(beetles_logit_link, link_grid, type = "response")
> >     ),
> >   `Complementary log-log` = link_grid |>
> >     dplyr::mutate(
> >       mean = predict(beetles_cloglog_link, link_grid, type = "response")
> >     ),
> >   .id = "Link"
> > )
> > ggplot2::ggplot(link_curves) +
> >   ggplot2::aes(x = 10^dose, y = mean) +
> >   ggplot2::geom_line(ggplot2::aes(colour = Link, linetype = Link)) +
> >   ggplot2::geom_point(ggplot2::aes(y = pct), data = beetles) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::scale_y_continuous(labels = scales::percent) +
> >   ggplot2::labs(x = "Dose of CS2 (mg/L)", y = "Mortality rate (%)")
> > ```
> >
> > [![Beetle mortality against dose from 49 to 77 mg/L, with two S-shaped curves. The complementary log-log curve is higher than the logit curve below 55 mg/L, lower from there to 67 mg/L, and higher again at the highest doses, where it is closer to the dots.](Intro-to-GLMs_files/figure-revealjs/exm-cloglog-link-curves-1.png)](Intro-to-GLMs_files/figure-revealjs/exm-cloglog-link-curves-1.png "Figure 7.4: Mortality rates of the flour beetles (dots), with the fitted curves for two link functions. ")
> >
> > Figure 7.4: Mortality [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of the flour beetles (dots), with the [fitted curves](../chapters/Linear-models-overview.llms.md#def-fitted-value) for two [link functions](#def-link-function).

> **NOTE:**
>
> **Definition 7.9 (Outcome distribution, random component)**
>
> In a [regression model](#def-regression-model), the **outcome distribution** (also called the **random component**) is the family of [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that the model allows for the [outcome](#def-outcome) $Y$ given the [covariates](#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [\[18, Ch. 5\]](#ref-dunn2018generalized), [\[20, p. 57\]](#ref-dobson4e), [\[24\]](#ref-wikipedia_generalized_linear_model). Examples are the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), and [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) families. Each distribution has a [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$.

> **NOTE:**
>
> **Example 7.12 (Binomial outcome distribution for a group of beetles)** Ten beetles are exposed to the same dose, $x= 1.8$. Let the [outcome](#def-outcome) $Y$ be the number that die. A model with a [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) [outcome distribution](#def-outcome-distribution) gives each beetle the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death, ${\pi\mathopen{}\left(x\right)\mathclose{}}$:
>
> $$Y\mid X= x\ \sim \ {\operatorname{Bin}\mathopen{}\left(10, {\pi\mathopen{}\left(x\right)\mathclose{}}\right)\mathclose{}}
> \tag{7.17}$$
>
> [Example 7.9](#exm-link-function) gives ${\pi\mathopen{}\left(1.8\right)\mathclose{}} \approx 0.7685$. [Figure 7.5](#fig-outcome-distribution-beetles) shows the [binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) with this probability.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > prob_death <- plogis(1.2)
> >
> > tibble::tibble(deaths = 0:10) |>
> >   dplyr::mutate(probability = dbinom(deaths, size = 10, prob = prob_death)) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = deaths, y = probability) +
> >   ggplot2::geom_col() +
> >   ggplot2::scale_x_continuous(breaks = 0:10) +
> >   ggplot2::labs(x = "Deaths", y = "Probability")
> > ```
> >
> > [![Bars for 0 to 10 deaths. The bars are close to zero up to 4 deaths, rise to a peak at 8 deaths, and fall again at 9 and 10 deaths.](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-3-1.png)](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 7.5: The binomial outcome distribution for the number of deaths among ten beetles at dose 1.8. The axis has a tick at every whole number because the outcome is a count.")
> >
> > Figure 7.5: The [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) [outcome distribution](#def-outcome-distribution) for the number of deaths among ten beetles at dose 1.8. The axis has a tick at every whole number because the [outcome](#def-outcome) is a [count](https://morrison-lab.github.io/sds/data.html#def-count).

> **NOTE:**
>
> **Definition 7.10 (Generalized linear model, GLM)**
>
> A **[generalized linear model](https://morrison-lab.github.io/sds/exponential-families.html#def-glm)** (**GLM**) is a [regression model](#def-regression-model) for an [outcome](#def-outcome) $Y$ given [covariates](#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ with three components [\[18, Ch. 5\]](#ref-dunn2018generalized), [\[20, p. 57\]](#ref-dobson4e), [\[24\]](#ref-wikipedia_generalized_linear_model), [\[25\]](#ref-wiktionary_glm):
>
> 1.  an [outcome distribution](#def-outcome-distribution) from an [exponential dispersion family](../chapters/canonical-links.llms.md#def-exponential-dispersion-family), with [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$, where [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) given their covariates;
>
> 2.  a [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$;
>
> 3.  a [link function](#def-link-function) $g$ that connects the two:
>
> $${g\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> \tag{7.18}$$

The [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial), [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson), and [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) families are all [exponential dispersion families](../chapters/canonical-links.llms.md#def-exponential-dispersion-family).

A GLM specifies model structure only: its coefficients $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ can be estimated by maximum likelihood, by Bayesian methods, or by other inference methods.

> **NOTE:**
>
> **Example 7.13 (Logistic and linear regression as GLMs)** Let the [outcome](#def-outcome) $Y$ be 1 for a beetle that dies after [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to dose $x$, and 0 for a beetle that survives. [Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) is a [GLM](#def-glm) for this outcome, with these components:
>
> 1.  the [outcome distribution](#def-outcome-distribution) is [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), $Y\mid X= x\sim \operatorname{Bernoulli}\mathopen{}\left(\mu(x)\right)\mathclose{}$;
> 2.  the [linear predictor](#def-linear-predictor) is $\eta(x) = \beta_0 + \beta_1 x$;
> 3.  the [link function](#def-link-function) is the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn), ${\operatorname{logit}\mathopen{}\left\{\mu(x)\right\}\mathclose{}} = \eta(x)$.
>
> With $\beta_0 = -60$ and $\beta_1 = 34$, [Example 7.5](#exm-linear-predictor) gives $\eta(1.8) = 1.2$, and [Example 7.9](#exm-link-function) gives $\mu(1.8) \approx 0.7685$. [Figure 7.6](#fig-glm-logistic-dose) shows this [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) as the dose rises.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > glm_dose_values <- seq(1.69, 1.88, by = 0.01)
> > glm_linear_predictor <- -60 + 34 * glm_dose_values
> > glm_probability <- plogis(glm_linear_predictor)
> > glm_doses <- tibble::tibble(
> >   dose = glm_dose_values,
> >   probability = glm_probability
> > )
> >
> > glm_dose_of_interest <- glm_doses |>
> >   dplyr::filter(abs(dose - 1.8) < 0.005)
> >
> > glm_doses |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = dose, y = probability) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = glm_dose_of_interest, size = 3) +
> >   ggplot2::ylim(0, 1) +
> >   ggplot2::labs(x = "Dose", y = "Probability of death")
> > ```
> >
> > [![An S-shaped curve of the probability of death against dose. It rises from about 0.07 at dose 1.69 to about 0.98 at dose 1.88, with a point at dose 1.8 and height 0.77.](Intro-to-GLMs_files/figure-revealjs/glm-logistic-dose-1.png)](Intro-to-GLMs_files/figure-revealjs/glm-logistic-dose-1.png "Figure 7.6: Probability of death by dose in a logistic regression model  with coefficients \beta_0 = -60 and \beta_1 = 34. The point marks dose 1.8, where the probability is about 0.77.")
> >
> > Figure 7.6: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death by dose in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with [coefficients](#def-linear-predictor) $\beta_0 = -60$ and $\beta_1 = 34$. The [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) marks dose 1.8, where the probability is about 0.77.
>
> The [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) $Y\mid X= x\sim {\operatorname{N}\mathopen{}\left(\beta_0 + \beta_1 x, \sigma^2\right)\mathclose{}}$ is also a GLM. Its outcome distribution is [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), and its link function is the [identity function](https://en.wikipedia.org/wiki/Identity_function), ${g\mathopen{}\left(\mu\right)\mathclose{}} = \mu$, so that $\mu(x) = \eta(x)$.

> **NOTE:**
>
> **Definition 7.11 (Interaction)**
>
> Consider a [regression model](#def-regression-model) whose [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ includes two [covariates](#def-predictors) $x_j$ and $x_k$. The model includes an **[interaction](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction)** between $x_j$ and $x_k$ when the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ per unit difference in $x_j$, holding the other covariates fixed, depends on the value of $x_k$ [\[20, Ch. 6\]](#ref-dobson4e), [\[26\]](#ref-wiktionary_interaction).

[Definition 7.11](#def-interaction) describes only how the linear predictor varies across subpopulations, so it makes no causal claim. Interaction is also scale-dependent: [Definition 7.11](#def-interaction) is stated on the scale of the linear predictor $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, which can differ from the scale of the mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.

> **NOTE:**
>
> **Definition 7.12 (Interaction term)**
>
> An **[interaction term](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction-term)** is a term in a [linear predictor](#def-linear-predictor) that multiplies a [coefficient](#def-linear-predictor) $\beta_{jk}$ by two or more [covariates](#def-predictors), such as $x_j$ and $x_k$ [\[27\]](#ref-wikipedia_interaction_term). The interaction term is then $\beta_{jk} x_j x_k$. A linear predictor with two covariates and their interaction term has the form:
>
> $$\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\beta_0 + \beta_j x_j + \beta_k x_k + \beta_{jk} x_j x_k
> \tag{7.19}$$

> **NOTE:**
>
> **Definition 7.13 (Interaction coefficient)**
>
> The **interaction coefficient** of an [interaction term](#def-interaction-term) $\beta_{jk} x_j x_k$ is its [coefficient](#def-linear-predictor) $\beta_{jk}$, the number multiplied by the product $x_j x_k$ [\[26\]](#ref-wiktionary_interaction), [\[28\]](#ref-wiktionary_coefficient).

> **NOTE:**
>
> **Example 7.14 (An interaction coefficient of 0.25)**
>
> In the [linear predictor](#def-linear-predictor) $$\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 2 + 0.5 x_j + 1 x_k + 0.25 x_j x_k,
> \tag{7.20}$$ the [interaction term](#def-interaction-term) is $0.25 x_j x_k$, so the [interaction coefficient](#def-interaction-coefficient) is $\beta_{jk} = 0.25$. Collecting the terms in $x_k$ gives $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 2 + 0.5 x_j + (1 + 0.25 x_j) x_k$, so the $x_k$ [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is $1 + 0.25 x_j$: it grows by $0.25$ for each one-unit increase in $x_j$.

> **NOTE:**
>
> **Example 7.15 (A linear predictor with an interaction term)** Suppose that a [regression model](#def-regression-model) has a numeric [covariate](#def-predictors) $x$ and a [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $z$ with values 0 and 1. Its [linear predictor](#def-linear-predictor) is:
>
> $$\eta(x, z) = 1 + 2x+ 3z + 4xz
> \tag{7.21}$$
>
> The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in $\eta$ per unit difference in $x$, at the same value of $z$, is:
>
> $$\begin{aligned}
> &\eta(x+ 1, z) - \eta(x, z)
> \\
> &= \mathopen{}\left[1 + 2(x+ 1) + 3z + 4(x+ 1)z\right]\mathclose{} - \mathopen{}\left[1 + 2x+ 3z + 4xz\right]\mathclose{}
> \\ &\quad \text{(substitute into } \eta\text{)}
> \\
> &= \mathopen{}\left[1 + 2x+ 2 + 3z + 4xz + 4z\right]\mathclose{} - \mathopen{}\left[1 + 2x+ 3z + 4xz\right]\mathclose{}
> \\ &\quad \text{(distribute)}
> \\
> &= 2 + 4z
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{7.22}$$
>
> - At $z = 0$, the difference is $2 + 4 \cdot 0$, or 2.
> - At $z = 1$, the difference is $2 + 4 \cdot 1$, or 6.
>
> The difference depends on $z$, so this model includes an [interaction](#def-interaction) between $x$ and $z$. Its [interaction term](#def-interaction-term) is $4xz$, and its [interaction coefficient](#def-interaction-coefficient) is 4. [Figure 7.7](#fig-interaction-one-unit) shows the two lines. The gap between the lines grows with $x$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > one_unit_data <- tidyr::expand_grid(z = 0:1, x = 0:3) |>
> >   dplyr::mutate(eta = 1 + 2 * x + 3 * z + 4 * x * z, z = factor(z))
> >
> > one_unit_data |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = x, y = eta, colour = z, linetype = z) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(x = "Covariate, x", y = "Linear predictor")
> > ```
> >
> > [![Two straight lines of the linear predictor against x, from x = 0 to 3. The line for z = 0 rises from 1 to 7. The line for z = 1 rises from 4 to 22. The gap between the lines grows from 3 to 15. ](Intro-to-GLMs_files/figure-revealjs/plot-interaction-one-unit-1.png)](Intro-to-GLMs_files/figure-revealjs/plot-interaction-one-unit-1.png "Figure 7.7: The linear predictor 1 + 2x+ 3z + 4xz at the two values of z.")
> >
> > Figure 7.7: The [linear predictor](#def-linear-predictor) $1 + 2x+ 3z + 4xz$ at the two values of $z$.

> **NOTE:**
>
> **Example 7.16 (A linear predictor without an interaction term (counterexample))** Now drop the [interaction term](#def-interaction-term) from the [linear predictor](#def-linear-predictor):
>
> $$\eta(x, z) = 1 + 2x+ 3z
> \tag{7.23}$$
>
> The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in $\eta$ per unit difference in $x$, at the same value of $z$, is:
>
> $$\begin{aligned}
> \eta(x+ 1, z) - \eta(x, z)
> &= \mathopen{}\left[1 + 2(x+ 1) + 3z\right]\mathclose{} - \mathopen{}\left[1 + 2x+ 3z\right]\mathclose{}
> \\ &\quad \text{(substitute into } \eta\text{)}
> \\
> &= \mathopen{}\left[1 + 2x+ 2 + 3z\right]\mathclose{} - \mathopen{}\left[1 + 2x+ 3z\right]\mathclose{}
> \\ &\quad \text{(distribute)}
> \\
> &= 2
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{7.24}$$
>
> The difference is 2 at both values of $z$, so this model has no [interaction](#def-interaction) between $x$ and $z$. The lines for $z = 0$ and $z = 1$ are parallel on the scale of $\eta$.
>
> When the [linear predictor](#def-linear-predictor) is a straight line in $x$, that line’s [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is the difference in $\eta$ per unit difference in $x$: the rise divided by the run. [Figure 7.8](#fig-interaction-slopes) draws this linear predictor beside the one from [Example 7.15](#exm-interaction-one-unit). Without the [interaction term](#def-interaction-term), both lines rise by $2$ over a run of $1$, so they are parallel. With it, one line rises by $2$ and the other by $6$, so they are not parallel.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > eta_no_interaction <- function(x, z) 1 + 2 * x + 3 * z
> > eta_interaction <- function(x, z) 1 + 2 * x + 3 * z + 4 * x * z
> >
> > slope_panels <- c("No interaction term", "With interaction term")
> >
> > line_data <- tidyr::expand_grid(
> >   panel = factor(slope_panels, slope_panels),
> >   z = c(0, 1),
> >   x = c(0, 1, 2, 3)
> > ) |>
> >   dplyr::mutate(
> >     eta = dplyr::if_else(
> >       panel == slope_panels[1],
> >       eta_no_interaction(x, z),
> >       eta_interaction(x, z)
> >     ),
> >     z = factor(z)
> >   )
> >
> > # one rise-over-run step per line, from x = 1 to x = 2
> > step_data <- line_data |>
> >   dplyr::filter(x %in% c(1, 2)) |>
> >   tidyr::pivot_wider(names_from = x, values_from = eta, names_prefix = "eta_")
> >
> > slope_plot <- ggplot2::ggplot(line_data) +
> >   ggplot2::aes(x = x, y = eta, colour = z) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::geom_segment(
> >     data = step_data,
> >     ggplot2::aes(x = 1, xend = 2, y = eta_1, yend = eta_1),
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_segment(
> >     data = step_data,
> >     ggplot2::aes(x = 2, xend = 2, y = eta_1, yend = eta_2),
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_text(
> >     data = step_data,
> >     ggplot2::aes(
> >       x = 2.08,
> >       y = (eta_1 + eta_2) / 2,
> >       label = paste("rise", eta_2 - eta_1)
> >     ),
> >     hjust = 0,
> >     show.legend = FALSE
> >   ) +
> >   ggplot2::facet_wrap(~panel) +
> >   ggplot2::labs(
> >     x = "Covariate, x",
> >     y = expression("Linear predictor, " * eta(x, z)),
> >     colour = "z"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> >
> > slope_plot
> > ```
> >
> > [![Two panels of straight lines for z = 0 and z = 1. In the panel without an interaction term the two lines are parallel, each rising by 2 over a run of 1. In the panel with an interaction term the line for z = 1 rises by 6 and the line for z = 0 rises by 2, so the gap between them grows with x.](Intro-to-GLMs_files/figure-revealjs/interaction-slopes-1.png)](Intro-to-GLMs_files/figure-revealjs/interaction-slopes-1.png "Figure 7.8: Linear predictors without and with an interaction term. The dashed steps show the rise in \eta over a run of 1.")
> >
> > Figure 7.8: [Linear predictors](#def-linear-predictor) without and with an [interaction term](#def-interaction-term). The dashed steps show the rise in $\eta$ over a run of $1$.

> **NOTE:**
>
> **Example 7.17 (Curves that are parallel at only one point)** The [linear predictor](#def-linear-predictor) can also be a curve in $x$. Suppose $z \in \{0, 1\}$ and
>
> $$\eta(x, z) = x^2 + z \cdot(3 + 4x- x^2)
> \tag{7.25}$$
>
> - When $z = 0$, this curve is the [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola) $x^2$, whose [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is $2x$.
> - When $z = 1$, it is the straight line $3 + 4x$, whose derivative is $4$.
>
> A curve’s [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) at a given value of $x$ is its derivative there, so two curves are parallel at that value when their derivatives there are equal. Here $2x= 4$ only at $x= 2$. At $x= 2$ the two curves in [Figure 7.9](#fig-parallel-at-one-point) have the same slope, and at every other $x$ they do not.
>
> Being parallel at one point is therefore not enough to rule out an [interaction](#def-interaction). Without an interaction between $x$ and $z$, the two curves have equal slopes at every $x$, so the gap between them never changes.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > eta_curves <- function(x, z) x^2 + z * (3 + 4 * x - x^2)
> >
> > curve_data <- tidyr::expand_grid(
> >   z = c(0, 1),
> >   x = seq(0, 4, length.out = 101)
> > ) |>
> >   dplyr::mutate(eta = eta_curves(x, z), z = factor(z))
> >
> > # the slope at each x is 2x when z = 0, and 4 when z = 1
> > tangent_data <- tidyr::expand_grid(z = c(0, 1), x = c(1, 2, 3)) |>
> >   dplyr::mutate(
> >     eta = eta_curves(x, z),
> >     slope = dplyr::if_else(z == 0, 2 * x, 4),
> >     z = factor(z)
> >   )
> >
> > parallel_plot <- ggplot2::ggplot(curve_data) +
> >   ggplot2::aes(x = x, y = eta, colour = z) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::geom_segment(
> >     data = dplyr::filter(tangent_data, z == 0),
> >     ggplot2::aes(
> >       x = x - 0.9,
> >       xend = x + 0.9,
> >       y = eta - 0.9 * slope,
> >       yend = eta + 0.9 * slope
> >     ),
> >     colour = "black",
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_point(data = tangent_data, size = 2) +
> >   ggplot2::geom_text(
> >     data = tangent_data,
> >     ggplot2::aes(
> >       label = paste("slope", slope),
> >       vjust = dplyr::if_else(z == 0, 2, -1.2),
> >       hjust = dplyr::if_else(z == 0, -0.1, 1.1)
> >     ),
> >     show.legend = FALSE
> >   ) +
> >   ggplot2::labs(
> >     x = "Covariate, x",
> >     y = expression("Linear predictor, " * eta(x, z)),
> >     colour = "z"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> >
> > parallel_plot
> > ```
> >
> > [![A parabola for z = 0 and a straight line for z = 1, plotted for x from 0 to 4. Dashed tangent lines touch the parabola at x = 1, 2, and 3, where its slopes are 2, 4, and 6. The straight line has slope 4 everywhere, so the two match only at x = 2.](Intro-to-GLMs_files/figure-revealjs/parallel-at-one-point-1.png)](Intro-to-GLMs_files/figure-revealjs/parallel-at-one-point-1.png "Figure 7.9: The two curves from Equation 7.25, with tangent lines to the parabola (dashed) at x= 1, 2, and 3")
> >
> > Figure 7.9: The two curves from [Equation 7.25](#eq-parallel-at-one-point), with [tangent lines](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) to the [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola) (dashed) at $x= 1$, $2$, and $3$
>
> For a straight line, the rise over the run is the same for every run, and it is the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative). For a curve, it depends on the run: on the [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola), the rise from $x= 2$ to $x= 3$ is $9 - 4 = 5$, although the derivative at $x= 2$ is $4$. The derivative is what the rise over the run approaches as the run shrinks to zero.

> **NOTE:**
>
> *Remark 7.3* (An interaction is not the same as an interaction term).
>
> An [interaction term](#def-interaction-term) is a part of the [linear predictor](#def-linear-predictor): a product of [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) with its own coefficient.
>
> An [interaction](#def-interaction), as defined here, is a property of how $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ changes: it is present when the change in $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ per unit change in $x_j$ depends on $x_k$. On the scale of $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, the two go together: a term $\beta_{jk} x_j x_k$ with $\beta_{jk} \neq 0$ produces an interaction.
>
> On the scale of the outcome mean, they can come apart. With the [identity](#def-link-function) link, the [outcome](#def-outcome) mean equals $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, so the two scales agree. With any other [link function](#def-link-function), the outcome mean is the [inverse link](#def-inverse-link) applied to $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, and the change in that mean per unit change in $x_j$ can depend on $x_k$ even when the linear predictor has no interaction term (see [Example 7.18](#exm-interaction-mean-scale)).

> **NOTE:**
>
> **Example 7.18 (Differences in the mean without an interaction term)** Let $x$ be a numeric [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) and $z$ a [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) that equals 0 or 1. Suppose a [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) has no [interaction term](#def-interaction-term), and its [linear predictor](#def-linear-predictor) is:
>
> $$\eta(x, z) = -2 + x+ z
> \tag{7.26}$$
>
> The [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [outcome](#def-outcome) is the [inverse logit link](#def-inverse-link) applied to the linear predictor:
>
> $$\mu(x, z) = {\operatorname{expit}\mathopen{}\left\{\eta(x, z)\right\}\mathclose{}}
> \tag{7.27}$$
>
> The difference in $\eta$ per unit difference in $x$ is 1 for both values of $z$, so this model has no [interaction](#def-interaction) between $x$ and $z$ on the scale of $\eta$.
>
> The difference in the mean between $x= 0$ and $x= 1$ is not the same for both values of $z$:
>
> - **For** $z = 0$: the mean rises from 0.119 to 0.269, an increase of 0.150.
> - **For** $z = 1$: the mean rises from 0.269 to 0.500, an increase of 0.231.
>
> On the scale of the mean, then, the curves for $z = 0$ and $z = 1$ in [Figure 7.10](#fig-interaction-mean-scale) are not parallel, although the linear predictor has no interaction term.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > curves <- expand.grid(x = seq(-4, 4, by = 0.05), z = c(0, 1))
> > curves$mu <- plogis(-2 + curves$x + curves$z)
> > curves$z <- factor(curves$z)
> > ggplot2::ggplot(curves, ggplot2::aes(x = x, y = mu, color = z)) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(x = "Covariate x", y = "Mean of the outcome")
> > ```
> >
> > [![Two curves of the outcome mean that rise from near 0 at x = -4 to 0.88 (z = 0) and 0.95 (z = 1) at x = 4, the curve for z = 1 lying to the left of the curve for z = 0, with a different vertical gap between them at different values of x.](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-5-1.png)](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 7.10: Mean of the outcome against x for each value of z")
> >
> > Figure 7.10: Mean of the [outcome](#def-outcome) against $x$ for each value of $z$

> **NOTE:**
>
> **Theorem 7.2 (With an interaction term, the slope of one covariate is a linear function of the other)** Let $\eta(x_j, x_k)$ be a [linear predictor](#def-linear-predictor) with two [covariates](#def-predictors) and their [interaction term](#def-interaction-term):
>
> $$\eta(x_j, x_k) = \beta_0 + \beta_j x_j + \beta_k x_k + \beta_{jk} x_j x_k
> \tag{7.28}$$
>
> The [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $\eta$ per unit difference in $x_j$, at the same value of $x_k$, is:
>
> $$\eta(x_j + 1, x_k) - \eta(x_j, x_k)
> = \beta_j + \beta_{jk} x_k
> \tag{7.29}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> &\eta(x_j + 1, x_k) - \eta(x_j, x_k)
> \\
> &= \mathopen{}\left[\beta_0 + \beta_j (x_j + 1) + \beta_k x_k + \beta_{jk} (x_j + 1) x_k\right]\mathclose{}
> \\ &\quad - \mathopen{}\left[\beta_0 + \beta_j x_j + \beta_k x_k + \beta_{jk} x_j x_k\right]\mathclose{}
> \\ &\quad \text{(substitute into } \eta\text{)}
> \\
> &= \mathopen{}\left[\beta_0 + \beta_j x_j + \beta_j + \beta_k x_k + \beta_{jk} x_j x_k + \beta_{jk} x_k\right]\mathclose{}
> \\ &\quad - \mathopen{}\left[\beta_0 + \beta_j x_j + \beta_k x_k + \beta_{jk} x_j x_k\right]\mathclose{}
> \\ &\quad \text{(distribute)}
> \\
> &= \beta_j + \beta_{jk} x_k
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{7.30}$$

> **NOTE:**
>
> **Example 7.19 (In the WCGS data, the slope of blood pressure on BMI is smaller for men who smoke more)** We [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) a [regression model](#def-regression-model) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), using the men of the [Western Collaborative Group Study](#exm-outcome-event-wcgs). The [outcome](#def-outcome) is systolic blood pressure, in mmHg. The model has two numeric [covariates](#def-predictors) and their [interaction term](#def-interaction-term):
>
> - $x_b$: body mass index (BMI), in kg/m²
> - $x_c$: cigarettes smoked per day
>
> Show R code
>
> ``` downlit
> bp_model <- lm(sbp ~ bmi + ncigs + bmi:ncigs, data = wcgs_events)
> bp_coefs <- coef(bp_model)
> bp_coefs
> #> (Intercept)         bmi       ncigs   bmi:ncigs 
> #>  78.5578701   2.0082942   0.6326986  -0.0231951
> ```
>
> According to [Theorem 7.2](#thm-interaction-slope), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) blood pressure with respect to BMI is:
>
> $$\hat{\beta}_b + \hat{\beta}_{bc} x_c = 2.01 - 0.0232 x_c
> \tag{7.31}$$
>
> [Figure 7.11](#fig-interaction-numeric-wcgs) shows the line for each of three values of $x_c$:
>
> - **For men who do not smoke** ($x_c = 0$): the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is 2.01 mmHg per kg/m².
> - **For men who smoke 20 cigarettes per day:** the slope is 1.54 mmHg per kg/m².
> - **For men who smoke 40 cigarettes per day:** the slope is 1.08 mmHg per kg/m².
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bp_lines <- tidyr::expand_grid(bmi = 18:35, ncigs = 20 * 0:2)
> >
> > bp_lines |>
> >   dplyr::mutate(
> >     sbp = predict(bp_model, bp_lines),
> >     ncigs = factor(ncigs)
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = bmi, y = sbp, colour = ncigs, linetype = ncigs) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Body mass index (kg/m\u00b2)",
> >     y = "Estimated mean systolic\nblood pressure (mmHg)",
> >     colour = "Cigarettes\nper day",
> >     linetype = "Cigarettes\nper day"
> >   )
> > ```
> >
> > [![Three rising straight lines of estimated mean systolic blood pressure against body mass index from 18 to 35. The line for 0 cigarettes per day is the steepest and the line for 40 is the flattest. The lines cross near a body mass index of 27.](Intro-to-GLMs_files/figure-revealjs/interaction-numeric-wcgs-plot-1.png)](Intro-to-GLMs_files/figure-revealjs/interaction-numeric-wcgs-plot-1.png "Figure 7.11: Estimated mean blood pressure against BMI, for men who smoke 0, 20, and 40 cigarettes per day")
> >
> > Figure 7.11: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) blood pressure against BMI, for men who smoke 0, 20, and 40 cigarettes per day

> **NOTE:**
>
> *Remark 7.4* (In a model with an interaction term, a covariate’s own coefficient is its slope where the other covariate is 0). [Theorem 7.2](#thm-interaction-slope) shows that a [covariate](#def-predictors)’s own [coefficient](#def-linear-predictor) is its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) where the other covariate is 0. That value may be impossible. In [Example 7.19](#exm-interaction-numeric-wcgs), the coefficient of cigarettes per day is 0.63, which is the slope for men with a BMI of 0. Subtracting the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) from each covariate helps only in part: each coefficient is then the slope where “the value of other [predictor](#def-predictors) is at its sample mean” [\[3, p. 108\]](#ref-vittinghoff2e).

> **NOTE:**
>
> *Remark 7.5* (An interaction term between numeric covariates assumes a linear change in slope). When $x_k$ is numeric, each of its values defines a subgroup with its own [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for $x_j$. There are as many subgroups as distinct values of $x_k$, and most of the subgroups contain few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) or none. So we have to assume a shape for how the slope changes with $x_k$. The [interaction term](#def-interaction-term) $\beta_{jk} x_j x_k$ assumes a straight line, as [Equation 7.29](#eq-interaction-slope) shows. Vittinghoff et al. advise checking that assumption, and checking whether the model needs higher-order [interactions](#def-interaction) [\[3, p. 108\]](#ref-vittinghoff2e).

# 8 Why link functions?

Your earlier courses covered models for [Gaussian distributions](https://morrison-lab.github.io/pds/random-variables.html#def-normal) that vary across [subpopulations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and non-Gaussian [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for single [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). A [GLM](#def-glm) combines the two: it describes how a non-Gaussian distribution varies across subpopulations. The [link function](#def-link-function) is the piece that makes this work.

> **NOTE:**
>
> **Exercise 8.1** Suppose that the [outcome](#def-outcome) is a [count](https://morrison-lab.github.io/sds/data.html#def-count) or a [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var).
>
> Explain why we do not model the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ as a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of the [covariates](#def-predictors), as in a [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model.

> **NOTE:**
>
> *Solution 8.1*. A straight line for the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ can take values that are impossible for the mean of the [outcome](#def-outcome): it can [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) a negative [count](https://morrison-lab.github.io/sds/data.html#def-count), or a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) below 0 or above 1. We could try to repair this by transforming each [covariate](#def-predictors) separately and adding [interaction terms](#def-interaction-term) until the curve of the model takes only possible values, but that is hard to get right.
>
> The [link function](#def-link-function) offers a simpler route. We add all the covariate terms together first, to get the [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, and then transform once, with the [inverse link function](#def-inverse-link) ${g^{-1}}$. The link function $g$ relates the mean to the linear predictor:
>
> $${g\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> \tag{8.1}$$
>
> Applying ${g^{-1}}$ to both sides gives:
>
> $$\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{g^{-1}}\mathopen{}\left(\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}
> \tag{8.2}$$
>
> We choose a [link](#def-link-function) whose [inverse](#def-inverse-link) gives only possible values of the mean:
>
> - With the [log link](#def-link-function), $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ is positive, so a mean count is never negative.
> - With the [logit link](#def-link-function), $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {\operatorname{expit}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ lies between 0 and 1, so a probability is never below 0 or above 1.

> **NOTE:**
>
> **Proposition 8.1 (The slope of the mean is the coefficient times the derivative of the inverse link)** In a [generalized linear model](#def-glm), let $\mu= {{g^{-1}}\mathopen{}\left(\eta\right)\mathclose{}}$ be the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [outcome](#def-outcome), where the [inverse link function](#def-inverse-link) ${g^{-1}}$ is [differentiable](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-differentiable) and $\eta$ is the [linear predictor](#def-linear-predictor). Suppose that the [covariate](#def-predictors) $x_j$ appears in the linear predictor only in the term $\beta_j x_j$. Then the [partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) of the mean with respect to $x_j$ is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the inverse link function times the [coefficient](#def-linear-predictor) $\beta_j$:
>
> $$\frac{\partial \mu}{\partial x_j} = \frac{d \mu}{d \eta} \cdot\beta_j
> \tag{8.3}$$

> **NOTE:**
>
> *Proof*. The [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) depends on $x_j$ only through the [linear predictor](#def-linear-predictor):
>
> $$\begin{aligned}
> \frac{\partial \mu}{\partial x_j}
> &= \frac{d \mu}{d \eta} \cdot\frac{\partial \eta}{\partial x_j}
> && \text{(chain rule)}
> \\
> &= \frac{d \mu}{d \eta} \cdot\beta_j
> && \text{(only } \beta_j x_j \text{ depends on } x_j \text{)}
> \end{aligned}
> \tag{8.4}$$
>
> The first step is the [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule).

> **NOTE:**
>
> **Example 8.1 (Slopes of the mean under the identity and log links)**
>
> With the [identity link](#def-link-function), the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) is the [linear predictor](#def-linear-predictor), $\mu= \eta$. [Proposition 8.1](#prp-mean-slope-inverse-link) then gives the same [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) at every [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern):
>
> $$\begin{aligned}
> \frac{\partial \mu}{\partial x_j}
> &= 1 \cdot\beta_j
> && \text{(derivative of } \mu= \eta\text{)}
> \\
> &= \beta_j
> && \text{(multiply by 1)}
> \end{aligned}
> \tag{8.5}$$
>
> With the [log link](#def-link-function), the mean is $\mu= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$. Its slope is the mean times the [coefficient](#def-linear-predictor):
>
> $$\begin{aligned}
> \frac{\partial \mu}{\partial x_j}
> &= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} \cdot\beta_j
> && \text{(derivative of } \mu= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} \text{)}
> \\
> &= \mu\cdot\beta_j
> && \text{(} {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} = \mu\text{)}
> \end{aligned}
> \tag{8.6}$$
>
> For example, suppose that the coefficient is $\beta_j = 0.5$ in a model with a log link:
>
> - **Mean of 2:** the slope is 1 per unit of $x_j$.
> - **Mean of 10:** the slope is 5 per unit of $x_j$.

> **NOTE:**
>
> *Remark 8.1* (Slopes under a non-identity link). With a non-identity link, interpreting a [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) gets harder. A [coefficient](#def-linear-predictor) $\beta_j$ is the change in ${g\mathopen{}\left(\mu\right)\mathclose{}}$ per unit change in the [covariate](#def-predictors) $x_j$, not the change in the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$. Even without any [interaction terms](#def-interaction-term), the change in $\mu$ per unit change in $x_j$ depends on the values of the other covariates, because the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\frac{d \mu}{d \eta}$ in [Equation 8.3](#eq-mean-slope-inverse-link) depends on the whole [linear predictor](#def-linear-predictor).

> **NOTE:**
>
> **Example 8.2 (A logistic model with no interaction)**
>
> Suppose that the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), which is its [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), satisfies
>
> $${\operatorname{logit}\mathopen{}\left\{\mu\right\}\mathclose{}} = -2 + 1 \cdot x+ 1.5 \cdot z
> \tag{8.7}$$
>
> where the [covariate](#def-predictors) $z$ is 0 or 1. The [coefficient](#def-linear-predictor) of $x$ is the same at both values of $z$, so the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for a one-unit increase in $x$ is $\text{e}^{1}$ at both values of $z$. This code computes the change in probability for the same increase in $x$, from $x= 0$ to $x= 1$.
>
> Show R code
>
> ``` downlit
> risk_diff <- function(z) {
>   plogis(-2 + 1 * 1 + 1.5 * z) - plogis(-2 + 1 * 0 + 1.5 * z)
> }
> rd0 <- risk_diff(0)
> rd1 <- risk_diff(1)
> c(z0 = rd0, z1 = rd1)
> #>       z0       z1 
> #> 0.149738 0.244919
> ```
>
> - **Covariate** $z$ is 0: the probability rises by 0.15.
> - **Covariate** $z$ is 1: the probability rises by 0.245.
>
> The odds ratio is the same in both subgroups, but the change in probability is not.

Each [outcome distribution](#def-outcome-distribution) also singles out one [link function](#def-link-function). The [Canonical Links](../chapters/canonical-links.llms.md) chapter shows which one, and why.

# 9 The model fitting process

The four steps in this section are adapted from Dobson and Barnett [\[20, Ch. 2\]](#ref-dobson4e), and [Chapter 10](#sec-choosing-glm) is adapted from its Table 1.1 [\[20, p. 4\]](#ref-dobson4e) and its Section 2.3.2 [\[20, p. 36\]](#ref-dobson4e).

Dobson and Barnett [\[20, p. 21\]](#ref-dobson4e) describe the model fitting process as follows:

> The model fitting process described in this book involves four steps:
>
> 1.  Model specification—a model is specified in two parts: an equation linking the response and explanatory variables and the probability distribution of the response variable.
>
> 2.  Estimation of the parameters of the model.
>
> 3.  Checking the adequacy of the model—how well it fits or summarizes the data.
>
> 4.  Inference—for classical or frequentist inference this involves calculating confidence intervals, testing hypotheses about the parameters in the model and interpreting the results.

Note that Dobson and Barnett [\[20\]](#ref-dobson4e) omit exploratory data analysis (EDA) from these initial steps, but describe it later as an important preliminary step [\[20, p. 35\]](#ref-dobson4e). We will treat EDA as a “step 0” that precedes these four steps.

## 9.1 Step 0: Exploratory data analysis

Dobson and Barnett [\[20, p. 35\]](#ref-dobson4e):

> Any analysis of data should begin with a consideration of each variable separately, both to check on data quality (for example, are the values plausible?) and to help with model formulation.
>
> 1.  What is the scale of measurement? Is it [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) or [categorical](https://morrison-lab.github.io/sds/data.html#def-categorical-var)? If it is categorical, how many categories does it have and are they [nominal](https://morrison-lab.github.io/sds/data.html#def-nominal-var) or [ordinal](https://morrison-lab.github.io/sds/data.html#def-ordinal-var)?
>
> 2.  What is the shape of the distribution? This shape can be examined using frequency tables, dot plots, [histograms](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) and other graphical methods.
>
> 3.  How is it associated with other variables? [Cross tabulations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-contingency-table) for categorical variables, [scatter plots](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) for continuous variables, side-by-side [boxplots](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-boxplot) for continuous scale measurements grouped according to the factor levels of a categorical variable, and other such summaries can help to identify patterns of association. For example, do the points on a scatter plot suggest linear or non-linear associations? Do the group means increase or decrease consistently with an ordinal variable defining the groups?

> **NOTE:**
>
> **Example 9.1 (Exploring the chronic medical conditions data)** Table 2.1 of Dobson and Barnett [\[20, Sec. 2.2.1\]](#ref-dobson4e) reports the number of chronic medical conditions for 26 women living in large country towns (the “town” group) and 23 women living in more rural areas (the “country” group) of New South Wales, Australia. All the women were aged 70 to 75 and had seen a general practitioner three or fewer times in 1996, according to the [documentation of these data in the `asbio` package](https://search.r-project.org/CRAN/refmans/asbio/html/chronic.html). We will carry this dataset through all four steps of the model fitting process.
>
> [Table 9.1](#tbl-chronic-variables) lists the variables.
>
> > **NOTE:**
> >
> > | Symbol | Meaning | Column in [`dobson::chronic`](https://rdrr.io/pkg/dobson/man/chronic.html) |
> > |:---|:---|:---|
> > | $Y_i$ | number of chronic medical conditions reported by woman $i$ | `number` (copied to `conditions`) |
> > | $x_{i}$ | [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) that woman $i$ is in the country group ($1$) rather than the town group ($0$) | derived from `place` (stored as `country`) |
> >
> > Table 9.1: Variables in the chronic medical conditions [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> Show R code
>
> ``` downlit
> data(chronic, package = "dobson")
> chronic$conditions <- chronic$number
> chronic$country <- as.numeric(chronic$place == "country")
> chronic$residence <- chronic$place
> table(chronic$residence)
> #> 
> #>    town country 
> #>      26      23
> ```
>
> Following the three questions of Dobson and Barnett [\[20, p. 35\]](#ref-dobson4e):
>
> 1.  The [outcome](#def-outcome) $Y$ is a [count](https://morrison-lab.github.io/sds/data.html#def-count), so it is [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) and non-negative. The [predictor](#def-predictors) $x$ is an [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable), which is a [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) and [nominal variable](https://morrison-lab.github.io/sds/data.html#def-nominal-var).
>
> 2.  [Table 9.2](#tbl-chronic-counts) and [Figure 9.1](#fig-chronic-counts) show the frequency [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $Y$ within each group. Both distributions are right-skewed, with most women reporting zero, one, or two conditions.
>
> 3.  The mean number of conditions among all women might differ between town and country. In these data, the town women report more conditions on average ([sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) 1.423) than the country women (sample mean 0.913), so residence might be associated with the outcome.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > chronic |>
> >   dplyr::count(residence, conditions) |>
> >   tidyr::pivot_wider(
> >     names_from = conditions,
> >     values_from = n,
> >     values_fill = 0,
> >     names_sort = TRUE
> >   ) |>
> >   knitr::kable()
> > ```
> >
> > | residence |   0 |   1 |   2 |   3 |   4 |
> > |:----------|----:|----:|----:|----:|----:|
> > | town      |   6 |  10 |   4 |   5 |   1 |
> > | country   |   9 |   8 |   5 |   1 |   0 |
> >
> > Table 9.2: Frequency distribution of the number of chronic medical conditions, by residence. The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are Table 2.1 of Dobson and Barnett [\[20, Sec. 2.2.1\]](#ref-dobson4e).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > chronic |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = conditions) +
> >   ggplot2::geom_bar() +
> >   ggplot2::scale_y_continuous(breaks = 2 * 0:5) +
> >   ggplot2::facet_wrap(ggplot2::vars(residence)) +
> >   ggplot2::labs(
> >     x = "Number of chronic medical conditions",
> >     y = "Number of women"
> >   )
> > ```
> >
> > [![Two bar charts of the number of chronic conditions. Among town women, one condition is the most common count. Among country women, zero conditions is the most common count. Both distributions are right-skewed.](Intro-to-GLMs_files/figure-revealjs/plot-chronic-counts-1.png)](Intro-to-GLMs_files/figure-revealjs/plot-chronic-counts-1.png "Figure 9.1: Numbers of women who reported each number of chronic medical conditions, by residence. The data are Table 2.1 of @dobson4e [Section 2.2.1].")
> >
> > Figure 9.1: Numbers of women who reported each number of chronic medical conditions, by residence. The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are Table 2.1 of Dobson and Barnett [\[20, Sec. 2.2.1\]](#ref-dobson4e).

## 9.2 Step 1: Model specification

Dobson and Barnett [\[20, p. 36\]](#ref-dobson4e) describe model specification as choosing two parts: an equation linking the expected outcome to the explanatory variables, and a probability distribution for the outcome. For a [generalized linear model](#def-glm), those two parts are the three components in the solution to [Exercise 7.3](#exr-glm-structure): an outcome distribution, a [linear predictor](#def-linear-predictor) $\eta= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, and a [link function](#def-link-function) $g$ with ${g\mathopen{}\left(\mu\right)\mathclose{}} = \eta$. We state a model as an [equation cascade](../chapters/common-mistakes.llms.md#def-equation-cascade) (defined on the Common Mistakes page), with one line for each part.

> **NOTE:**
>
> **Example 9.2 (Specifying a model for the chronic medical conditions data)** The outcome in [Example 9.1](#exm-chronic-eda) is a count with no fixed upper limit, so a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) is a natural first choice. Since a Poisson mean must be positive, we pair the Poisson distribution with the log [link](#def-link-function) (which is also its [canonical link](../chapters/canonical-links.llms.md#def-canonical-link)):
>
> $$\begin{aligned}
> Y_i \mid x_i &\ \sim_{\perp\!\!\!\perp}\ \operatorname{Pois}(\mu_i)
> && \text{(outcome distribution)}
> \\
> {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} &= \eta_i
> && \text{(link function)}
> \\
> \eta_i &\stackrel{\text{def}}{=}\beta_0 + \beta_1 x_i
> && \text{(linear predictor)}
> \end{aligned}
> \tag{9.1}$$
>
> There is one such set of equations for each of the 49 women. The [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $x_i$ is 1 for country women and 0 for town women.
>
> Under this model, the mean number of conditions is $\mu_{\text{town}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$ for town women and $\mu_{\text{country}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}$ for country women. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two group [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is
>
> $$\begin{aligned}
> \frac{\mu_{\text{country}}}{\mu_{\text{town}}}
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}}
> && \text{(definitions of the two group means)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}}
> && \text{(exponential of a sum)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}
> && \text{(divide top and bottom by } {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{9.2}$$

## 9.3 Step 2: Parameter estimation

Dobson and Barnett [\[20, p. 36\]](#ref-dobson4e) turn next to [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the model’s [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), for example by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs) or by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). The model structure from Step 1 does not dictate the estimation method. In this chapter we use maximum likelihood, which chooses the parameter values that make the observed data most probable.

> **NOTE:**
>
> **Example 9.3 (Maximum likelihood estimates for the chronic medical conditions model)** Let $n_{\text{town}} \stackrel{\text{def}}{=}26$ and $n_{\text{country}} \stackrel{\text{def}}{=}23$ be the group sizes, and let ${\bar{y}}_{\text{town}}$ and ${\bar{y}}_{\text{country}}$ be the group [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). For the model in [Example 9.2](#exm-chronic-spec), the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\beta_0, \beta_1\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\sum_{i=1}^{49} {\operatorname{log}\mathopen{}\left\{\frac{\mu_i^{y_i} {\operatorname{exp}\mathopen{}\left\{-\mu_i\right\}\mathclose{}}}{{{y_i}!}}\right\}\mathclose{}}
> && \text{(independent Poisson outcomes)}
> \\
> &= \sum_{i=1}^{49} \mathopen{}\left[y_i {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i - {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right]\mathclose{}
> && \text{(log of a product and a quotient)}
> \\
> &= \sum_{i=1}^{49} \mathopen{}\left[y_i \eta_i - {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{y_i}!}\right\}\mathclose{}}\right]\mathclose{}
> && \text{(log link: } {\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} = \eta_i \text{)}
> \end{aligned}
> \tag{9.3}$$
>
> The [linear predictor](#def-linear-predictor) is $\eta_i = \beta_0 + \beta_1 x_i$. Its [partial derivatives](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) are $\frac{\partial \eta_i}{\partial \beta_0} = 1$ and $\frac{\partial \eta_i}{\partial \beta_1} = x_i$. Differentiating [Equation 9.3](#eq-chronic-loglik) term by term gives the two parts of the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score). The first is
>
> $$\begin{aligned}
> \frac{\partial \ell}{\partial \beta_0}
> &= \sum_{i=1}^{49} \mathopen{}\left[y_i - {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}\right]\mathclose{} \frac{\partial \eta_i}{\partial \beta_0}
> && \text{(chain rule)}
> \\
> &= \sum_{i=1}^{49} \mathopen{}\left[y_i - {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}\right]\mathclose{}
> && \text{(} \frac{\partial \eta_i}{\partial \beta_0} = 1 \text{)}
> \\
> &= \sum_{i=1}^{49} {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(} \mu_i = {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{9.4}$$
>
> The second is
>
> $$\begin{aligned}
> \frac{\partial \ell}{\partial \beta_1}
> &= \sum_{i=1}^{49} \mathopen{}\left[y_i - {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}\right]\mathclose{} \frac{\partial \eta_i}{\partial \beta_1}
> && \text{(chain rule)}
> \\
> &= \sum_{i=1}^{49} x_i \mathopen{}\left[y_i - {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}\right]\mathclose{}
> && \text{(} \frac{\partial \eta_i}{\partial \beta_1} = x_i \text{)}
> \\
> &= \sum_{i=1}^{49} x_i {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(} \mu_i = {\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{9.5}$$
>
> The [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $x_i$ is 1 for country women and 0 for town women. Setting [Equation 9.5](#eq-chronic-score-slope) to zero gives
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^{49} x_i {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(score equation)}
> \\
> &= \sum_{i:\, x_i = 1} {\mathopen{}\left(y_i - {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}\right)\mathclose{}}
> && \text{(others are 0)}
> \\
> &= n_{\text{country}} {\bar{y}}_{\text{country}} - n_{\text{country}} {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> && \text{(add the terms)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> &= {\bar{y}}_{\text{country}}
> && \text{(rearrange)}
> \end{aligned}
> \tag{9.6}$$
>
> Subtracting the second [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) from the first leaves only the town women, since $1 - x_i = 1$ exactly when woman $i$ lives in the town:
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^{49} (1 - x_i) {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(first equation minus second)}
> \\
> &= \sum_{i:\, x_i = 0} {\mathopen{}\left(y_i - {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}\right)\mathclose{}}
> && \text{(others are 0)}
> \\
> &= n_{\text{town}} {\bar{y}}_{\text{town}} - n_{\text{town}} {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> && \text{(add the terms)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> &= {\bar{y}}_{\text{town}}
> && \text{(rearrange)}
> \end{aligned}
> \tag{9.7}$$
>
> Taking the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [Equation 9.7](#eq-chronic-town-mean) gives the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [intercept term](#def-linear-predictor):
>
> $$\hat{\beta}_0 = {\operatorname{log}\mathopen{}\left\{{\bar{y}}_{\text{town}}\right\}\mathclose{}}
> \tag{9.8}$$
>
> Taking the log of [Equation 9.6](#eq-chronic-country-mean) gives the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the other [coefficient](#def-linear-predictor):
>
> $$\begin{aligned}
> \hat{\beta}_1
> &= {\operatorname{log}\mathopen{}\left\{{\bar{y}}_{\text{country}}\right\}\mathclose{}} - \hat{\beta}_0
> && \text{(log of both sides, then subtract } \hat{\beta}_0 \text{)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\bar{y}}_{\text{country}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{\bar{y}}_{\text{town}}\right\}\mathclose{}}
> && \text{(substitute } \hat{\beta}_0 \text{)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\frac{{\bar{y}}_{\text{country}}}{{\bar{y}}_{\text{town}}}\right\}\mathclose{}}
> && \text{(difference of logs)}
> \end{aligned}
> \tag{9.9}$$
>
> Show R code
>
> ``` downlit
> ybar_town <- mean(chronic$conditions[chronic$country == 0])
> ybar_country <- mean(chronic$conditions[chronic$country == 1])
> b0_hat <- log(ybar_town)
> b1_hat <- log(ybar_country / ybar_town)
>
> poisson_log <- poisson(link = "log")
> chronic_glm <- glm(
>   conditions ~ country,
>   family = poisson_log,
>   data = chronic
> )
> stopifnot(chronic_glm$converged)
> coef(chronic_glm)
> #> (Intercept)     country 
> #>    0.352821   -0.443793
> ```
>
> With ${\bar{y}}_{\text{town}} = 37/26 \approx$ 1.4231 and ${\bar{y}}_{\text{country}} = 21/23 \approx$ 0.9130, the closed-form estimates are $\hat{\beta}_0 \approx$ 0.3528 and $\hat{\beta}_1 \approx$ -0.4438, matching the coefficients that [`glm()`](https://rdrr.io/r/stats/glm.html) finds numerically. The [fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value) are the group sample means: $\hat{\mu}_i = {\bar{y}}_{\text{town}}$ for town women and $\hat{\mu}_i = {\bar{y}}_{\text{country}}$ for country women.
>
> [Figure 9.2](#fig-chronic-loglik) marks the two estimates on the log-likelihood surface. Its curves join the coefficient values whose log-likelihood is 1, 2, 4, or 8 below the [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum). Each drop is twice the one before. A slice of the surface through its peak is close to a [parabola](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-parabola), so the width of a curve grows with the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of its drop. Equal steps would therefore crowd the outer curves together.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > total_town <- sum(chronic$conditions[chronic$country == 0])
> > total_country <- sum(chronic$conditions[chronic$country == 1])
> > n_town <- sum(chronic$country == 0)
> > n_country <- sum(chronic$country == 1)
> >
> > # The terms of the log-likelihood that depend on the coefficients
> > chronic_kernel <- function(b0, b1) {
> >   town_part <- total_town * b0 - n_town * exp(b0)
> >   country_part <- total_country * (b0 + b1) - n_country * exp(b0 + b1)
> >   town_part + country_part
> > }
> >
> > b0_grid <- seq(-0.4, 1, length.out = 141)
> > b1_grid <- seq(-1.7, 0.8, length.out = 141)
> > # Each drop doubles the one before, because equal steps would crowd the edges
> > drops <- c(-8, -4, -2, -1)
> >
> > chronic_surface <- expand.grid(b0 = b0_grid, b1 = b1_grid) |>
> >   dplyr::mutate(
> >     drop = chronic_kernel(b0, b1) - chronic_kernel(b0_hat, b1_hat)
> >   )
> >
> > ggplot2::ggplot(chronic_surface) +
> >   ggplot2::aes(x = b0, y = b1) +
> >   ggplot2::geom_contour(
> >     ggplot2::aes(z = drop, colour = ggplot2::after_stat(factor(level))),
> >     breaks = drops # check-unexplained-choices: allow
> >   ) +
> >   ggplot2::annotate("point", x = b0_hat, y = b1_hat, size = 2) +
> >   ggplot2::labs(
> >     x = "Intercept term",
> >     y = "Coefficient of country",
> >     colour = "Log-likelihood\nminus its maximum"
> >   )
> > ```
> >
> > [![Closed curves around one marked point, with the intercept term on the horizontal axis and the coefficient of country on the vertical axis.](Intro-to-GLMs_files/figure-revealjs/chronic-loglik-contours-1.png)](Intro-to-GLMs_files/figure-revealjs/chronic-loglik-contours-1.png "Figure 9.2: Contours of the log-likelihood of the chronic medical conditions model. The black dot marks the maximum likelihood estimates.")
> >
> > Figure 9.2: Contours of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the chronic medical conditions model. The black dot marks the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).

> **NOTE:**
>
> **Example 9.4 (Checking that the chronic medical conditions estimates are a maximum)**
>
> To confirm that the estimates in [Example 9.3](#exm-chronic-mle) [maximize](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), [differentiate](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) [Equation 9.4](#eq-chronic-score-intercept) and [Equation 9.5](#eq-chronic-score-slope) once more. The [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) applied to $\mu_i = {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 x_i\right\}\mathclose{}}$ gives $\frac{\partial \mu_i}{\partial \beta_0} = \mu_i$ and $\frac{\partial \mu_i}{\partial \beta_1} = x_i \mu_i$. The [second derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) are
>
> $$\begin{aligned}
> \frac{\partial^2 \ell}{\partial \beta_0^2}
> &= -\sum_{i=1}^{49} \mu_i
> && \text{(} \frac{\partial \mu_i}{\partial \beta_0} = \mu_i \text{)}
> \\
> \frac{\partial^2 \ell}{\partial \beta_0 \partial \beta_1}
> &= -\sum_{i=1}^{49} x_i \mu_i
> && \text{(} \frac{\partial \mu_i}{\partial \beta_1} = x_i \mu_i \text{)}
> \\
> \frac{\partial^2 \ell}{\partial \beta_1^2}
> &= -\sum_{i=1}^{49} x_i^2 \mu_i
> && \text{(} \frac{\partial \mu_i}{\partial \beta_1} = x_i \mu_i \text{)}
> \end{aligned}
> \tag{9.10}$$
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \stackrel{\text{def}}{=}{(1, x_i)}^{\top}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\stackrel{\text{def}}{=}{(\beta_0, \beta_1)}^{\top}$. The three second derivatives are the entries of the [Hessian matrix](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian):
>
> $$\begin{aligned}
> \underbrace{{\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}}_{2 \times 2}
> &= -\sum_{i=1}^{49} \mu_i \underbrace{\begin{pmatrix}1 & x_i \\ x_i & x_i^2\end{pmatrix}}_{2 \times 2}
> && \text{(collect the second derivatives)}
> \\
> &= -\sum_{i=1}^{49} \mu_i \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{2 \times 1} \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{1 \times 2}
> && \text{(product of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{ and } {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \text{)}
> \end{aligned}
> \tag{9.11}$$
>
> For any nonzero [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ with two entries,
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} {\ell''\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> &= -\sum_{i=1}^{49} \mu_i \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\right)\mathclose{}
> && \text{(substitute the Hessian)}
> \\
> &= -\sum_{i=1}^{49} \mu_i {\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}^{2}
> && \text{(} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{)}
> \\
> &< 0
> && \text{(every } \mu_i > 0 \text{, some } {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \neq 0 \text{)}
> \end{aligned}
> \tag{9.12}$$
>
> The last step holds because both groups contain women. If ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ were 0 for a town woman and for a country woman, both entries of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ would be 0. The log-likelihood is therefore [strictly concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-concave). The [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) that solves the two [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) is its unique [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum).

## 9.4 Step 3: Checking model adequacy

Dobson and Barnett [\[20, pp. 36–39\]](#ref-dobson4e) describe checking the adequacy of a [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by examining [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted): summaries of how far each observation falls from its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value). In a [generalized linear model](#def-glm) the outcome variance usually changes with the mean, so raw [differences](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $y_{i}- \hat{\mu}_i$ are not on a common scale. Dividing by an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) puts them on one.

For many of these models, the outcome [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is a function of the mean, its [variance function](../chapters/canonical-links.llms.md#def-variance-function) $V(\mu)$:

- for a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) outcome, $V(\mu) = \mu$;
- for a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) outcome, $V(\mu) = \mu(1 - \mu)$.

> **NOTE:**
>
> **Definition 9.1 (Pearson residual)**
>
> For [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in a [generalized linear model](#def-glm) with [variance function](../chapters/canonical-links.llms.md#def-variance-function) $V(\mu)$ and [dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) $\phi = 1$, the **Pearson residual** is
>
> $$r_i \stackrel{\text{def}}{=}\frac{y_i - \hat{\mu}_i}{\sqrt{V(\hat{\mu}_i)}}.
> \tag{9.13}$$
>
> [\[18, Ch. 7 and 8\]](#ref-dunn2018generalized)

> **NOTE:**
>
> **Definition 9.2 (Pearson chi-squared statistic)**
>
> The **Pearson chi-squared statistic** $X^2$ of a [generalized linear model](#def-glm) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [Pearson residuals](#def-pearson-residual-glm) $r_i$ of its $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [\[18, pp. 255, 299\]](#ref-dunn2018generalized):
>
> $$X^2 \stackrel{\text{def}}{=}\sum_{i=1}^{n} r_i^2
> \tag{9.14}$$

If the model is adequate and the fitted means are not too small, $X^2$ is approximately [chi-squared distributed](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) with $n- (p + 1)$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist), where $p + 1$ is the number of [regression coefficients](#def-linear-predictor), $\beta_0$ through $\beta_p$, so $X^2 / (n- (p + 1))$ should be close to 1. In some later chapters, $p$ already includes $\beta_0$, so the degrees of freedom there are $n- p$. A [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) well above 1 suggests [overdispersion](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion) [\[18, Ch. 7\]](#ref-dunn2018generalized). The [Overdispersion and Excess Zeros](../chapters/overdispersion-excess-zeros.llms.md) page returns to overdispersion.

> **NOTE:**
>
> **Example 9.5 (Pearson residuals for the chronic medical conditions model)** One town woman reports 4 conditions. Her [fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) is the mean of the town women in [Example 9.3](#exm-chronic-mle), $\hat{\mu}_i = 37/26$. Her [Pearson residual](#def-pearson-residual-glm) is
>
> $$\begin{aligned}
> r_i
> &= \frac{4 - 37/26}{\sqrt{37/26}}
> && \text{(Pearson residual with } V(\mu) = \mu\text{)}
> \\
> &\approx \frac{4 - 1.4231}{1.1929}
> && \text{(evaluate } 37/26 \text{ and its square root)}
> \\
> &\approx \frac{2.5769}{1.1929}
> && \text{(subtract)}
> \\
> &\approx 2.160
> && \text{(divide)}
> \end{aligned}
> \tag{9.15}$$
>
> Show R code
>
> ``` downlit
> r_pearson <- residuals(chronic_glm, type = "pearson")
> x2 <- sum(r_pearson^2)
> df_resid <- df.residual(chronic_glm)
> c(x2 = x2, df = df_resid, ratio = x2 / df_resid)
> #>        x2        df     ratio 
> #> 43.658945 47.000000  0.928914
> ```
>
> [Figure 9.3](#fig-chronic-pearson) plots all 49 Pearson residuals. The largest residual in absolute value is 2.184, and the Pearson chi-squared statistic is $X^2 \approx$ 43.66 on $49 - 2 =$ 47 residual degrees of freedom, so $X^2 / 47 \approx$ 0.929. No residual is extreme, and the ratio is below 1, so the data show no sign of more variability than the Poisson model allows. The fitted means are only about 1, so we use the ratio as a rough check and do not compare $X^2$ with a [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > chronic$pearson <- r_pearson
> > ggplot(chronic, aes(x = residence, y = pearson)) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_jitter(width = 0.1, height = 0) +
> >   labs(x = "Residence", y = "Pearson residual")
> > ```
> >
> > [![Dot plot of Pearson residuals for town women and country women, with a dashed line at 0. The residuals fall on a few levels, one for each number of conditions. The town levels run from about -1.2 to 2.2, and the country levels from about -1.0 to 2.2. Each group has a single residual above 2.](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-9-1.png)](Intro-to-GLMs_files/figure-revealjs/unnamed-chunk-9-1.png "Figure 9.3: Pearson residuals from the Poisson model for the chronic medical conditions data, by residence")
> >
> > Figure 9.3: Pearson residuals from the Poisson model for the chronic medical conditions data, by residence

## 9.5 Step 4: Inference

We finish with inference. The two main tools of inference are [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and [hypothesis tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) [\[20, p. 79\]](#ref-dobson4e). Hypothesis tests help to choose a model. To interpret a model, Dobson and Barnett [\[20, pp. 39–40\]](#ref-dobson4e) find an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) or confidence interval far more useful than a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value).

By [the central limit theorem for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle), in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), with covariance matrix approximated by the inverse of the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) $-{\ell''\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$. This approximation gives a 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for $\beta_{j}$:

$$\hat{\beta}_{j} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}
\tag{9.16}$$

Here ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \approx 1.96$ is the 97.5th [percentile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). The [Wald statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) for the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $\beta_{j} = 0$ is:

$$z_j \stackrel{\text{def}}{=}\frac{\hat{\beta}_{j}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}} % <!-- check-informal-definitions: allow: this recalls the Wald statistic, whose definition on sds is linked -->
\tag{9.17}$$

> **NOTE:**
>
> **Example 9.6 (Comparing town and country women)**
>
> In [Example 9.3](#exm-chronic-mle), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of each woman is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of her group. The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in a group therefore add up to the number of conditions in the group:
>
> $$\begin{aligned}
> \sum_{i:\, x_i = 0} \hat{\mu}_i
> &= n_{\text{town}} {\bar{y}}_{\text{town}}
> && \text{(add equal estimated means)}
> \\
> &= 37
> && \text{(conditions among the town women)}
> \\
> \sum_{i:\, x_i = 1} \hat{\mu}_i
> &= n_{\text{country}} {\bar{y}}_{\text{country}}
> && \text{(add equal estimated means)}
> \\
> &= 21
> && \text{(conditions among the country women)}
> \end{aligned}
> \tag{9.18}$$
>
> Substituting into the Hessian from [Example 9.4](#exm-chronic-concavity), the [observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) is
>
> $$\begin{aligned}
> \underbrace{-{\ell''\mathopen{}\left(\hat{\beta}\right)\mathclose{}}}_{2 \times 2}
> &= \sum_{i=1}^{49} \hat{\mu}_i \begin{pmatrix}1 & x_i \\ x_i & x_i^2\end{pmatrix}
> && \text{(Hessian of the log-likelihood)}
> \\
> &= \begin{pmatrix}
>   \sum_{i=1}^{49} \hat{\mu}_i & \sum_{i:\, x_i = 1} \hat{\mu}_i \\
>   \sum_{i:\, x_i = 1} \hat{\mu}_i & \sum_{i:\, x_i = 1} \hat{\mu}_i
> \end{pmatrix}
> && \text{(} x_i \in {\mathopen{}\left\{0, 1\right\}\mathclose{}} \text{, so } x_i^2 = x_i \text{)}
> \\
> &= \underbrace{\begin{pmatrix}58 & 21 \\ 21 & 21\end{pmatrix}}_{2 \times 2}
> && \text{(} 37 + 21 = 58 \text{)}
> \end{aligned}
> \tag{9.19}$$
>
> Its [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant) is $58 \cdot 21 - 21 \cdot 21 = 21 \cdot 37 = 777$, so its inverse is
>
> $$\begin{aligned}
> \underbrace{\mathopen{}\left[-{\ell''\mathopen{}\left(\hat{\beta}\right)\mathclose{}}\right]\mathclose{}^{-1}}_{2 \times 2}
> &= \frac{1}{777} \begin{pmatrix}21 & -21 \\ -21 & 58\end{pmatrix}
> && \text{(inverse of a } 2 \times 2 \text{ matrix)}
> \end{aligned}
> \tag{9.20}$$
>
> The lower-right entry is the estimated variance of $\hat{\beta}_1$:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}}
> &= \frac{58}{777}
> && \text{(lower-right entry)}
> \\
> &= \frac{37 + 21}{37 \cdot 21}
> && \text{(} 58 = 37 + 21 \text{, } 777 = 37 \cdot 21 \text{)}
> \\
> &= \frac{37}{37 \cdot 21} + \frac{21}{37 \cdot 21}
> && \text{(split the fraction over the sum)}
> \\
> &= \frac{1}{21} + \frac{1}{37}
> && \text{(divide out the shared factors)}
> \\
> &\approx 0.07465
> && \text{(arithmetic)}
> \end{aligned}
> \tag{9.21}$$
>
> so ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_1\right)\mathclose{}} \approx \sqrt{0.07465} \approx 0.2732$.
>
> Show R code
>
> ``` downlit
> se_b1 <- sqrt(1 / 21 + 1 / 37)
> ci_b1 <- b1_hat + c(-1, 1) * qnorm(0.975) * se_b1
> z_b1 <- b1_hat / se_b1
> p_b1 <- 2 * pnorm(-abs(z_b1))
> summary(chronic_glm)$coefficients
> #>              Estimate Std. Error  z value  Pr(>|z|)
> #> (Intercept)  0.352821   0.164399  2.14613 0.0318627
> #> country     -0.443793   0.273214 -1.62434 0.1043026
> ```
>
> - The 95% [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) for $\beta_1$ is from -0.979 to 0.092.
> - Exponentiating the estimate and the interval endpoints, the estimated ratio of the country mean to the town mean is ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_1\right\}\mathclose{}} \approx$ 0.642, with 95% confidence interval from 0.376 to 1.096.
> - The Wald statistic is $z \approx$ -1.624, with two-sided $p$-value $\approx$ 0.104.
>
> These hand calculations match the standard error, $z$ value, and $p$-value that [`summary()`](https://rdrr.io/r/base/summary.html) reports for `country`. On average, country women in this sample reported 36% fewer chronic conditions than town women, but the confidence interval for the ratio includes 1, so these data are also consistent with no difference in the mean number of conditions.

## 9.6 The parts of an analysis

Every statistical analysis combines several separate choices. [Table 9.3](#tbl-analysis-parts) lists the main ones, from the scientific question down to the arithmetic.

> **NOTE:**
>
> | Part | Question that it answers | Examples |
> |:---|:---|:---|
> | [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) | What do we want to know? | [average treatment effect](../chapters/causal-inference.llms.md#def-ate) |
> | study design | How do we get the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)? | [randomized trial](../chapters/causal-inference.llms.md#sec-causal-rct), [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) |
> | data structure | What does each record describe? | one person, or one visit |
> | causal model | Which variables affect which? | [causal diagram](../chapters/causal-inference.llms.md#sec-pred-sel-dag) |
> | [probability model](https://morrison-lab.github.io/sds/model-validation.html#def-distribution-model) | How does the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [outcome](#def-outcome) depend on the [covariates](#def-predictors)? | [generalized linear model](#def-glm) |
> | [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) framework | How do we turn the data into an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate)? | [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs), [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), [GEE](../chapters/marginal-models.llms.md#def-gee), [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) |
> | computation | Which calculations produce the estimate? | [Newton-Raphson](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson), [Gibbs sampler](../chapters/mcmc.llms.md#def-gibbs-sampler) |
> | numerical implementation | How does the computer do each step? | [QR](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#thm-qr) or [Cholesky](https://morrison-lab.github.io/lads/linear-algebra-cholesky.html#thm-cholesky) factorization |
>
> Table 9.3: The parts of a statistical analysis

The two choices that are easiest to confuse are the [probability model](https://morrison-lab.github.io/sds/model-validation.html#def-distribution-model) and the [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) framework. The model says how the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) depend on the parameters. The estimation framework says how we use the data to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) those parameters. We can fit one model by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs) or with [Bayesian](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) methods, and we can use either framework for many models.

When two analyses of the same data disagree, comparing them part by part shows where they differ.

> **NOTE:**
>
> **Example 9.7 (The parts of the beetle analysis)**
>
> Here are the parts of the [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) analysis in [Figure 6.9](#fig-beetles4b), which uses [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from Bliss [\[11\]](#ref-bliss1935beetles):
>
> - **[Estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand)**: the dose that kills half of the beetles.
> - **Study design**: an experiment in which each of 8 groups of beetles got one dose of carbon disulphide for five hours.
> - **Data structure**: one record per group, with the dose, the number of beetles, and the number that died.
> - **Causal model**: the dose affects whether a beetle dies. Nothing about the beetles affects their dose, because the experimenter set it.
> - **[Probability model](https://morrison-lab.github.io/sds/model-validation.html#def-distribution-model)**: [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcomes](#def-outcome), with a [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) [link](#def-link-function) and a [linear predictor](#def-linear-predictor) in `dose`, the base-10 [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of the dose.
> - **[Estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) framework**: [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs).
> - **Computation**: [iteratively reweighted least squares](../chapters/fitting-logistic-regression-models.llms.md#def-irls), which [`glm()`](https://rdrr.io/r/stats/glm.html) uses.
> - **Numerical implementation**: a [QR factorization](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#thm-qr) at each step, which [`glm()`](https://rdrr.io/r/stats/glm.html) stores in its result as `qr`.

> **NOTE:**
>
> **Example 9.8 (Changing one part of the beetle analysis at a time)**
>
> We start from the analysis in [Example 9.7](#exm-analysis-parts) and change one part at a time.
>
> If the [link function](#def-link-function) is $g$, then the dose that kills a [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) $p$ of the beetles is $10^x$ mg/L, where $x$ solves ${g\mathopen{}\left(p\right)\mathclose{}} = \beta_0 + \beta_1 x$:
>
> Show R code
>
> ``` downlit
> lethal_dose <- function(b, link = "logit", p = 0.5) {
>   10^((make.link(link)$linkfun(p) - b[[1]]) / b[[2]])
> }
>
> # Numerical implementation: Newton-Raphson steps with a Cholesky factorization
> x <- model.matrix(~dose, data = beetles)
> b_cholesky <- c(0, 0)
> for (step in 1:10) {
>   p <- plogis(drop(x %*% b_cholesky))
>   score <- crossprod(x, beetles$died - beetles$n * p)
>   information <- crossprod(x, x * beetles$n * p * (1 - p))
>   newton_step <- drop(chol2inv(chol(information)) %*% score)
>   b_cholesky <- b_cholesky + newton_step
> }
>
> # Computation: a general-purpose optimizer
> neg_loglik <- function(b) {
>   p <- plogis(b[1] + b[2] * beetles$dose)
>   -sum(dbinom(beetles$died, beetles$n, p, log = TRUE))
> }
> fit_optim <- optim(
>   c(0, 0), neg_loglik,
>   method = "BFGS", control = list(maxit = 1000, reltol = 1e-14)
> )
>
> # Estimation framework: least squares on the observed proportions
> fit_ls <- nls(
>   pct ~ plogis(b0 + b1 * dose),
>   data = beetles, start = list(b0 = -60, b1 = 34)
> )
>
> # Probability model: complementary log-log link
> cloglog_family <- binomial(link = "cloglog")
> fit_cloglog <- update(beetles_glm_grouped, family = cloglog_family)
>
> # Stop if any of the fits did not converge
> stopifnot(
>   beetles_glm_grouped$converged,
>   max(abs(newton_step)) < 1e-8,
>   fit_optim$convergence == 0,
>   fit_ls$convInfo$isConv,
>   fit_cloglog$converged
> )
>
> b_original <- coef(beetles_glm_grouped)
> half_dose <- lethal_dose(b_original)
> lethal_dose_90pct <- lethal_dose(b_original, p = 0.9)
> half_dose_cholesky <- lethal_dose(b_cholesky)
> half_doses <- c(
>   original = half_dose,
>   cholesky = half_dose_cholesky,
>   optim = lethal_dose(fit_optim$par),
>   ls = lethal_dose(coef(fit_ls)),
>   cloglog = lethal_dose(coef(fit_cloglog), link = "cloglog"),
>   dose_90 = lethal_dose_90pct
> )
> half_doses <- sprintf("%.2f", half_doses) |> setNames(names(half_doses))
> ```
>
> > **NOTE:**
> >
> > | Part that we change | New choice | [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) dose (mg/L) |
> > |:---|:---|---:|
> > | none | (the original analysis) | 59.12 |
> > | numerical implementation | [Cholesky](https://morrison-lab.github.io/lads/linear-algebra-cholesky.html#thm-cholesky) factorization | 59.12 |
> > | computation | general-purpose optimizer, [`optim()`](https://rdrr.io/r/stats/optim.html) | 59.12 |
> > | [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) framework | [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) | 59.73 |
> > | [probability model](https://morrison-lab.github.io/sds/model-validation.html#def-distribution-model) | [complementary log-log link](#def-cloglog-link) ([Table 10.2](#tbl-glm-links)) | 60.08 |
> > | [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) | dose that kills 90% of the beetles | 68.52 |
> >
> > Table 9.4: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) lethal dose for the beetles after changing one part of the analysis
>
> In [Table 9.4](#tbl-change-analysis-part), changing how we compute the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) does not change its first two decimal places. Changing the [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) framework or the [probability model](https://morrison-lab.github.io/sds/model-validation.html#def-distribution-model) does. Changing the [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) answers a different question.

# 10 Choosing a model

The choice of statistical model depends on several considerations, primary among which is the type of response variable.

- Measured [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) values such as protein level, age, or weight can usually be modeled using [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), possibly after applying a [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) transformation.

- Patient [survival times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event), which may be [right-censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), call for [time-to-event](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) methods such as [Kaplan-Meier estimation](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) or [Cox proportional hazards regression](../chapters/proportional-hazards-models.llms.md#def-ph-model).

- If the [outcome](#def-outcome) is [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) (0/1), we can use [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression).

- If the outcome is a [count](https://morrison-lab.github.io/sds/data.html#def-count), we can use [Poisson regression](../chapters/count-regression.llms.md).

- If count data exhibit greater [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) than assumed under the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) model, we can use [negative binomial](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) regression or [overdispersed](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion) Poisson models.

- Other outcome structures correspond to other families within the [generalized linear model](#def-glm) framework.

In generalized linear modeling, we specify a [linear predictor](#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of the same form as in linear regression. In principle, a linear predictor can yield any real value, whether positive, negative, or zero.

We then select an appropriate [outcome distribution](#def-outcome-distribution) matched to the data type:

- [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) for unbounded continuous values
- [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) for positive continuous quantities
- [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var)
- [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) for counts

Finally, we specify a [link function](#def-link-function) $g$ that takes the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the outcome, $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$, to the linear predictor. The [inverse link function](#def-inverse-link) ${g^{-1}}$ takes the linear predictor back to the mean.

Some [links](#def-link-function) take the allowed [means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) onto the whole real line, so every value of the linear predictor gives an allowed mean. In [Table 10.2](#tbl-glm-links), these links are:

- `logit`, `probit`, `cauchit`, and `cloglog`, for a mean between 0 and 1
- `log`, for a mean that can be any positive value
- `identity`, for a mean that can be any real value

For a positive mean, the `inverse`, `1/mu^2`, and `sqrt` links produce only positive values. A model with one of these links needs [coefficients](#def-linear-predictor) that keep the linear predictor positive.

- Standard linear regression uses the [identity link](#def-link-function) and assumes a Gaussian outcome distribution. The identity link is ${g\mathopen{}\left(\mu\right)\mathclose{}} \stackrel{\text{def}}{=}\mu$.

- When predicting an inherently positive outcome, a [log link](#def-link-function) is often appropriate, since its [inverse link function](#def-inverse-link) gives only positive means. The log link is ${g\mathopen{}\left(\mu\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$. Its inverse link function is ${{g^{-1}}\mathopen{}\left(\eta\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$.

- An alternative to fitting a generalized linear model with a log link is to apply a log transformation directly to the outcome. The two models describe different quantities: a log link models the log of the mean outcome, and the transformation models the mean of the log outcome. So transforming the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) of the second model back with an [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) does not [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean outcome. If the log outcome has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), the back-transformed predictions estimate the [median](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) outcome [\[3, p. 314\]](#ref-vittinghoff2e). [Example: Gamma regression compared with a model for log copper](../chapters/parametric-survival-models.llms.md#exm-gamma-vs-log-outcome) compares the two models on the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Also, log-transforming the outcome works for positive continuous measurements, but it cannot be applied directly to binary outcomes or to count outcomes that can equal zero.

[Table 10.1](#tbl-glm-families) lists the outcome families available in R’s [`glm()`](https://rdrr.io/r/stats/glm.html) function. For each family, it gives the default link and the other links that the family lists by name. Each family also accepts the quoted name of any other link in [Table 10.2](#tbl-glm-links), as in `poisson(link = "inverse")`. That second table defines each link function.

> **NOTE:**
>
> | Family | Default [link](#def-link-function) | Other links |
> |----|----|----|
> | `gaussian` | `identity` | `log`, `inverse` |
> | `binomial` | `logit` | `probit`, `cauchit`, `log`, `cloglog`, `identity` |
> | `Gamma` | `inverse` | `identity`, `log` |
> | `inverse.gaussian` | `1/mu^2` | `inverse`, `identity`, `log` |
> | `poisson` | `log` | `identity`, `sqrt` |
> | `quasi` | `identity` | `logit`, `probit`, `cloglog`, `inverse`, `log`, `1/mu^2`, `sqrt` |
> | `quasibinomial` | `logit` | `probit`, `cauchit`, `log`, `cloglog`, `identity` |
> | `quasipoisson` | `log` | `identity`, `sqrt` |
>
> Table 10.1: Families available in R’s [`glm()`](https://rdrr.io/r/stats/glm.html), and the links that each one lists by name, in R 4.6

> **NOTE:**
>
> | Name | [Domain](https://morrison-lab.github.io/mcs/chapters/functions.html#def-domain) | [Range](https://morrison-lab.github.io/mcs/chapters/functions.html#def-range) | [Link Function](#def-link-function) | [Inverse Link Function](#def-inverse-link) |
> |----|----|----|----|----|
> | `identity` | $(-\infty, \infty)$ | $(-\infty, \infty)$ | $\eta= \mu$ | $\mu= \eta$ |
> | `log` | $(0,\infty)$ | $(-\infty, \infty)$ | $\eta= {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$ | $\mu= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$ |
> | `inverse` | $(0, \infty)$ | $(0,\infty)$ | $\eta= 1/\mu$ | $\mu= 1/\eta$ |
> | `logit` | $(0,1)$ | $(-\infty, \infty)$ | $\eta= {\operatorname{log}\mathopen{}\left\{\mu/(1-\mu)\right\}\mathclose{}}$ | $\mu= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}/(1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}})$ |
> | `probit` | $(0,1)$ | $(-\infty, \infty)$ | $\eta= {\Phi^{-1}}(\mu)$ | $\mu= \Phi(\eta)$ |
> | `cauchit` | $(0,1)$ | $(-\infty, \infty)$ | $\eta= \tan\mathopen{}\left(\pi\mathopen{}\left(\mu- \frac{1}{2}\right)\mathclose{}\right)\mathclose{}$ | $\mu= \frac{1}{2} + \frac{1}{\pi}\arctan\mathopen{}\left(\eta\right)\mathclose{}$ |
> | `cloglog` | $(0,1)$ | $(-\infty, \infty)$ | $\eta= {\operatorname{log}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{1-\mu\right\}\mathclose{}}\right\}\mathclose{}}$ | $\mu= 1-{\operatorname{exp}\mathopen{}\left\{-{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}$ |
> | `1/mu^2` | $(0,\infty)$ | $(0, \infty)$ | $\eta= 1/\mu^2$ | $\mu= 1/\sqrt{\eta}$ |
> | `sqrt` | $(0,\infty)$ | $(0,\infty)$ | $\eta= \sqrt{\mu}$ | $\mu= \eta^2$ |
>
> Table 10.2: Link functions available in R’s [`glm()`](https://rdrr.io/r/stats/glm.html). Each one takes the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu$ to the [linear predictor](#def-linear-predictor) $\eta$.

> **NOTE:**
>
> **Example 10.1 (Matching outcomes to families and links)**
>
> Each [outcome](#def-outcome) in [Table 10.3](#tbl-choose-family) calls for a different choice of family and [link](#def-link-function).
>
> > **NOTE:**
> >
> > | Outcome | Data type | Family | Link |
> > |:---|:---|:---|:---|
> > | systolic blood pressure (mmHg) | continuous, unbounded in practice | Gaussian | identity |
> > | whether a participant develops diabetes during follow-up | binary | binomial | logit |
> > | number of chronic medical conditions ([Example 9.2](#exm-chronic-spec)) | count | Poisson | log |
> > | hospital length of stay (days), measured continuously | positive and right-skewed | gamma | log |
> >
> > Table 10.3: Four [outcomes](#def-outcome), with a suitable family and [link](#def-link-function) for each.
>
> For the last outcome, [`glm()`](https://rdrr.io/r/stats/glm.html) also accepts the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) [link](#def-link-function), `"inverse"`, which is the [canonical link](../chapters/canonical-links.llms.md#def-canonical-link) of the [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) family. But the [log link](#def-link-function) keeps the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) positive for every value of the [linear predictor](#def-linear-predictor) and makes ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$ a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), as in [Example 9.2](#exm-chronic-spec).

[Figure 10.1](#fig-glm-links) draws the [inverse link](#def-inverse-link) for each [link](#def-link-function) in [Table 10.2](#tbl-glm-links). The curves turn a [linear predictor](#def-linear-predictor) into a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation):

- *Any mean.* The `identity` link leaves the linear predictor unchanged, so the mean can be negative.
- *A mean between 0 and 1.* All four curves stay between 0 and 1. The `logit`, `probit`, and `cauchit` curves have the same shape on both sides of their middle, where the linear predictor is 0 and the mean is 0.5. The `cloglog` curve does not: its mean at $\eta= 0$ is 0.63, and it approaches 1 faster than it approaches 0. The `cauchit` curve approaches 0 and 1 the most slowly.
- *A positive mean.* The `log` link allows every value of $\eta$, including negative ones. The other three curves are drawn only for $\eta> 0$, as [Table 10.2](#tbl-glm-links) requires. The `inverse` and `1/mu^2` curves fall as $\eta$ increases, so a larger linear predictor gives a smaller mean.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # the inverse link: from the linear predictor eta to the mean mu
> link_curve <- function(link, panel, label_at, from = -4, label_vjust = 0.5) {
>   eta <- c(seq(from, 4, by = 0.01), label_at)
>   n_eta <- length(eta)
>   no_label <- rep(NA, n_eta - 1)
>   label <- c(no_label, link)
>   data.frame(
>     link = link,
>     panel = panel,
>     eta = eta,
>     mu = make.link(link)$linkinv(eta),
>     label = label,
>     label_vjust = label_vjust
>   )
> }
> panels <- c("Any mean", "Means between 0 and 1", "Positive means")
> # this label sits under its curve, so that the slow approach to 1 stays visible
> cauchit_curve <- link_curve(
>   "cauchit",
>   panels[2],
>   label_at = 3.1,
>   label_vjust = 1.7
> )
> glm_links <- rbind(
>   link_curve("identity", panels[1], label_at = 1.5),
>   link_curve("logit", panels[2], label_at = -2),
>   link_curve("probit", panels[2], label_at = 1.2),
>   cauchit_curve,
>   link_curve("cloglog", panels[2], label_at = -0.5),
>   link_curve("log", panels[3], label_at = -0.5),
>   link_curve("inverse", panels[3], label_at = 0.4, from = 0.01),
>   link_curve("1/mu^2", panels[3], label_at = 3.2, from = 0.01),
>   link_curve("sqrt", panels[3], label_at = 1.9, from = 0.01)
> )
> glm_links$panel <- factor(glm_links$panel, levels = panels)
> stopifnot(
>   make.link("logit")$linkinv(0) == 0.5,
>   make.link("probit")$linkinv(0) == 0.5,
>   make.link("cauchit")$linkinv(0) == 0.5
> )
>
> glm_links |>
>   dplyr::filter(panel != panels[3] | mu <= 4) |>
>   ggplot() +
>   aes(x = eta, y = mu, colour = link) +
>   geom_line(linewidth = 0.8) +
>   geom_label(aes(label = label, vjust = label_vjust), na.rm = TRUE, size = 3) +
>   facet_wrap(~panel, scales = "free_y") +
>   labs(
>     x = expression("Linear predictor, " * eta),
>     y = expression("Mean, " * mu)
>   ) +
>   theme(legend.position = "none")
> ```
>
> [![Three panels plot the mean against the linear predictor from -4 to 4. In the first, the identity link is a straight line through the origin. In the second, the logit, probit, cauchit, and cloglog curves are S-shaped; logit, probit, and cauchit cross at a mean of 0.5 where the linear predictor is 0, and cloglog is higher there. At both ends the cauchit curve is the farthest from 0 and 1: its mean is 0.08 at -4 and 0.92 at 4. In the third, the log curve rises for all values of the linear predictor, the sqrt curve rises from 0, and the inverse and 1/mu^2 curves fall toward 0.](Intro-to-GLMs_files/figure-revealjs/glm-links-1.png)](Intro-to-GLMs_files/figure-revealjs/glm-links-1.png "Figure 10.1: The inverse links available in R’s glm(), grouped by the means that they allow.")
>
> Figure 10.1: The [inverse links](#def-inverse-link) available in R’s [`glm()`](https://rdrr.io/r/stats/glm.html), grouped by the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) that they allow.

> **NOTE:**
>
> **Example 10.2 (A mean that no link function makes linear)** Six people received an injection of the drug indomethacin, and its concentration in their blood plasma was measured eleven times over the next eight hours [\[29\]](#ref-kwan1976indomethacin). R’s `Indometh` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold the measurements, and we use those of Subject 1.
>
> The concentration fell fast at first and slowly later. A common model for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) concentration $x$ hours after the injection is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [exponential functions](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) [\[3, Sec. 8.3.5\]](#ref-vittinghoff2e):
>
> $$\mu(x) = \beta_1 {\operatorname{exp}\mathopen{}\left\{-{\lambda}_1 x\right\}\mathclose{}} + \beta_2 {\operatorname{exp}\mathopen{}\left\{-{\lambda}_2 x\right\}\mathclose{}}
> \tag{10.1}$$
>
> With only the first term, the [log link](#def-link-function) would give a [linear predictor](#def-linear-predictor):
>
> $${\operatorname{log}\mathopen{}\left\{\beta_1 {\operatorname{exp}\mathopen{}\left\{-{\lambda}_1 x\right\}\mathclose{}}\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\beta_1\right\}\mathclose{}} - {\lambda}_1 x
> \tag{10.2}$$
>
> The [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of a sum of two terms does not split into two logarithms. A function that makes the mean in [Equation 10.1](#eq-two-exponentials) linear in $x$ depends on the four unknown [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and a [link function](#def-link-function) may not depend on them. So the model is not a [generalized linear model](#def-glm).
>
> R’s [`nls()`](https://rdrr.io/r/stats/nls.html) function [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the parameters by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). It needs a starting guess for each one:
>
> Show R code
>
> ``` downlit
> first_subject <- datasets::Indometh |>
>   tibble::as_tibble() |>
>   dplyr::filter(Subject == 1)
> two_exponentials <- conc ~
>   fast_start * exp(-fast_rate * time) + slow_start * exp(-slow_rate * time)
> starting_guesses <- list(
>   fast_start = 2,
>   fast_rate = 2,
>   slow_start = 0.2,
>   slow_rate = 0.2
> )
> drug_model <- nls(
>   two_exponentials,
>   data = first_subject,
>   start = starting_guesses
> )
> coef(drug_model)
> #> fast_start  fast_rate slow_start  slow_rate 
> #>   2.029278   1.784949   0.191548   0.167331
> ```
>
> At these [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), the first term halves every 0.4 hours and the second every 4.1 hours. [Figure 10.2](#fig-nonlinear-mean) compares this model with a generalized linear model for the same data. With its [log link](#def-link-function), the generalized linear model is a straight [line](https://morrison-lab.github.io/lads/linear-algebra-affine-maps.html#def-hyperplane) on a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) axis, so it cannot follow the bend in the measurements.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > gamma_family <- Gamma(link = "log")
> > log_link_model <- glm(
> >   conc ~ time,
> >   data = first_subject,
> >   family = gamma_family
> > )
> > stopifnot(log_link_model$converged)
> > hours <- seq(0.25, 8, by = 0.05)
> > curve_data <- tibble::tibble(time = hours)
> > curve_data$`two exponentials` <- predict(
> >   drug_model,
> >   newdata = curve_data
> > )
> > curve_data$`log link` <- predict(
> >   log_link_model,
> >   newdata = curve_data,
> >   type = "response"
> > )
> > fitted_curves <- curve_data |>
> >   tidyr::pivot_longer(
> >     cols = -time,
> >     names_to = "model",
> >     values_to = "conc"
> >   ) |>
> >   labelled::set_variable_labels(
> >     time = "Hours after the injection",
> >     conc = "Concentration (mcg/ml)",
> >     model = "Model"
> >   )
> > fitted_curves |>
> >   ggplot() +
> >   aes(
> >     x = time,
> >     y = conc
> >   ) +
> >   geom_line(
> >     aes(
> >       color = model,
> >       linetype = model
> >     )
> >   ) +
> >   geom_point(data = first_subject) +
> >   scale_y_log10() +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Drug concentration against time on a log axis, with eleven points. The points fall steeply for two hours and then level off. The curve for two exponentials bends with them. The straight line for the log link lies below the first points, above the points from one to five hours, and below the last point.](Intro-to-GLMs_files/figure-revealjs/indomethacin-curves-1.png)](Intro-to-GLMs_files/figure-revealjs/indomethacin-curves-1.png "Figure 10.2: The points are the concentrations of indomethacin in the blood plasma of one person, on a log axis. The curves are the fitted means of two models:  a sum of two exponential functions, and a generalized linear model with a gamma outcome distribution and a log link.")
> >
> > Figure 10.2: The [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) are the concentrations of indomethacin in the blood plasma of one person, on a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) axis. The curves are the [fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value) of two models: a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [exponential functions](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function), and a [generalized linear model](#def-glm) with a [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) [outcome distribution](#def-outcome-distribution) and a [log link](#def-link-function).

# Exercises

> **NOTE:**
>
> **Exercise 10.1 (Identifying GLM components)** (adapted from Dobson and Barnett [\[20\]](#ref-dobson4e), Chapter 3, and Dunn and Smyth [\[18\]](#ref-dunn2018generalized), Chapter 5)
>
> A [GLM](#def-glm) has three components: the [outcome distribution](#def-outcome-distribution), the [link function](#def-link-function) $g$, and the [linear predictor](#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.
>
> Consider modeling the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) (disease/no disease) as a function of continuous predictors, using the logit link.
>
> Identify the three components of the GLM.

> **NOTE:**
>
> *Solution*. Logistic regression:
>
> 1.  **[Outcome distribution](#def-outcome-distribution)**: $Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Bernoulli}(\pi_i)$
> 2.  **[Link function](#def-link-function)**: logit link, ${g\mathopen{}\left(\pi\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\pi/(1-\pi)\right\}\mathclose{}}$
> 3.  **[Linear predictor](#def-linear-predictor)**: $\eta_i = \beta_0 + \beta_1 x_{i1} + \cdots + \beta_p x_{ip}$
>
> The mean function (inverse link) is: $\pi_i = \operatorname{expit}(\eta_i) = \frac{\text{e}^{\eta_i}}{1 + \text{e}^{\eta_i}}$.

> **NOTE:**
>
> **Exercise 10.2 (Identifying GLM components for count data)** Consider modeling [count data](https://morrison-lab.github.io/sds/data.html#def-count) (the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) that each person has during one year of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up)) as a function of continuous predictors, using the log link.
>
> Identify the three components of the [GLM](#def-glm), as in [Exercise 10.1](#exr-prac-glm-components).

> **NOTE:**
>
> *Solution*. [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) (log-linear) regression:
>
> 1.  **[Outcome distribution](#def-outcome-distribution)**: $Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Pois}(\mu_i)$
> 2.  **[Link function](#def-link-function)**: [log link](#def-link-function), ${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$
> 3.  **[Linear predictor](#def-linear-predictor)**: $\eta_i = \beta_0 + \beta_1 x_{i1} + \cdots + \beta_p x_{ip}$
>
> The [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) is the [inverse link](#def-inverse-link) applied to the linear predictor: $\mu_i = \text{e}^{\eta_i}$.

> **NOTE:**
>
> **Exercise 10.3 (Identifying GLM components for a positive outcome)** Consider modeling a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var), strictly positive [outcome](#def-outcome) using a gamma distribution and [log link](#def-link-function).
>
> Identify the three components of the [GLM](#def-glm), as in [Exercise 10.1](#exr-prac-glm-components).

> **NOTE:**
>
> *Solution*. Gamma regression with log link:
>
> 1.  **[Outcome distribution](#def-outcome-distribution)**: $Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \ \sim_{\perp\!\!\!\perp}\ \text{Gamma}(\text{mean} = \mu_i)$, with the same shape [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)
> 2.  **[Link function](#def-link-function)**: [log link](#def-link-function), ${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$
> 3.  **[Linear predictor](#def-linear-predictor)**: $\eta_i = \beta_0 + \beta_1 x_{i1} + \cdots + \beta_p x_{ip}$
>
> The [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) is: $\mu_i = \text{e}^{\eta_i}$.

# References

\[1\]

H. Wickham, M. Çetinkaya-Rundel, and G. Grolemund, *R for data science*. " O’Reilly Media, Inc.", 2023. Available: <https://r4ds.hadley.nz/>

\[2\]

P. Dalgaard, *Introductory statistics with r*. New York, NY: Springer New York, 2008. Available: <https://link.springer.com/book/10.1007/978-0-387-79054-1>

\[3\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[4\]

D. G. Kleinbaum, L. L. Kupper, A. Nizam, K. Muller, and E. Rosenberg, *Applied regression analysis and other multivariable methods*, 5th ed. Cengage Learning, 2014. Available: <https://www.cengage.com/c/applied-regression-analysis-and-other-multivariable-methods-5e-kleinbaum/9781285051086/>

\[5\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[6\]

Wikipedia contributors, “Causal inference — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Causal_inference>

\[7\]

J. Neyman, “On the application of probability theory to agricultural experiments. Essay on principles. Section 9,” *Statistical Science*, vol. 5, no. 4, pp. 465–472, 1990, doi: [10.1214/ss/1177012031](https://doi.org/10.1214/ss/1177012031).

\[8\]

D. B. Rubin, “Estimating causal effects of treatments in randomized and nonrandomized studies,” *Journal of Educational Psychology*, vol. 66, no. 5, pp. 688–701, 1974, doi: [10.1037/h0037350](https://doi.org/10.1037/h0037350).

\[9\]

M. A. Hernán and J. M. Robins, *Causal inference: What if*. Chapman & Hall/CRC, 2020. Available: <https://www.hsph.harvard.edu/miguel-hernan/causal-inference-book/>

\[10\]

A. M. Horst, A. P. Hill, and K. B. Gorman, *palmerpenguins: Palmer Archipelago (Antarctica) penguin data*. 2020. doi: [10.5281/zenodo.3960218](https://doi.org/10.5281/zenodo.3960218).

\[11\]

C. I. Bliss, “The calculation of the dosage-mortality curve,” *Annals of Applied Biology*, vol. 22, no. 1, pp. 134–167, 1935, doi: [10.1111/j.1744-7348.1935.tb07713.x](https://doi.org/10.1111/j.1744-7348.1935.tb07713.x).

\[12\]

Wikipedia contributors, “Regression analysis — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Regression_analysis>

\[13\]

Wiktionary contributors, “Outcome — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/outcome>

\[14\]

Wiktionary contributors, “Event — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/event>

\[15\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[16\]

Wiktionary contributors, “Predictor variable — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/predictor_variable>

\[17\]

Wikipedia contributors, “Dependent and independent variables — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Dependent_and_independent_variables>

\[18\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[19\]

Wikipedia contributors, “Linear predictor function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Linear_predictor_function>

\[20\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[21\]

Wikipedia contributors, “Link function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Link_function>

\[22\]

Wiktionary contributors, “Inverse — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/inverse>

\[23\]

Wiktionary contributors, “Link — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/link>

\[24\]

Wikipedia contributors, “Generalized linear model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Generalized_linear_model>

\[25\]

Wiktionary contributors, “GLM — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/GLM>

\[26\]

Wiktionary contributors, “Interaction — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/interaction>

\[27\]

Wikipedia contributors, “Interaction (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Interaction_(statistics)>

\[28\]

Wiktionary contributors, “Coefficient — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/coefficient>

\[29\]

K. C. Kwan, G. O. Breault, E. R. Umbenhauer, F. G. McMahon, and D. E. Duggan, “Kinetics of indomethacin absorption, elimination, and enterohepatic circulation in man,” *Journal of Pharmacokinetics and Biopharmaceutics*, vol. 4, no. 3, pp. 255–280, 1976, doi: [10.1007/BF01063617](https://doi.org/10.1007/BF01063617).

Back to top

## Footnotes

[^1]: Time permitting.

[^2]: The “~” (“tilde”) symbol in the notation $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ indicates that $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}$ is a [column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector). See [the notation page of the lab’s math notes](https://morrison-lab.github.io/mds/notation.html) for a table of notation used in these notes.
