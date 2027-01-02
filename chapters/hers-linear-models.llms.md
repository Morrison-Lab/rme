# Linear Models for the HERS Study

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

A worked example with several continuous predictors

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

The `birthweight` example in the [previous chapters](../chapters/Linear-models-overview.llms.md) carried a single [continuous predictor](https://morrison-lab.github.io/sds/data.html#def-continuous-var) (gestational age) alongside a binary group (sex), so every fitted model was a line — or a pair of lines — in a plane.

To see how the same ideas extend to **several continuous [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) at once**, we now work through a larger example: data from the Heart and Estrogen/Progestin Replacement Study (HERS).

We reuse the sequence of ideas developed on `birthweight` — parallel slopes, [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction), and stratification — but now with two continuous predictors (age and BMI), so the fitted models are surfaces in three dimensions rather than lines in a plane; the figures in the following subsections are interactive plots you can rotate. We then assess and compare these models with the goodness-of-fit, diagnostic, and model-selection tools from the [Goodness of Fit and Model Selection](../chapters/linear-models-fit-and-selection.llms.md) and [Diagnostics](../chapters/linear-model-diagnostics.llms.md) chapters.

> **NOTE:**
>
> - the [Linear (Gaussian) Models](../chapters/Linear-models-overview.llms.md) chapter, for the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#sec-understand-LMs)
> - the [Goodness of Fit and Model Selection](../chapters/linear-models-fit-and-selection.llms.md) chapter
> - the [Diagnostics](../chapters/linear-model-diagnostics.llms.md) chapter
> - the [Inference about Linear Models](../chapters/linear-models-inference.llms.md) chapter

# 1 Data and models

## 1.1 The `hers` data

> **NOTE:**
>
> This section is based on [\[1, Ch. 4\]](#ref-vittinghoff2e).

The “heart and estrogen/progestin study” (HERS) was a clinical trial of hormone therapy for prevention of recurrent heart attacks and death among 2,763 post-menopausal women with existing coronary heart disease (CHD) [\[2\]](#ref-HulleyStephen1998RToE).

The trial was conducted at 20 US clinical centers. Participants were randomized to receive either conjugated equine estrogens (0.625 mg/day) plus medroxyprogesterone acetate (2.5 mg/day) or a matching placebo [\[2\]](#ref-HulleyStephen1998RToE). Women were followed for a sample mean of 4.1 years [\[2\]](#ref-HulleyStephen1998RToE).

The primary outcome was nonfatal myocardial infarction or CHD death [\[2\]](#ref-HulleyStephen1998RToE).

The [`rmb` package](https://github.com/d-morrison/rmb) contains the [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of Vittinghoff et al. [\[1\]](#ref-vittinghoff2e). We convert hormone therapy assignment and statin use to factors, with “placebo” and “no” as their [reference levels](https://morrison-lab.github.io/sds/data.html#def-reference-level):

Show R code

``` downlit
hers <- rmb::hers |>
  dplyr::mutate(
    HT = haven::as_factor(HT) |>
      relevel(ref = "placebo"),
    statins = haven::as_factor(statins) |>
      relevel(ref = "no")
  )
```

### 1.1.1 Data as table

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers |> head()
> ```
>
> Table 1.1: `hers` data

### 1.1.2 Data as graph

Show R code

``` downlit
# Quarto does not pass `fig-alt` on to an interactive plot,
# so this function puts the text on the plot itself.
add_alt_text <- function(widget) {
  alt_text <- knitr::opts_current$get("fig.alt")
  htmlwidgets::onRender(
    widget,
    "function(el, x, text) {
      el.setAttribute('role', 'img');
      el.setAttribute('aria-label', text);
    }",
    data = alt_text
  )
}
```

In [Figure 1.1](#fig-hers-scatter), each point is one patient. The two groups cover similar [ranges](https://morrison-lab.github.io/mds/algebra-sums.html#def-range-of-variable) of age and BMI, and neither shows an obvious trend in LDL.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_scatter_data <- hers |>
>   dplyr::filter(!is.na(age), !is.na(BMI), !is.na(LDL), !is.na(statins))
> hers_scatter_no <- hers_scatter_data |> dplyr::filter(statins == "no")
> hers_scatter_yes <- hers_scatter_data |> dplyr::filter(statins == "yes")
>
> # One set of axis ranges, so that the panels can be compared.
> # The figures of the fitted planes compute their own ranges (hers_ranges),
> # because they filter the rows separately.
> hers_scatter_ranges <-
>   lapply(hers_scatter_data[c("age", "BMI", "LDL")], extendrange)
> hers_scatter_eye <- list(x = 1.8, y = 1.8, z = 0.9)
> hers_scatter_camera <- list(eye = hers_scatter_eye)
> hers_scatter_x <- list(
>   title = "Age (yr)", range = hers_scatter_ranges$age, nticks = 5
> )
> hers_scatter_y <- list(
>   title = "BMI (kg/m²)", range = hers_scatter_ranges$BMI, nticks = 5
> )
> hers_scatter_z <- list(title = "LDL (mg/dL)", range = hers_scatter_ranges$LDL)
> hers_scatter_axes <- list(
>   aspectmode = "cube", camera = hers_scatter_camera,
>   xaxis = hers_scatter_x, yaxis = hers_scatter_y, zaxis = hers_scatter_z
> )
>
> # The panels are stacked, because the axis titles of two panels
> # side by side do not fit when the window is narrow.
> hers_scatter_width <- c(0, 1)
> hers_scatter_top <- c(0.51, 0.98)
> hers_scatter_bottom <- c(0, 0.47)
> hers_scatter_scene_no <- hers_scatter_axes
> hers_scatter_scene_no$domain <-
>   list(x = hers_scatter_width, y = hers_scatter_top)
> hers_scatter_scene_yes <- hers_scatter_axes
> hers_scatter_scene_yes$domain <-
>   list(x = hers_scatter_width, y = hers_scatter_bottom)
> hers_scatter_title_no <- list(
>   text = "No statins", x = 0.5, y = 1,
>   xref = "paper", yref = "paper", showarrow = FALSE
> )
> hers_scatter_title_yes <- list(
>   text = "Yes statins", x = 0.5, y = 0.49,
>   xref = "paper", yref = "paper", showarrow = FALSE
> )
> hers_scatter_titles <- list(hers_scatter_title_no, hers_scatter_title_yes)
> hers_scatter_margin <- list(l = 0, r = 0, t = 0, b = 0)
> hers_scatter_marker_no <- list(size = 3, opacity = 0.5, color = "steelblue")
> hers_scatter_marker_yes <- list(size = 3, opacity = 0.5, color = "darkorange")
>
> plotly::plot_ly() |>
>   plotly::add_trace(
>     data = hers_scatter_no,
>     x = ~age, y = ~BMI, z = ~LDL,
>     type = "scatter3d", mode = "markers",
>     name = "No statins", scene = "scene",
>     marker = hers_scatter_marker_no
>   ) |>
>   plotly::add_trace(
>     data = hers_scatter_yes,
>     x = ~age, y = ~BMI, z = ~LDL,
>     type = "scatter3d", mode = "markers",
>     name = "Yes statins", scene = "scene2",
>     marker = hers_scatter_marker_yes
>   ) |>
>   plotly::layout(
>     showlegend = FALSE, # each panel has its own title
>     margin = hers_scatter_margin,
>     annotations = hers_scatter_titles,
>     scene = hers_scatter_scene_no,
>     scene2 = hers_scatter_scene_yes
>   ) |>
>   add_alt_text()
> ```
>
> Figure 1.1: `hers` data (Vittinghoff et al. [\[1\]](#ref-vittinghoff2e)): age (years) and BMI (kg/m²) vs. baseline LDL (mg/dL), split by statin use (top: no statins; bottom: statins).

### 1.1.3 Key variables

[Figure 1.2](#fig-hers-key-vars) plots each pair of key variables, colored by statin use. LDL tends to be lower among patients taking statins, and its [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is similar in the two hormone therapy groups. LDL is only weakly [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) with BMI and with age.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(GGally)
> hers |>
>   dplyr::select(LDL, HT, BMI, statins, age) |>
>   ggpairs(
>     mapping = aes(col = statins),
>     lower = list(continuous = GGally::wrap("points", alpha = 0.3)),
>     columnLabels = c(
>       "LDL (mg/dL)",
>       "HT",
>       "BMI (kg/m²)",
>       "Statins",
>       "Age (yr)"
>     )
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Grid of plots for each pair of LDL, hormone therapy, BMI, statin use and age, colored by statin use. LDL is right-skewed, and its box plots lie lower for patients taking statins than for the others. The two hormone therapy groups look alike for every variable. LDL has correlations of 0.06 with BMI and -0.05 with age, and BMI and age have a correlation of -0.16.](hers-linear-models_files/figure-revealjs/unnamed-chunk-5-1.png)](hers-linear-models_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 1.2: Key variables in hers data: outcome (LDL), treatment (HT), and covariates (BMI, statins, age)")
>
> Figure 1.2: Key variables in `hers` data: outcome (LDL), treatment (HT), and [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) (BMI, statins, age)

### 1.1.4 Data notation

Let’s define some notation to represent this data:

- $Y$: LDL cholesterol (mg/dL)
- $A$: age (years)
- $B$: BMI (kg/m²)
- $T$: hormone therapy treatment assignment (“placebo” or “hormone therapy”)
- $H$: [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for $T$ = “hormone therapy”
  - $H = 0$ if $T$ = “placebo”
  - $H = 1$ if $T$ = “hormone therapy”
- $U$: statin use (“no” or “yes”)
- $V$: indicator variable for $U$ = “yes”
  - $V = 0$ if $U$ = “no”
  - $V = 1$ if $U$ = “yes”

“Placebo” is the **[reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level)** for the [categorical variable](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $T$, and “no” is the **reference level** for statin use $U$. The choice of reference level is arbitrary; it only affects the interpretation of the intercept and corresponding indicator coefficients.

Since LDL is measured at **baseline** (before the hormone therapy was administered), $H$ is not included as a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) in our [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for baseline LDL. In those models, we instead focus on statin use $U$ (and its indicator $V$) as the key grouping variable. We use $H$ only in models for LDL after one year.

## 1.2 Parallel-planes model

Just as the birthweight parallel-lines model assumes that sex shifts the intercept but not the age slope (parallel lines in 2D), the parallel-planes model for the HERS data assumes a flat regression surface over the age-BMI space: the slope of mean LDL with respect to BMI is the same at every age, and the slope with respect to age is the same at every BMI.

We use age ($A$) and BMI ($B$) as predictors—not hormone therapy ($H$)—because LDL is measured at **baseline**, before treatment was administered.

$$\begin{aligned}
Y\mid A, B &\ \sim_{\operatorname{ciid}}\ {\operatorname{N}\mathopen{}\left(\mu\mathopen{}\left(A, B\right)\mathclose{}, \sigma^2\right)\mathclose{}}
\\
\mu\mathopen{}\left(a, b\right)\mathclose{} &= \beta_{0} + \beta_{A} a + \beta_{B} b
\end{aligned}
\tag{1.1}$$

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lm1 <- lm(
>   formula = LDL ~ age + BMI,
>   data = hers,
>   na.action = na.exclude
> )
> hers_plot_data <- hers |>
>   dplyr::filter(!is.na(age), !is.na(BMI), !is.na(LDL))
>
> hers_lm1 |>
>   parameters::parameters() |>
>   parameters::print_md(
>     select = "{estimate} ({ci})"
>   )
> ```
>
> | Parameter   |    Coefficient (CI)     |
> |:------------|:-----------------------:|
> | (Intercept) | 151.44 (134.24, 168.65) |
> | age         |  -0.25 ( -0.47, -0.04)  |
> | BMI         |   0.37 ( 0.11, 0.63)    |
>
> Table 1.2: [Regression](../chapters/Intro-to-GLMs.llms.md#def-regression-model) [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for [Model 1.1](#eq-hers-parallel), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

Show R code

``` downlit
# One set of axis ranges, so that the panels can be compared.
hers_ranges <- lapply(hers_plot_data[c("age", "BMI", "LDL")], extendrange)
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_no <- hers_plot_data |> dplyr::filter(statins == "no")
>
> plotly::plot_ly(
>   x = hers_no[["age"]],
>   y = hers_no[["BMI"]],
>   z = hers_no[["LDL"]],
>   type = "scatter3d",
>   mode = "markers",
>   name = "No statins",
>   marker = list(size = 3, opacity = 0.3, color = "steelblue")
> ) |>
>   regress3d::add_3d_surface(
>     model = hers_lm1,
>     data = hers_plot_data,
>     showlegend = TRUE
>   ) |>
>   plotly::layout(
>     legend = list(orientation = "h"),
>     margin = list(l = 0, r = 0, t = 0, b = 0),
>     scene = list(
>       aspectmode = "cube",
>       camera = list(eye = list(x = 2.1, y = 2.1, z = 1.1)),
>       xaxis = list(
>         title = "Age (yr)", range = hers_ranges$age, nticks = 5
>       ),
>       yaxis = list(
>         title = "BMI (kg/m\u00b2)", range = hers_ranges$BMI, nticks = 5
>       ),
>       zaxis = list(title = "LDL (mg/dL)", range = hers_ranges$LDL)
>     )
>   ) |>
>   add_alt_text()
> ```
>
> \(a\) Fitted regression surface from [Model 1.1](#eq-hers-parallel) (patients not taking statins)
>
> Show R code
>
> ``` downlit
> hers_yes <- hers_plot_data |> dplyr::filter(statins == "yes")
>
> plotly::plot_ly(
>   x = hers_yes[["age"]],
>   y = hers_yes[["BMI"]],
>   z = hers_yes[["LDL"]],
>   type = "scatter3d",
>   mode = "markers",
>   name = "Yes statins",
>   marker = list(size = 3, opacity = 0.3, color = "darkorange")
> ) |>
>   regress3d::add_3d_surface(
>     model = hers_lm1,
>     data = hers_plot_data,
>     showlegend = TRUE
>   ) |>
>   plotly::layout(
>     legend = list(orientation = "h"),
>     margin = list(l = 0, r = 0, t = 0, b = 0),
>     scene = list(
>       aspectmode = "cube",
>       camera = list(eye = list(x = 2.1, y = 2.1, z = 1.1)),
>       xaxis = list(
>         title = "Age (yr)", range = hers_ranges$age, nticks = 5
>       ),
>       yaxis = list(
>         title = "BMI (kg/m\u00b2)", range = hers_ranges$BMI, nticks = 5
>       ),
>       zaxis = list(title = "LDL (mg/dL)", range = hers_ranges$LDL)
>     )
>   ) |>
>   add_alt_text()
> ```
>
> \(b\) Fitted regression surface from [Model 1.1](#eq-hers-parallel) (patients taking statins)
>
> Figure 1.3: Regression surface [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [Model 1.1](#eq-hers-parallel), drawn over the patients in each statin group. The surface is the same in both panels.

The coefficient estimates in [Table 1.2](#tbl-hers-lm1) quantify the shape of these surfaces. In [Figure 1.3](#fig-hers-parallel-fit), both panels ([Figure 1.3 (a)](#fig-hers-parallel-fit-no) and [Figure 1.3 (b)](#fig-hers-parallel-fit-yes)) display the same [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) flat plane: the parallel-planes model constrains the age and BMI [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) to be the same regardless of statin use. Patients taking statins ([Figure 1.3 (b)](#fig-hers-parallel-fit-yes)) tend to have lower LDL values on average — a shift the parallel-planes model cannot capture, because it does not include statin use as a predictor.

## 1.3 Interaction model

### 1.3.1 Model and fitted surface

In the parallel-planes model, the BMI slope is the same regardless of age. Just as we added a sex-age [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) to the birthweight model to allow the age slope to differ between males and females, we now add an age-BMI interaction to allow the BMI slope to vary with age.

$$\begin{aligned}
Y\mid A, B &\ \sim_{\operatorname{ciid}}\ {\operatorname{N}\mathopen{}\left(\mu\mathopen{}\left(A, B\right)\mathclose{}, \sigma^2\right)\mathclose{}}
\\
\mu\mathopen{}\left(a, b\right)\mathclose{} &= \beta_{0} + \beta_{A} a + \beta_{B} b + \beta_{AB} \mathopen{}\left(a \cdot b\right)\mathclose{}
\end{aligned}
\tag{1.2}$$

The [slope of mean LDL](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to BMI now depends on age. At age 0, it is $\beta_{B}$:

$$\begin{aligned}
\frac{\partial}{\partial b} \mu\mathopen{}\left({{\color{red}{a}}}, b\right)\mathclose{} &= \beta_{B} + \beta_{AB} \cdot{{\color{red}{a}}}
\\
\frac{\partial}{\partial b} \mu\mathopen{}\left({{\color{red}{0}}}, b\right)\mathclose{} &= \beta_{B} + \beta_{AB} \cdot{{\color{red}{0}}}
\\ &= \beta_{B}
\end{aligned}
\tag{1.3}$$

So the [slope of mean LDL](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to BMI changes by $\beta_{AB}$ for each one-year increase in age.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lm2 <- lm(
>   LDL ~ age + BMI + age:BMI,
>   data = hers,
>   na.action = na.exclude
> )
>
> hers_lm2 |>
>   parameters::parameters() |>
>   parameters::print_md(
>     select = "{estimate} ({ci})"
>   )
> ```
>
> | Parameter   |    Coefficient (CI)     |
> |:------------|:-----------------------:|
> | (Intercept) | 194.29 (120.49, 268.09) |
> | age         |  -0.90 ( -2.01, 0.21)   |
> | BMI         |  -1.13 ( -3.65, 1.39)   |
> | age × BMI   |   0.02 ( -0.02, 0.06)   |
>
> Table 1.3: [Regression](../chapters/Intro-to-GLMs.llms.md#def-regression-model) [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for [Model 1.2](#eq-hers-interact), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plotly::plot_ly(
>   x = hers_no[["age"]],
>   y = hers_no[["BMI"]],
>   z = hers_no[["LDL"]],
>   type = "scatter3d",
>   mode = "markers",
>   name = "No statins",
>   marker = list(size = 3, opacity = 0.3, color = "steelblue")
> ) |>
>   regress3d::add_3d_surface(
>     model = hers_lm2,
>     data = hers_plot_data,
>     showlegend = TRUE
>   ) |>
>   plotly::layout(
>     legend = list(orientation = "h"),
>     margin = list(l = 0, r = 0, t = 0, b = 0),
>     scene = list(
>       aspectmode = "cube",
>       camera = list(eye = list(x = 2.1, y = 2.1, z = 1.1)),
>       xaxis = list(
>         title = "Age (yr)", range = hers_ranges$age, nticks = 5
>       ),
>       yaxis = list(
>         title = "BMI (kg/m\u00b2)", range = hers_ranges$BMI, nticks = 5
>       ),
>       zaxis = list(title = "LDL (mg/dL)", range = hers_ranges$LDL)
>     )
>   ) |>
>   add_alt_text()
> ```
>
> \(a\) Fitted regression surface from [Model 1.2](#eq-hers-interact) (patients not taking statins)
>
> Show R code
>
> ``` downlit
> plotly::plot_ly(
>   x = hers_yes[["age"]],
>   y = hers_yes[["BMI"]],
>   z = hers_yes[["LDL"]],
>   type = "scatter3d",
>   mode = "markers",
>   name = "Yes statins",
>   marker = list(size = 3, opacity = 0.3, color = "darkorange")
> ) |>
>   regress3d::add_3d_surface(
>     model = hers_lm2,
>     data = hers_plot_data,
>     showlegend = TRUE
>   ) |>
>   plotly::layout(
>     legend = list(orientation = "h"),
>     margin = list(l = 0, r = 0, t = 0, b = 0),
>     scene = list(
>       aspectmode = "cube",
>       camera = list(eye = list(x = 2.1, y = 2.1, z = 1.1)),
>       xaxis = list(
>         title = "Age (yr)", range = hers_ranges$age, nticks = 5
>       ),
>       yaxis = list(
>         title = "BMI (kg/m\u00b2)", range = hers_ranges$BMI, nticks = 5
>       ),
>       zaxis = list(title = "LDL (mg/dL)", range = hers_ranges$LDL)
>     )
>   ) |>
>   add_alt_text()
> ```
>
> \(b\) Fitted regression surface from [Model 1.2](#eq-hers-interact) (patients taking statins)
>
> Figure 1.4: Regression surface [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [Model 1.2](#eq-hers-interact), drawn over the patients in each statin group. The surface is the same in both panels.

Unlike the flat parallel-planes surface, the interaction model produces a twisted regression surface. The BMI slope changes with age: at any given age, the BMI slope equals the base BMI coefficient plus the interaction coefficient times that age. In [Figure 1.4](#fig-hers-interact-fit), both panels ([Figure 1.4 (a)](#fig-hers-interact-fit-no) and [Figure 1.4 (b)](#fig-hers-interact-fit-yes)) plot the same interaction-model surface. Statin use is used only to partition the observed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) points for visual clarity.

### 1.3.2 Inference for a sum of coefficients

> **NOTE:**
>
> **Example 1.1 (Effect of hormone therapy among statin users)** HERS randomly assigned participants to hormone therapy or placebo. We model LDL cholesterol after one year ($Y$) as a function of hormone therapy ($H$) and statin use at baseline ($V$):
>
> $$\mu(h, v) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid H=h, V=v\right]\mathclose{}}} = \beta_0 + \beta_H h + \beta_V v + \beta_{HV} (h \cdot v)
> \tag{1.4}$$
>
> Among statin users, the difference in mean LDL cholesterol between hormone therapy and placebo is:
>
> $$\begin{aligned}
> \Delta \mu
> &\stackrel{\text{def}}{=}\mu(1, 1) - \mu(0, 1)
> && \text{(definition)}
> \\
> &= (\beta_0 + \beta_H + \beta_V + \beta_{HV}) - (\beta_0 + \beta_V)
> && \text{(use the model)}
> \\
> &= \beta_H + \beta_{HV}
> && \text{(subtract the equal terms)}
> \end{aligned}
> \tag{1.5}$$
>
> This effect is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so no single line of the regression table shows its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE). We compute the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) by the [formula for a difference in means](../chapters/linear-models-inference.llms.md#thm-ci-diff-means), with $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= (0, 1, 0, 1)$:
>
> Show R code
>
> ``` downlit
> hers_ht <- lm(LDL1 ~ HT * statins, data = hers)
>
> ht_diff_x <- c(0, 1, 0, 1)
> ht_est <- sum(ht_diff_x * coef(hers_ht))
> ht_se <- sqrt(drop(
>   t(ht_diff_x) %*% vcov(hers_ht) %*% ht_diff_x
> ))
> ht_df <- df.residual(hers_ht)
> ht_ci <- ht_est + c(-1, 1) * qt(0.975, ht_df) * ht_se
> c(estimate = ht_est, lower = ht_ci[1], upper = ht_ci[2])
> #>  estimate     lower     upper 
> #> -11.48394 -16.27327  -6.69461
> ```
>
> Hormone therapy reduces mean LDL cholesterol among statin users by an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) 11.5 mg/dL (95% confidence interval 6.7 to 16.3).
>
> As a check, we make statin users the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) and refit the model. The hormone therapy coefficient is then the effect among statin users, and it has the same confidence interval:
>
> Show R code
>
> ``` downlit
> hers_ht_users <- lm(
>   LDL1 ~ HT * relevel(statins, ref = "yes"),
>   data = hers
> )
> confint(hers_ht_users)[2, ]
> #>     2.5 %    97.5 % 
> #> -16.27327  -6.69461
> ```
>
> [Figure 1.5](#fig-hers-lincom) shows the estimates for both groups.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dplyr::bind_rows(
> >   "No statins" = c(coef(hers_ht)[2], confint(hers_ht)[2, ]) |>
> >     setNames(c("est", "lower", "upper")),
> >   "Statins" = c(est = ht_est, lower = ht_ci[1], upper = ht_ci[2]),
> >   .id = "group"
> > ) |>
> >   ggplot(aes(x = group, y = est, ymin = lower, ymax = upper)) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_pointrange() +
> >   labs(
> >     x = "Statin use at baseline",
> >     y = "Difference in mean LDL (mg/dL)"
> >   )
> > ```
> >
> > [![Two point estimates with confidence interval bars, both below a dashed line at zero. The estimate for participants who do not use statins is farther below zero than the estimate for statin users, and its interval is narrower.](hers-linear-models_files/figure-revealjs/hers-lincom-plot-1.png)](hers-linear-models_files/figure-revealjs/hers-lincom-plot-1.png "Figure 1.5: Hormone therapy reduces mean LDL cholesterol more among participants who do not use statins. Each dot is the mean year 1 LDL cholesterol on hormone therapy minus the mean on placebo. Bars are 95% confidence intervals.")
> >
> > Figure 1.5: Hormone therapy reduces mean LDL cholesterol more among participants who do not use statins. Each dot is the mean year 1 LDL cholesterol on hormone therapy minus the mean on placebo. Bars are 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> *Remark 1.1* (Package functions for sums of coefficients).
>
> Stata’s `lincom` command does the calculation in [Example 1.1](#exm-hers-lincom). In R, [`marginaleffects::hypotheses()`](https://marginaleffects.com/bonus/hypothesis.html) takes the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) as text, where `b2` is the second [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and `b4` is the fourth:
>
> Show R code
>
> ``` downlit
> marginaleffects::hypotheses(
>   hers_ht,
>   hypothesis = "b2 + b4 = 0",
>   df = df.residual(hers_ht)
> )
> ```
>
> Without the `df` [argument](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument), the function uses the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) instead of the $t$ [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution).

> **NOTE:**
>
> *Remark 1.2* (A package function for the effect in each group).
>
> [Example 1.1](#exm-hers-lincom) gives the effect of hormone therapy among statin users. The function [`interactions::sim_slopes()`](https://interactions.jacob-long.com/) gives that effect at every level of a second, [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var) in one call, where `pred` is the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) whose effect we want and `modx` is the second covariate:
>
> Show R code
>
> ``` downlit
> interactions::sim_slopes(hers_ht, pred = HT, modx = statins, confint = TRUE)
> ```
>
> The output has one [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and one [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for each statin group, and the result for `statins = yes` agrees with [Example 1.1](#exm-hers-lincom). The package calls these estimates “simple [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope)”.

## 1.4 Stratified model

In the age–BMI models for baseline LDL, statin use ($U$) only split the plots. Here it enters the model for baseline LDL, as the stratifying variable.

As an alternative to the age–BMI models fit previously, we can model LDL as a function of BMI, stratifying by statin use (i.e., fitting a separate intercept and BMI slope for each statin group). We omit age from this stratified specification to keep it simple and focus on how the BMI–LDL relationship differs by statin use; age could be added back as an additional covariate if desired.

$${{\mathbb{E}\mathopen{}\left[Y \mid B=b, V=v\right]\mathclose{}}} =
\gamma_{\text{no}} (1-v) + \gamma_{B,\text{no}}\, b (1-v) +
\gamma_{\text{yes}} v + \gamma_{B,\text{yes}}\, b v
\tag{1.6}$$

Here $Y$ is LDL. We can [fit](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) the same model using reference coding, also called [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) coding, with an overall [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), a main effect for statin use, a BMI [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), and a statin–BMI [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction):

$${{\mathbb{E}\mathopen{}\left[Y \mid B=b, V=v\right]\mathclose{}}} =
\beta_0 + \beta_V\, v + \beta_B\, b + \beta_{VB}\, (v \cdot b)
\tag{1.7}$$

[Proposition: The stratified model is the interaction model with other coefficients](../chapters/Linear-models-overview.llms.md#prp-stratified-interaction) states the same relation for the birthweight models. Its proof also applies here, with statin use $V$ in place of sex and BMI $B$ in place of age: each statin group has its own line, and matching the lines gives the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of one model from those of the other.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lm_strat <-
>   hers |>
>   lm(
>     formula = LDL ~ statins + statins:BMI - 1,
>     data = _,
>     na.action = na.exclude
>   )
>
> hers_lm_strat |>
>   parameters::parameters() |>
>   parameters::print_md(
>     select = "{estimate} ({ci})"
>   )
> ```
>
> | Parameter           |    Coefficient (CI)     |
> |:--------------------|:-----------------------:|
> | statins (no)        | 132.81 (123.87, 141.76) |
> | statins (yes)       | 136.69 (124.24, 149.13) |
> | statins (no) × BMI  |   0.64 ( 0.33, 0.95)    |
> | statins (yes) × BMI |  -0.08 ( -0.51, 0.35)   |
>
> Table 1.4: Stratified regression estimates for `hers` data ([Model 1.6](#eq-hers-strat)) with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lm_statins_interact <- lm(
>   LDL ~ statins + BMI + statins:BMI,
>   data = hers,
>   na.action = na.exclude
> )
>
> hers_lm_statins_interact |>
>   parameters::parameters() |>
>   parameters::print_md(
>     select = "{estimate} ({ci})"
>   )
> ```
>
> | Parameter           |    Coefficient (CI)     |
> |:--------------------|:-----------------------:|
> | (Intercept)         | 132.81 (123.87, 141.76) |
> | statins (yes)       |  3.87 (-11.46, 19.20)   |
> | BMI                 |   0.64 ( 0.33, 0.95)    |
> | statins (yes) × BMI |  -0.72 ( -1.25, -0.19)  |
>
> Table 1.5: Regression parameter estimates for [Model 1.7](#eq-hers-strat-interact) with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

## 1.5 Predictions after rescaling covariates

Centering a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), measuring it in another unit, or choosing another [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) changes the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a model. None of these changes affects a [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), because each one multiplies the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) by an [invertible matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix).

> **NOTE:**
>
> **Theorem 1.1 (The estimated coefficients after an invertible change of the covariates are the inverse matrix times the original estimates)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of $n$ [observed outcomes](https://morrison-lab.github.io/pds/random-variables.html#def-realization), and let $\mathbf{X}$ be the $n\times p$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix). Suppose that $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) from the design matrix $\mathbf{X}$. Let $\mathbf{M}$ be an [invertible matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix) with $p$ rows and $p$ columns, and let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}$ be the ordinary least squares estimate from the design matrix $\mathbf{X}\mathbf{M}$.
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}$ is the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of $\mathbf{M}$ times $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$:
>
> $$\underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}}_{p \times 1} = \underbrace{{\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1}}_{p \times p} \, \underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{p \times 1}
> \tag{1.8}$$

> **NOTE:**
>
> *Proof*. First we show that $\mathbf{X}\mathbf{M}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank), so that it has an [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}$ be a [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) that solves $\mathbf{X}\mathbf{M}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. Since $\mathbf{X}$ has full column rank, $\mathbf{M}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. Since $\mathbf{M}$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{u}}\vphantom{u}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. Only the [zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector) solves the first equation, so $\mathbf{X}\mathbf{M}$ has full column rank.
>
> Then we compute $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}$:
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}
> &= {\mathopen{}\left({\mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}\right)\mathclose{}}^{-1} \, {\mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(ordinary least squares estimate)}
> \\ &= {\mathopen{}\left({\mathbf{M}}^{\top} \, {\mathbf{X}}^{\top} \mathbf{X} \, \mathbf{M}\right)\mathclose{}}^{-1} \, {\mathbf{M}}^{\top} \, {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(transpose of a product)}
> \\ &= {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \, {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \, {\mathopen{}\left({\mathbf{M}}^{\top}\right)\mathclose{}}^{-1} \, {\mathbf{M}}^{\top} \, {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(inverse of a product)}
> \\ &= {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \, {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \, {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}
> \\ &\quad \text{(an inverse times its matrix is the identity matrix)}
> \\ &= {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \, \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \\ &\quad \text{(ordinary least squares estimate)}
> \end{aligned}
> \tag{1.9}$$
>
> These steps use the rules for [the transpose of a product](https://morrison-lab.github.io/lads/linear-algebra-transposes.html#thm-transpose-product) and for [the inverse of a product](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#thm-inverse-product).

> **NOTE:**
>
> **Example 1.2 (Changing the reference level for statin use)**
>
> [Example 1.1](#exm-hers-lincom) [fits](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) one model twice, first with no statin use as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level), and then with statin use as the reference level. The second fit replaces the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $v$ of statin use with the indicator $1 - v$ of no statin use. This change multiplies each [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) by an [invertible matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix) $\mathbf{M}$:
>
> $$\underbrace{\begin{pmatrix}1 & h & v & hv\end{pmatrix}}_{1 \times 4} \, \underbrace{\begin{pmatrix}1 & 0 & 1 & 0 \\ 0 & 1 & 0 & 1 \\ 0 & 0 & -1 & 0 \\ 0 & 0 & 0 & -1\end{pmatrix}}_{\mathbf{M}: \, 4 \times 4}
> = \underbrace{\begin{pmatrix}1 & h & 1 - v & h(1 - v)\end{pmatrix}}_{1 \times 4}
> \tag{1.10}$$
>
> Making the change twice gives back the original design matrix, so $\mathbf{M}$ is its own [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse). According to [Theorem 1.1](#thm-ols-invertible-change), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) hormone therapy [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in the second fit is the second entry of $\mathbf{M}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, which is $\hat{\beta}_H + \hat{\beta}_{HV}$. That [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the effect among statin users in [Equation 1.5](#eq-hers-lincom).
>
> This code compares $\mathbf{M}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ with the second fit:
>
> Show R code
>
> ``` downlit
> level_change_entries <- c(
>   1, 0, 0, 0,
>   0, 1, 0, 0,
>   1, 0, -1, 0,
>   0, 1, 0, -1
> )
> level_change <- matrix(level_change_entries, nrow = 4)
> estimates_by_theorem <- drop(level_change %*% coef(hers_ht))
> estimates_refit <- coef(hers_ht_users)
> tibble::tibble(theorem = estimates_by_theorem, refit = estimates_refit)
> ```
>
> The two columns are equal, and the second line is the hormone therapy coefficient, -11.5 mg/dL.

> **NOTE:**
>
> **Proposition 1.1 (The estimated mean at each covariate pattern is the same after an invertible change of the covariates)** Suppose that the conditions of [Theorem 1.1](#thm-ols-invertible-change) hold. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) in the original model, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}= {\mathbf{M}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be the same pattern in the new model.
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}$ in the new model is equal to the estimated mean $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ in the original model:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \tag{1.11}$$

> **NOTE:**
>
> *Proof*. The [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) the new [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) for the pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M}$, which is the [transpose](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}$. We compute the new [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}
> && \text{(dot product as a matrix product)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M} \, \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}
> && \text{(transpose of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\text{)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M} \, {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \, \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(the new estimate)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(a matrix times its inverse)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(matrix product as a dot product)}
> \end{aligned}
> \tag{1.12}$$
>
> The third row uses [Equation 1.8](#eq-ols-invertible-change).

> **NOTE:**
>
> **Theorem 1.2 (The estimated standard error of each estimated mean is the same after an invertible change of the covariates)** Suppose that the conditions of [Proposition 1.1](#prp-mean-invertible-change) hold, and that the number $n$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is larger than the number $p$ of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).
>
> The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}\right)\mathclose{}}$ in the new model is equal to the estimated standard error ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ in the original model:
>
> $${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}\right)\mathclose{}} = {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \tag{1.13}$$

> **NOTE:**
>
> *Proof*. According to [Proposition 1.1](#prp-mean-invertible-change), the two models have the same [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value). They then have the same [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) $\operatorname{RSS}$. They also have the same numbers $n$ and $p$, so the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2 = \operatorname{RSS}/ (n- p)$ of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$ is the same.
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) is $\hat{\sigma}^2 {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$ in the original model. In the new model, $\mathbf{X}\mathbf{M}$ takes the place of $\mathbf{X}$. The [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of an estimated [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is a [quadratic form](../chapters/linear-models-inference.llms.md#thm-est-se-mean) in the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern):
>
> $$\begin{aligned}
> {\mathopen{}\left({\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> &= \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}}^{\top} {\mathopen{}\left({\mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}
> \\ &\quad \text{(quadratic form)}
> \\ &= \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M} \, {\mathopen{}\left({\mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}}^{\top} \mathopen{}\left(\mathbf{X}\mathbf{M}\right)\mathclose{}\right)\mathclose{}}^{-1} \, {\mathbf{M}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}}\text{)}
> \\ &= \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M} \, {\mathopen{}\left({\mathbf{M}}^{\top} \, {\mathbf{X}}^{\top} \mathbf{X} \, \mathbf{M}\right)\mathclose{}}^{-1} \, {\mathbf{M}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(transpose of a product)}
> \\ &= \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathbf{M} \, {\mathopen{}\left(\mathbf{M}\right)\mathclose{}}^{-1} \, {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \, {\mathopen{}\left({\mathbf{M}}^{\top}\right)\mathclose{}}^{-1} \, {\mathbf{M}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(inverse of a product)}
> \\ &= \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(each matrix times its inverse)}
> \\ &= {\mathopen{}\left({\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> \\ &\quad \text{(quadratic form in the original model)}
> \end{aligned}
> \tag{1.14}$$
>
> Neither estimated standard error is negative, so taking the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of both sides gives [Equation 1.13](#eq-se-invertible-change).

> **NOTE:**
>
> **Corollary 1.1 (The confidence interval for each mean is the same after an invertible change of the covariates)** Suppose that the conditions of [Theorem 1.2](#thm-se-invertible-change) hold in a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form). Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution with $n- p$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist).
>
> According to [Theorem 1.2](#thm-se-invertible-change), the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ is the same in both models:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}\right)\mathclose{}}
> = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \tag{1.15}$$

> **NOTE:**
>
> *Proof*. Each side is the [interval for a mean](../chapters/linear-models-inference.llms.md#thm-ci-mean) in one of the models. The two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) are equal because of [Equation 1.11](#eq-mean-invertible-change). The two [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) are equal because of [Equation 1.13](#eq-se-invertible-change). The [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) is the same because both models have $n- p$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist).

> **NOTE:**
>
> **Corollary 1.2 (The prediction interval for each new observation is the same after an invertible change of the covariates)** Suppose that the conditions of [Corollary 1.1](#cor-ci-invertible-change) hold. Let $Y^*$ be a [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation) with the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that the models were [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to.
>
> According to [Theorem 1.2](#thm-se-invertible-change), the 95% [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for $Y^*$ is the same in both models:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{z}}\vphantom{z}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}}\right)\mathclose{}}
> = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \tag{1.16}$$

> **NOTE:**
>
> *Proof*. Each side is the [interval for a new observation](../chapters/linear-models-inference.llms.md#thm-prediction-interval) in one of the models. The two centers are equal because of [Equation 1.11](#eq-mean-invertible-change), and the [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ is the same because both models have $n- p$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist).
>
> The [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two terms:
>
> $$\begin{aligned}
> {\mathopen{}\left({\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> &= \hat{\sigma}^2 \mathopen{}\left(1 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
> && \text{(prediction error)}
> \\
> &= \hat{\sigma}^2 + \hat{\sigma}^2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> && \text{(distribute)}
> \\
> &= \hat{\sigma}^2 + {\mathopen{}\left({\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(estimated mean)}
> \end{aligned}
> \tag{1.17}$$
>
> The proof of [Theorem 1.2](#thm-se-invertible-change) shows that both terms are the same in the new model.

> **NOTE:**
>
> **Example 1.3 (Centering age and BMI in the interaction model)**
>
> In [Model 1.2](#eq-hers-interact), the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of BMI is the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for BMI at age 0. Subtracting 65 years from age and 25 kg/m² from BMI makes it the slope at age 65. These subtractions multiply each [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) by one $4 \times 4$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix):
>
> $$\begin{aligned}
> &\begin{pmatrix}1 & a & b & ab\end{pmatrix} \begin{pmatrix}1 & -65 & -25 & 1625 \\ 0 & 1 & 0 & -25 \\ 0 & 0 & 1 & -65 \\ 0 & 0 & 0 & 1\end{pmatrix}
> \\ &= \begin{pmatrix}1 & a - 65 & b - 25 & (a - 65)(b - 25)\end{pmatrix}
> \end{aligned}
> \tag{1.18}$$
>
> Adding 65 and 25 back gives the original design matrix, so this matrix is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix).
>
> This code computes the 95% [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for the LDL cholesterol of a new 70-year-old participant with a BMI of 30 kg/m², with and without centering:
>
> Show R code
>
> ``` downlit
> hers_centered <- dplyr::mutate(
>   hers,
>   age_from_65 = age - 65,
>   bmi_from_25 = BMI - 25
> )
> hers_lm2_centered <- lm(
>   LDL ~ age_from_65 + bmi_from_25 + age_from_65:bmi_from_25,
>   data = hers_centered
> )
> new_participant <- data.frame(
>   age = 70,
>   BMI = 30,
>   age_from_65 = 5,
>   bmi_from_25 = 5
> )
> pi_original <- predict(
>   hers_lm2,
>   newdata = new_participant,
>   interval = "prediction"
> )
> pi_centered <- predict(
>   hers_lm2_centered,
>   newdata = new_participant,
>   interval = "prediction"
> )
> pi_both <- rbind(pi_original, pi_centered)
> rownames(pi_both) <- c("original", "centered")
> pi_both
> #>              fit     lwr     upr
> #> original 144.999 71.0293 218.969
> #> centered 144.999 71.0293 218.969
> ```
>
> As [Corollary 1.2](#cor-pi-invertible-change) states, both models give the same [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value), 145 mg/dL, and the same [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), from 71 to 219 mg/dL.

# 2 Comparing and checking the models

## 2.1 Goodness of fit

We compare the parallel-planes model (`hers_lm1`: `LDL ~ age + BMI`) and the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model (`hers_lm2`: `LDL ~ age + BMI + age:BMI`) using [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic), and [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance). Lower AIC and BIC values indicate a better trade-off between fit and complexity; lower deviance indicates a better-fitting model (but adding parameters lowers deviance, whether or not they help).

### 2.1.1 AIC and BIC for `hers` models

> **NOTE:**
>
> Show R code
>
> ``` downlit
> aic <- AIC(hers_lm1, hers_lm2)
> bic <- BIC(hers_lm1, hers_lm2)
> data.frame(
>   df  = aic$df,
>   AIC = aic$AIC,
>   BIC = bic$BIC,
>   row.names = rownames(aic)
> ) |>
>   knitr::kable()
> ```
>
> |          |  df |     AIC |     BIC |
> |:---------|----:|--------:|--------:|
> | hers_lm1 |   4 | 27744.4 | 27768.0 |
> | hers_lm2 |   5 | 27745.0 | 27774.6 |
>
> Table 2.1: AIC and BIC for the `hers` parallel-planes (`hers_lm1`) and interaction (`hers_lm2`) models

Both AIC and BIC are slightly lower for the parallel-planes model ([Table 2.1](#tbl-hers-aic-bic)): adding the age-BMI interaction does not improve either criterion, so both favor the simpler parallel-planes specification — BIC, which penalizes extra parameters more heavily, by the wider margin.

### 2.1.2 Deviance for `hers` models

> **NOTE:**
>
> Show R code
>
> ``` downlit
> data.frame(
>   deviance = c(deviance(hers_lm1), deviance(hers_lm2)),
>   row.names = c("hers_lm1", "hers_lm2")
> ) |>
>   knitr::kable()
> ```
>
> |          | deviance |
> |:---------|---------:|
> | hers_lm1 |  3903361 |
> | hers_lm2 |  3901412 |
>
> Table 2.2: Deviance for the `hers` parallel-planes (`hers_lm1`) and interaction (`hers_lm2`) models

The interaction model has marginally lower deviance ([Table 2.2](#tbl-hers-deviance)) — as it must, since adding a parameter can only reduce the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) — but the reduction is tiny relative to the total. The [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) in [Table 2.3](#tbl-hers-lrt) formally tests whether that improvement is larger than we would expect by chance from one extra parameter.

## 2.2 Diagnostics

### 2.2.1 Parallel-planes model

We check whether the assumptions of the parallel-planes model (`hers_lm1`, [Equation 1.1](#eq-hers-parallel), fitted in [Table 1.2](#tbl-hers-lm1)) hold by examining [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) vs. fitted values (to assess linearity and [constant variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked)) and a [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) (to assess normality of residuals). Plots are faceted by statin use to check for group-level residual patterns.

#### Residuals vs fitted for `hers_lm1`

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_diag <- hers |>
>   dplyr::mutate(
>     .fitted = fitted(hers_lm1),
>     .resid = residuals(hers_lm1)
>   )
>
> ggplot(hers_diag, aes(x = .fitted, y = .resid)) +
>   geom_point(alpha = 0.3) +
>   geom_hline(yintercept = 0, linetype = "dashed") +
>   facet_wrap(~statins, labeller = label_both) +
>   xlab("Fitted values") +
>   ylab("Residuals")
> ```
>
> [![Residuals against fitted values, in one panel for patients not taking statins and one for patients taking statins. In both panels the points form a wide band with no curve. The band is centered slightly above zero without statins and clearly below zero with statins.](hers-linear-models_files/figure-revealjs/unnamed-chunk-19-1.png)](hers-linear-models_files/figure-revealjs/unnamed-chunk-19-1.png "Figure 2.1: Residuals vs fitted values for hers_lm1 (parallel planes model)")
>
> Figure 2.1: Residuals vs fitted values for `hers_lm1` (parallel planes model)

#### QQ plot for `hers_lm1`

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(hers_diag, aes(sample = .resid)) +
>   stat_qq() +
>   stat_qq_line() +
>   facet_wrap(~statins, labeller = label_both)
> ```
>
> [![Normal QQ plots of the residuals in two panels, by statin use. In both panels the points follow the reference line in the middle and rise far above it at the right end.](hers-linear-models_files/figure-revealjs/unnamed-chunk-20-1.png)](hers-linear-models_files/figure-revealjs/unnamed-chunk-20-1.png "Figure 2.2: QQ plot of residuals for hers_lm1 (parallel planes model)")
>
> Figure 2.2: QQ plot of residuals for `hers_lm1` (parallel planes model)

Show R code

``` downlit
hers_resid_means <- tapply(
  hers_diag$.resid,
  hers_diag$statins,
  mean,
  na.rm = TRUE
)
hers_resid_means
#>       no      yes 
#>   6.0154 -10.5753

hers_resid_skew <- tapply(
  hers_diag$.resid,
  hers_diag$statins,
  function(r) {
    r <- na.omit(r)
    mean(((r - mean(r)) / sd(r))^3)
  }
)
hers_resid_skew
#>       no      yes 
#> 0.720717 1.425689
```

Within each statin group, the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) show no clear curve ([Figure 2.1](#fig-hers-resid-fitted)), so the linearity assumption looks reasonable for age and BMI. The spread of the residuals grows only slightly at higher [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), indicating at most mild non-constant [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). The QQ plot ([Figure 2.2](#fig-hers-qq)) bends above the reference line in the upper tail, reflecting the right skew of LDL. With several thousand observations, the [central limit theorem](https://morrison-lab.github.io/pds/limit-theorems.html#thm-clt) makes inference about the model [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) robust to this non-normality. Both statin groups are right-skewed: the skewness of the residuals (the mean of their cubed [standardized values](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-standardization)) is 0.7 without statins and 1.4 with statins.

The two groups differ in their centers. The mean residual is 6 mg/dL among patients not taking statins and -10.6 mg/dL among patients taking them. If the model were correct, both [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) would be close to zero. The model leaves out statin use, so it [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) LDL values that are too low for the first group and too high for the second.

### 2.2.2 Interaction model

We repeat the same checks for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model (`hers_lm2`, [Equation 1.2](#eq-hers-interact), fitted in [Table 1.3](#tbl-hers-lm2)).

#### Residuals vs fitted for `hers_lm2`

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_diag2 <- hers |>
>   dplyr::mutate(
>     .fitted = fitted(hers_lm2),
>     .resid = residuals(hers_lm2)
>   )
>
> ggplot(hers_diag2, aes(x = .fitted, y = .resid)) +
>   geom_point(alpha = 0.3) +
>   geom_hline(yintercept = 0, linetype = "dashed") +
>   facet_wrap(~statins, labeller = label_both) +
>   xlab("Fitted values") +
>   ylab("Residuals")
> ```
>
> [![Residuals against fitted values, by statin use, for the interaction model. The points form a wide band with no curve, centered slightly above zero without statins and clearly below zero with statins.](hers-linear-models_files/figure-revealjs/unnamed-chunk-22-1.png)](hers-linear-models_files/figure-revealjs/unnamed-chunk-22-1.png "Figure 2.3: Residuals vs fitted values for hers_lm2 (interaction model)")
>
> Figure 2.3: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) vs [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) for `hers_lm2` (interaction model)

#### QQ plot for `hers_lm2`

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(hers_diag2, aes(sample = .resid)) +
>   stat_qq() +
>   stat_qq_line() +
>   facet_wrap(~statins, labeller = label_both)
> ```
>
> [![Normal QQ plots of the residuals in two panels, by statin use. In both panels the points follow the reference line in the middle and rise far above it at the right end.](hers-linear-models_files/figure-revealjs/unnamed-chunk-23-1.png)](hers-linear-models_files/figure-revealjs/unnamed-chunk-23-1.png "Figure 2.4: QQ plot of residuals for hers_lm2 (interaction model)")
>
> Figure 2.4: [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) of residuals for `hers_lm2` (interaction model)

The residual and QQ plots for the interaction model ([Figure 2.3](#fig-hers-resid-fitted-lm2), [Figure 2.4](#fig-hers-qq-lm2)) look essentially identical to those for the parallel-planes model: adding the age-BMI interaction barely changes the residual structure, and it leaves the gap between the statin groups in place. This similarity previews the model-selection result — the [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) ([Table 2.3](#tbl-hers-lrt)) shows the interaction does not improve the fit enough to justify the extra parameter.

## 2.3 Model selection

We compare the parallel-planes model (`hers_lm1`: `LDL ~ age + BMI`) and the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model (`hers_lm2`: `LDL ~ age + BMI + age:BMI`) using a [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) (LRT). A small [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) indicates that the interaction term significantly improves model fit.

### 2.3.1 Comparing HERS models using LRT

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lrt <- lmtest::lrtest(hers_lm1, hers_lm2)
> hers_lrt
> ```
>
> Table 2.3: Likelihood ratio test comparing the `hers` parallel-planes (`hers_lm1`) and interaction (`hers_lm2`) models

Here, the [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) is not [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) ([Table 2.3](#tbl-hers-lrt): $\chi^2_1 \approx 1.4$, $p \approx 0.24$): the age-BMI interaction does not fit the data meaningfully better than we would expect from adding one parameter by chance. So of these two models, we prefer the simpler parallel-planes model (`hers_lm1`, [Equation 1.1](#eq-hers-parallel)) on parsimony grounds, consistent with the [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) comparison in [Table 2.1](#tbl-hers-aic-bic).

### 2.3.2 Adding statin use to the model

The [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the parallel-planes model have different [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) in the two statin groups ([Figure 2.1](#fig-hers-resid-fitted)). We therefore add statin use ($V$) to the model, together with its [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) with BMI from [Equation 1.7](#eq-hers-strat-interact):

$${{\mathbb{E}\mathopen{}\left[Y \mid A=a, B=b, V=v\right]\mathclose{}}}
= \beta_0 + \beta_A a + \beta_B b + \beta_V v + \beta_{BV} (b \cdot v)
\tag{2.1}$$

[Table 2.4](#tbl-hers-statin-models) compares this model with the parallel-planes model and with a model that has no interaction ($\beta_{BV} = 0$).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_lm3 <- update(hers_lm1, . ~ . + statins)
> hers_lm4 <- update(hers_lm3, . ~ . + BMI:statins)
> hers_statin_models <- list(
>   "Age, BMI" = hers_lm1,
>   "Age, BMI, statins" = hers_lm3,
>   "Age, BMI, statins, BMI x statins" = hers_lm4
> )
> hers_statin_table <- data.frame(
>   sd = sapply(hers_statin_models, sigma),
>   aic = sapply(hers_statin_models, AIC),
>   bic = sapply(hers_statin_models, BIC)
> )
> knitr::kable(
>   hers_statin_table,
>   digits = 1,
>   col.names = c("Residual SD (mg/dL)", "AIC", "BIC")
> )
> ```
>
> |                                  | Residual SD (mg/dL) |     AIC |     BIC |
> |:---------------------------------|--------------------:|--------:|--------:|
> | Age, BMI                         |                37.7 | 27744.4 | 27768.0 |
> | Age, BMI, statins                |                36.9 | 27620.4 | 27650.0 |
> | Age, BMI, statins, BMI x statins |                36.8 | 27615.4 | 27650.9 |
>
> Table 2.4: Adding statin use improves the `hers` parallel-planes model much more than adding the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) does.

Adding statin use reduces the [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) by 124. The interaction reduces it by only 5 more, and the [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) rises by 1. The [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) of the interaction gives a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.008. We prefer [Equation 2.1](#eq-hers-age-bmi-statins), because the AIC and this [likelihood ratio test](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) both favor keeping the interaction, although the BIC slightly favors leaving it out.

Even this model leaves most of the variation in LDL unexplained: its $R^2$ is 0.05.

Statin use was not randomized in HERS, so the statin terms, $\beta_V + \beta_{BV} b$, compare patients of the same age and BMI who did and did not take statins. That comparison does not [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the effect of statins.

# 3 Estimated marginal means

A model with several [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) gives a separate [fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) for every [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). Often we want one number per group instead, such as one mean for each treatment. [Estimated marginal means](#def-emmean) are one way to get it.

> **NOTE:**
>
> **Definition 3.1 (Reference grid)**
>
> The **reference grid** of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is a set of [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) [\[3\]](#ref-wiktionary_reference), [\[4\]](#ref-wiktionary_grid). It has one pattern for each combination of the levels of the [categorical covariates](https://morrison-lab.github.io/sds/data.html#def-categorical-var), and every [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is set to its [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [\[5\]](#ref-emmeans).

> **NOTE:**
>
> **Example 3.1 (Reference grid for hormone therapy and statins in HERS)**
>
> We model LDL cholesterol after one year in the HERS [data](#tbl-hers-ch4), with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between hormone therapy and statin use:
>
> Show R code
>
> ``` downlit
> hers_ht_lm <- lm(LDL1 ~ HT * statins + age, data = hers)
> ```
>
> [Table 3.1](#tbl-hers-reference-grid) shows the [reference grid](#def-reference-grid), with the [fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) for each pattern.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_grid <- expand.grid(
> >   HT = levels(hers$HT),
> >   statins = levels(hers$statins),
> >   age = mean(model.frame(hers_ht_lm)$age)
> > )
> > hers_grid$fitted <- predict(hers_ht_lm, newdata = hers_grid)
> > knitr::kable(
> >   hers_grid,
> >   digits = 1,
> >   col.names = c(
> >     "Hormone therapy", "Statins", "Age", "Fitted year 1 LDL (mg/dL)"
> >   )
> > )
> > ```
> >
> > | Hormone therapy | Statins |  Age | Fitted year 1 LDL (mg/dL) |
> > |:----------------|:--------|-----:|--------------------------:|
> > | placebo         | no      | 66.6 |                     145.1 |
> > | hormone therapy | no      | 66.6 |                     127.4 |
> > | placebo         | yes     | 66.6 |                     131.5 |
> > | hormone therapy | yes     | 66.6 |                     119.8 |
> >
> > Table 3.1: [Reference grid](#def-reference-grid) for the HERS model

> **NOTE:**
>
> **Definition 3.2 (Estimated marginal mean, least-squares mean)** Suppose that level $a$ of a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var) appears in $K$ patterns of the [reference grid](#def-reference-grid): $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1(a), \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_K(a)$. The **estimated marginal mean** for level $a$, also called the **least-squares mean**, is the average of the [fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value) for those patterns [\[5\]](#ref-emmeans), [\[6\]](#ref-searle1980population), [\[7\]](#ref-wikipedia_least-squares), [\[8\]](#ref-wiktionary_mean), [\[9\]](#ref-wiktionary_estimated), [\[10\]](#ref-wiktionary_marginal):
>
> $$\bar{\hat{\mu}}(a) \stackrel{\text{def}}{=}\frac{1}{K}\sum_{k=1}^{K} {\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a)\right)\mathclose{}}
> \tag{3.1}$$

> **NOTE:**
>
> **Example 3.2 (Mean LDL after one year by hormone therapy group in HERS)**
>
> In [Table 3.1](#tbl-hers-reference-grid), the placebo group appears in two patterns: with and without statins. Its [estimated marginal mean](#def-emmean) is:
>
> $$\frac{145.14 + 131.51}{2}
> \approx 138.32 \text{ mg/dL}
> \tag{3.2}$$
>
> The `emmeans()` function in the [`emmeans` package](https://rvlenth.github.io/emmeans/) does this calculation for every group:
>
> Show R code
>
> ``` downlit
> emmeans::emmeans(hers_ht_lm, specs = "HT")
> #>  HT              emmean   SE   df lower.CL upper.CL
> #>  placebo            138 1.08 2603      136      140
> #>  hormone therapy    124 1.10 2603      121      126
> #> 
> #> Results are averaged over the levels of: statins 
> #> Confidence level used: 0.95
> ```

> **NOTE:**
>
> **Theorem 3.1 (An estimated marginal mean is the fitted mean at the average covariate pattern)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), let $\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}(a) \stackrel{\text{def}}{=}\frac{1}{K}\sum_{k=1}^{K} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a)$ be the average of the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) in [Definition 3.2](#def-emmean). Then the [estimated marginal mean](#def-emmean) is the [fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) at that average pattern:
>
> $$\bar{\hat{\mu}}(a) = \bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}(a) \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> \tag{3.3}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \bar{\hat{\mu}}(a)
> &= \frac{1}{K}\sum_{k=1}^{K} {\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a)\right)\mathclose{}}
> && \text{(definition)}
> \\ &= \frac{1}{K}\sum_{k=1}^{K} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a) \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(fitted mean)}
> \\ &= \frac{1}{K} \mathopen{}\left(\sum_{k=1}^{K} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a)\right)\mathclose{} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(factor out } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \\ &= \mathopen{}\left(\frac{1}{K}\sum_{k=1}^{K} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k(a)\right)\mathclose{} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(move } \tfrac{1}{K} \text{ inside)}
> \\ &= \bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}(a) \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(definition of } \bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}(a)\text{)}
> \end{aligned}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.3 (Standard error of an estimated marginal mean)**
>
> [Theorem 3.1](#thm-emmean-lincom) lets us use the [standard error of an estimated mean](../chapters/linear-models-inference.llms.md#thm-est-se-mean) to find the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of an [estimated marginal mean](#def-emmean). For the placebo group in HERS:
>
> Show R code
>
> ``` downlit
> placebo_patterns <- model.matrix(
>   ~ HT * statins + age,
>   data = subset(hers_grid, HT == "placebo"),
>   xlev = hers_ht_lm$xlevels
> )
> x_bar <- colMeans(placebo_patterns)
> x_bar
> #>                  (Intercept)            HThormone therapy 
> #>                       1.0000                       0.0000 
> #>                   statinsyes                          age 
> #>                       0.5000                      66.6285 
> #> HThormone therapy:statinsyes 
> #>                       0.0000
> c(
>   estimate = sum(x_bar * coef(hers_ht_lm)),
>   se = sqrt(drop(x_bar %*% vcov(hers_ht_lm) %*% x_bar))
> )
> #>  estimate        se 
> #> 138.32475   1.07528
> ```
>
> The average pattern has a statin [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of 0.5. The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and its standard error match the `emmeans()` output in [Example 3.2](#exm-emmean).

> **NOTE:**
>
> **Example 3.4 (Equal weights and sample weights give different means)** An [estimated marginal mean](#def-emmean) gives equal weight to women with and without statins, but only 37% of the women in the model were taking statins. We can average the two patterns using those [sample proportions](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) instead:
>
> Show R code
>
> ``` downlit
> emmeans::emmeans(hers_ht_lm, specs = "HT", weights = "proportional")
> #>  HT              emmean   SE   df lower.CL upper.CL
> #>  placebo            140 1.04 2603      138      142
> #>  hormone therapy    125 1.05 2603      123      127
> #> 
> #> Results are averaged over the levels of: statins 
> #> Confidence level used: 0.95
> ```
>
> [Figure 3.1](#fig-hers-emm-weights) compares the two sets of [estimated marginal means](#def-emmean).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_emm_weights |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = emmean, xmin = lower.CL, xmax = upper.CL,
> >     y = HT, colour = weights, shape = weights
> >   ) +
> >   ggplot2::geom_pointrange(position = ggplot2::position_dodge(width = 0.4)) +
> >   ggplot2::labs(
> >     x = "Estimated mean LDL after one year (mg/dL), with 95% CI",
> >     y = "", colour = "Weights", shape = "Weights"
> >   )
> > ```
> >
> > [![Estimated mean LDL for the hormone therapy and placebo groups, each with two points and 95% confidence intervals. In both groups the mean with proportional weights is slightly higher than the mean with equal weights. The mean is about 124 to 125 in the hormone therapy group and about 138 to 140 in the placebo group, and the intervals of the two groups do not overlap.](hers-linear-models_files/figure-revealjs/hers-emm-weights-plot-1.png)](hers-linear-models_files/figure-revealjs/hers-emm-weights-plot-1.png "Figure 3.1: Estimated mean LDL after one year by hormone therapy group in HERS, with equal weights  and with weights proportional to the sample ")
> >
> > Figure 3.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean LDL after one year by hormone therapy group in HERS, with equal weights and with weights [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample)
>
> Women who took statins had less LDL after one year on average, so giving them more weight reduces the mean. With [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) weights, the placebo mean (140.1 mg/dL) is close to the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the placebo group (139.9 mg/dL).

> **NOTE:**
>
> *Remark 3.1* (Choosing the weights).
>
> In an [estimated marginal mean](#def-emmean), the weights decide which [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) the mean describes. Equal weights describe a population in which every combination of the [categorical covariates](https://morrison-lab.github.io/sds/data.html#def-categorical-var) is equally common. According to the `basics` vignette of `emmeans`, equal weights are common in the analysis of experiments, but not in the analysis of observational [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[5\]](#ref-emmeans). In an observational study, we recommend shares that match the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) or a population of interest, because the mean then describes people in that population.
>
> [Predictive margins](../chapters/odds-ratio-alternatives.llms.md#def-predictive-margins) go one step further: they average the [fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value) over the people in the sample, using each person’s own [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors).

> **NOTE:**
>
> *Remark 3.2* (Other packages for estimated marginal means).
>
> Two other packages compute the [estimated marginal means](#def-emmean) of [Example 3.2](#exm-emmean):
>
> Show R code
>
> ``` downlit
> modelbased::estimate_means(hers_ht_lm, by = "HT")
> predictmeans::predictmeans(hers_ht_lm, modelterm = "HT", adj = "none")
> ```
>
> Both use equal weights by default, so both give the same two [means](#def-emmean) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) as `emmeans()`. Both also report the age that they used, which is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). They differ in what else they print:
>
> - [`modelbased`](https://easystats.github.io/modelbased/) also names the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that it averaged over, here `statins`.
> - [`predictmeans`](https://cran.r-project.org/package=predictmeans) also marks the groups with letters. Groups that share a letter have means whose difference was not [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant). That result is not evidence that the means are equal. Its [`summary()`](https://rdrr.io/r/base/summary.html) lists every comparison between two groups.

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[3\]

Wiktionary contributors, “Reference — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/reference>

\[4\]

Wiktionary contributors, “Grid — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/grid>

\[5\]

R. V. Lenth and J. Piaskowski, *Emmeans: Estimated marginal means, aka least-squares means*. 2026. Available: <https://rvlenth.github.io/emmeans/>

\[6\]

S. R. Searle, F. M. Speed, and G. A. Milliken, “Population marginal means in the linear model: An alternative to least squares means,” *The American Statistician*, vol. 34, no. 4, pp. 216–221, 1980, doi: [10.1080/00031305.1980.10483031](https://doi.org/10.1080/00031305.1980.10483031).

\[7\]

Wikipedia contributors, “Least-squares — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Least-squares>

\[8\]

Wiktionary contributors, “Mean — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/mean>

\[9\]

Wiktionary contributors, “Estimated — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/estimated>

\[10\]

Wiktionary contributors, “Marginal — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/marginal>

Back to top
