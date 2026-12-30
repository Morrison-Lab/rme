# Categorical and Ordinal Covariates in Linear Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-30: 22:21:16 (UTC)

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

### 1.0.1 Example: `birthweight`

In the birthweight example, the variable `sex` had only two observed values:

Show R code

``` downlit
unique(bw$sex)
#> [1] female male  
#> Levels: female male
```

If there are more than two observed values, we can’t just use a single variable with 0s and 1s.

### 1.0.2 Example: diabetes treatment in `hers`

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
> [![Fasting glucose against the numeric code for diabetes treatment. The group means are about 139 for none (code 1), 167 for insulin (code 2) and 157 for pills (code 3). The straight line rises from about 146 to about 164, so it passes above the first and third means and below the second.](linear-models-categorical-covariates_files/figure-html/unnamed-chunk-8-1.png)](linear-models-categorical-covariates_files/figure-html/unnamed-chunk-8-1.png "Figure 1.1: Fasting glucose by numeric coding of diabetes treatment: women (gray dots), group means (red triangles), and the fitted straight line (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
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
> && \text{(cancel the intercept term)}
> \\ &\quad = \beta_{x} k + \beta_{x} - \beta_{x} k
> && \text{(distribute the slope)}
> \\ &\quad = \beta_{x}
> && \text{(cancel)}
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

### 1.0.3 Let’s see what R does with categorical variables by default:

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

### 1.0.4 Re-parametrize with no intercept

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
> Table 1.7: Model of fasting glucose (mg/dL) with one mean for each diabetes treatment

### 1.0.5 Let’s see what these new models look like:

In [Figure 1.2](#fig-hers-dm-no-intcpt), the red line connects the three [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var). It rises from “none” ($X=1$) to “insulin” ($X=2$) and then falls to “pills” ($X=3$), which the black line from the numeric coding cannot do: according to [Proposition 1.1](#prp-numeric-coding-steps), the black line’s two steps are equal. Removing the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) changes the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) but not these estimated means, so one red line represents both versions of the model.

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
> [![The same glucose values and straight line, with a red line that joins the three estimated means of the categorical model. The red line rises from about 139 at none to about 167 at insulin, then falls to about 157 at pills.](linear-models-categorical-covariates_files/figure-html/unnamed-chunk-11-1.png)](linear-models-categorical-covariates_files/figure-html/unnamed-chunk-11-1.png "Figure 1.2: Estimated mean fasting glucose from the model with treatment as a categorical variable (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because X takes no other values.")
>
> Figure 1.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean fasting glucose from the model with treatment as a [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) (red) and from the numeric coding of diabetes treatment (black). The horizontal axis marks only 1, 2, and 3, because $X$ takes no other values.

### 1.0.6 Let’s see how R did that:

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
> The **corner-point parametrization**, also called **treatment coding**, of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level except the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). With level 1 as the reference level [\[1, p. 43\]](#ref-dobson4e), [\[2, p. 11\]](#ref-dunn2018generalized):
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
> \\ &\approx 167.5 \text{ mg/dL}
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
> > [![Estimated mean fasting glucose for none, insulin, and pills. A gray bar for none rises to a dashed line at about 139. One arrow goes up from that line to about 167 for insulin, and a shorter arrow goes up to about 157 for pills.](linear-models-categorical-covariates_files/figure-html/corner-point-coefs-plot-1.png)](linear-models-categorical-covariates_files/figure-html/corner-point-coefs-plot-1.png "Figure 1.3: How the corner-point parametrization builds each estimated mean glucose value. The gray bar and the dashed line show the intercept term, and each arrow shows one of the other coefficients.")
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
> The **cell means parametrization** of a [categorical predictor](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $X$ with levels $1, \ldots, K$ has no [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), and one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for each level [\[1, p. 42\]](#ref-dobson4e), [\[3\]](#ref-wikipedia_design_matrix):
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
> > [![Three bars from zero: about 139 for none, 167 for insulin, and 157 for pills. Each bar stands for one coefficient.](linear-models-categorical-covariates_files/figure-html/cell-means-coefs-plot-1.png)](linear-models-categorical-covariates_files/figure-html/cell-means-coefs-plot-1.png "Figure 1.4: The three coefficients of the cell means parametrization. Each bar is one coefficient, and it is also one estimated mean glucose value.")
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

There are more options; see Dobson and Barnett [\[1\]](#ref-dobson4e) §6.4.1 and the [`codingMatrices` package](https://CRAN.R-project.org/package=codingMatrices) [vignette](https://cran.r-project.org/web/packages/codingMatrices/vignettes/codingMatrices.pdf) (Venables [\[4\]](#ref-venablescodingMatrices)).

# 2 Ordinal covariates

(c.f. Dobson and Barnett [\[1\]](#ref-dobson4e) §2.4.4)

------------------------------------------------------------------------

We can create [ordinal variables](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in R using the [`ordered()`](https://rdrr.io/r/base/factor.html) function[^1].

> **NOTE:**
>
> **Example 2.1** The `hers` data [\[5\]](#ref-vittinghoff2e) is available in the `rmb` package:
>
> Show R code
>
> ``` downlit
> hers <- rmb::hers |> haven::zap_labels()
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers |> head()
> > ```
> >
> > Table 2.1: HERS data
>
> The `physact` variable records each participant’s self-reported physical activity, relative to other women her age, on an ordered five-level scale (1 = much less active, …, 5 = much more active). We make it an ordered factor so that [`lm()`](https://rdrr.io/r/stats/lm.html) uses polynomial contrasts, which respect the ordering, instead of the default treatment contrasts:
>
> Show R code
>
> ``` downlit
> hers <- hers |>
>   dplyr::mutate(physact_ord = ordered(physact))
>
> lm_physact <- lm(LDL ~ physact_ord, data = hers)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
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
> > Table 2.2: Mean LDL by physical-activity level, using polynomial contrasts
>
> With polynomial contrasts, each coefficient summarizes a trend component across the ordered levels: the linear term measures the strength and direction of a straight-line (monotone) trend in mean LDL across the levels, and the quadratic and higher terms capture curvature. The contrasts are orthonormal, so the linear coefficient is scaled by the contrast normalization; it is not the raw change in mean LDL per level. Here the linear-trend coefficient is small and not [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant), so these data show little evidence of a monotone association between physical-activity level and mean LDL cholesterol.

------------------------------------------------------------------------

For ordinal variables, we might want to use contrasts that respect the ordering of the categories. The default treatment contrasts don’t account for ordering.

> **NOTE:**
>
> When working with [ordinal covariates](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) in linear models:
>
> 1.  Use [`ordered()`](https://rdrr.io/r/base/factor.html) or `factor(ordered = TRUE)` to create the variable
> 2.  Consider using polynomial contrasts (`contr.poly`) which respect ordering
> 3.  Alternatively, treat the ordinal variable as numeric if equal spacing is reasonable
> 4.  Check `?codingMatrices::contr.diff` for additional contrast options
>
> See Dobson and Barnett [\[1\]](#ref-dobson4e) §2.4.4 for more details on contrasts for ordinal variables.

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
