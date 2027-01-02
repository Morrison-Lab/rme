# Predictor Selection

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Choosing which variables to include in a regression model

Published

Last modified: 2027-01-02: 14:40:00 (UTC)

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

# Acknowledgements

This content is adapted from:

- [\[1, Ch. 10\]](#ref-vittinghoff2e)
- [\[2\]](#ref-heinze2018variable)

# 1 Introduction

## 1.1 Why predictor selection matters

In regression modeling, we often have many potential predictors available, but including too many predictors can cause problems:

- **[Overfitting](#def-overfitting)**: the model fits [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) and [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) poorly for new [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, p. 397\]](#ref-vittinghoff2e).
- **[Multicollinearity](#def-collinearity)**: when two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) are highly [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation), their [estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) can become quite imprecise [\[1, p. 421\]](#ref-vittinghoff2e).
- **Less [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision)**: adding less important predictors can increase the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) without reducing [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) by a similar amount [\[1, p. 397\]](#ref-vittinghoff2e).

Excluding important predictors can also cause problems:

- **[Confounding](../chapters/causal-inference.llms.md#def-confounding-obs) bias**: omitting a common cause of the exposure and outcome distorts the estimated association. Ruling out confounding is “the main problem” when we evaluate one predictor in observational data [\[1, p. 407\]](#ref-vittinghoff2e).
- **Less precision and [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power)**: in an experiment with a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) outcome, adjusting for important predictors measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) can make the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the treatment effect less variable, because it reduces the unexplained variation in the outcome [\[1, pp. 416–417\]](#ref-vittinghoff2e).

## 1.2 Strategies for predictor selection

There are four main ways to select [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors):

1.  **Science-driven (purposeful) selection**: Use subject-matter knowledge and a [causal diagram (DAG)](../chapters/causal-inference.llms.md#sec-pred-sel-dag) to identify which variables to include. Vittinghoff et al. recommend specifying the hypothesized relationships in a DAG when the goal is to evaluate one predictor of primary interest [\[1, p. 427\]](#ref-vittinghoff2e).

2.  **Testing-based selection**: Use statistical tests to decide which predictors to include. Examples include forward selection, backward elimination, and stepwise selection. These methods have several problems [\[1, pp. 425–426\]](#ref-vittinghoff2e) (see [stepwise selection](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-stepwise)).

3.  **Criterion-based selection**: Compare models using information criteria such as [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) or [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic). These criteria add a penalty for each additional variable [\[1, p. 398\]](#ref-vittinghoff2e) (see [AIC and BIC](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-aic-bic)).

4.  **Penalized regression**: Use a method that shrinks the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) toward zero. The [LASSO](../chapters/automated-predictor-selection.llms.md#def-lasso) drops the least important variables and shrinks the less precisely [estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the others [\[1, p. 419\]](#ref-vittinghoff2e), so one fit both selects predictors and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) their coefficients (see [the LASSO](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso)).

## 1.3 The role of subject-matter knowledge

Regardless of which selection strategy is used, subject-matter knowledge should guide model building [\[2, Sec. 2.2.5\]](#ref-heinze2018variable).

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
> **Definition 2.1 (Explanatory modeling)**
>
> **Explanatory modeling** is “the use of statistical models for testing causal explanations” [\[3, Sec. 1.1\]](#ref-shmueli2010explain), [\[4\]](#ref-wiktionary_explanatory), [\[5\]](#ref-wiktionary_modeling). A [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is explanatory when it addresses a causal question.

> **NOTE:**
>
> **Example 2.1 (Testing whether glucose treatment prevents complications)** Researchers in the UK Prospective Diabetes Study randomized 3,867 patients with newly diagnosed type 2 diabetes to intensive or conventional treatment of their blood glucose, and compared the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of complications in the two groups [\[6\]](#ref-ukpds1998intensive). Its analysis is [explanatory modeling](#def-explanatory-modeling), because it asks about a cause: does lowering blood glucose prevent complications?

[Predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) has a different purpose: “[predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) new or future [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)” [\[3, Sec. 1.2\]](#ref-shmueli2010explain). A third kind of modeling does neither.

> **NOTE:**
>
> **Definition 2.2 (Descriptive modeling)**
>
> **Descriptive modeling** is modeling “aimed at summarizing or representing the data structure in a compact manner” [\[3, Sec. 1.3\]](#ref-shmueli2010explain), [\[5\]](#ref-wiktionary_modeling), [\[7\]](#ref-wiktionary_descriptive). A [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is descriptive when it summarizes an association, rather than supporting a causal conclusion or a [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction).

> **NOTE:**
>
> **Example 2.2 (Summarizing how blood pressure varies with age)**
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
> In the HERS trial, the mean systolic blood pressure at baseline was higher in older women, by about 4.7 mmHg for each 10 years of age. [Figure 2.1](#fig-descriptive-modeling) shows the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line. This line is [descriptive modeling](#def-descriptive-modeling), because it summarizes the values for 2,763 women in two numbers, and it makes no claim about the reason for the pattern.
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
> >   )
> > ```
> >
> > [![Scatterplot of systolic blood pressure against age for the women in HERS. The points spread widely, mostly from 100 to 180 mmHg at every age. A straight fitted line rises slowly from about 125 mmHg at the youngest ages to about 141 mmHg at the oldest.](predictor-selection_files/figure-revealjs/explain-predict-sbp-plot-1.png)](predictor-selection_files/figure-revealjs/explain-predict-sbp-plot-1.png "Figure 2.1: Systolic blood pressure at baseline and age, for the women in the HERS trial. The line is the least squares fit.")
> >
> > Figure 2.1: Systolic blood pressure at baseline and age, for the women in the HERS trial. The line is the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit.

### 2.1.1 One coefficient, two purposes

A [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) can be helpful for [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) and misleading as an explanation.

> **NOTE:**
>
> **Example 2.3 (Glucose treatment predicts higher glucose, although it lowers glucose)**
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
> Among the 728 women in the HERS trial who had diabetes, [Figure 2.2](#fig-glucose-treatment) compares the women who took insulin or diabetes pills with the women who took neither. The treated women had the higher mean fasting glucose: 163 mg/dL, compared with 139 mg/dL. In a linear model that also includes age and body mass index, the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of treatment is 23.2 mg/dL ([standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) 3.8).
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
> >   )
> > ```
> >
> > [![Two box plots of fasting glucose for women with diabetes in HERS. Women taking neither insulin nor diabetes pills have a median near 132 mg/dL and a few values up to about 300 mg/dL. Women taking insulin or diabetes pills have a higher median, near 157 mg/dL, and a much taller box and whiskers, reaching from about 30 to 300 mg/dL.](predictor-selection_files/figure-revealjs/explain-predict-glucose-plot-1.png)](predictor-selection_files/figure-revealjs/explain-predict-glucose-plot-1.png "Figure 2.2: Fasting glucose at baseline by treatment for diabetes, for the women in the HERS trial who had diabetes.")
> >
> > Figure 2.2: Fasting glucose at baseline by treatment for diabetes, for the women in the HERS trial who had diabetes.

> **NOTE:**
>
> *Remark 2.1* (Prediction assumes that the system stays the same).
>
> A [predictive model](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) describes what will happen if we leave the system as it is. A causal model describes what will happen if we change the system.
>
> In [Example 2.3](#exm-glucose-treatment), the predictive model can tell us which women are likely to have high glucose, as long as doctors keep choosing treatments in the same way. It can’t tell us what would happen to a woman’s glucose if she started insulin, because starting insulin changes the process that produced the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> The two kinds of model can work together: a [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) can show who needs help, and a causal effect can show which treatment would help them.

### 2.1.2 The purpose changes each modeling step

[Table 2.1](#tbl-explain-predict-steps) compares the steps of explanatory and [predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model).

> **NOTE:**
>
> | Step | [Explanatory modeling](#def-explanatory-modeling) | [Predictive modeling](https://morrison-lab.github.io/sds/model-validation.html#def-predictive-model) |
> |:---|:---|:---|
> | Choose [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) | By causal role: include [confounders](../chapters/causal-inference.llms.md#def-confounder), and leave out [mediators](../chapters/causal-inference.llms.md#def-mediator) and [colliders](../chapters/causal-inference.llms.md#def-collider) | By association with the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), among the covariates known when we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) |
> | Handle [collinear](#def-collinearity) covariates | A problem: they widen the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the effect | A smaller problem: the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) can still be accurate |
> | Choose the error to reduce | [Bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) in the effect | [Prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), which combines bias and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) |
> | Evaluate the model | Compare it with the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and with the causal assumptions | [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) its prediction error in data that weren’t used to fit it |
>
> Table 2.1: The purpose of a model changes each step of building it. Adapted from section 2 of Shmueli [\[3\]](#ref-shmueli2010explain).

For example, length of stay in the hospital may be strongly associated with readmission, but a model that [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) readmission on the day of admission can’t use it, because nobody knows it yet.

### 2.1.3 The true model isn’t always the best predictor

> **NOTE:**
>
> **Exercise 2.1 (Leaving out a covariate that matters)** Suppose that the mean of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) truly changes with a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so the [slope of](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) that covariate isn’t zero.
>
> When does leaving the covariate out of the model make its [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) more accurate?

> **NOTE:**
>
> **Theorem 2.1 (Leaving out a covariate with a small slope improves prediction)** Suppose that for $i = 1, \ldots, n$,
>
> $$Y_i = \alpha+ \beta x_i + \varepsilon_i,
> \tag{2.1}$$
>
> where the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $x_i$ are constants that aren’t all equal, and the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon_i$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let $\hat{\beta}$ be the [least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of $\beta$, let ${\bar{x}}$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the covariate values, and define:
>
> $$S \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}
> \tag{2.2}$$
>
> A new person’s covariate value [differs from](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the mean ${\bar{x}}$ by a nonzero amount $d$, and their [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_0$ follows the same model, independently of the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). We can [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) $Y_0$ with the covariate or without it:
>
> $$\begin{aligned}
> P_1 &\stackrel{\text{def}}{=}{\bar{Y}} + \hat{\beta}d
> && \text{(with the covariate)}
> \\ P_0 &\stackrel{\text{def}}{=}{\bar{Y}}
> && \text{(without it)}
> \end{aligned}
> \tag{2.3}$$
>
> Then the two [expected squared prediction errors](https://morrison-lab.github.io/sds/model-validation.html#def-epe) differ by:
>
> $${\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> = d^2 \mathopen{}\left(\frac{\sigma^2}{S} - \beta^2\right)\mathclose{}
> \tag{2.4}$$
>
> The [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) without the covariate has the smaller [expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) exactly when the squared [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta^2$ is less than the variance $\sigma^2/ S$ of its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> *Proof*. **The [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).** The [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) $x_i - {\bar{x}}$ [sum to 0](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sum-deviations-zero), so:
>
> $$\begin{aligned}
> S
> &= \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}
> && \text{(definition of } S \text{)}
> \\
> &= \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} x_i
> - {\bar{x}}\sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}
> && \text{(distribute)}
> \\
> &= \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} x_i
> - {\bar{x}}\cdot 0
> && \text{(deviations sum to 0)}
> \\
> &= \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} x_i
> && \text{(subtract 0)}
> \end{aligned}
> \tag{2.5}$$
>
> The slope estimate is then:
>
> $$\begin{aligned}
> \hat{\beta}
> &= \frac{1}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} Y_i
> \\
> &\quad \text{(least squares)}
> \\
> &= \frac{1}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} \mathopen{}\left(\alpha+ \beta x_i + \varepsilon_i\right)\mathclose{}
> \\
> &\quad \text{(the model)}
> \\
> &= \frac{\alpha}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}
> + \frac{\beta}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} x_i
> + \frac{1}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} \varepsilon_i
> \\
> &\quad \text{(distribute and split the sum)}
> \\
> &= 0 + \frac{\beta}{S} S
> + \frac{1}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} \varepsilon_i
> \\
> &\quad \text{(deviations sum to 0; the second sum is } S \text{)}
> \\
> &= \beta+ \frac{1}{S} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} \varepsilon_i
> \\
> &\quad \text{(simplify)}
> \end{aligned}
> \tag{2.6}$$
>
> Define the error of the slope estimate:
>
> $$V \stackrel{\text{def}}{=}\hat{\beta}- \beta
> \tag{2.7}$$
>
> By [Equation 2.6](#eq-omit-slope), $V$ is a weighted sum of the errors $\varepsilon_i$, so ${\mathbb{E}\mathopen{}\left[V\right]\mathclose{}} = 0$, and:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(V\right)\mathclose{}}
> && \text{(} V \text{ has mean 0)}
> \\
> &= \frac{1}{S^2} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2} \sigma^2
> && \text{(independent errors)}
> \\
> &= \frac{1}{S^2} S \sigma^2
> && \text{(the sum is } S \text{)}
> \\
> &= \frac{\sigma^2}{S}
> && \text{(divide by } S \text{)}
> \end{aligned}
> \tag{2.8}$$
>
> **The error in the mean.** Averaging [Equation 2.1](#eq-omit-model) over $i$ gives:
>
> $${\bar{Y}} = \alpha+ \beta{\bar{x}}+ {\bar{\varepsilon}}
> \tag{2.9}$$
>
> Define:
>
> $$U \stackrel{\text{def}}{=}\varepsilon_0 - {\bar{\varepsilon}}
> \tag{2.10}$$
>
> Then ${\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} = 0$. The new error $\varepsilon_0$ has mean 0 and is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $V$, so:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\varepsilon_0 V\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\bar{\varepsilon}} V\right]\mathclose{}}
> && \text{(linearity)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\varepsilon_0\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[V\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\bar{\varepsilon}} V\right]\mathclose{}}
> && \text{(} \varepsilon_0 \text{ is independent of } V \text{)}
> \\
> &= - {\mathbb{E}\mathopen{}\left[{\bar{\varepsilon}} V\right]\mathclose{}}
> && \text{(} \varepsilon_0 \text{ has mean 0)}
> \\
> &= - \frac{1}{nS} \sum_{i=1}^n{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} \sigma^2
> && \text{(independent errors)}
> \\
> &= 0
> && \text{(deviations sum to 0)}
> \end{aligned}
> \tag{2.11}$$
>
> **The two [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error).** Without the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):
>
> $$\begin{aligned}
> Y_0 - P_0
> &= \alpha+ \beta\mathopen{}\left({\bar{x}}+ d\right)\mathclose{} + \varepsilon_0 - {\bar{Y}}
> && \text{(the model)}
> \\
> &= \beta d + \varepsilon_0 - {\bar{\varepsilon}}
> && \text{(substitute } {\bar{Y}} \text{)}
> \\
> &= \beta d + U
> && \text{(definition of } U \text{)}
> \end{aligned}
> \tag{2.12}$$
>
> With the covariate:
>
> $$\begin{aligned}
> Y_0 - P_1
> &= Y_0 - P_0 - \hat{\beta}d
> && \text{(definition of } P_1 \text{)}
> \\
> &= \beta d + U - \hat{\beta}d
> && \text{(previous result)}
> \\
> &= U - d V
> && \text{(definition of } V \text{)}
> \end{aligned}
> \tag{2.13}$$
>
> **Their [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square).**
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\
> &= \beta^2 d^2 + 2 \beta d {\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}}
> && \text{(expand)}
> \\
> &= \beta^2 d^2 + {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}}
> && \text{(} {\mathbb{E}\mathopen{}\left[U\right]\mathclose{}} = 0 \text{)}
> \end{aligned}
> \tag{2.14}$$
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\
> &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} - 2 d {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}} + d^2 {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> && \text{(expand)}
> \\
> &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} + d^2 {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}}
> && \text{(} {\mathbb{E}\mathopen{}\left[U V\right]\mathclose{}} = 0 \text{)}
> \\
> &= {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} + d^2 \frac{\sigma^2}{S}
> && \text{(} {\mathbb{E}\mathopen{}\left[V^2\right]\mathclose{}} \text{)}
> \end{aligned}
> \tag{2.15}$$
>
> Subtracting [Equation 2.14](#eq-omit-mse-without) from [Equation 2.15](#eq-omit-mse-with) gives [Equation 2.4](#eq-omit-difference):
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_1\right)\mathclose{}}^{2}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_0 - P_0\right)\mathclose{}}^{2}\right]\mathclose{}}
> \\
> &= d^2 \frac{\sigma^2}{S} - \beta^2 d^2
> && \text{(} {\mathbb{E}\mathopen{}\left[U^2\right]\mathclose{}} \text{ cancels)}
> \\
> &= d^2 \mathopen{}\left(\frac{\sigma^2}{S} - \beta^2\right)\mathclose{}
> && \text{(factor)}
> \end{aligned}
> \tag{2.16}$$
>
> The right side is positive exactly when the squared slope is less than $\sigma^2/ S$, which is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\hat{\beta}$ by [Equation 2.8](#eq-omit-slope-variance).

Shmueli [\[3, Appendix\]](#ref-shmueli2010explain) compares models with and without a second [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in the same way, and cites a version for several omitted covariates.

> **NOTE:**
>
> **Example 2.4 (In a small sample, leaving out age predicts blood pressure better)**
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
> In [Example 2.2](#exm-descriptive-modeling), the [slope of](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) systolic blood pressure on age is 0.47 mmHg per year, the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is 18.8 mmHg, and the standard deviation of age is 6.7 years. Suppose that these values are the true ones. We fit the model to a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of $n$ women with the same spread of ages, and we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the blood pressure of a new woman who is 10 years older than their mean age.
>
> [Figure 2.3](#fig-omit-weak-covariate) shows the two [expected squared prediction errors](https://morrison-lab.github.io/sds/model-validation.html#def-epe) from [Theorem 2.1](#thm-omit-weak-covariate). With 15 women, the [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) without age is better: its [expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) is 398 mmHg², compared with 433 mmHg² for the prediction with age. With 100 women, the order is reversed: the two values are 378 and 364 mmHg². Leaving out age is better in samples of up to 36 women.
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
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two curves of expected squared prediction error against sample size, from 10 to 100 women. Both fall as the sample grows. The curve with age starts much higher, at about 480 mmHg squared, and falls faster. The curves cross near 37 women, and after that the curve with age is slightly lower.](predictor-selection_files/figure-revealjs/omit-covariate-plot-1.png)](predictor-selection_files/figure-revealjs/omit-covariate-plot-1.png "Figure 2.3: Expected squared error for the blood pressure of a new woman 10 years older than the sample’s mean age, for the predictions with and without age.")
> >
> > Figure 2.3: [Expected squared error](https://morrison-lab.github.io/sds/model-validation.html#def-epe) for the blood pressure of a new woman 10 years older than the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample)’s mean age, for the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) with and without age.

## 2.2 Three inferential goals

The appropriate strategy for predictor selection depends on the inferential goal of the analysis. Vittinghoff et al. [\[1, Ch. 10\]](#ref-vittinghoff2e) distinguishes three distinct goals:

### 2.2.1 Goal 1: Prediction

The primary aim is to minimize [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) for new observations. The predictors’ individual causal interpretations are secondary.

> **NOTE:**
>
> **Example 2.5** *Example*: Walter et al. [\[8\]](#ref-Walter2001) developed a model to identify older adults at high risk of death following hospitalization, using backward selection on a development set and validating predictions in an independent hospital.

For this goal, we use measures of **prediction error** (PE) to choose among candidate models. [Overfitting](#def-overfitting) is the main concern: a model that fits the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) in one [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) new observations poorly [\[1, p. 397\]](#ref-vittinghoff2e). Strategies such as [cross-validation](#def-kfold) and penalized regression (see [Chapter 3](#sec-pred-sel-prediction) and [the LASSO](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso)) protect against overfitting.

### 2.2.2 Goal 2: Evaluating a predictor of primary interest

The aim is to obtain a valid, minimally confounded estimate of the association between a specific exposure and the outcome.

> **NOTE:**
>
> **Example 2.6** *Example*: Grodstein et al. [\[9\]](#ref-Grodstein2001) estimated the effect of hormone therapy on CHD risk in the Nurses’ Health Study (NHS), controlling for a wide range of known CHD risk factors to minimize confounding.

In observational studies, [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) is “a central problem” [\[1, p. 396\]](#ref-vittinghoff2e). In randomized trials (like HERS), we do not usually need to adjust for confounding of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure). For a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), adjusting for strong prognostic [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) can still make the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) treatment effect more [precise](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) [\[1, pp. 416–417\]](#ref-vittinghoff2e). DAGs (see the [causal inference chapter](../chapters/causal-inference.llms.md#sec-pred-sel-dag)) are especially useful for this goal.

### 2.2.3 Goal 3: Identifying the important predictors of an outcome

The aim is to discover which predictors are independently associated with the outcome.

> **NOTE:**
>
> **Example 2.7** *Example*: Orwoll et al. [\[10\]](#ref-Orwoll1996) examined independent predictors of bone mass in the Study of Osteoporotic Fractures (SOF), including all predictors [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) at $p < 0.05$ in age-adjusted models.

Most or all of the associations in the model are of interest, so [false-positive findings](https://morrison-lab.github.io/sds/classification.html#def-false-positive) matter more than for the other goals [\[1, p. 418\]](#ref-vittinghoff2e). Vittinghoff et al. [\[1, p. 396\]](#ref-vittinghoff2e) calls this goal “the most difficult of the three”, and recommends:

- inclusive models
- a way of selecting [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) that protects against false-positive findings
- cautious interpretation of weak associations

[Section 5.1](#sec-pred-sel-multiple) gives the details.

In practice, these goals often overlap. For example, an analysis can estimate the causal effect of treatment (Goal 2) while also selecting additional prognostic covariates to improve individualized risk prediction performance (Goal 1) in the same model-building workflow.

## 2.3 Causal thinking and DAGs

DAG material for this course is covered in the [causal inference chapter](../chapters/causal-inference.llms.md#sec-pred-sel-dag).

For the worked examples, see:

- [The HERS DAG example](../chapters/causal-inference.llms.md#sec-pred-sel-hers-dag)
- [The WCGS DAG example](../chapters/causal-inference.llms.md#sec-pred-sel-wcgs-dag)

# 3 Prediction

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Prediction and Classification*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-20.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-6%20Measures%20of%20Classification%20Success.pdf)) covers sensitivity, [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity), predictive values, and ROC curves for classifying outcomes with a fitted [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) [\[11\]](#ref-rocke2021epi204).

## 3.1 Bias–variance trade-off and overfitting

When building a prediction model, adding more predictors generally **reduces [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias)**: the model better captures the true relationships in the population. But it also **increases [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance)**: more parameters to estimate means more sampling variability, and the model can start to fit noise in the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set).

Including too many predictors relative to the effective [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) size causes [overfitting](https://morrison-lab.github.io/sds/model-validation.html#def-overfitting).

A good prediction model [minimizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) bias and the variance — the **[bias–variance trade-off](https://morrison-lab.github.io/sds/model-validation.html#def-bias-variance-tradeoff)**. Adding a predictor helps only if the reduction in squared bias outweighs the increase in variance.

## 3.2 Numerical example of overfitting

[Table 3.1](#tbl-overfit-example) gives a simple numerical example. A parsimonious model and an intentionally overfit model are both trained on the same [development set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set). The overfit model adds many noise predictors that have no true relationship with LDL.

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
> Table 3.1: Numerical example showing overfitting: lower training error but worse validation error.

In this example, the overfit model usually has lower training [sample root mean squared error (sRMSE)](https://morrison-lab.github.io/sds/estimation.html#def-rmse) but higher validation sRMSE, which is the defining pattern of [overfitting](#def-overfitting).

## 3.3 Measures of prediction error

To select a model that minimizes [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), we need a measure of PE that does not simply increase with the number of predictors.

For **[continuous outcomes](https://morrison-lab.github.io/sds/data.html#def-continuous-var)**:

- **[Adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared)** $R^2$ penalizes the number $p$ of [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors):

  $$R^2_{\text{adj}} = 1 - \frac{n- 1}{n- p - 1} \mathopen{}\left(1 - R^2\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
  \tag{3.1}$$

  Adding a predictor increases the adjusted $R^2$ only if its [partial F-statistic](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) is larger than 1, as [Theorem 3.1](#thm-adjusted-r2-f) says.

- **[AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic)** and **[BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic)** impose steeper penalties [\[1, p. 398\]](#ref-vittinghoff2e). For a model with $p^{*}$ [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) and the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}}$:

  $$\begin{aligned}
  \operatorname{AIC}&\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*}% <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
  \\
  \operatorname{BIC}&\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
  \end{aligned}
  \tag{3.2}$$

  (see [AIC and BIC](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-aic-bic)).

> **NOTE:**
>
> **Theorem 3.1 (Adjusted** $R^2$ is larger for the larger model exactly when $F$ is larger than 1) Let two [nested linear regression models](../chapters/linear-models-fit-and-selection.llms.md#def-nested-lm) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) be [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) to the same $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let $\operatorname{RSS}_0$ and $\operatorname{RSS}_1$ be the [residual sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of the smaller and the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models). Suppose that:
>
> - the larger model has $p$ [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), and the smaller model has $q$ fewer
> - the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), $n$, is larger than $p + 1$
> - the larger model does not fit perfectly, so that $\operatorname{RSS}_1$ is positive
>
> Let $F$ be the [partial F-statistic](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) that compares the two models. Then the [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ of the larger model is larger than that of the smaller model exactly when $F$ is larger than 1:
>
> $$\mathopen{}\left(R^2_{\text{adj}, 1} > R^2_{\text{adj}, 0}\right)\mathclose{} \iff \mathopen{}\left(F > 1\right)\mathclose{}
> \tag{3.3}$$

> **NOTE:**
>
> *Proof*. Let $\nu$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) $n- p - 1$ of the [larger model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models)’s [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). The smaller model has $q$ fewer [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), so its residual sum of squares has $\nu + q$ degrees of freedom. Both models have the same [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), so they have the same [total sum of squares](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-tss) $\operatorname{TSS}$. It is positive, because it is at least as large as $\operatorname{RSS}_1$. Compare the two values of the [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$:
>
> $$\begin{aligned}
> & R^2_{\text{adj}, 1} > R^2_{\text{adj}, 0}
> \\ &\iff 1 - \frac{\operatorname{RSS}_1 / \nu}{\operatorname{TSS}/ (n- 1)} > 1 - \frac{\operatorname{RSS}_0 / (\nu + q)}{\operatorname{TSS}/ (n- 1)}
> \\ &\qquad \text{(definition of adjusted } R^2 \text{)}
> \\ &\iff -\frac{\operatorname{RSS}_1 / \nu}{\operatorname{TSS}/ (n- 1)} > -\frac{\operatorname{RSS}_0 / (\nu + q)}{\operatorname{TSS}/ (n- 1)}
> \\ &\qquad \text{(subtract 1)}
> \\ &\iff \frac{\operatorname{RSS}_1}{\nu} < \frac{\operatorname{RSS}_0}{\nu + q}
> \\ &\qquad \text{(multiply by the negative number } -\operatorname{TSS}/ (n- 1) \text{)}
> \\ &\iff \operatorname{RSS}_1 (\nu + q) < \operatorname{RSS}_0 \nu
> \\ &\qquad \text{(multiply by the positive number } \nu (\nu + q) \text{)}
> \\ &\iff \operatorname{RSS}_1 \nu + \operatorname{RSS}_1 q < \operatorname{RSS}_0 \nu
> \\ &\qquad \text{(distribute)}
> \\ &\iff \operatorname{RSS}_1 q < \operatorname{RSS}_0 \nu - \operatorname{RSS}_1 \nu
> \\ &\qquad \text{(subtract } \operatorname{RSS}_1 \nu \text{)}
> \\ &\iff \operatorname{RSS}_1 q < \mathopen{}\left(\operatorname{RSS}_0 - \operatorname{RSS}_1\right)\mathclose{} \nu % <!-- check-macro-expansions: allow: a difference of two sums of squares, neither a fixed reference -->
> \\ &\qquad \text{(factor out } \nu \text{)}
> \\ &\iff 1 < \frac{\mathopen{}\left(\operatorname{RSS}_0 - \operatorname{RSS}_1\right)\mathclose{} \nu}{q \operatorname{RSS}_1} % <!-- check-macro-expansions: allow: a difference of two sums of squares, neither a fixed reference -->
> \\ &\qquad \text{(divide by the positive number } q \operatorname{RSS}_1 \text{)}
> \\ &\iff 1 < \frac{\mathopen{}\left(\operatorname{RSS}_0 - \operatorname{RSS}_1\right)\mathclose{} / q}{\operatorname{RSS}_1 / \nu} % <!-- check-macro-expansions: allow: a difference of two sums of squares, neither a fixed reference -->
> \\ &\qquad \text{(divide top and bottom by } q \nu \text{)}
> \\ &\iff 1 < F
> \\ &\qquad \text{(definition of } F \text{)}
> \end{aligned}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.1 (Adding one predictor to a model for LDL cholesterol)**
>
> Start from the [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) for LDL cholesterol in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with body mass index as its only [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). [Table 3.2](#tbl-adjusted-r2-f) adds one more predictor at a time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > added <- c("glucose", "waist", "SBP")
> > hers_complete <- hers_ldl |>
> >   tidyr::drop_na(LDL, BMI, glucose, waist, SBP)
> > ldl_small <- lm(LDL ~ BMI, data = hers_complete)
> > compare_added <- function(variable) {
> >   larger_terms <- c("BMI", variable)
> >   larger_formula <- reformulate(larger_terms, response = "LDL")
> >   ldl_large <- lm(larger_formula, data = hers_complete)
> >   f_table <- anova(ldl_small, ldl_large)
> >   small_summary <- summary(ldl_small)
> >   large_summary <- summary(ldl_large)
> >   tibble::tibble(
> >     predictor = variable,
> >     f_value = f_table[["F"]][2],
> >     p_value = f_table[["Pr(>F)"]][2],
> >     before = small_summary$adj.r.squared,
> >     after = large_summary$adj.r.squared
> >   )
> > }
> > ldl_gains <- purrr::map(added, compare_added) |>
> >   purrr::list_rbind()
> > ldl_f_cutoff <- qf(0.95, df1 = 1, df2 = nrow(hers_complete) - 3)
> > larger_r2 <- ldl_gains$after > ldl_gains$before
> > larger_f <- ldl_gains$f_value > 1
> > stopifnot(larger_r2 == larger_f)
> > gain_columns <- c(
> >   "Added predictor", "$F$", "p-value",
> >   "Adjusted $R^2$ before", "Adjusted $R^2$ after"
> > )
> > predictor_labels <- c(
> >   "Glucose", "Waist circumference", "Systolic blood pressure"
> > )
> > gain_digits <- c(0, 2, 3, 5, 5)
> > ldl_gains |>
> >   dplyr::mutate(predictor = predictor_labels) |>
> >   knitr::kable(digits = gain_digits, col.names = gain_columns)
> > ```
> >
> > | Added predictor | $F$ | p-value | Adjusted $R^2$ before | Adjusted $R^2$ after |
> > |:---|---:|---:|---:|---:|
> > | Glucose | 0.33 | 0.564 | 0.00306 | 0.00282 |
> > | Waist circumference | 1.26 | 0.261 | 0.00306 | 0.00316 |
> > | Systolic blood pressure | 6.61 | 0.010 | 0.00306 | 0.00510 |
> >
> > Table 3.2: [Partial F-statistic](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) and [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ when one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is added to a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) for LDL cholesterol
>
> According to [Theorem 3.1](#thm-adjusted-r2-f), the [adjusted](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) $R^2$ increases exactly when the [F-statistic](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) is larger than 1:
>
> - Adding glucose makes it smaller, because $F$ is 0.33.
> - Adding waist circumference makes it larger, because $F$ is 1.26.
> - Adding systolic blood pressure makes it larger too, because $F$ is 6.61.
>
> The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for waist circumference is 0.26. So the adjusted $R^2$ can increase even when the [F-test](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) is far from rejecting the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis). An F-test at the 5% [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) needs $F$ to be larger than 3.84 here.

For **[binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary)**, common measures include **[balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy)** and the **[C-statistic](#def-c-statistic)**.

[Balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) is the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of [sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity) and [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity):

$$\text{BA} = \frac{\mathrm{sens}+ \mathrm{spec}}{2}
\tag{3.5}$$

For a model that [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) a binary outcome $Y$ by $\hat{Y}$, the sensitivity and specificity are:

$$\begin{aligned}
\mathrm{sens}&= {\Pr\mathopen{}\left(\hat{Y} = 1 \mid Y= 1\right)\mathclose{}}
\\
\mathrm{spec}&= {\Pr\mathopen{}\left(\hat{Y} = 0 \mid Y= 0\right)\mathclose{}}
\end{aligned}
\tag{3.6}$$

> **NOTE:**
>
> **Definition 3.1 (Youden’s J statistic)**
>
> **Youden’s** $J$ statistic, also called **Youden’s index**, is the [sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity) plus the [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity), minus 1 [\[12\]](#ref-wikipedia_youden_j):
>
> $$J \stackrel{\text{def}}{=}\mathrm{sens}+ \mathrm{spec}- 1
> \tag{3.7}$$

> **NOTE:**
>
> **Example 3.2 (Predicting coronary heart disease from age alone)**
>
> Show R code
>
> ``` downlit
> chd_age <- rmb::wcgs |>
>   dplyr::transmute(
>     chd = chd69 == 1,
>     predicted_chd = age >= 50
>   )
> sens_age <- mean(chd_age$predicted_chd[chd_age$chd])
> spec_age <- mean(!chd_age$predicted_chd[!chd_age$chd])
> youden_age <- sens_age + spec_age - 1
> rule_age <- c(sensitivity = sens_age, specificity = spec_age)
> round(rule_age, 3)
> #> sensitivity specificity 
> #>       0.436       0.726
> ```
>
> In the Western Collaborative Group Study (WCGS), [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) that a man will have a coronary heart disease (CHD) [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) if he is at least 50 years old at the start. This rule:
>
> - predicts CHD for 43.6% of the men who had an event, which [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) its [sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity);
> - predicts no CHD for 72.6% of the men who did not, which estimates its [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity).
>
> So the estimate of [Youden’s](#def-youden-j) $J$ is:
>
> $$0.436 + 0.726 - 1 = 0.162
> \tag{3.8}$$

> **NOTE:**
>
> **Theorem 3.2 (Balanced accuracy is a rescaled Youden’s J)** The [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) $\text{BA}$ is an [affine function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-affine-function) of [Youden’s](#def-youden-j) $J$:
>
> $$\text{BA} = \frac{J + 1}{2}
> \tag{3.9}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{BA}
> &= \frac{\mathrm{sens}+ \mathrm{spec}}{2}
> && \text{(definition of balanced accuracy)}
> \\
> &= \frac{\mathopen{}\left(\mathrm{sens}+ \mathrm{spec}- 1\right)\mathclose{} + 1}{2}
> && \text{(subtract 1 and add 1)}
> \\
> &= \frac{J + 1}{2}
> && \text{(definition of $J$)}
> \end{aligned}
> \tag{3.10}$$

> **NOTE:**
>
> **Example 3.3 (Two age cutoffs for predicting coronary heart disease)**
>
> [Table 3.3](#tbl-balanced-accuracy-youden) compares two versions of the rule in [Example 3.2](#exm-youden-j). They [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) coronary heart disease (CHD) for men who are at least 45, or at least 50, years old.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cutoffs <- c(45, 50)
> > chd_rules <- tibble::tibble(cutoff = cutoffs) |>
> >   tidyr::crossing(rmb::wcgs) |>
> >   dplyr::summarize(
> >     .by = cutoff,
> >     sens = mean(age[chd69 == 1] >= cutoff[chd69 == 1]),
> >     spec = mean(age[chd69 == 0] < cutoff[chd69 == 0])
> >   ) |>
> >   dplyr::mutate(
> >     youden = sens + spec - 1,
> >     balanced_accuracy = (sens + spec) / 2,
> >     rescaled = (youden + 1) / 2
> >   )
> > rule_columns <- c(
> >   "Age cutoff", "Sensitivity", "Specificity",
> >   "$J$", "Balanced accuracy", "$(J + 1)/2$"
> > )
> > knitr::kable(chd_rules, digits = 3, col.names = rule_columns)
> > ```
> >
> > | Age cutoff | Sensitivity | Specificity |   $J$ | Balanced accuracy | $(J + 1)/2$ |
> > |-----------:|------------:|------------:|------:|------------------:|------------:|
> > |         45 |       0.712 |       0.474 | 0.186 |             0.593 |       0.593 |
> > |         50 |       0.436 |       0.726 | 0.162 |             0.581 |       0.581 |
> >
> > Table 3.3: [Youden’s](#def-youden-j) $J$ and [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) of two rules that [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) coronary heart disease from age, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)
>
> The last two columns agree, as [Theorem 3.2](#thm-balanced-accuracy-youden) says.

> **NOTE:**
>
> **Corollary 3.1 (The model with the larger Youden’s J has the larger balanced accuracy)** One model has a larger [Youden’s](#def-youden-j) $J$ than another exactly when it has a larger [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy):
>
> $$\mathopen{}\left(J_1 > J_2\right)\mathclose{} \iff \mathopen{}\left(\text{BA}_1 > \text{BA}_2\right)\mathclose{}
> \tag{3.11}$$

> **NOTE:**
>
> *Proof*. [Theorem 3.2](#thm-balanced-accuracy-youden) gives the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two values of [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy):
>
> $$\begin{aligned}
> \text{BA}_1 - \text{BA}_2
> &= \frac{J_1 + 1}{2} - \frac{J_2 + 1}{2}
> && \text{(BA is a rescaled $J$)}
> \\
> &= \frac{\mathopen{}\left(J_1 + 1\right)\mathclose{} - \mathopen{}\left(J_2 + 1\right)\mathclose{}}{2}
> && \text{(combine the fractions)}
> \\
> &= \frac{J_1 - J_2}{2}
> && \text{(the 1s cancel)}
> \end{aligned}
> \tag{3.12}$$
>
> So $\text{BA}_1 - \text{BA}_2$ is positive exactly when $J_1 - J_2$ is positive.

> **NOTE:**
>
> **Example 3.4 (The better of two age rules)**
>
> In [Table 3.3](#tbl-balanced-accuracy-youden), [Youden’s](#def-youden-j) $J$ is larger for the rule “at least 45 years old”. The [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) is larger for the rule “at least 45 years old”. So both choose the same rule.

Another measure compares [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of people.

> **NOTE:**
>
> **Definition 3.2 (C-statistic)**
>
> Let two people $i$ and $j$ be [sampled](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) [independently](https://morrison-lab.github.io/pds/independence.html#def-indpt), with [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary) $Y_i$ and $Y_j$. Let $\hat{\pi}_i$ and $\hat{\pi}_j$ be their [predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) from a model. The **C-statistic** of the model is a [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob), given that person $i$ has the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and person $j$ does not. It is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that person $i$ has the larger predicted probability, plus half of the probability that the two predicted probabilities are equal:
>
> $$\begin{aligned}
> C \stackrel{\text{def}}{=}{} & {{\Pr\mathopen{}\left(\hat{\pi}_i > \hat{\pi}_j \mid Y_i = 1, Y_j = 0\right)\mathclose{}}}
> \\
> & + \frac{1}{2} {{\Pr\mathopen{}\left(\hat{\pi}_i = \hat{\pi}_j \mid Y_i = 1, Y_j = 0\right)\mathclose{}}}
> \end{aligned}
> \tag{3.13}$$
>
> [\[1, p. 397\]](#ref-vittinghoff2e), [\[13\]](#ref-wikipedia_receiver_operating_characteristic).

> **NOTE:**
>
> **Example 3.5 (The C-statistic of a model with age alone)**
>
> Show R code
>
> ``` downlit
> wcgs_age_fit <- glm(
>   chd69 == 1 ~ age,
>   family = "binomial",
>   data = rmb::wcgs
> )
> stopifnot(wcgs_age_fit$converged)
> # Rounding keeps men of the same age tied on every computer.
> age_probs <- fitted(wcgs_age_fit) |> round(digits = 10)
> had_chd <- rmb::wcgs$chd69 == 1
> pair_gaps <- outer(age_probs[had_chd], age_probs[!had_chd], "-")
> n_pairs <- length(pair_gaps)
> n_larger <- sum(pair_gaps > 0)
> n_equal <- sum(pair_gaps == 0)
> age_gaps <- outer(
>   rmb::wcgs$age[had_chd],
>   rmb::wcgs$age[!had_chd],
>   "-"
> )
> stopifnot(n_equal == sum(age_gaps == 0))
> c_age <- (n_larger + n_equal / 2) / n_pairs
> pair_counts <- c(pairs = n_pairs, larger = n_larger, equal = n_equal)
> pair_counts
> #>  pairs larger  equal 
> #> 744529 443269  36563
> ```
>
> [Fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with age as its only [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Of the men in the study, $n_1 = 257$ had a CHD [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and $n_0 = 2{,}897$ did not.
>
> To [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [C-statistic](#def-c-statistic), compare each man $i$ who had an event with each man $j$ who did not, and [average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) over all $n_1 n_0$ [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair):
>
> $$\hat{C}
> = \frac{1}{n_1 n_0}
> \sum_{i:\, y_i = 1} \sum_{j:\, y_j = 0}
> \mathopen{}\left({\mathbb{1}\mathopen{}\left(\hat{\pi}_i > \hat{\pi}_j\right)\mathclose{}} + \frac{1}{2} {\mathbb{1}\mathopen{}\left(\hat{\pi}_i = \hat{\pi}_j\right)\mathclose{}}\right)\mathclose{}
> \tag{3.14}$$
>
> - There are 744,529 pairs.
> - The man with the event has the larger [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) in 443,269 pairs.
> - The two men have the same age in 36,563 pairs, and so the same predicted probability.
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) C-statistic is 0.620.

The [C-statistic](#def-c-statistic) is equal to the [area under the ROC curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-auc) (AUC) [\[1, p. 397\]](#ref-vittinghoff2e). The C-statistic measures discrimination: the model’s ability to rank [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) above non-events.

> **NOTE:**
>
> **Theorem 3.3 (The estimated C-statistic is the area under the ROC curve)** Suppose that $n_1$ people in a [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) had the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and $n_0$ people did not. Let $t_1$ to $t_K$ be the different values of their [predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability), from the largest to the smallest. For each value $t_k$, consider the rule that [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) an event for everyone whose predicted probability is at least $t_k$. Plot the [sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity) of the rule against one minus its [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity). Start at the [point](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) $(0, 0)$, and join the points in order with straight lines to draw the [ROC curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-curve). Then the [area under the ROC curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-auc), $\mathrm{AUC}$, is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [C-statistic](#def-c-statistic) $\hat{C}$ from [Equation 3.14](#eq-c-statistic-estimate):
>
> $$\mathrm{AUC}= \hat{C}
> \tag{3.15}$$
>
> Kleinbaum and Klein [\[14, p. 358\]](#ref-kleinbaum2010logistic) state this [result](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) without a proof.

> **NOTE:**
>
> *Proof*. Among the people with the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) $t_k$, let $a_k$ be the number who had the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and let $b_k$ be the number who did not. Let $A_k$ be the number of people who had the event and have a predicted probability of at least $t_k$, and let $A_0 = 0$. Then $A_k = A_{k-1} + a_k$.
>
> From [point](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) $k - 1$ to point $k$ of the curve, the horizontal coordinate rises by $b_k / n_0$, and the height rises from $A_{k-1} / n_1$ to $A_k / n_1$. The region under this piece of the curve is a trapezoid. Its area $r_k$ is its width times its average height:
>
> $$\begin{aligned}
> r_k
> &= \frac{b_k}{n_0} \cdot\frac{1}{2} \mathopen{}\left(\frac{A_{k-1}}{n_1} + \frac{A_k}{n_1}\right)\mathclose{}
> \\ &\quad \text{(area of a trapezoid)}
> \\ &= \frac{b_k}{n_0} \cdot\frac{1}{2} \mathopen{}\left(\frac{A_{k-1}}{n_1} + \frac{A_{k-1} + a_k}{n_1}\right)\mathclose{}
> \\ &\quad \text{(substitute } A_k = A_{k-1} + a_k \text{)}
> \\ &= \frac{b_k}{n_0} \cdot\frac{1}{2} \cdot\frac{2 A_{k-1} + a_k}{n_1}
> \\ &\quad \text{(add the two fractions)}
> \\ &= \frac{b_k}{n_0} \cdot\frac{A_{k-1} + \frac{1}{2} a_k}{n_1}
> \\ &\quad \text{(multiply by one half)}
> \\ &= \frac{1}{n_1 n_0} \mathopen{}\left(A_{k-1} b_k + \frac{1}{2} a_k b_k\right)\mathclose{}
> \\ &\quad \text{(multiply by } b_k \text{)}
> \end{aligned}
> \tag{3.16}$$
>
> Both products in the last line [count](https://morrison-lab.github.io/sds/data.html#def-count) [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of a person who had the event and a person who did not, where the second person has the predicted probability $t_k$:
>
> - **Product** $A_{k-1} b_k$: the person with the event has a larger predicted probability.
> - **Product** $a_k b_k$: the two people have the same predicted probability.
>
> The whole area is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $K$ pieces. So it is the number of pairs in which the person with the event has the larger predicted probability, plus half of the number of pairs with equal predicted probabilities, divided by $n_1 n_0$. This number is $\hat{C}$ in [Equation 3.14](#eq-c-statistic-estimate).

> **NOTE:**
>
> **Example 3.6 (The area under the ROC curve of the model with age alone)** The model in [Example 3.5](#exm-c-statistic) gives men of the same age the same [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability). [Figure 3.1](#fig-c-statistic-auc) shows its [ROC curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-curve), with one [point](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) for each age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > roc_points <- rmb::wcgs |>
> >   dplyr::summarize(
> >     events = sum(chd69 == 1),
> >     others = sum(chd69 == 0),
> >     .by = age
> >   ) |>
> >   dplyr::arrange(-age) |>
> >   dplyr::mutate(
> >     width = others / sum(others),
> >     rise = events / sum(events),
> >     one_minus_specificity = cumsum(width),
> >     sensitivity = cumsum(rise),
> >     area = width * (sensitivity - rise / 2)
> >   )
> > auc_age <- sum(roc_points$area)
> > stopifnot(abs(auc_age - c_age) < 1e-8)
> > roc_points |>
> >   tibble::add_row(one_minus_specificity = 0, sensitivity = 0, .before = 1) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = one_minus_specificity, y = sensitivity) +
> >   ggplot2::geom_area(fill = "#1F82C0", alpha = 0.2) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point() +
> >   ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
> >   ggplot2::coord_equal() +
> >   ggplot2::labs(x = "One minus specificity", y = "Sensitivity")
> > ```
> >
> > [![Sensitivity against one minus specificity for the model with age alone. The curve rises from the bottom left corner to the top right corner in about twenty straight pieces and lies above a dashed diagonal line. The region under the curve is shaded.](predictor-selection_files/figure-revealjs/c-statistic-auc-1.png)](predictor-selection_files/figure-revealjs/c-statistic-auc-1.png "Figure 3.1: ROC curve of a logistic regression model for coronary heart disease with age as its only predictor. The dashed line is the curve of a model that cannot tell the two groups apart.")
> >
> > Figure 3.1: [ROC curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-curve) of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease with age as its only [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). The dashed line is the curve of a model that cannot tell the two groups apart.
>
> The shaded area is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the areas of the trapezoids under the pieces of the curve, 0.620. It is the same number as the [C-statistic](#def-c-statistic) in [Example 3.5](#exm-c-statistic), as [Theorem 3.3](#thm-c-statistic-auc) says.

> **NOTE:**
>
> **Theorem 3.4 (The C-statistic of a yes-or-no rule is its balanced accuracy)** Suppose that a rule [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary) by $\hat{Y}$, which is 1 or 0, and let its [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) $\hat{\pi}$ be $\hat{Y}$. Then the [C-statistic](#def-c-statistic) $C$ of the rule is the average of its [sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity) and its [specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity), which is its [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) $\mathrm{BA}$:
>
> $$C = \mathrm{BA}
> \tag{3.17}$$

> **NOTE:**
>
> *Proof*. Take person $i$ with the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and person $j$ without it. The rule [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) 1 for person $i$ with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\mathrm{sens}$, and it predicts 0 for person $j$ with probability $\mathrm{spec}$. The two people are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the probabilities multiply.
>
> The [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) for person $i$ is larger only if it is 1 and the prediction for person $j$ is 0:
>
> $${{\Pr\mathopen{}\left(\hat{Y}_i > \hat{Y}_j \mid Y_i = 1, Y_j = 0\right)\mathclose{}}}
> = \mathrm{sens}\cdot \mathrm{spec}
> \tag{3.18}$$
>
> The two predictions are equal if both are 1 or both are 0:
>
> $${{\Pr\mathopen{}\left(\hat{Y}_i = \hat{Y}_j \mid Y_i = 1, Y_j = 0\right)\mathclose{}}}
> = \mathrm{sens}\cdot (1 - \mathrm{spec}) + (1 - \mathrm{sens}) \cdot \mathrm{spec}
> \tag{3.19}$$
>
> Substitute [Equation 3.18](#eq-c-statistic-binary-larger) and [Equation 3.19](#eq-c-statistic-binary-equal) into [Equation 3.13](#eq-c-statistic), which defines the [C-statistic](#def-c-statistic):
>
> $$\begin{aligned}
> C
> &= \mathrm{sens}\cdot \mathrm{spec}+ \frac{\mathrm{sens}\cdot (1 - \mathrm{spec}) + (1 - \mathrm{sens}) \cdot \mathrm{spec}}{2}
> \\ &\quad \text{(substitute)}
> \\ &= \mathrm{sens}\cdot \mathrm{spec}+ \frac{\mathrm{sens}- \mathrm{sens}\cdot \mathrm{spec}+ \mathrm{spec}- \mathrm{sens}\cdot \mathrm{spec}}{2}
> \\ &\quad \text{(distribute)}
> \\ &= \mathrm{sens}\cdot \mathrm{spec}+ \frac{\mathrm{sens}+ \mathrm{spec}- 2 \cdot \mathrm{sens}\cdot \mathrm{spec}}{2}
> \\ &\quad \text{(collect terms)}
> \\ &= \mathrm{sens}\cdot \mathrm{spec}+ \frac{\mathrm{sens}+ \mathrm{spec}}{2} - \mathrm{sens}\cdot \mathrm{spec}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{\mathrm{sens}+ \mathrm{spec}}{2}
> \\ &\quad \text{(subtract the equal products)}
> \\ &= \mathrm{BA}
> \\ &\quad \text{(definition of balanced accuracy)}
> \end{aligned}
> \tag{3.20}$$

> **NOTE:**
>
> **Example 3.7 (Replacing age by a yes-or-no rule)**
>
> Show R code
>
> ``` downlit
> older <- as.numeric(rmb::wcgs$age >= 50)
> rule_gaps <- outer(older[had_chd], older[!had_chd], "-")
> c_rule <- mean(rule_gaps > 0) + mean(rule_gaps == 0) / 2
> ba_rule <- (sens_age + spec_age) / 2
> rule_gap <- abs(c_rule - ba_rule)
> stopifnot(rule_gap < 1e-8)
> rule_measures <- c(c_statistic = c_rule, balanced_accuracy = ba_rule)
> round(rule_measures, 3)
> #>       c_statistic balanced_accuracy 
> #>             0.581             0.581
> ```
>
> The rule in [Example 3.2](#exm-youden-j) [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) coronary heart disease for men who are at least 50 years old. Counting [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of men gives the [C-statistic](#def-c-statistic) 0.581, which is also the [balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) of the rule, as [Theorem 3.4](#thm-c-statistic-binary) says.
>
> The model with age itself has the C-statistic 0.620 in [Example 3.5](#exm-c-statistic). The rule has the smaller C-statistic, because it treats all men on the same side of 50 as equal.

For [time-to-event](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), the analogous measure compares two people at a time [\[1, p. 397\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Definition 3.3 (Comparable pair)**
>
> A **comparable pair** is two people with different times, the earlier of which is the time of an [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event), not of [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) [\[15, vignette “Concordance”\]](#ref-therneau2026survival).

> **NOTE:**
>
> **Example 3.8 (Six patients with lung cancer)**
>
> [Table 3.4](#tbl-comparable-pair) shows the first six patients in the `lung` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from the `survival` package [\[15\]](#ref-therneau2026survival).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > six_patients <- survival::lung[1:6, c("time", "status", "age")] |>
> >   tibble::as_tibble() |>
> >   dplyr::arrange(time) |>
> >   dplyr::mutate(
> >     patient = dplyr::row_number(),
> >     died = status == 2,
> >     ending = ifelse(died, "died", "censored")
> >   )
> > patient_columns <- c("Patient", "Days", "What happened", "Age")
> > six_patients |>
> >   dplyr::select(patient, time, ending, age) |>
> >   knitr::kable(col.names = patient_columns)
> > ```
> >
> > | Patient | Days | What happened | Age |
> > |--------:|-----:|:--------------|----:|
> > |       1 |  210 | died          |  57 |
> > |       2 |  306 | died          |  74 |
> > |       3 |  455 | died          |  68 |
> > |       4 |  883 | died          |  60 |
> > |       5 | 1010 | censored      |  56 |
> > |       6 | 1022 | censored      |  74 |
> >
> > Table 3.4: [Follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) of six patients with lung cancer, in order of time
>
> There are 15 ways to choose two of the patients. Patients 5 and 6 are both [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), so we don’t know who lived longer. The other 14 choices are [comparable pairs](#def-comparable-pair).

> **NOTE:**
>
> **Definition 3.4 (Concordant pair)**
>
> A **concordant pair** is a [comparable pair](#def-comparable-pair) in which the person with the earlier [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has the higher [predicted](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) [\[15, vignette “Concordance”\]](#ref-therneau2026survival), [\[16\]](#ref-wikipedia_concordant_pair).

> **NOTE:**
>
> **Example 3.9 (Age as the risk score)**
>
> Suppose that a model gives older patients a higher [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score). In [Table 3.4](#tbl-comparable-pair):
>
> - Patients 2 and 3 are a [concordant pair](#def-concordant-pair): patient 2 was older (74 and 68 years) and died first.
> - Patients 1 and 2 are not: patient 1 was younger (57 and 74 years) and died first.

> **NOTE:**
>
> **Definition 3.5 (C-index)**
>
> The **C-index**, also called the **concordance index**, of a model for a [time-to-event](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of [comparable pairs](#def-comparable-pair) that are [concordant](#def-concordant-pair), where a pair with equal [predicted](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) adds one half [\[15, vignette “Concordance”\]](#ref-therneau2026survival):
>
> $$\hat{C}_{\text{index}}
> \stackrel{\text{def}}{=}\frac{N_{\text{concordant}} + 0.5\,N_{\text{tied}}}
> {N_{\text{comparable}}}
> \tag{3.21}$$

> **NOTE:**
>
> **Example 3.10 (The C-index of age for six patients)**
>
> Show R code
>
> ``` downlit
> comparable_pairs <- dplyr::filter(patient_pairs, comparable)
> n_concordant <- sum(comparable_pairs$age_gap > 0)
> n_tied <- sum(comparable_pairs$age_gap == 0)
> c_index <- (n_concordant + 0.5 * n_tied) / n_comparable
>
> # the survival package gives the same value
> check_c_index <- survival::concordance(
>   survival::Surv(time, died) ~ age,
>   data = six_patients,
>   reverse = TRUE
> )
> package_gap <- abs(check_c_index$concordance - c_index)
> stopifnot(package_gap < 1e-8)
> check_c_index$count
> #> concordant discordant     tied.x     tied.y    tied.xy 
> #>          7          6          1          0          0
> ```
>
> Among the 14 [comparable pairs](#def-comparable-pair) in [Example 3.8](#exm-comparable-pair), 7 are [concordant](#def-concordant-pair) when age is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score), and 1 has two patients of the same age. So the [C-index](#def-c-index) is:
>
> $$\frac{7 + 0.5 \cdot 1}{14} \approx 0.536
> \tag{3.22}$$
>
> Guessing by coin flips gives a C-index of about 0.5 [\[15, vignette “Concordance”\]](#ref-therneau2026survival). So among these six patients, age puts the deaths in order little better than guessing does. Six patients are too few to say how age does in other patients.

## 3.4 Optimism and cross-validation

Naive estimates of PE evaluated on the same data used to fit the model are **optimistic**: they overstate the model’s ability to predict new data. For example, $R^2$ [never decreases](../chapters/linear-models-fit-and-selection.llms.md#cor-r2-added-predictors) when a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) is added, even if the predictor is pure noise.

**Cross-validation** provides a less optimistic estimate of PE by evaluating predictions on observations not used to estimate the model.

Here, cross-validation means $k$-fold cross-validation, with the summary PE measure computed across all [folds](https://morrison-lab.github.io/sds/model-validation.html#def-folds).

> **NOTE:**
>
> *Remark 3.1* (Typical values of $k$). Values of $k = 5$ or $k = 10$ are typical.

Using cross-validation to select predictors avoids overfitting because the predictive performance is evaluated on [held-out data](https://morrison-lab.github.io/sds/model-validation.html#def-held-out-set) that did not influence the model fit.

## 3.5 Cross-validation for LASSO in the HERS data

[The LASSO](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso) uses [cross-validation](#def-kfold) to select the [penalty parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) $\lambda$ that minimizes prediction error. The `cv.glmnet` function implements 10-fold cross-validation, fitting the LASSO for a grid of $\lambda$ values and evaluating [mean squared error](https://morrison-lab.github.io/lds/chapters/first-regression-model.html#def-prediction-mse) on held-out folds. The fitted object provides two key $\lambda$ values: `lambda.min` (minimizes CV mean squared error) and `lambda.1se` (largest $\lambda$ within [one standard error](https://morrison-lab.github.io/sds/model-validation.html#def-one-se-rule) of the minimum). See [the LASSO section](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso) for the HERS example with coefficient paths and CV results.

The two recommended values of $\lambda$ represent different points on the [bias–variance trade-off](https://morrison-lab.github.io/sds/model-validation.html#def-bias-variance-tradeoff):

- `lambda.min` minimizes cross-validated sample mean squared error (sMSE), yielding a model with good predictive accuracy.
- `lambda.1se` uses a larger penalty (farther from zero, more shrinkage), resulting in a sparser, more conservative model that is often preferred for interpretability.

## 3.6 Development and validation sets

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

# 4 Evaluating a Predictor of Primary Interest

## 4.1 Evaluating a predictor of primary interest

When the goal is to estimate the causal effect of a specific exposure on an outcome, the central challenge in observational data is **[confounding](../chapters/causal-inference.llms.md#def-confounding-obs)**. Relatively inclusive models — those including more potential confounders — are better at minimizing confounding bias.

The following principles guide predictor selection for this goal.

## 4.2 Including predictors for face validity

Some predictors are such well-established causal antecedents of the outcome that they should be included regardless of their [statistical significance](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in the current data. Including these variables ensures the **face validity** of the model: readers and reviewers can be confident that obvious [confounders](../chapters/causal-inference.llms.md#def-confounder) have been accounted for.

For example, age and smoking are established CHD risk factors and would be included in any model for CHD outcomes, even if they are not statistically significant in a small sample.

## 4.3 Selecting confounders on statistical grounds

In addition to variables included for face validity, we may consider other potential [confounders](../chapters/causal-inference.llms.md#def-confounder) identified in previous studies or on substantive grounds.

A practical approach is **backward selection with a liberal criterion**:

1.  Start with a full model including all pre-specified candidates.
2.  At each step, remove the predictor with the largest [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value), provided it exceeds a liberal threshold (e.g., $p > 0.2$).
3.  Stop when all remaining predictors meet the retention criterion.

The liberal threshold ($p > 0.2$ rather than $p > 0.05$) is important for confounding control: in small samples, even important confounders may have large p-values, and removing them could introduce [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias).

Another criterion looks at how much the [estimated coefficient](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the primary predictor changes [\[1, p. 409\]](#ref-vittinghoff2e), [\[14, pp. 250–251\]](#ref-kleinbaum2010logistic), [\[17, p. 125\]](#ref-MickeyGreenland1989), [\[18, p. 340\]](#ref-Greenland1989Modeling).

> **NOTE:**
>
> **Definition 4.1 (Change in estimate)**
>
> The **change in estimate** from dropping one or more [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) is the size of the change in the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure)’s [estimated coefficient](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}$, relative to its value in the [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) [\[1, p. 409\]](#ref-vittinghoff2e):
>
> $$\text{change in estimate}
> \stackrel{\text{def}}{=}\mathopen{}\left|\frac{\hat{\beta}_{\text{full}} - \hat{\beta}_{\text{reduced}}}{\hat{\beta}_{\text{full}}}\right|\mathclose{}
> \tag{4.1}$$
>
> - $\hat{\beta}_{\text{full}}$ is the exposure’s estimated coefficient in the full model, with every candidate [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors).
> - $\hat{\beta}_{\text{reduced}}$ is the exposure’s estimated coefficient in the [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model), without the dropped covariates.

> **NOTE:**
>
> **Example 4.1 (Dropping age from a model for CHD)**
>
> In the Western Collaborative Group Study (WCGS), the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is coronary heart disease (CHD), and the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is Type A behavior. We fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with five candidate [confounders](../chapters/causal-inference.llms.md#def-confounder), and refit it without age. Both fits use the men with a cholesterol measurement.
>
> Show R code
>
> ``` downlit
> wcgs <- rmb::wcgs |>
>   haven::as_factor() |>
>   dplyr::filter(!is.na(chol)) |>
>   dplyr::mutate(dibpat = stats::relevel(dibpat, ref = "Type B"))
>
> confounders <- c("age", "chol", "sbp", "smoke", "bmi")
> m_full <- glm(
>   I(chd69 == "Yes") ~ dibpat + age + chol + sbp + smoke + bmi,
>   data = wcgs,
>   family = binomial
> )
> m_no_age <- update(m_full, . ~ . - age)
> stopifnot(m_full$converged, m_no_age$converged)
>
> type_a_full <- coef(m_full)[["dibpatType A"]]
> type_a_no_age <- coef(m_no_age)[["dibpatType A"]]
> change_age <- abs((type_a_full - type_a_no_age) / type_a_full)
> c(full = type_a_full, no_age = type_a_no_age, change = change_age)
> #>      full    no_age    change 
> #> 0.6971797 0.7420249 0.0643236
> ```
>
> The [change in estimate](#def-change-in-estimate) from dropping age is:
>
> $$\mathopen{}\left|\frac{0.697 - 0.742}{0.697}\right|\mathclose{}
> \approx 0.064
> \tag{4.2}$$
>
> So dropping age changes the Type A [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) by about 6.4%.

> **NOTE:**
>
> **Definition 4.2 (Change-in-estimate rule)**
>
> The **change-in-estimate rule** keeps a candidate [confounder](../chapters/causal-inference.llms.md#def-confounder) in the model when the [change in estimate](#def-change-in-estimate) $\mathopen{}\left|\mathopen{}\left(\hat{\beta}_{\text{full}} - \hat{\beta}_{\text{reduced}}\right)\mathclose{} / \hat{\beta}_{\text{full}}\right|\mathclose{}$ from dropping it is larger than a chosen threshold, usually 10% or 15% [\[1, p. 409\]](#ref-vittinghoff2e). With a threshold of 10%, it is called the **10% rule**.

> **NOTE:**
>
> **Example 4.2 (The 10% rule for five candidate confounders of Type A behavior)** [Figure 4.1](#fig-change-in-estimate-rule) applies the [10% rule](#def-change-in-estimate-rule) to the [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) of [Example 4.1](#exm-change-in-estimate).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > drop_formulas <- list(
> >   age = . ~ . - age,
> >   chol = . ~ . - chol,
> >   sbp = . ~ . - sbp,
> >   smoke = . ~ . - smoke,
> >   bmi = . ~ . - bmi,
> >   all = . ~ dibpat
> > )
> > type_a_reduced <- purrr::map_dbl(drop_formulas, function(new_formula) {
> >   m_reduced <- update(m_full, new_formula)
> >   stopifnot(m_reduced$converged)
> >   coef(m_reduced)[["dibpatType A"]]
> > })
> > percent_change <- 100 * abs((type_a_full - type_a_reduced) / type_a_full)
> > largest_single <- max(percent_change[confounders])
> > change_all <- percent_change[["all"]]
> > stopifnot(largest_single < 10, change_all > 10)
> >
> > drop_names <- c(
> >   "Age", "Cholesterol", "Systolic blood pressure", "Smoking", "BMI", "All five"
> > )
> > changes <- tibble::tibble(dropped = drop_names, percent = percent_change) |>
> >   dplyr::mutate(dropped = factor(dropped, levels = rev(drop_names)))
> >
> > changes |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = percent, y = dropped) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::geom_vline(xintercept = 10, linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Change in the Type A coefficient (%)",
> >     y = "Dropped from the full model"
> >   )
> > ```
> >
> > [![Six horizontal bars showing the percent change in the Type A coefficient. Dropping age, cholesterol, systolic blood pressure, smoking or BMI alone gives a bar that stays left of a dashed line at 10%. Dropping all five gives a bar that ends far to the right of the line.](predictor-selection_files/figure-revealjs/change-in-estimate-rule-1.png)](predictor-selection_files/figure-revealjs/change-in-estimate-rule-1.png "Figure 4.1: Change in estimate from dropping each candidate confounder, or all five, from the WCGS model for CHD. The dashed line is the 10% threshold.")
> >
> > Figure 4.1: [Change in estimate](#def-change-in-estimate) from dropping each candidate [confounder](../chapters/causal-inference.llms.md#def-confounder), or all five, from the WCGS model for CHD. The dashed line is the 10% threshold.
>
> No single [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) reaches the threshold: the largest single change is 6.4%. So the rule would let us drop any one of them. But dropping all five changes the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by 24%. Small changes can add up, so compare each [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) with the full model, not with the model from the step before.

A smaller threshold (such as 10%) keeps more variables. A larger threshold (such as 15%) drops more of them.

> **NOTE:**
>
> The 10% change-in-estimate rule focuses on **bias** rather than **statistical significance**. A variable can be a meaningful confounder even if it is not statistically significant (because of small sample size or measurement error), and conversely, a statistically significant variable may cause negligible confounding. The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) criterion and the change-in-estimate rule can disagree. Vittinghoff et al. [\[1, p. 409\]](#ref-vittinghoff2e) calls the rule “a comparably effective alternative” to removing only variables with p-values above 0.2.

### 4.3.1 Numerical example: 10% rule in WCGS

The WCGS (Western Collaborative Group Study) is an observational prospective cohort of 3,154 men followed for CHD events. Unlike HERS (a randomized trial), the WCGS exposure — Type A behavior pattern — was not randomly assigned, so [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) is a genuine concern.

Adapted from Kleinbaum and Klein [\[14, Ch. 8\]](#ref-kleinbaum2010logistic), which describes the change-in-estimate procedure for logistic regression models.

In the WCGS study, the exposure of interest is Type A behavior pattern (`dibpat`), and the outcome is CHD incidence (`chd69`). We fit [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) models and apply the 10% change-in-estimate rule to assess whether age, cholesterol, SBP, and BMI are meaningful confounders of the Type A → CHD relationship, while also examining smoking as an additional covariate.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> table_headings <- c(
>   "Dropped variable", "β (full model)", "β (reduced model)",
>   "% change", "Meaningful confounder?"
> )
> column_digits <- c(0, 4, 4, 1, 0)
> reduced_single <- type_a_reduced[confounders]
> percent_single <- percent_change[confounders]
> tibble::tibble(
>   dropped = confounders,
>   full = type_a_full,
>   reduced = reduced_single,
>   percent = percent_single
> ) |>
>   dplyr::mutate(
>     keep = dplyr::if_else(percent > 10, "Yes (>10%)", "No (<=10%)")
>   ) |>
>   knitr::kable(
>     digits = column_digits,
>     col.names = table_headings
>   )
> ```
>
> | Dropped variable | β (full model) | β (reduced model) | % change | Meaningful confounder? |
> |:---|---:|---:|---:|:---|
> | age | 0.6972 | 0.7420 | 6.4 | No (\<=10%) |
> | chol | 0.6972 | 0.7160 | 2.7 | No (\<=10%) |
> | sbp | 0.6972 | 0.7303 | 4.8 | No (\<=10%) |
> | smoke | 0.6972 | 0.7242 | 3.9 | No (\<=10%) |
> | bmi | 0.6972 | 0.7031 | 0.8 | No (\<=10%) |
>
> Table 4.1: 10% change-in-estimate rule applied to the WCGS data. The Type A coefficient from the full model is compared with coefficients from models that drop one confounder at a time. A percentage change exceeding 10% indicates meaningful confounding.

In this example, none of the individual confounders causes a \>10% change when dropped, so the rule calls none of them a meaningful confounder on its own. Comparing the unadjusted log-OR for Type A ($\approx$ 0.86) with the fully adjusted log-OR ($\approx$ 0.7) shows the effect of adjusting for the five [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) together. The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) changes by 24%. In practice, covariates with established biological relationships to the outcome (such as age, smoking, and blood pressure for CHD) are typically retained regardless of the change-in-estimate result, for reasons of face validity [\[1, p. 408\]](#ref-vittinghoff2e).

For further reading on model selection strategies in epidemiologic analyses, see Vittinghoff et al. [\[1, Ch. 10, pp. 395–429\]](#ref-vittinghoff2e), Kleinbaum and Klein [\[14, Ch. 6–8\]](#ref-kleinbaum2010logistic), and Rothman et al. [\[19, Ch. 21, section “Model Selection”\]](#ref-me4).

### 4.3.2 Backward elimination with the 10% rule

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
> | 1 | chol | 2.7 | 0.1444 | 0.1431 | 0.0013 |
> | 2 | sbp | 8.2 | 0.1431 | 0.1422 | 0.0009 |
>
> Table 4.2: Backward elimination under the 10% change-in-estimate rule, with standard-error reduction used to choose among eligible drops. The reference for the percent-change criterion is always the Type A coefficient in the original full model.

> **NOTE:**
>
> Unlike [collinearity](#def-collinearity) between a predictor of primary interest and other covariates (which inflates its standard error), collinearity *among* adjustment variables does not affect the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for the primary predictor or its [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) [\[1, p. 408\]](#ref-vittinghoff2e). Later on this page, [Corollary 6.2](#cor-collinear-adjustment) proves this claim for two adjustment variables. Thus, two collinear confounders can both be retained if both are judged necessary on substantive grounds.

## 4.4 Backward selection in a randomized trial

> **NOTE:**
>
> **Example 4.3 (Backward selection for the effect of hormone therapy on LDL cholesterol)**
>
> The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is LDL cholesterol after one year. All seven [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) were measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) started. HERS assigned women to hormone therapy or placebo [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice), so none of these covariates is a [confounder](../chapters/causal-inference.llms.md#def-confounder). They can still improve the [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect.
>
> Backward selection by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) can drop any variable, treatment included. The `scope` setting makes `stepAIC()` keep treatment in every model:
>
> Show R code
>
> ``` downlit
> hers_followup <- hers_ldl |>
>   tidyr::drop_na(LDL1, LDL, age, BMI, diabetes, smoking, statins, SBP)
> all_covariates_fit <- lm(
>   LDL1 ~ HT + LDL + age + BMI + diabetes + smoking + statins + SBP,
>   data = hers_followup
> )
> keep_treatment <- list(lower = ~HT)
> selected_fit <- MASS::stepAIC(
>   all_covariates_fit,
>   scope = keep_treatment,
>   direction = "backward",
>   trace = FALSE
> )
> formula(selected_fit)
> #> LDL1 ~ HT + LDL + age
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > treatment_fit <- lm(LDL1 ~ HT, data = hers_followup)
> > first_ldl_fit <- lm(LDL1 ~ HT + LDL, data = hers_followup)
> > selection_fits <- list(
> >   "None" = treatment_fit,
> >   "First LDL value" = first_ldl_fit,
> >   "Selected by AIC" = selected_fit,
> >   "All seven covariates" = all_covariates_fit
> > )
> > selection_headings <- c(
> >   "Covariates",
> >   "Difference for hormone therapy (mg/dL)",
> >   "Standard error (mg/dL)",
> >   "AIC"
> > )
> > selection_digits <- c(0, 2, 3, 1)
> > selection_aic <- purrr::map_dbl(selection_fits, AIC)
> > selection_rows <- selection_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "covariates") |>
> >   dplyr::filter(term == "HTHT") |>
> >   dplyr::mutate(aic = selection_aic) |>
> >   dplyr::select(covariates, estimate, std.error, aic)
> > selection_se <- selection_rows$std.error
> > se_after_ldl <- selection_se[-1]
> > se_range <- range(se_after_ldl)
> > stopifnot(diff(se_range) < 0.01)
> >
> > selection_rows |>
> >   knitr::kable(digits = selection_digits, col.names = selection_headings)
> > ```
> >
> > | Covariates | Difference for hormone therapy (mg/dL) | Standard error (mg/dL) | AIC |
> > |:---|---:|---:|---:|
> > | None | -15.36 | 1.504 | 26267.0 |
> > | First LDL value | -15.51 | 1.199 | 25091.5 |
> > | Selected by AIC | -15.57 | 1.199 | 25090.7 |
> > | All seven covariates | -15.55 | 1.200 | 25096.6 |
> >
> > Table 4.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) mean LDL cholesterol after one year between the hormone therapy and placebo groups, in the 2593 HERS participants with complete [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). “First LDL value” is the one measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) started.
>
> The selected model keeps age and the LDL cholesterol measured before treatment started. In [Table 4.3](#tbl-backward-selection-hers), the first adjustment for that LDL value reduces the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) from 1.50 to 1.20 mg/dL. After that, neither selection nor adjustment for all seven covariates changes the standard error by as much as 0.01 mg/dL. A trial protocol could therefore name the LDL value measured before treatment as the only covariate, and selection would add nothing.

## 4.5 Interactions with the primary predictor

A useful check on the selected model is to assess [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) between the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) and important [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), in particular the biologically plausible ones [\[1, p. 409\]](#ref-vittinghoff2e). Particularly for novel or controversial findings, showing that the association is similar across subgroups adds credibility.

Compare the subgroups with a [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of the interaction, not with one test per subgroup [\[1, p. 108\]](#ref-vittinghoff2e):

- **[Significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in one subgroup only:** this pattern is no reason for concern when the subgroup [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are similar.
- **Significant interaction:** this pattern suggests that the subgroup effects themselves differ.

If a substantial and credible [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) is found, the analysis must account for it, particularly when the direction of the association differs across subgroups [\[1, p. 409\]](#ref-vittinghoff2e). However, exploratory interaction tests are susceptible to [false-positive](https://morrison-lab.github.io/sds/classification.html#def-false-positive) findings, and unexpected interactions should be interpreted cautiously.

> **NOTE:**
>
> **Example 4.4 (The effect of hormone therapy on LDL cholesterol in twelve subgroups of HERS)** [Figure 4.2](#fig-subgroup-effects-hers) splits the HERS participants of [Example 4.3](#exm-backward-selection-hers) in two, once for each of six characteristics measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) started. In each subgroup it shows the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect of hormone therapy on LDL cholesterol after one year, with adjustment for the first LDL value.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > subgroup_rows <- hers_followup |>
> >   dplyr::transmute(
> >     HT,
> >     LDL,
> >     LDL1,
> >     "Statin use" = as.character(statins),
> >     "Diabetes" = as.character(diabetes),
> >     "Current smoker" = as.character(smoking),
> >     "Regular exercise" = dplyr::if_else(exercise == 1, "Yes", "No"),
> >     "Age 65 or older" = dplyr::if_else(age >= 65, "Yes", "No"),
> >     "BMI 30 or higher" = dplyr::if_else(BMI >= 30, "Yes", "No")
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = !HT & !LDL & !LDL1,
> >     names_to = "characteristic",
> >     values_to = "level"
> >   )
> > fit_subgroup <- function(rows) {
> >   lm(LDL1 ~ HT + LDL, data = rows) |>
> >     broom::tidy(conf.int = TRUE) |>
> >     dplyr::filter(term == "HTHT")
> > }
> > fit_interaction <- function(rows) {
> >   lm(LDL1 ~ HT * level + LDL, data = rows) |>
> >     broom::tidy() |>
> >     dplyr::filter(term == "HTHT:levelYes")
> > }
> > subgroup_effects <- subgroup_rows |>
> >   tidyr::nest(.by = !HT & !LDL & !LDL1) |>
> >   dplyr::mutate(effect = purrr::map(data, fit_subgroup)) |>
> >   tidyr::unnest(effect)
> > interaction_tests <- subgroup_rows |>
> >   tidyr::nest(.by = characteristic) |>
> >   dplyr::mutate(test = purrr::map(data, fit_interaction)) |>
> >   tidyr::unnest(test)
> >
> > statin_test <- interaction_tests |>
> >   dplyr::filter(characteristic == "Statin use")
> > other_tests <- interaction_tests |>
> >   dplyr::filter(characteristic != "Statin use")
> > smallest_other_p <- min(other_tests$p.value)
> > statin_effects <- subgroup_effects |>
> >   dplyr::filter(characteristic == "Statin use") |>
> >   dplyr::select(level, estimate) |>
> >   tibble::deframe()
> > stopifnot(
> >   "the text says that every subgroup interval lies below 0" =
> >     subgroup_effects$conf.high < 0
> > )
> >
> > horizontal_text <- ggplot2::element_text(angle = 0)
> > ggplot2::ggplot(subgroup_effects) +
> >   ggplot2::aes(x = estimate, y = level, xmin = conf.low, xmax = conf.high) +
> >   ggplot2::geom_vline(xintercept = 0, linetype = "dashed") +
> >   ggplot2::geom_pointrange() +
> >   ggplot2::facet_grid(rows = ggplot2::vars(characteristic), switch = "y") +
> >   ggplot2::theme(
> >     strip.placement = "outside",
> >     strip.text.y.left = horizontal_text
> >   ) +
> >   ggplot2::labs(
> >     x = "Difference in mean LDL cholesterol, hormone therapy minus placebo (mg/dL)",
> >     y = NULL
> >   )
> > ```
> >
> > [![Twelve points with horizontal confidence intervals, in six pairs. Every interval lies to the left of zero. The two statin intervals are the farthest apart: the effect is about 11 mg/dL among statin users and about 18 mg/dL among the other women.](predictor-selection_files/figure-revealjs/subgroup-effects-hers-1.png)](predictor-selection_files/figure-revealjs/subgroup-effects-hers-1.png "Figure 4.2: Estimated effect of hormone therapy on LDL cholesterol after one year in subgroups of 2593 HERS participants, with 95% confidence intervals. Each effect comes from its own linear model, which also contains the LDL value measured before treatment started. “Yes” and “No” say whether the women have the characteristic at the left. The dashed line marks no effect. Each confidence interval describes one subgroup, and a test of the interaction compares the “Yes” and “No” subgroups.")
> >
> > Figure 4.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect of hormone therapy on LDL cholesterol after one year in subgroups of 2593 HERS participants, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Each effect comes from its own [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), which also contains the LDL value measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) started. “Yes” and “No” say whether the women have the characteristic at the left. The dashed line marks no effect. Each confidence interval describes one subgroup, and a [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) compares the “Yes” and “No” subgroups.
>
> The estimated effect is negative in all twelve subgroups, and every [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) leaves out 0. The main finding, that hormone therapy reduces LDL cholesterol, therefore holds for each of these kinds of participant.
>
> For each characteristic, we also fit a model with an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) between hormone therapy and that characteristic:
>
> - **Statin use:** the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of this [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) has a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.002. Hormone therapy reduces mean LDL cholesterol by an estimated 10.7 mg/dL among statin users and by 18.4 mg/dL among the other women.
> - **The other five characteristics:** the smallest p-value is 0.17.
>
> We ran six tests, so one small p-value could be a [false positive](https://morrison-lab.github.io/sds/classification.html#def-false-positive). The statin p-value is also below the [Bonferroni](https://morrison-lab.github.io/sds/multiple-testing.html#def-bonferroni) threshold, which is $0.05 / 6 \approx 0.0083$.
>
> Hormone therapy reduces LDL cholesterol both with and without statins, so the interaction changes the size of the effect and not its direction. A report should still give the two effects separately. The [example on hormone therapy among statin users](../chapters/hers-linear-models.llms.md#exm-hers-lincom) computes one of them from a single model.

## 4.6 Randomized experiments

In a [randomized trial](../chapters/causal-inference.llms.md#sec-causal-rct), [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of every [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that was measured before treatment started. So these covariates cause no [confounding](../chapters/causal-inference.llms.md#def-confounding-obs), and [Theorem: Identification of the ATE under randomization](../chapters/causal-inference.llms.md#thm-rct-identification) identifies the [average treatment effect](../chapters/causal-inference.llms.md#def-ate) without any adjustment.

There are still four reasons to include such covariates in the model [\[1, pp. 416–418\]](#ref-vittinghoff2e):

- **[Precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision), for a [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome):** a covariate that strongly [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the outcome reduces the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance). Randomization keeps the [variance inflation factor](#sec-pred-sel-vif) of treatment close to 1. [Corollary 6.1](#cor-adjustment-precision) states the condition for a smaller [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), and [Example 6.5](#exm-adjustment-precision-hers) has an example from HERS. In a small trial, or with a covariate that predicts the outcome poorly, adjustment can make the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect less accurate.
- **A different [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand), for a [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) or [time-to-event outcome](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event):** the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) given a covariate is not the odds ratio without it. According to [Corollary: The marginal odds ratio is closer to 1 than a constant conditional odds ratio](../chapters/odds-ratio-alternatives.llms.md#cor-marginal-or-closer), the second one is closer to 1 if the first one is constant and the covariate predicts the outcome. The two odds ratios are unequal even without confounding, as [Example: Equal odds ratios in two strata, and a smaller one in the population](../chapters/odds-ratio-alternatives.llms.md#exm-or-noncollapsible) shows for a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) with a randomized [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure). [Hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) also move toward 1 when a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) omits a strong [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). In a trial of zidovudine for HIV infection, the estimated reduction in the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of AIDS or death was 49% without the CD4 [count](https://morrison-lab.github.io/sds/data.html#def-count) at the start of the trial, and 54% with it [\[1, pp. 248–249\]](#ref-vittinghoff2e).
- **Stratified designs:** if the trial randomizes within [strata](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum), such as medical centers, then outcomes in one stratum can be [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation). The model needs the stratification variables for correct standard errors and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value).
- **Chance imbalances:** the groups can be unbalanced by chance in a covariate that predicts the outcome, especially in a small trial. An analysis with adjustment for that covariate shows whether the conclusion depends on the imbalance.

The first two reasons need different interpretations. In a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) without [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction), adjustment changes the precision of the estimated effect but not its estimand. In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) or a Cox model, adjustment changes the estimand too, so a report must name the covariates in the model.

> **NOTE:**
>
> Adjusted analyses in clinical trials should ideally be **pre-specified in the study protocol**, to prevent post-hoc selection of covariates that [minimize](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) effect [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) [\[1, p. 417\]](#ref-vittinghoff2e).

## 4.7 Choosing confounders from causal knowledge

A causal diagram needs an arrow or a missing arrow between every pair of variables. When we do not know enough to draw one, we can still choose [confounders](../chapters/causal-inference.llms.md#def-confounder) with a rule that needs less knowledge: what causes the exposure, and what causes the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

> **NOTE:**
>
> **Definition 4.3 (Instrumental variable)**
>
> An **instrumental variable** for the relationship between an exposure and an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is a variable that causes the exposure and that has no relationship with the outcome except through the exposure [\[20\]](#ref-vanderweele2019principles), [\[21\]](#ref-wikipedia_instrumental_variable).

> **NOTE:**
>
> **Example 4.5 (Treatment assignment in HERS)**
>
> In HERS, some women in the hormone therapy group stopped taking the treatment [\[22\]](#ref-HulleyStephen1998RToE). Suppose that the exposure is *taking* hormone therapy, rather than being assigned to it.
>
> Assignment causes the exposure, because only the women in the hormone therapy group were given the hormones. Chance decided the assignment, and the placebo pills hid it from the women, so it should affect their heart disease only through the hormones that they took. Assignment is therefore an [instrumental variable](#def-instrumental-variable) for taking hormone therapy.

> **NOTE:**
>
> **Definition 4.4 (Modified disjunctive cause criterion)**
>
> The **modified disjunctive cause criterion** chooses the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) to adjust for from what we know about causes, in three steps [\[20\]](#ref-vanderweele2019principles), [\[23\]](#ref-wiktionary_modified), [\[24\]](#ref-wiktionary_disjunctive), [\[25\]](#ref-wiktionary_cause), [\[26\]](#ref-wiktionary_criterion):
>
> 1.  Include each covariate that causes the exposure, the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), or both.
> 2.  Leave out any variable that we know is an [instrumental variable](#def-instrumental-variable).
> 3.  Include any proxy (a measured stand-in) for an unmeasured variable that causes both the exposure and the outcome.
>
> All of the candidates must come before the exposure.

> **NOTE:**
>
> **Example 4.6 (Choosing covariates for Type A behavior in WCGS)** We apply [Definition 4.4](#def-modified-disjunctive-cause) to the [causal diagram for WCGS](../chapters/causal-inference.llms.md#fig-wcgs-dag), where the exposure is Type A behavior and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is CHD.
>
> > **NOTE:**
> >
> > | [Covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) | Role in the diagram | Include? |
> > |:---|:---|:---|
> > | age | causes the exposure and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) | yes |
> > | BMI | causes the outcome | yes |
> > | cholesterol | causes the outcome | yes |
> > | systolic blood pressure | causes the outcome | yes |
> > | smoking | the exposure causes it | no: it comes after the exposure |
> >
> > Table 4.4: Applying the [modified disjunctive cause criterion](#def-modified-disjunctive-cause) to the WCGS [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors)
>
> In the diagram, smoking is a [mediator](../chapters/causal-inference.llms.md#def-mediator). Adjusting for it would remove part of the effect that we want to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> [Figure 4.3](#fig-wcgs-disjunctive) compares three [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) for the men with a cholesterol measurement.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_complete <- wcgs |> dplyr::filter(!is.na(chol))
> > adjustment_sets <- c(
> >   "None" = "dibpat",
> >   "Criterion" = "dibpat + age + bmi + chol + sbp",
> >   "Criterion and smoking" = "dibpat + age + bmi + chol + sbp + smoke"
> > )
> > type_a_or <- lapply(names(adjustment_sets), function(set) {
> >   fit <- glm(
> >     as.formula(paste("I(chd69 == \"Yes\") ~", adjustment_sets[[set]])),
> >     data = wcgs_complete, family = binomial
> >   )
> >   stopifnot(fit$converged)
> >   ci <- confint.default(fit)["dibpatType A", ]
> >   data.frame(
> >     set = set,
> >     or = exp(coef(fit)[["dibpatType A"]]),
> >     lower = exp(ci[[1]]),
> >     upper = exp(ci[[2]])
> >   )
> > }) |>
> >   do.call(what = rbind)
> >
> > type_a_or |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = or, xmin = lower, xmax = upper,
> >     y = factor(set, levels = rev(names(adjustment_sets)))
> >   ) +
> >   ggplot2::geom_vline(xintercept = 1, linetype = "dashed") +
> >   ggplot2::geom_pointrange() +
> >   ggplot2::labs(
> >     x = "Odds ratio for CHD (95% CI)",
> >     y = "Adjustment set"
> >   )
> > ```
> >
> > [![Three estimated odds ratios with 95% confidence intervals, one above another. The unadjusted odds ratio is the largest, at about 2.4. The two adjusted odds ratios are both close to 2. All three intervals overlap and lie to the right of a dashed line at 1.](predictor-selection_files/figure-revealjs/wcgs-disjunctive-1.png)](predictor-selection_files/figure-revealjs/wcgs-disjunctive-1.png "Figure 4.3: Odds ratios for CHD in WCGS, comparing Type A with Type B behavior, under three adjustment sets")
> >
> > Figure 4.3: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for CHD in WCGS, comparing Type A with Type B behavior, under three adjustment sets
>
> Adjusting for the four [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) that the criterion includes moves the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) from 2.37 to 2.06. Also adjusting for smoking moves it to 2.01.

> **NOTE:**
>
> *Remark 4.1* (Limits of choosing confounders from the data alone). In the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the 10% rule in [Table 4.1](#tbl-wcgs-10pct) calls no single [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) a meaningful [confounder](../chapters/causal-inference.llms.md#def-confounder), while the criterion in [Definition 4.4](#def-modified-disjunctive-cause) includes four of them. VanderWeele [\[20\]](#ref-vanderweele2019principles) gives several reasons not to rely on the data alone:
>
> - A [mediator](../chapters/causal-inference.llms.md#def-mediator) can change the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) just as a [confounder](../chapters/causal-inference.llms.md#def-confounder) does, and the data alone cannot tell them apart.
> - An estimate can change by 10% by chance.
> - [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) and [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) can change when we add a covariate that is not a confounder, if the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is common.
> - The usual [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are no longer valid after we use the same data to choose the covariates.

# 5 Identifying Multiple Important Predictors

## 5.1 Identifying multiple important predictors

When the goal is to identify *all* important predictors of an outcome (Goal 3, [Section 2.2](#sec-pred-sel-goals)), [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) remains a primary concern for each predictor in turn, not only a single primary predictor of interest [\[1, p. 418\]](#ref-vittinghoff2e).

Choosing a model is harder for this goal than for a single [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) of primary interest, for three reasons [\[1, p. 418\]](#ref-vittinghoff2e):

- [Overfitting](#def-overfitting) and false-positive results are a greater concern (many predictors, many opportunities for spurious findings).
- Interactions among candidate predictors may be of interest, but systematically testing all possible interactions can easily produce false positives.
- [Collinear](#def-collinearity) predictors may be difficult to disentangle.

Some strategies for Goal 2 also apply here: we include the variables needed for face validity, and we use [backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) with a liberal criterion when the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) is too small for every candidate, or when the candidates are highly [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [\[1, pp. 418–419\]](#ref-vittinghoff2e). For this goal, any association in the final model may need an interpretation, so cautious interpretation matters more.

## 5.2 Allen–Cady modified backward selection

A modified backward selection procedure due to Allen and Cady [\[27\]](#ref-AllenCady1982) aims to reduce [false-positive findings](https://morrison-lab.github.io/sds/classification.html#def-false-positive) while still removing some variables [\[1, p. 420\]](#ref-vittinghoff2e).

The procedure works as follows:

1.  **Specify** a set of variables to be forced into the model: predictors of primary interest and variables needed for face validity.
2.  **Rank** the remaining candidate variables in order of hypothesized importance.
3.  Start with a model containing all variables in both sets.
4.  Delete variables from the ranked set in order of **ascending importance** (least important first), stopping as soon as the first variable that meets the retention criterion is encountered.

This method makes [false positives](https://morrison-lab.github.io/sds/classification.html#def-false-positive) less likely because there is a single pre-specified deletion sequence, and selection stops at the first retained variable [\[1, p. 420\]](#ref-vittinghoff2e). In contrast, conventional [backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) considers *all* remaining [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) at each [step](https://morrison-lab.github.io/pds/probability-basics.html#def-step).

> **NOTE:**
>
> **Example 5.1 (With correlated predictors, Allen–Cady selection gives fewer false positives than backward selection)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) many [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with 10 [candidate predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). Any two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) have the same [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation), either 0 or 0.5, and no predictor is associated with the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). So a predictor in the final model with a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) less than 0.05 is a [false positive](https://morrison-lab.github.io/sds/classification.html#def-false-positive). [Backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) and Allen–Cady selection both keep a predictor when its p-value is less than 0.2.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > n_data_sets <- 500
> > n_observations <- 150
> > n_candidates <- 10
> > retention_level <- 0.2
> > correlations <- c(0, 0.5)
> >
> > predictor_p_values <- function(predictors, outcome) {
> >   fit_summary <- lm(outcome ~ predictors) |> summary()
> >   fit_summary$coefficients[-1, "Pr(>|t|)"]
> > }
> >
> > # The columns are in order of importance, with the least important one first.
> > # Allen-Cady selection tests only the first column at each step.
> > # Backward selection tests the column with the largest p-value.
> > select_predictors <- function(predictors, outcome, allen_cady) {
> >   p_values <- predictor_p_values(predictors, outcome)
> >   tested <- if (allen_cady) 1 else which.max(p_values)
> >   if (p_values[[tested]] < retention_level) {
> >     return(p_values)
> >   }
> >   if (ncol(predictors) == 1) {
> >     return(p_values[-tested])
> >   }
> >   predictors[, -tested, drop = FALSE] |>
> >     select_predictors(outcome, allen_cady)
> > }
> >
> > describe_model <- function(p_values) {
> >   has_false_positive <- any(p_values < 0.05)
> >   n_kept <- length(p_values)
> >   tibble::tibble(has_false_positive, n_kept)
> > }
> >
> > simulate_selection <- function(data_set_index, correlation) {
> >   shared_part <- rnorm(n_observations)
> >   own_part <- rnorm(n_observations * n_candidates) |>
> >     matrix(ncol = n_candidates)
> >   predictors <- sqrt(correlation) * shared_part +
> >     sqrt(1 - correlation) * own_part
> >   outcome <- rnorm(n_observations)
> >   all_predictors <- predictor_p_values(predictors, outcome)
> >   allen_cady <- select_predictors(predictors, outcome, allen_cady = TRUE)
> >   backward <- select_predictors(predictors, outcome, allen_cady = FALSE)
> >   final_p_values <- list(
> >     "All 10 predictors" = all_predictors,
> >     "Allen-Cady selection" = allen_cady,
> >     "Backward selection" = backward
> >   )
> >   final_p_values |>
> >     purrr::map(describe_model) |>
> >     purrr::list_rbind(names_to = "model") |>
> >     dplyr::mutate(correlation = correlation)
> > }
> >
> > set.seed(204)
> > data_set_indices <- seq_len(n_data_sets)
> > selection_summary <- tidyr::expand_grid(
> >   correlation = correlations,
> >   data_set_index = data_set_indices
> > ) |>
> >   purrr::pmap(simulate_selection) |>
> >   purrr::list_rbind() |>
> >   dplyr::summarize(
> >     false_positive_percent = 100 * mean(has_false_positive),
> >     average_kept = mean(n_kept),
> >     .by = c(correlation, model)
> >   )
> > selection_columns <- c(
> >   "Correlation",
> >   "Final model",
> >   "False positive (%)",
> >   "Average number kept"
> > )
> > selection_summary |>
> >   knitr::kable(digits = 1, col.names = selection_columns)
> > ```
> >
> > | Correlation | Final model          | False positive (%) | Average number kept |
> > |------------:|:---------------------|-------------------:|--------------------:|
> > |         0.0 | All 10 predictors    |               38.8 |                10.0 |
> > |         0.0 | Allen-Cady selection |               40.4 |                 6.3 |
> > |         0.0 | Backward selection   |               43.2 |                 2.1 |
> > |         0.5 | All 10 predictors    |               35.0 |                10.0 |
> > |         0.5 | Allen-Cady selection |               39.2 |                 6.3 |
> > |         0.5 | Backward selection   |               55.0 |                 2.3 |
> >
> > Table 5.1: [Percent](https://morrison-lab.github.io/mds/algebra-basics.html#def-percent) of simulated [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with at least one [false positive](https://morrison-lab.github.io/sds/classification.html#def-false-positive), and average number of [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the final model, for three ways to build the model, in 500 data sets for each [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation), each with 150 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)
>
> [Table 5.1](#tbl-allen-cady-false-positives) shows what Allen–Cady selection changes:
>
> - **False positives with correlation 0.5:** backward selection reports at least one in 55% of the data sets, and Allen–Cady selection in 39%. Without any selection, the percentage is 35%.
> - **False positives with correlation 0:** the two percentages are closer, at 43% for backward selection and 40% for Allen–Cady selection.
> - **Size of the final model with correlation 0.5:** Allen–Cady selection keeps 6.3 predictors on average, and backward selection keeps 2.3. When Allen–Cady selection stops, it keeps every predictor that is ranked as more important, whatever their p-values.
>
> So Allen–Cady selection does not make false positives rare at either correlation.

## 5.3 Cautious interpretation

For Goal 3 analyses, we do **not** recommend using only [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) at $p < 0.05$. Such a model may leave substantial residual [confounding](../chapters/causal-inference.llms.md#def-confounding-obs), especially in a small [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) [\[1, p. 419\]](#ref-vittinghoff2e). An important predictor may also fail to meet this threshold in a small sample.

Instead, we recommend this approach, adapted from Vittinghoff et al. [\[1, p. 419\]](#ref-vittinghoff2e):

- Use a relatively **inclusive model** (liberal backward selection criterion: $p < 0.2$).
- Interpret **novel, weak, and borderline significant** associations cautiously.
- Report how the model was selected, and every [candidate covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that was considered, including those ultimately excluded.
- Do not correct the [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) for multiple comparisons, because in an exploratory analysis it is unclear how many comparisons to correct for.
- Acknowledge inflated type-I error as a study limitation.

## 5.4 Example: risk factors for CHD in HERS

Vittinghoff et al. [\[28\]](#ref-Vittinghoff2003) identified independent CHD risk factors in the HERS cohort using a multipredictor [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model). The large number of outcome events ($n = 361$) allowed all previously identified risk factors with $p < 0.2$ in unadjusted models to be included.

Among 11 predictors retained as important on both substantive and statistical grounds were: ethnicity, exercise habits, diabetes, angina, congestive heart failure, prior heart attacks, blood pressure, LDL, HDL, Lp(a), and creatinine clearance.

The model also controlled for age, smoking, alcohol use, and obesity (not statistically significant after adjustment) to rule out confounding and ensure face validity.

# 6 Some Details

## 6.1 Collinearity

> **NOTE:**
>
> **Definition 6.1 (Collinearity)** **Collinearity** refers to high [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) between predictors, sufficient to substantially degrade the precision of one or more regression coefficient estimates.

When two predictors are highly correlated, each appears unimportant in the model adjusting for the other, even if both are [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in simpler models. The joint [F-test](../chapters/linear-models-fit-and-selection.llms.md#sec-partial-F-test) for both predictors may be highly significant, while the individual t-tests are not.

How we handle collinearity depends on the inferential goal:

- **Prediction**: If including both collinear predictors reduces PE, include both. [Cross-validation](#def-kfold) determines whether each contributes.
- **Evaluating a primary predictor**: If the primary predictor remains statistically significant after adjusting for a collinear [confounder](../chapters/causal-inference.llms.md#def-confounder), the evidence for an independent effect is convincing. If collinearity with a *required* confounder inflates the primary predictor’s [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), we may need to accept reduced precision or present sensitivity analyses.
- **Collinearity among confounders**: Does not affect the primary predictor’s [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) or its [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision), as [Corollary 6.2](#cor-collinear-adjustment) shows. Both variables can be retained if needed for confounding control.
- **Identifying multiple predictors**: Choose among collinear variables on substantive grounds (causal plausibility, measurement quality, fewer missing values).

## 6.2 Variance inflation factor

> **NOTE:**
>
> **Definition 6.2 (Variance inflation factor, VIF)**
>
> Let $R_j^2$ be the $R^2$ from a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ on all of the other predictors, with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **variance inflation factor** (**VIF**) of predictor $j$ is [\[29\]](#ref-wikipedia_variance_inflation_factor):
>
> $$\text{VIF}_j \stackrel{\text{def}}{=}\frac{1}{1 - R_j^2}
> \tag{6.1}$$

> **NOTE:**
>
> **Example 6.1 (Body mass index and waist circumference)** Suppose we model LDL cholesterol in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) using body mass index (BMI), waist circumference, and age. In [Figure 6.1](#fig-vif-hers), women with a larger waist circumference tend to have a higher BMI.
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
> The regression of BMI on the other two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) has $R^2 = 0.7072$. By [Equation 6.1](#eq-vif), the [variance inflation factor](#def-vif) of BMI is $1 / (1 - 0.7072) = 3.42$. The [`car::vif()`](https://rdrr.io/pkg/car/man/vif.html) function computes the same number.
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
> >   )
> > ```
> >
> > [![Scatterplot of body mass index against waist circumference. The cloud rises steadily from about 22 kilograms per square meter at 75 centimeters to about 38 at 120 centimeters.](predictor-selection_files/figure-revealjs/vif-hers-scatter-1.png)](predictor-selection_files/figure-revealjs/vif-hers-scatter-1.png "Figure 6.1: Body mass index increases with waist circumference in the HERS data.")
> >
> > Figure 6.1: Body mass index increases with waist circumference in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Example 6.2 (Seven predictors with little collinearity)**
>
> Consider a linear model for LDL cholesterol in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with seven [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors): hormone therapy, age, body mass index, diabetes, smoking, statins, and systolic blood pressure. The [stepwise regression](../chapters/automated-predictor-selection.llms.md#stepwise-regression) example starts from the same model. [Table 6.1](#tbl-vif-low) lists their [variance inflation factors](#def-vif).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > full_model_ldl <- lm(
> >   LDL ~ HT + age + BMI + diabetes + smoking + statins + SBP,
> >   data = hers_ldl
> > )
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
> > Table 6.1: All seven [variance inflation factors](#def-vif) are close to 1.
>
> The largest is 1.13. None of these predictors can be predicted well from the other six.

> **NOTE:**
>
> *Remark 6.1* (Cutoffs for the variance inflation factor). The smallest possible [variance inflation factor](#def-vif) is 1. Textbooks give different rules of thumb for a value that is too large. One suggests concern when the factor exceeds 5 [\[30, Sec. 6.3.4, p. 119\]](#ref-dobson4e). Another says that a value over 5 or 10 indicates a problematic amount of [collinearity](#def-collinearity) [\[31, Sec. 3.3.3, p. 102\]](#ref-james2021islr2e).

> **NOTE:**
>
> **Exercise 6.1 (Variance inflation factor from** $R^2$) A [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) 1 on the other predictors has $R_1^2 = 0.75$.
>
> Find the [variance inflation factor](#def-vif) of predictor 1.

> **NOTE:**
>
> *Solution 6.1* (Variance inflation factor from $R^2$). $$\begin{aligned}
> \text{VIF}_1 &= \frac{1}{1 - R_1^2} && \text{(definition)}
> \\
> &= \frac{1}{1 - 0.75} && \text{(substitute)}
> \\
> &= \frac{1}{0.25} && \text{(subtract)}
> \\
> &= 4 && \text{(divide)}
> \end{aligned}
> \tag{6.2}$$

> **NOTE:**
>
> **Theorem 6.1 (Collinearity multiplies the variance of a coefficient estimate by the variance inflation factor)** Fit a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). Suppose its [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $S_j \stackrel{\text{def}}{=}\sum_{i=1}^n(x_{ij} - {{\bar{x}}_{j}})^2$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ is the variance that it would have if $R_j^2$ were 0, multiplied by the [variance inflation factor](#def-vif):
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_j \mid\mathbf{X}\right)\mathclose{}}} = \frac{\sigma^2}{S_j} \cdot \text{VIF}_j
> \tag{6.3}$$
>
> [\[1, Sec. 4.2.2, p. 74\]](#ref-vittinghoff2e)

> **NOTE:**
>
> *Proof*. Regress [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ on the other predictors, with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). Let $\hat{x}_{ij}$ be the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), and let $u_{ij} \stackrel{\text{def}}{=}x_{ij} - \hat{x}_{ij}$ be the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted). Residuals are [orthogonal to the covariates in their model](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal). So for every other predictor $k$:
>
> $$\sum_{i=1}^nu_{ij} = 0,
> \qquad
> \sum_{i=1}^nu_{ij} x_{ik} = 0,
> \qquad
> \sum_{i=1}^nu_{ij} \hat{x}_{ij} = 0
> \tag{6.4}$$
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
> \tag{6.5}$$
>
> Now let $\hat{\varepsilon}_i \stackrel{\text{def}}{=}y_i - \hat{y}_i$ be the residuals of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) model. They are orthogonal to all of the [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) in $\mathbf{X}$. The $u_{ij}$ are a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of those columns, so:
>
> $$\sum_{i=1}^nu_{ij} \hat{\varepsilon}_i = 0
> \tag{6.6}$$
>
> Let $p$ be the number of predictors in the outcome model. Next, we multiply the outcomes by the $u_{ij}$ and add them up:
>
> $$\begin{aligned}
> \sum_{i=1}^nu_{ij} y_i
> &= \sum_{i=1}^nu_{ij} \mathopen{}\left(\hat{\beta}_0 + \sum_{k=1}^{p} \hat{\beta}_k x_{ik} + \hat{\varepsilon}_i\right)\mathclose{} && \text{(fitted model)}
> \\
> &= \hat{\beta}_0 \sum_{i=1}^nu_{ij} + \sum_{k=1}^{p} \hat{\beta}_k \sum_{i=1}^nu_{ij} x_{ik} + \sum_{i=1}^nu_{ij} \hat{\varepsilon}_i && \text{(distribute)}
> \\
> &= \hat{\beta}_j \sum_{i=1}^nu_{ij} x_{ij} && \text{(zero sums)}
> \\
> &= \hat{\beta}_j \sum_{i=1}^nu_{ij}^2 && \text{(first result)}
> \end{aligned}
> \tag{6.7}$$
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
> &= \frac{\sigma^2}{\sum_{i=1}^nu_{ij}^2} && \text{(divide by } \textstyle\sum_{i=1}^nu_{ij}^2 \text{)}
> \\
> &= \frac{\sigma^2}{S_j (1 - R_j^2)} && \text{(definition of $R_j^2$)}
> \\
> &= \frac{\sigma^2}{S_j} \cdot \text{VIF}_j && \text{(definition of VIF)}
> \end{aligned}
> \tag{6.8}$$

> **NOTE:**
>
> **Example 6.3 (Variance inflation and standard error inflation)** Suppose a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) has two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), $x_1$ and $x_2$, with [sample correlation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-pearson-r) $r = 0.95$. Regressing $x_1$ on $x_2$ gives $R_1^2 = r^2 = 0.95^2 = 0.9025$. The [variance inflation factor](#def-vif) of $x_1$ is:
>
> $$\begin{aligned}
> \text{VIF}_1
> &= \frac{1}{1 - R_1^2} && \text{(definition)}
> \\ &= \frac{1}{1 - 0.9025} && \text{(substitute)}
> \\ &= \frac{1}{0.0975} && \text{(subtract)}
> \\ &\approx 10.26 && \text{(divide)}
> \end{aligned}
> \tag{6.9}$$
>
> By [Theorem 6.1](#thm-vif-variance), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\hat{\beta}_1$ is 10.26 times what it would be if the two predictors were [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated), so that $R_1^2 = 0$. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_1$ is $\sqrt{10.26} \approx 3.20$ times as large. [Figure 6.2](#fig-vif-curve) shows that the standard error increases slowly at first, and steeply when the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) is near 1.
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
> >   )
> > ```
> >
> > [![Curve of the standard error multiplier against the correlation. It is 1 at correlation 0, about 1.15 at 0.5, about 2.3 at 0.9, and 3.2 at 0.95, where a dot marks the example.](predictor-selection_files/figure-revealjs/vif-curve-1.png)](predictor-selection_files/figure-revealjs/vif-curve-1.png "Figure 6.2: The standard error grows with the correlation between two predictors. The dot marks a correlation of 0.95.")
> >
> > Figure 6.2: The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) grows with the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). The dot marks a correlation of 0.95.

> **NOTE:**
>
> **Example 6.4 (Standard error of the BMI coefficient, with and without waist circumference)** We continue [Example 6.1](#exm-vif-hers). We fit the model for LDL cholesterol again, without waist circumference. Then we compute the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in each model from [Theorem 6.1](#thm-vif-variance).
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
> Both standard errors match those from [`lm()`](https://rdrr.io/r/stats/lm.html). Without waist circumference, the standard error is 0.132. With it, the standard error is 0.241, which is 1.82 times as large. [Figure 6.3](#fig-vif-se-hers) shows the wider [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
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
> >   )
> > ```
> >
> > [![Estimates and 95 percent confidence intervals for the BMI coefficient. Without waist circumference, the estimate is about 0.35 and the interval runs from about 0.1 to 0.6. With waist circumference, the estimate is about 0.59 and the interval runs from about 0.1 to 1.1.](predictor-selection_files/figure-revealjs/vif-se-hers-intervals-1.png)](predictor-selection_files/figure-revealjs/vif-se-hers-intervals-1.png "Figure 6.3: The confidence interval for the BMI coefficient is wider when waist circumference is in the model.")
> >
> > Figure 6.3: The [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is wider when waist circumference is in the model.

> **NOTE:**
>
> **Theorem 6.2 (Adjustment multiplies the squared standard error by a ratio of residual variances and by the variance inflation factor)** Fit two [linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) to the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), each with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The first model has only the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). The second model has the primary predictor and some adjustment variables. Suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the second model has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), and that there are more observations than [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column).
>
> Let $\hat{\sigma}_u^2$ and $\hat{\sigma}_a^2$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [residual variances](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) of the first and the second model, and suppose that both are positive. Let $\hat{\beta}_u$ and $\hat{\beta}_a$ be the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the primary predictor’s [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_u$ and $\beta_a$ in the two models, and let $\text{VIF}$ be the primary predictor’s [variance inflation factor](#def-vif) in the second model. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is:
>
> $$\frac{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_a\right)\mathclose{}}^2}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_u\right)\mathclose{}}^2} = \frac{\hat{\sigma}_a^2}{\hat{\sigma}_u^2} \cdot \text{VIF}
> \tag{6.10}$$

> **NOTE:**
>
> *Proof*. Let $S$ be the [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) of the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Both models use the same [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), so $S$ is the same in both.
>
> Start from the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Equation 6.3](#eq-vif-variance), and replace $\sigma^2$ with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in each model. The first model has no other predictors, so its [variance inflation factor](#def-vif) is 1:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_u\right)\mathclose{}}^2 &= \frac{\hat{\sigma}_u^2}{S}
> \\
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_a\right)\mathclose{}}^2 &= \frac{\hat{\sigma}_a^2}{S} \cdot \text{VIF}
> \end{aligned}
> \tag{6.11}$$
>
> Divide the second equation by the first:
>
> $$\begin{aligned}
> \frac{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_a\right)\mathclose{}}^2}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_u\right)\mathclose{}}^2}
> &= \frac{\hat{\sigma}_a^2}{S} \cdot \text{VIF} \cdot \frac{S}{\hat{\sigma}_u^2}
> && \text{(divide)}
> \\
> &= \frac{\hat{\sigma}_a^2}{\hat{\sigma}_u^2} \cdot \text{VIF}
> && \text{(} S / S = 1 \text{)}
> \end{aligned}
> \tag{6.12}$$

> **NOTE:**
>
> **Corollary 6.1 (Adjustment is more precise exactly when the residual variance shrinks by more than the variance inflation factor)** Under the conditions of [Theorem 6.2](#thm-adjusted-se-ratio), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_a$ with adjustment has a smaller [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) than the estimate $\hat{\beta}_u$ without it [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional):
>
> $$\text{VIF} < \frac{\hat{\sigma}_u^2}{\hat{\sigma}_a^2}
> \tag{6.13}$$

> **NOTE:**
>
> *Proof*. Both [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) are positive. The second one is therefore smaller exactly when the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of their [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) in [Equation 6.10](#eq-adjusted-se-ratio) is less than 1. That ratio is $\text{VIF}$ multiplied by $\hat{\sigma}_a^2 / \hat{\sigma}_u^2$. Dividing both sides of the [inequality](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) by the positive number $\hat{\sigma}_a^2 / \hat{\sigma}_u^2$ gives [Equation 6.13](#eq-adjustment-precision).

> **NOTE:**
>
> **Example 6.5 (Adjusting the effect of hormone therapy on LDL cholesterol for the baseline value)**
>
> HERS assigned women to hormone therapy or placebo [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is LDL cholesterol after one year. A strong [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) of that outcome is the LDL cholesterol measured before [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) started. We fit the model with and without this earlier value:
>
> Show R code
>
> ``` downlit
> hers_year1 <- tidyr::drop_na(hers_ldl, LDL1)
> ldl1_unadjusted <- lm(LDL1 ~ HT, data = hers_year1)
> ldl1_adjusted <- lm(LDL1 ~ HT + LDL, data = hers_year1)
>
> variance_ratio <- (sigma(ldl1_adjusted) / sigma(ldl1_unadjusted))^2
> ht_vif <- car::vif(ldl1_adjusted)[["HT"]]
> squared_se_ratio <- variance_ratio * ht_vif
> squared_se_ratio
> #> [1] 0.634447
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ht_fits <- list(
> >   Unadjusted = ldl1_unadjusted,
> >   Adjusted = ldl1_adjusted
> > )
> > ht_sigma <- purrr::map_dbl(ht_fits, sigma)
> > ht_headings <- c(
> >   "Model",
> >   "Difference for hormone therapy (mg/dL)",
> >   "Standard error (mg/dL)",
> >   "Residual standard deviation (mg/dL)"
> > )
> > ht_format <- list(nsmall = 2)
> > ht_rows <- ht_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "model") |>
> >   dplyr::filter(term == "HTHT")
> > ht_se <- ht_rows$std.error
> > se_ratio <- ht_se[2] / ht_se[1]
> > stopifnot(abs(se_ratio^2 - squared_se_ratio) < 1e-8)
> >
> > ht_rows |>
> >   dplyr::mutate(residual_sd = ht_sigma) |>
> >   dplyr::select(model, estimate, std.error, residual_sd) |>
> >   knitr::kable(
> >     digits = 2,
> >     col.names = ht_headings,
> >     format.args = ht_format
> >   )
> > ```
> >
> > | Model | Difference for hormone therapy (mg/dL) | Standard error (mg/dL) | Residual standard deviation (mg/dL) |
> > |:---|---:|---:|---:|
> > | Unadjusted | -15.24 | 1.50 | 38.30 |
> > | Adjusted | -15.45 | 1.20 | 30.51 |
> >
> > Table 6.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) mean LDL cholesterol after one year between the hormone therapy and placebo groups (HERS), with and without adjustment for baseline LDL cholesterol.
>
> In [Table 6.2](#tbl-adjustment-precision-hers), the two [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are close. The [variance inflation factor](#def-vif) of treatment is 1.00002. It is close to 1 because the earlier LDL value is almost [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with treatment. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) with adjustment is 0.63 times the one without it. According to [Theorem 6.2](#thm-adjusted-se-ratio), the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is also multiplied by 0.63. Without adjustment, the trial would need about 1.6 times as many women for the same [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision).

## 6.3 Collinearity among the adjustment variables

> **NOTE:**
>
> **Theorem 6.3 (The estimated coefficient of the primary predictor is the same after an invertible change of the adjustment variables)** For each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, let $x_i$ be the value of the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the adjustment variables. Let $\mathbf{M}$ be an [invertible matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ be a vector of constants, and define a new vector of adjustment variables:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}_i \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}+ \mathbf{M} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i
> \tag{6.14}$$
>
> Fit two [linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for the same [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$ by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), each with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The first model has the predictors $x_i$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i$, and the second model has the predictors $x_i$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}_i$. Suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the first model has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank).
>
> Let $\hat{\beta}_z$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the primary predictor’s [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta$ in the first model, let $\hat{\beta}_w$ be the estimate in the second model, and let $\text{VIF}_z$ and $\text{VIF}_w$ be its [variance inflation factors](#def-vif). The estimate $\hat{\beta}_w$, its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_w\right)\mathclose{}}$, and the variance inflation factor $\text{VIF}_w$ of the second model are the same as those of the first model:
>
> $$\begin{aligned}
> \hat{\beta}_w &= \hat{\beta}_z
> \\
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_w\right)\mathclose{}} &= {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_z\right)\mathclose{}}
> \\
> \text{VIF}_w &= \text{VIF}_z
> \end{aligned}
> \tag{6.15}$$

> **NOTE:**
>
> *Proof*. **Both sets of adjustment variables have the same [linear combinations](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination).** Take any [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $c$ and any [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}$ of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for the new variables:
>
> $$\begin{aligned}
> c + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}_i
> &= c + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} \cdot \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}+ \mathbf{M} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i\right)\mathclose{}
> && \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}_i \text{)}
> \\
> &= c + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} \cdot \mathopen{}\left(\mathbf{M} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i\right)\mathclose{}
> && \text{(distribute)}
> \\
> &= \mathopen{}\left(c + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\right)\mathclose{} + \mathopen{}\left({\mathbf{M}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i
> && \text{(move } \mathbf{M} \text{)}
> \end{aligned}
> \tag{6.16}$$
>
> The last line is an intercept term plus a linear combination of the original variables. Since $\mathbf{M}$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix), the original variables are $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}_i = {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\right)\mathclose{}$. The same steps then turn each linear combination of the original variables into one of the new variables.
>
> **The [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) are the same.** Regress the primary predictor on the adjustment variables, with an intercept term. [Least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) picks the linear combination with the smallest [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). Both sets of adjustment variables offer the same linear combinations. Both sets therefore give the same [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{x}_i$ and the same residuals $u_i \stackrel{\text{def}}{=}x_i - \hat{x}_i$.
>
> **The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is the same.** [Equation 6.7](#eq-vif-coef) holds in each model. Its symbol for these residuals is $u_{ij}$. Dividing both sides by $\sum_{i=1}^nu_i^2$ gives the estimate:
>
> $$\begin{aligned}
> \hat{\beta}_z
> &= \frac{\sum_{i=1}^nu_i y_i}{\sum_{i=1}^nu_i^2}
> && \text{(first model)}
> \\
> &= \hat{\beta}_w
> && \text{(second model)}
> \end{aligned}
> \tag{6.17}$$
>
> **The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is the same.** Adding the primary predictor to both sets of adjustment variables adds the same term to each linear combination. The two [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) models therefore also have the same fitted values, and so the same residual sum of squares. They have the same number of coefficients too. The two models therefore have the same estimate $\hat{\sigma}^2$ of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error). Replacing $\sigma^2$ with $\hat{\sigma}^2$ in the fourth row of [Equation 6.8](#eq-vif-variance-proof) and taking the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) gives the estimated standard error in each model:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_z\right)\mathclose{}}
> &= \frac{\hat{\sigma}}{\sqrt{\sum_{i=1}^nu_i^2}}
> && \text{(first model)}
> \\
> &= {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_w\right)\mathclose{}}
> && \text{(second model)}
> \end{aligned}
> \tag{6.18}$$
>
> **The [variance inflation factor](#def-vif) is the same.** The factor depends only on the $R^2$ from the [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of the primary predictor on the adjustment variables. That regression has the same residuals for both sets, so it has the same $R^2$.

> **NOTE:**
>
> **Corollary 6.2 (Collinearity between two adjustment variables is harmless to the estimate for the primary predictor)** Suppose that the first model of [Theorem 6.3](#thm-recode-adjustment) has two adjustment variables, $z_{i1}$ and $z_{i2}$. Let $r_i$ be the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) from the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of $z_{i2}$ on $z_{i1}$, with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept).
>
> In the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), $r_i$ is [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with $z_{i1}$. A model that adjusts for $z_{i1}$ and $r_i$ gives the same [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_r$ of the primary [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors)’s [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta$ and the same [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_r\right)\mathclose{}}$ as the model that adjusts for $z_{i1}$ and $z_{i2}$:
>
> $$\begin{aligned}
> \hat{\beta}_r &= \hat{\beta}_z
> \\
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_r\right)\mathclose{}} &= {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_z\right)\mathclose{}}
> \end{aligned}
> \tag{6.19}$$

> **NOTE:**
>
> *Proof*. [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) add up to 0 and are [orthogonal to the covariates in their model](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal), so $r_i$ is [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with $z_{i1}$ in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).
>
> Let $a$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and $b$ the estimate of the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) in the [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of $z_{i2}$ on $z_{i1}$. The [definition of](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) a residual is $r_i = z_{i2} - a - b z_{i1}$. This equation has the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) form:
>
> $$\underbrace{\begin{bmatrix} z_{i1} \\ r_i \end{bmatrix}}_{2 \times 1}
> = \underbrace{\begin{bmatrix} 0 \\ -a \end{bmatrix}}_{2 \times 1}
> + \underbrace{\begin{bmatrix} 1 & 0 \\ -b & 1 \end{bmatrix}}_{2 \times 2} \,
> \underbrace{\begin{bmatrix} z_{i1} \\ z_{i2} \end{bmatrix}}_{2 \times 1}
> \tag{6.20}$$
>
> The $2 \times 2$ matrix is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix), because adding $b z_{i1} + a$ to $r_i$ recovers $z_{i2}$. [Theorem 6.3](#thm-recode-adjustment) then gives [Equation 6.19](#eq-collinear-adjustment).

> **NOTE:**
>
> **Example 6.6 (Difference in HDL cholesterol by diabetes, adjusting for a quadratic function of BMI)**
>
> Vittinghoff et al. [\[1, p. 422\]](#ref-vittinghoff2e) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) mean HDL cholesterol between women with and without diabetes in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). They adjust for body mass index (BMI) and [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) BMI. We fit their model with three choices for the two adjustment variables:
>
> - BMI and squared BMI
> - centered BMI (BMI minus its [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean)) and squared centered BMI
> - BMI and the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of squared BMI after a [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) on BMI
>
> Show R code
>
> ``` downlit
> hers_bmi <- hers |>
>   dplyr::filter(!is.na(HDL), !is.na(BMI)) |>
>   dplyr::mutate(
>     bmi_square = BMI^2,
>     bmi_centered = BMI - mean(BMI),
>     centered_square = bmi_centered^2
>   )
> square_on_bmi <- lm(bmi_square ~ BMI, data = hers_bmi)
> hers_bmi$square_residual <- residuals(square_on_bmi)
>
> fit_original <- lm(
>   HDL ~ diabetes + BMI + bmi_square,
>   data = hers_bmi
> )
> fit_centered <- lm(
>   HDL ~ diabetes + bmi_centered + centered_square,
>   data = hers_bmi
> )
> fit_residual <- lm(
>   HDL ~ diabetes + BMI + square_residual,
>   data = hers_bmi
> )
> diabetes_row <- function(model) {
>   dplyr::filter(broom::tidy(model), term == "diabetes")
> }
> row_original <- diabetes_row(fit_original)
> row_centered <- diabetes_row(fit_centered)
> row_residual <- diabetes_row(fit_residual)
> diabetes_rows <- dplyr::bind_rows(
>   row_original, row_centered, row_residual
> )
> same_centered <- all.equal(row_centered, row_original)
> same_residual <- all.equal(row_residual, row_original)
> stopifnot(same_centered, same_residual)
> cor_original <- cor(hers_bmi$BMI, hers_bmi$bmi_square)
> cor_centered <- cor(hers_bmi$bmi_centered, hers_bmi$centered_square)
> cor_residual <- cor(hers_bmi$BMI, hers_bmi$square_residual) |>
>   abs()
> ```
>
> In [Table 6.3](#tbl-collinear-adjustment-hers), the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the two adjustment variables goes from 0.99 to 0.00. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) for diabetes is -3.14 mg/dL in all three models, and its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is 0.58 mg/dL in all three. [Theorem 6.3](#thm-recode-adjustment) explains the agreement for centered BMI, and [Corollary 6.2](#cor-collinear-adjustment) explains it for the residuals.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > adjustment_names <- c(
> >   "BMI and squared BMI",
> >   "Centered BMI and squared centered BMI",
> >   "BMI and the residuals of squared BMI"
> > )
> > adjustment_cors <- c(cor_original, cor_centered, cor_residual)
> > adjustment_headings <- c(
> >   "Adjustment variables",
> >   "Correlation between them",
> >   "Difference for diabetes (mg/dL)",
> >   "Standard error (mg/dL)"
> > )
> > diabetes_rows |>
> >   dplyr::mutate(
> >     adjustment = adjustment_names,
> >     correlation = adjustment_cors
> >   ) |>
> >   dplyr::select(adjustment, correlation, estimate, std.error) |>
> >   knitr::kable(digits = 2, col.names = adjustment_headings)
> > ```
> >
> > | Adjustment variables | Correlation between them | Difference for diabetes (mg/dL) | Standard error (mg/dL) |
> > |:---|---:|---:|---:|
> > | BMI and squared BMI | 0.99 | -3.14 | 0.58 |
> > | Centered BMI and squared centered BMI | 0.46 | -3.14 | 0.58 |
> > | BMI and the residuals of squared BMI | 0.00 | -3.14 | 0.58 |
> >
> > Table 6.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) mean HDL cholesterol between women with and without diabetes (HERS), for three choices of the two adjustment variables.

## 6.4 Number of predictors

A common guideline sets a [minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) amount of information for each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[1, p. 422\]](#ref-vittinghoff2e):

- **Linear models**: at least 10 [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) per predictor.
- **Logistic and Cox models**: at least 10 [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) per predictor (EPV).

The guideline has two purposes [\[1, p. 422\]](#ref-vittinghoff2e). It keeps the [coefficient estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) adequately [precise](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision), and it keeps logistic and Cox models from converging to extreme estimates, which can happen when a model has too few events.

> **NOTE:**
>
> [Events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) per [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) (EPV) alone do not determine the [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) of [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate): residual variance, effect size, and correlations among predictors all matter. Adding covariates that are weakly correlated with the primary predictor but explain substantial outcome variance can *improve* precision. Conversely, adding a single collinear covariate can degrade it severely.

The guideline is best used as a warning flag. If a model has fewer than 10 [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) per [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), ask three questions [\[1, p. 423\]](#ref-vittinghoff2e):

- Are the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) much larger than in a model with fewer predictors?
- Do the [Wald](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) agree?
- Does a model with fewer predictors lead to the same conclusions?

If the answers show problems, make the criterion for staying in the model stricter, such as $p < 0.15$ or $p < 0.10$ in [backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) [\[1, p. 423\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 6.7 (A model with few events per predictor can still be stable)**
>
> A [time-to-event analysis](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) of the HERS cohort studied blood clots in the deep veins and lungs [\[1, p. 423\]](#ref-vittinghoff2e). There were 47 [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event), and the final model had 11 [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors):
>
> $$\frac{47 \text{ events}}{11 \text{ predictors}} \approx 4.3 \text{ events per predictor} \tag{6.21}$$
>
> That number is less than half of the 10 that the guideline asks for. The model was still stable:
>
> - The largest [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two of the predictors was 0.16.
> - Models with 5 predictors gave similar [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
> - The [Wald](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) agreed.

## 6.5 Alternatives to backward selection

The main alternatives to [backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) are [\[1, pp. 424–425\]](#ref-vittinghoff2e):

- **[Best subsets](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-best-subset-selection)**: screens all possible [subsets](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-subset) of [candidate predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) and selects the model that [minimizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) or [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) a summary measure (adjusted $R^2$, [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), or a cross-validated PE measure). Computationally intensive for large sets of predictors.

- **[Forward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-forward-selection)**: starts with the model that has only the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and adds predictors one at a time, each time the one that improves the model most. More prone to missing [negatively confounded](#def-negative-confounding) sets of variables (sets where no member appears important unless all are included), as in [Example 6.10](#exm-negative-confounding-forward).

- **[Stepwise selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-mixed-selection)**: augments forward selection by also allowing previously added variables to be removed. Like forward selection, it finds a negatively confounded set only if at least one member meets the inclusion criterion without the others.

- **Bivariate screening**: evaluates each candidate predictor in its own model. Either every predictor that meets the screening criterion goes into the final model, or the screening only shortens the list for one of the other methods. It finds a negatively confounded set only if every member meets the screening criterion alone.

Backward, forward, and stepwise selection each fit one [sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) of models, so they can miss a good model that is not in that sequence. Best subsets is less vulnerable to this problem. After any of the three, examine other plausible models too, and check whether another method leads to the same conclusions.

> **NOTE:**
>
> **Definition 6.3 (Negative confounding)**
>
> Let $\gamma_{x}$ be the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ in a model without a second predictor $Z$. Let $\beta_{x}$ be the slope of $X$ in the model with $Z$. **Negative confounding** of $X$ by $Z$ means that the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\gamma_{x}$ without $Z$ is closer to 0:
>
> $$\mathopen{}\left|\gamma_{x}\right|\mathclose{} < \mathopen{}\left|\beta_{x}\right|\mathclose{}
> \tag{6.22}$$
>
> [\[1, p. 90\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 6.8 (Diabetes and diastolic blood pressure in HERS)**
>
> [Table 6.4](#tbl-negative-confounding-hers) has two [linear regression models](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for diastolic blood pressure in the HERS [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Only the second model includes systolic blood pressure.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_plain <- haven::zap_labels(rmb::hers)
> > fit_dbp_alone <- lm(DBP ~ diabetes, data = hers_plain)
> > fit_dbp_both <- lm(DBP ~ diabetes + SBP, data = hers_plain)
> > dbp_alone <- coef(fit_dbp_alone)
> > dbp_both <- coef(fit_dbp_both)
> > dbp_models <- list(
> >   "Without systolic pressure" = fit_dbp_alone,
> >   "With systolic pressure" = fit_dbp_both
> > )
> > dbp_slopes <- dbp_models |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "model") |>
> >   dplyr::filter(term == "diabetes") |>
> >   dplyr::mutate(p.value = format.pval(p.value, digits = 2, eps = 0.0001)) |>
> >   dplyr::select(model, estimate, std.error, p.value)
> > dbp_slope_columns <- c("Model", "Slope of diabetes", "Standard error", "p-value")
> > knitr::kable(dbp_slopes, digits = 2, col.names = dbp_slope_columns)
> > ```
> >
> > | Model                     | Slope of diabetes | Standard error | p-value |
> > |:--------------------------|------------------:|---------------:|:--------|
> > | Without systolic pressure |              0.08 |           0.42 | 0.84    |
> > | With systolic pressure    |             -1.65 |           0.36 | \<1e-04 |
> >
> > Table 6.4: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) diabetes (yes or no) in two models for diastolic blood pressure in mmHg.
>
> Without systolic pressure, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) diabetes is close to 0, and its [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is large. In the second model, compare two women with the same systolic pressure. The [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) diastolic pressure is 1.65 mmHg less for the woman with diabetes. Systolic pressure [negatively confounds](#def-negative-confounding) diabetes here.

> **NOTE:**
>
> *Remark 6.2* (Negative confounding has a second meaning in causal inference). Hernán and Robins [\[32, p. 96\]](#ref-hernan2020causal) name [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) by the direction of the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) instead. In their terms, [negative confounding](#def-negative-confounding) pulls the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect downwards, whatever the sign of the true effect. In [Definition 6.3](#def-negative-confounding), it pulls the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) toward 0.

> **NOTE:**
>
> **Theorem 6.4 (The slope without a second predictor is the adjusted slope plus a shift)** Let $X$ and $Z$ be two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, and let the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}$ be positive. Suppose that the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid X, Z\right]\mathclose{}}}$ of the outcome is linear in the two predictors:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X, Z\right]\mathclose{}}} = \beta_0 + \beta_{x} X+ \beta_z Z
> \tag{6.23}$$
>
> Then the [least squares slope](../chapters/causal-inference.llms.md#def-population-slope) $\gamma_{x}$ of $Y$ on $X$ alone is:
>
> $$\gamma_{x}
> = \beta_{x} + \beta_z \frac{{\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \tag{6.24}$$

> **NOTE:**
>
> *Proof*. First, find the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X, Z\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\ &= {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_{x} X+ \beta_z Z\right]\mathclose{}}
> \\ &\quad \text{(the model)}
> \\ &= \beta_0 + \beta_{x} {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \end{aligned}
> \tag{6.25}$$
>
> Next, find the mean of the product $XY$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[XY\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[XY \mid X, Z\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\ &= {\mathbb{E}\mathopen{}\left[X{{\mathbb{E}\mathopen{}\left[Y \mid X, Z\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(} X\text{ is constant given } X\text{ and } Z \text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[X\mathopen{}\left(\beta_0 + \beta_{x} X+ \beta_z Z\right)\mathclose{}\right]\mathclose{}}
> \\ &\quad \text{(the model)}
> \\ &= {\mathbb{E}\mathopen{}\left[\beta_0 X+ \beta_{x} X^2 + \beta_z XZ\right]\mathclose{}}
> \\ &\quad \text{(distribute } X\text{)}
> \\ &= \beta_0 {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} + \beta_{x} {\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \end{aligned}
> \tag{6.26}$$
>
> The [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) ${\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}$ combines [Equation 6.25](#eq-unadjusted-slope-mean) and [Equation 6.26](#eq-unadjusted-slope-product):
>
> $$\begin{aligned}
> &{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}
> \\ &= {\mathbb{E}\mathopen{}\left[XY\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> \\ &\quad \text{(alternative formula for covariance)}
> \\ &= \beta_0 {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} + \beta_{x} {\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}}
> \\ &\quad - {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} \mathopen{}\left(\beta_0 + \beta_{x} {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(substitute the two means)}
> \\ &= \beta_0 {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} + \beta_{x} {\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}}
> \\ &\quad - \beta_0 {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} - \beta_{x} {\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}^{2} - \beta_z {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}
> \\ &\quad \text{(distribute } {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} \text{)}
> \\ &= \beta_{x} {\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} + \beta_z {\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}}
> - \beta_{x} {\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}^{2} - \beta_z {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}
> \\ &\quad \text{(the terms in } \beta_0 \text{ add to 0)}
> \\ &= \beta_{x} {\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} - \beta_{x} {\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}^{2}
> + \beta_z {\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}} - \beta_z {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}
> \\ &\quad \text{(reorder)}
> \\ &= \beta_{x} \mathopen{}\left({\mathbb{E}\mathopen{}\left[X^2\right]\mathclose{}} - {\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}^{2}\right)\mathclose{}
> + \beta_z \mathopen{}\left({\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(factor out the coefficients)}
> \\ &= \beta_{x} {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}
> + \beta_z \mathopen{}\left({\mathbb{E}\mathopen{}\left[XZ\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} {\mathbb{E}\mathopen{}\left[Z\right]\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(simplified expression for variance)}
> \\ &= \beta_{x} {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + \beta_z {\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}
> \\ &\quad \text{(alternative formula for covariance)}
> \end{aligned}
> \tag{6.27}$$
>
> Finally, divide by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}$, which is positive:
>
> $$\begin{aligned}
> \gamma_{x}
> &= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(definition of the least squares slope)}
> \\ &= \frac{\beta_{x} {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + \beta_z {\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(substitute the covariance)}
> \\ &= \frac{\beta_{x} {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} + \frac{\beta_z {\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \beta_{x} + \beta_z \frac{{\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(divide by } {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} \text{ in the first term)}
> \end{aligned}
> \tag{6.28}$$
>
> The proof uses the [law of iterated expectations](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie), [linearity of expectation](https://morrison-lab.github.io/pds/expectation.html#thm-linearity-expectation), the [simplified expression for variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-variance), and the [alternative formula for covariance](https://morrison-lab.github.io/pds/covariance.html#thm-alt-cov).

> **NOTE:**
>
> **Example 6.9 (Two correlated predictors with opposite slopes)**
>
> Suppose that two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $Z$ each have [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 1, and that their [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is 0.9. Suppose also that their [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) in the model with both are 1 and $-1$. [Theorem 6.4](#thm-unadjusted-slope) gives the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $X$ alone:
>
> $$\begin{aligned}
> \gamma_{x}
> &= \beta_{x} + \beta_z \frac{{\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(slope without } Z \text{)}
> \\ &= 1 + (-1) \cdot \frac{0.9}{1}
> \\ &\quad \text{(substitute)}
> \\ &= 0.1
> \\ &\quad \text{(calculate)}
> \end{aligned}
> \tag{6.29}$$
>
> The same calculation with the two predictors exchanged gives the slope $-1 + 1 \cdot 0.9 = -0.1$ for $Z$ alone. Each predictor alone loses nine tenths of its slope.

> **NOTE:**
>
> **Corollary 6.3 (Negative confounding is a shift against the sign of the slope)** In the setting of [Theorem 6.4](#thm-unadjusted-slope), suppose that $Z$ [negatively confounds](#def-negative-confounding) $X$. Then the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_{x}$ and the shift $\beta_z {\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}} / {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}$ have opposite signs:
>
> $$\beta_{x} \cdot \beta_z \frac{{\operatorname{Cov}\mathopen{}\left(X, Z\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} < 0
> \tag{6.30}$$

> **NOTE:**
>
> *Proof*. Let $s$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the shift. The [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\gamma_{x}$ without $Z$ is $\beta_{x} + s$, according to [Theorem 6.4](#thm-unadjusted-slope). It is closer to 0 than $\beta_{x}$, so its [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) is smaller:
>
> $$\begin{aligned}
> {\mathopen{}\left(\beta_{x} + s\right)\mathclose{}}^{2} &< \beta_{x}^2
> \\ &\quad \text{(closer to 0)}
> \\ \beta_{x}^2 + 2 \beta_{x} s + s^2 &< \beta_{x}^2
> \\ &\quad \text{(expand the square)}
> \\ 2 \beta_{x} s + s^2 &< 0
> \\ &\quad \text{(subtract } \beta_{x}^2 \text{ from both sides)}
> \\ 2 \beta_{x} s &< - s^2
> \\ &\quad \text{(subtract } s^2 \text{ from both sides)}
> \\ \beta_{x} s &< - \frac{s^2}{2}
> \\ &\quad \text{(divide both sides by 2)}
> \end{aligned}
> \tag{6.31}$$
>
> The right side is at most 0, so the product $\beta_{x} s$ is negative. Two numbers with a negative product have opposite signs.

> **NOTE:**
>
> **Example 6.10 (Forward selection misses two predictors that matter together)**
>
> [Example 6.9](#exm-unadjusted-slope) has two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) with [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) 1 and $-1$ together, and 0.1 and $-0.1$ alone. Each slope and its shift have opposite signs, as [Corollary 6.3](#cor-negative-confounding-signs) says.
>
> [Table 6.5](#tbl-negative-confounding-forward) has the [fitted models](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) for a constructed [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of 100 people. The sample has exactly the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov), and the slopes of that example.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > x_cov <- c(x = 1, z = 0.9, y = 0.1)
> > z_cov <- c(x = 0.9, z = 1, y = -0.1)
> > y_cov <- c(x = 0.1, z = -0.1, y = 1.2)
> > pair_cov <- rbind(x = x_cov, z = z_cov, y = y_cov)
> > pair_means <- c(x = 0, z = 0, y = 0)
> > set.seed(1)
> > pair_sample <- MASS::mvrnorm(
> >   n = 100, mu = pair_means, Sigma = pair_cov, empirical = TRUE
> > ) |>
> >   tibble::as_tibble()
> > fit_first <- lm(y ~ x, data = pair_sample)
> > fit_second <- lm(y ~ z, data = pair_sample)
> > fit_pair <- lm(y ~ x + z, data = pair_sample)
> > pair_models <- list(
> >   "First predictor alone" = fit_first,
> >   "Second predictor alone" = fit_second,
> >   "Both predictors" = fit_pair
> > )
> > pair_slopes <- pair_models |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "model") |>
> >   dplyr::filter(term != "(Intercept)") |>
> >   dplyr::mutate(
> >     term = dplyr::recode(term, x = "First", z = "Second"),
> >     p.value = format.pval(p.value, digits = 1, eps = 0.0001)
> >   ) |>
> >   dplyr::select(model, term, estimate, p.value)
> > pair_columns <- c("Model", "Predictor", "Slope", "p-value")
> > knitr::kable(pair_slopes, digits = 2, col.names = pair_columns)
> > ```
> >
> > | Model                  | Predictor | Slope | p-value |
> > |:-----------------------|:----------|------:|:--------|
> > | First predictor alone  | First     |   0.1 | 0.4     |
> > | Second predictor alone | Second    |  -0.1 | 0.4     |
> > | Both predictors        | First     |   1.0 | \<1e-04 |
> > | Both predictors        | Second    |  -1.0 | \<1e-04 |
> >
> > Table 6.5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) of two [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) that matter together, in models with one or both of them.
>
> Forward selection starts with an empty model. Neither predictor alone has a small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value), so forward selection adds neither and stops. Backward selection starts with both predictors. Both p-values are small there, so backward selection keeps both.

> **NOTE:**
>
> Backward selection begins with the full set of candidates, so it is **less likely to miss [negatively confounded](#def-negative-confounding) sets** of variables — groups of variables that appear unimportant individually but are jointly important. Forward and stepwise selection will only include such sets if at least one member passes the inclusion criterion on its own [\[1, p. 424\]](#ref-vittinghoff2e).

## 6.6 Missing values in automated selection

Automated selection uses only the participants with a value for every [candidate predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[1, p. 424\]](#ref-vittinghoff2e). These [complete cases](../chapters/incomplete-data.llms.md#def-complete-case) can be far fewer than the participants the final model could use, and they can [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) from the others.

> **NOTE:**
>
> **Example 6.11 (Cholesterol and triglycerides, which selection drops, cost a third of the patients in the PBC study)**
>
> A study of primary biliary cholangitis (PBC) recorded when its patients died [\[33\]](#ref-dickson1989prognosis), and the `survival` package has its [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[15\]](#ref-therneau2026survival). We select [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) for a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of the time to death, starting from nine candidates. The cholesterol and triglyceride values were measured only in the patients who joined the study’s randomized trial:
>
> Show R code
>
> ``` downlit
> pbc_patients <- survival::pbc |>
>   dplyr::mutate(died = as.integer(status == 2))
> pbc_complete <- pbc_patients |>
>   tidyr::drop_na(
>     age, sex, edema, bili, albumin, protime, chol, trig, platelet
>   )
> n_all <- nrow(pbc_patients)
> n_complete <- nrow(pbc_complete)
> c(all = n_all, complete = n_complete)
> #>      all complete 
> #>      418      278
>
> candidates_fit <- survival::coxph(
>   survival::Surv(time, died) ~ age + sex + edema + log(bili) +
>     albumin + log(protime) + chol + trig + platelet,
>   data = pbc_complete
> )
> first_selection <- MASS::stepAIC(
>   candidates_fit,
>   direction = "backward",
>   trace = FALSE
> )
> first_selection$formula
> #> survival::Surv(time, died) ~ age + sex + edema + log(bili) + 
> #>     albumin + log(protime)
> ```
>
> [Backward selection](https://morrison-lab.github.io/lds/chapters/subset-selection.html#def-backward-selection) by [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) drops cholesterol, triglycerides, and platelets. The selected model does not use the variables with most of the missing values, so we can refit it with many more patients, and then repeat the selection:
>
> Show R code
>
> ``` downlit
> pbc_usable <- pbc_patients |>
>   tidyr::drop_na(age, sex, edema, bili, albumin, protime)
> refit <- update(first_selection, data = pbc_usable)
> second_selection <- MASS::stepAIC(
>   refit,
>   direction = "backward",
>   trace = FALSE
> )
> second_selection$formula
> #> survival::Surv(time, died) ~ age + edema + log(bili) + albumin + 
> #>     log(protime)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > pbc_fits <- list(
> >   "First selection" = first_selection,
> >   "Same model, refitted" = refit
> > )
> > pbc_sizes <- pbc_fits |>
> >   purrr::map(broom::glance) |>
> >   dplyr::bind_rows(.id = "model") |>
> >   dplyr::select(model, n, nevent)
> > pbc_sex <- pbc_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "model") |>
> >   dplyr::filter(term == "sexf") |>
> >   dplyr::select(model, estimate, std.error)
> > sex_ratio <- pbc_sex$estimate[[2]] / pbc_sex$estimate[[1]]
> > stopifnot(nrow(pbc_sex) == 2, sex_ratio > 0.45, sex_ratio < 0.6)
> >
> > missing_headings <- c(
> >   "Model",
> >   "Patients",
> >   "Deaths",
> >   "Coefficient of female sex",
> >   "Standard error"
> > )
> > missing_digits <- c(0, 0, 0, 2, 2)
> > pbc_sizes |>
> >   dplyr::left_join(pbc_sex, by = "model") |>
> >   knitr::kable(digits = missing_digits, col.names = missing_headings)
> > ```
> >
> > | Model | Patients | Deaths | Coefficient of female sex | Standard error |
> > |:---|---:|---:|---:|---:|
> > | First selection | 278 | 112 | -0.41 | 0.27 |
> > | Same model, refitted | 416 | 160 | -0.22 | 0.23 |
> >
> > Table 6.6: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of female sex in two fits of the selected [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for the PBC study. The first selection used the patients with a value for every one of the nine [candidate predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). The refitted model used the patients with a value for the six [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) that the first selection kept.
>
> [Table 6.6](#tbl-selection-missing-values) shows what the missing values changed. With the extra patients, the [estimated coefficient](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of female sex is about half as large, and the second selection drops it, although the first selection kept it.

## 6.7 Model selection complicates inference

When predictors are selected from the data, the [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) computed as if the model were pre-specified are no longer valid.

Specific problems include [\[1, pp. 425–426\]](#ref-vittinghoff2e):

- **Inflated type-I error**: searching over many models greatly increases the chance of at least one spurious finding (the [family-wise error rate](https://morrison-lab.github.io/sds/multiple-testing.html#def-fwer)).
- **Omitted and unneeded predictors**: in a small [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), selection often leaves out important predictors. In a large one, it often keeps unimportant ones.
- **Unstable choices**: a few [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can change which predictors are selected, especially when the predictors are highly [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation), as in [Example: Backward selection gives different models in different bootstrap samples](../chapters/automated-predictor-selection.llms.md#exm-backward-selection-instability).
- **[Testimation bias](#def-testimation-bias)**: selected predictors tend to have overstated estimated effects, because we select those that appear large by chance. The [definition of](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) this [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) and a proof of its direction come next.
- **Biased CIs**: confidence intervals are too narrow because they do not account for model uncertainty.

> **NOTE:**
>
> **Definition 6.4 (Testimation bias)**
>
> Let $\hat{\theta}$ be an [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) of $\theta$. Suppose that an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\theta}$ is reported only if it is greater than a chosen number $c$. A [hypothesis test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) that decides which [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) stay in a model is such a rule. The **testimation bias** is the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) among the reported estimates. It is their [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}}$ minus $\theta$:
>
> $${\operatorname{Bias}\mathopen{}\left(\hat{\theta}\mid\hat{\theta}> c\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}} - \theta
> \tag{6.32}$$
>
> [\[1, p. 426\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 6.12 (A coefficient that is one standard error above 0)**
>
> Suppose that the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\hat{\beta}_{x}$ has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal). Suppose also that the true value $\beta_{x}$ is [one standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) above 0. In units of the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE):
>
> $$\hat{\beta}_{x} \sim {\operatorname{N}\mathopen{}\left(1, 1\right)\mathclose{}}
> \tag{6.33}$$
>
> The [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) stays in the model only if $\hat{\beta}_{x}$ is greater than 1.96. Such an estimate is [significantly](https://morrison-lab.github.io/sds/inference.html#def-significance-level) greater than 0.
>
> Show R code
>
> ``` downlit
> mean_if_kept <- function(true_value, cutoff = qnorm(0.975)) {
>   weighted_density <- function(b) b * dnorm(b, mean = true_value)
>   numerator <- integrate(weighted_density, lower = cutoff, upper = Inf)
>   prob_kept <- pnorm(cutoff, mean = true_value, lower.tail = FALSE)
>   numerator$value / prob_kept
> }
> kept_one <- mean_if_kept(1)
> kept_one
> #> [1] 2.49316
> ```
>
> The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that pass this [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) have the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 2.49, although the true value is 1. The [testimation bias](#def-testimation-bias) is 1.49 standard errors. The reported coefficient is, on average, about 2.5 times the true one.

> **NOTE:**
>
> **Theorem 6.5 (Testimation bias is positive for an unbiased estimator)** Let $\hat{\theta}$ be an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) of $\theta$. Suppose that an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\theta}$ is reported only if it is greater than $c$. Suppose that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(\hat{\theta}> c\right)\mathclose{}}$ of a report is neither 0 nor 1. Then the [testimation bias](#def-testimation-bias) ${\operatorname{Bias}\mathopen{}\left(\hat{\theta}\mid\hat{\theta}> c\right)\mathclose{}}$ is positive:
>
> $${\operatorname{Bias}\mathopen{}\left(\hat{\theta}\mid\hat{\theta}> c\right)\mathclose{}} > 0
> \tag{6.34}$$

> **NOTE:**
>
> *Proof*. Let $\pi$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(\hat{\theta}> c\right)\mathclose{}}$ of a report.
>
> First, compare the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that are reported with those that are not. Every reported estimate is greater than $c$, so their [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) is greater than $c$ too. No other estimate is greater than $c$, so the mean of the others is at most $c$. Therefore the others have the smaller mean:
>
> $${{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}\le c\right]\mathclose{}}} < {{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}}
> \tag{6.35}$$
>
> Now split $\theta$ into these two [means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation):
>
> $$\begin{aligned}
> \theta
> &= {\mathbb{E}\mathopen{}\left[\hat{\theta}\right]\mathclose{}}
> \\ &\quad \text{(} \hat{\theta}\text{ is unbiased)}
> \\ &= \pi{{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}} + (1 - \pi) {{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}\le c\right]\mathclose{}}}
> \\ &\quad \text{(law of iterated expectations)}
> \\ &< \pi{{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}} + (1 - \pi) {{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}}
> \\ &\quad \text{(the others have the smaller mean, and } 1 - \pi\text{ is positive)}
> \\ &= \mathopen{}\left(\pi+ 1 - \pi\right)\mathclose{} {{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}}
> \\ &\quad \text{(factor out the mean)}
> \\ &= {{\mathbb{E}\mathopen{}\left[\hat{\theta} \mid\hat{\theta}> c\right]\mathclose{}}}
> \\ &\quad \text{(add the two weights)}
> \end{aligned}
> \tag{6.36}$$
>
> The second line of [Equation 6.36](#eq-prf-testimation-bias) uses the [law of iterated expectations](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie). The [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the reported estimates is therefore greater than $\theta$. The [testimation bias](#def-testimation-bias) is that mean minus $\theta$. It is positive.

> **NOTE:**
>
> **Example 6.13 (Testimation bias for weak and strong predictors)**
>
> [Table 6.7](#tbl-testimation-bias-size) repeats [Example 6.12](#exm-testimation-bias) for four true values of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > reported <- tibble::tibble(true_value = 1:4) |>
> >   dplyr::mutate(
> >     prob_kept = pnorm(1.96, mean = true_value, lower.tail = FALSE),
> >     mean_kept = purrr::map_dbl(true_value, mean_if_kept),
> >     bias = mean_kept - true_value,
> >     times_true = mean_kept / true_value
> >   )
> > stopifnot(reported$bias > 0)
> > bias_change <- diff(reported$bias)
> > stopifnot(bias_change < 0)
> > reported_columns <- c(
> >   "True value", "Probability of a report", "Mean if reported",
> >   "Bias", "Mean / true value"
> > )
> > reported_digits <- c(0, 3, 2, 2, 2)
> > knitr::kable(reported, digits = reported_digits, col.names = reported_columns)
> > ```
> >
> > | True value | Probability of a report | Mean if reported | Bias | Mean / true value |
> > |-----------:|------------------------:|-----------------:|-----:|------------------:|
> > |          1 |                   0.169 |             2.49 | 1.49 |              2.49 |
> > |          2 |                   0.516 |             2.77 | 0.77 |              1.39 |
> > |          3 |                   0.851 |             3.27 | 0.27 |              1.09 |
> > |          4 |                   0.979 |             4.05 | 0.05 |              1.01 |
> >
> > Table 6.7: [Testimation bias](#def-testimation-bias) of an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal). The estimate is reported only if it is greater than 1.96 [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE). All values except the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) and the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) are in standard errors.
>
> The [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the reported [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is greater than the true value in every [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row), as [Theorem 6.5](#thm-testimation-bias) says.
>
> The [testimation bias](#def-testimation-bias) is largest for the weakest [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). This predictor rarely passes the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests). Only an unusually large estimate gets it into the model [\[1, p. 426\]](#ref-vittinghoff2e).
>
> A strong predictor nearly always passes, so the test changes the mean of its reported estimates very little.

How much these issues matter depends on the inferential goal [\[1, p. 426\]](#ref-vittinghoff2e):

- **Prediction** (Goal 1): [Cross-validation](#def-kfold) of a PE measure protects against [overfitting](#def-overfitting) without relying on p-values, so inference is least affected.

- **Evaluating a primary predictor** (Goal 2): The primary predictor is included by default in all candidate models, so its estimate is relatively unaffected by selection. Post-selection inference is most problematic when the primary predictor is of borderline significance.

- **Identifying multiple predictors** (Goal 3): Selection most severely complicates inference here, since p-values for all retained predictors are of direct interest. Careful pre-specification, use of inclusive models, and the Allen–Cady procedure (see [Section 5.2](#sec-pred-sel-allen-cady)) reduce, but do not eliminate, this problem.

> **TIP:**
>
> When selection procedures are used:
>
> 1.  Report every one of the [candidate predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the model that includes them all [\[2, Sec. 3.2\]](#ref-heinze2018variable).
> 2.  Report the selection criterion and procedure used. Item 10b of the TRIPOD checklist asks for them [\[34\]](#ref-collins2015tripod).
> 3.  Interpret novel, weak, and borderline [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) findings with explicit caution [\[1, p. 426\]](#ref-vittinghoff2e).
> 4.  Fit other models with different [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), and report whether the main findings stay the same [\[2, Sec. 3.1.3\]](#ref-heinze2018variable).

# 7 Summary

Predictor selection is the process of choosing appropriate variables for inclusion in a multivariable regression model. The right approach depends on the **inferential goal**:

**For prediction** (Goal 1):

- Pre-specify well-motivated candidate predictors.
- Use [cross-validation](#def-kfold) of a target PE measure to select among models without [overfitting](#def-overfitting).
- [Shrinkage](https://morrison-lab.github.io/lds/chapters/bias-variance.html#def-regularization) methods ([LASSO](../chapters/automated-predictor-selection.llms.md#sec-pred-sel-lasso), ridge) are effective when there are many candidates.

**For evaluating a predictor of primary interest** (Goal 2):

- Use a DAG to identify [confounders](../chapters/causal-inference.llms.md#def-confounder), [mediators](../chapters/causal-inference.llms.md#def-mediator), and [colliders](../chapters/causal-inference.llms.md#def-collider).
- If you cannot draw a DAG, use the [modified disjunctive cause criterion](#def-modified-disjunctive-cause).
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
4.  **Describe the [bias–variance trade-off](https://morrison-lab.github.io/sds/model-validation.html#def-bias-variance-tradeoff)** and explain why cross-validation provides a less optimistic estimate of PE than naive within-sample measures.
5.  **Identify and handle [collinearity](#def-collinearity)**, including using the VIF and understanding its implications for different inferential goals.
6.  **Articulate how [model selection](https://morrison-lab.github.io/sds/model-validation.html#def-model-selection) complicates inference** and describe best practices for reporting in each inferential context.

# Further reading

- [Lecture 14](https://artowen.su.domains/courses/305a-2627/lec14_causalinference.pdf) of [Art Owen](https://artowen.su.domains/)’s [Stanford STATS 305A notes](https://artowen.su.domains/courses/305a-2627/) covers [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) with an [instrumental variable](#def-instrumental-variable), including two-stage [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) and weak instruments. It also covers regression discontinuity designs.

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

Wikipedia contributors, “Youden’s J statistic — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Youden%27s_J_statistic>

\[13\]

Wikipedia contributors, “Receiver operating characteristic — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Receiver_operating_characteristic>

\[14\]

D. G. Kleinbaum and M. Klein, *Logistic regression: A self-learning text*, 3rd ed. Springer, 2010. Available: <https://link.springer.com/book/10.1007/978-1-4419-1742-3>

\[15\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[16\]

Wikipedia contributors, “Concordant pair — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Concordant_pair>

\[17\]

R. M. Mickey and S. Greenland, “The impact of confounder selection criteria on effect estimation,” *American Journal of Epidemiology*, vol. 129, no. 1, pp. 125–137, Jan. 1989, doi: [10.1093/oxfordjournals.aje.a115101](https://doi.org/10.1093/oxfordjournals.aje.a115101).

\[18\]

S. Greenland, “Modeling and variable selection in epidemiologic analysis,” *American Journal of Public Health*, vol. 79, no. 3, pp. 340–349, Mar. 1989, doi: [10.2105/AJPH.79.3.340](https://doi.org/10.2105/AJPH.79.3.340).

\[19\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[20\]

T. J. VanderWeele, “Principles of confounder selection,” *European Journal of Epidemiology*, vol. 34, no. 3, pp. 211–219, 2019, doi: [10.1007/s10654-019-00494-6](https://doi.org/10.1007/s10654-019-00494-6).

\[21\]

Wikipedia contributors, “Instrumental variable — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Instrumental_variable>

\[22\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[23\]

Wiktionary contributors, “Modified — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/modified>

\[24\]

Wiktionary contributors, “Disjunctive — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/disjunctive>

\[25\]

Wiktionary contributors, “Cause — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/cause>

\[26\]

Wiktionary contributors, “Criterion — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/criterion>

\[27\]

D. M. Allen and F. B. Cady, *Analyzing experimental data by regression*. Belmont, CA: Lifetime Learning Publications, 1982.

\[28\]

E. Vittinghoff *et al.*, “Risk factors and secondary prevention in women with heart disease: The Heart and Estrogen/progestin Replacement Study,” *Annals of Internal Medicine*, vol. 139, no. 4, pp. 274–281, 2003, doi: [10.7326/0003-4819-139-4-200308190-00006](https://doi.org/10.7326/0003-4819-139-4-200308190-00006).

\[29\]

Wikipedia contributors, “Variance inflation factor — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Variance_inflation_factor>

\[30\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[31\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[32\]

M. A. Hernán and J. M. Robins, *Causal inference: What if*. Chapman & Hall/CRC, 2020. Available: <https://www.hsph.harvard.edu/miguel-hernan/causal-inference-book/>

\[33\]

E. R. Dickson, P. M. Grambsch, T. R. Fleming, L. D. Fisher, and A. Langworthy, “Prognosis in primary biliary cirrhosis: Model for decision making,” *Hepatology*, vol. 10, no. 1, pp. 1–7, 1989, doi: [10.1002/hep.1840100102](https://doi.org/10.1002/hep.1840100102).

\[34\]

G. S. Collins, J. B. Reitsma, D. G. Altman, and K. G. M. Moons, “Transparent reporting of a multivariable prediction model for individual prognosis or diagnosis (TRIPOD): The TRIPOD statement,” *BMC Medicine*, vol. 13, p. 1, 2015, doi: [10.1186/s12916-014-0241-z](https://doi.org/10.1186/s12916-014-0241-z).

Back to top
