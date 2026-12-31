# Linear (Gaussian) Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-31: 20:18:46 (UTC)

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

------------------------------------------------------------------------

> **NOTE:**
>
> This content is adapted from:
>
> - Dobson and Barnett [\[1\]](#ref-dobson4e), Chapters 2-6
> - Dunn and Smyth [\[2\]](#ref-dunn2018generalized), Chapters 2-3
> - Vittinghoff et al. [\[3\]](#ref-vittinghoff2e), Chapter 4
>
> There are numerous textbooks specifically for linear regression, including:
>
> - Kutner et al. [\[4\]](#ref-kutner2005applied): used for UCLA Biostatistics MS level linear models class
> - Chatterjee and Hadi [\[5\]](#ref-chatterjee2015regression): used for Stanford MS-level linear models class
> - Seber and Lee [\[6\]](#ref-seber2012linear): used for UCLA Biostatistics PhD level linear models class and UC Davis STA 108.
> - Kleinbaum et al. [\[7\]](#ref-kleinbaum2014applied): same first author as Kleinbaum and Klein [\[8\]](#ref-kleinbaum2010logistic) and Kleinbaum and Klein [\[9\]](#ref-kleinbaum2012survival)
> - *Linear Models with R* [\[10\]](#ref-Faraway2025-io)
> - *Applied Linear Regression* by Sanford Weisberg [\[11\]](#ref-weisberg2005applied)
>
> For more recommendations, see the discussion on [Reddit](https://www.reddit.com/r/statistics/comments/qwgctl/q_books_on_applied_linear_modelsregression_for/).
>
> - see also <https://web.stanford.edu/class/stats191> [^1]
> - see also the course materials for UC Berkeley’s Stat 151A, *Linear Modeling*, taught by Gaston Sanchez: <https://github.com/gastonstat/stat151a>
> - see also the course materials for Duke’s STA 211, *The Mathematics of Regression* (Spring 2023, Yue Jiang), a theory course on linear models and [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm): <https://www2.stat.duke.edu/courses/Spring23/sta211.01/>

# 1 Overview

> **TIP:**
>
> Richard McElreath’s [*Geocentric Models*](https://www.youtube.com/watch?v=JX_UyidsQNg) (Statistical Rethinking 2026, Lecture A03) accompanies Chapter 4 of McElreath [\[12\]](#ref-statrethink2e), which introduces Gaussian linear regression. The lecture fits these models using Bayesian inference rather than the least-squares and [maximum likelihood estimation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) used in this chapter [\[13\]](#ref-mcelreath2026rethinking).

## 1.1 Why this course includes linear regression

- This course is about [*generalized linear models*](../chapters/Intro-to-GLMs.llms.md#def-glm) (for non-Gaussian outcomes)

- UC Davis STA 108 (“Applied Statistical Methods: Regression Analysis”) is a prerequisite for this course, so everyone here should have some understanding of linear regression already.

- We will review linear regression to:
- make sure everyone is caught up
- provide an epidemiological perspective on model interpretation.

## 1.2 Chapter overview

- [Chapter 2](#sec-understand-LMs): how to interpret [linear regression models](#def-lm-general-form)

- [Chapter 4](#sec-est-LMs): how to estimate linear [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model)

- [Assessing model fit](../chapters/linear-models-fit-and-selection.llms.md#sec-assess-LMs): how to tell if your model is insufficiently complex

- [Inference about Gaussian linear regression models](../chapters/linear-models-inference.llms.md#sec-infer-LMs): how to quantify uncertainty about our estimates and generate predictions

# 2 Understanding Gaussian Linear Regression Models

## 2.1 General form of a Gaussian linear regression model

> **NOTE:**
>
> **Definition 2.1 (Gaussian linear regression model, normal linear model)**
>
> A **Gaussian linear regression model** (also called a **normal linear model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) in which the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_1, \ldots, Y_{n}$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) given the [covariate vectors](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}$, and each outcome has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) whose [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu_i$ is the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)$ and whose [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ is the same for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [\[1, p. 58\]](#ref-dobson4e):
>
> $$\begin{aligned}
> Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i &\ \sim_{\perp\!\!\!\perp}\ \operatorname{N}(\mu_i, \sigma^2)
> \\
> \mu_i &= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)
> \end{aligned}
> \tag{2.1}$$

In [Equation 2.1](#eq-lm-general-form), the symbol $\ \sim_{\perp\!\!\!\perp}\$ stands for “[independent](https://morrison-lab.github.io/pds/independence.html#def-indpt)ly distributed as”.

The first line of [Equation 2.1](#eq-lm-general-form) is the [**random part**](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) of the model: it gives each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal).

The second line is the [**systematic part**](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor): it states how the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) depends on the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). In terms of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the mean is:

$$\begin{aligned}
\mu_i
&= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)
&& \text{(systematic part of the model)}
\\
&= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
&& \text{(linear predictor as a dot product)}
\\
&= \beta_0 + \beta_1 x_{i1} + \cdots + \beta_p x_{ip}
&& \text{(expand the dot product)}
\end{aligned}
\tag{2.2}$$

Here $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= (\beta_0, \beta_1, \ldots, \beta_p)$ is the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of coefficients, and $p$ is the number of covariates, not counting the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ starts with a 1 for the intercept term, so it has length $p+1$.

Terminology varies across texts:

- Dobson and Barnett [\[1, p. 36\]](#ref-dobson4e) describes a model as a [probability distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) and an equation for the mean, and calls the right-hand side of that equation the “[linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)”.
- Vittinghoff et al. [\[3, pp. 72–73\]](#ref-vittinghoff2e) use the names “systematic part” and “random part”.
- Dunn and Smyth [\[2, p. 11\]](#ref-dunn2018generalized) use the names “[random component](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution)” and “systematic component”.

> **NOTE:**
>
> **Example 2.1 (Birthweights of girls)** The Dobson `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, Example 2.2.2\]](#ref-dobson4e) hold the birthweights $y_i$ (in grams) and gestational ages $x_i$ (in weeks) of 12 girls.
>
> Show R code
>
> ``` downlit
> library(dplyr)
> library(ggplot2)
> girls <- dobson::birthweight |>
>   transmute(age = `girls gestational age`, weight = `girls weight`)
> girls_lm <- lm(weight ~ age, data = girls)
> girls_mean_38 <- coef(girls_lm)[[1]] + coef(girls_lm)[[2]] * 38
> ```
>
> A straight line [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to these data gives a model with $p = 1$ [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):
>
> - the [random part](#def-lm-general-form) is $Y_i | x_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{N}(\mu_i, 158^2)$;
> - the [systematic part](#def-lm-general-form) is $\mu_i = -2142 + 130.4 x_i$.
>
> At 38 weeks, the mean of this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is 2814 g. [Figure 2.1](#fig-lm-general-form) shows the distribution at three gestational ages: the mean changes with age, and the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) does not.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tidyr::expand_grid(age = c(36, 38, 40), weight = seq(2000, 3650, by = 5)) |>
> >   mutate(
> >     density = dnorm(
> >       weight,
> >       mean = coef(girls_lm)[[1]] + coef(girls_lm)[[2]] * age,
> >       sd = sigma(girls_lm)
> >     )
> >   ) |>
> >   ggplot(aes(
> >     x = weight,
> >     y = density,
> >     colour = factor(age),
> >     linetype = factor(age)
> >   )) +
> >   geom_line(linewidth = 1) +
> >   labs(
> >     x = "Birthweight (grams)",
> >     y = "Probability density",
> >     colour = "Gestational age (weeks)",
> >     linetype = "Gestational age (weeks)"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three bell-shaped density curves of birthweight, for girls born at 36, 38 and 40 weeks. The curves have the same width and height, and their peaks lie at about 2,550, 2,810 and 3,070 grams.](Linear-models-overview_files/figure-revealjs/lm-general-form-plot-1.png)](Linear-models-overview_files/figure-revealjs/lm-general-form-plot-1.png "Figure 2.1: Birthweight distributions of girls at three gestational ages, according to the fitted model")
> >
> > Figure 2.1: Birthweight [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of girls at three gestational ages, according to the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model)

------------------------------------------------------------------------

## 2.2 Motivating example: birthweights and gestational age

Suppose we want to learn about the distributions of birthweights (*outcome* $Y$) for (human) babies born at different gestational ages (*covariate* $A$) and with different chromosomal sexes (*covariate* $S$) (Dobson and Barnett [\[1\]](#ref-dobson4e) Example 2.2.2).

## 2.3 Dobson `birthweight` data

### 2.3.1 Data as table

[Table 2.1](#tbl-birthweight-data1) has separate [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) for boys and girls.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(dobson)
> data("birthweight", package = "dobson")
> birthweight
> ```
>
> Table 2.1: Gestational ages (weeks) and birthweights (grams) in the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, Sec. 2.2.2\]](#ref-dobson4e)

### 2.3.2 Reshape data for graphing

[Table 2.2](#tbl-birthweight-data2) has one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each baby.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(tidyverse)
> name_parts <- c("sex", ".value")
> bw <-
>   birthweight |>
>   pivot_longer(
>     cols = everything(),
>     names_to = name_parts,
>     names_sep = "s "
>   ) |>
>   rename(age = `gestational age`) |>
>   mutate(
>     id = row_number(),
>     sex = sex |>
>       case_match(
>         "boy" ~ "male",
>         "girl" ~ "female"
>       ) |>
>       factor(levels = c("female", "male")),
>     male = sex == "male",
>     female = sex == "female"
>   )
>
> bw
> ```
>
> Table 2.2: The `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, Sec. 2.2.2\]](#ref-dobson4e), reshaped

### 2.3.3 Data as graph

In [Figure 2.2](#fig-plot-birthweight1), birthweight tends to increase with gestational age for both females and males.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot1 <-
>   bw |>
>   ggplot() +
>   aes(
>     x = age,
>     y = weight,
>     shape = sex,
>     col = sex
>   ) +
>   xlab("Gestational age (weeks)") +
>   ylab("Birthweight (grams)") +
>   theme(legend.position = "bottom") +
>   geom_point(alpha = .7)
> plot1 + facet_wrap(~sex)
> ```
>
> [![Two scatter plots of birthweight against gestational age, for 12 females and 12 males. Birthweights increase from about 2400 to 3300 grams between 36 and 42 weeks for females, and from about 2600 to 3500 grams between 35 and 41 weeks for males.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-4-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-4-1.png "Figure 2.2: Birthweight against gestational age, by sex, in the birthweight data (@dobson4e Example 2.2.2)")
>
> Figure 2.2: Birthweight against gestational age, by sex, in the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) (Dobson and Barnett [\[1\]](#ref-dobson4e) Example 2.2.2)

------------------------------------------------------------------------

### 2.3.4 Data notation

Let’s define some notation to represent this data:

- $Y$: birthweight (measured in grams)
- $S$: chromosomal sex: “male” (XY) or “female” (XX)
- $M$: [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for $S$ = “male”[^2]
  - $M = 0$ if $S$ = “female”
  - $M = 1$ if $S$ = “male”
- $F$: indicator variable for $S$ = “female”[^3]
  - $F = 1$ if $S$ = “female”
  - $F = 0$ if $S$ = “male”
- $A$: estimated gestational age at birth (measured in weeks).

Female is the **[reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level)** for the [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $S$ (chromosomal sex) and corresponding indicator variable $M$ . The choice of a reference level is arbitrary and does not limit what we can do with the resulting model; it only makes it more computationally convenient to make inferences about comparisons involving that reference group.

$M$ and $F$ are called **[dummy variables](https://morrison-lab.github.io/sds/data.html#def-dummy-variable)**; together, they are a numeric representation of the categorical variable $S$. Dummy variables with values 0 and 1 are also called **indicator variables**. There are other ways to construct dummy variables, such as using the values -1 and 1 (see Dobson and Barnett [\[1\]](#ref-dobson4e) §2.4 for details).

## 2.4 Parallel lines regression

c.f. Dunn and Smyth [\[2\]](#ref-dunn2018generalized) [§2.10.3](https://link.springer.com/chapter/10.1007/978-1-4419-0118-7_2#Sec31).

We don’t have enough data to model the distribution of birth weight separately for each combination of gestational age and sex, so let’s instead consider a (relatively) simple model for how that distribution varies with gestational age and sex:

$$\begin{aligned}
Y_i \mid M_i, A_i &\ \sim_{\perp\!\!\!\perp}\ \operatorname{N}(\mu(M_i, A_i), \sigma^2)
\\
\mu(m,a) &= \beta_0 + \beta_M m + \beta_A a
\end{aligned}
\tag{2.3}$$

[Table 2.3](#tbl-lm-parallel) shows the parameter estimates from R. [Figure 2.3](#fig-parallel-fit1) shows the estimated model, superimposed on the data.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm1 <- lm(
>   formula = weight ~ sex + age,
>   data = bw
> )
>
> library(parameters)
> bw_lm1 |>
>   parameters::parameters() |>
>   parameters::print_md(
>     include_reference = include_reference_lines,
>     select = "{estimate}"
>   )
> ```
>
> | Parameter   | Coefficient |
> |:------------|:-----------:|
> | (Intercept) |  -1773.32   |
> | sex (male)  |   163.04    |
> | age         |   120.89    |
>
> Table 2.3: Regression parameter estimates for [Model 2.3](#eq-lm-parallel) of `birthweight` data

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw <-
>   bw |>
>   mutate(`E[Y|X=x]` = fitted(bw_lm1)) |>
>   arrange(sex, age)
>
> plot2 <-
>   plot1 %+% bw +
>   geom_line(aes(y = `E[Y|X=x]`))
>
> print(plot2)
> ```
>
> [![](Linear-models-overview_files/figure-revealjs/unnamed-chunk-6-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-6-1.png "Figure 2.3: Graph of Model 2.3 for birthweight data")
>
> Figure 2.3: Graph of [Model 2.3](#eq-lm-parallel) for `birthweight` data

------------------------------------------------------------------------

### 2.4.1 Model assumptions and predictions

To learn what this model is assuming, let’s plug in a few values.

> **NOTE:**
>
> **Exercise 2.1 (Mean birthweight of females at 36 weeks)** [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean birthweight of females born at 36 weeks from the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 2.3](#tbl-lm-parallel).

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Estimating the mean birthweight of females at 36 weeks). [Table 2.3](#tbl-lm-parallel) gives the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> Show R code
>
> ``` downlit
> pred_female <- coef(bw_lm1)[["(Intercept)"]] + coef(bw_lm1)[["age"]] * 36
> pred_female
> #> [1] 2578.87
>
> # or, with the built-in function:
> new_female <- tibble(sex = "female", age = 36)
> predict(bw_lm1, newdata = new_female)
> #>       1 
> #> 2578.87
> ```
>
> $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(0, 36\right)\mathclose{}}
> &= \hat{\beta}_0 + \hat{\beta}_M \cdot 0 + \hat{\beta}_A \cdot 36
> && \text{(female)}
> \\
> &= -1773.321839 + 163.039303 \cdot 0 + 120.894327 \cdot 36
> && \text{(estimates)}
> \\
> &= 2578.873934
> \end{aligned}
> \tag{2.4}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweight is 2579 grams.

> **NOTE:**
>
> **Exercise 2.2 (Mean birthweight of males at 36 weeks)** [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean birthweight of males born at 36 weeks from the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 2.3](#tbl-lm-parallel).

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Estimating the mean birthweight of males at 36 weeks). [Table 2.3](#tbl-lm-parallel) gives the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> Show R code
>
> ``` downlit
> pred_male <-
>   coef(bw_lm1)[["(Intercept)"]] +
>   coef(bw_lm1)[["sexmale"]] +
>   coef(bw_lm1)[["age"]] * 36
> pred_male
> #> [1] 2741.91
> ```
>
> $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(1, 36\right)\mathclose{}}
> &= \hat{\beta}_0 + \hat{\beta}_M \cdot 1 + \hat{\beta}_A \cdot 36
> && \text{(male)}
> \\
> &= -1773.321839 + 163.039303 \cdot 1 + 120.894327 \cdot 36
> && \text{(estimates)}
> \\
> &= 2741.913237
> \end{aligned}
> \tag{2.5}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweight is 2742 grams.

> **NOTE:**
>
> **Exercise 2.3** What’s the difference in mean birthweights between males born at 36 weeks and females born at 36 weeks?

Show R code

``` downlit
coef(bw_lm1)
#> (Intercept)     sexmale         age 
#>   -1773.322     163.039     120.894
```

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Comparing the mean birthweights of males and females at 36 weeks). Subtract the two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(1, 36\right)\mathclose{}} - {\hat{\mu}\mathopen{}\left(0, 36\right)\mathclose{}}
> &= 2741.913237 - 2578.873934
> \\
> &= 163.039303
> \end{aligned}
> \tag{2.6}$$
>
> The [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) give the same answer without the two means:
>
> $$\begin{aligned}
> & {\hat{\mu}\mathopen{}\left(1, 36\right)\mathclose{}} - {\hat{\mu}\mathopen{}\left(0, 36\right)\mathclose{}}
> \\
> &= \mathopen{}\left(\hat{\beta}_0 + \hat{\beta}_M \cdot 1 + \hat{\beta}_A \cdot 36\right)\mathclose{} - \mathopen{}\left(\hat{\beta}_0 + \hat{\beta}_M \cdot 0 + \hat{\beta}_A \cdot 36\right)\mathclose{}
> \\ &\quad \text{(substitute)}
> \\
> &= \hat{\beta}_0 - \hat{\beta}_0 + \hat{\beta}_M \cdot 1 - \hat{\beta}_M \cdot 0 + \hat{\beta}_A \cdot 36 - \hat{\beta}_A \cdot 36
> \\ &\quad \text{(regroup)}
> \\
> &= \hat{\beta}_M \cdot 1 - \hat{\beta}_M \cdot 0
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= \hat{\beta}_M
> \\ &\quad \text{(multiply)}
> \\
> &= 163.039303
> \\ &\quad \text{(estimate)}
> \end{aligned}
> \tag{2.7}$$

Age cancels out in this difference. In other words, according to this model, the difference between females and males with the same gestational age is the same for every age.

This characteristic is an assumption of the model specified by [Equation 2.3](#eq-lm-parallel). It’s hardwired into the parametric model structure, even before we estimated values for those parameters.

------------------------------------------------------------------------

### 2.4.2 Coefficient Interpretation

Recall [Model 2.3](#eq-lm-parallel):

$${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}} = \mu(m,a) = \beta_0 + \beta_M m + \beta_A a  \tag{2.8}$$

> **NOTE:**
>
> **Exercise 2.4** [Model 2.3](#eq-lm-parallel) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight $\mu(m,a)$ of babies with sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($m = 1$ for males) and gestational age $a$ weeks.
>
> Interpret the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_A$.

> **NOTE:**
>
> *Solution 2.1* (The age coefficient is the slope of mean birthweight over gestational age). $\beta_A$ is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight with respect to gestational age, among babies of the same sex.
>
> For either value of $m$:
>
> $$\begin{aligned}
> \frac{\partial}{\partial a}\mu(m,a)
> &= \frac{\partial}{\partial a}\mathopen{}\left(\beta_0 + \beta_M \cdot m + {{\color{red}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(the model)}
> \\
> &= \frac{\partial}{\partial a}\beta_0 + \frac{\partial}{\partial a}\mathopen{}\left(\beta_M \cdot m\right)\mathclose{} + \frac{\partial}{\partial a}\mathopen{}\left({{\color{red}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(linearity)}
> \\
> &= 0 + 0 + {{\color{red}{\beta_A}}}
> \\ &\quad \text{(differentiate each term)}
> \\
> &= {{\color{red}{\beta_A}}}
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.9}$$
>
> This [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) does not depend on $m$. Males and females have the same slope, so their lines are parallel.
>
> The slope among males is:
>
> $$\frac{\partial}{\partial a}\mu(1,a) = {{\color{red}{\beta_A}}}
> \tag{2.10}$$
>
> The slope among females is:
>
> $$\frac{\partial}{\partial a}\mu(0,a) = {{\color{red}{\beta_A}}}
> \tag{2.11}$$
>
> The same slope is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in mean birthweight between babies of the same sex one week apart in gestational age:
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_M \cdot m + {{\color{red}{\beta_A}}} \cdot (a+1)\right)\mathclose{}
> - \mathopen{}\left(\beta_0 + \beta_M \cdot m + {{\color{red}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(substitute into the model)}
> \\
> &= {{\color{red}{\beta_A}}} \cdot (a+1) - {{\color{red}{\beta_A}}} \cdot a
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= {{\color{red}{\beta_A}}} \cdot \mathopen{}\left((a+1) - a\right)\mathclose{}
> \\ &\quad \text{(factor out } \beta_A \text{)}
> \\
> &= {{\color{red}{\beta_A}}}
> \\ &\quad \text{(simplify } (a+1) - a = 1 \text{)}
> \end{aligned}
> \tag{2.12}$$
>
> Both versions give $\beta_A$:
>
> $$\begin{aligned}
> {{\color{red}{\beta_A}}}
> &= \frac{\partial}{\partial a}\mu(m,a)
> \\ &\quad \text{(slope)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}}
> \\ &\quad \text{(one-week difference)}
> \end{aligned}
> \tag{2.13}$$

Exchangeability and consistency have not been assessed; so we are not discussing potential outcomes (causality), only observed outcomes.

> **NOTE:**
>
> **Exercise 2.5** [Model 2.3](#eq-lm-parallel) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight $\mu(m,a)$ of babies with sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($m = 1$ for males) and gestational age $a$ weeks.
>
> Interpret the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_M$.

> **NOTE:**
>
> *Solution 2.2* (The male coefficient is the sex difference at any one gestational age). $\beta_M$ is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight between males and females with the same gestational age.
>
> The model defines the mean only for the two values that the sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) can take:
>
> $$\mu(m,a) =
> \begin{cases}
> \beta_0 + \beta_M \cdot m + \beta_A \cdot a, & \text{if } m \in {\mathopen{}\left\{0,1\right\}\mathclose{}}
> \\
> \text{undefined}, & \text{if } m \notin {\mathopen{}\left\{0,1\right\}\mathclose{}}
> \end{cases}
> \tag{2.14}$$
>
> The mean has no [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) with respect to $m$, so $\beta_M$ is a difference and not a [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).
>
> For males at gestational age $a$ weeks:
>
> $$\begin{aligned}
> \mu(1,a)
> &= \beta_0 + {{\color{red}{\beta_M}}} \cdot 1 + \beta_A \cdot a
> && \text{(substitute into the model)}
> \\
> &= \beta_0 + {{\color{red}{\beta_M}}} + \beta_A \cdot a
> && \text{(multiply by 1)}
> \end{aligned}
> \tag{2.15}$$
>
> For females at gestational age $a$ weeks:
>
> $$\begin{aligned}
> \mu(0,a)
> &= \beta_0 + {{\color{red}{\beta_M}}} \cdot 0 + \beta_A \cdot a
> && \text{(substitute into the model)}
> \\
> &= \beta_0 + \beta_A \cdot a
> && \text{(drop the zero)}
> \end{aligned}
> \tag{2.16}$$
>
> Subtract:
>
> $$\begin{aligned}
> \mu(1,a) - \mu(0,a)
> &= \mathopen{}\left(\beta_0 + {{\color{red}{\beta_M}}} + \beta_A \cdot a\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_A \cdot a\right)\mathclose{}
> \\ &\quad \text{(substitute both means)}
> \\
> &= {{\color{red}{\beta_M}}}
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{2.17}$$
>
> In terms of the birthweights themselves:
>
> $${{\color{red}{\beta_M}}} = {{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}
> \tag{2.18}$$

> **NOTE:**
>
> **Exercise 2.6** [Model 2.3](#eq-lm-parallel) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight $\mu(m,a)$ of babies with sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($m = 1$ for males) and gestational age $a$ weeks.
>
> Interpret the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_0$.

> **NOTE:**
>
> *Solution 2.3* (The intercept term is the mean birthweight of females at gestational age 0). $\beta_0$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight of females with gestational age 0 weeks:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid M = 0, A = 0\right]\mathclose{}}}
> &= \mu(0,0)
> \\ &\quad \text{(definition of } \mu(m,a) \text{)}
> \\
> &= {{\color{red}{\beta_0}}} + \beta_M \cdot 0 + \beta_A \cdot 0
> \\ &\quad \text{(substitute into the model)}
> \\
> &= {{\color{red}{\beta_0}}}
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.19}$$

## 2.5 Interactions

What if we don’t like that parallel lines assumption?

Then we need to allow an “interaction” ([definition](../chapters/Intro-to-GLMs.llms.md#def-interaction)) between age $A$ and sex $S$:

$${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}} = \beta_0 + \beta_A a+ \beta_M m + \beta_{AM} (a \cdot m) \tag{2.20}$$

Now, the [slope of](#def-coef-interp-procedure) mean birthweight ${{\mathbb{E}\mathopen{}\left[Y \mid M, A\right]\mathclose{}}}$ with respect to gestational age $A$ depends on sex, through the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $M$ for male.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm2 <- lm(weight ~ sex + age + sex:age, data = bw)
> bw_lm2 |>
>   parameters::parameters() |>
>   parameters::print_md(
>     include_reference = include_reference_lines,
>     select = "{estimate}"
>   )
> ```
>
> | Parameter        | Coefficient |
> |:-----------------|:-----------:|
> | (Intercept)      |  -2141.67   |
> | sex (male)       |   872.99    |
> | age              |   130.40    |
> | sex (male) × age |   -18.42    |
>
> Table 2.4: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw <-
>   bw |>
>   mutate(predlm2 = predict(bw_lm2)) |>
>   arrange(sex, age)
>
> plot1_interact <-
>   plot1 %+%
>   bw +
>   geom_line(aes(y = predlm2))
>
> plot1_interact
> ```
>
> [![Scatter plot of birthweight against gestational age with one fitted line for each sex. The line for males is higher at every age shown, by about 210 grams at 36 weeks and about 140 grams at 40 weeks, because the line for females is steeper.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-9-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-9-1.png "Figure 2.4: Birthweight model with an interaction between sex and gestational age")
>
> Figure 2.4: Birthweight model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age

[Table 2.4](#tbl-bw-model-coefs-interact) shows the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate). The lines in [Figure 2.4](#fig-bw-interaction) aren’t parallel.

------------------------------------------------------------------------

Here’s another way we could rewrite this model (by collecting terms involving $M$):

$${{\mathbb{E}\mathopen{}\left[Y \mid M, A\right]\mathclose{}}} = \beta_0 + \beta_M M+ (\beta_A + \beta_{AM} M) A
\tag{2.21}$$

If you want to understand a coefficient in a model with interactions, collect terms for the corresponding variable, and you will see which other covariates interact with the variable whose coefficient you are interested in. In this case, the association between $A$ (age) varies between males and females (that is, by sex $S$). [^4] So the slope of $Y$ with respect to $A$ depends on the value of $M$. According to this model, there is no such thing as “*the* slope of birthweight with respect to age”. There are two slopes, one for each sex. We can only talk about “the slope of birthweight with respect to age among males” and “the slope of birthweight with respect to age among females”. Then: each non-interaction slope coefficient is the difference in means per unit difference in its corresponding variable, when all interacting variables are set to 0.

> **NOTE:**
>
> *Remark 2.1* (Interactions and the number of subgroups). If every subgroup has its own line, then each line is estimated from less data: the more subgroups we compare, the fewer observations each one has. When there are too many subgroups, we restrict how they may differ. The parallel-lines model without an interaction ([Equation 2.20](#eq-BW-lm-interact) with $\beta_{AM} = 0$) is one such restriction: the subgroups share one slope, and only their intercepts differ. Adding the interaction term relaxes the restriction, so that the slopes can also differ.
>
> This relaxation is symmetric. If the slope of birthweight with respect to age differs by sex, then the difference in mean birthweight between the sexes differs by age, which is visible in [Figure 2.4](#fig-bw-interaction) as vertical gaps that are narrower at some ages than at others.
>
> The same idea applies to two numeric covariates. The slope of the outcome with respect to one numeric covariate $A$ may depend on the value of another numeric covariate $Z$. Then each value of $Z$ defines its own subgroup and its own slope, so there are as many subgroups as there are distinct values of $Z$, and most of them contain no observations at all. To make progress, we have to assume a restrictive shape for how the slope changes with $Z$; a product term $\beta_{AZ}\, a \cdot z$ assumes that the slope changes linearly with $Z$.

To learn what this model is assuming, let’s plug in a few values.

> **NOTE:**
>
> **Exercise 2.7 (Mean birthweight of females in the interaction model)** [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean birthweight of females born at 36 weeks from the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 2.4](#tbl-bw-model-coefs-interact).

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Estimating the mean birthweight of females from the interaction model). [Table 2.4](#tbl-bw-model-coefs-interact) gives the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> Show R code
>
> ``` downlit
> pred_female <- coef(bw_lm2)[["(Intercept)"]] + coef(bw_lm2)[["age"]] * 36
> pred_female
> #> [1] 2552.73
> ```
>
> $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(0, 36\right)\mathclose{}}
> &= \hat{\beta}_0 + \hat{\beta}_M \cdot 0 + \hat{\beta}_A \cdot 36 + \hat{\beta}_{AM} \cdot \mathopen{}\left(36 \cdot 0\right)\mathclose{}
> && \text{(female)}
> \\
> &= \hat{\beta}_0 + \hat{\beta}_A \cdot 36
> && \text{(drop the zero terms)}
> \\
> &= 2552.733333
> && \text{(estimates)}
> \end{aligned}
> \tag{2.22}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweight is 2553 grams.

> **NOTE:**
>
> **Exercise 2.8 (Mean birthweight of males in the interaction model)** [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean birthweight of males born at 36 weeks from the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 2.4](#tbl-bw-model-coefs-interact).

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Estimating the mean birthweight of males from the interaction model). [Table 2.4](#tbl-bw-model-coefs-interact) gives the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> Show R code
>
> ``` downlit
> pred_male <-
>   coef(bw_lm2)[["(Intercept)"]] +
>   coef(bw_lm2)[["sexmale"]] +
>   coef(bw_lm2)[["age"]] * 36 +
>   coef(bw_lm2)[["sexmale:age"]] * 36
> pred_male
> #> [1] 2762.71
> ```
>
> $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(1, 36\right)\mathclose{}}
> &= \hat{\beta}_0 + \hat{\beta}_M \cdot 1 + \hat{\beta}_A \cdot 36 + \hat{\beta}_{AM} \cdot \mathopen{}\left(36 \cdot 1\right)\mathclose{}
> && \text{(male)}
> \\
> &= \hat{\beta}_0 + \hat{\beta}_M + \hat{\beta}_A \cdot 36 + \hat{\beta}_{AM} \cdot 36
> && \text{(multiply by 1)}
> \\
> &= 2762.706897
> && \text{(estimates)}
> \end{aligned}
> \tag{2.23}$$
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweight is 2763 grams.

> **NOTE:**
>
> **Exercise 2.9** What’s the difference in mean birthweights between males born at 36 weeks and females born at 36 weeks?

------------------------------------------------------------------------

> **NOTE:**
>
> *Solution* (Comparing males and females at 36 weeks with the interaction model). Subtract the two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> & {\hat{\mu}\mathopen{}\left(1, 36\right)\mathclose{}} - {\hat{\mu}\mathopen{}\left(0, 36\right)\mathclose{}}
> \\
> &= \mathopen{}\left(\hat{\beta}_0 + \hat{\beta}_M + \hat{\beta}_A \cdot 36 + \hat{\beta}_{AM} \cdot 36\right)\mathclose{} - \mathopen{}\left(\hat{\beta}_0 + \hat{\beta}_A \cdot 36\right)\mathclose{}
> \\ &\quad \text{(substitute)}
> \\
> &= \hat{\beta}_0 - \hat{\beta}_0 + \hat{\beta}_A \cdot 36 - \hat{\beta}_A \cdot 36 + \hat{\beta}_M + \hat{\beta}_{AM} \cdot 36
> \\ &\quad \text{(regroup)}
> \\
> &= \hat{\beta}_M + \hat{\beta}_{AM} \cdot 36
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= 209.973563
> \\ &\quad \text{(estimates)}
> \end{aligned}
> \tag{2.24}$$

Note that age now does show up in the difference: in other words, according to this model, the difference in mean birthweights between females and males with the same gestational age can vary by gestational age.

That’s how the lines in the graph ended up non-parallel.

------------------------------------------------------------------------

### 2.5.1 Coefficient Interpretation

> **NOTE:**
>
> **Exercise 2.10** [Model 2.20](#eq-BW-lm-interact) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight $\mu(m,a)$ of babies with sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($m = 1$ for males) and gestational age $a$ weeks.
>
> Interpret the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_M$.

> **NOTE:**
>
> *Solution 2.4* (The male coefficient is the sex difference at gestational age 0). $\beta_M$ is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight between males with gestational age 0 weeks and females with gestational age 0 weeks.
>
> For males with gestational age 0 weeks:
>
> $$\begin{aligned}
> \mu(1,0)
> &= {{\mathbb{E}\mathopen{}\left[Y \mid M = 1, A = 0\right]\mathclose{}}}
> \\ &\quad \text{(definition of } \mu(m,a) \text{)}
> \\
> &= \beta_0 + {{\color{red}{\beta_M}}} \cdot 1 + \beta_A \cdot 0 + \beta_{AM} \cdot 1 \cdot 0
> \\ &\quad \text{(substitute into the model)}
> \\
> &= \beta_0 + {{\color{red}{\beta_M}}}
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.25}$$
>
> For females with gestational age 0 weeks:
>
> $$\begin{aligned}
> \mu(0,0)
> &= {{\mathbb{E}\mathopen{}\left[Y \mid M = 0, A = 0\right]\mathclose{}}}
> \\ &\quad \text{(definition of } \mu(m,a) \text{)}
> \\
> &= \beta_0 + {{\color{red}{\beta_M}}} \cdot 0 + \beta_A \cdot 0 + \beta_{AM} \cdot 0 \cdot 0
> \\ &\quad \text{(substitute into the model)}
> \\
> &= \beta_0
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.26}$$
>
> Subtract:
>
> $$\begin{aligned}
> \mu(1,0) - \mu(0,0)
> &= \mathopen{}\left(\beta_0 + {{\color{red}{\beta_M}}}\right)\mathclose{} - \beta_0
> && \text{(substitute both means)}
> \\
> &= {{\color{red}{\beta_M}}}
> && \text{(} \beta_0 - \beta_0 = 0 \text{)}
> \end{aligned}
> \tag{2.27}$$

> **NOTE:**
>
> **Exercise 2.11** [Model 2.20](#eq-BW-lm-interact) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight $\mu(m,a)$ of babies with sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($m = 1$ for males) and gestational age $a$ weeks.
>
> Interpret the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{AM}$.

> **NOTE:**
>
> *Solution 2.5* (The interaction coefficient is the difference between two slopes). $\beta_{AM}$ is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between males and females in the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight with respect to gestational age.
>
> The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) among males is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial a}\mu(1,a)
> &= \frac{\partial}{\partial a}\mathopen{}\left(\beta_0 + \beta_M \cdot 1 + {{\color{teal}{\beta_A}}} \cdot a + {{\color{red}{\beta_{AM}}}} \cdot 1 \cdot a\right)\mathclose{}
> \\ &\quad \text{(the model)}
> \\
> &= \frac{\partial}{\partial a}\beta_0 + \frac{\partial}{\partial a}\mathopen{}\left(\beta_M \cdot 1\right)\mathclose{} + \frac{\partial}{\partial a}\mathopen{}\left({{\color{teal}{\beta_A}}} \cdot a\right)\mathclose{} + \frac{\partial}{\partial a}\mathopen{}\left({{\color{red}{\beta_{AM}}}} \cdot 1 \cdot a\right)\mathclose{}
> \\ &\quad \text{(linearity)}
> \\
> &= 0 + 0 + {{\color{teal}{\beta_A}}} + {{\color{red}{\beta_{AM}}}}
> \\ &\quad \text{(differentiate each term)}
> \\
> &= {{\color{teal}{\beta_A}}} + {{\color{red}{\beta_{AM}}}}
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.28}$$
>
> The slope among females is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial a}\mu(0,a)
> &= \frac{\partial}{\partial a}\mathopen{}\left(\beta_0 + \beta_M \cdot 0 + {{\color{teal}{\beta_A}}} \cdot a + {{\color{red}{\beta_{AM}}}} \cdot 0 \cdot a\right)\mathclose{}
> \\ &\quad \text{(the model)}
> \\
> &= \frac{\partial}{\partial a}\mathopen{}\left(\beta_0 + {{\color{teal}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(drop the zeros)}
> \\
> &= \frac{\partial}{\partial a}\beta_0 + \frac{\partial}{\partial a}\mathopen{}\left({{\color{teal}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(linearity)}
> \\
> &= 0 + {{\color{teal}{\beta_A}}}
> \\ &\quad \text{(differentiate each term)}
> \\
> &= {{\color{teal}{\beta_A}}}
> \\ &\quad \text{(drop the zero)}
> \end{aligned}
> \tag{2.29}$$
>
> Subtract:
>
> $$\begin{aligned}
> \frac{\partial}{\partial a}\mu(1,a) - \frac{\partial}{\partial a}\mu(0,a)
> &= \mathopen{}\left({{\color{teal}{\beta_A}}} + {{\color{red}{\beta_{AM}}}}\right)\mathclose{} - {{\color{teal}{\beta_A}}}
> && \text{(substitute both slopes)}
> \\
> &= {{\color{red}{\beta_{AM}}}}
> && \text{(} {{\color{teal}{\beta_A}}} - {{\color{teal}{\beta_A}}} = 0 \text{)}
> \end{aligned}
> \tag{2.30}$$
>
> The same slopes are differences in mean birthweight between babies one week apart in gestational age. Among males:
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_M \cdot 1 + {{\color{teal}{\beta_A}}} \cdot (a+1) + {{\color{red}{\beta_{AM}}}} \cdot 1 \cdot (a+1)\right)\mathclose{}
> \\ &\quad - \mathopen{}\left(\beta_0 + \beta_M \cdot 1 + {{\color{teal}{\beta_A}}} \cdot a + {{\color{red}{\beta_{AM}}}} \cdot 1 \cdot a\right)\mathclose{}
> \\ &\quad \text{(substitute into the model)}
> \\
> &= {{\color{teal}{\beta_A}}} \cdot (a+1) - {{\color{teal}{\beta_A}}} \cdot a + {{\color{red}{\beta_{AM}}}} \cdot (a+1) - {{\color{red}{\beta_{AM}}}} \cdot a
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= {{\color{teal}{\beta_A}}} \cdot \mathopen{}\left((a+1) - a\right)\mathclose{} + {{\color{red}{\beta_{AM}}}} \cdot \mathopen{}\left((a+1) - a\right)\mathclose{}
> \\ &\quad \text{(factor out each coefficient)}
> \\
> &= {{\color{teal}{\beta_A}}} + {{\color{red}{\beta_{AM}}}}
> \\ &\quad \text{(simplify } (a+1) - a = 1 \text{)}
> \end{aligned}
> \tag{2.31}$$
>
> Among females:
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_M \cdot 0 + {{\color{teal}{\beta_A}}} \cdot (a+1) + {{\color{red}{\beta_{AM}}}} \cdot 0 \cdot (a+1)\right)\mathclose{}
> \\ &\quad - \mathopen{}\left(\beta_0 + \beta_M \cdot 0 + {{\color{teal}{\beta_A}}} \cdot a + {{\color{red}{\beta_{AM}}}} \cdot 0 \cdot a\right)\mathclose{}
> \\ &\quad \text{(substitute into the model)}
> \\
> &= \mathopen{}\left(\beta_0 + {{\color{teal}{\beta_A}}} \cdot (a+1)\right)\mathclose{} - \mathopen{}\left(\beta_0 + {{\color{teal}{\beta_A}}} \cdot a\right)\mathclose{}
> \\ &\quad \text{(drop the zeros)}
> \\
> &= {{\color{teal}{\beta_A}}} \cdot (a+1) - {{\color{teal}{\beta_A}}} \cdot a
> \\ &\quad \text{(} \beta_0 - \beta_0 = 0 \text{)}
> \\
> &= {{\color{teal}{\beta_A}}} \cdot \mathopen{}\left((a+1) - a\right)\mathclose{}
> \\ &\quad \text{(factor out } {{\color{teal}{\beta_A}}} \text{)}
> \\
> &= {{\color{teal}{\beta_A}}}
> \\ &\quad \text{(simplify } (a+1) - a = 1 \text{)}
> \end{aligned}
> \tag{2.32}$$
>
> Subtract:
>
> $$\begin{aligned}
> &\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}}\right)\mathclose{}
> \\ &\quad - \mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}\right)\mathclose{}
> \\
> &= \mathopen{}\left({{\color{teal}{\beta_A}}} + {{\color{red}{\beta_{AM}}}}\right)\mathclose{} - {{\color{teal}{\beta_A}}}
> \\ &\quad \text{(substitute both differences)}
> \\
> &= {{\color{red}{\beta_{AM}}}}
> \\ &\quad \text{(} {{\color{teal}{\beta_A}}} - {{\color{teal}{\beta_A}}} = 0 \text{)}
> \end{aligned}
> \tag{2.33}$$
>
> Both versions give $\beta_{AM}$:
>
> $$\begin{aligned}
> {{\color{red}{\beta_{AM}}}}
> &= \frac{\partial}{\partial a}\mu(1,a) - \frac{\partial}{\partial a}\mu(0,a)
> \\ &\quad \text{(difference in slopes)}
> \\
> &= \mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}}\right)\mathclose{}
> \\ &\quad - \mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a+1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}\right)\mathclose{}
> \\ &\quad \text{(difference in one-week differences)}
> \end{aligned}
> \tag{2.34}$$

------------------------------------------------------------------------

### 2.5.2 Compare coefficient interpretations

> **NOTE:**
>
> | $\mu(m,a)$ | $\beta_0 + \beta_M m + \beta_A a$ | $\beta_0 + \beta_M m + \beta_A a + {{\color{red}{\beta_{AM} (a \cdot m)}}}$ |
> |----|----|----|
> | $\beta_0$ | $\mu(0,0)$ | $\mu(0,0)$ |
> | $\beta_A$ | $\frac{\partial}{\partial a}\mu({{\color{teal}{m}}},a)$ | $\frac{\partial}{\partial a}\mu({{\color{red}{0}}},a)$ |
> | $\beta_M$ | $\mu(1, {{\color{teal}{a}}}) - \mu(0, {{\color{teal}{a}}})$ | $\mu(1, {{\color{red}{0}}}) - \mu(0,{{\color{red}{0}}})$ |
> | $\beta_{AM}$ |  | $\frac{\partial}{\partial a}\mu(1,a) - \frac{\partial}{\partial a}\mu(0,a)$ |
>
> Table 2.5: Interpretation of each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in the birthweight models without and with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex $m$ and gestational age $a$

[Table 2.5](#tbl-compare-coef-interps) compares the birthweight models in [Equation 2.3](#eq-lm-parallel) and [Equation 2.20](#eq-BW-lm-interact). In the model without an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), the interpretation of $\beta_A$ holds for every sex ${{\color{teal}{m}}}$, and the interpretation of $\beta_M$ holds for every age ${{\color{teal}{a}}}$. In the model with an interaction term that multiplies $A \cdot M$, the interpretation of $\beta_A$ involves the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) of $M$, ${{\color{red}{0}}}$, and the interpretation of $\beta_M$ involves the age ${{\color{red}{0}}}$.

### 2.5.3 General procedure for interpreting coefficients

> **NOTE:**
>
> **Definition 2.2 (General procedure for interpreting a regression coefficient)**
>
> The **general procedure for interpreting a regression coefficient** expresses the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ of a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_j$ as a comparison between values of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. For a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) with that linear predictor, its steps are:
>
> 1.  State the linear predictor $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.
>
> 2.  [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) or difference $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ with respect to $x_j$:
>
>     1.  If $x_j$ is [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var), find the [partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) $\frac{\partial}{\partial x_j}\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.
>
>     2.  If $x_j$ is [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var), find the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) for one unit, $\left.{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}\right|_{x_j = a+1} - \left.{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}\right|_{x_j = a}$.
>
> 3.  Set the other covariates to their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level). If the result of step 2 still contains other covariates, substitute the reference level of each one. This substitution removes the [interaction terms](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) and leaves $\beta_j$ alone.
>
> 4.  Identify $\beta_j$: the result of step 3 equals $\beta_j$.

> **NOTE:**
>
> **Example 2.2 (Interpreting the coefficients of the parallel-lines model)** The [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [Model 2.3](#eq-lm-parallel) is the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) birthweight at sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ and gestational age $a$ in weeks. The indicator is 1 for males and 0 for females:
>
> $$\eta(m,a) = \beta_0 + \beta_M m + \beta_A a
> \tag{2.35}$$
>
> Gestational age is [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var), so step 2 of the [procedure](#def-coef-interp-procedure) [differentiates](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative):
>
> $$\begin{aligned}
> \frac{\partial}{\partial a}\eta(m,a)
> &= \frac{\partial}{\partial a}\mathopen{}\left(\beta_0 + \beta_M m + \beta_A a\right)\mathclose{}
> && \text{(the model)}
> \\ &= \frac{\partial}{\partial a}\beta_0 + \frac{\partial}{\partial a}\mathopen{}\left(\beta_M m\right)\mathclose{} + \frac{\partial}{\partial a}\mathopen{}\left(\beta_A a\right)\mathclose{}
> && \text{(linearity)}
> \\ &= 0 + 0 + \beta_A
> && \text{(differentiate each term)}
> \\ &= \beta_A
> && \text{(add)}
> \end{aligned}
> \tag{2.36}$$
>
> No other [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is left, so step 3 changes nothing. The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_A$ is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) mean birthweight with respect to gestational age, for either sex.
>
> Sex is [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var), so step 2 takes a [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference):
>
> $$\begin{aligned}
> \eta(1,a) - \eta(0,a)
> &= \mathopen{}\left(\beta_0 + \beta_M \cdot 1 + \beta_A a\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_M \cdot 0 + \beta_A a\right)\mathclose{}
> \\ &\quad \text{(the model)}
> \\ &= \mathopen{}\left(\beta_0 + \beta_M + \beta_A a\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_A a\right)\mathclose{}
> \\ &\quad \text{(multiply)}
> \\ &= \beta_M
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{2.37}$$
>
> The covariate $a$ cancels, so step 3 changes nothing here either. The coefficient $\beta_M$ is the difference in mean birthweight between males and females with the same gestational age. [Figure 2.5](#fig-coef-interp-procedure) marks both quantities on the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > b1 <- coef(bw_lm1)
> > interp_slope <- b1[["age"]]
> > interp_gap <- b1[["sexmale"]]
> > interp_lines <- dplyr::distinct(bw, age, sex)
> > interp_lines$weight <- predict(bw_lm1, newdata = interp_lines)
> > female_at <- function(age) b1[["(Intercept)"]] + interp_slope * age
> > gap_bottom <- female_at(37)
> > step_bottom <- female_at(39)
> >
> > ggplot2::ggplot(interp_lines) +
> >   ggplot2::aes(x = age, y = weight, colour = sex) +
> >   ggplot2::geom_line() +
> >   ggplot2::annotate(
> >     "segment",
> >     x = 37,
> >     xend = 37,
> >     y = gap_bottom,
> >     yend = gap_bottom + interp_gap,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::annotate(
> >     "segment",
> >     x = 39,
> >     xend = 40,
> >     y = step_bottom,
> >     yend = step_bottom
> >   ) +
> >   ggplot2::annotate(
> >     "segment",
> >     x = 40,
> >     xend = 40,
> >     y = step_bottom,
> >     yend = step_bottom + interp_slope
> >   ) +
> >   ggplot2::labs(
> >     x = "Gestational age (weeks)",
> >     y = "Mean birthweight (grams)",
> >     colour = "Sex"
> >   )
> > ```
> >
> > [![Two parallel rising lines of mean birthweight against gestational age from 35 to 42 weeks. The line for males is higher than the line for females. A dashed vertical segment joins the lines at 37 weeks. A step under the line for females runs from 39 to 40 weeks, then up to the line.](Linear-models-overview_files/figure-revealjs/coef-interp-procedure-1.png)](Linear-models-overview_files/figure-revealjs/coef-interp-procedure-1.png "Figure 2.5: Fitted parallel-lines model for birthweight. The dashed segment has length \hat{\beta}_M = 163 grams. The step rises by \hat{\beta}_A = 120.9 grams in one week.")
> >
> > Figure 2.5: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) parallel-lines model for birthweight. The dashed segment has length $\hat{\beta}_M = 163$ grams. The step rises by $\hat{\beta}_A = 120.9$ grams in one week.

> **NOTE:**
>
> *Remark 2.2* (The intercept term skips step 2). The [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $\beta_0$ has no [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) to compare. To interpret it with the [general procedure](#def-coef-interp-procedure), skip step 2 and set every covariate to its [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) in step 3. The intercept term is then the value of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) at the reference levels.

> **NOTE:**
>
> **Example 2.3 (Interpreting the intercept term of the parallel-lines model)**
>
> In [Model 2.3](#eq-lm-parallel), the [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level) of sex and gestational age are both coded as 0. Set both [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) to these levels in the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\begin{aligned}
> \eta(0,0)
> &= \beta_0 + \beta_M \cdot 0 + \beta_A \cdot 0
> && \text{(substitute 0 for both covariates)}
> \\ &= \beta_0
> && \text{(multiply and add)}
> \end{aligned}
> \tag{2.38}$$
>
> The [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $\beta_0$ is the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) birthweight of females at a gestational age of 0 weeks.

> **NOTE:**
>
> *Remark 2.3* (An interaction coefficient takes step 2 twice). For an [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{jk}$, apply step 2 of the [general procedure](#def-coef-interp-procedure) once for each of the two [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). First [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) or [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) with respect to $x_j$. The result is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $x_j$, as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of $x_k$. Then differentiate or difference that [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to $x_k$. The result is the change in slopes, which equals $\beta_{jk}$.

> **NOTE:**
>
> *Remark 2.4* (The result is on the scale of the linear predictor). The [general procedure](#def-coef-interp-procedure) interprets a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) on the scale of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). In [Gaussian linear regression](#def-lm-general-form), the [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) is the [identity function](https://en.wikipedia.org/wiki/Identity_function). The linear predictor is then the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$, so the interpretation is already in the units of the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

> **NOTE:**
>
> *Remark 2.5* (Other models need one more step). In other [GLMs](../chapters/Intro-to-GLMs.llms.md#def-glm) and in [proportional hazards models](../chapters/proportional-hazards-models.llms.md#def-ph-model), the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is a transformed version of the [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) or of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard). After the [general procedure](#def-coef-interp-procedure), apply the [inverse link](../chapters/Intro-to-GLMs.llms.md#def-inverse-link), or exponentiate, to interpret the result in the units of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The transformed versions include:
>
> - the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds), for [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression);
> - the log-rate, for [Poisson regression](../chapters/count-regression.llms.md#def-poisson-reg);
> - the [log-hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz), for [Cox models](../chapters/proportional-hazards-models.llms.md#def-ph-model).

> **NOTE:**
>
> *Remark 2.6* (The reference level need not be 0). Step 3 of the [general procedure](#def-coef-interp-procedure) substitutes 0 for a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) only if 0 is its [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) as coded in the model. If the reference level is another value, substitute that value.

## 2.6 Stratified regression

The stratified model gives each sex its own [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and its own [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope):

$${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}} =
\gamma_M m + \gamma_{AM} (a \cdot m) +
\gamma_F f + \gamma_{AF} (a \cdot f)
\tag{2.39}$$

Here $f$ is the value of $F$, the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for female, so $f = 1 - m$.

Compare this stratified model with our [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model ([Equation 2.20](#eq-BW-lm-interact)):

$${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}} =
\beta_0 + \beta_A a + \beta_M m + \beta_{AM} (a \cdot m)
\tag{2.40}$$

The two models use different letters for their [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), because the coefficients of $m$ and $a \cdot m$ have different interpretations in the two models. [Table 2.6](#tbl-bw-model-coefs-interact2) and [Table 2.7](#tbl-bw-model-coefs-strat) show the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm2 |>
>   parameters::parameters() |>
>   parameters::print_md(
>     include_reference = include_reference_lines,
>     select = "{estimate}"
>   )
> ```
>
> | Parameter        | Coefficient |
> |:-----------------|:-----------:|
> | (Intercept)      |  -2141.67   |
> | sex (male)       |   872.99    |
> | age              |   130.40    |
> | sex (male) × age |   -18.42    |
>
> Table 2.6: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm_strat <-
>   bw |>
>   lm(
>     formula = weight ~ sex + sex:age - 1,
>     data = _
>   )
>
> bw_lm_strat |>
>   parameters::parameters() |>
>   parameters::print_md(
>     select = "{estimate}"
>   )
> ```
>
> | Parameter          | Coefficient |
> |:-------------------|:-----------:|
> | sex (female)       |  -2141.67   |
> | sex (male)         |  -1268.67   |
> | sex (female) × age |   130.40    |
> | sex (male) × age   |   111.98    |
>
> Table 2.7: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the model with a separate [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for each sex, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

> **NOTE:**
>
> **Proposition 2.1 (The stratified model is the interaction model with other coefficients)** Let $m$ be the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for male, and let $f = 1 - m$ be the indicator for female. The stratified model in [Equation 2.39](#eq-model-strat) and the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model in [Equation 2.20](#eq-BW-lm-interact) give the same [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}}$ for both sexes at every age $a$ exactly when their [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) satisfy four equations:
>
> $$\begin{aligned}
> \gamma_F &= \beta_0
> \\
> \gamma_{AF} &= \beta_A
> \\
> \gamma_M &= \beta_0 + \beta_M
> \\
> \gamma_{AM} &= \beta_A + \beta_{AM}
> \end{aligned}
> \tag{2.41}$$

> **NOTE:**
>
> *Proof*. Two straight lines agree at every age $a$ exactly when they have the same [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and the same [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope). So we write each model as one line per sex, and compare the two lines.
>
> - For females, $m = 0$ and $f = 1$.
>
>   The stratified model gives the line
>
>   $$\begin{aligned}
>   & \gamma_M \cdot 0 + \gamma_{AM} (a \cdot 0) + \gamma_F \cdot 1 + \gamma_{AF} (a \cdot 1)
>   \\
>   &= \gamma_F + \gamma_{AF} a
>   && \text{(multiply)}
>   \end{aligned}
>   \tag{2.42}$$
>
>   The [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model gives the line
>
>   $$\begin{aligned}
>   & \beta_0 + \beta_A a + \beta_M \cdot 0 + \beta_{AM} (a \cdot 0)
>   \\
>   &= \beta_0 + \beta_A a
>   && \text{(multiply)}
>   \end{aligned}
>   \tag{2.43}$$
>
>   The intercept terms agree when $\gamma_F = \beta_0$, and the slopes agree when $\gamma_{AF} = \beta_A$.
>
> - For males, $m = 1$ and $f = 0$.
>
>   The stratified model gives the line
>
>   $$\begin{aligned}
>   & \gamma_M \cdot 1 + \gamma_{AM} (a \cdot 1) + \gamma_F \cdot 0 + \gamma_{AF} (a \cdot 0)
>   \\
>   &= \gamma_M + \gamma_{AM} a
>   && \text{(multiply)}
>   \end{aligned}
>   \tag{2.44}$$
>
>   The interaction model gives the line
>
>   $$\begin{aligned}
>   & \beta_0 + \beta_A a + \beta_M \cdot 1 + \beta_{AM} (a \cdot 1)
>   \\
>   &= \beta_0 + \beta_A a + \beta_M + \beta_{AM} a
>   && \text{(multiply)}
>   \\
>   &= \mathopen{}\left(\beta_0 + \beta_M\right)\mathclose{} + \mathopen{}\left(\beta_A + \beta_{AM}\right)\mathclose{} a
>   && \text{(collect terms)}
>   \end{aligned}
>   \tag{2.45}$$
>
>   The intercept terms agree when $\gamma_M = \beta_0 + \beta_M$, and the slopes agree when $\gamma_{AM} = \beta_A + \beta_{AM}$.

> **NOTE:**
>
> **Example 2.4 (The birthweight estimates satisfy the same equations)**
>
> Show R code
>
> ``` downlit
> b_int <- coef(bw_lm2) |> round(2)
> b_strat <- coef(bw_lm_strat) |> round(2)
> intercept_male <- b_int[["(Intercept)"]] + b_int[["sexmale"]]
> slope_male <- b_int[["age"]] + b_int[["sexmale:age"]]
> fit_int <- fitted(bw_lm2)
> fit_strat <- fitted(bw_lm_strat)
> fit_differences <- abs(fit_int - fit_strat)
> fit_gap <- max(fit_differences)
> tibble::tibble(intercept_male, slope_male, fit_gap)
> ```
>
> The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for females are the same in [Table 2.6](#tbl-bw-model-coefs-interact2) and [Table 2.7](#tbl-bw-model-coefs-strat):
>
> - $\hat{\gamma}_F$ and $\hat{\beta}_0$ are both -2141.67 grams;
> - $\hat{\gamma}_{AF}$ and $\hat{\beta}_A$ are both 130.4 grams per week.
>
> The estimates for males are [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two estimates from the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model:
>
> $$\begin{aligned}
> \hat{\gamma}_M &= \hat{\beta}_0 + \hat{\beta}_M
> && \text{(male intercept term)}
> \\
> &= -2141.67 + 872.99
> && \text{(substitute)}
> \\
> &= -1268.68 \text{ grams}
> && \text{(add)}
> \end{aligned}
> \tag{2.46}$$
>
> $$\begin{aligned}
> \hat{\gamma}_{AM} &= \hat{\beta}_A + \hat{\beta}_{AM}
> && \text{(male slope)}
> \\
> &= 130.4 + \mathopen{}\left(-18.42\right)\mathclose{}
> && \text{(substitute)}
> \\
> &= 111.98 \text{ grams per week}
> && \text{(add)}
> \end{aligned}
> \tag{2.47}$$
>
> Both sums match [Table 2.7](#tbl-bw-model-coefs-strat). The two models also give every baby the same [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation), apart from rounding in the computer.

## 2.7 Curved-line regression

If we transform some of our covariates ($X$s) and plot the resulting model on the original covariate scale, we end up with curved regression lines:

[Figure 2.6](#fig-birthweight-log-x) fits one such curve to both sexes combined. Gestational age covers a narrow [range](https://morrison-lab.github.io/mds/algebra-sums.html#def-range-of-variable) in these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the curve looks almost straight.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw |>
>   ggplot() +
>   aes(x = age, y = weight) +
>   geom_point() +
>   geom_smooth(method = "lm", formula = y ~ log(x)) +
>   xlab("Gestational age (weeks)") +
>   ylab("Birthweight (grams)")
> ```
>
> [![Scatter plot of birthweight against gestational age with one fitted curve and its confidence band. The curve is almost straight. It rises from about 2550 grams at 35 weeks to about 3350 grams at 42 weeks.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-12-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-12-1.png "Figure 2.6: birthweight model with the log of age as the covariate, with its 95% confidence band")
>
> Figure 2.6: `birthweight` model with the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of `age` as the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), with its 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

[Figure 2.7](#fig-hers-log-x) displays an example with a more obvious curve. Its [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) come from a clinical trial.

The “heart and estrogen/progestin study” (HERS) was a clinical trial of hormone therapy for prevention of recurrent heart attacks and death among 2,763 post-menopausal women with existing coronary heart disease (CHD) [\[14\]](#ref-HulleyStephen1998RToE).

The trial was conducted at 20 US clinical centers. Participants were randomized to receive either conjugated equine estrogens (0.625 mg/day) plus medroxyprogesterone acetate (2.5 mg/day) or a matching placebo [\[14\]](#ref-HulleyStephen1998RToE). Women were followed for a sample mean of 4.1 years [\[14\]](#ref-HulleyStephen1998RToE).

The primary outcome was nonfatal myocardial infarction or CHD death [\[14\]](#ref-HulleyStephen1998RToE).

The figure shows two blood measurements from the start of the study: HDL cholesterol and triglycerides. The [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) curve falls quickly where triglycerides are low and levels off where they are high.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> rmb::hers |>
>   haven::zap_labels() |>
>   filter(!is.na(TG), !is.na(HDL)) |>
>   ggplot(aes(x = TG, y = HDL)) +
>   geom_point(alpha = .15) +
>   stat_smooth(
>     method = "lm",
>     formula = y ~ log(x),
>     geom = "smooth"
>   ) +
>   xlab("Triglycerides (mg/dL)") +
>   ylab("HDL cholesterol (mg/dL)")
> ```
>
> [![Scatterplot of HDL cholesterol against triglycerides with a falling, flattening curve. The curve drops from about 73 at the lowest triglycerides (about 30) to about 56 at 100, then slowly to about 34 at 475. The dots spread widely around the curve.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-13-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-13-1.png "Figure 2.7: HDL cholesterol against triglycerides in HERS, with the fitted model whose covariate is the natural logarithm of triglycerides")
>
> Figure 2.7: HDL cholesterol against triglycerides in HERS, with the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) whose [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of triglycerides

## 2.8 Rescaling

Centering [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) (subtracting a constant from them) can make coefficient interpretations more meaningful, particularly for the intercept and main effect terms in models with [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction).

### 2.8.1 Rescale age

For example, the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_0$ in our [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model represents the mean birthweight for females at age = 0 weeks, which is not a biologically plausible scenario. If we center age at 36 weeks instead, $\beta_0$ will represent the mean birthweight for females at 36 weeks, which is more interpretable.

> **NOTE:**
>
> **Exercise 2.12 (Coefficients after rescaling gestational age)** Let $A^* \stackrel{\text{def}}{=}A - 32$, the gestational age in weeks minus 32. Replace $A$ by $A^*$ in the model of [Equation 2.20](#eq-BW-lm-interact), and name the new [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\gamma$ instead of $\beta$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid M=m, A^*=a^*\right]\mathclose{}}} = \gamma_0 + \gamma_M m + \gamma_{A^*} a^* + \gamma_{A^*M} (m \cdot a^*)
> \tag{2.48}$$
>
> Write each $\gamma$ in terms of the $\beta$s.

> **NOTE:**
>
> *Solution 2.6* (Coefficients after rescaling gestational age). Substitute $a = a^* + 32$ in [Equation 2.20](#eq-BW-lm-interact):
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid M=m, A^*=a^*\right]\mathclose{}}}
> \\ &= {{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a^*+32\right]\mathclose{}}}
> \\ &\quad \text{(definition of } A^* \text{)}
> \\ &= \beta_0 + \beta_A (a^* + 32) + \beta_M m + \beta_{AM} \mathopen{}\left((a^* + 32) \cdot m\right)\mathclose{}
> \\ &\quad \text{(the original model)}
> \\ &= \beta_0 + \beta_A a^* + 32\beta_A + \beta_M m + \beta_{AM} (m \cdot a^*) + 32\beta_{AM} m
> \\ &\quad \text{(expand the products)}
> \\ &= \mathopen{}\left(\beta_0 + 32\beta_A\right)\mathclose{} + \mathopen{}\left(\beta_M + 32\beta_{AM}\right)\mathclose{} m + \beta_A a^* + \beta_{AM} (m \cdot a^*)
> \\ &\quad \text{(collect the terms)}
> \end{aligned}
> \tag{2.49}$$
>
> Now match the terms with [Equation 2.48](#eq-BW-lm-interact-rescaled):
>
> $$\begin{aligned}
> \gamma_0 &= \beta_0 + 32\beta_A
> && \text{(constant terms)}
> \\
> \gamma_M &= \beta_M + 32\beta_{AM}
> && \text{(terms in } m \text{)}
> \\
> \gamma_{A^*} &= \beta_A
> && \text{(terms in } a^* \text{)}
> \\
> \gamma_{A^*M} &= \beta_{AM}
> && \text{(terms in } m \cdot a^* \text{)}
> \end{aligned}
> \tag{2.50}$$

> **NOTE:**
>
> **Exercise 2.13 (Interpretations after rescaling gestational age)** Interpret each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the rescaled model in [Equation 2.48](#eq-BW-lm-interact-rescaled), where $A^*$ is the gestational age in weeks minus 32.

> **NOTE:**
>
> *Solution 2.7* (Interpretations after rescaling gestational age). [Table 2.5](#tbl-compare-coef-interps) interprets the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the original model. The rescaled model has the same form, so the same interpretations hold with $A^*$ in place of $A$. Setting $A^* = 0$ is the same as setting $A = 32$ weeks.
>
> The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to $A^*$ is also the slope with respect to $A$. For females:
>
> $$\begin{aligned}
> \gamma_{A^*}
> &= \frac{\partial}{\partial a^*}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A^*=a^*\right]\mathclose{}}}
> \\ &\quad \text{(slope for females in the rescaled model)}
> \\ &= \frac{\partial}{\partial a^*}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a^*+32\right]\mathclose{}}}
> \\ &\quad \text{(definition of } A^* \text{)}
> \\ &= \frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}
> \\ &\quad \text{(chain rule, with } a = a^* + 32 \text{)}
> \end{aligned}
> \tag{2.51}$$
>
> The same steps for each sex give the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two slopes:
>
> $$\begin{aligned}
> \gamma_{A^*M}
> &= \frac{\partial}{\partial a^*}{{\mathbb{E}\mathopen{}\left[Y \mid M=1, A^*=a^*\right]\mathclose{}}}
> \\ &\quad - \frac{\partial}{\partial a^*}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A^*=a^*\right]\mathclose{}}}
> \\ &\quad \text{(difference in slopes in the rescaled model)}
> \\ &= \frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}}
> \\ &\quad - \frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}
> \\ &\quad \text{(chain rule, with } a = a^* + 32 \text{)}
> \end{aligned}
> \tag{2.52}$$
>
> [Table 2.8](#tbl-rescaled-coef-interp) lists the four interpretations. [Equation 2.50](#eq-lm-rescaled-coefs) gives the values.
>
> > **NOTE:**
> >
> > | Symbol | Meaning in symbols | Meaning in words |
> > |:---|:---|:---|
> > | $\gamma_0$ | ${{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=32\right]\mathclose{}}}$ | Mean birthweight of females born at 32 weeks |
> > | $\gamma_M$ | ${{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=32\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=32\right]\mathclose{}}}$ | [Difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in mean birthweight at 32 weeks, males minus females |
> > | $\gamma_{A^*}$ | $\frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}$ | Change in mean birthweight per week of age, for females |
> > | $\gamma_{A^*M}$ | $\frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=1, A=a\right]\mathclose{}}} - \frac{\partial}{\partial a}{{\mathbb{E}\mathopen{}\left[Y \mid M=0, A=a\right]\mathclose{}}}$ | Difference between the two [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to age, males minus females |
> >
> > Table 2.8: Interpretations of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in the rescaled model.

> **NOTE:**
>
> **Exercise 2.14 (Coefficients that rescaling changes)** [Equation 2.50](#eq-lm-rescaled-coefs) shows that rescaling $A$ changes only some of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).
>
> Explain which coefficients change, and why the others stay the same.

> **NOTE:**
>
> *Solution 2.8* (Coefficients that rescaling changes). Rescaling $A$ moves the reference age from $A = 0$ weeks to $A = 32$ weeks.
>
> - **[Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) that change:** $\beta_0$ and $\beta_M$ describe [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) at $A = 0$. After rescaling, $\gamma_0$ and $\gamma_M$ describe the same quantities at $A = 32$.
> - **Coefficients that stay the same:** $\beta_A$ and $\beta_{AM}$ describe [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to $A$. Shifting a line sideways does not change its slope.
>
> In general, subtracting a constant from $A$ changes the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the coefficients of the variables that [interact](../chapters/Intro-to-GLMs.llms.md#def-interaction) with $A$. Here the variable that interacts with $A$ is $M$.

> **NOTE:**
>
> **Exercise 2.15 (Rescaled interaction model in R)** Consider the rescaled [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model, with $A^* = A - 36$ weeks in place of $A$ in [Model 2.20](#eq-BW-lm-interact).
>
> Compare its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in R with those of the original model.

> **NOTE:**
>
> *Solution 2.9* (Rescaled interaction model in R). The code for [Table 2.9](#tbl-rescaled-interaction-fit) [fits](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the rescaled model, and the table shows its [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). [Table 2.10](#tbl-unscaled-interaction-fit) shows the ones without rescaling. The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) (`age - 36wks` and `sexmale:age - 36wks`) are the same in both tables. The [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and the `sexmale` coefficient are not: after rescaling, they describe [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at age = 36 weeks rather than age = 0 weeks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw <-
> >   bw |>
> >   mutate(
> >     `age - mean` = age - mean(age),
> >     `age - 36wks` = age - 36
> >   )
> >
> > lm1_c <- lm(weight ~ sex + `age - 36wks`, data = bw)
> >
> > lm2_c <- lm(weight ~ sex + `age - 36wks` + sex:`age - 36wks`, data = bw)
> >
> > lm2_c |>
> >   parameters(ci_method = "wald") |>
> >   print_md()
> > ```
> >
> > | Parameter                | Coefficient |   SE   |       95% CI       | t(20) |    p    |
> > |:-------------------------|:-----------:|:------:|:------------------:|:-----:|:-------:|
> > | (Intercept)              |   2552.73   | 97.59  | (2349.16, 2756.30) | 26.16 | \< .001 |
> > | sex (male)               |   209.97    | 129.75 |  (-60.68, 480.63)  | 1.62  |  0.121  |
> > | age - 36wks              |   130.40    | 30.00  |  (67.82, 192.98)   | 4.35  | \< .001 |
> > | sex (male) × age - 36wks |   -18.42    | 41.76  |  (-105.52, 68.68)  | -0.44 |  0.664  |
> >
> > Table 2.9: [Estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the birthweight model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age minus 36 weeks
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_lm2 |>
> >   parameters(ci_method = "wald") |>
> >   print_md()
> > ```
> >
> > | Parameter        | Coefficient |   SE    |       95% CI        | t(20) |    p    |
> > |:-----------------|:-----------:|:-------:|:-------------------:|:-----:|:-------:|
> > | (Intercept)      |  -2141.67   | 1163.60 | (-4568.90, 285.56)  | -1.84 |  0.081  |
> > | sex (male)       |   872.99    | 1611.33 | (-2488.18, 4234.17) | 0.54  |  0.594  |
> > | age              |   130.40    |  30.00  |   (67.82, 192.98)   | 4.35  | \< .001 |
> > | sex (male) × age |   -18.42    |  41.76  |  (-105.52, 68.68)   | -0.44 |  0.664  |
> >
> > Table 2.10: [Estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the birthweight model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age

### 2.8.2 Centering gestational age does not change predictions

Centering gestational age changes the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), but it does not change the [fitted values](#def-fitted-value), the [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), or the [prediction bands](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval). A [corollary in the HERS chapter](../chapters/hers-linear-models.llms.md#cor-pi-invertible-change) proves this fact for every such change.

This code computes the largest [absolute value](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) of the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the uncentered and centered models for the center (`fit`) and the two ends (`lwr` and `upr`) of each band. All of these values are zero, apart from floating-point rounding:

Show R code

``` downlit
bw_centered <-
  bw |>
  dplyr::mutate(
    age_mean_centered = age - mean(age)
  )

bw_lm2_centered <-
  lm(
    weight ~ sex + age_mean_centered + sex:age_mean_centered,
    data = bw_centered
  )

pred_uncentered_ci <-
  predict(
    bw_lm2,
    newdata = bw_centered,
    interval = "confidence"
  ) |>
  tibble::as_tibble()

pred_centered_ci <-
  predict(
    bw_lm2_centered,
    newdata = bw_centered,
    interval = "confidence"
  ) |>
  tibble::as_tibble()

pred_uncentered_pi <-
  predict(
    bw_lm2,
    newdata = bw_centered,
    interval = "predict"
  ) |>
  tibble::as_tibble()

pred_centered_pi <-
  predict(
    bw_lm2_centered,
    newdata = bw_centered,
    interval = "predict"
  ) |>
  tibble::as_tibble()

max_abs_difference <- function(difference) {
  difference |> abs() |> max()
}
max_ci_differences <- (pred_uncentered_ci - pred_centered_ci) |>
  purrr::map_dbl(max_abs_difference)
max_pi_differences <- (pred_uncentered_pi - pred_centered_pi) |>
  purrr::map_dbl(max_abs_difference)
rbind(confidence = max_ci_differences, prediction = max_pi_differences)
#>                    fit         lwr         upr
#> confidence 3.63798e-12 5.00222e-12 2.27374e-12
#> prediction 3.63798e-12 3.63798e-12 3.63798e-12
```

[Figure 2.8](#fig-pred-int-centered-comparison) shows the same result graphically: the lines and bands are the same in both panels.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> comparison_plot_data <-
>   dplyr::bind_rows(
>     bw_centered |>
>       dplyr::bind_cols(
>         pred_uncentered_ci |>
>           dplyr::transmute(
>             fit,
>             ci_lwr = lwr,
>             ci_upr = upr
>           ),
>         pred_uncentered_pi |>
>           dplyr::transmute(
>             pred_lwr = lwr,
>             pred_upr = upr
>           )
>       ) |>
>       dplyr::transmute(
>         age,
>         weight,
>         sex,
>         model = "Without centering age",
>         fit,
>         ci_lwr,
>         ci_upr,
>         pred_lwr,
>         pred_upr
>       ),
>     bw_centered |>
>       dplyr::bind_cols(
>         pred_centered_ci |>
>           dplyr::transmute(
>             fit,
>             ci_lwr = lwr,
>             ci_upr = upr
>           ),
>         pred_centered_pi |>
>           dplyr::transmute(
>             pred_lwr = lwr,
>             pred_upr = upr
>           )
>       ) |>
>       dplyr::transmute(
>         age,
>         weight,
>         sex,
>         model = "With centered age",
>         fit,
>         ci_lwr,
>         ci_upr,
>         pred_lwr,
>         pred_upr
>       )
>   ) |>
>   dplyr::mutate(
>     model = factor(
>       model,
>       levels = c("Without centering age", "With centered age")
>     )
>   )
>
> comparison_plot_data |>
>   ggplot2::ggplot(
>     ggplot2::aes(
>       x = age,
>       y = weight,
>       col = sex,
>       fill = sex,
>       group = sex
>     )
>   ) +
>   ggplot2::geom_point(alpha = 0.5) +
>   ggplot2::geom_ribbon(
>     ggplot2::aes(
>       ymin = pred_lwr,
>       ymax = pred_upr
>     ),
>     alpha = 0.15,
>     col = NA
>   ) +
>   ggplot2::geom_ribbon(
>     ggplot2::aes(
>       ymin = ci_lwr,
>       ymax = ci_upr
>     ),
>     alpha = 0.3,
>     col = NA
>   ) +
>   ggplot2::geom_line(
>     ggplot2::aes(y = fit)
>   ) +
>   ggplot2::facet_wrap(~model) +
>   ggplot2::theme(legend.position = "bottom") +
>   ggplot2::labs(
>     x = "Gestational age (weeks)",
>     y = "Birthweight (grams)",
>     col = "Sex",
>     fill = "Sex"
>   )
> ```
>
> [![Two scatter plots of birthweight against gestational age, without and with centering age. Each has a fitted line for each sex, inside a narrow confidence band and a wide prediction band. The two panels look identical.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-14-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 2.8: Two-panel comparison of the fitted birthweight model bw_lm2 with and without centering gestational age, showing identical fitted values, confidence bands, and prediction bands in both panels.")
>
> Figure 2.8: Two-panel comparison of the fitted `birthweight` model `bw_lm2` with and without centering gestational age, showing identical fitted values, confidence bands, and prediction bands in both panels.

## 2.9 Categorical covariates with more than two levels

### 2.9.1 Example: `birthweight`

In the birthweight example, the variable `sex` had only two observed values:

Show R code

``` downlit
unique(bw$sex)
#> [1] female male  
#> Levels: female male
```

If there are more than two observed values, we can’t just use a single variable with 0s and 1s.

### 2.9.2 Example: diabetes treatment in `hers`

Show R code

``` downlit
hers_dm <-
  rmb::hers |>
  haven::zap_labels() |>
  filter(diabetes == 1) |>
  mutate(
    treatment = case_when(
      insulin == 1 ~ "insulin",
      dmpills == 1 ~ "pills",
      .default = "none"
    ) |>
      factor(levels = c("none", "pills", "insulin"))
  ) |>
  select(treatment, glucose, BMI, age)
```

For example, consider the 731 women in HERS who had diabetes at baseline. Each of them reported whether she took insulin and whether she took diabetes pills. We put them in three groups:

- “none”: neither pills nor insulin
- “pills”: pills but no insulin
- “insulin”: insulin, with or without pills

[Table 2.11](#tbl-hers-dm-data) shows the first few women, and [Table 2.12](#tbl-hers-dm-summary) provides summary [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) for each group.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm |>
>   head()
> ```
>
> Table 2.11: Diabetes treatment, fasting glucose (mg/dL), body mass index (kg/m²), and age (years) of the first six HERS participants with diabetes

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(table1)
> table1(
>   x = ~ glucose + BMI + age | treatment,
>   data = hers_dm,
>   overall = FALSE
> )
> ```
>
> [TABLE]
>
> Table 2.12: Summary [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) for the HERS participants with diabetes, by diabetes treatment

If we want to model `glucose` by treatment, we could create a variable $X$ that represents “none” as $X=1$, “insulin” as $X=2$, and “pills” as $X=3$. These codes are arbitrary: we could have matched the numbers to the treatments in another order. In every order, a step from 1 to 2 counts the same as a step from 2 to 3.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm <-
>   hers_dm |>
>   mutate(
>     X = case_when(
>       treatment == "none" ~ 1,
>       treatment == "insulin" ~ 2,
>       treatment == "pills" ~ 3
>     )
>   )
>
> hers_dm |>
>   distinct(treatment, X)
> ```
>
> Table 2.13: Numeric coding of diabetes treatment

Then we could fit a model like:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm_lm1 <- lm(glucose ~ X, data = hers_dm)
> hers_dm_lm1 |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter   | Coefficient |  SE  |      95% CI      | t(729) |    p    |
> |:------------|:-----------:|:----:|:----------------:|:------:|:-------:|
> | (Intercept) |   137.74    | 4.84 | (128.23, 147.24) | 28.45  | \< .001 |
> | X           |    8.70     | 2.24 |  (4.30, 13.11)   |  3.88  | \< .001 |
>
> Table 2.14: Model of fasting glucose (mg/dL) with numeric coding of diabetes treatment

Let’s see how that model looks:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm_means <-
>   hers_dm |>
>   summarize(.by = c(treatment, X), glucose = mean(glucose))
>
> hers_dm_plot1 <- hers_dm |>
>   ggplot(aes(x = X, y = glucose)) +
>   geom_point(alpha = .1) +
>   geom_point(data = hers_dm_means, colour = "red", shape = 17, size = 4) +
>   geom_abline(
>     intercept = coef(hers_dm_lm1)[1],
>     slope = coef(hers_dm_lm1)[2]
>   ) +
>   scale_x_continuous(
>     breaks = 1:3,
>     labels = c("1 (none)", "2 (insulin)", "3 (pills)")
>   ) +
>   labs(x = "X (diabetes treatment)", y = "Fasting glucose (mg/dL)") +
>   theme_bw(base_size = 18)
> print(hers_dm_plot1)
> ```
>
> [![Fasting glucose against the numeric code for diabetes treatment. The group means are about 139 for none (code 1), 167 for insulin (code 2) and 157 for pills (code 3). The straight line rises from about 146 to about 164, so it passes above the first and third means and below the second.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-21-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-21-1.png "Figure 2.9: Fasting glucose by numeric coding of diabetes treatment: women (gray dots), group means (red triangles), and the fitted straight line (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
>
> Figure 2.9: Fasting glucose by numeric coding of diabetes treatment: women (gray dots), group [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) (red triangles), and the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) straight line (black). The horizontal axis marks only 1, 2, and 3, because $X$ takes no other values.

In [Figure 2.9](#fig-hers-dm-numeric), the line passes above the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the women with no treatment ($X=1$) and of the women taking pills ($X=3$), and below the sample mean of the women taking insulin ($X=2$). We have forced the model to use a straight line for the three estimated means. Maybe not a good idea?

> **NOTE:**
>
> **Proposition 2.2 (Numeric codes force equal steps between the means)** Suppose that $X$ codes the [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) of a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) as 1, 2, and 3, and that the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ follows a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) with the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_{0}$ and the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_{x}$. The step from the mean at code 1 to the mean at code 2 is equal to the step from code 2 to code 3:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= 2\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X= 1\right]\mathclose{}}}
> = {{\mathbb{E}\mathopen{}\left[Y \mid X= 3\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X= 2\right]\mathclose{}}}
> \tag{2.53}$$

> **NOTE:**
>
> *Proof*. Let $k$ be 1 or 2. The step from code $k$ to the next code is:
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid X= k + 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> \\ &\quad = \mathopen{}\left[\beta_{0} + \beta_{x} \mathopen{}\left(k + 1\right)\mathclose{}\right]\mathclose{} - \mathopen{}\left[\beta_{0} + \beta_{x} k\right]\mathclose{}
> && \text{(regression model)}
> \\ &\quad = \beta_{0} + \beta_{x} \mathopen{}\left(k + 1\right)\mathclose{} - \beta_{0} - \beta_{x} k
> && \text{(distribute the minus sign)}
> \\ &\quad = \beta_{x} \mathopen{}\left(k + 1\right)\mathclose{} - \beta_{x} k
> && \text{(} \beta_{0} - \beta_{0} = 0 \text{)}
> \\ &\quad = \beta_{x} k + \beta_{x} - \beta_{x} k
> && \text{(distribute the slope)}
> \\ &\quad = \beta_{x}
> && \text{(} \beta_{x} k - \beta_{x} k = 0 \text{)}
> \end{aligned}
> \tag{2.54}$$
>
> So the step from code 1 to code 2 and the step from code 2 to code 3 are both equal to the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_{x}$. Therefore the two steps are equal to each other.

> **NOTE:**
>
> **Example 2.5 (Two numeric codings of diabetes treatment)**
>
> The model in [Table 2.14](#tbl-hers-dm-numeric) codes “none” as 1, “insulin” as 2, and “pills” as 3. We fit a second model with the codes of “insulin” and “pills” exchanged:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_dm_recoded <- hers_dm |>
> >   dplyr::mutate(
> >     X2 = dplyr::case_match(treatment, "none" ~ 1, "pills" ~ 2, "insulin" ~ 3)
> >   )
> > hers_dm_lm1_recoded <- lm(glucose ~ X2, data = hers_dm_recoded)
> > coding_step_1 <- coef(hers_dm_lm1)[["X"]]
> > coding_step_2 <- coef(hers_dm_lm1_recoded)[["X2"]]
> >
> > coding_means <- hers_dm_recoded |>
> >   dplyr::mutate(
> >     coding_1 = fitted(hers_dm_lm1),
> >     coding_2 = fitted(hers_dm_lm1_recoded)
> >   ) |>
> >   dplyr::summarize(
> >     .by = treatment,
> >     n = dplyr::n(),
> >     sample_mean = mean(glucose),
> >     coding_1 = mean(coding_1),
> >     coding_2 = mean(coding_2)
> >   ) |>
> >   dplyr::arrange(treatment)
> >
> > sample_means <- coding_means |> dplyr::select(treatment, sample_mean) |>
> >   tibble::deframe()
> > order_1_steps <- sample_means[c("none", "insulin", "pills")] |> diff()
> > order_2_steps <- sample_means[c("none", "pills", "insulin")] |> diff()
> > coding_names <- c(
> >   "Treatment", "Women", "Sample mean",
> >   "Estimate (insulin = 2, pills = 3)",
> >   "Estimate (pills = 2, insulin = 3)"
> > )
> > coding_means |>
> >   knitr::kable(
> >     digits = 1,
> >     col.names = coding_names
> >   )
> > ```
> >
> > | Treatment | Women | Sample mean | Estimate (insulin = 2, pills = 3) | Estimate (pills = 2, insulin = 3) |
> > |:---|---:|---:|---:|---:|
> > | none | 226 | 139.0 | 146.4 | 140.2 |
> > | pills | 232 | 156.6 | 163.8 | 154.3 |
> > | insulin | 273 | 167.5 | 155.1 | 168.5 |
> >
> > Table 2.15: Mean fasting glucose (mg/dL) by diabetes [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure): the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from two numeric codings
>
> In [Table 2.15](#tbl-numeric-coding-steps), the steps between the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of glucose are not equal in either order:
>
> - **none, insulin, pills**: 28.5 and then -10.9 mg/dL
> - **none, pills, insulin**: 17.6 and then 10.9 mg/dL
>
> Each [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) has equal steps, as [Proposition 2.2](#prp-numeric-coding-steps) requires: 8.7 mg/dL for the first coding, and 14.2 mg/dL for the second coding. The two codings describe the same three groups, but they give different [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for every group.

### 2.9.3 Let’s see what R does with categorical variables by default:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm_lm2 <- lm(glucose ~ treatment, data = hers_dm)
> hers_dm_lm2 |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter           | Coefficient |  SE  |      95% CI      | t(728) |    p    |
> |:--------------------|:-----------:|:----:|:----------------:|:------:|:-------:|
> | (Intercept)         |   138.98    | 3.13 | (132.83, 145.13) | 44.38  | \< .001 |
> | treatment (pills)   |    17.60    | 4.40 |  (8.96, 26.24)   |  4.00  | \< .001 |
> | treatment (insulin) |    28.50    | 4.23 |  (20.19, 36.82)  |  6.73  | \< .001 |
>
> Table 2.16: Model of fasting glucose (mg/dL) with diabetes treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var)

In [Table 2.16](#tbl-hers-dm-factor), the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose of the women with no treatment, 139 mg/dL. The other two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are [differences](#def-coef-interp-procedure) from that group: estimated mean glucose is 18 mg/dL higher in the women taking pills and 29 mg/dL higher in the women taking insulin. These differences do not show that the medicines raise glucose. Diabetes treatment was not randomized in HERS, and women with more severe diabetes may have been more likely to receive medicines.

### 2.9.4 Re-parametrize with no intercept

If you don’t want the default and offset option, you can use “-1” like we’ve seen previously:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm_lm2_no_int <- lm(glucose ~ treatment - 1, data = hers_dm)
> hers_dm_lm2_no_int |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter           | Coefficient |  SE  |      95% CI      | t(728) |    p    |
> |:--------------------|:-----------:|:----:|:----------------:|:------:|:-------:|
> | treatment (none)    |   138.98    | 3.13 | (132.83, 145.13) | 44.38  | \< .001 |
> | treatment (pills)   |   156.58    | 3.09 | (150.51, 162.65) | 50.66  | \< .001 |
> | treatment (insulin) |   167.49    | 2.85 | (161.89, 173.08) | 58.79  | \< .001 |
>
> Table 2.17: Model of fasting glucose (mg/dL) with one mean for each diabetes treatment

### 2.9.5 Let’s see what these new models look like:

In [Figure 2.10](#fig-hers-dm-no-intcpt), the red line connects the three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var). It rises from “none” ($X=1$) to “insulin” ($X=2$) and then falls to “pills” ($X=3$), which the black line from the numeric coding cannot do: according to [Proposition 2.2](#prp-numeric-coding-steps), the black line’s two steps are equal. Removing the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) changes the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) but not these estimated means, so one red line represents both versions of the model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm_plot2 <-
>   hers_dm |>
>   mutate(predlm2 = predict(hers_dm_lm2)) |>
>   arrange(X) |>
>   ggplot(aes(x = X, y = glucose)) +
>   geom_point(alpha = .1) +
>   geom_line(aes(y = predlm2), colour = "red", linewidth = 1) +
>   geom_abline(
>     intercept = coef(hers_dm_lm1)[1],
>     slope = coef(hers_dm_lm1)[2]
>   ) +
>   scale_x_continuous(
>     breaks = 1:3,
>     labels = c("1 (none)", "2 (insulin)", "3 (pills)")
>   ) +
>   labs(x = "X (diabetes treatment)", y = "Fasting glucose (mg/dL)") +
>   theme_bw(base_size = 18)
>
> print(hers_dm_plot2)
> ```
>
> [![The same glucose values and straight line, with a red line that joins the three estimated means of the categorical model. The red line rises from about 139 at none to about 167 at insulin, then falls to about 157 at pills.](Linear-models-overview_files/figure-revealjs/unnamed-chunk-24-1.png)](Linear-models-overview_files/figure-revealjs/unnamed-chunk-24-1.png "Figure 2.10: Estimated mean fasting glucose from the model with treatment as a categorical variable (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
>
> Figure 2.10: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean fasting glucose from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because $X$ takes no other values.

### 2.9.6 Let’s see how R did that:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> formula(hers_dm_lm2)
> #> glucose ~ treatment
> model.matrix(hers_dm_lm2) |>
>   as_tibble() |>
>   unique()
> ```
>
> Table 2.18: Distinct [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)

> **NOTE:**
>
> **Definition 2.3 (Corner-point parametrization)**
>
> The **corner-point parametrization**, also called **treatment coding**, of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level except the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). With level 1 as the reference level [\[1, p. 43\]](#ref-dobson4e), [\[2, p. 11\]](#ref-dunn2018generalized):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> = \beta_{0} + \sum_{j=2}^{K} \beta_{j} {\mathbb{1}\mathopen{}\left(k = j\right)\mathclose{}}
> \tag{2.55}$$

> **NOTE:**
>
> **Example 2.6 (Corner-point parametrization of diabetes treatment)** The model in [Table 2.16](#tbl-hers-dm-factor) uses the [corner-point parametrization](#def-corner-point-parametrization), and its [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) is “none” ($X= 1$). For “insulin” ($X= 2$), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> Show R code
>
> ``` downlit
> corner_coefs <- coef(hers_dm_lm2)
> glucose_none <- corner_coefs[["(Intercept)"]]
> extra_insulin <- corner_coefs[["treatmentinsulin"]]
> glucose_insulin <- glucose_none + extra_insulin
> glucose_pills <- glucose_none + corner_coefs[["treatmentpills"]]
> c(none = glucose_none, extra = extra_insulin, insulin = glucose_insulin)
> #>     none    extra  insulin 
> #> 138.9823  28.5049 167.4872
> ```
>
> $$\begin{aligned}
> \hat{\beta}_{0} + \hat{\beta}_{2}
> &\approx 139.0 + 28.5
> && \text{(substitute the estimates)}
> \\
> &\approx 167.5 \text{ mg/dL}
> && \text{(add)}
> \end{aligned}
> \tag{2.56}$$
>
> [Figure 2.11](#fig-corner-point-coefs) shows the three [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > treatment_levels <- c("none", "insulin", "pills")
> > treatment_factor <- factor(treatment_levels, levels = treatment_levels)
> > glucose_means <- c(glucose_none, glucose_insulin, glucose_pills)
> > corner_steps <- tibble::tibble(
> >   treatment = treatment_factor,
> >   start = glucose_none,
> >   end = glucose_means
> > )
> > corner_arrows <- dplyr::filter(corner_steps, treatment != "none")
> > corner_bar <- dplyr::filter(corner_steps, treatment == "none")
> > arrow_head <- grid::unit(0.1, "inches") |> grid::arrow(length = _)
> >
> > corner_steps |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = treatment) +
> >   ggplot2::geom_col(ggplot2::aes(y = end), data = corner_bar, fill = "gray60") +
> >   ggplot2::geom_hline(yintercept = glucose_none, linetype = "dashed") +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(xend = treatment, y = start, yend = end),
> >     data = corner_arrows, arrow = arrow_head, linewidth = 1
> >   ) +
> >   ggplot2::scale_x_discrete(limits = treatment_levels) +
> >   ggplot2::labs(x = "Diabetes treatment", y = "Fasting glucose (mg/dL)")
> > ```
> >
> > [![Estimated mean fasting glucose for none, insulin, and pills. A gray bar for none rises to a dashed line at about 139. One arrow goes up from that line to about 167 for insulin, and a shorter arrow goes up to about 157 for pills.](Linear-models-overview_files/figure-revealjs/corner-point-coefs-plot-1.png)](Linear-models-overview_files/figure-revealjs/corner-point-coefs-plot-1.png "Figure 2.11: How the corner-point parametrization builds each estimated mean glucose value. The gray bar and the dashed line show the intercept term, and each arrow shows one of the other coefficients.")
> >
> > Figure 2.11: How the [corner-point parametrization](#def-corner-point-parametrization) builds each [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose value. The gray bar and the dashed line show the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and each arrow shows one of the other [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

The default contrasts are controlled by `options("contrasts")`:

Show R code

``` downlit
options("contrasts")
#> $contrasts
#>         unordered           ordered 
#> "contr.treatment"      "contr.poly"
```

See [`?options`](https://rdrr.io/r/base/options.html) for more details.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> formula(hers_dm_lm2_no_int)
> #> glucose ~ treatment - 1
> model.matrix(hers_dm_lm2_no_int) |>
>   as_tibble() |>
>   unique()
> ```
>
> Table 2.19: Distinct [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)

> **NOTE:**
>
> **Definition 2.4 (Cell means parametrization)**
>
> The **cell means parametrization** of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level [\[1, p. 42\]](#ref-dobson4e), [\[15\]](#ref-wikipedia_design_matrix):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> = \sum_{j=1}^{K} \beta_{j} {\mathbb{1}\mathopen{}\left(k = j\right)\mathclose{}}
> \tag{2.57}$$
>
> So $\beta_{k}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at level $k$.

> **NOTE:**
>
> **Example 2.7 (Cell means parametrization of diabetes treatment)** The model in [Table 2.17](#tbl-hers-dm-no-intcpt) uses the [cell means parametrization](#def-cell-means-parametrization). Its three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) glucose values of the three groups, so we read the mean for “insulin” ($X= 2$) from one coefficient:
>
> Show R code
>
> ``` downlit
> cell_coefs <- coef(hers_dm_lm2_no_int)
> cell_insulin <- cell_coefs[["treatmentinsulin"]]
> stopifnot(abs(cell_insulin - glucose_insulin) < 1e-8)
> cell_coefs
> #>    treatmentnone   treatmentpills treatmentinsulin 
> #>          138.982          156.582          167.487
> ```
>
> $$\hat{\beta}_{2} \approx 167.5 \text{ mg/dL}
> \tag{2.58}$$
>
> This value is the same mean that [Example 2.6](#exm-corner-point-parametrization) found by adding two coefficients. [Figure 2.12](#fig-cell-means-coefs) shows all three.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cell_heights <- cell_coefs[paste0("treatment", treatment_levels)]
> > tibble::tibble(
> >   treatment = treatment_factor,
> >   glucose = cell_heights
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = treatment, y = glucose) +
> >   ggplot2::geom_col(fill = "gray60") +
> >   ggplot2::labs(x = "Diabetes treatment", y = "Fasting glucose (mg/dL)")
> > ```
> >
> > [![Three bars from zero: about 139 for none, 167 for insulin, and 157 for pills. Each bar stands for one coefficient.](Linear-models-overview_files/figure-revealjs/cell-means-coefs-plot-1.png)](Linear-models-overview_files/figure-revealjs/cell-means-coefs-plot-1.png "Figure 2.12: The three coefficients of the cell means parametrization. Each bar is one coefficient, and it is also one estimated mean glucose value.")
> >
> > Figure 2.12: The three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [cell means parametrization](#def-cell-means-parametrization). Each bar is one coefficient, and it is also one [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose value.

> **NOTE:**
>
> **Theorem 2.1 (The least squares estimate of a cell mean is the sample mean of the cell)** Suppose that a model for the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_1, \ldots, y_{n}$ uses the [cell means parametrization](#def-cell-means-parametrization) of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $1, \ldots, K$, and has no other [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). Suppose that every level has at least one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let ${n_{k}}$ be the [number](https://morrison-lab.github.io/sds/data.html#def-count) of observations at level $k$.
>
> The [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_{k}$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the outcomes at level $k$:
>
> $$\hat{\beta}_{k} = \frac{1}{{n_{k}}} \sum_{i:\, x_i = k} y_i
> \tag{2.59}$$

> **NOTE:**
>
> *Proof*. The model’s [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) at [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $k$ is $\beta_{k}$. Group the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) by level:
>
> $$\operatorname{RSS}= \sum_{k=1}^{K} \sum_{i:\, x_i = k} {\mathopen{}\left(y_i - \beta_{k}\right)\mathclose{}}^2
> \tag{2.60}$$
>
> Each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_{k}$ appears in only one of the $K$ inner [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), so we can [minimize](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) each inner sum separately. The [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the inner sum for level $k$ is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_{k}} \sum_{i:\, x_i = k} {\mathopen{}\left(y_i - \beta_{k}\right)\mathclose{}}^2
> &= -2 \sum_{i:\, x_i = k} {\mathopen{}\left(y_i - \beta_{k}\right)\mathclose{}}
> && \text{(chain rule)}
> \\
> &= -2 \mathopen{}\left[\sum_{i:\, x_i = k} y_i - {n_{k}} \beta_{k}\right]\mathclose{}
> && \text{(add the } {n_{k}} \text{ terms)}
> \end{aligned}
> \tag{2.61}$$
>
> Set this [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) equal to 0, and solve for the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_{k}$:
>
> $$\begin{aligned}
> -2 \mathopen{}\left[\sum_{i:\, x_i = k} y_i - {n_{k}} \hat{\beta}_{k}\right]\mathclose{} &= 0
> && \text{(set to 0)}
> \\
> \sum_{i:\, x_i = k} y_i - {n_{k}} \hat{\beta}_{k} &= 0
> && \text{(divide by } {-2} \text{)}
> \\
> \sum_{i:\, x_i = k} y_i &= {n_{k}} \hat{\beta}_{k}
> && \text{(add } {n_{k}} \hat{\beta}_{k} \text{)}
> \\
> \frac{1}{{n_{k}}} \sum_{i:\, x_i = k} y_i &= \hat{\beta}_{k}
> && \text{(divide by } {n_{k}} \text{)}
> \end{aligned}
> \tag{2.62}$$
>
> To see that this value gives a [minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum), differentiate the last row of [Equation 2.61](#eq-cell-means-derivative) again:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_{k}} \mathopen{}\left\{-2 \mathopen{}\left[\sum_{i:\, x_i = k} y_i - {n_{k}} \beta_{k}\right]\mathclose{}\right\}\mathclose{}
> &= -2 \cdot\mathopen{}\left(-{n_{k}}\right)\mathclose{}
> && \text{(derivative of a line)}
> \\
> &= 2 {n_{k}}
> && \text{(multiply)}
> \end{aligned}
> \tag{2.63}$$
>
> This [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) is positive for every value of $\beta_{k}$, so the inner sum is a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) of $\beta_{k}$ ([second-derivative test for convexity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-hessian)). A [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) of a convex function gives its minimum ([result for convex functions](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary)), so $\hat{\beta}_{k}$ minimizes the inner sum.

> **NOTE:**
>
> **Example 2.8 (Estimated mean glucose is the sample mean in each treatment group)**
>
> According to [Theorem 2.1](#thm-cell-means-ols), the three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 2.17](#tbl-hers-dm-no-intcpt) are the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of glucose for the three [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cell_means_check <- hers_dm |>
> >   dplyr::summarize(.by = treatment, sample_mean = mean(glucose)) |>
> >   dplyr::arrange(treatment) |>
> >   dplyr::mutate(
> >     coef_name = paste0("treatment", treatment),
> >     coefficient = coef(hers_dm_lm2_no_int)[coef_name]
> >   )
> > cell_means_gap <- cell_means_check$coefficient - cell_means_check$sample_mean
> > stopifnot(abs(cell_means_gap) < 1e-8)
> >
> > cell_means_names <- c("Treatment", "Sample mean", "Coefficient")
> > cell_means_check |>
> >   dplyr::select(treatment, sample_mean, coefficient) |>
> >   knitr::kable(
> >     digits = 1,
> >     col.names = cell_means_names
> >   )
> > ```
> >
> > | Treatment | Sample mean | Coefficient |
> > |:----------|------------:|------------:|
> > | none      |       139.0 |       139.0 |
> > | pills     |       156.6 |       156.6 |
> > | insulin   |       167.5 |       167.5 |
> >
> > Table 2.20: Mean fasting glucose (mg/dL) by diabetes [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure): the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [cell means parametrization](#def-cell-means-parametrization)
>
> In [Table 2.20](#tbl-cell-means-ols), the coefficients and the sample means are equal. The model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) in [Table 2.16](#tbl-hers-dm-factor) gives the same three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), as [Example 2.6](#exm-corner-point-parametrization) and [Example 2.7](#exm-cell-means-parametrization) show.

There are more options; see Dobson and Barnett [\[1\]](#ref-dobson4e) §6.4.1 and the [`codingMatrices` package](https://CRAN.R-project.org/package=codingMatrices) [vignette](https://cran.r-project.org/web/packages/codingMatrices/vignettes/codingMatrices.pdf) (Venables [\[16\]](#ref-venablescodingMatrices)).

## 2.10 Ordinal covariates

We can create [ordinal variables](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in R using the [`ordered()`](https://rdrr.io/r/base/factor.html) function[^5]. In a [linear model](#def-lm-general-form), [`lm()`](https://rdrr.io/r/stats/lm.html) gives an ordered factor [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast), which use the order of the [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var). The default [treatment contrasts](https://morrison-lab.github.io/sds/data.html#def-reference-level) of an unordered factor ignore the order.

> **NOTE:**
>
> **Example 2.9 (Physical activity in the HERS data)**
>
> In the [HERS data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[3\]](#ref-vittinghoff2e), the `physact` variable records each participant’s physical activity compared with other women of the same age, as the participant reported it. Its five [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) run from 1 (much less active) to 5 (much more active):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers <- rmb::hers |> haven::zap_labels()
> > physact_means <- hers |>
> >   dplyr::filter(!is.na(LDL)) |>
> >   dplyr::summarize(
> >     participants = dplyr::n(),
> >     mean_ldl = mean(LDL),
> >     .by = physact
> >   ) |>
> >   dplyr::arrange(physact)
> > physact_means |> knitr::kable(digits = 1)
> > ```
> >
> > | physact | participants | mean_ldl |
> > |--------:|-------------:|---------:|
> > |       1 |          197 |    143.7 |
> > |       2 |          499 |    145.9 |
> > |       3 |          914 |    145.3 |
> > |       4 |          837 |    145.1 |
> > |       5 |          305 |    143.6 |
> >
> > Table 2.21: Number of participants with an LDL cholesterol measurement, and their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL (mg/dL), at each [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) of physical activity.
>
> We make `physact` an ordered factor and fit a [linear model](#def-lm-general-form):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers <- hers |>
> >   dplyr::mutate(physact_ord = ordered(physact))
> > lm_physact <- lm(LDL ~ physact_ord, data = hers)
> > lm_physact |>
> >   parameters::model_parameters() |>
> >   parameters::print_md()
> > ```
> >
> > | Parameter                | Coefficient |  SE  |      95% CI      | t(2747) |    p    |
> > |:-------------------------|:-----------:|:----:|:----------------:|:-------:|:-------:|
> > | (Intercept)              |   144.71    | 0.85 | (143.05, 146.38) | 170.10  | \< .001 |
> > | physact ord (linear)     |    -0.31    | 2.29 |  (-4.80, 4.18)   |  -0.14  |  0.892  |
> > | physact ord (quadratic)  |    -1.86    | 2.05 |  (-5.88, 2.15)   |  -0.91  |  0.363  |
> > | physact ord (cubic)      |    0.47     | 1.74 |  (-2.94, 3.89)   |  0.27   |  0.785  |
> > | physact ord (4th degree) |    -0.58    | 1.42 |  (-3.36, 2.21)   |  -0.40  |  0.686  |
> >
> > Table 2.22: [Linear model](#def-lm-general-form) for LDL cholesterol (mg/dL) by physical activity [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var), with [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast).
>
> The linear, [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial), [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial), and fourth-degree [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) describe how the five [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) vary with the level. The linear one describes a straight-line trend, and the others describe departures from that line.

> **NOTE:**
>
> **Theorem 2.2 (The linear polynomial contrast is a multiple of the slope through the level means)** Let an [ordinal covariate](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) have $K \ge 2$ [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var), coded $1, \ldots, K$, and let $\mu_j$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at level $j$. Suppose that a [linear model](#def-lm-general-form) has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast) with weights $w_{dj}$:
>
> $$\mu_j = \beta_0 + \sum_{d=1}^{K-1} \beta_d w_{dj}
> \tag{2.64}$$
>
> Suppose that the weights of each contrast add to 0, and that the weights form [orthonormal vectors](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthonormal-vectors). Let $m$ be the mean of the codes, $(K + 1)/2$, and suppose that the weights of the linear contrast are
>
> $$w_{1j} = \frac{j - m}{s}, \qquad s \stackrel{\text{def}}{=}\sqrt{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \tag{2.65}$$
>
> Let $b$ be the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) the [least-squares line](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) through the $K$ [points](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $(j, \mu_j)$. Then the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the linear contrast is $s$ times $b$:
>
> $$\beta_1 = s \, b
> \tag{2.66}$$

> **NOTE:**
>
> *Proof*. First, we show that $\beta_1$ is the linear [contrast](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast) of the [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> \sum_{j=1}^{K} w_{1j} \mu_j
> &= \sum_{j=1}^{K} w_{1j} \mathopen{}\left(\beta_0 + \sum_{d=1}^{K-1} \beta_d w_{dj}\right)\mathclose{}
> \\ &\quad \text{(substitute the model)}
> \\
> &= \beta_0 \sum_{j=1}^{K} w_{1j} + \sum_{j=1}^{K} \sum_{d=1}^{K-1} \beta_d w_{1j} w_{dj}
> \\ &\quad \text{(distribute)}
> \\
> &= \beta_0 \sum_{j=1}^{K} w_{1j} + \sum_{d=1}^{K-1} \beta_d \sum_{j=1}^{K} w_{1j} w_{dj}
> \\ &\quad \text{(add over } j \text{ first)}
> \\
> &= \beta_0 \cdot 0 + \sum_{d=1}^{K-1} \beta_d \sum_{j=1}^{K} w_{1j} w_{dj}
> \\ &\quad \text{(the linear weights add to 0)}
> \\
> &= \beta_0 \cdot 0 + \beta_1
> \\ &\quad \text{(the weights are orthonormal)}
> \\
> &= \beta_1
> \\ &\quad \text{(multiply by 0, and add 0)}
> \end{aligned}
> \tag{2.67}$$
>
> Because the weights form [orthonormal vectors](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthonormal-vectors), the last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over $j$ is 1 for the linear contrast and 0 for every other contrast.
>
> Next, we rewrite the [least-squares slope](https://morrison-lab.github.io/sds/correlation-regression.html#thm-ols-slr). Let ${\bar{\mu}}$ be the average of $\mu_1, \ldots, \mu_K$. Then:
>
> $$\begin{aligned}
> b
> &= \frac{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} {\mathopen{}\left(\mu_j - {\bar{\mu}}\right)\mathclose{}}}{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \\ &\quad \text{(least-squares slope)}
> \\
> &= \frac{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} \mu_j - {\bar{\mu}} \sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}}{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \\ &\quad \text{(distribute)}
> \\
> &= \frac{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} \mu_j - {\bar{\mu}} \cdot 0}{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \\ &\quad \text{(deviations from the mean add to 0)}
> \\
> &= \frac{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} \mu_j}{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \\ &\quad \text{(subtract 0)}
> \\
> &= \frac{1}{s^2} \sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} \mu_j
> \\ &\quad \text{(definition of } s \text{)}
> \end{aligned}
> \tag{2.68}$$
>
> Finally, we combine [Equation 2.67](#eq-linear-polynomial-contrast-first) and [Equation 2.68](#eq-linear-polynomial-contrast-slope):
>
> $$\begin{aligned}
> \beta_1
> &= \sum_{j=1}^{K} w_{1j} \mu_j
> && \text{(linear contrast of the means)}
> \\
> &= \frac{1}{s} \sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}} \mu_j
> && \text{(substitute the linear weights)}
> \\
> &= \frac{1}{s} \cdot s^2 \, b
> && \text{(substitute the slope)}
> \\
> &= s \, b
> && \text{(divide by } s \text{)}
> \end{aligned}
> \tag{2.69}$$

> **NOTE:**
>
> **Example 2.10 (Trend in LDL cholesterol across physical activity levels)** In [Example 2.9](#exm-ordinal-variable), the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has $K = 5$ [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var), coded 1 to 5. The mean of the codes is 3, so the factor $s$ in [Theorem 2.2](#thm-linear-polynomial-contrast) is:
>
> $$\begin{aligned}
> s
> &= \sqrt{{\mathopen{}\left(1 - 3\right)\mathclose{}}^{2} + {\mathopen{}\left(2 - 3\right)\mathclose{}}^{2} + {\mathopen{}\left(3 - 3\right)\mathclose{}}^{2} + {\mathopen{}\left(4 - 3\right)\mathclose{}}^{2} + {\mathopen{}\left(5 - 3\right)\mathclose{}}^{2}}
> \\ &\quad \text{(definition of } s \text{)}
> \\
> &= \sqrt{4 + 1 + 0 + 1 + 4}
> \\ &\quad \text{(square each deviation)}
> \\
> &= \sqrt{10}
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{2.70}$$
>
> The model has as many [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) as levels, so its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) are the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) in [Table 2.21](#tbl-hers-ordinal). Dividing the linear coefficient and its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) by $s$ gives the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) the line through the five sample means:
>
> Show R code
>
> ``` downlit
> scale_factor <- sqrt(10)
> linear_term <- "physact_ord.L"
> linear_ci <- confint(lm_physact)[linear_term, ]
> slope_per_level <- c(
>   estimate = coef(lm_physact)[[linear_term]],
>   lower = linear_ci[[1]],
>   upper = linear_ci[[2]]
> ) / scale_factor
> round(slope_per_level, 2)
> #> estimate    lower    upper 
> #>    -0.10    -1.52     1.32
> means_line <- lm(mean_ldl ~ physact, data = physact_means)
> line_slope <- coef(means_line)[["physact"]]
> stopifnot(abs(line_slope - slope_per_level[["estimate"]]) < 1e-6)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > physact_se <- sigma(lm_physact) / sqrt(physact_means$participants)
> > residual_df <- df.residual(lm_physact)
> > t_critical <- qt(0.975, df = residual_df)
> > physact_means |>
> >   dplyr::mutate(
> >     lower = mean_ldl - t_critical * physact_se,
> >     upper = mean_ldl + t_critical * physact_se
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = physact, y = mean_ldl) +
> >   ggplot2::geom_abline(
> >     intercept = coef(means_line)[[1]],
> >     slope = line_slope,
> >     color = "#0072B2"
> >   ) +
> >   ggplot2::geom_pointrange(ggplot2::aes(ymin = lower, ymax = upper)) +
> >   ggplot2::labs(
> >     x = "Physical activity level",
> >     y = "Mean LDL (mg/dL)"
> >   )
> > ```
> >
> > [![Five dots, one for the mean LDL cholesterol at each physical activity level, all between 143 and 147 mg/dL, with a nearly flat straight line through them. Vertical bars of about 5 to 10 mg/dL surround the dots and overlap.](Linear-models-overview_files/figure-revealjs/hers-ordinal-plot-1.png)](Linear-models-overview_files/figure-revealjs/hers-ordinal-plot-1.png "Figure 2.13: Mean LDL cholesterol at each physical activity level in the HERS data, with 95% confidence intervals from the linear model, and the least-squares line through the five sample means.")
> >
> > Figure 2.13: [Mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL cholesterol at each physical activity [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) in the [HERS data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from the [linear model](#def-lm-general-form), and the [least-squares line](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) through the five [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> [Figure 2.13](#fig-linear-polynomial-contrast) shows that this line barely falls. The trend is -0.1 mg/dL per level. Its 95% confidence interval runs from -1.5 to 1.3 mg/dL per level, so it includes 0. It also includes trends of about 1 mg/dL per level in either direction.

> **NOTE:**
>
> When working with [ordinal covariates](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in linear models:
>
> 1.  Use [`ordered()`](https://rdrr.io/r/base/factor.html) or `factor(ordered = TRUE)` to create the variable
> 2.  Consider using polynomial contrasts (`contr.poly`) which respect ordering
> 3.  Alternatively, treat the ordinal variable as numeric if equal spacing is reasonable
> 4.  Check `?codingMatrices::contr.diff` for additional contrast options
>
> See Dobson and Barnett [\[1, Sec. 2.4.4, p. 43\]](#ref-dobson4e) and Vittinghoff et al. [\[3, Sec. 4.3.5, pp. 84–87\]](#ref-vittinghoff2e) for more details on contrasts for ordinal variables.

# 3 Two readings of an interaction coefficient

The solution to [Exercise 2.11](#exr-interaction-coef) reads the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) as a [difference of](#def-coef-interp-procedure) [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope): how much steeper is one line than the other? We can also read it as a [slope of differences](#def-coef-interp-procedure): how fast does the gap between the lines change? [Theorem 3.1](#thm-intxn-two-readings) shows that both readings give the same number.

> **NOTE:**
>
> **Theorem 3.1 (The interaction coefficient is a difference of slopes and a slope of differences)** In [Model 2.20](#eq-BW-lm-interact), let $\mu(m,a) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid M=m, A=a\right]\mathclose{}}}$ be the mean birthweight for sex [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $m$ ($1$ for males and $0$ for females) and gestational age $a$. Let $\delta(a) \stackrel{\text{def}}{=}\mu(1,a) - \mu(0,a)$ be the [difference](#def-coef-interp-procedure) in mean birthweight between males and females with gestational age $a$. Then the [slope of](#def-coef-interp-procedure) $\delta$ is the difference between the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for males and the slope for females, and both are equal to $\beta_{AM}$:
>
> $$\frac{d }{d a}\delta(a)
> = \frac{\partial}{\partial a}\mu(1,a) - \frac{\partial}{\partial a}\mu(0,a)
> = \beta_{AM}
> \tag{3.1}$$

> **NOTE:**
>
> *Proof*. The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of a [difference](#def-coef-interp-procedure) is the [difference of](#def-coef-interp-procedure) the derivatives, which gives the first equality in [Equation 3.1](#eq-intxn-two-readings):
>
> $$\begin{aligned}
> \frac{d }{d a}\delta(a)
> &= \frac{\partial}{\partial a}\mathopen{}\left(\mu(1,a) - \mu(0,a)\right)\mathclose{}
> && \text{(definition of } \delta\text{)}
> \\
> &= \frac{\partial}{\partial a}\mu(1,a) - \frac{\partial}{\partial a}\mu(0,a)
> && \text{(linearity)}
> \end{aligned}
> \tag{3.2}$$
>
> To show the second equality, we first simplify $\delta(a)$:
>
> $$\begin{aligned}
> \delta(a)
> &= \mu(1,a) - \mu(0,a)
> \\
> &= \mathopen{}\left(\beta_0 + \beta_A a + \beta_M \cdot 1 + \beta_{AM} (a \cdot 1)\right)\mathclose{}
> \\
> &\quad - \mathopen{}\left(\beta_0 + \beta_A a + \beta_M \cdot 0 + \beta_{AM} (a \cdot 0)\right)\mathclose{}
> \\ &\quad \text{(the model)}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_A a + \beta_M + \beta_{AM} a\right)\mathclose{}
> - \mathopen{}\left(\beta_0 + \beta_A a\right)\mathclose{}
> \\ &\quad \text{(multiply)}
> \\
> &= \beta_M + \beta_{AM} a
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{3.3}$$
>
> Then we [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative):
>
> $$\begin{aligned}
> \frac{d }{d a}\delta(a)
> &= \frac{d }{d a}\mathopen{}\left(\beta_M + \beta_{AM} a\right)\mathclose{}
> && \text{(the simplified difference)}
> \\
> &= \frac{d }{d a}\beta_M + \frac{d }{d a}\mathopen{}\left(\beta_{AM} a\right)\mathclose{}
> && \text{(linearity)}
> \\
> &= 0 + \beta_{AM}
> && \text{(differentiate each term)}
> \\
> &= \beta_{AM}
> \end{aligned}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.1 (Two readings of the birthweight interaction)**
>
> Show R code
>
> ``` downlit
> b2 <- coef(bw_lm2)
> slope_f <- round(b2[["age"]], 1)
> slope_m <- round(b2[["age"]] + b2[["sexmale:age"]], 1)
> gap_at <- function(age) b2[["sexmale"]] + b2[["sexmale:age"]] * age
> gap_36 <- round(gap_at(36), 1)
> gap_40 <- round(gap_at(40), 1)
> ci <- round(confint(bw_lm2)["sexmale:age", ])
> ```
>
> [Figure 3.1](#fig-intxn-two-readings) shows both readings of $\hat{\beta}_{AM}$ in the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) ([Table 2.4](#tbl-bw-model-coefs-interact)).
>
> *[Difference of](#def-coef-interp-procedure) [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope)* (left panel): mean birthweight rises by 112 grams per week among males and by 130.4 grams per week among females. The [difference](#def-coef-interp-procedure) is
>
> $$\hat{\beta}_{AM} = 112 - 130.4 = -18.4
> \text{ grams per week.}
> \tag{3.5}$$
>
> *[Slope of differences](#def-coef-interp-procedure)* (right panel): the gap between the lines is 210 grams at 36 weeks and 136.3 grams at 40 weeks. The gap changes at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of
>
> $$\hat{\beta}_{AM} = \frac{136.3 - 210}{40 - 36} = -18.4
> \text{ grams per week.}
> \tag{3.6}$$
>
> In this model, males are heavier than females on average at both ages, and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) gap narrows by about 18 grams with each extra week. The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) don’t settle the direction of this change: the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for $\beta_{AM}$ runs from -106 to 69 grams per week, which includes 0 (parallel lines).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > panels <- c("Mean birthweight", "Gap: male minus female")
> > ages <- seq(min(bw$age), max(bw$age), by = 0.1)
> > lines_df <- expand.grid(age = ages, sex = c("female", "male"))
> > lines_df$grams <- predict(bw_lm2, newdata = lines_df)
> > lines_df$panel <- factor(panels[1], levels = panels)
> >
> > gap_rows <- cbind(0, 1, 0, ages)
> > colnames(gap_rows) <- names(b2)
> > gap_se <- sqrt(rowSums((gap_rows %*% vcov(bw_lm2)) * gap_rows))
> > t_crit <- qt(0.975, df = df.residual(bw_lm2))
> > gap_df <- data.frame(
> >   age = ages,
> >   grams = gap_at(ages),
> >   lower = gap_at(ages) - t_crit * gap_se,
> >   upper = gap_at(ages) + t_crit * gap_se,
> >   panel = factor(panels[2], levels = panels)
> > )
> >
> > marks <- data.frame(age = c(36, 38, 40))
> > marks$gap <- gap_at(marks$age)
> > marks$female <- predict(bw_lm2, newdata = data.frame(marks, sex = "female"))
> > marks_left <- cbind(marks, panel = factor(panels[1], levels = panels))
> > marks_right <- cbind(marks, panel = factor(panels[2], levels = panels))
> >
> > ggplot() +
> >   geom_ribbon(
> >     aes(x = age, ymin = lower, ymax = upper),
> >     data = gap_df,
> >     alpha = 0.2
> >   ) +
> >   geom_line(aes(x = age, y = grams), data = gap_df) +
> >   geom_segment(
> >     aes(x = age, xend = age, y = 0, yend = gap),
> >     data = marks_right,
> >     linetype = "dashed"
> >   ) +
> >   geom_point(aes(x = age, y = gap), data = marks_right) +
> >   geom_line(aes(x = age, y = grams, colour = sex), data = lines_df) +
> >   geom_segment(
> >     aes(x = age, xend = age, y = female, yend = female + gap),
> >     data = marks_left,
> >     linetype = "dashed"
> >   ) +
> >   facet_wrap(~panel, scales = "free_y") +
> >   labs(x = "Gestational age (weeks)", y = "Grams", colour = "Sex") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels against gestational age from 35 to 42 weeks. In the left panel, two rising lines show mean birthweight. The line for males is higher, the line for females is steeper, and three dashed vertical segments between the lines get shorter with age. In the right panel, a falling line shows the gap, from about 230 grams at 35 weeks to about 100 grams at 42 weeks. Its confidence band is wide and includes 0 at most ages.](Linear-models-overview_files/figure-revealjs/intxn-two-readings-plot-1.png)](Linear-models-overview_files/figure-revealjs/intxn-two-readings-plot-1.png "Figure 3.1: Mean birthweight by sex, and the gap between the sexes, in the fitted interaction model. Left: the two lines from Model 2.20. Dashed segments mark the gaps between the lines at 36, 38, and 40 weeks. Right: the same gaps, plotted against gestational age, with a 95% confidence band.")
> >
> > Figure 3.1: Mean birthweight by sex, and the gap between the sexes, in the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model. Left: the two lines from [Model 2.20](#eq-BW-lm-interact). Dashed segments mark the gaps between the lines at 36, 38, and 40 weeks. Right: the same gaps, plotted against gestational age, with a 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> *Remark 3.1* (Choosing a reading). [Theorem 3.1](#thm-intxn-two-readings) gives two readings of one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and they answer different questions. The [difference of](#def-coef-interp-procedure) [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) compares the association between age and birthweight across the sexes. The [slope of differences](#def-coef-interp-procedure) describes how the [difference](#def-coef-interp-procedure) between the sexes depends on age. Choose the reading that matches the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) you are studying.
>
> The first equality in [Equation 3.1](#eq-intxn-two-readings) doesn’t use the straight lines in the model, as [Equation 3.2](#eq-intxn-swap) shows. It holds for every [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) $\mu(m,a)$ that has a slope with respect to $a$. The straight lines are what make the common value a single number, $\beta_{AM}$, instead of a function of $a$.

> **NOTE:**
>
> **Exercise 3.1 (Finding the age with no estimated gap)** [Table 2.4](#tbl-bw-model-coefs-interact) shows the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).
>
> At what gestational age does the fitted model give males and females the same mean birthweight?

> **NOTE:**
>
> *Solution 3.1* (Finding the age with no estimated gap).
>
> Show R code
>
> ``` downlit
> zero_age <- -b2[["sexmale"]] / b2[["sexmale:age"]]
> ```
>
> By [Equation 3.3](#eq-intxn-gap), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) gap is $\hat{\beta}_M + \hat{\beta}_{AM} a$. We set it to 0 and solve for $a$:
>
> $$\begin{aligned}
> \hat{\beta}_M + \hat{\beta}_{AM} a &= 0
> \\
> \hat{\beta}_{AM} a &= -\hat{\beta}_M
> && \text{(subtract } \hat{\beta}_M\text{)}
> \\
> a &= -\frac{\hat{\beta}_M}{\hat{\beta}_{AM}}
> && \text{(divide by } \hat{\beta}_{AM}\text{)}
> \\
> &= -\frac{873}{-18.42}
> && \text{(estimates)}
> \\
> &= 47.4
> \end{aligned}
> \tag{3.7}$$
>
> The [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) cross at 47.4 weeks. This age is an extrapolation: the gestational ages in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) run from 35 to 42 weeks.

# 4 Fitting linear models

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Linear Regression, Clearly Explained!!!*](https://www.youtube.com/watch?v=nk2CQITm_eo) explains fitting a line by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), $R^2$, and the $p$-value for $R^2$ [\[17\]](#ref-starmer-statquest).

In EPI 203 and [our review of MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-intro-MLEs), we learned how to fit outcome-only models of the form ${{\mathbb{p}\mathopen{}\left(Y= y \mid\theta\right)\mathclose{}}}$ to [iid](https://morrison-lab.github.io/pds/independence.html#def-iid) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}= \mathopen{}\left(y_1, \ldots, y_{n}\right)\mathclose{}$ using [maximum likelihood estimation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).

Now, we apply the same procedure to [linear regression models](#def-lm-general-form):

## 4.1 Log-likelihood

> **NOTE:**
>
> **Proposition 4.1 (The log-likelihood of one observation is a constant minus its squared error, divided by twice the residual variance)**
>
> In a [Gaussian linear regression model](#def-lm-general-form) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$, let $y_i$ be the [observed outcome](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ be its [covariate vector](../chapters/Intro-to-GLMs.llms.md#def-predictors), and let $\varepsilon_i$ be its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean):
>
> $$\varepsilon_i \stackrel{\text{def}}{=}y_i - \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-informal-definitions: allow: writes out the error that the log-likelihood uses -->
> \tag{4.1}$$
>
> Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of observation $i$ is a constant minus $\varepsilon_i^2$ divided by $2\sigma^2$, where the constant does not depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\ell_i = -\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2}\varepsilon_i^2
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var), so the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-obs) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) at $y_i$. [Definition 2.1](#def-lm-general-form) says that this density is [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), with [mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$:
>
> $$\begin{aligned}
> \mathcal{L}_i
> &= {{\mathbb{p}\mathopen{}\left(Y_i = y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}
> \\ &\quad \text{(definition of the likelihood)}
> \\
> &= \mathopen{}\left(2\pi\sigma^2\right)\mathclose{}^{-1/2} {\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2}{\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}^{2}\right\}\mathclose{}}
> \\ &\quad \text{(Gaussian density)}
> \\
> &= \mathopen{}\left(2\pi\sigma^2\right)\mathclose{}^{-1/2} {\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2}\varepsilon_i^2\right\}\mathclose{}}
> \\ &\quad \text{(definition of the error)}
> \end{aligned}
> \tag{4.3}$$
>
> Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log):
>
> $$\begin{aligned}
> \ell_i
> &= {\operatorname{log}\mathopen{}\left\{\mathcal{L}_i\right\}\mathclose{}}
> \\ &\quad \text{(definition of the log-likelihood)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mathopen{}\left(2\pi\sigma^2\right)\mathclose{}^{-1/2} {\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2}\varepsilon_i^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(substitute the likelihood)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mathopen{}\left(2\pi\sigma^2\right)\mathclose{}^{-1/2}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2}\varepsilon_i^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a product)}
> \\
> &= -\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\frac{1}{2\sigma^2}\varepsilon_i^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a power)}
> \\
> &= -\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(the logarithm undoes the exponential function)}
> \end{aligned}
> \tag{4.4}$$

> **NOTE:**
>
> **Theorem 4.1 (The linear regression log-likelihood is a constant minus the sum of squared errors, divided by twice the residual variance)** In a [Gaussian linear regression model](#def-lm-general-form) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [observed outcomes](https://morrison-lab.github.io/pds/random-variables.html#def-realization), let $\mathbf{X}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), and let $\varepsilon_i$ be the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) of observation $i$. Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is a constant minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $\varepsilon_i^2$ divided by $2\sigma^2$, where the constant does not depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2\right)\mathclose{}}
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2}\sum_{i=1}^n\varepsilon_i^2
> \\
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2} \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{\top}}_{1 \times n} \underbrace{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}_{n\times 1} % <!-- check-macro-expansions: allow: the vector of errors written out as a derivation step -->
> \end{aligned}
> \tag{4.5}$$

> **NOTE:**
>
> *Proof*. The [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) given their [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), so the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is the product of the likelihoods $\mathcal{L}_i$ of the observations:
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2\right)\mathclose{}}
> &= {{\mathbb{p}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(definition of the likelihood)}
> \\
> &= \prod_{i=1}^n\mathcal{L}_i
> \\ &\quad \text{(independent observations)}
> \end{aligned}
> \tag{4.6}$$
>
> Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), and use [Proposition 4.1](#prp-linreg-loglik-i) for each observation:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2\right)\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{{\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of the log-likelihood)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^n\mathcal{L}_i\right\}\mathclose{}}
> \\ &\quad \text{(substitute the product)}
> \\
> &= \sum_{i=1}^n{\operatorname{log}\mathopen{}\left\{\mathcal{L}_i\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a product)}
> \\
> &= \sum_{i=1}^n\ell_i
> \\ &\quad \text{(definition of one observation's log-likelihood)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left(-\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} -\frac{1}{2\sigma^2}\varepsilon_i^2\right)\mathclose{}
> \\ &\quad \text{(log-likelihood of one observation)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left(-\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}\right)\mathclose{} - \sum_{i=1}^n\frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(split the sum)}
> \\
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \sum_{i=1}^n\frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(add } n\text{ equal terms)}
> \\
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2}\sum_{i=1}^n\varepsilon_i^2
> \\ &\quad \text{(factor out the constant)}
> \end{aligned}
> \tag{4.7}$$
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean). Its entries are $\varepsilon_i = y_i - \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$, so $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, and:
>
> $$\begin{aligned}
> \sum_{i=1}^n\varepsilon_i^2
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> \\ &\quad \text{(definition of the dot product)}
> \\
> &= \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{\top}}_{1 \times n} \underbrace{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}_{n\times 1} % <!-- check-macro-expansions: allow: the vector of errors written out as a derivation step -->
> \\ &\quad \text{(substitute the vector of errors)}
> \end{aligned}
> \tag{4.8}$$

> **NOTE:**
>
> **Example 4.1 (Log-likelihood of the birthweight model)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), we evaluate the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) at the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ and at $\sigma^2= 27184$ g$^2$, the average of $\varepsilon_i^2$ at those coefficients, which is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\sigma^2$:
>
> Show R code
>
> ``` downlit
> ll_eps <- bw$weight - fitted(bw_lm2)
> ll_var <- mean(ll_eps^2)
> ll_i <- -log(2 * pi * ll_var) / 2 - ll_eps^2 / (2 * ll_var)
> ll_i[[1]]
> #> [1] -6.5956
> sum(ll_i)
> #> [1] -156.579
> logLik(bw_lm2)
> #> 'log Lik.' -156.579 (df=5)
> ```
>
> At these values, the girl born at 36 weeks who weighed 2729 g has $\varepsilon_1 = 176.3$ g, so she contributes $\ell_1 = -6.60$. The 24 contributions add up to $\ell= -156.58$, which is the value that [`logLik()`](https://rdrr.io/r/stats/logLik.html) reports.

> **NOTE:**
>
> *Remark 4.1* (The same result for any mean function). [Theorem 1 in Least Squares and Maximum Likelihood (Statistics for Data Science)](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-gaussian-loglik-rss) gives this [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) for every [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) model with one shared [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), whether or not its mean is a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

## 4.2 Derivatives of the log-likelihood

### 4.2.1 Score function

> **NOTE:**
>
> **Theorem 4.2 (The linear regression score function is the transposed design matrix times the error vector, divided by the residual variance)** In a [Gaussian linear regression model](#def-lm-general-form) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$, let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, and let $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i$. Then the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [covariate vectors](../chapters/Intro-to-GLMs.llms.md#def-predictors), each times its observation’s error, divided by the residual variance $\sigma^2$. This sum is the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) design matrix times the vector of errors:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{1}{\sigma^2} \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{\varepsilon_i}_{1 \times 1}
> \\
> &= \frac{1}{\sigma^2} \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}
> \end{aligned}
> \tag{4.9}$$

> **NOTE:**
>
> *Proof*. Start with the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) of the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mu_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$:
>
> $$\begin{aligned}
> \frac{\partial \mu_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \frac{\partial \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(definition of the conditional mean)}
> \\
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> && \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= \underbrace{\mathbb{I}}_{(p+1) \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1}
> && \text{(derivative of a vector by itself)}
> \\
> &= \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1}
> && \text{(multiply by the identity matrix)}
> \end{aligned}
> \tag{4.10}$$
>
> The gradient of the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i$ follows:
>
> $$\begin{aligned}
> \frac{\partial \varepsilon_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\mathopen{}\left(y_i - \mu_i\right)\mathclose{}}
> && \text{(definition of the error)}
> \\
> &= \frac{\partial y_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \frac{\partial \mu_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(linearity of differentiation)}
> \\
> &= \mathbf{0}_{(p+1) \times 1} - \frac{\partial \mu_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(} y_i \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -\frac{\partial \mu_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(additive identity)}
> \\
> &= -\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i
> && \text{(gradient of the conditional mean)}
> \end{aligned}
> \tag{4.11}$$
>
> The [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ of observation $i$ is the gradient of its [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_i$, which [Equation 4.2](#eq-linreg-loglik-i) gives:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{\partial \ell_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \\ &\quad \text{(definition of the score)}
> \\
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left(-\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{1}{2\sigma^2}\varepsilon_i^2\right)\mathclose{}
> \\ &\quad \text{(substitute the log-likelihood of one observation)}
> \\
> &= -\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(linearity of differentiation)}
> \\
> &= \mathbf{0}_{(p+1) \times 1} - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(the first term does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{1}{2\sigma^2}\varepsilon_i^2
> \\ &\quad \text{(additive identity)}
> \\
> &= -\frac{1}{2\sigma^2} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\varepsilon_i^2
> \\ &\quad \text{(constant multiple rule)}
> \\
> &= -\frac{1}{2\sigma^2} \cdot 2 \frac{\partial \varepsilon_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \varepsilon_i
> \\ &\quad \text{(chain rule)}
> \\
> &= -\frac{1}{\sigma^2} \frac{\partial \varepsilon_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \varepsilon_i
> \\ &\quad \text{(} 2 / 2 = 1 \text{)}
> \\
> &= -\frac{1}{\sigma^2} \mathopen{}\left(-\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{} \varepsilon_i % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> \\ &\quad \text{(gradient of the error)}
> \\
> &= \frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
> \\ &\quad \text{(multiply the two negative signs)}
> \end{aligned}
> \tag{4.12}$$
>
> Add up the scores of the observations:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{\partial \ell}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \\ &\quad \text{(definition of the score function)}
> \\
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\ell_i
> \\ &\quad \text{(the log-likelihood is a sum over observations)}
> \\
> &= \sum_{i=1}^n\frac{\partial \ell_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \\ &\quad \text{(linearity of differentiation)}
> \\
> &= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \\ &\quad \text{(definition of the score of one observation)}
> \\
> &= \sum_{i=1}^n\frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
> \\ &\quad \text{(score of one observation)}
> \\
> &= \frac{1}{\sigma^2} \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
> \\ &\quad \text{(factor out } \frac{1}{\sigma^2} \text{)}
> \\
> &= \frac{1}{\sigma^2} \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}
> \\ &\quad \text{(the columns of } {\mathbf{X}}^{\top} \text{ are the } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{)}
> \end{aligned}
> \tag{4.13}$$

> **NOTE:**
>
> **Example 4.2 (Score of the birthweight model at two sets of coefficients)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), with the same $\sigma^2= 27184$ g$^2$ as in [Example 4.1](#exm-linreg-loglik), we evaluate the [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) at the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and again after adding 100 g to the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept):
>
> Show R code
>
> ``` downlit
> score_x <- model.matrix(bw_lm2)
> score_var <- mean(resid(bw_lm2)^2)
> score_at <- function(beta) {
>   drop(crossprod(score_x, bw$weight - score_x %*% beta)) / score_var
> }
> score_shifted <- score_at(coef(bw_lm2) + c(100, 0, 0, 0))
> cbind(
>   fitted = round(score_at(coef(bw_lm2)), 6),
>   intercept_plus_100 = score_shifted
> )
> #>             fitted intercept_plus_100
> #> (Intercept)      0         -0.0882861
> #> sexmale          0         -0.0441430
> #> age              0         -3.4026925
> #> sexmale:age      0         -1.6921498
> ```
>
> At the fitted coefficients, every entry rounds to zero. After the shift, every predicted mean is 100 g higher, so the first entry is $24 \times (-100) / 27184 = -0.088$. It is negative, so lowering the intercept term would raise the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).

### 4.2.2 Hessian

> **NOTE:**
>
> **Theorem 4.3 (The linear regression Hessian is minus the transposed design matrix times the design matrix, divided by the residual variance)** In a [Gaussian linear regression model](#def-lm-general-form) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$, let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$. Then the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [outer products](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) of the [covariate vectors](../chapters/Intro-to-GLMs.llms.md#def-predictors) with themselves, divided by the residual variance $\sigma^2$. This sum is the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) design matrix times the design matrix:
>
> $$\begin{aligned}
> \ell''
> &= -\frac{1}{\sigma^2} \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}}_{(p+1) \times (p+1)}
> \\
> &= -\frac{1}{\sigma^2} \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
> \end{aligned}
> \tag{4.14}$$

> **NOTE:**
>
> *Proof*. The [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) $\ell''_i$ of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is the [row vector derivative](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-row-vector-derivative) of its [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score), which [Equation 4.12](#eq-linreg-score-i) gives:
>
> $$\begin{aligned}
> \ell''_i
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(definition of the Hessian)}
> \\
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> && \text{(score of one observation)}
> \\
> &= \frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \frac{\partial \varepsilon_i}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(} \sigma^2\text{ and } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \text{ do not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= \frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \mathopen{}\left(-{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}\right)\mathclose{} % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> && \text{(transposed gradient of the error)}
> \\
> &= -\frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}
> && \text{(factor out } -1 \text{)}
> \end{aligned}
> \tag{4.15}$$
>
> Add up the Hessians of the observations:
>
> $$\begin{aligned}
> \ell''
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(definition of the Hessian)}
> \\
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> && \text{(the score is a sum over observations)}
> \\
> &= \sum_{i=1}^n\frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> && \text{(linearity of differentiation)}
> \\
> &= \sum_{i=1}^n\ell''_i
> && \text{(definition of } \ell''_i \text{)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left(-\frac{1}{\sigma^2} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}\right)\mathclose{} % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> && \text{(Hessian of one observation)}
> \\
> &= -\frac{1}{\sigma^2} \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}
> && \text{(factor out } -\frac{1}{\sigma^2} \text{)}
> \\
> &= -\frac{1}{\sigma^2} \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
> && \text{(the rows of } \mathbf{X}\text{ are the } {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \text{)}
> \end{aligned}
> \tag{4.16}$$

> **NOTE:**
>
> **Example 4.3 (Hessian of the birthweight model)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), we replace $\sigma^2$ in the [Hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) by $\hat{\sigma}^2 = 32621$ g$^2$. This [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) divides the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $\varepsilon_i^2$ by $24 - 4 = 20$, not by 24 as in [Example 4.1](#exm-linreg-loglik), because R uses it for [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error):
>
> Show R code
>
> ``` downlit
> hess_bw <- -crossprod(model.matrix(bw_lm2)) / sigma(bw_lm2)^2
> hess_bw
> #>              (Intercept)      sexmale        age sexmale:age
> #> (Intercept) -0.000735717 -0.000367859 -0.0283558  -0.0141012
> #> sexmale     -0.000367859 -0.000367859 -0.0141012  -0.0141012
> #> age         -0.028355770 -0.014101248 -1.0952071  -0.5417332
> #> sexmale:age -0.014101248 -0.014101248 -0.5417332  -0.5417332
> sqrt(diag(solve(-hess_bw)))
> #> (Intercept)     sexmale         age sexmale:age 
> #>   1163.6015   1611.3309     29.9983     41.7558
> sqrt(diag(vcov(bw_lm2)))
> #> (Intercept)     sexmale         age sexmale:age 
> #>   1163.6015   1611.3309     29.9983     41.7558
> ```
>
> The entry for the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) is $-24 / 32621 = -0.000736$. The [square roots](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the diagonal of ${\mathopen{}\left(-\ell''\right)\mathclose{}}^{-1}$ are the [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) that R reports: for the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for girls, both are 30 g per week.

### 4.2.3 Alternative approach using matrix derivatives

We can also find the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) and [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) directly in matrix-vector form, without differentiating and summing term by term for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).

> **NOTE:**
>
> **Lemma 4.1 (The sum of squared errors is a quadratic polynomial in the coefficients)**
>
> For $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), let $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}_{n\times 1}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [observed outcomes](https://morrison-lab.github.io/pds/random-variables.html#def-realization), and let $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(p+1) \times 1}$ be any [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [vector of errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i$. Then the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $\varepsilon_i^2$ is a constant, minus a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, plus a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\sum_{i=1}^n\varepsilon_i^2
> = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{4.17}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \sum_{i=1}^n\varepsilon_i^2
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> \\ &\quad \text{(sum of squares as a dot product)}
> \\
> &= {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> \\ &\quad \text{(definition of the errors)}
> \\
> &= \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} - {\mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}^{\top}\right)\mathclose{} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> \\ &\quad \text{(transpose of a difference)}
> \\
> &= \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{X}}^{\top}\right)\mathclose{} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> \\ &\quad \text{(transpose of a product)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(distribute)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(a } 1 \times 1 \text{ matrix equals its transpose)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(combine the two equal terms)}
> \end{aligned}
> \tag{4.18}$$

> **NOTE:**
>
> **Proposition 4.2 (The gradient of the sum of squared errors is minus two times the transposed design matrix times the errors)** With the notation of [Lemma 4.1](#lem-linreg-ssd-expanded), the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) $\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2$ of this [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is $-2$ times the [transposed](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) ${\mathbf{X}}^{\top}$ times the [vector of errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$:
>
> $$\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2
> = -2 \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}
> \tag{4.19}$$

> **NOTE:**
>
> *Proof*. [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) each term of [Equation 4.17](#eq-linreg-ssd-expanded). The second term is a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) comes from the [derivative of a dot product](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-deriv-lincom-tp). The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathbf{X}}^{\top} \mathbf{X}$ is [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), so the derivative of the third term comes from the [derivative of a symmetric quadratic form](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-quadratic-form-symmetric):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(substitute the expanded form)}
> \\
> &= \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - 2\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(linearity of differentiation)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}_{(p+1) \times 1} - 2\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}\text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -2\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(additive identity)}
> \\
> &= -2{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(derivative of a dot product)}
> \\
> &= -2{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} + 2{\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(derivative of a quadratic form)}
> \\
> &= -2{\mathbf{X}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> \\ &\quad \text{(factor out } -2{\mathbf{X}}^{\top} \text{)}
> \\
> &= -2{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> \\ &\quad \text{(definition of the errors)}
> \end{aligned}
> \tag{4.20}$$

> **NOTE:**
>
> **Example 4.4 (The sum of squared errors of a line through three points)**
>
> A line with [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_0$ and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_1$ is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to $(1, 1)$, $(2, 3)$, and $(3, 2)$:
>
> $$\mathbf{X}= \begin{bmatrix}1 & 1 \\ 1 & 2 \\ 1 & 3\end{bmatrix}, \quad
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}= \begin{bmatrix}1 \\ 3 \\ 2\end{bmatrix}, \quad
> {\mathbf{X}}^{\top} \mathbf{X} = \begin{bmatrix}3 & 6 \\ 6 & 14\end{bmatrix}, \quad
> {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} = \begin{bmatrix}6 \\ 13\end{bmatrix}
> \tag{4.21}$$
>
> Since ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} = 14$, [Lemma 4.1](#lem-linreg-ssd-expanded) gives:
>
> $$\sum_{i=1}^n\varepsilon_i^2
> = 14 - \mathopen{}\left(12 \beta_0 + 26 \beta_1\right)\mathclose{} + \mathopen{}\left(3 \beta_0^2 + 12 \beta_0 \beta_1 + 14 \beta_1^2\right)\mathclose{}
> \tag{4.22}$$
>
> - **At** $\beta_0 = 1$ and $\beta_1 = 0.5$: the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is 1.5. The [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are $-0.5$, 1, and $-0.5$. They add up to 0, and so do their products with 1, 2, and 3, so the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) $\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2$ is the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector).
> - **At** $\beta_0 = 0$ and $\beta_1 = 0$: the sum is 14. The errors are the [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome), so $\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2 = -2{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$. Its entries are $-12$ and $-26$. Both are negative, so a larger intercept term or a larger slope would make the sum smaller.

> **NOTE:**
>
> *Proof*. **A second proof of [Theorem 4.2](#thm-linreg-score).** [Theorem 4.1](#thm-linreg-loglik) gives the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell$ as a constant minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $\varepsilon_i^2$ divided by $2\sigma^2$. [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) it:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{\partial \ell}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(definition of the score function)}
> \\
> &= -\frac{1}{2\sigma^2} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{i=1}^n\varepsilon_i^2
> && \text{(the constant has derivative } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \end{aligned}
> \tag{4.23}$$
>
> Substitute the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) from [Proposition 4.2](#prp-linreg-ssd-gradient):
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= -\frac{1}{2\sigma^2} \mathopen{}\left(-2{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a negated term, not a deviation -->
> && \text{(gradient of the sum)}
> \\
> &= \frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}
> && \text{(multiply the two factors)}
> \end{aligned}
> \tag{4.24}$$

> **NOTE:**
>
> *Proof*. **A second proof of [Theorem 4.3](#thm-linreg-hess).** The [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) is the [row vector derivative](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-row-vector-derivative) of the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score):
>
> $$\begin{aligned}
> \ell''
> &= \frac{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}}
> \\ &\quad \text{(definition of the Hessian)}
> \\
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(score function in matrix form)}
> \\
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}\right)\mathclose{} % <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> \\ &\quad \text{(definition of the errors)}
> \\
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - \frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(distribute)}
> \\
> &= \mathbf{0}_{(p+1) \times (p+1)} - \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(the first term does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= -\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(additive identity)}
> \\
> &= -\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}
> \\ &\quad \text{(derivative of a matrix times } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{4.25}$$

## 4.3 Maximum likelihood estimates

> **NOTE:**
>
> **Theorem 4.4 (The maximum likelihood estimate of the linear regression coefficients solves the normal equations)** In a [Gaussian linear regression model](#def-lm-general-form) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), let $\underbrace{\mathbf{X}}_{n\times (p+1)}$ be the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, and let $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}_{n\times 1}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [observed outcomes](https://morrison-lab.github.io/pds/random-variables.html#def-realization). Suppose that $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Then, whatever the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2> 0$ is, exactly one [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). This [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) is the only [solution of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) the [normal equations](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#def-normal-equations):
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> = {\mathopen{}\left(\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{X}}_{n\times (p+1)}\right)\mathclose{}}^{-1}
> \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}}_{n\times 1}
> \tag{4.26}$$

> **NOTE:**
>
> *Proof*. Let $\sigma^2$ be any positive number. The [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) sets the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) equal to the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector):
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> \tag{4.27}$$
>
> The [vector of errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so the score equation is [equivalent](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) to the [normal equations](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#def-normal-equations):
>
> $$\begin{aligned}
> &\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> \\
> &\iff \frac{1}{\sigma^2} {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> && \text{(score function of linear regression)}
> \\
> &\iff {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> && \text{(multiply by } \sigma^2> 0 \text{)}
> \\
> &\iff {\mathbf{X}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}% <!-- check-macro-expansions: allow: a vector of errors written out as a derivation step -->
> && \text{(substitute the errors)}
> \\
> &\iff {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}} - {\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> && \text{(distribute } {\mathbf{X}}^{\top} \text{)}
> \\
> &\iff {\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> && \text{(add } {\mathbf{X}}^{\top} \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{ to both sides)}
> \end{aligned}
> \tag{4.28}$$
>
> Because $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), the [matrix](https://morrison-lab.github.io/lads/linear-algebra-projections.html#thm-gram-invertible) ${\mathbf{X}}^{\top} \mathbf{X}$ is invertible. Multiply both sides by its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse): the score equation has exactly one [solution](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution), which is $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$.
>
> To show that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is a [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}$ be any [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of length $p+1$. [Theorem 4.3](#thm-linreg-hess) gives the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) $\ell''$ of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), which is the same at every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) of $-\ell''$ at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}$ is:
>
> $$\begin{aligned}
> -{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} \ell'' \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> &= \frac{1}{\sigma^2} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}}^{\top} {\mathbf{X}}^{\top} \mathbf{X} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}
> && \text{(Hessian of linear regression)}
> \\
> &= \frac{1}{\sigma^2} {\mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right)\mathclose{}
> && \text{(transpose of a product)}
> \\
> &= \frac{1}{\sigma^2} {\mathopen{}\left\lVert\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{v}}\vphantom{v}}\right\rVert\mathclose{}}^2
> && \text{(definition of the norm)}
> \\
> &\ge 0
> && \text{(a square is not negative)}
> \end{aligned}
> \tag{4.29}$$
>
> So $-\ell''$ is [positive semidefinite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite), and the log-likelihood is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) by the [second-derivative test for concavity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian). [Every stationary point of a convex function minimizes it](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary), so $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ minimizes $-\ell$, and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) $\ell$.
>
> The [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) of $\ell$ is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ at every vector that maximizes $\ell$, so every such vector solves the score equation. Only $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ does, so no other vector maximizes $\ell$.

> **NOTE:**
>
> **Example 4.5 (Solving the score equation for the birthweight model)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), ${\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ gives the same [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) as [`lm()`](https://rdrr.io/r/stats/lm.html):
>
> Show R code
>
> ``` downlit
> ols_x <- model.matrix(bw_lm2)
> ols_by_hand <- drop(solve(crossprod(ols_x), crossprod(ols_x, bw$weight)))
> cbind(by_hand = ols_by_hand, lm = coef(bw_lm2))
> #>                by_hand         lm
> #> (Intercept) -2141.6667 -2141.6667
> #> sexmale       872.9943   872.9943
> #> age           130.4000   130.4000
> #> sexmale:age   -18.4172   -18.4172
> ```
>
> For example, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for girls is 130.4 g per week either way.

> **NOTE:**
>
> *Remark 4.2* (The normal equations as sums over observations).
>
> The [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) of [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) can also be written one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) at a time. It says that the [covariate vectors](../chapters/Intro-to-GLMs.llms.md#def-predictors), each times its observation’s [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), add up to the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector):
>
> $$\sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{\varepsilon_i}_{1 \times 1} = \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{(p+1) \times 1}
> \tag{4.30}$$
>
> The [normal equations](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#def-normal-equations) come from substituting $\varepsilon_i = {\mathopen{}\left(y_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}$:
>
> $$\sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i y_i
> \tag{4.31}$$
>
> Because $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of [Theorem 4.4](#thm-linreg-beta-mle) is also:
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathopen{}\left(\sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}\right)\mathclose{}}^{-1} \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i y_i
> \tag{4.32}$$

> **NOTE:**
>
> **Theorem 4.5 (The maximum likelihood estimate of the residual variance is the residual sum of squares divided by the number of observations)** In a [Gaussian linear regression model](#def-lm-general-form) for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), let the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ have [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), and let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Suppose that the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is positive. Then the maximum likelihood estimate of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$ is the residual sum of squares divided by the number of observations:
>
> $$\hat{\sigma}^2_{\text{ML}} = \frac{1}{n} \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}^{\top}}_{1 \times n} \underbrace{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}- \mathbf{X}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}_{n\times 1} % <!-- check-macro-expansions: allow: the vector of residuals, not a deviation from a fixed reference -->
> \tag{4.33}$$

> **NOTE:**
>
> *Proof*. [Theorem 4.4](#thm-linreg-beta-mle) says that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) for every $\sigma^2> 0$, so hold the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ and maximize over $\sigma^2$. Let $\operatorname{RSS}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. [Equation 4.5](#eq-linreg-loglik) gives the log-likelihood at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, and its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \sigma^2} \mathopen{}\left(-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}} - \frac{\operatorname{RSS}}{2\sigma^2}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> &= -\frac{n}{2\sigma^2} + \frac{\operatorname{RSS}}{2\mathopen{}\left(\sigma^2\right)\mathclose{}^2}
> \\ &\quad \text{(differentiate each term)}
> \\
> &= \frac{n}{2\mathopen{}\left(\sigma^2\right)\mathclose{}^2} \mathopen{}\left(\frac{\operatorname{RSS}}{n} - \sigma^2\right)\mathclose{} % <!-- check-macro-expansions: allow: a subtraction whose sign matters, not a deviation -->
> \\ &\quad \text{(factor out } n/ (2 (\sigma^2)^2) \text{)}
> \end{aligned}
> \tag{4.34}$$
>
> This derivative is positive when $\sigma^2$ is less than $\operatorname{RSS}/ n$, and negative when $\sigma^2$ is greater than $\operatorname{RSS}/ n$. So the log-likelihood is largest at $\sigma^2= \operatorname{RSS}/ n$, which is [Equation 4.33](#eq-linreg-var-mle).

> **NOTE:**
>
> **Example 4.6 (Two estimates of the residual variance of birthweight)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), we compute the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$ from the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss), and compare it with the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of what [`sigma()`](https://rdrr.io/r/stats/sigma.html) returns:
>
> Show R code
>
> ``` downlit
> var_rss <- deviance(bw_lm2)
> var_ml <- var_rss / nobs(bw_lm2)
> var_sigma <- sigma(bw_lm2)^2
> c(ml = var_ml, sigma_squared = var_sigma)
> #>            ml sigma_squared 
> #>       27184.4       32621.2
> ```
>
> The maximum likelihood estimate is 27184 g$^2$, which is the value of $\sigma^2$ in [Example 4.1](#exm-linreg-loglik). R’s [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is larger, 32621 g$^2$, because [`sigma()`](https://rdrr.io/r/stats/sigma.html) divides the residual sum of squares by $n- (p+1) = 20$ instead of by $n= 24$.

## 4.4 Residual Standard Deviation

$\hat{\sigma}$ represents an *estimate* of the *Residual Standard Deviation* parameter, $\sigma$. We can extract $\hat{\sigma}$ from the fitted model, using the [`sigma()`](https://rdrr.io/r/stats/sigma.html) function:

Show R code

``` downlit
sigma(bw_lm2)
#> [1] 180.613
```

------------------------------------------------------------------------

### 4.4.1 $\sigma$ is NOT “Residual standard error”

In the [`summary.lm()`](https://rdrr.io/r/stats/summary.lm.html) output, this estimate is labeled as `"Residual standard error"`:

Show R code

``` downlit
summary(bw_lm2)
#> 
#> Call:
#> lm(formula = weight ~ sex + age + sex:age, data = bw)
#> 
#> Residuals:
#>    Min     1Q Median     3Q    Max 
#> -246.7 -138.1  -39.1  176.6  274.3 
#> 
#> Coefficients:
#>             Estimate Std. Error t value Pr(>|t|)    
#> (Intercept)  -2141.7     1163.6   -1.84  0.08057 .  
#> sexmale        873.0     1611.3    0.54  0.59395    
#> age            130.4       30.0    4.35  0.00031 ***
#> sexmale:age    -18.4       41.8   -0.44  0.66389    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Residual standard error: 181 on 20 degrees of freedom
#> Multiple R-squared:  0.643,  Adjusted R-squared:  0.59 
#> F-statistic:   12 on 3 and 20 DF,  p-value: 0.000101
```

However, this label is a misnomer: see note in [`?stats::sigma`](https://rdrr.io/r/stats/sigma.html)

## 4.5 Predicted and fitted values

> **NOTE:**
>
> **Definition 4.1 (Predicted value)**
>
> The **predicted value** $\hat{y}$ of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ at the [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of its [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$ from a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model):
>
> $$\hat{y}\stackrel{\text{def}}{=}{\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}} \tag{4.35}$$

> **NOTE:**
>
> **Proposition 4.3 (The predicted value of a linear regression model is a linear combination of the covariate values)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, the [predicted value](#def-predicted-value) $\hat{y}$ at the [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$:
>
> $$\hat{y}= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \tag{4.36}$$
>
> Here $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, x_1, \ldots, x_p)}^{\top}$ starts with a 1 for the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {(\hat{\beta}_0, \hat{\beta}_1, \ldots, \hat{\beta}_p)}^{\top}$.

> **NOTE:**
>
> *Proof*. Start from [Definition 4.1](#def-predicted-value):
>
> $$\begin{aligned}
> \hat{y}
> &= {\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}
> && \text{(definition of the predicted value)}
> \\
> &= \hat{\beta}_0 + \hat{\beta}_1 x_1 + \cdots + \hat{\beta}_p x_p
> && \text{(linear model, estimated coefficients)}
> \\
> &= \hat{\beta}_0 \cdot 1 + \hat{\beta}_1 x_1 + \cdots + \hat{\beta}_p x_p
> && \text{(multiply by 1)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(definition of the dot product)}
> \end{aligned}
> \tag{4.37}$$

> **NOTE:**
>
> **Example 4.7 (Predicted birthweight of a boy born at 40 weeks)**
>
> [Model 2.3](#eq-lm-parallel) [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) birthweight from sex and gestational age. A boy born at 40 weeks has $m = 1$ and $a = 40$.
>
> Show R code
>
> ``` downlit
> x <- c(1, 1, 40)
> b_hat <- coef(bw_lm1)
> sum(x * b_hat)
> #> [1] 3225.49
> ```
>
> With the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) rounded to one decimal place, the [predicted value](#def-predicted-value) is:
>
> $$\begin{aligned}
> \hat{y}
> &= \hat{\beta}_{0} \cdot 1 + \hat{\beta}_{M} \cdot 1 + \hat{\beta}_{A} \cdot 40
> && \text{(set } m = 1 \text{ and } a = 40 \text{)} \\
> &\approx -1773.3 + 163.0 + 120.9 \cdot 40
> && \text{(substitute the rounded estimates)} \\
> &= -1773.3 + 163.0 + 4836.0
> && \text{(multiply)} \\
> &= 3225.7
> && \text{(add)}
> \end{aligned}
> \tag{4.38}$$
>
> Without rounding the coefficients, the answer is 3225.5 grams.
>
> [`predict()`](https://rdrr.io/r/stats/predict.html) does the same calculation:
>
> Show R code
>
> ``` downlit
> new_boy <- tibble(age = 40, sex = "male")
> bw_lm1 |> predict(newdata = new_boy)
> #>       1 
> #> 3225.49
> ```

> **NOTE:**
>
> **Definition 4.2 (Fitted value)**
>
> The **fitted value** $\hat{y}_i$ of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is the [predicted value](#def-predicted-value) at that observation’s own [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$, from a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to a [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that includes the observation:
>
> $$\hat{y}_i \stackrel{\text{def}}{=}{\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}} \tag{4.39}$$

> **NOTE:**
>
> **Example 4.8 (Fitted values for the birthweight data)**
>
> If we do not give [`predict()`](https://rdrr.io/r/stats/predict.html) any `newdata`, R uses the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) values from the original dataset, so the [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) are the [fitted values](#def-fitted-value):
>
> Show R code
>
> ``` downlit
> predict(bw_lm1)
> #>       1       2       3       4       5       6       7       8       9      10 
> #> 3225.49 3062.45 2983.70 2578.87 3225.49 3062.45 2621.02 2820.66 2741.91 3304.24 
> #>      11      12      13      14      15      16      17      18      19      20 
> #> 2862.81 2941.56 3346.38 3062.45 3225.49 2699.77 2862.81 2578.87 2983.70 2820.66 
> #>      21      22      23      24 
> #> 3225.49 2941.56 2983.70 3062.45
> ```
>
> R also has a function that returns the fitted values directly:
>
> Show R code
>
> ``` downlit
> fitted(bw_lm1)
> #>       1       2       3       4       5       6       7       8       9      10 
> #> 3225.49 3062.45 2983.70 2578.87 3225.49 3062.45 2621.02 2820.66 2741.91 3304.24 
> #>      11      12      13      14      15      16      17      18      19      20 
> #> 2862.81 2941.56 3346.38 3062.45 3225.49 2699.77 2862.81 2578.87 2983.70 2820.66 
> #>      21      22      23      24 
> #> 3225.49 2941.56 2983.70 3062.45
> ```

> **NOTE:**
>
> *Remark 4.3* (Fitted values versus predicted values).
>
> [Fitted values](#def-fitted-value) and [predicted values](#def-predicted-value) use the same formula, which is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ in a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), according to [Proposition 4.3](#prp-predicted-value-linear). However, they answer different questions:
>
> - A **fitted value** $\hat{y}_i$ describes an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) that is already in the dataset. Its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_{i}$ helped determine $\hat{\beta}$, so the model has already “seen” $y_{i}$.
> - A **predicted value** $\hat{y}$ describes a new or hypothetical observation with covariate vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, whose outcome was not used to estimate $\hat{\beta}$ (and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ need not match any $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$ in the data).
>
> Because each observation pulls the fitted line toward itself, fitted values tend to be closer to their observed outcomes than predicted values are to the outcomes of new observations. So the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $y_{i}- \hat{y}_i$ tend to understate how far off the model’s predictions will be for new data.
>
> Suppose that the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) terms are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, and let $h_{ii}$ be the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) of observation $i$. Two variances show the size of this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference):
>
> - **Residual of observation** $i$: its variance is $\sigma^2\mathopen{}\left(1 - h_{ii}\right)\mathclose{}$, according to [Theorem: Residuals at high-leverage observations have smaller variances](../chapters/linear-model-diagnostics.llms.md#thm-resid-variance).
> - **[Prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) for a new observation with the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):** its variance is $\sigma^2\mathopen{}\left(1 + h_{ii}\right)\mathclose{}$, according to [Theorem: The variance of the prediction error is the noise variance plus the variance of the predicted value](../chapters/linear-models-inference.llms.md#thm-prediction-error-var).

> **NOTE:**
>
> **Example 4.9 (Fitted versus predicted value for one `birthweight` observation)** Take the first observation in the `birthweight` data. Its fitted value comes from `bw_lm1`, which was estimated using that observation. To predict the same observation as if it were new, refit the model without it and predict at its covariate values:
>
> ``` downlit
> bw_lm1_data <- model.frame(bw_lm1)
> bw_lm1_drop1 <- update(bw_lm1, data = bw_lm1_data[-1, ])
> tibble(
>   observed = bw_lm1_data$weight[1],
>   fitted = fitted(bw_lm1)[[1]],
>   predicted_without_obs = predict(bw_lm1_drop1, newdata = bw_lm1_data[1, ])
> )
> ```
>
> The fitted value is closer to the observed weight than the prediction from the model that never saw this observation.

# Exercises

> **NOTE:**
>
> **Exercise 4.1 (Likelihood for simple linear regression)** (adapted from Kleinbaum et al. [\[7\]](#ref-kleinbaum2014applied), Chapter 21, and Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 6)
>
> Suppose $y_i \mid x_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{N}(\mu_i, \sigma^2)$, where $\mu_i = \beta_0 + \beta_1 x_i$.
>
> State the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) $\mathcal{L}(\beta_0, \beta_1, \sigma^2; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ for observed data $(y_i, x_i)$, $i = 1, \ldots, n$.

> **NOTE:**
>
> *Solution*. $$\mathcal{L}(\beta_0, \beta_1, \sigma^2; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> = \prod_{i=1}^{n} (2\pi\sigma^2)^{-1/2}
>   {\operatorname{exp}\mathopen{}\left\{-\frac{(y_i - \mu_i)^2}{2\sigma^2}\right\}\mathclose{}}
> \tag{4.40}$$
>
> where $\mu_i = \beta_0 + \beta_1 x_i$.

> **NOTE:**
>
> **Exercise 4.2 (Log-likelihood for simple linear regression)** Consider the model and the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of [Exercise 4.1](#exr-prac-linreg-lik), and let $\operatorname{RSS}= \sum_{i=1}^{n} (y_i - \mu_i)^2$. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of this model simplifies to
>
> $$\ell
> = -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}
>   - \frac{1}{2\sigma^2}\operatorname{RSS}.
> \tag{4.41}$$
>
> Show that the log-likelihood $\ell(\beta_0, \beta_1, \sigma^2; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ simplifies to [Equation 4.41](#eq-prac-linreg-lik-simplified).

> **NOTE:**
>
> *Solution*. $$\begin{aligned}
> \ell
> &= \sum_{i=1}^{n} {\operatorname{log}\mathopen{}\left\{(2\pi\sigma^2)^{-1/2}{\operatorname{exp}\mathopen{}\left\{-\frac{(y_i-\mu_i)^2}{2\sigma^2}\right\}\mathclose{}}\right\}\mathclose{}}
> \\
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}
>    - \frac{1}{2\sigma^2}\sum_{i=1}^{n} (y_i - \mu_i)^2
> \\
> &= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}
>    - \frac{\operatorname{RSS}}{2\sigma^2}
> \end{aligned}
> \tag{4.42}$$

> **NOTE:**
>
> **Exercise 4.3 (Maximizing the log-likelihood over the coefficients)** Consider the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell$ of [Exercise 4.2](#exr-prac-linreg-lik-log), with [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$.
>
> Explain why maximizing $\ell$ over the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $(\beta_0, \beta_1)$ is equivalent to minimizing $\operatorname{RSS}$.

> **NOTE:**
>
> *Solution*. Since $-\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}$ does not depend on $\beta_0$ or $\beta_1$, and $\sigma^2 > 0$, maximizing $\ell$ over $(\beta_0, \beta_1)$ is equivalent to maximizing $-\frac{\operatorname{RSS}}{2\sigma^2}$, which is equivalent to minimizing $\operatorname{RSS}$.
>
> This equivalence shows that for Gaussian errors, the **[maximum likelihood estimator](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle)** equals the **[ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) estimator**.

------------------------------------------------------------------------

> **NOTE:**
>
> **Exercise 4.4 (Score equations for simple linear regression)** (adapted from Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 6)
>
> Consider the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) from [Exercise 4.1](#exr-prac-linreg-lik).
>
> Show that the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) $\frac{\partial \ell}{\partial \beta_0} = 0$ and $\frac{\partial \ell}{\partial \beta_1} = 0$ are equivalent to the [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations):
>
> $$\begin{aligned}
> \sum_{i=1}^ny_i &= n\hat{\beta}_0 + \hat{\beta}_1 \sum_{i=1}^nx_i
> \\
> \sum_{i=1}^nx_i y_i &= \hat{\beta}_0 \sum_{i=1}^nx_i + \hat{\beta}_1 \sum_{i=1}^nx_i^2
> \end{aligned}
> \tag{4.43}$$

> **NOTE:**
>
> *Solution*. [Exercise 4.1](#exr-prac-linreg-lik) gives the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik)
>
> $$\ell= -\frac{n}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}
>        - \frac{1}{2\sigma^2}\sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)^2
> \tag{4.44}$$
>
> **Score with respect to** $\beta_0$:
>
> $$\begin{aligned}
> \frac{\partial \ell}{\partial \beta_0}
> &= -\frac{1}{2\sigma^2}\frac{\partial}{\partial \beta_0}\sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)^2
> \\ &\quad \text{(first term is free of } \beta_0 \text{)}
> \\
> &= -\frac{1}{2\sigma^2}\sum_{i=1}^n2(y_i - \beta_0 - \beta_1 x_i)(-1)
> \\ &\quad \text{(chain rule)}
> \\
> &= \frac{1}{2\sigma^2}\sum_{i=1}^n2(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(multiply the two minus signs)}
> \\
> &= \frac{1}{\sigma^2}\sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(} 2 / 2 = 1 \text{)}
> \end{aligned}
> \tag{4.45}$$
>
> Setting this score to zero gives the first [normal equation](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations):
>
> $$\begin{aligned}
> 0 &= \frac{1}{\sigma^2}\sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)
> && \text{(score equation)}
> \\
> 0 &= \sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)
> && \text{(multiply by } \sigma^2\text{)}
> \\
> 0 &= \sum_{i=1}^ny_i - n\beta_0 - \beta_1\sum_{i=1}^nx_i
> && \text{(split the sum)}
> \\
> \sum_{i=1}^ny_i &= n\beta_0 + \beta_1\sum_{i=1}^nx_i
> && \text{(rearrange)}
> \end{aligned}
> \tag{4.46}$$
>
> **Score with respect to** $\beta_1$:
>
> $$\begin{aligned}
> \frac{\partial \ell}{\partial \beta_1}
> &= -\frac{1}{2\sigma^2}\frac{\partial}{\partial \beta_1}\sum_{i=1}^n(y_i - \beta_0 - \beta_1 x_i)^2
> \\ &\quad \text{(first term is free of } \beta_1 \text{)}
> \\
> &= -\frac{1}{2\sigma^2}\sum_{i=1}^n2(y_i - \beta_0 - \beta_1 x_i)(-x_i)
> \\ &\quad \text{(chain rule)}
> \\
> &= \frac{1}{2\sigma^2}\sum_{i=1}^n2x_i(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(multiply the two minus signs)}
> \\
> &= \frac{1}{\sigma^2}\sum_{i=1}^nx_i(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(} 2 / 2 = 1 \text{)}
> \end{aligned}
> \tag{4.47}$$
>
> Setting this score to zero gives the second normal equation:
>
> $$\begin{aligned}
> 0 &= \frac{1}{\sigma^2}\sum_{i=1}^nx_i(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(score equation)}
> \\
> 0 &= \sum_{i=1}^nx_i(y_i - \beta_0 - \beta_1 x_i)
> \\ &\quad \text{(multiply by } \sigma^2\text{)}
> \\
> 0 &= \sum_{i=1}^nx_i y_i - \beta_0\sum_{i=1}^nx_i - \beta_1\sum_{i=1}^nx_i^2
> \\ &\quad \text{(distribute and split the sum)}
> \\
> \sum_{i=1}^nx_i y_i &= \beta_0\sum_{i=1}^nx_i + \beta_1\sum_{i=1}^nx_i^2
> \\ &\quad \text{(rearrange)}
> \end{aligned}
> \tag{4.48}$$
>
> Each step can be reversed, so the [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) and the normal equations have the same solution. That solution gives the [OLS](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) and [maximum likelihood estimators](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\beta}_0$ and $\hat{\beta}_1$.

------------------------------------------------------------------------

> **NOTE:**
>
> **Exercise 4.5 (Closed-form OLS estimators (adapted from Vittinghoff et al. [\[3\]](#ref-vittinghoff2e), Chapter 4))** The [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) from [Exercise 4.4](#exr-prac-linreg-score) have these closed-form [solutions](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution):
>
> $$\begin{aligned}
> \hat{\beta}_{1} &= \frac{\sum_{i=1}^{n} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}} {\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}}}
>                   {\sum_{i=1}^{n} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}}
> \\
> \hat{\beta}_{0} &= {\bar{y}}- \hat{\beta}_{1} {\bar{x}}
> \end{aligned}
> \tag{4.49}$$
>
> Derive both solutions from the normal equations.

> **NOTE:**
>
> *Solution*. Start from the two [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) in [Exercise 4.4](#exr-prac-linreg-score). Divide both sides of the first one by $n$:
>
> $${\bar{y}}= \hat{\beta}_{0} + \hat{\beta}_{1}{\bar{x}}
> \quad \Rightarrow \quad
> \hat{\beta}_{0} = {\bar{y}}- \hat{\beta}_{1}{\bar{x}}
> \tag{4.50}$$
>
> Substituting into the second normal equation:
>
> $$\begin{aligned}
> \sum_{i=1}^{n} x_i y_i
> &= ({\bar{y}}- \hat{\beta}_{1}{\bar{x}})\sum_{i=1}^{n} x_i
>    + \hat{\beta}_{1}\sum_{i=1}^{n} x_i^2
> \\
> \sum_{i=1}^{n} x_i y_i - {\bar{y}}\sum_{i=1}^{n} x_i
> &= \hat{\beta}_{1}\mathopen{}\left(\sum_{i=1}^{n} x_i^2 - {\bar{x}}\sum_{i=1}^{n} x_i\right)\mathclose{}
> \\
> \sum_{i=1}^{n} x_i y_i - n{\bar{x}}{\bar{y}}
> &= \hat{\beta}_{1}\mathopen{}\left(\sum_{i=1}^{n} x_i^2 - n{\bar{x}}^2\right)\mathclose{}
> \end{aligned}
> \tag{4.51}$$
>
> Using the identities $\sum_{i=1}^{n} x_i y_i - n{\bar{x}}{\bar{y}}= \sum_{i=1}^{n} (x_i - {\bar{x}})(y_i - {\bar{y}})$ and $\sum_{i=1}^{n} x_i^2 - n{\bar{x}}^2 = \sum_{i=1}^{n} (x_i - {\bar{x}})^2$:
>
> $$\hat{\beta}_{1}
> = \frac{\sum_{i=1}^{n} (x_i - {\bar{x}})(y_i - {\bar{y}})}
>        {\sum_{i=1}^{n} (x_i - {\bar{x}})^2}
> \tag{4.52}$$

------------------------------------------------------------------------

> **NOTE:**
>
> **Exercise 4.6 (Interpreting regression coefficients)** (adapted from Kleinbaum et al. [\[7\]](#ref-kleinbaum2014applied), Chapter 8, and Vittinghoff et al. [\[3\]](#ref-vittinghoff2e), Chapter 4)
>
> Let $\mu(a, c) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid A=a, C=c\right]\mathclose{}}}$. Consider the [linear regression model](#def-lm-general-form)
>
> $$\mu(a, c) = \beta_0 + \beta_A a + \beta_C c,
> \tag{4.53}$$
>
> where:
>
> - $Y$ is diastolic blood pressure (mmHg)
> - $A$ is age (years)
> - $C$ is an [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for current smoking: $C = 1$ for smokers and $C = 0$ for non-smokers
>
> Suppose the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are:
>
> - $\hat{\beta}_{0} = 55$
> - $\hat{\beta}_{A} = 0.4$
> - $\hat{\beta}_{C} = 6$
>
> Interpret $\hat{\beta}_{0}$.

> **NOTE:**
>
> *Solution*. $\hat{\beta}_{0} = 55$ mmHg is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean diastolic blood pressure among non-smokers ($C = 0$) aged zero ($A = 0$). This prediction is an extrapolation beyond the observed range of ages and may not be a meaningful quantity on its own.

> **NOTE:**
>
> **Exercise 4.7 (Interpreting the age coefficient)** Use the model and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in [Exercise 4.6](#exr-prac-coef-interp).
>
> Interpret $\hat{\beta}_{A}$.

> **NOTE:**
>
> *Solution*. $\hat{\beta}_{A} = 0.4$ mmHg/year is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean increase in diastolic blood pressure per one-year increase in age, holding smoking status constant. Or equivalently: among people of the same smoking status, those who are one year older have, on average, 0.4 mmHg higher diastolic blood pressure.

> **NOTE:**
>
> **Exercise 4.8 (Interpreting the smoking coefficient)** Use the model and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in [Exercise 4.6](#exr-prac-coef-interp).
>
> Interpret $\hat{\beta}_{C}$.

> **NOTE:**
>
> *Solution*. $\hat{\beta}_{C} = 6$ mmHg is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean [difference](#def-coef-interp-procedure) in diastolic blood pressure between current smokers and non-smokers of the same age. Smokers have, on average, 6 mmHg higher diastolic blood pressure than non-smokers of the same age.

> **NOTE:**
>
> **Exercise 4.9 (Predicting mean blood pressure)** Use the model and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in [Exercise 4.6](#exr-prac-coef-interp).
>
> [Predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) mean diastolic blood pressure for a 50-year-old smoker.

> **NOTE:**
>
> *Solution*. $$\begin{aligned}
> {\hat{\mu}\mathopen{}\left(a = 50, c = 1\right)\mathclose{}}
> &= \hat{\beta}_{0} + \hat{\beta}_{A} \cdot 50 + \hat{\beta}_{C} \cdot 1 && \text{(fitted model)}
> \\ &= 55 + 0.4 \cdot 50 + 6 \cdot 1 && \text{(substitute the estimates)}
> \\ &= 55 + 20 + 6 && \text{(multiply)}
> \\ &= 81 \text{ mmHg} && \text{(add)}
> \end{aligned}
> \tag{4.54}$$

> **NOTE:**
>
> **Exercise 4.10 (Assumption about age and smoking)** Consider the model in [Exercise 4.6](#exr-prac-coef-interp).
>
> What does the model assume about how the relationship between age and blood pressure differs between smokers and non-smokers?

> **NOTE:**
>
> *Solution*. The [linear regression model](#def-lm-general-form) assumes that the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) mean blood pressure with respect to age is the same ($\beta_A$, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) as 0.4 mmHg/year) for both smokers and non-smokers (*parallel slopes* or *no [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction)*). An [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) $a \cdot c$, with its own [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{AC}$, would be needed to allow different slopes.

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[3\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[4\]

M. H. Kutner, C. J. Nachtsheim, J. Neter, and W. Li, *Applied linear statistical models*. McGraw-Hill, 2005.

\[5\]

S. Chatterjee and A. S. Hadi, *Regression analysis by example*. John Wiley & Sons, 2015. Available: <https://www.wiley.com/en-us/Regression+Analysis+by+Example%2C+4th+Edition-p-9780470055458>

\[6\]

G. A. Seber and A. J. Lee, *Linear regression analysis*, 2nd ed. John Wiley & Sons, 2012. Available: <https://www.wiley.com/en-us/Linear+Regression+Analysis%2C+2nd+Edition-p-9781118274422>

\[7\]

D. G. Kleinbaum, L. L. Kupper, A. Nizam, K. Muller, and E. Rosenberg, *Applied regression analysis and other multivariable methods*, 5th ed. Cengage Learning, 2014. Available: <https://www.cengage.com/c/applied-regression-analysis-and-other-multivariable-methods-5e-kleinbaum/9781285051086/>

\[8\]

D. G. Kleinbaum and M. Klein, *Logistic regression: A self-learning text*, 3rd ed. Springer, 2010. Available: <https://link.springer.com/book/10.1007/978-1-4419-1742-3>

\[9\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[10\]

J. J. Faraway, *Linear models with R*. 2025. Available: <https://www.routledge.com/Linear-Models-with-R/Faraway/p/book/9781032583983>

\[11\]

S. Weisberg, *Applied linear regression*, vol. 528. John Wiley & Sons, 2005.

\[12\]

R. McElreath, *Statistical rethinking : A Bayesian course with examples in R and Stan*, Second edition. in Chapman & hall/CRC texts in statistical science series. Boca Raton, FL: CRC Press, 2020.

\[13\]

R. McElreath, “Statistical rethinking 2026.” Lecture videos, YouTube, 2026. Available: <https://github.com/rmcelreath/stat_rethinking_2026>

\[14\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[15\]

Wikipedia contributors, “Design matrix — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Design_matrix>

\[16\]

B. Venables, *codingMatrices: Alternative factor coding matrices for linear model formulae*. 2023. Available: <https://CRAN.R-project.org/package=codingMatrices>

\[17\]

J. Starmer, “StatQuest with Josh Starmer.” YouTube channel. Available: <https://statquest.org/>

Back to top

## Footnotes

[^1]: the current version of the first regression course I ever took

[^2]: $M$ is implicitly a deterministic function of $S$

[^3]: $F$ is implicitly a deterministic function of $S$

[^4]: some call this kind of variation “interaction” or “[effect modification](../chapters/causal-inference.llms.md#def-effect-measure-modification)”, but “act”, “effect”, “modify”, and “by” all suggest causality, which we are not prepared to assess here; let’s try to avoid using causal terms, unless we are constructing a causal model.

[^5]: or equivalently, `factor(ordered = TRUE)`
