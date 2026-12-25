# Predictor Selection

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Choosing which variables to include in a regression model

Published

Last modified: 2026-12-25: 3:36:54 (UTC)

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
options(digits = 6)

panderOptions("big.mark", ",")
pander::panderOptions("table.emphasize.rownames", FALSE)
pander::panderOptions("table.split.table", Inf)
# use the `filter()` function from dplyr() by default
conflicts_prefer(dplyr::filter)
legend_text_size <- 9
run_graphs <- TRUE
```

# Acknowledgements

This content is adapted from:

- [\[1, Ch. 10\]](#ref-vittinghoff2e)
- [\[2\]](#ref-heinze2018variable)

# 1 Introduction

## 1.1 Why predictor selection matters

In regression modeling, we often have many potential predictors available, but including too many predictors can cause problems:

- **[Overfitting](#def-overfitting)**: the model fits noise in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) and predicts poorly for new data.
- **[Multicollinearity](#def-collinearity)**: highly [correlated](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) predictors make coefficients unstable and hard to interpret.
- **Loss of precision**: including unnecessary predictors increases [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE).

On the other hand, excluding important predictors can lead to:

- **[Confounding](../chapters/causal-inference.llms.md#def-confounding-obs) bias**: omitting a common cause of the exposure and outcome distorts the estimated association.
- **Reduced power**: failing to adjust for strong predictors of the outcome can reduce statistical power.

## 1.2 Strategies for predictor selection

Vittinghoff et al. [\[1, Ch. 10\]](#ref-vittinghoff2e) describes several general approaches to predictor selection:

1.  **Science-driven (purposeful) selection**: Use subject-matter knowledge and a [causal diagram (DAG)](../chapters/causal-inference.llms.md#sec-pred-sel-dag) to identify which variables to include. Science-driven selection is the preferred approach when the goal is causal inference.

2.  **Testing-based selection**: Use statistical tests to decide which predictors to include. Examples include forward selection, backward elimination, and stepwise selection. These methods have well-known problems and should be used with caution (see [Section 7](#sec-pred-sel-stepwise)).

3.  **Criterion-based selection**: Compare models using information criteria such as [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) or [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic). These criteria balance model fit against complexity (see [Section 8](#sec-pred-sel-aic-bic)).

4.  **Penalized regression**: Use regularization methods (such as the LASSO) that shrink coefficients toward zero, effectively performing selection and estimation simultaneously (see [Section 9](#sec-pred-sel-lasso)).

## 1.3 The role of subject-matter knowledge

Regardless of which selection strategy is used, subject-matter knowledge should guide model building.

A regression model can only tell us about *associations* — whether certain predictors are correlated with the outcome in our data. It cannot, on its own, tell us whether those associations reflect causal effects.

To draw causal conclusions, we need:

1.  A causal model (such as a DAG) specifying assumed causal relationships.
2.  Appropriate adjustment for [confounders](../chapters/causal-inference.llms.md#def-confounder).
3.  Careful avoidance of adjusting for [mediators](../chapters/causal-inference.llms.md#def-mediator) or [colliders](../chapters/causal-inference.llms.md#def-collider).

These concepts are discussed in the [causal inference chapter](../chapters/causal-inference.llms.md#sec-pred-sel-dag).

# 2 Inferential Goals

## 2.1 Explaining, predicting, and describing

A [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) can be built to explain, to [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), or to describe, and the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can need a different model for each purpose [\[3\]](#ref-shmueli2010explain). [An earlier chapter](../chapters/Intro-to-GLMs.llms.md#sec-pred-inf-causal) introduces [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), [statistical inference](https://morrison-lab.github.io/sds/inference.html#def-inference), and causal inference. Here we look at what the purpose changes when we choose [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

> **NOTE:**
>
> **Definition 1 (Explanatory modeling)**  
>
> **Explanatory modeling** is “the use of statistical models for testing causal explanations” [\[3, Sec. 1.1\]](#ref-shmueli2010explain), [\[4\]](#ref-wiktionary_explanatory), [\[5\]](#ref-wiktionary_modeling). A [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is explanatory when it addresses a causal question.

> **NOTE:**
>
> **Example 1 (Testing whether glucose treatment prevents complications)** Researchers in the UK Prospective Diabetes Study randomized 3,867 patients with newly diagnosed type 2 diabetes to intensive or conventional treatment of their blood glucose, and compared the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of complications in the two groups [\[6\]](#ref-ukpds1998intensive). Its analysis is [explanatory modeling](#def-explanatory-modeling), because it asks about a cause: does lowering blood glucose prevent complications?

[Predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) has a different purpose: “[predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) new or future [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)” [\[3, Sec. 1.2\]](#ref-shmueli2010explain). A third kind of modeling does neither.

> **NOTE:**
>
> **Definition 2 (Descriptive modeling)**  
>
> **Descriptive modeling** is modeling “aimed at summarizing or representing the data structure in a compact manner” [\[3, Sec. 1.3\]](#ref-shmueli2010explain), [\[5\]](#ref-wiktionary_modeling), [\[7\]](#ref-wiktionary_descriptive). A [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is descriptive when it summarizes an association, rather than supporting a causal conclusion or a [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction).

> **NOTE:**
>
> **Example 2 (Summarizing how blood pressure varies with age)**  
>
> Show R code
>
> ``` downlit
> sbp_data <-
>   rmb::hers |>
>   haven::zap_labels() |>
>   dplyr::filter(!is.na(SBP), !is.na(age))
>
> sbp_fit <- lm(SBP ~ age, data = sbp_data)
> sbp_slope <- coef(sbp_fit)[["age"]]
> ```
>
> In the HERS trial, the mean systolic blood pressure at baseline was higher in older women, by about 4.7 mmHg for each 10 years of age. [Figure 1](#fig-descriptive-modeling) shows the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line. This line is [descriptive modeling](#def-descriptive-modeling), because it summarizes the values for 2,763 women in two numbers, and it makes no claim about the reason for the pattern.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sbp_data |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = age, y = SBP) +
> >   ggplot2::geom_point(alpha = 0.15) +
> >   ggplot2::geom_smooth(
> >     method = "lm",
> >     formula = y ~ x,
> >     se = FALSE
> >   ) +
> >   ggplot2::labs(
> >     x = "Age (years)",
> >     y = "Systolic blood pressure (mmHg)"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Scatterplot of systolic blood pressure against age for the women in HERS. The points spread widely, mostly from 100 to 180 mmHg at every age. A straight fitted line rises slowly from about 125 mmHg at the youngest ages to about 141 mmHg at the oldest.](predictor-selection_files/figure-revealjs/explain-predict-sbp-plot-1.png)](predictor-selection_files/figure-revealjs/explain-predict-sbp-plot-1.png "Figure 1: Systolic blood pressure at baseline and age, for the women in the HERS trial. The line is the least squares fit.")
> >
> > Figure 1: Systolic blood pressure at baseline and age, for the women in the HERS trial. The line is the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit.

### 2.1.1 One coefficient, two purposes

A [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) can be helpful for [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) and misleading as an explanation.

> **NOTE:**
>
> **Example 3 (Glucose treatment predicts higher glucose, although it lowers glucose)**  
>
> Show R code
>
> ``` downlit
> diabetes_data <-
>   rmb::hers |>
>   haven::zap_labels() |>
>   dplyr::filter(
>     diabetes == 1,
>     !is.na(glucose), !is.na(insulin),
>     !is.na(dmpills), !is.na(BMI)
>   ) |>
>   dplyr::mutate(
>     treatment = ifelse(
>       insulin == 1 | dmpills == 1,
>       "Insulin or\ndiabetes pills",
>       "Neither"
>     ) |>
>       factor(levels = c("Neither", "Insulin or\ndiabetes pills"))
>   )
>
> glucose_without <- lm(glucose ~ age + BMI, data = diabetes_data)
> glucose_with <- update(glucose_without, . ~ . + treatment)
>
> glucose_means <- tapply(
>   diabetes_data$glucose, diabetes_data$treatment, mean
> )
> treatment_row <- summary(glucose_with)$coefficients[4, ]
>
> loo_rmse <- function(fit) {
>   sqrt(mean((resid(fit) / (1 - hatvalues(fit)))^2))
> }
> ```
>
> Among the 728 women in the HERS trial who had diabetes, [Figure 2](#fig-glucose-treatment) compares the women who took insulin or diabetes pills with the women who took neither. The treated women had the higher mean fasting glucose: 163 mg/dL, compared with 139 mg/dL. In a linear model that also includes age and body mass index, the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of treatment is 23.2 mg/dL ([standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) 3.8).
>
> For [predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model), treatment is a useful [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Adding it to age and body mass index reduces the [root mean squared error](https://morrison-lab.github.io/sds/model-validation.html#def-prediction-rmse) of leave-one-out [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) from 48.3 to 47.2 mg/dL.
>
> For [explanatory modeling](#def-explanatory-modeling), the same coefficient is misleading. It seems to say that treatment raises glucose by about 23 mg/dL, but a randomized trial found the opposite: in the UK Prospective Diabetes Study, intensive treatment with insulin or a sulfonylurea lowered hemoglobin A1c, which reflects average blood glucose, to 7.0%, compared with 7.9% under conventional treatment [\[6\]](#ref-ukpds1998intensive). A likely reason for the pattern in HERS is that women with more severe diabetes were more likely to be treated. The severity of their diabetes is then a [confounder](../chapters/causal-inference.llms.md#def-confounder).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > diabetes_data |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = treatment, y = glucose) +
> >   ggplot2::geom_boxplot() +
> >   ggplot2::labs(
> >     x = "Treatment for diabetes",
> >     y = "Fasting glucose (mg/dL)"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two box plots of fasting glucose for women with diabetes in HERS. Women taking neither insulin nor diabetes pills have a median near 132 mg/dL and a few values up to about 300 mg/dL. Women taking insulin or diabetes pills have a higher median, near 157 mg/dL, and a much taller box and whiskers, reaching from about 30 to 300 mg/dL.](predictor-selection_files/figure-revealjs/explain-predict-glucose-plot-1.png)](predictor-selection_files/figure-revealjs/explain-predict-glucose-plot-1.png "Figure 2: Fasting glucose at baseline by treatment for diabetes, for the women in the HERS trial who had diabetes.")
> >
> > Figure 2: Fasting glucose at baseline by treatment for diabetes, for the women in the HERS trial who had diabetes.

> **NOTE:**
>
> *Remark 1* (Prediction assumes that the system stays the same).
>
> A [predictive model](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) describes what will happen if we leave the system as it is. A causal model describes what will happen if we change the system.
>
> In [Example 3](#exm-glucose-treatment), the predictive model can tell us which women are likely to have high glucose, as long as doctors keep choosing treatments in the same way. It can’t tell us what would happen to a woman’s glucose if she started insulin, because starting insulin changes the process that produced the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> The two kinds of model can work together: a [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) can show who needs help, and a causal effect can show which treatment would help them.

### 2.1.2 The purpose changes each modeling step

[Table 1](#tbl-explain-predict-steps) compares the steps of explanatory and [predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model).

> **NOTE:**
>
> | Step | [Explanatory modeling](#def-explanatory-modeling) | [Predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) |
> |:---|:---|:---|
> | Choose [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) | By causal role: include [confounders](../chapters/causal-inference.llms.md#def-confounder), and leave out [mediators](../chapters/causal-inference.llms.md#def-mediator) and [colliders](../chapters/causal-inference.llms.md#def-collider) | By association with the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), among the covariates known when we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) |
> | Handle [collinear](#def-collinearity) covariates | A problem: they widen the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the effect | A smaller problem: the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) can still be accurate |
> | Choose the error to reduce | [Bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) in the effect | [Prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), which combines bias and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) |
> | Evaluate the model | Compare it with the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and with the causal assumptions | [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) its prediction error in data that weren’t used to fit it |
>
> Table 1: The purpose of a model changes each step of building it. Adapted from section 2 of Shmueli [\[3\]](#ref-shmueli2010explain).

For example, length of stay in the hospital may be strongly associated with readmission, but a model that [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) readmission on the day of admission can’t use it, because nobody knows it yet.

### 2.1.3 The true model isn’t always the best predictor

> **NOTE:**
>
> **Exercise 1 (Leaving out a covariate that matters)** Suppose that the mean of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) truly changes with a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so the [slope of](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) that covariate isn’t zero.
>
> When does leaving the covariate out of the model make its [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) more accurate?

> **NOTE:**
>
> **Theorem 1 (Leaving out a covariate with a small slope improves prediction)** Suppose that for $i = 1, \ldots, n$,
>
> $$Y_i = \alpha+ \beta x_i + \varepsilon_i,
> \tag{1}$$
>
> where the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $x_i$ are constants that aren’t all equal, and the errors $\varepsilon_i$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with mean 0 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let $\hat{\beta}$ be the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\beta$, and define:
>
> $$S \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}
> \tag{2}$$
>
> A new person’s covariate value differs from the mean ${\bar{x}}$ by a nonzero amount $d$, and their [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_0$ follows the same model, independently of the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). We can [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) $Y_0$ with the covariate or without it:
>
> $$\begin{aligned}
> P_1 &\stackrel{\text{def}}{=}{\bar{Y}} + \hat{\beta}d
> && \text{(with the covariate)}
> \\ P_0 &\stackrel{\text{def}}{=}{\bar{Y}}
> && \text{(without it)}
> \end{aligned}
> \tag{3}$$
>
> Then the two [expected squared prediction errors](https://morrison-lab.github.io/sds/model-validation.html#def-epe) differ by:
>
> $${\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> = d^2 \mathopen{}\left(\frac{\sigma^2}{S} - \beta^2\right)\mathclose{}
> \tag{4}$$
>
> The [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) without the covariate has the smaller [expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) exactly when the squared [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta^2$ is less than the variance $\sigma^2 / S$ of its estimate.

> **NOTE:**
>
> *Proof*. **The [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).** The [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) $x_i - {\bar{x}}$ [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 0, so:
>
> $$\begin{aligned}
> \hat{\beta}
> &= \frac{1}{S} \sum_{i=1}^n(x_i - {\bar{x}}) Y_i
> && \text{(least squares)}
> \\ &= \frac{1}{S} \sum_{i=1}^n(x_i - {\bar{x}}) (\alpha+ \beta x_i + \varepsilon_i)
> && \text{(the model)}
> \\ &= \frac{\beta}{S} \sum_{i=1}^n(x_i - {\bar{x}}) x_i
> + \frac{1}{S} \sum_{i=1}^n(x_i - {\bar{x}}) \varepsilon_i
> && \text{(} \alpha\text{ term is 0)}
> \\ &= \beta+ \frac{1}{S} \sum_{i=1}^n(x_i - {\bar{x}}) \varepsilon_i
> && \text{(first sum is } S \text{)}
> \end{aligned}
> \tag{5}$$
>
> Define the error of the slope estimate:
>
> $$V \stackrel{\text{def}}{=}\hat{\beta}- \beta
> \tag{6}$$
>
> By [Equation 5](#eq-omit-slope), $V$ is a weighted sum of the errors $\varepsilon_i$, so ${\mathbb{E}\mathopen{}\left[V\right]\mathclose{}} = 0$, and:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> &= \frac{1}{S^2} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2} \sigma^2
> && \text{(independent errors)}
> \\ &= \frac{\sigma^2}{S}
> && \text{(the sum is } S \text{)}
> \end{aligned}
> \tag{7}$$
>
> **The error in the mean.** Averaging [Equation 1](#eq-omit-model) over $i$ gives:
>
> $${\bar{Y}} = \alpha+ \beta{\bar{x}}+ {\bar{\varepsilon}}
> \tag{8}$$
>
> Define:
>
> $$U \stackrel{\text{def}}{=}\varepsilon_0 - {\bar{\varepsilon}}
> \tag{9}$$
>
> Then ${\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} = 0$. The new error $\varepsilon_0$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $V$, so:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\varepsilon_0 V\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\bar{\varepsilon}} V\right]\mathclose{}}
> && \text{(linearity)}
> \\ &= - {\mathbb{E}\mathopen{}\left[{\bar{\varepsilon}} V\right]\mathclose{}}
> && \text{(} \varepsilon_0 \text{ is independent)}
> \\ &= - \frac{1}{nS} \sum_{i=1}^n(x_i - {\bar{x}}) \sigma^2
> && \text{(independent errors)}
> \\ &= 0
> && \text{(deviations sum to 0)}
> \end{aligned}
> \tag{10}$$
>
> **The two [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error).** Without the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):
>
> $$\begin{aligned}
> Y_0 - P_0
> &= \alpha+ \beta({\bar{x}}+ d) + \varepsilon_0 - {\bar{Y}}
> && \text{(the model)}
> \\ &= \beta d + \varepsilon_0 - {\bar{\varepsilon}}
> && \text{(substitute } {\bar{Y}} \text{)}
> \\ &= \beta d + U
> && \text{(definition of } U \text{)}
> \end{aligned}
> \tag{11}$$
>
> With the covariate:
>
> $$\begin{aligned}
> Y_0 - P_1
> &= Y_0 - P_0 - \hat{\beta}d
> && \text{(definition of } P_1 \text{)}
> \\ &= \beta d + U - \hat{\beta}d
> && \text{(previous result)}
> \\ &= U - d V
> && \text{(definition of } V \text{)}
> \end{aligned}
> \tag{12}$$
>
> **Their [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square).**
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\ &= \beta^2 d^2 + 2 \beta d {\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}}
> && \text{(expand)}
> \\ &= \beta^2 d^2 + {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}}
> && \text{(} {\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} = 0 \text{)}
> \end{aligned}
> \tag{13}$$
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\ &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} - 2 d {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}} + d^2 {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> && \text{(expand)}
> \\ &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} + d^2 {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> && \text{(} {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}} = 0 \text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} + d^2 \frac{\sigma^2}{S}
> && \text{(}{\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}\text{)}
> \end{aligned}
> \tag{14}$$
>
> Subtracting [Equation 13](#eq-omit-mse-without) from [Equation 14](#eq-omit-mse-with) gives [Equation 4](#eq-omit-difference):
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\ &= d^2 \frac{\sigma^2}{S} - \beta^2 d^2
> && \text{(} {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} \text{ cancels)}
> \\ &= d^2 \mathopen{}\left(\frac{\sigma^2}{S} - \beta^2\right)\mathclose{}
> && \text{(factor)}
> \end{aligned}
> \tag{15}$$
>
> The right side is positive exactly when the squared slope is less than $\sigma^2 / S$, which is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\beta}$ by [Equation 7](#eq-omit-slope-variance).

Shmueli [\[3\]](#ref-shmueli2010explain), Appendix compares models with and without a second [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in the same way, and cites a version for several omitted covariates.

> **NOTE:**
>
> **Example 4 (In a small sample, leaving out age predicts blood pressure better)**  
>
> Show R code
>
> ``` downlit
> sbp_sigma <- sigma(sbp_fit)
> age_slope <- coef(sbp_fit)[["age"]]
> age_sd <- sd(sbp_data$age)
> age_gap <- 10
>
> squared_errors <- function(n) {
>   shared <- sbp_sigma^2 * (1 + 1 / n)
>   spread <- (n - 1) * age_sd^2
>   tibble::tibble(
>     n = n,
>     with_age = shared + age_gap^2 * sbp_sigma^2 / spread,
>     without_age = shared + age_gap^2 * age_slope^2
>   )
> }
>
> crossing <- 1 + sbp_sigma^2 / (age_slope * age_sd)^2
> at_15 <- squared_errors(15)
> at_100 <- squared_errors(100)
> ```
>
> In [Example 2](#exm-descriptive-modeling), the [slope of](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) systolic blood pressure on age is 0.47 mmHg per year, the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is 18.8 mmHg, and the standard deviation of age is 6.7 years. Suppose that these values are the true ones. We fit the model to a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of $n$ women with the same spread of ages, and we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the blood pressure of a new woman who is 10 years older than their mean age.
>
> [Figure 3](#fig-omit-weak-covariate) shows the two [expected squared prediction errors](https://morrison-lab.github.io/sds/model-validation.html#def-epe) from [Theorem 1](#thm-omit-weak-covariate). With 15 women, the [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) without age is better: its [expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) is 398 mmHg², compared with 433 mmHg² for the prediction with age. With 100 women, the order is reversed: the two values are 378 and 364 mmHg². Leaving out age is better in samples of up to 36 women.
>
> The [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) isn’t zero at any sample size. A small sample [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) it so imprecisely that using the estimate adds more error than ignoring age does. A model for explaining how age affects blood pressure needs age at every sample size.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > squared_errors(10:100) |>
> >   tidyr::pivot_longer(
> >     cols = c(with_age, without_age),
> >     names_to = "model",
> >     values_to = "squared_error"
> >   ) |>
> >   dplyr::mutate(
> >     model = ifelse(
> >       model == "with_age", "With age", "Without age"
> >     )
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = n, y = squared_error,
> >     colour = model, linetype = model
> >   ) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Number of women in the sample",
> >     y = "Expected squared error (mmHg²)",
> >     colour = "Prediction",
> >     linetype = "Prediction"
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two curves of expected squared prediction error against sample size, from 10 to 100 women. Both fall as the sample grows. The curve with age starts much higher, at about 480 mmHg squared, and falls faster. The curves cross near 37 women, and after that the curve with age is slightly lower.](predictor-selection_files/figure-revealjs/omit-covariate-plot-1.png)](predictor-selection_files/figure-revealjs/omit-covariate-plot-1.png "Figure 3: Expected squared error for the blood pressure of a new woman 10 years older than the sample’s mean age, for the predictions with and without age.")
> >
> > Figure 3: [Expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) for the blood pressure of a new woman 10 years older than the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample)’s mean age, for the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) with and without age.

## 2.2 Three inferential goals

The appropriate strategy for predictor selection depends on the inferential goal of the analysis. Vittinghoff et al. [\[1, Ch. 10\]](#ref-vittinghoff2e) distinguishes three distinct goals:

### 2.2.1 Goal 1: Prediction

The primary aim is to minimize [prediction error](https://morrison-lab.github.io/sds/prediction.html#def-prediction-error) for new observations. The predictors’ individual causal interpretations are secondary.

> **NOTE:**
>
> **Example 5** *Example*: Walter et al. [\[8\]](#ref-Walter2001) developed a model to identify older adults at high risk of death following hospitalization, using backward selection on a development set and validating predictions in an independent hospital.

For this goal, we use measures of **prediction error** (PE) to choose among candidate models. [Overfitting](#def-overfitting) — the tendency of flexible models to fit noise — is the central concern. Strategies such as [cross-validation](#def-kfold) and penalized regression (see [Section 4](#sec-pred-sel-prediction) and [Section 9](#sec-pred-sel-lasso)) protect against overfitting.

### 2.2.2 Goal 2: Evaluating a predictor of primary interest

The aim is to obtain a valid, minimally confounded estimate of the association between a specific exposure and the outcome.

> **NOTE:**
>
> **Example 6** *Example*: Grodstein et al. [\[9\]](#ref-Grodstein2001) estimated the effect of hormone therapy on CHD risk in the Nurses’ Health Study (NHS), controlling for a wide range of known CHD risk factors to minimize confounding.

In observational studies, [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) is the primary concern. In randomized trials (like HERS), treatment is already unconfounded by design, but adjusting for strong prognostic covariates can improve precision. DAGs (see the [causal inference chapter](../chapters/causal-inference.llms.md#sec-pred-sel-dag)) are especially useful for this goal.

### 2.2.3 Goal 3: Identifying the important predictors of an outcome

The aim is to discover which predictors are independently associated with the outcome.

> **NOTE:**
>
> **Example 7** *Example*: Orwoll et al. [\[10\]](#ref-Orwoll1996) examined independent predictors of bone mass in the Study of Osteoporotic Fractures (SOF), including all predictors [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) at $p < 0.05$ in age-adjusted models.

Identifying important predictors is the most challenging goal because inferences about multiple predictors are of direct interest, making false-positive findings and unstable selections particular concerns. Inclusive models with cautious interpretation are preferred (see [Section 6.1](#sec-pred-sel-multiple)).

In practice, these goals often overlap. For example, an analysis can estimate the causal effect of treatment (Goal 2) while also selecting additional prognostic covariates to improve individualized risk prediction performance (Goal 1) in the same model-building workflow.

# 3 Causal Thinking and DAGs

DAG material for this course is covered in the [causal inference chapter](../chapters/causal-inference.llms.md#sec-pred-sel-dag).

For the worked examples, see:

- [The HERS DAG example](../chapters/causal-inference.llms.md#sec-pred-sel-hers-dag)
- [The WCGS DAG example](../chapters/causal-inference.llms.md#sec-pred-sel-wcgs-dag)

# 4 Prediction

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Prediction and Classification*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-20.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-6%20Measures%20of%20Classification%20Success.pdf)) covers sensitivity, [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity), predictive values, and ROC curves for classifying outcomes with a fitted [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) [\[11\]](#ref-rocke2021epi204).

## 4.1 Bias–variance trade-off and overfitting

When building a prediction model, adding more predictors generally **reduces [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias)**: the model better captures the true relationships in the population. But it also **increases [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance)**: more parameters to estimate means more sampling variability, and the model can start to fit noise in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set).

Including too many predictors relative to the effective [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) size causes [overfitting](https://morrison-lab.github.io/sds/model-validation.html#def-overfitting).

A good prediction model minimizes the sum of bias and variance — the **[bias–variance trade-off](https://morrison-lab.github.io/sds/model-validation.html#def-bias-variance-tradeoff)**. Adding a predictor helps only if the reduction in bias outweighs the increase in variance.

## 4.2 Numerical example of overfitting

[Table 2](#tbl-overfit-example) gives a simple numerical example. A parsimonious model and an intentionally overfit model are both trained on the same [development set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set). The overfit model adds many noise predictors that have no true relationship with LDL.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> set.seed(204)
> n_noise_predictors <- 20
>
> hers_base <-
>   hers_ldl |>
>   dplyr::select(LDL, HT, age, statins) |>
>   tidyr::drop_na()
>
> n_overfit <- nrow(hers_base)
> idx_overfit <- sample(seq_len(n_overfit), size = floor(0.7 * n_overfit))
>
> train_overfit <- hers_base[idx_overfit, ]
> valid_overfit <- hers_base[-idx_overfit, ]
>
> for (j in seq_len(n_noise_predictors)) {
>   zname <- paste0("z", j)
>   train_overfit[[zname]] <- rnorm(nrow(train_overfit))
>   valid_overfit[[zname]] <- rnorm(nrow(valid_overfit))
> }
>
> model_parsimonious <- lm(LDL ~ HT + age + statins, data = train_overfit)
> noise_terms <- paste0("z", seq_len(n_noise_predictors))
> overfit_formula <- reformulate(c("HT", "age", "statins", noise_terms), "LDL")
> model_overfit <- lm(
>   overfit_formula,
>   data = train_overfit
> )
>
> rmse <- function(y, yhat) {
>   sqrt(mean((y - yhat)^2))
> }
>
> tibble::tibble(
>   Model = c(
>     "Parsimonious model",
>     paste0("Overfit model (+", n_noise_predictors, " noise predictors)")
>   ),
>   Training_sRMSE = c(
>     rmse(
>       train_overfit$LDL,
>       predict(model_parsimonious, newdata = train_overfit)
>     ),
>     rmse(train_overfit$LDL, predict(model_overfit, newdata = train_overfit))
>   ),
>   Validation_sRMSE = c(
>     rmse(
>       valid_overfit$LDL,
>       predict(model_parsimonious, newdata = valid_overfit)
>     ),
>     rmse(valid_overfit$LDL, predict(model_overfit, newdata = valid_overfit))
>   )
> ) |>
>   dplyr::mutate(
>     dplyr::across(c(Training_sRMSE, Validation_sRMSE), ~ round(.x, 2))
>   )
> ```
>
> Table 2: Numerical example showing overfitting: lower training error but worse validation error.

In this example, the overfit model usually has lower training [sample root mean squared error (sRMSE)](https://morrison-lab.github.io/sds/estimation.html#def-rmse) but higher validation sRMSE, which is the defining pattern of [overfitting](#def-overfitting).

## 4.3 Measures of prediction error

To select a model that minimizes [prediction error](https://morrison-lab.github.io/sds/prediction.html#def-prediction-error), we need a measure of PE that does not simply increase with the number of predictors.

For **[continuous outcomes](https://morrison-lab.github.io/sds/data.html#def-continuous-var)**:

- **Adjusted** $R^2$ penalizes the number of predictors: $$\bar R^2 = 1 - \frac{n-1}{n-p-1}(1 - R^2)$$ Adding a variable increases $\bar R^2$ only if it reduces the residual variance more than the penalty.

- **[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic)** and **[BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic)** impose steeper penalties: $$\text{AIC} = -2\hat{\ell} + 2p, \quad
  \text{BIC} = -2\hat{\ell} + p\log n$$ (see [Section 8](#sec-pred-sel-aic-bic)).

For **[binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary)**, common measures include **balanced accuracy** and the **C-statistic**.

**Balanced accuracy**: $$\text{BA} = \frac{\text{Sensitivity} + \text{Specificity}}{2}$$ where $$\text{Sensitivity} = \Pr(\hat Y = 1 \mid Y = 1), \quad
\text{Specificity} = \Pr(\hat Y = 0 \mid Y = 0).$$ If $J$ is **Youden’s** $J$ statistic, $$J = \text{Sensitivity} + \text{Specificity} - 1,$$ then $$\text{BA} = \frac{J + 1}{2}.$$ So BA is a linear transformation of $J$, and BA and $J$ are equivalent for comparing models.

**C-statistic** (area under the ROC curve, AUC): $$\begin{aligned}
C \stackrel{\text{def}}{=}{} & \Pr(\hat{\pi}_i > \hat{\pi}_j \mid Y_i = 1, Y_j = 0) \\
& + \frac{1}{2}\Pr(\hat{\pi}_i = \hat{\pi}_j \mid Y_i = 1, Y_j = 0)
\end{aligned}$$ where $\hat{\pi}$ is the predicted event probability. An empirical estimator is $$\hat{C}
= \frac{1}{n_1 n_0}
\sum_{i:Y_i=1}
\sum_{j:Y_j=0}
\mathopen{}\left[
I(\hat{\pi}_i > \hat{\pi}_j)
+ \frac{1}{2}I(\hat{\pi}_i = \hat{\pi}_j)
\right]\mathclose{}.$$ It measures discrimination: the model’s ability to rank events above non-events.

For **survival outcomes**, the analogous measure is the **C-index**, defined as $$\hat C_{\text{index}}
= \frac{N_{\text{concordant}} + 0.5\,N_{\text{tied}}}
{N_{\text{comparable}}},$$ where pairs are comparable when one subject is observed to fail before the other is known to fail or be [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), and concordance means the subject with earlier failure has the higher predicted [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score).

## 4.4 Optimism and cross-validation

Naive estimates of PE evaluated on the same data used to fit the model are **optimistic**: they overstate the model’s ability to predict new data. For example, $R^2$ always increases when a predictor is added, even if the predictor is pure noise.

**Cross-validation** provides a less optimistic estimate of PE by evaluating predictions on observations not used to estimate the model.

Here, cross-validation means $k$-fold cross-validation, with the summary PE measure computed across all [folds](https://morrison-lab.github.io/sds/model-validation.html#def-folds).

> **NOTE:**
>
> *Remark 2* (Typical values of $k$). Values of $k = 5$ or $k = 10$ are typical.

Using cross-validation to select predictors avoids overfitting because the predictive performance is evaluated on [held-out data](https://morrison-lab.github.io/sds/model-validation.html#def-held-out-set) that did not influence the model fit.

## 4.5 Cross-validation for LASSO in the HERS data

The LASSO (see [Section 9](#sec-pred-sel-lasso)) uses [cross-validation](#def-kfold) to select the [penalty parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ that minimizes prediction error. The `cv.glmnet` function implements 10-fold cross-validation, fitting the LASSO for a grid of $\lambda$ values and evaluating [mean squared error](https://morrison-lab.github.io/lds/chapters/anatomy.html#def-prediction-mse) on held-out folds. The fitted object provides two key $\lambda$ values: `lambda.min` (minimizes CV mean squared error) and `lambda.1se` (largest $\lambda$ within [one standard error](https://morrison-lab.github.io/sds/model-validation.html#def-one-se-rule) of the minimum). See [Section 9](#sec-pred-sel-lasso) for the HERS example with coefficient paths and CV results.

The two recommended values of $\lambda$ represent different points on the [bias–variance trade-off](https://morrison-lab.github.io/sds/model-validation.html#def-bias-variance-tradeoff):

- `lambda.min` minimizes cross-validated sample mean squared error (sMSE), yielding a model with good predictive accuracy.
- `lambda.1se` uses a larger penalty (farther from zero, more shrinkage), resulting in a sparser, more conservative model that is often preferred for interpretability.

## 4.6 Development and validation sets

The most transparent approach to measuring prediction error is to split the data into a **[development set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set)** (used to fit the model) and a **[validation set](https://morrison-lab.github.io/sds/model-validation.html#def-validation-set)** (used only to evaluate predictions).

When a single data set must be split, a common allocation is two-thirds to development and one-third to validation. External validation using a completely independent sample (from a different time period or study site) provides the most rigorous assessment of generalizability.

Show R code

``` downlit
set.seed(42)
n_hers <- nrow(hers_ldl)
train_idx <- sample(seq_len(n_hers), size = floor(0.67 * n_hers))

hers_train <- hers_ldl[train_idx, ]
hers_valid <- hers_ldl[-train_idx, ]

# Fit model on training data
model_train <- lm(
  LDL ~ HT + age + BMI + diabetes + statins,
  data = hers_train
)

# Evaluate on validation data
pred_valid <- predict(model_train, newdata = hers_valid)
rmse_valid <- sqrt(mean((hers_valid$LDL - pred_valid)^2, na.rm = TRUE))
rmse_train <- sqrt(mean(residuals(model_train)^2))

cat(
  "Training sRMSE:", round(rmse_train, 2), "\n",
  "Validation sRMSE:", round(rmse_valid, 2), "\n"
)
#> Training sRMSE: 36.78 
#>  Validation sRMSE: 36.85
```

If the validation sRMSE is much larger than the training sRMSE, this discrepancy is a sign of overfitting. In well-specified models with adequate sample sizes, the two values are typically close.

# 5 Evaluating a Predictor of Primary Interest

## 5.1 Evaluating a predictor of primary interest

When the goal is to estimate the causal effect of a specific exposure on an outcome, the central challenge in observational data is **[confounding](../chapters/causal-inference.llms.md#def-confounding-obs)**. Relatively inclusive models — those including more potential confounders — are better at minimizing confounding bias.

The following principles guide predictor selection for this goal.

## 5.2 Including predictors for face validity

Some predictors are such well-established causal antecedents of the outcome that they should be included regardless of their [statistical significance](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in the current data. Including these variables ensures the **face validity** of the model: readers and reviewers can be confident that obvious [confounders](../chapters/causal-inference.llms.md#def-confounder) have been accounted for.

For example, age and smoking are established CHD risk factors and would be included in any model for CHD outcomes, even if they are not statistically significant in a small sample.

## 5.3 Selecting confounders on statistical grounds

In addition to variables included for face validity, we may consider other potential [confounders](../chapters/causal-inference.llms.md#def-confounder) identified in previous studies or on substantive grounds.

A practical approach is **backward selection with a liberal criterion**:

1.  Start with a full model including all pre-specified candidates.
2.  At each step, remove the predictor with the largest [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value), provided it exceeds a liberal threshold (e.g., $p > 0.2$).
3.  Stop when all remaining predictors meet the retention criterion.

The liberal threshold ($p > 0.2$ rather than $p > 0.05$) is important for confounding control: in small samples, even important confounders may have large p-values, and removing them could introduce [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias).

An alternative retention criterion is the **10% change-in-estimate rule** [\[12, Ch. 8\]](#ref-kleinbaum2010logistic), pp. 194–212, [\[1, Ch. 10\]](#ref-vittinghoff2e), pp. 257–275, [\[13, p. 125\]](#ref-MickeyGreenland1989), [\[14, p. 340\]](#ref-Greenland1989Modeling):

Retain a candidate confounder $C$ in the model if dropping it changes the estimated coefficient for the primary predictor by more than 10–15%.

More precisely, let $\hat\beta$ be the estimated coefficient for the exposure from the **full model** (including $C$), and let $\hat\beta_0$ be the estimate from the **reduced model** (dropping $C$). Then $C$ is judged a meaningful confounder if:

$$\mathopen{}\left| \frac{\hat\beta - \hat\beta_0}{\hat\beta} \right|\mathclose{} > 0.10$$

The threshold is often taken as 10–20%, depending on the context. A smaller threshold (e.g., 10%) retains more variables; a larger threshold (e.g., 20%) allows more aggressive pruning.

> **NOTE:**
>
> The 10% change-in-estimate rule focuses on **bias** rather than **statistical significance**. A variable can be a meaningful confounder even if it is not statistically significant (because of small sample size or measurement error), and conversely, a statistically significant variable may cause negligible confounding. The p-value criterion and the change-in-estimate rule can disagree, and Vittinghoff et al. [\[1\]](#ref-vittinghoff2e) recommends using both as complementary checks.

### 5.3.1 Numerical example: 10% rule in WCGS

The WCGS (Western Collaborative Group Study) is an observational prospective cohort of 3,154 men followed for CHD events. Unlike HERS (a randomized trial), the WCGS exposure — Type A behavior pattern — was not randomly assigned, so [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) is a genuine concern.

In the WCGS study, the exposure of interest is Type A behavior pattern (`dibpat`), and the outcome is CHD incidence (`chd69`). We fit [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) models and apply the 10% change-in-estimate rule to assess whether age, cholesterol, SBP, and BMI are meaningful confounders of the Type A → CHD relationship, while also examining smoking as an additional covariate.

Adapted from Kleinbaum and Klein [\[12, Ch. 8\]](#ref-kleinbaum2010logistic), which describes the change-in-estimate procedure for logistic regression models.

Show R code

``` downlit
wcgs <- rmb::wcgs |> haven::as_factor()
wcgs$dibpat <- stats::relevel(wcgs$dibpat, ref = "Type B")
```

Show R code

``` downlit
# Full model (all candidate confounders)
m_full <- glm(
  I(chd69 == "Yes") ~ dibpat + age + chol + sbp + smoke + bmi,
  data = wcgs,
  family = binomial
)

# Unadjusted model (Type A only)
m_unadj <- glm(
  I(chd69 == "Yes") ~ dibpat,
  data = wcgs,
  family = binomial
)

# Estimate of Type A effect from full model
beta_full <- coef(m_full)["dibpatType A"]
beta_unadj <- coef(m_unadj)["dibpatType A"]

# Models dropping one confounder at a time
confounders <- c("age", "chol", "sbp", "smoke", "bmi")

results <- lapply(confounders, function(v) {
  f <- as.formula(
    paste("I(chd69 == \"Yes\") ~ dibpat +",
          paste(setdiff(confounders, v), collapse = " + "))
  )
  m_red <- glm(f, data = wcgs, family = binomial)
  beta_red <- coef(m_red)["dibpatType A"]
  pct_change <- abs((beta_full - beta_red) / beta_full) * 100
  data.frame(
    Confounder = v,
    Beta_full = round(beta_full, 4),
    Beta_reduced = round(beta_red, 4),
    Pct_change = round(pct_change, 1),
    Meaningful = ifelse(pct_change > 10, "Yes (>10%)", "No (<=10%)")
  )
})

results_df <- do.call(rbind, results)
rownames(results_df) <- NULL
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> knitr::kable(
>   results_df,
>   col.names = c(
>     "Dropped variable",
>     "β (full model)",
>     "β (reduced model)",
>     "% change",
>     "Meaningful confounder?"
>   )
> )
> ```
>
> | Dropped variable | β (full model) | β (reduced model) | % change | Meaningful confounder? |
> |:---|---:|---:|---:|:---|
> | age | 0.6972 | 0.7420 | 6.4 | No (\<=10%) |
> | chol | 0.6972 | 0.7183 | 3.0 | No (\<=10%) |
> | sbp | 0.6972 | 0.7303 | 4.8 | No (\<=10%) |
> | smoke | 0.6972 | 0.7242 | 3.9 | No (\<=10%) |
> | bmi | 0.6972 | 0.7031 | 0.8 | No (\<=10%) |
>
> Table 3: 10% change-in-estimate rule applied to the WCGS data. The Type A coefficient from the full model is compared with coefficients from models that drop one confounder at a time. A percentage change exceeding 10% indicates meaningful confounding.

In this example, none of the individual confounders causes a \>10% change when dropped, suggesting they are not individually strong confounders of the Type A → CHD relationship in WCGS. Comparing the unadjusted log-OR for Type A ($\approx$ 0.86) with the fully adjusted log-OR ($\approx$ 0.7) shows that the overall set of covariates provides modest adjustment. In practice, covariates with established biological relationships to the outcome (such as age, smoking, and blood pressure for CHD) are typically retained regardless of the change-in-estimate result, for reasons of face validity.

When multiple covariates are candidates for removal, checking all possible subsets is often impractical. A practical alternative is a backward-elimination procedure guided jointly by the 10% rule and precision.

At each step:

1.  Start from the current model.
2.  Fit models that drop one remaining candidate covariate at a time.
3.  Keep only candidates with absolute percent change from the full-model exposure coefficient no larger than 10%, where the full-model coefficient is always from the original gold-standard model.
4.  Among those candidates, drop the covariate that gives the largest reduction in the exposure coefficient’s [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE).
5.  Repeat until no remaining covariate can be dropped without either exceeding the 10% threshold or increasing the exposure standard error.

``` downlit
beta_full <- coef(m_full)["dibpatType A"]
se_full <- sqrt(vcov(m_full)["dibpatType A", "dibpatType A"])
exposure_var <- "dibpat"

current_covars <- confounders
current_se <- se_full
step_num <- 1
bwe_steps <- list()

repeat {
  candidate_results <- lapply(current_covars, function(v) {
    keep_covars <- setdiff(current_covars, v)
    reduced_formula <- if (length(keep_covars) == 0) {
      as.formula("I(chd69 == \"Yes\") ~ dibpat")
    } else {
      as.formula(
        paste(
          "I(chd69 == \"Yes\") ~",
          paste(c(exposure_var, keep_covars), collapse = " + ")
        )
      )
    }

    m_red <- glm(reduced_formula, data = wcgs, family = binomial)
    beta_red <- coef(m_red)["dibpatType A"]
    se_red <- sqrt(vcov(m_red)["dibpatType A", "dibpatType A"])
    pct_change <- abs((beta_full - beta_red) / beta_full) * 100
    se_reduction <- current_se - se_red

    data.frame(
      Step = step_num,
      Candidate_drop = v,
      Beta_reduced = beta_red,
      Pct_change_from_full = pct_change,
      SE_reduced = se_red,
      SE_reduction = se_reduction,
      Eligible = pct_change <= 10 & se_reduction > 0
    )
  })

  candidates_df <- do.call(rbind, candidate_results)
  eligible_df <- candidates_df[candidates_df$Eligible, , drop = FALSE]

  if (nrow(eligible_df) == 0) {
    break
  }

  best_idx <- which.max(eligible_df$SE_reduction)
  best_drop <- eligible_df[best_idx, , drop = FALSE]
  dropped_var <- as.character(best_drop$Candidate_drop)

  bwe_steps[[step_num]] <- data.frame(
    Step = step_num,
    Dropped = dropped_var,
    Pct_change_from_full = round(best_drop$Pct_change_from_full, 1),
    SE_before = round(current_se, 4),
    SE_after = round(best_drop$SE_reduced, 4),
    SE_reduction = round(best_drop$SE_reduction, 4)
  )

  current_covars <- setdiff(current_covars, dropped_var)
  current_se <- best_drop$SE_reduced
  step_num <- step_num + 1
}

bwe_steps_df <- if (length(bwe_steps) == 0) {
  data.frame(
    Step = NA_integer_,
    Dropped = "None",
    Pct_change_from_full = NA_real_,
    SE_before = round(se_full, 4),
    SE_after = round(se_full, 4),
    SE_reduction = 0
  )
} else {
  do.call(rbind, bwe_steps)
}

retained_covars <- current_covars
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> knitr::kable(
>   bwe_steps_df,
>   col.names = c(
>     "Step",
>     "Dropped covariate",
>     "% change from full model",
>     "SE before drop",
>     "SE after drop",
>     "SE reduction"
>   )
> )
> ```
>
> | Step | Dropped covariate | % change from full model | SE before drop | SE after drop | SE reduction |
> |---:|:---|---:|---:|---:|---:|
> | 1 | chol | 3.0 | 0.1444 | 0.1430 | 0.0013 |
> | 2 | sbp | 8.4 | 0.1430 | 0.1422 | 0.0008 |
>
> Table 4: Backward elimination under the 10% change-in-estimate rule, with standard-error reduction used to choose among eligible drops. The reference for the percent-change criterion is always the Type A coefficient in the original full model.

For further reading on model selection strategies in epidemiologic analyses, see Vittinghoff et al. [\[1, Ch. 10\]](#ref-vittinghoff2e), pp. 257–275, Kleinbaum and Klein [\[12, Ch. 6–8\]](#ref-kleinbaum2010logistic), and Rothman et al. [\[15, Ch. 21\]](#ref-me4), section “Model Selection”.

> **NOTE:**
>
> Unlike [collinearity](#def-collinearity) between a predictor of primary interest and other covariates (which inflates its standard error), collinearity *among* adjustment variables does not affect the precision of the primary predictor’s estimate. Thus, two collinear confounders can both be retained if both are judged necessary on substantive grounds.

## 5.4 Example: backward selection for CHD confounders

In the HERS data, we can use backward selection to identify which baseline covariates confound the effect of hormone therapy on LDL. Since HT was randomized in HERS, adjustment is needed for precision, not confounding; but this toy example illustrates the procedure.

Show R code

``` downlit
full_model <- lm(
  LDL ~ HT + age + BMI + diabetes + smoking + statins + SBP,
  data = hers_ldl
)

# Backward selection using AIC
back_model <- MASS::stepAIC(full_model, direction = "backward", trace = FALSE)
summary(back_model)
#> 
#> Call:
#> lm(formula = LDL ~ age + BMI + diabetes + statins + SBP, data = hers_ldl)
#> 
#> Residuals:
#>     Min      1Q  Median      3Q     Max 
#> -103.69  -24.08   -3.45   19.33  241.89 
#> 
#> Coefficients:
#>             Estimate Std. Error t value Pr(>|t|)    
#> (Intercept) 142.6424     9.2977   15.34   <2e-16 ***
#> age          -0.2881     0.1087   -2.65   0.0081 ** 
#> BMI           0.4349     0.1337    3.25   0.0012 ** 
#> diabetesYes  -5.3946     1.6742   -3.22   0.0013 ** 
#> statinsYes  -16.6397     1.4603  -11.40   <2e-16 ***
#> SBP           0.1232     0.0379    3.25   0.0012 ** 
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Residual standard error: 36.8 on 2741 degrees of freedom
#>   (5 observations deleted due to missingness)
#> Multiple R-squared:  0.0565, Adjusted R-squared:  0.0548 
#> F-statistic: 32.8 on 5 and 2741 DF,  p-value: <2e-16
```

The backward selection procedure retains the predictors that most improve model fit according to [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic). In this setting, since HT was randomized, we interpret the selected set as prognostic covariates that improve precision of the HT estimate, not as confounders.

## 5.5 Interactions with the primary predictor

A useful check on the validity of the selected model is to test for **interactions** between the primary predictor and key covariates. Particularly for novel findings, showing that the association is consistent across subgroups strengthens credibility.

If a substantial and biologically plausible interaction is found, the analysis must account for it. However, exploratory interaction tests are susceptible to false-positive findings, and unexpected interactions should be interpreted cautiously.

## 5.6 Randomized experiments

In randomized trials, participants are allocated to treatment randomly, so the treatment indicator is by design [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) with pre-treatment covariates in expectation. [Confounding](../chapters/causal-inference.llms.md#def-confounding-obs) adjustment is therefore **not required** for causal inference.

However, there are several reasons to include covariates in trial analyses:

1.  **Improving precision** ([continuous outcomes](https://morrison-lab.github.io/sds/data.html#def-continuous-var)). Adjusting for strong predictors of the outcome reduces residual variance and tightens the treatment effect estimate. Because treatment is uncorrelated with the covariates by randomization, [variance inflation](#sec-pred-sel-vif) is negligible.

2.  **De-attenuation** (binary and survival outcomes). In logistic and [Cox models](../chapters/proportional-hazards-models.llms.md#def-ph-model), omitting important predictors attenuates the treatment effect estimate. Adjusting for them moves the estimate closer to the true subject-specific effect.

3.  **Accounting for stratified designs**. In stratified or cluster-randomized trials, including stratification variables in the model yields correct [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value).

4.  **Correcting for chance imbalances**. In small trials, randomization may leave residual imbalance in important prognostic covariates. Adjusted analyses demonstrate that the main inference is not materially affected by any such imbalance.

> **NOTE:**
>
> Adjusted analyses in clinical trials should ideally be **pre-specified in the study protocol**, to prevent post-hoc selection of covariates that minimize the treatment effect p-value.

# 6 Identifying Multiple Important Predictors

## 6.1 Identifying multiple important predictors

When the goal is to identify *all* important predictors of an outcome (Goal 3, [Section 2.2](#sec-pred-sel-goals)), [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) remains a primary concern for each predictor in turn, not just a single primary predictor of interest.

This goal is the most challenging because:

- [Overfitting](#def-overfitting) and false-positive results are a greater concern (many predictors, many opportunities for spurious findings).
- Interactions among candidate predictors may be of interest, but systematically testing all possible interactions can easily produce false positives.
- [Collinear](#def-collinearity) predictors may be difficult to disentangle.

The same strategies recommended for Goal 2 (face validity, backward selection with liberal criterion) also apply here. However, cautious interpretation of novel and borderline findings becomes even more important.

## 6.2 Allen–Cady modified backward selection

A modified backward selection procedure due to Allen and Cady [\[16\]](#ref-AllenCady1982) limits false-positive findings while still allowing variable selection.

The procedure works as follows:

1.  **Specify** a set of variables to be forced into the model: predictors of primary interest and variables needed for face validity.
2.  **Rank** the remaining candidate variables in order of hypothesized importance.
3.  Start with a model containing all variables in both sets.
4.  Delete variables from the ranked set in order of **ascending importance** (least important first), stopping as soon as the first variable that meets the retention criterion is encountered.

This procedure limits false positives because there is a single pre-specified deletion sequence, and selection stops at the first retained variable. In contrast, conventional backward selection considers *all* remaining predictors at each step, producing many more potential opportunities for false findings.

## 6.3 Cautious interpretation

For Goal 3 analyses, we do **not** recommend using only predictors significant at $p < 0.05$: in small samples, even important predictors may fail to meet this threshold, and a parsimonious model may have substantial residual [confounding](../chapters/causal-inference.llms.md#def-confounding-obs).

Instead, the recommended approach is:

- Use a relatively **inclusive model** (liberal backward selection criterion: $p < 0.2$).
- Interpret **novel, weak, and borderline significant** associations cautiously.
- Report the **full list of candidate covariates** considered, including those ultimately excluded.
- Acknowledge inflated type-I error as a study limitation.

## 6.4 Example: risk factors for CHD in HERS

Vittinghoff et al. [\[17\]](#ref-Vittinghoff2003) identified independent CHD risk factors in the HERS cohort using a multipredictor [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model). The large number of outcome events ($n = 361$) allowed all previously identified risk factors with $p < 0.2$ in unadjusted models to be included.

Among 11 predictors retained as important on both substantive and statistical grounds were: ethnicity, exercise habits, diabetes, angina, congestive heart failure, prior heart attacks, blood pressure, LDL, HDL, Lp(a), and creatinine clearance.

The model also controlled for age, smoking, alcohol use, and obesity (not statistically significant after adjustment) to rule out confounding and ensure face validity.

# 7 Testing-based selection

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Variable Selection and Model Choice*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-08.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-4%20Variable%20Selection%20and%20Model%20Choice.pdf)) covers comparing logistic models with [`drop1()`](https://rdrr.io/r/stats/add1.html), [`add1()`](https://rdrr.io/r/stats/add1.html), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), stepwise selection with [`step()`](https://rdrr.io/r/stats/step.html), and how heavy variable selection produces spurious findings and [overfitting](#def-overfitting) [\[11\]](#ref-rocke2021epi204).

Testing-based selection methods use statistical tests (such as [F-tests](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) or [likelihood ratio tests](../chapters/multiple-logistic-regression.llms.md#def-lrt)) to decide which predictors to include in a model.

## 7.1 Stepwise regression

> **WARNING:**
>
> Stepwise regression has well-known problems:
>
> - It tends to select too many variables ([overfitting](#def-overfitting)).
> - [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias) after selection.
> - It ignores model uncertainty.
> - Results can be unstable across different samples.
>
> Consider using subject-matter knowledge ([DAGs](../chapters/causal-inference.llms.md#sec-pred-sel-dag)), [cross-validation](#def-kfold), or penalized methods (such as [LASSO](#sec-pred-sel-lasso)) instead. See Heinze et al. [\[2\]](#ref-heinze2018variable) for a thorough review.

The basic idea of stepwise selection:

- **Forward selection**: Start with no predictors; add the predictor that most improves model fit at each step.
- **Backward elimination**: Start with all predictors; remove the predictor that least worsens model fit at each step.
- **Bidirectional stepwise**: Combine forward and backward steps.

## 7.2 Example: stepwise selection for LDL

Show R code

``` downlit
# Full model with all candidate predictors
full_model_ldl <- lm(
  LDL ~ HT + age + BMI + diabetes + smoking + statins + SBP,
  data = hers_ldl
)

# Backward elimination using AIC
step_model_ldl <- step(
  full_model_ldl,
  direction = "backward",
  trace = 0
)

summary(step_model_ldl)
#> 
#> Call:
#> lm(formula = LDL ~ age + BMI + diabetes + statins + SBP, data = hers_ldl)
#> 
#> Residuals:
#>     Min      1Q  Median      3Q     Max 
#> -103.69  -24.08   -3.45   19.33  241.89 
#> 
#> Coefficients:
#>             Estimate Std. Error t value Pr(>|t|)    
#> (Intercept) 142.6424     9.2977   15.34   <2e-16 ***
#> age          -0.2881     0.1087   -2.65   0.0081 ** 
#> BMI           0.4349     0.1337    3.25   0.0012 ** 
#> diabetesYes  -5.3946     1.6742   -3.22   0.0013 ** 
#> statinsYes  -16.6397     1.4603  -11.40   <2e-16 ***
#> SBP           0.1232     0.0379    3.25   0.0012 ** 
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Residual standard error: 36.8 on 2741 degrees of freedom
#>   (5 observations deleted due to missingness)
#> Multiple R-squared:  0.0565, Adjusted R-squared:  0.0548 
#> F-statistic: 32.8 on 5 and 2741 DF,  p-value: <2e-16
```

# 8 Criterion-based selection

## 8.1 AIC and BIC

When comparing non-nested models, we can use information criteria:

- **AIC** ([Akaike Information Criterion](https://morrison-lab.github.io/sds/model-validation.html#def-aic)): $$\text{AIC} = -2\,\hat{\ell} + 2p$$
- **BIC** ([Bayesian Information Criterion](https://morrison-lab.github.io/sds/model-validation.html#def-bic)): $$\text{BIC} = -2\,\hat{\ell} + p\log n$$

where $\hat{\ell}$ is the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), $p$ is the number of model parameters, and $n$ is the sample size.

Lower values of AIC or BIC indicate a better model. BIC applies a larger penalty for model complexity, especially for large $n$.

> **NOTE:**
>
> **Example 8 (Comparing two models by AIC and BIC)** Suppose two candidate models are fit to the same $n = 100$ observations. Model A has $p = 3$ parameters and maximized log-likelihood $\hat{\ell}_A = -120.0$, while model B has $p = 5$ parameters and $\hat{\ell}_B = -118.5$. Then
>
> $$\begin{aligned}
> \text{AIC}_A
> &= -2(-120.0) + 2 \cdot 3
> && \text{(AIC formula)} \\
> &= 240 + 6
> && \text{(multiply)} \\
> &= 246
> && \text{(add)} \\
> \text{AIC}_B
> &= -2(-118.5) + 2 \cdot 5
> && \text{(AIC formula)} \\
> &= 237 + 10
> && \text{(multiply)} \\
> &= 247
> && \text{(add)}
> \end{aligned}$$
>
> and, with ${\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} \approx 4.605$,
>
> $$\begin{aligned}
> \text{BIC}_A
> &= 240 + 3 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}
> && \text{(BIC formula)} \\
> &\approx 240 + 13.82
> && \text{(multiply)} \\
> &= 253.82
> && \text{(add)} \\
> \text{BIC}_B
> &= 237 + 5 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}
> && \text{(BIC formula)} \\
> &\approx 237 + 23.03
> && \text{(multiply)} \\
> &= 260.03
> && \text{(add)}
> \end{aligned}$$
>
> Both criteria prefer model A. Model B fits better ($\hat{\ell}_B > \hat{\ell}_A$), but the penalty for its two extra parameters is larger than the gain from that better fit. The AIC difference is only 1, which is negligible, while the BIC difference of about 6.2 favors model A more clearly, because BIC charges ${\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} \approx 4.6$ per parameter instead of 2.

> **NOTE:**
>
> **Theorem 2 (Information criteria as likelihood ratio thresholds)** Let model $M_0$ be nested in model $M_1$, with $M_1$ having $k$ more parameters than $M_0$, both fit by maximum likelihood to the same $n$ observations, and let $G^2 \stackrel{\text{def}}{=}2\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{}$ be the [likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) comparing them. Then
>
> $$\text{AIC}_1 < \text{AIC}_0
> \quad \text{if and only if} \quad
> G^2 > 2k$$
>
> and
>
> $$\text{BIC}_1 < \text{BIC}_0
> \quad \text{if and only if} \quad
> G^2 > k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$$

> **NOTE:**
>
> *Proof*. Let $M_0$ have $p$ parameters, so $M_1$ has $p + k$. For AIC:
>
> $$\begin{aligned}
> \text{AIC}_0 - \text{AIC}_1
> &= \mathopen{}\left(-2 \hat{\ell}_0 + 2p\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + 2(p + k)\right)\mathclose{}
> && \text{(AIC formula for each model)} \\
> &= 2 \hat{\ell}_1 - 2 \hat{\ell}_0 + 2p - 2p - 2k
> && \text{(distribute the subtraction)} \\
> &= 2\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{} - 2k
> && \text{(cancel } 2p \text{; factor out 2)} \\
> &= G^2 - 2k
> && \text{(definition of } G^2 \text{)}
> \end{aligned}$$
>
> so $\text{AIC}_1 < \text{AIC}_0$ exactly when $G^2 - 2k > 0$, that is, when $G^2 > 2k$. The BIC calculation is the same with each penalty $2$ replaced by ${\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> \text{BIC}_0 - \text{BIC}_1
> &= \mathopen{}\left(-2 \hat{\ell}_0 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{} - \mathopen{}\left(-2 \hat{\ell}_1 + (p + k) {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}\right)\mathclose{}
> && \text{(BIC formula for each model)} \\
> &= 2 \hat{\ell}_1 - 2 \hat{\ell}_0 + p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> && \text{(distribute the subtraction)} \\
> &= 2\mathopen{}\left(\hat{\ell}_1 - \hat{\ell}_0\right)\mathclose{} - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> && \text{(cancel } p {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} \text{; factor out 2)} \\
> &= G^2 - k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}
> && \text{(definition of } G^2 \text{)}
> \end{aligned}$$
>
> so $\text{BIC}_1 < \text{BIC}_0$ exactly when $G^2 > k {\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}}$.

> **NOTE:**
>
> **Example 9 (The significance levels implied by AIC and BIC)** Suppose model A in [Example 8](#exm-aic-bic-compare) is nested in model B, so model B adds $k = 2$ parameters. The likelihood ratio statistic is
>
> $$\begin{aligned}
> G^2
> &= 2\mathopen{}\left(-118.5 - (-120.0)\right)\mathclose{}
> && \text{(definition of } G^2 \text{)} \\
> &= 2 \cdot 1.5
> && \text{(subtract)} \\
> &= 3
> && \text{(multiply)}
> \end{aligned}$$
>
> By [Theorem 2](#thm-aic-lrt), AIC prefers model B only if $G^2 > 2k = 4$, and BIC (with $n = 100$) only if $G^2 > 2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} \approx 9.21$. Since $G^2 = 3$ clears neither threshold, both criteria prefer model A, matching [Example 8](#exm-aic-bic-compare).
>
> Under $H_0$ (the $k = 2$ extra parameters are zero), $G^2$ approximately follows a $\chi^2_2$ distribution, which is the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with mean 2, so $\mathbb{P}(\chi^2_2 > c) = {\operatorname{exp}\mathopen{}\left\{-c/2\right\}\mathclose{}}$. Choosing model B whenever AIC prefers it therefore acts like a likelihood ratio test at level
>
> $$\begin{aligned}
> \mathbb{P}(\chi^2_2 > 4)
> &= {\operatorname{exp}\mathopen{}\left\{-4/2\right\}\mathclose{}}
> && \text{(} \chi^2_2 \text{ tail probability with } c = 2k = 4 \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-2\right\}\mathclose{}}
> && \text{(divide)} \\
> &\approx 0.135
> && \text{(evaluate)}
> \end{aligned}$$
>
> and choosing by BIC acts like a test at level
>
> $$\begin{aligned}
> \mathbb{P}(\chi^2_2 > 2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}})
> &= {\operatorname{exp}\mathopen{}\left\{-2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} / 2\right\}\mathclose{}}
> && \text{(} \chi^2_2 \text{ tail probability with } c = 2 {\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}} \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{100\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(cancel the 2s)} \\
> &= \frac{1}{100}
> && \text{(} {\operatorname{exp}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{a\right\}\mathclose{}}\right\}\mathclose{}} = 1/a \text{)}
> \end{aligned}$$
>
> AIC is a more lenient threshold than the conventional $\alpha = 0.05$, which is one reason it tends to select larger models, while BIC’s implied level shrinks as $n$ grows.

## 8.2 Grouped and ungrouped binary data

[Binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) can be stored in two formats, and software reports a different [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) for each. Compare models only if they were [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row).

> **NOTE:**
>
> **Definition 3 (Grouped binomial data)** **Grouped binomial data** have one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern). Row $i$ holds the number of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with pattern $i$, $n_i$, and the number of those with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 1, $y_i$.

> **NOTE:**
>
> **Example 10 (The beetle data in two formats)**  
>
> Bliss exposed 481 beetles to one of eight doses of a poison and recorded which beetles died. The grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have eight [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row), one for each dose ([Table 5](#tbl-grouped-binomial-data)). The same data in ungrouped form have 481 rows, one for each beetle.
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
> > Table 5: Grouped beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set): [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) dose, number that died, and number exposed.

> **NOTE:**
>
> **Theorem 3 (Grouping binary data adds a constant to the log-likelihood)** Suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and binary, and that the $n_i$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $i$ share the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of outcome 1, $\pi_i$, for patterns $i = 1, \ldots, G$. Let $y_i$ be the number of those observations with outcome 1. Let $\ell_{\text{grouped}}$ be the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [counts](https://morrison-lab.github.io/sds/data.html#def-count) $y_1, \ldots, y_G$, and let $\ell_{\text{ungrouped}}$ be the log-likelihood of the single outcomes. The two log-likelihoods differ by a constant that does not depend on the probabilities $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}$:
>
> $$\ell_{\text{grouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}) = \ell_{\text{ungrouped}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\pi}}\vphantom{\pi}}) + \sum_{i=1}^{G} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} \tag{16}$$

> **NOTE:**
>
> *Proof*. Let $y_{ij}$ be [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $j$ with [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $i$, so that $y_i = \sum_{j=1}^{n_i} y_{ij}$ and $n_i - y_i = \sum_{j=1}^{n_i} (1 - y_{ij})$. Each [count](https://morrison-lab.github.io/sds/data.html#def-count) $y_i$ is [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial), so:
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
> \tag{17}$$
>
> The counts are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the first line multiplies their binomial [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). The second line uses the rule that the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) of factors multiplied together is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of their logs. The third line uses the same rule within each pattern, and it brings each [exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) down as a factor. The fourth line writes the counts as sums over the single outcomes. The last line recognizes the sum of [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).

> **NOTE:**
>
> **Example 11 (Two beetle models in two formats)** We fit two [logistic models](../chapters/logistic-regression.llms.md#def-logistic-regression) for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death, one linear in the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) dose and one that adds its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square), to the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and to the ungrouped data ([Table 6](#tbl-grouped-binomial-criteria)).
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
> > Table 6: Criteria for two [logistic models](../chapters/logistic-regression.llms.md#def-logistic-regression) of the beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), in each format.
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
> - The [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of each model differ by $\sum_{i=1}^{8} {\operatorname{log}\mathopen{}\left\{{\binom{n_i}{y_i}}\right\}\mathclose{}} = 167.5$ between formats. [Figure 4](#fig-grouped-binomial-loglik) shows that the whole curve shifts by this constant, so the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are the same.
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
> >   ggplot2::facet_wrap(~data, scales = "free_y") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Log-likelihood against the slope for log dose, from 25 to 45, in two panels: grouped data on the left and ungrouped data on the right. The two curves have the same shape and peak at a slope of 34.3, marked by a dashed vertical line. The vertical axes differ: the grouped curve peaks near -19 and the ungrouped curve near -186.](predictor-selection_files/figure-revealjs/grouped-binomial-loglik-1.png)](predictor-selection_files/figure-revealjs/grouped-binomial-loglik-1.png "Figure 4: Log-likelihood of the linear beetle model by slope, with the best intercept term for each slope. The panels have different vertical axes.")
> >
> > Figure 4: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the linear beetle model by [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), with the best [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) for each slope. The panels have different vertical axes.

## 8.3 Leave-one-out prediction error

[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) judge a model by its maximized [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik), less a penalty for its size. [PRESS](#def-press) instead is based on how far the model’s [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) fall from [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) that were not used to fit it.

> **NOTE:**
>
> **Definition 4 (Prediction sum of squares (predicted residual sum of squares, PRESS))** Let ${\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ be the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) of the [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) $y_i$ from the model [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) without [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. The **prediction sum of squares** (**PRESS**), also called the **predicted residual sum of squares**, is
>
> $$\text{PRESS} \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(y_i - {\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}\right)\mathclose{}}^{2}. \tag{18}$$
>
> A smaller PRESS is better [\[18\]](#ref-allen1974relationship).

> **NOTE:**
>
> *Remark 3* (PRESS is leave-one-out cross-validation). Dividing [PRESS](#def-press) by $n$ gives the [leave-one-out cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-loocv) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [mean squared error](https://morrison-lab.github.io/sds/prediction.html#def-prediction-mse): $k$-fold cross-validation with $k = n$, so that each [fold](https://morrison-lab.github.io/sds/model-validation.html#def-folds) holds one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Models [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the same $n$ observations therefore have the same ranking by PRESS and by leave-one-out cross-validation.

> **NOTE:**
>
> **Theorem 4 (PRESS shortcut: each left-out error is the residual divided by one minus the leverage)** For a linear model whose [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent) [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), with [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\hat{\varepsilon}_i$ and [leverages](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) $h_{ii} < 1$, each left-out error is the residual divided by one minus the leverage, and [PRESS](#def-press) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of their [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square):
>
> $$\text{PRESS} = \sum_{i=1}^n{\mathopen{}\left(\frac{\hat{\varepsilon}_i}{1 - h_{ii}}\right)\mathclose{}}^{2}. \tag{19}$$
>
> The right side of [Equation 19](#eq-press-shortcut) needs only the fit to all $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [\[19, Sec. 5.1.2\]](#ref-james2021islr2e).

> **NOTE:**
>
> *Proof*. Choose an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, and let $u \stackrel{\text{def}}{=}{\hat{y}^{(-i)}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}$ be its [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) from the fit without it.
>
> First, replace $y_i$ by $u$ and leave the other [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) as they are. The [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit to these modified [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is the fit without observation $i$: that fit minimizes the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) over the other $n - 1$ observations, and it makes the added term for observation $i$, ${\mathopen{}\left(u - u\right)\mathclose{}}^{2}$, equal to zero. So the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) for observation $i$ in the modified data is $u$.
>
> Next, a least squares fitted value is a sum of the outcomes, each multiplied by $h_{ij}$ from [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) $i$ of the [hat matrix](../chapters/linear-model-diagnostics.llms.md#def-hat-matrix). These multipliers depend only on the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so they are the same for both [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> $$\begin{aligned}
> u
> &= \sum_{j \neq i} h_{ij} y_j + h_{ii} u
> \\ &\quad \text{(fitted value in the modified data)}
> \\ &= \sum_{j=1}^n h_{ij} y_j - h_{ii} y_i + h_{ii} u
> \\ &\quad \text{(add and subtract } h_{ii} y_i \text{)}
> \\ &= \hat{y}_i - h_{ii} y_i + h_{ii} u
> \\ &\quad \text{(fitted value in the original data)}
> \\ &= \hat{y}_i - h_{ii} \mathopen{}\left(y_i - u\right)\mathclose{}
> \\ &\quad \text{(factor out } -h_{ii} \text{)}
> \end{aligned}
> \tag{20}$$
>
> Subtract both sides of [Equation 20](#eq-press-shortcut-fitted) from $y_i$:
>
> $$\begin{aligned}
> y_i - u
> &= y_i - \hat{y}_i + h_{ii} \mathopen{}\left(y_i - u\right)\mathclose{}
> \\ &\quad \text{(subtract from } y_i \text{)}
> \\ &= \hat{\varepsilon}_i + h_{ii} \mathopen{}\left(y_i - u\right)\mathclose{}
> \\ &\quad \text{(definition of the residual)}
> \\ \mathopen{}\left(1 - h_{ii}\right)\mathclose{} \mathopen{}\left(y_i - u\right)\mathclose{}
> &= \hat{\varepsilon}_i
> \\ &\quad \text{(subtract } h_{ii} \mathopen{}\left(y_i - u\right)\mathclose{} \text{ from both sides)}
> \\ y_i - u
> &= \frac{\hat{\varepsilon}_i}{1 - h_{ii}}
> \\ &\quad \text{(divide by } 1 - h_{ii} > 0 \text{)}
> \end{aligned}
> \tag{21}$$
>
> Squaring both sides of [Equation 21](#eq-press-shortcut-deleted) and summing over $i$ gives [Equation 19](#eq-press-shortcut).

> **NOTE:**
>
> **Example 12 (PRESS for a line through four points)**  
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
> > Table 7: Fit of a line to the four [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) of [Example 12](#exm-press), with the error for each point when it is left out of the fit.
>
> The last [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) [Table 7](#tbl-press-points) is the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) divided by one minus the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage). Its [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to a [PRESS](#def-press) of 16.01, larger than the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), 4.2, because every leverage is between 0 and 1.
>
> The fourth [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) can be checked directly. The line [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the first three [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) is $1.5 + 0.5x$, which [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) $1.5 + 0.5 \cdot 3 = 3$ at $x = 3$. The [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) there is 6, so the [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) misses by 3, the same as $0.9 / (1 - 0.7)$ from the single fit to all four points. [Figure 5](#fig-press) shows that miss as a dotted line. The fourth point pulls the solid line toward itself, so its residual there is smaller than the miss.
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
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Four points with two fitted lines. The solid line, fitted to all four points, passes close to the fourth point at x = 3, y = 6. The dashed line, fitted without the fourth point, is flatter and passes 3 units below it.](predictor-selection_files/figure-revealjs/press-four-points-plot-1.png)](predictor-selection_files/figure-revealjs/press-four-points-plot-1.png "Figure 5: Least squares lines for the data in Example 12: one fitted to all four points, the other to the first three. The dotted segment is the error made when the fourth point is predicted by the line fitted without it.")
> >
> > Figure 5: [Least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) lines for the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in [Example 12](#exm-press): one [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to all four [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space), the other to the first three. The dotted segment is the error made when the fourth point is predicted by the line fitted without it.

## 8.4 Mallows’s $C_p$

[Mallows’s](https://morrison-lab.github.io/sds/model-validation.html#def-mallows-cp) $C_p$ is the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) divided by $n$, plus a penalty of $2 \hat{\sigma}^2 / n$ for each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Here $\hat{\sigma}^2$ is the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) of the largest model under consideration. A smaller value is better. If the residual variance is treated as known, it [ranks linear models in the same order as AIC](https://morrison-lab.github.io/sds/model-validation.html#rem-criteria-training-error).

> **NOTE:**
>
> *Remark 4* (Two scales for Mallows’s $C_p$). Many books and programs report
>
> $$C_p^* \stackrel{\text{def}}{=}\frac{\text{RSS}}{\hat{\sigma}^2} - n + 2(p + 1) \tag{22}$$
>
> for a model with an [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and $p$ [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), where RSS is its [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) and $\hat{\sigma}^2$ is the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) of the largest model under consideration [\[20\]](#ref-mallows1973some). The two versions are related by $C_p^* = n C_p / \hat{\sigma}^2 - n + 2$. Since $n$ and $\hat{\sigma}^2$ are the same for every candidate model, both versions put the models in the same order.
>
> If a model leaves out no predictor that affects the mean [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), its residual sum of squares is $n - p - 1$ times the residual variance on average, so $C_p^*$ is close to $(n - p - 1) - n + 2(p + 1) = p + 1$.

## 8.5 Comparing models for LDL

Every criterion in [Table 8](#tbl-model-comparison) compares fits to the same [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), so all five models use the participants whose body mass index was recorded.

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
> Table 8: Comparison of LDL models by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), [PRESS](#def-press), [Mallows’s](https://morrison-lab.github.io/sds/model-validation.html#def-mallows-cp) $C_p$, and adjusted $R^2$, for the 2747 participants with recorded body mass index.

[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [PRESS](#def-press), $C_p$, and adjusted $R^2$ all favor the model with all seven [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) charges more per predictor, and it favors the model with only hormone therapy and statins.

## 8.6 Other ways to validate a model

- A single [validation set](https://morrison-lab.github.io/sds/model-validation.html#def-validation-set) is the simplest check: fit each model to one part of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and compare their errors on the other part. The answer depends on how the data happened to be split.
- $k$-fold cross-validation uses every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) for both jobs, at the cost of $k$ fits per model. It works for any kind of model, not only for [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols).
- [Nested cross-validation](https://morrison-lab.github.io/sds/model-validation.html#def-nested-cv) is for estimating the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) of a model that was itself chosen by cross-validation.
- The [bootstrap](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample) refits the model to [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) drawn with replacement, and compares its [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) with the observations that each sample left out [\[21, Sec. 7.11\]](#ref-hastie2009esl2e).

# 9 Penalized regression

When there are many candidate predictors, penalized regression methods simultaneously estimate model coefficients and perform variable selection by shrinking small coefficients toward zero.

## 9.1 The LASSO

> **NOTE:**
>
> **Definition 5 (LASSO estimate)** The **LASSO** (Least Absolute Shrinkage and Selection Operator) estimate of the coefficients $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(\beta_1, \dots, \beta_p)}^{\top}$ maximizes the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) minus an $\ell_{1}$ penalty:
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_\lambda \stackrel{\text{def}}{=}\arg\max_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\mathopen{}\left\{
> \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) - \lambda \sum_{j=1}^p \mathopen{}\left|\beta_j\right|\mathclose{}
> \right\}\mathclose{}}
> \tag{23}$$
>
> where $\lambda \ge 0$ is a [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter). The intercept, if any, is not penalized.

The [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ controls the strength of the penalty:

- $\lambda = 0$: no penalty, so $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_0$ is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) ([ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) for a Gaussian linear model).
- $\lambda \to \infty$: all coefficients shrink to zero.

For intermediate values of $\lambda$, some coefficients are exactly zero (excluded), while others are shrunk but non-zero.

The optimal $\lambda$ is usually chosen by [cross-validation](#def-kfold).

> **NOTE:**
>
> **Theorem 5 (The LASSO with one predictor soft-thresholds)** Consider a Gaussian linear model with no intercept, one predictor $x$ scaled so that $\sum_{i=1}^nx_i^2 = 1$, and error variance $\sigma^2 = 1$, so that the log-likelihood is $\ell(\beta) = c - \frac{1}{2} \sum_{i=1}^n(y_i - x_i \beta)^2$ for a constant $c$ that does not depend on $\beta$. Let $z \stackrel{\text{def}}{=}\sum_{i=1}^nx_i y_i$, the [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) estimate of $\beta$ in this model. Then the LASSO estimate ([Definition 5](#def-lasso)) is
>
> $$\hat{\beta}_\lambda =
> \begin{cases}
> z - \lambda & \text{if } z > \lambda \\
> 0 & \text{if } \mathopen{}\left|z\right|\mathclose{} \le \lambda \\
> z + \lambda & \text{if } z < -\lambda
> \end{cases}
> \tag{24}$$

> **NOTE:**
>
> *Proof*. Maximizing $\ell(\beta) - \lambda \mathopen{}\left|\beta\right|\mathclose{}$ is the same as minimizing its negative with $c$ dropped. Expanding the sum of squares:
>
> $$\begin{aligned}
> \frac{1}{2} \sum_{i=1}^n(y_i - x_i \beta)^2 + \lambda \mathopen{}\left|\beta\right|\mathclose{}
> &= \frac{1}{2} \sum_{i=1}^n\mathopen{}\left(y_i^2 - 2 x_i y_i \beta + x_i^2 \beta^2\right)\mathclose{} + \lambda \mathopen{}\left|\beta\right|\mathclose{}
> && \text{(expand the square)} \\
> &= \frac{1}{2} \sum_{i=1}^ny_i^2 - \beta \sum_{i=1}^nx_i y_i + \frac{\beta^2}{2} \sum_{i=1}^nx_i^2 + \lambda \mathopen{}\left|\beta\right|\mathclose{}
> && \text{(distribute the sum over the terms)} \\
> &= \frac{1}{2} \sum_{i=1}^ny_i^2 - z \beta + \frac{\beta^2}{2} + \lambda \mathopen{}\left|\beta\right|\mathclose{}
> && \text{(} z \stackrel{\text{def}}{=}\sum_{i=1}^nx_i y_i \text{; } \sum_{i=1}^nx_i^2 = 1 \text{)}
> \end{aligned}$$
>
> The first term does not depend on $\beta$, so $\hat{\beta}_\lambda$ minimizes
>
> $$f(\beta) \stackrel{\text{def}}{=}\frac{1}{2} \beta^2 - z \beta + \lambda \mathopen{}\left|\beta\right|\mathclose{}$$
>
> The function $f$ is strictly convex (a strictly convex quadratic plus the convex function $\lambda \mathopen{}\left|\beta\right|\mathclose{}$), so it has exactly one minimizer. On each side of $0$, $f$ is a smooth quadratic:
>
> $$\begin{aligned}
> f'(\beta) &= \beta - (z - \lambda)
> && \text{for } \beta > 0
> && \text{(} \mathopen{}\left|\beta\right|\mathclose{} = \beta \text{)} \\
> f'(\beta) &= \beta - (z + \lambda)
> && \text{for } \beta < 0
> && \text{(} \mathopen{}\left|\beta\right|\mathclose{} = -\beta \text{)}
> \end{aligned}$$
>
> - If $z > \lambda$, then $z - \lambda > 0$ lies in the region $\beta > 0$, and $f'(z - \lambda) = 0$ there, so the unique minimizer is $\hat{\beta}_\lambda = z - \lambda$.
> - If $z < -\lambda$, then $z + \lambda < 0$ lies in the region $\beta < 0$, and $f'(z + \lambda) = 0$ there, so the unique minimizer is $\hat{\beta}_\lambda = z + \lambda$.
> - If $\mathopen{}\left|z\right|\mathclose{} \le \lambda$, then $z - \lambda \le 0$ and $z + \lambda \ge 0$. So $f'(\beta) = \beta - (z - \lambda) > 0$ for every $\beta > 0$, and $f'(\beta) = \beta - (z + \lambda) < 0$ for every $\beta < 0$: $f$ decreases up to $0$ and increases after it, so the unique minimizer is $\hat{\beta}_\lambda = 0$.
>
> Together, these three cases give [Equation 24](#eq-lasso-soft-threshold).

> **NOTE:**
>
> **Example 13 (Soft-thresholding three estimates)** Under the conditions of [Theorem 5](#thm-lasso-soft-threshold) with $\lambda = 1$:
>
> - If $z = 3$, then $z > \lambda$, so $\hat{\beta}_1 = 3 - 1 = 2$: the predictor stays in the model, with its coefficient shrunk toward zero by $\lambda = 1$.
> - If $z = -2.5$, then $z < -\lambda$, so $\hat{\beta}_1 = -2.5 + 1 = -1.5$: again shrunk toward zero by 1.
> - If $z = 0.5$, then $\mathopen{}\left|z\right|\mathclose{} \le \lambda$, so $\hat{\beta}_1 = 0$: the predictor is dropped from the model.
>
> With $\lambda = 0$, all three estimates equal their least squares values $z$. Raising $\lambda$ to $3$ would set all three to zero, since then $\mathopen{}\left|z\right|\mathclose{} \le 3$ in every case.

## 9.2 Example: LASSO for LDL

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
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
> [![](predictor-selection_files/figure-revealjs/unnamed-chunk-3-1.png)](predictor-selection_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 6: LASSO coefficient paths for LDL predictors in HERS. Each line traces one predictor’s coefficient as \lambda increases. Coefficients shrink toward zero as the penalty grows; some reach exactly zero (variables excluded from the model).")
>
> Figure 6: LASSO coefficient paths for LDL predictors in HERS. Each line traces one predictor’s coefficient as $\lambda$ increases. Coefficients shrink toward zero as the penalty grows; some reach exactly zero (variables excluded from the model).

------------------------------------------------------------------------

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
> cv_lasso <- cv.glmnet(x_ldl, y_ldl)
> plot(cv_lasso)
> ```
>
> [![](predictor-selection_files/figure-revealjs/unnamed-chunk-4-1.png)](predictor-selection_files/figure-revealjs/unnamed-chunk-4-1.png "Figure 7: Cross-validated LASSO for LDL: mean squared error vs. \log(\lambda). The left dashed line marks lambda.min (minimum CV error); the right dashed line marks lambda.1se (largest \lambda within 1 SE of the minimum).")
>
> Figure 7: Cross-validated LASSO for LDL: mean squared error vs. $\log(\lambda)$. The left dashed line marks `lambda.min` (minimum CV error); the right dashed line marks `lambda.1se` (largest $\lambda$ within 1 SE of the minimum).

------------------------------------------------------------------------

> **NOTE:**
>
> Show R code
>
> ``` downlit
>
> data.frame(
>   lambda.min = as.vector(coef(cv_lasso, s = "lambda.min")),
>   lambda.1se = as.vector(coef(cv_lasso, s = "lambda.1se")),
>   row.names = rownames(coef(cv_lasso))
> )
> ```
>
> Table 9: LASSO coefficients at two values of the regularization parameter. `lambda.min` minimizes cross-validation error; `lambda.1se` uses a more conservative (larger) $\lambda$, within one standard error of the minimum, producing a sparser model.

The LASSO identifies `statins` and `HT` as the strongest predictors of LDL cholesterol in the HERS data, consistent with the biological knowledge encoded in the DAG in [the HERS DAG](../chapters/causal-inference.llms.md#fig-hers-dag).

# 10 Some Details

## 10.1 Collinearity

> **NOTE:**
>
> **Definition 6 (Collinearity)** **Collinearity** refers to high [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) between predictors, sufficient to substantially degrade the precision of one or more regression coefficient estimates.

When two predictors are highly correlated, each appears unimportant in the model adjusting for the other, even if both are [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in simpler models. The joint [F-test](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) for both predictors may be highly significant, while the individual t-tests are not.

How we handle collinearity depends on the inferential goal:

- **Prediction**: If including both collinear predictors reduces PE, include both. [Cross-validation](#def-kfold) determines whether each contributes.
- **Evaluating a primary predictor**: If the primary predictor remains statistically significant after adjusting for a collinear [confounder](../chapters/causal-inference.llms.md#def-confounder), the evidence for an independent effect is convincing. If collinearity with a *required* confounder inflates the primary predictor’s [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), we may need to accept reduced precision or present sensitivity analyses.
- **Collinearity among confounders**: Does not affect the precision of the primary predictor’s estimate. Both variables can be retained if needed for confounding control.
- **Identifying multiple predictors**: Choose among collinear variables on substantive grounds (causal plausibility, measurement quality, fewer missing values).

## 10.2 Variance inflation factor

> **NOTE:**
>
> **Definition 7 (Variance inflation factor, VIF)**  
>
> Let $R_j^2$ be the $R^2$ from a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ on all of the other predictors, with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **variance inflation factor** (**VIF**) of predictor $j$ is [\[22\]](#ref-wikipedia_variance_inflation_factor):
>
> $$\text{VIF}_j \stackrel{\text{def}}{=}\frac{1}{1 - R_j^2}
> \tag{25}$$

> **NOTE:**
>
> **Example 14 (Body mass index and waist circumference)** Suppose we model LDL cholesterol in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) using body mass index (BMI), waist circumference, and age. In [Figure 8](#fig-vif-hers), women with a larger waist circumference tend to have a higher BMI.
>
> Show R code
>
> ``` downlit
> hers_waist <- hers_ldl |>
>   dplyr::filter(!is.na(BMI), !is.na(waist))
> bmi_on_others <- lm(BMI ~ waist + age, data = hers_waist)
> bmi_r2 <- summary(bmi_on_others)$r.squared
> bmi_vif <- 1 / (1 - bmi_r2)
>
> ldl_waist <- lm(LDL ~ BMI + waist + age, data = hers_waist)
> stopifnot(all.equal(car::vif(ldl_waist)[["BMI"]], bmi_vif))
> ```
>
> The regression of BMI on the other two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) has $R^2 = 0.7072$. By [Equation 25](#eq-vif), the [variance inflation factor](#def-vif) of BMI is $1 / (1 - 0.7072) = 3.42$. The [`car::vif()`](https://rdrr.io/pkg/car/man/vif.html) function computes the same number.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(hers_waist) +
> >   ggplot2::aes(x = waist, y = BMI) +
> >   ggplot2::geom_point(alpha = 0.2) +
> >   ggplot2::labs(
> >     x = "Waist circumference (cm)",
> >     y = "Body mass index (kg per square meter)"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Scatterplot of body mass index against waist circumference. The cloud rises steadily from about 22 kilograms per square meter at 75 centimeters to about 38 at 120 centimeters.](predictor-selection_files/figure-revealjs/vif-hers-scatter-1.png)](predictor-selection_files/figure-revealjs/vif-hers-scatter-1.png "Figure 8: Body mass index increases with waist circumference in the HERS data.")
> >
> > Figure 8: Body mass index increases with waist circumference in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Example 15 (Seven predictors with little collinearity)**  
>
> In the section on [stepwise regression](#stepwise-regression), we fit a model for LDL cholesterol with seven [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). [Table 10](#tbl-vif-low) lists their [variance inflation factors](#def-vif).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ldl_vifs <- car::vif(full_model_ldl)
> > tibble::enframe(ldl_vifs, name = "Predictor", value = "VIF") |>
> >   dplyr::arrange(dplyr::desc(VIF)) |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > | Predictor |  VIF |
> > |:----------|-----:|
> > | BMI       | 1.13 |
> > | age       | 1.12 |
> > | diabetes  | 1.11 |
> > | smoking   | 1.07 |
> > | SBP       | 1.06 |
> > | statins   | 1.01 |
> > | HT        | 1.00 |
> >
> > Table 10: All seven [variance inflation factors](#def-vif) are close to 1.
>
> The largest is 1.13. None of these predictors can be predicted well from the other six.

> **NOTE:**
>
> *Remark 5* (Cutoffs for the variance inflation factor). The smallest possible [variance inflation factor](#def-vif) is 1. Textbooks give different rules of thumb for a value that is too large. One suggests concern when the factor exceeds 5 [\[23, Sec. 6.3.4\]](#ref-dobson4e), p. 119. Another says that a value over 5 or 10 indicates a problematic amount of [collinearity](#def-collinearity) [\[19, Sec. 3.3.3\]](#ref-james2021islr2e), p. 102.

> **NOTE:**
>
> **Exercise 2 (Variance inflation factor from** $R^2$) A [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) 1 on the other predictors has $R_1^2 = 0.75$.
>
> Find the [variance inflation factor](#def-vif) of predictor 1.

> **NOTE:**
>
> *Solution 1* (Variance inflation factor from $R^2$). $$\begin{aligned}
> \text{VIF}_1 &= \frac{1}{1 - R_1^2} && \text{(definition)}
> \\
> &= \frac{1}{1 - 0.75} && \text{(substitute)}
> \\
> &= \frac{1}{0.25} && \text{(subtract)}
> \\
> &= 4 && \text{(divide)}
> \end{aligned}
> \tag{26}$$

> **NOTE:**
>
> **Theorem 6 (Collinearity multiplies the variance of a coefficient estimate by the variance inflation factor)** Fit a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). Suppose its [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $S_j \stackrel{\text{def}}{=}\sum_{i=1}^n(x_{ij} - {{\bar{x}}_{j}})^2$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ is the variance that it would have if $R_j^2$ were 0, multiplied by the [variance inflation factor](#def-vif):
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_j \mid\mathbf{X}\right)\mathclose{}}} = \frac{\sigma^2}{S_j} \cdot \text{VIF}_j
> \tag{27}$$
>
> [\[1, Sec. 4.2.2\]](#ref-vittinghoff2e), p. 74

> **NOTE:**
>
> *Proof*. Regress [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ on the other predictors, with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). Let $\hat{x}_{ij}$ be the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), and let $u_{ij} \stackrel{\text{def}}{=}x_{ij} - \hat{x}_{ij}$ be the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted). Residuals are [orthogonal to the covariates in their model](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal). So for every other predictor $k$:
>
> $$\sum_{i=1}^nu_{ij} = 0,
> \qquad
> \sum_{i=1}^nu_{ij} x_{ik} = 0,
> \qquad
> \sum_{i=1}^nu_{ij} \hat{x}_{ij} = 0
> \tag{28}$$
>
> We use the third equation to simplify the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of products with predictor $j$ itself:
>
> $$\begin{aligned}
> \sum_{i=1}^nu_{ij} x_{ij}
> &= \sum_{i=1}^nu_{ij} (\hat{x}_{ij} + u_{ij}) && \text{(definition of $u_{ij}$)}
> \\
> &= \sum_{i=1}^nu_{ij} \hat{x}_{ij} + \sum_{i=1}^nu_{ij}^2 && \text{(distribute)}
> \\
> &= \sum_{i=1}^nu_{ij}^2 && \text{(third equation)}
> \end{aligned}
> \tag{29}$$
>
> Now let $\hat{\varepsilon}_i \stackrel{\text{def}}{=}y_i - \hat{y}_i$ be the residuals of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) model. They are orthogonal to all of the [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) in $\mathbf{X}$. The $u_{ij}$ are a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of those columns, so:
>
> $$\sum_{i=1}^nu_{ij} \hat{\varepsilon}_i = 0
> \tag{30}$$
>
> Next, we multiply the outcomes by the $u_{ij}$ and add them up:
>
> $$\begin{aligned}
> \sum_{i=1}^nu_{ij} y_i
> &= \sum_{i=1}^nu_{ij} \mathopen{}\left(\hat{\beta}_0 + \sum_k \hat{\beta}_k x_{ik} + \hat{\varepsilon}_i\right)\mathclose{} && \text{(fitted model)}
> \\
> &= \hat{\beta}_0 \sum_{i=1}^nu_{ij} + \sum_k \hat{\beta}_k \sum_{i=1}^nu_{ij} x_{ik} + \sum_{i=1}^nu_{ij} \hat{\varepsilon}_i && \text{(distribute)}
> \\
> &= \hat{\beta}_j \sum_{i=1}^nu_{ij} x_{ij} && \text{(zero sums)}
> \\
> &= \hat{\beta}_j \sum_{i=1}^nu_{ij}^2 && \text{(first result)}
> \end{aligned}
> \tag{31}$$
>
> Divide both sides by $\sum_{i=1}^nu_{ij}^2$ to solve for $\hat{\beta}_j$. The $u_{ij}$ depend only on $\mathbf{X}$, and the outcomes are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, so:
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(\hat{\beta}_j \mid\mathbf{X}\right)\mathclose{}}}
> &= {\operatorname{Var}\mathopen{}\left(\frac{\sum_{i=1}^nu_{ij} Y_i}{\sum_{i=1}^nu_{ij}^2} \mid\mathbf{X}\right)\mathclose{}} && \text{(solve for $\hat{\beta}_j$)}
> \\
> &= \frac{\sum_{i=1}^nu_{ij}^2 {{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathbf{X}\right)\mathclose{}}}}{\mathopen{}\left(\sum_{i=1}^nu_{ij}^2\right)\mathclose{}^2} && \text{(independence)}
> \\
> &= \frac{\sigma^2\sum_{i=1}^nu_{ij}^2}{\mathopen{}\left(\sum_{i=1}^nu_{ij}^2\right)\mathclose{}^2} && \text{(constant variance)}
> \\
> &= \frac{\sigma^2}{\sum_{i=1}^nu_{ij}^2} && \text{(cancel)}
> \\
> &= \frac{\sigma^2}{S_j (1 - R_j^2)} && \text{(definition of $R_j^2$)}
> \\
> &= \frac{\sigma^2}{S_j} \cdot \text{VIF}_j && \text{(definition of VIF)}
> \end{aligned}
> \tag{32}$$

> **NOTE:**
>
> **Example 16 (Variance inflation and standard error inflation)** Suppose a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) has two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), $x_1$ and $x_2$, with [sample correlation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-pearson-r) $r = 0.95$. Regressing $x_1$ on $x_2$ gives $R_1^2 = r^2 = 0.95^2 = 0.9025$. The [variance inflation factor](#def-vif) of $x_1$ is:
>
> $$\begin{aligned}
> \text{VIF}_1
> &= \frac{1}{1 - R_1^2} && \text{(definition)}
> \\ &= \frac{1}{1 - 0.9025} && \text{(substitute)}
> \\ &= \frac{1}{0.0975} && \text{(subtract)}
> \\ &\approx 10.26 && \text{(divide)}
> \end{aligned}
> \tag{33}$$
>
> By [Theorem 6](#thm-vif-variance), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\hat{\beta}_1$ is 10.26 times what it would be if the two predictors were [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated), so that $R_1^2 = 0$. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_1$ is $\sqrt{10.26} \approx 3.20$ times as large. [Figure 9](#fig-vif-curve) shows that the standard error increases slowly at first, and steeply when the [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) is near 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > se_multiplier <- function(r) sqrt(1 / (1 - r^2))
> > ggplot2::ggplot() +
> >   ggplot2::geom_function(fun = se_multiplier, xlim = c(0, 0.97)) +
> >   ggplot2::annotate(
> >     "point",
> >     x = 0.95, y = se_multiplier(0.95),
> >     color = "#D55E00", size = 3
> >   ) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Correlation between the two predictors",
> >     y = "Standard error multiplier"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Curve of the standard error multiplier against the correlation. It is 1 at correlation 0, about 1.15 at 0.5, about 2.3 at 0.9, and 3.2 at 0.95, where a dot marks the example.](predictor-selection_files/figure-revealjs/vif-curve-1.png)](predictor-selection_files/figure-revealjs/vif-curve-1.png "Figure 9: The standard error grows with the correlation between two predictors. The dot marks a correlation of 0.95.")
> >
> > Figure 9: The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) grows with the [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) between two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). The dot marks a correlation of 0.95.

> **NOTE:**
>
> **Example 17 (Standard error of the BMI coefficient, with and without waist circumference)** We continue [Example 14](#exm-vif-hers). We fit the model for LDL cholesterol again, without waist circumference. Then we compute the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in each model from [Theorem 6](#thm-vif-variance).
>
> Show R code
>
> ``` downlit
> ldl_no_waist <- lm(LDL ~ BMI + age, data = hers_waist)
> bmi_ss <- sum((hers_waist$BMI - mean(hers_waist$BMI))^2)
> bmi_se <- function(model) {
>   sigma(model) / sqrt(bmi_ss) * sqrt(car::vif(model)[["BMI"]])
> }
> se_no_waist <- bmi_se(ldl_no_waist)
> se_waist <- bmi_se(ldl_waist)
> stopifnot(
>   all.equal(se_no_waist, sqrt(vcov(ldl_no_waist)["BMI", "BMI"])),
>   all.equal(se_waist, sqrt(vcov(ldl_waist)["BMI", "BMI"]))
> )
> ```
>
> Both standard errors match those from [`lm()`](https://rdrr.io/r/stats/lm.html). Without waist circumference, the standard error is 0.132. With it, the standard error is 0.241, which is 1.82 times as large. [Figure 10](#fig-vif-se-hers) shows the wider [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bmi_intervals <- dplyr::bind_rows(
> >   "BMI and age" = broom::tidy(ldl_no_waist, conf.int = TRUE),
> >   "BMI, age, and waist" = broom::tidy(ldl_waist, conf.int = TRUE),
> >   .id = "model"
> > ) |>
> >   dplyr::filter(term == "BMI")
> > ggplot2::ggplot(bmi_intervals) +
> >   ggplot2::aes(x = estimate, y = model) +
> >   ggplot2::geom_pointrange(
> >     ggplot2::aes(xmin = conf.low, xmax = conf.high)
> >   ) +
> >   ggplot2::expand_limits(x = 0) +
> >   ggplot2::labs(
> >     x = "BMI coefficient (mg/dL per kg per square meter)",
> >     y = "Predictors in the model"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Estimates and 95 percent confidence intervals for the BMI coefficient. Without waist circumference, the estimate is about 0.35 and the interval runs from about 0.1 to 0.6. With waist circumference, the estimate is about 0.59 and the interval runs from about 0.1 to 1.1.](predictor-selection_files/figure-revealjs/vif-se-hers-intervals-1.png)](predictor-selection_files/figure-revealjs/vif-se-hers-intervals-1.png "Figure 10: The confidence interval for the BMI coefficient is wider when waist circumference is in the model.")
> >
> > Figure 10: The [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is wider when waist circumference is in the model.

## 10.3 Number of predictors

A widely used rule of thumb specifies a minimum number of observations (or events) per predictor:

- **Linear models**: at least 10 observations per predictor.
- **Logistic and Cox models**: at least 10 events per predictor (EPV).

This EPV guideline exists because with too many parameters relative to information in the data, coefficient estimates become imprecise and logistic/Cox models can behave poorly (e.g., converge to extreme estimates).

> **NOTE:**
>
> The precision of estimates depends on more than just the EPV: residual variance, effect size, and correlations among predictors all matter. Adding covariates that are weakly correlated with the primary predictor but explain substantial outcome variance can *improve* precision. Conversely, adding a single collinear covariate can degrade it severely.

The rule is best used as a **warning flag**: if the EPV falls below 10, check whether the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are unusually large, and whether [Wald](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) give consistent results. If problems are detected, tighten the backward selection criterion (e.g., to $p < 0.15$ or $p < 0.10$) and verify that a more parsimonious model gives consistent results.

## 10.4 Alternatives to backward selection

The main alternatives to backward selection are:

- **Best subsets**: screens all possible subsets of candidate predictors and selects the model minimizing a summary measure (adjusted $R^2$, [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), or a cross-validated PE measure). Computationally intensive for large sets of predictors.

- **Forward selection**: starts with an empty model and adds the predictor providing the greatest improvement at each step. More prone to missing *negatively confounded* sets of variables (sets where no member appears important unless all are included).

- **Stepwise selection**: augments forward selection by also allowing previously added variables to be removed. Better than pure forward but still misses some models that backward selection would find.

- **Bivariate screening**: evaluates each candidate predictor individually before multivariable modeling. Convenient but shares the limitation of forward selection.

> **NOTE:**
>
> Backward selection begins with the full set of candidates, so it is **less likely to miss negatively confounded sets** of variables — groups of variables that appear unimportant individually but are jointly important. Forward and stepwise selection will only include such sets if at least one member passes the inclusion criterion on its own.

## 10.5 Model selection complicates inference

When predictors are selected from the data, the [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) computed as if the model were pre-specified are no longer valid.

Specific problems include:

- **Inflated type-I error**: searching over many models greatly increases the chance of at least one spurious finding.
- **Testimation bias**: selected predictors tend to have overstated estimated effects, because we select those that appear large by chance.
- **Biased CIs**: confidence intervals are too narrow because they do not account for model uncertainty.

How much these issues matter depends on the inferential goal:

- **Prediction** (Goal 1): [Cross-validation](#def-kfold) of a PE measure protects against [overfitting](#def-overfitting) without relying on p-values, so inference is least affected.

- **Evaluating a primary predictor** (Goal 2): The primary predictor is included by default in all candidate models, so its estimate is relatively unaffected by selection. Post-selection inference is most problematic when the primary predictor is of borderline significance.

- **Identifying multiple predictors** (Goal 3): Selection most severely complicates inference here, since p-values for all retained predictors are of direct interest. Careful pre-specification, use of inclusive models, and the Allen–Cady procedure (see [Section 6.2](#sec-pred-sel-allen-cady)) reduce, but do not eliminate, this problem.

> **TIP:**
>
> When selection procedures are used:
>
> 1.  Report the **full candidate predictor list**.
> 2.  Report the **selection criterion and procedure** used.
> 3.  Interpret **novel, weak, and borderline significant** findings with explicit caution.
> 4.  Examine **alternative models** with different predictor subsets and report consistency of key results.

# 11 Summary

Predictor selection is the process of choosing appropriate variables for inclusion in a multivariable regression model. The right approach depends on the **inferential goal**:

**For prediction** (Goal 1):

- Pre-specify well-motivated candidate predictors.
- Use [cross-validation](#def-kfold) of a target PE measure to select among models without [overfitting](#def-overfitting).
- Shrinkage methods ([LASSO](#sec-pred-sel-lasso), ridge) are effective when there are many candidates.

**For evaluating a predictor of primary interest** (Goal 2):

- Use a DAG to identify [confounders](../chapters/causal-inference.llms.md#def-confounder), [mediators](../chapters/causal-inference.llms.md#def-mediator), and [colliders](../chapters/causal-inference.llms.md#def-collider).
- Include all well-established confounders for face validity.
- Use backward selection with a liberal criterion ($p < 0.2$) to remove apparent non-confounders.
- In randomized trials, covariates are not required for confounding control but improve precision (and de-attenuate estimates in logistic/Cox models).
- Pre-specify adjusted analyses in trial protocols.

**For identifying multiple important predictors** (Goal 3):

- Apply the same inclusive strategy as Goal 2.
- Consider the Allen–Cady modified backward selection procedure to limit false-positive findings.
- Interpret novel, weak, and borderline significant associations cautiously; report all candidate predictors considered.

**Across all goals**:

- [Collinearity](#def-collinearity) between a primary predictor and a confounder can inflate [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE); between adjustment variables, it does not.
- The EPV rule (10 events per predictor) flags potential problems but is not a hard limit.
- Model selection complicates inference: nominal [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are anticonservative when predictors have been selected from the data.

# Learning Objectives

After completing this chapter, students should be able to:

1.  **Identify the inferential goal** of a predictor selection problem (prediction, evaluating a primary predictor, or identifying multiple important predictors) and choose an appropriate strategy.
2.  **Use a DAG** to identify confounders, mediators, and colliders, and determine which covariates to include or exclude.
3.  **Apply backward selection with a liberal criterion** to select confounders in observational studies.
4.  **Use AIC and BIC** to compare alternative models.
5.  **Apply and interpret the LASSO**, including cross-validated selection of $\lambda$.
6.  **Explain why stepwise selection is problematic** and describe its known pitfalls.
7.  **Describe the bias–variance trade-off** and explain why cross-validation provides a less optimistic estimate of PE than naive within-sample measures.
8.  **Identify and handle collinearity**, including using the VIF and understanding its implications for different inferential goals.
9.  **Articulate how model selection complicates inference** and describe best practices for reporting in each inferential context.

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

G. Heinze, C. Wallisch, and D. Dunkler, “Variable selection – A review and recommendations for the practicing statistician,” *Biometrical Journal*, vol. 60, no. 3, pp. 431–449, 2018, doi: [10.1002/bimj.201700067](https://doi.org/10.1002/bimj.201700067).

\[3\]

G. Shmueli, “To explain or to predict?” *Statistical Science*, vol. 25, no. 3, pp. 289–310, 2010, doi: [10.1214/10-STS330](https://doi.org/10.1214/10-STS330).

\[4\]

Wiktionary contributors, “Explanatory — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/explanatory>

\[5\]

Wiktionary contributors, “Modeling — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/modeling>

\[6\]

UK Prospective Diabetes Study (UKPDS) Group, “Intensive blood-glucose control with sulphonylureas or insulin compared with conventional treatment and risk of complications in patients with type 2 diabetes (UKPDS 33),” *The Lancet*, vol. 352, no. 9131, pp. 837–853, 1998, doi: [10.1016/S0140-6736(98)07019-6](https://doi.org/10.1016/S0140-6736(98)07019-6).

\[7\]

Wiktionary contributors, “Descriptive — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/descriptive>

\[8\]

L. C. Walter *et al.*, “Development and validation of a prognostic index for 1-year mortality in older adults after hospitalization,” *JAMA*, vol. 285, no. 23, pp. 2987–2994, 2001, doi: [10.1001/jama.285.23.2987](https://doi.org/10.1001/jama.285.23.2987).

\[9\]

F. Grodstein *et al.*, “Postmenopausal hormone use and secondary prevention of coronary events in the Nurses’ Health Study: A prospective, observational study,” *Annals of Internal Medicine*, vol. 135, no. 1, pp. 1–8, 2001, doi: [10.7326/0003-4819-135-1-200107030-00007](https://doi.org/10.7326/0003-4819-135-1-200107030-00007).

\[10\]

E. S. Orwoll, D. C. Bauer, T. M. Vogt, K. M. Fox, and S. of Osteoporotic Fractures Research Group, “Axial bone mass in older women,” *Annals of Internal Medicine*, vol. 124, no. 3, pp. 187–196, 1996.

\[11\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[12\]

D. G. Kleinbaum and M. Klein, *Logistic regression: A self-learning text*, 3rd ed. Springer, 2010. Available: <https://link.springer.com/book/10.1007/978-1-4419-1742-3>

\[13\]

R. M. Mickey and S. Greenland, “The impact of confounder selection criteria on effect estimation,” *American Journal of Epidemiology*, vol. 129, no. 1, pp. 125–137, Jan. 1989, doi: [10.1093/oxfordjournals.aje.a115101](https://doi.org/10.1093/oxfordjournals.aje.a115101).

\[14\]

S. Greenland, “Modeling and variable selection in epidemiologic analysis,” *American Journal of Public Health*, vol. 79, no. 3, pp. 340–349, Mar. 1989, doi: [10.2105/AJPH.79.3.340](https://doi.org/10.2105/AJPH.79.3.340).

\[15\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[16\]

D. M. Allen and F. B. Cady, *Analyzing experimental data by regression*. Belmont, CA: Lifetime Learning Publications, 1982.

\[17\]

E. Vittinghoff *et al.*, “Risk factors and secondary prevention in women with heart disease: The Heart and Estrogen/progestin Replacement Study,” *Annals of Internal Medicine*, vol. 139, no. 4, pp. 274–281, 2003, doi: [10.7326/0003-4819-139-4-200308190-00006](https://doi.org/10.7326/0003-4819-139-4-200308190-00006).

\[18\]

D. M. Allen, “The relationship between variable selection and data agumentation and a method for prediction,” *Technometrics*, vol. 16, no. 1, pp. 125–127, 1974, doi: [10.1080/00401706.1974.10489157](https://doi.org/10.1080/00401706.1974.10489157).

\[19\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[20\]

C. L. Mallows, “Some comments on $C_p$,” *Technometrics*, vol. 15, no. 4, pp. 661–675, 1973, doi: [10.1080/00401706.1973.10489103](https://doi.org/10.1080/00401706.1973.10489103).

\[21\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[22\]

Wikipedia contributors, “Variance inflation factor — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Variance_inflation_factor>

\[23\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

Back to top
