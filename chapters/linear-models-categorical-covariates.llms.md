# Categorical and Ordinal Covariates in Linear Models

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

This chapter extends the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md) to [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) that have more than two [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var).

# 1 Categorical covariates with more than two levels

## 1.1 Example: `birthweight`

In the birthweight example, the variable `sex` had only two observed values:

Show R code

``` downlit
unique(bw$sex)
#> [1] female male  
#> Levels: female male
```

If there are more than two observed values, we can’t just use a single variable with 0s and 1s.

## 1.2 Example: diabetes treatment in `hers`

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

[Table 1.1](#tbl-hers-dm-data) shows the first few women, and [Table 1.2](#tbl-hers-dm-summary) provides summary [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) for each group.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_dm |>
>   head()
> ```
>
> Table 1.1: Diabetes treatment, fasting glucose (mg/dL), body mass index (kg/m²), and age (years) of the first six HERS participants with diabetes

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
> Table 1.2: Summary [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) for the HERS participants with diabetes, by diabetes treatment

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
> Table 1.3: Numeric coding of diabetes treatment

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
> Table 1.4: Model of fasting glucose (mg/dL) with numeric coding of diabetes treatment

Let’s see how that model looks:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> figure_text <- element_text(size = 18)
>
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
>   theme(text = figure_text)
> print(hers_dm_plot1)
> ```
>
> [![Fasting glucose against the numeric code for diabetes treatment. The group means are about 139 for none (code 1), 167 for insulin (code 2) and 157 for pills (code 3). The straight line rises from about 146 to about 164, so it passes above the first and third means and below the second.](linear-models-categorical-covariates_files/figure-revealjs/unnamed-chunk-8-1.png)](linear-models-categorical-covariates_files/figure-revealjs/unnamed-chunk-8-1.png "Figure 1.1: Fasting glucose by numeric coding of diabetes treatment: women (gray dots), group means (red triangles), and the fitted straight line (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
>
> Figure 1.1: Fasting glucose by numeric coding of diabetes treatment: women (gray dots), group [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) (red triangles), and the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) straight line (black). The horizontal axis marks only 1, 2, and 3, because $X$ takes no other values.

In [Figure 1.1](#fig-hers-dm-numeric), the line passes above the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the women with no treatment ($X=1$) and of the women taking pills ($X=3$), and below the sample mean of the women taking insulin ($X=2$). We have forced the model to use a straight line for the three estimated means. Maybe not a good idea?

> **NOTE:**
>
> **Proposition 1.1 (Numeric codes force equal steps between the means)** Suppose that $X$ codes the [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) of a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) as 1, 2, and 3, and that the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ follows a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) with the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\beta_{0}$ and the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_{x}$. The step from the mean at code 1 to the mean at code 2 is equal to the step from code 2 to code 3:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= 2\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X= 1\right]\mathclose{}}}
> = {{\mathbb{E}\mathopen{}\left[Y \mid X= 3\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X= 2\right]\mathclose{}}}
> \tag{1.1}$$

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
> \tag{1.2}$$
>
> So the step from code 1 to code 2 and the step from code 2 to code 3 are both equal to the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\beta_{x}$. Therefore the two steps are equal to each other.

> **NOTE:**
>
> **Example 1.1 (Two numeric codings of diabetes treatment)**
>
> The model in [Table 1.4](#tbl-hers-dm-numeric) codes “none” as 1, “insulin” as 2, and “pills” as 3. We fit a second model with the codes of “insulin” and “pills” exchanged:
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
> > Table 1.5: Mean fasting glucose (mg/dL) by diabetes [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure): the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from two numeric codings
>
> In [Table 1.5](#tbl-numeric-coding-steps), the steps between the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of glucose are not equal in either order:
>
> - **none, insulin, pills**: 28.5 and then -10.9 mg/dL
> - **none, pills, insulin**: 17.6 and then 10.9 mg/dL
>
> Each [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) has equal steps, as [Proposition 1.1](#prp-numeric-coding-steps) requires: 8.7 mg/dL for the first coding, and 14.2 mg/dL for the second coding. The two codings describe the same three groups, but they give different [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for every group.

## 1.3 Let’s see what R does with categorical variables by default:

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
> Table 1.6: Model of fasting glucose (mg/dL) with diabetes treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var)

In [Table 1.6](#tbl-hers-dm-factor), the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose of the women with no treatment, 139 mg/dL. The other two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are [differences](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) from that group: estimated mean glucose is 18 mg/dL higher in the women taking pills and 29 mg/dL higher in the women taking insulin. These differences do not show that the medicines raise glucose. Diabetes treatment was not randomized in HERS, and women with more severe diabetes may have been more likely to receive medicines.

## 1.4 Re-parametrize with no intercept term

If you don’t want to compare each group with a [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level), you can remove the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) with `- 1`, as in [the birthweight model with a separate line for each sex](../chapters/Linear-models-overview.llms.md#tbl-bw-model-coefs-strat):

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
> Table 1.7: Model of fasting glucose (mg/dL) with one mean for each diabetes treatment

## 1.5 Let’s see what these new models look like:

In [Figure 1.2](#fig-hers-dm-no-intcpt), the red line connects the three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var). It rises from “none” ($X=1$) to “insulin” ($X=2$) and then falls to “pills” ($X=3$), which the black line from the numeric coding cannot do: according to [Proposition 1.1](#prp-numeric-coding-steps), the black line’s two steps are equal. Removing the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) changes the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) but not these estimated means, so one red line represents both versions of the model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> figure_text <- element_text(size = 18)
>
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
>   theme(text = figure_text)
>
> print(hers_dm_plot2)
> ```
>
> [![The same glucose values and straight line, with a red line that joins the three estimated means of the categorical model. The red line rises from about 139 at none to about 167 at insulin, then falls to about 157 at pills.](linear-models-categorical-covariates_files/figure-revealjs/unnamed-chunk-11-1.png)](linear-models-categorical-covariates_files/figure-revealjs/unnamed-chunk-11-1.png "Figure 1.2: Estimated mean fasting glucose from the model with treatment as a categorical variable (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
>
> Figure 1.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean fasting glucose from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because $X$ takes no other values.

## 1.6 Let’s see how R did that:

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
> Table 1.8: Distinct [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)

> **NOTE:**
>
> **Definition 1.1 (Corner-point parametrization)**
>
> The **corner-point parametrization**, also called **treatment coding**, of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level except the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). With level 1 as the reference level [\[1, p. 43\]](#ref-dobson4e), [\[2, p. 11\]](#ref-dunn2018generalized):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> = \beta_{0} + \sum_{j=2}^{K} \beta_{j} {\mathbb{1}\mathopen{}\left(k = j\right)\mathclose{}}
> \tag{1.3}$$

> **NOTE:**
>
> **Example 1.2 (Corner-point parametrization of diabetes treatment)** The model in [Table 1.6](#tbl-hers-dm-factor) uses the [corner-point parametrization](#def-corner-point-parametrization), and its [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) is “none” ($X= 1$). For “insulin” ($X= 2$), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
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
> \tag{1.4}$$
>
> [Figure 1.3](#fig-corner-point-coefs) shows the three [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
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
> > [![Estimated mean fasting glucose for none, insulin, and pills. A gray bar for none rises to a dashed line at about 139. One arrow goes up from that line to about 167 for insulin, and a shorter arrow goes up to about 157 for pills.](linear-models-categorical-covariates_files/figure-revealjs/corner-point-coefs-plot-1.png)](linear-models-categorical-covariates_files/figure-revealjs/corner-point-coefs-plot-1.png "Figure 1.3: How the corner-point parametrization builds each estimated mean glucose value. The gray bar and the dashed line show the intercept term, and each arrow shows one of the other coefficients.")
> >
> > Figure 1.3: How the [corner-point parametrization](#def-corner-point-parametrization) builds each [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose value. The gray bar and the dashed line show the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and each arrow shows one of the other [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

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
> Table 1.9: Distinct [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) of the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) without an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)

> **NOTE:**
>
> **Definition 1.2 (Cell means parametrization)**
>
> The **cell means parametrization** of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level [\[1, p. 42\]](#ref-dobson4e), [\[3\]](#ref-wikipedia_design_matrix):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> = \sum_{j=1}^{K} \beta_{j} {\mathbb{1}\mathopen{}\left(k = j\right)\mathclose{}}
> \tag{1.5}$$
>
> So $\beta_{k}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at level $k$.

> **NOTE:**
>
> **Example 1.3 (Cell means parametrization of diabetes treatment)** The model in [Table 1.7](#tbl-hers-dm-no-intcpt) uses the [cell means parametrization](#def-cell-means-parametrization). Its three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) glucose values of the three groups, so we read the mean for “insulin” ($X= 2$) from one coefficient:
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
> \tag{1.6}$$
>
> This value is the same mean that [Example 1.2](#exm-corner-point-parametrization) found by adding two coefficients. [Figure 1.4](#fig-cell-means-coefs) shows all three.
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
> > [![Three bars from zero: about 139 for none, 167 for insulin, and 157 for pills. Each bar stands for one coefficient.](linear-models-categorical-covariates_files/figure-revealjs/cell-means-coefs-plot-1.png)](linear-models-categorical-covariates_files/figure-revealjs/cell-means-coefs-plot-1.png "Figure 1.4: The three coefficients of the cell means parametrization. Each bar is one coefficient, and it is also one estimated mean glucose value.")
> >
> > Figure 1.4: The three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [cell means parametrization](#def-cell-means-parametrization). Each bar is one coefficient, and it is also one [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean glucose value.

> **NOTE:**
>
> **Theorem 1.1 (The least squares estimate of a cell mean is the sample mean of the cell)** Suppose that a model for the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_1, \ldots, y_{n}$ uses the [cell means parametrization](#def-cell-means-parametrization) of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $1, \ldots, K$, and has no other [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors). Suppose that every level has at least one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let ${n_{k}}$ be the [number](https://morrison-lab.github.io/sds/data.html#def-count) of observations at level $k$.
>
> The [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_{k}$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the outcomes at level $k$:
>
> $$\hat{\beta}_{k} = \frac{1}{{n_{k}}} \sum_{i:\, x_i = k} y_i
> \tag{1.7}$$

> **NOTE:**
>
> *Proof*. The model’s [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) at [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $k$ is $\beta_{k}$. Group the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) by level:
>
> $$\operatorname{RSS}= \sum_{k=1}^{K} \sum_{i:\, x_i = k} {\mathopen{}\left(y_i - \beta_{k}\right)\mathclose{}}^2
> \tag{1.8}$$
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
> \tag{1.9}$$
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
> \tag{1.10}$$
>
> To see that this value gives a [minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum), differentiate the last row of [Equation 1.9](#eq-cell-means-derivative) again:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \beta_{k}} \mathopen{}\left\{-2 \mathopen{}\left[\sum_{i:\, x_i = k} y_i - {n_{k}} \beta_{k}\right]\mathclose{}\right\}\mathclose{}
> &= -2 \cdot\mathopen{}\left(-{n_{k}}\right)\mathclose{}
> && \text{(derivative of a line)}
> \\
> &= 2 {n_{k}}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.11}$$
>
> This [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) is positive for every value of $\beta_{k}$, so the inner sum is a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) of $\beta_{k}$ ([second-derivative test for convexity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-hessian)). A [stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) of a convex function gives its minimum ([result for convex functions](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary)), so $\hat{\beta}_{k}$ minimizes the inner sum.

> **NOTE:**
>
> **Example 1.4 (Estimated mean glucose is the sample mean in each treatment group)**
>
> According to [Theorem 1.1](#thm-cell-means-ols), the three [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 1.7](#tbl-hers-dm-no-intcpt) are the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of glucose for the three [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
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
> > Table 1.10: Mean fasting glucose (mg/dL) by diabetes [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure): the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [cell means parametrization](#def-cell-means-parametrization)
>
> In [Table 1.10](#tbl-cell-means-ols), the coefficients and the sample means are equal. The model with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) in [Table 1.6](#tbl-hers-dm-factor) gives the same three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), as [Example 1.2](#exm-corner-point-parametrization) and [Example 1.3](#exm-cell-means-parametrization) show.

> **NOTE:**
>
> **Definition 1.3 (Sum-to-zero parametrization)**
>
> The **sum-to-zero parametrization** of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) with an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level, and the restriction that the $K$ level coefficients [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 0 [\[1, pp. 43, 122\]](#ref-dobson4e):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}
> = \beta_{0} + \beta_{k},
> \quad \text{with} \quad
> \sum_{j=1}^{K} \beta_{j} = 0
> \tag{1.12}$$

> **NOTE:**
>
> **Example 1.5 (Sum-to-zero parametrization of diabetes treatment)**
>
> We [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the glucose model again with the [sum-to-zero parametrization](#def-sum-to-zero-parametrization):
>
> Show R code
>
> ``` downlit
> sum_coding <- list(treatment = "contr.sum")
> hers_dm_lm2_sum <- lm(
>   glucose ~ treatment,
>   data = hers_dm,
>   contrasts = sum_coding
> )
> sum_coefs <- coef(hers_dm_lm2_sum)
> sum_coefs
> #> (Intercept)  treatment1  treatment2 
> #>   154.35046   -15.36816     2.23144
> ```
>
> R prints the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of only two [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var): “none” is `treatment1`, and “pills” is `treatment2`. The three coefficients [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 0, so the coefficient of “insulin” is minus the sum of the other two:
>
> $$\hat{\beta}_{\text{insulin}}
> = -\mathopen{}\left(\hat{\beta}_{\text{none}} + \hat{\beta}_{\text{pills}}\right)\mathclose{}
> \tag{1.13}$$
>
> Show R code
>
> ``` downlit
> coef_none <- sum_coefs[["treatment1"]]
> coef_pills <- sum_coefs[["treatment2"]]
> coef_insulin <- -(coef_none + coef_pills)
> c(none = coef_none, pills = coef_pills, insulin = coef_insulin)
> #>      none     pills   insulin 
> #> -15.36816   2.23144  13.13672
> ```

> **NOTE:**
>
> **Theorem 1.2 (The intercept term in the sum-to-zero parametrization is the average of the level means)** Let $X$ be a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) with [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $1, \ldots, K$, in the [sum-to-zero parametrization](#def-sum-to-zero-parametrization). Let $\mu_k \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid X= k\right]\mathclose{}}}$ be the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at level $k$.
>
> The [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) is the average of the $K$ level [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), with equal weights:
>
> $$\beta_{0} = \frac{1}{K}\sum_{k=1}^{K} \mu_k
> \tag{1.14}$$

> **NOTE:**
>
> *Proof*. First, we [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the $K$ [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var):
>
> $$\begin{aligned}
> \sum_{k=1}^{K} \mu_k
> &= {\sum_{k=1}^{K} \mathopen{}\left(\beta_{0} + \beta_{k}\right)\mathclose{}}
> && \text{(definition of the parametrization)}
> \\
> &= \sum_{k=1}^{K} \beta_{0} + \sum_{k=1}^{K} \beta_{k}
> && \text{(split the sum)}
> \\
> &= K \beta_{0} + \sum_{k=1}^{K} \beta_{k}
> && \text{(add } K \text{ copies of } \beta_{0} \text{)}
> \\
> &= K \beta_{0} + 0
> && \text{(the level coefficients sum to 0)}
> \\
> &= K \beta_{0}
> && \text{(add 0)}
> \end{aligned}
> \tag{1.15}$$
>
> Finally, we divide both sides by $K$.

> **NOTE:**
>
> **Corollary 1.1 (A level coefficient in the sum-to-zero parametrization compares its level with the average of the level means)** Under the conditions of [Theorem 1.2](#thm-sum-to-zero-intercept), the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $k$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at level $k$ minus the average of the $K$ level means:
>
> $$\beta_{k} = \mu_k - \frac{1}{K}\sum_{j=1}^{K} \mu_j
> \tag{1.16}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \beta_{k}
> &= \mu_k - \beta_{0}
> && \text{(subtract } \beta_{0} \text{ from the definition)}
> \\
> &= \mu_k - \frac{1}{K}\sum_{j=1}^{K} \mu_j
> && \text{(the intercept is the average)}
> \end{aligned}
> \tag{1.17}$$
>
> The second row uses [Theorem 1.2](#thm-sum-to-zero-intercept).

> **NOTE:**
>
> **Example 1.6 (In HERS, the sum-to-zero intercept term is not the average glucose of all the women)**
>
> We compare the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) of the [sum-to-zero](#def-sum-to-zero-parametrization) [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) with two [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean):
>
> Show R code
>
> ``` downlit
> level_means <- coef(hers_dm_lm2_no_int)
> average_of_means <- mean(level_means)
> sample_average <- mean(hers_dm$glucose)
> c(
>   intercept = sum_coefs[["(Intercept)"]],
>   average_of_means = average_of_means,
>   sample_average = sample_average
> )
> #>        intercept average_of_means   sample_average 
> #>          154.350          154.350          155.213
> ```
>
> As [Theorem 1.2](#thm-sum-to-zero-intercept) says, the intercept term is the average of the three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation). It is not the average glucose of all the women, because the three groups have different sizes.
>
> [Corollary 1.1](#cor-sum-to-zero-coefficient) says that the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of “insulin” is the estimated mean for insulin minus the average of the three means:
>
> Show R code
>
> ``` downlit
> mean_insulin <- level_means[["treatmentinsulin"]]
> c(
>   coefficient = coef_insulin,
>   difference = mean_insulin - average_of_means
> )
> #> coefficient  difference 
> #>     13.1367     13.1367
> ```
>
> The women who take insulin have an estimated mean glucose that is 13.1 mg/dL above the average of the three means.

> **NOTE:**
>
> **Example 1.7 (Three parametrizations of diabetes treatment give the same estimated means)**
>
> Each [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) this [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) has the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) of the women with one [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) (“none”, “pills”, or “insulin”) in the [corner-point parametrization](#def-corner-point-parametrization):
>
> $$\underbrace{\begin{pmatrix}1 & 0 & 0 \\ 1 & 1 & 0 \\ 1 & 0 & 1\end{pmatrix}}_{\mathbf{M}: \, 3 \times 3}
> \tag{1.18}$$
>
> In the [cell means parametrization](#def-cell-means-parametrization), the corresponding matrix is the [identity matrix](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-identity-matrix). So multiplying the cell means [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) by $\mathbf{M}$ gives the corner-point design matrix. The matrix $\mathbf{M}$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix), so the two fits have the same [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), according to [Proposition: The estimated mean at each covariate pattern is the same after an invertible change of the covariates](../chapters/hers-linear-models.llms.md#prp-mean-invertible-change). This reasoning also applies to the [sum-to-zero parametrization](#def-sum-to-zero-parametrization), with a different invertible matrix.
>
> Show R code
>
> ``` downlit
> treatment_groups <- dplyr::distinct(hers_dm, treatment) |>
>   dplyr::arrange(treatment)
> treatment_groups |>
>   dplyr::mutate(
>     corner_point = predict(hers_dm_lm2, treatment_groups),
>     cell_means = predict(hers_dm_lm2_no_int, treatment_groups),
>     sum_to_zero = predict(hers_dm_lm2_sum, treatment_groups)
>   )
> ```

For more options, see Dobson and Barnett [\[1, pp. 121–124\]](#ref-dobson4e) and the [`codingMatrices` package](https://CRAN.R-project.org/package=codingMatrices) [vignette](https://cran.r-project.org/web/packages/codingMatrices/vignettes/codingMatrices.pdf) (Venables [\[4\]](#ref-venablescodingMatrices)).

# 2 Ordinal covariates

We can create [ordinal variables](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in R using the [`ordered()`](https://rdrr.io/r/base/factor.html) function[^1]. In a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), [`lm()`](https://rdrr.io/r/stats/lm.html) gives an ordered factor [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast), which use the order of the [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var). The default [treatment contrasts](https://morrison-lab.github.io/sds/data.html#def-reference-level) of an unordered factor ignore the order.

> **NOTE:**
>
> **Example 2.1 (Physical activity in the HERS data)**
>
> In the [HERS data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[5\]](#ref-vittinghoff2e), the `physact` variable records each participant’s physical activity compared with other women of the same age, as the participant reported it. Its five [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var) run from 1 (much less active) to 5 (much more active):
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
> > Table 2.1: Number of participants with an LDL cholesterol measurement, and their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL (mg/dL), at each [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) of physical activity.
>
> We make `physact` an ordered factor and fit a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form):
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
> > Table 2.2: [Linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for LDL cholesterol (mg/dL) by physical activity [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var), with [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast).
>
> The linear, [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial), [cubic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-cubic-polynomial), and fourth-degree [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) describe how the five [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) vary with the level. The linear one describes a straight-line trend, and the others describe departures from that line.

> **NOTE:**
>
> **Theorem 2.1 (The linear polynomial contrast is a multiple of the slope through the level means)** Let an [ordinal covariate](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) have $K \ge 2$ [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var), coded $1, \ldots, K$, and let $\mu_j$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) at level $j$. Suppose that a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) and [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) [contrasts](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast) with weights $w_{dj}$:
>
> $$\mu_j = \beta_0 + \sum_{d=1}^{K-1} \beta_d w_{dj}
> \tag{2.1}$$
>
> Suppose that the weights of each contrast add to 0, and that the weights form [orthonormal vectors](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthonormal-vectors). Let $m$ be the mean of the codes, $(K + 1)/2$, and suppose that the weights of the linear contrast are
>
> $$w_{1j} = \frac{j - m}{s}, \qquad s \stackrel{\text{def}}{=}\sqrt{\sum_{j=1}^{K} {\mathopen{}\left(j - m\right)\mathclose{}}^2}
> \tag{2.2}$$
>
> Let $b$ be the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) the [least-squares line](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) through the $K$ [points](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $(j, \mu_j)$. Then the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the linear contrast is $s$ times $b$:
>
> $$\beta_1 = s \, b
> \tag{2.3}$$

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
> \tag{2.4}$$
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
> \tag{2.5}$$
>
> Finally, we combine [Equation 2.4](#eq-linear-polynomial-contrast-first) and [Equation 2.5](#eq-linear-polynomial-contrast-slope):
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
> \tag{2.6}$$

> **NOTE:**
>
> **Example 2.2 (Trend in LDL cholesterol across physical activity levels)** In [Example 2.1](#exm-ordinal-variable), the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has $K = 5$ [levels](https://morrison-lab.github.io/sds/data.html#def-categorical-var), coded 1 to 5. The mean of the codes is 3, so the factor $s$ in [Theorem 2.1](#thm-linear-polynomial-contrast) is:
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
> \tag{2.7}$$
>
> The model has as many [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) as levels, so its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) are the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) in [Table 2.1](#tbl-hers-ordinal). Dividing the linear coefficient and its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) by $s$ gives the [slope of](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) the line through the five sample means:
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
> > [![Five dots, one for the mean LDL cholesterol at each physical activity level, all between 143 and 147 mg/dL, with a nearly flat straight line through them. Vertical bars of about 5 to 10 mg/dL surround the dots and overlap.](linear-models-categorical-covariates_files/figure-revealjs/hers-ordinal-plot-1.png)](linear-models-categorical-covariates_files/figure-revealjs/hers-ordinal-plot-1.png "Figure 2.1: Mean LDL cholesterol at each physical activity level in the HERS data, with 95% confidence intervals from the linear model, and the least-squares line through the five sample means.")
> >
> > Figure 2.1: [Mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL cholesterol at each physical activity [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) in the [HERS data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from the [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), and the [least-squares line](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) through the five [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> [Figure 2.1](#fig-linear-polynomial-contrast) shows that this line barely falls. The trend is -0.1 mg/dL per level. Its 95% confidence interval runs from -1.5 to 1.3 mg/dL per level, so it includes 0. It also includes trends of about 1 mg/dL per level in either direction.

> **NOTE:**
>
> When working with [ordinal covariates](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in linear models:
>
> 1.  Use [`ordered()`](https://rdrr.io/r/base/factor.html) or `factor(ordered = TRUE)` to create the variable
> 2.  Consider using polynomial contrasts (`contr.poly`) which respect ordering
> 3.  Alternatively, treat the [ordinal variable](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) as numeric, if it is reasonable to assume that the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) changes by the same amount from each [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) to the next
> 4.  Check `?codingMatrices::contr.diff` for additional contrast options
>
> See Dobson and Barnett [\[1, Sec. 2.4.4, p. 43\]](#ref-dobson4e) and Vittinghoff et al. [\[5, Sec. 4.3.5, pp. 84–87\]](#ref-vittinghoff2e) for more details on contrasts for ordinal variables.

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[3\]

Wikipedia contributors, “Design matrix — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Design_matrix>

\[4\]

B. Venables, *codingMatrices: Alternative factor coding matrices for linear model formulae*. 2023. Available: <https://CRAN.R-project.org/package=codingMatrices>

\[5\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

Back to top

## Footnotes

[^1]: or equivalently, `factor(ordered = TRUE)`
