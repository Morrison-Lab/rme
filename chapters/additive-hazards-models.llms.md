# Additive Hazards Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Comparing hazards by their difference

Published

Last modified: 2027-01-01: 12:11:02 (UTC)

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

A [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) compares [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) by their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio), and it assumes that the ratio is constant over time. An [additive hazards model](#def-additive-haz) compares hazards by their difference, and it lets the difference change over time.

> **NOTE:**
>
> From the [Proportional Hazards Models](../chapters/proportional-hazards-models.llms.md) chapter:
>
> - the [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) and the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha)
>
> From the [Nonparametric Survival Analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter:
>
> - the [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est)

The examples with [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) use the [`anderson` leukemia study](../chapters/building-cox-models.llms.md#revisiting-the-leukemia-dataset-anderson), which follows 42 patients, half on a new treatment and half on the standard treatment, until relapse.

# 1 The model

> **NOTE:**
>
> **Definition 1.1 (Additive hazards model, Aalen’s additive model)**
>
> An **additive hazards model**, also called **Aalen’s additive model**, is a model for the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) given a [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of $p$ [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [\[1\]](#ref-wiktionary_additive), [\[2\]](#ref-wiktionary_hazards), [\[3\]](#ref-wiktionary_model). It adds the covariates’ contributions together, and each [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) is a function of time [\[4, Sec. 2\]](#ref-lu2022additive), [\[5\]](#ref-aalen1989linear):
>
> $${\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\beta_0(t) + \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}}_{1 \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)}_{p \times 1}
> \tag{1.1}$$
>
> Here $\beta_0(t)$ is the hazard at time $t$ when every covariate is 0, and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)$ is the vector of the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\beta_1(t), \ldots, \beta_p(t)$.

> **NOTE:**
>
> **Example 1.1 (One exposure, two models)**
>
> Show R code
>
> ``` downlit
> base_haz_slope <- 0.02
> added_haz <- 0.05
> ```
>
> Let $x= 1$ for exposed people and $x= 0$ for unexposed people, with time $t$ in years. Suppose that the unexposed [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is $\beta_0(t) = 0.02 \cdot t$ events per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), and that exposure adds $\beta_1(t) = 0.05$ at every time. The [additive hazards model](#def-additive-haz) is then
>
> $${\mathbb{h}}(t \mid x) = 0.02 \cdot t + 0.05 \cdot x
> \tag{1.2}$$
>
> In the left panel of [Figure 1.1](#fig-additive-vs-ph), the two lines are parallel, 0.05 apart. In the right panel, a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) 2 has the same unexposed hazard, but its two lines move apart as time passes.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > additive_vs_ph <- expand.grid(
> >   year = c(0, 5),
> >   exposure = c("Unexposed", "Exposed"),
> >   model = c("Additive hazards", "Proportional hazards")
> > ) |>
> >   dplyr::mutate(
> >     hazard = base_haz_slope * year,
> >     hazard = dplyr::case_when(
> >       exposure == "Unexposed" ~ hazard,
> >       model == "Additive hazards" ~ hazard + added_haz,
> >       TRUE ~ 2 * hazard
> >     )
> >   )
> >
> > ggplot2::ggplot(additive_vs_ph) +
> >   ggplot2::aes(x = year, y = hazard, colour = exposure, linetype = exposure) +
> >   ggplot2::geom_line() +
> >   ggplot2::facet_wrap(ggplot2::vars(model)) +
> >   ggplot2::labs(
> >     x = "Years",
> >     y = "Hazard (events per person-year)",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels of hazard against years, each with a line for exposed and a line for unexposed people. In the additive panel the lines are parallel, 0.05 apart. In the proportional panel both lines start at 0 and the gap between them grows.](additive-hazards-models_files/figure-revealjs/additive-vs-ph-plot-1.png)](additive-hazards-models_files/figure-revealjs/additive-vs-ph-plot-1.png "Figure 1.1: Hazards for exposed and unexposed people in an additive hazards model and in a proportional hazards model. The unexposed hazard is the same in both.")
> >
> > Figure 1.1: [Hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for exposed and unexposed people in an [additive hazards model](#def-additive-haz) and in a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model). The unexposed hazard is the same in both.

> **NOTE:**
>
> **Theorem 1.1 (The difference between two hazards is linear in the covariates)** Suppose an [additive hazards model](#def-additive-haz) holds, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). Then the difference between their [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) does not depend on $\beta_0(t)$:
>
> $${\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - {\mathbb{h}}(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)
> \tag{1.3}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - {\mathbb{h}}(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \mathopen{}\left(\beta_0(t) + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)\right)\mathclose{} - \mathopen{}\left(\beta_0(t) + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)\right)\mathclose{}
> \\ &\quad \text{(additive hazards model)}
> \\ &= \beta_0(t) + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t) - \beta_0(t) - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t) - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)
> \\ &\quad \text{(} \beta_0(t) - \beta_0(t) = 0 \text{)}
> \\ &= \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)
> \\ &\quad \text{(factor out the coefficients)}
> \\ &= {(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)
> \\ &\quad \text{(transpose of a difference)}
> \end{aligned}
> \tag{1.4}$$

> **NOTE:**
>
> **Example 1.2 (A constant difference is not a constant ratio)** In [Example 1.1](#exm-additive-haz), [Theorem 1.1](#thm-additive-haz-diff) gives $(1 - 0) \cdot 0.05 = 0.05$ as the difference between the exposed and unexposed [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard). The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is not constant. It is $0.07 / 0.02 = 3.5$ at year 1 and $0.13 / 0.08 \approx 1.6$ at year 4 ([Figure 1.2](#fig-additive-haz-diff)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > year <- seq(0.5, 5, by = 0.1)
> > unexposed <- base_haz_slope * year
> > exposed <- unexposed + added_haz
> > comparisons <- c("Exposed minus unexposed", "Exposed / unexposed")
> > data.frame(
> >   year = rep(year, times = 2),
> >   value = c(exposed - unexposed, exposed / unexposed),
> >   comparison = factor(
> >     rep(comparisons, each = length(year)),
> >     levels = comparisons
> >   )
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = year, y = value) +
> >   ggplot2::geom_line() +
> >   ggplot2::facet_wrap(ggplot2::vars(comparison), scales = "free_y") +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(x = "Years", y = "Comparison of the two hazards")
> > ```
> >
> > [![Two panels against years. The difference between the hazards is a horizontal line at 0.05. The hazard ratio falls from 6 at half a year to 1.5 at year 5.](additive-hazards-models_files/figure-revealjs/additive-haz-diff-plot-1.png)](additive-hazards-models_files/figure-revealjs/additive-haz-diff-plot-1.png "Figure 1.2: Two ways to compare the hazards in Equation 1.2: by subtraction and by division.")
> >
> > Figure 1.2: Two ways to compare the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in [Equation 1.2](#eq-additive-haz-exm): by subtraction and by division.

> **NOTE:**
>
> **Proposition 1.1 (Any two hazard functions follow an additive hazards model)** Let $x= 1$ in one group of people and $x= 0$ in another, and let the two groups have any [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t \mid 1)$ and ${\mathbb{h}}(t \mid 0)$. Then the hazards follow an [additive hazards model](#def-additive-haz) whose [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of $x$ is the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two hazards:
>
> $${\mathbb{h}}(t \mid x) = {\mathbb{h}}(t \mid 0) + x\cdot\mathopen{}\left({\mathbb{h}}(t \mid 1) - {\mathbb{h}}(t \mid 0)\right)\mathclose{}
> \tag{1.5}$$

> **NOTE:**
>
> *Proof*. We check the two groups separately.
>
> - **If** $x= 0$: the right side of [Equation 1.5](#eq-additive-two-group) is the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of that group:
>
> $$\begin{aligned}
> {\mathbb{h}}(t \mid 0) + 0 \cdot\mathopen{}\left({\mathbb{h}}(t \mid 1) - {\mathbb{h}}(t \mid 0)\right)\mathclose{}
> &= {\mathbb{h}}(t \mid 0) + 0
> && \text{(multiply by 0)}
> \\
> &= {\mathbb{h}}(t \mid 0)
> && \text{(add 0)}
> \end{aligned}
> \tag{1.6}$$
>
> - **If** $x= 1$: the right side of [Equation 1.5](#eq-additive-two-group) is the hazard of that group:
>
> $$\begin{aligned}
> {\mathbb{h}}(t \mid 0) + 1 \cdot\mathopen{}\left({\mathbb{h}}(t \mid 1) - {\mathbb{h}}(t \mid 0)\right)\mathclose{}
> &= {\mathbb{h}}(t \mid 0) + {\mathbb{h}}(t \mid 1) - {\mathbb{h}}(t \mid 0)
> \\ &\quad \text{(multiply by 1)}
> \\
> &= {\mathbb{h}}(t \mid 1) + {\mathbb{h}}(t \mid 0) - {\mathbb{h}}(t \mid 0)
> \\ &\quad \text{(reorder)}
> \\
> &= {\mathbb{h}}(t \mid 1)
> \\ &\quad \text{(the last two add to 0)}
> \end{aligned}
> \tag{1.7}$$
>
> [Equation 1.5](#eq-additive-two-group) is [Equation 1.1](#eq-additive-haz) with $\beta_0(t) = {\mathbb{h}}(t \mid 0)$ and $\beta_1(t) = {\mathbb{h}}(t \mid 1) - {\mathbb{h}}(t \mid 0)$.

> **NOTE:**
>
> **Example 1.3 (Two hazards that cross)**
>
> Suppose that a surgery group has the constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $0.10$, and that an untreated group has the hazard $0.05 \cdot t$, with time $t$ in years. Let $x= 1$ for surgery. According to [Proposition 1.1](#prp-additive-two-group), the [additive hazards model](#def-additive-haz) for these hazards is:
>
> $${\mathbb{h}}(t \mid x) = 0.05 \cdot t + x\cdot\mathopen{}\left(0.10 - 0.05 \cdot t\right)\mathclose{}
> \tag{1.8}$$
>
> - At year 1, the hazards are $0.10$ and $0.05$: surgery adds $0.05$.
> - At year 4, the hazards are $0.10$ and $0.20$: surgery subtracts $0.10$.
>
> No [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with $x$ as its only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) gives these hazards, because its [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is the same at every time. Here the hazard ratio is $0.10 / 0.05 = 2$ at year 1 and $0.10 / 0.20 = 0.5$ at year 4.

# 2 Cumulative coefficients

> **NOTE:**
>
> **Definition 2.1 (Cumulative coefficient)** In an [additive hazards model](#def-additive-haz), the **cumulative [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination)** $B_j(t)$ is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\beta_j$ from time 0 to time $t$ [\[4, Sec. 3\]](#ref-lu2022additive), [\[6\]](#ref-wiktionary_cumulative), [\[7\]](#ref-wiktionary_coefficient):
>
> $$B_j(t) \stackrel{\text{def}}{=}\int_0^t \beta_j(u) \, du
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Reading a cumulative coefficient from its slope)** At time $t$, the curve $B_j(t)$ has [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_j(t)$. In [Example 1.1](#exm-additive-haz), the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of exposure is constant, and its [cumulative coefficient](#def-cumulative-coef) is a straight line:
>
> $$B_1(t) = \int_0^t 0.05 \, du = 0.05 \cdot t
> \tag{2.2}$$
>
> [Figure 2.1](#fig-cumulative-coef) compares this line with the cumulative coefficient of a second exposure, which adds 0.05 to the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for two years and adds nothing in later years. The second curve is horizontal after year 2.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data.frame(
> >   year = c(0, 5, 0, 2, 5),
> >   cumulative = added_haz * c(0, 5, 0, 2, 2),
> >   effect = rep(c("Adds 0.05 at all times", "Adds 0.05 for 2 years"), c(2, 3))
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = year, y = cumulative, colour = effect, linetype = effect
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = "Years",
> >     y = "Cumulative coefficient",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Cumulative coefficient against years. The line for the constant coefficient rises steadily to 0.25 at year 5. The line for the coefficient that stops at year 2 rises with it to 0.10 and is flat after that.](additive-hazards-models_files/figure-revealjs/cumulative-coef-plot-1.png)](additive-hazards-models_files/figure-revealjs/cumulative-coef-plot-1.png "Figure 2.1: Cumulative coefficients of two exposures. The slope is the amount that the exposure adds to the hazard at that time.")
> >
> > Figure 2.1: [Cumulative coefficients](#def-cumulative-coef) of two exposures. The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is the amount that the exposure adds to the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at that time.

> **NOTE:**
>
> **Theorem 2.1 (The cumulative hazard is linear in the covariates)** Suppose an [additive hazards model](#def-additive-haz) holds, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{B}}\vphantom{B}}(t)$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [cumulative coefficients](#def-cumulative-coef) $B_1(t), \ldots, B_p(t)$. Then the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) adds the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate)’ cumulative contributions together:
>
> $${\mathbb{H}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = B_0(t) + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{B}}\vphantom{B}}(t)
> \tag{2.3}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{H}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \int_0^t {\mathbb{h}}(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \, du
> \\ &\quad \text{(definition of the cumulative hazard)}
> \\ &= \int_0^t \mathopen{}\left(\beta_0(u) + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(u)\right)\mathclose{} \, du
> \\ &\quad \text{(additive hazards model)}
> \\ &= \int_0^t \beta_0(u) \, du + \int_0^t {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(u) \, du
> \\ &\quad \text{(integral of a sum)}
> \\ &= \int_0^t \beta_0(u) \, du + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \int_0^t \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(u) \, du
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ does not depend on } u \text{)}
> \\ &= B_0(t) + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{B}}\vphantom{B}}(t)
> \\ &\quad \text{(definition of the cumulative coefficients)}
> \end{aligned}
> \tag{2.4}$$

> **NOTE:**
>
> **Example 2.2 (Computing survival from cumulative coefficients)**
>
> Show R code
>
> ``` downlit
> cum_base <- base_haz_slope / 2 * 4^2
> cum_added <- added_haz * 4
> ```
>
> In [Example 1.1](#exm-additive-haz), the [cumulative coefficients](#def-cumulative-coef) at year 4 are $B_0(4) = 0.01 \cdot 4^2 = 0.16$ and $B_1(4) = 0.05 \cdot 4 = 0.20$. By [Theorem 2.1](#thm-additive-cuhaz), the [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at year 4 are
>
> $$\begin{aligned}
> {\mathbb{H}}(4 \mid x= 0) &= 0.16 + 0 \cdot 0.20 = 0.16
> \\ {\mathbb{H}}(4 \mid x= 1) &= 0.16 + 1 \cdot 0.20 = 0.36
> \end{aligned}
> \tag{2.5}$$
>
> The [probabilities](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of surviving to year 4 are ${\operatorname{exp}\mathopen{}\left\{-0.16\right\}\mathclose{}} \approx 0.85$ for unexposed people and ${\operatorname{exp}\mathopen{}\left\{-0.36\right\}\mathclose{}} \approx 0.70$ for exposed people ([Figure 2.2](#fig-additive-cuhaz)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > expand.grid(year = seq(0, 5, by = 0.1), exposed = 0:1) |>
> >   dplyr::mutate(
> >     cuhaz = base_haz_slope / 2 * year^2 + added_haz * year * exposed,
> >     survival = exp(-cuhaz),
> >     exposure = ifelse(exposed == 1, "Exposed", "Unexposed")
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = year, y = survival, colour = exposure, linetype = exposure
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Years",
> >     y = "Probability of surviving",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two survival curves against years that both start at 1. The unexposed curve falls to 0.85 at year 4 and the exposed curve falls to 0.70 at year 4.](additive-hazards-models_files/figure-revealjs/additive-cuhaz-plot-1.png)](additive-hazards-models_files/figure-revealjs/additive-cuhaz-plot-1.png "Figure 2.2: Survival functions for exposed and unexposed people in the additive hazards model of Equation 1.2.")
> >
> > Figure 2.2: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for exposed and unexposed people in the [additive hazards model](#def-additive-haz) of [Equation 1.2](#eq-additive-haz-exm).

# 3 Estimating the cumulative coefficients

> **NOTE:**
>
> **Definition 3.1 (Aalen estimator)**
>
> The **Aalen estimator** [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [cumulative coefficients](#def-cumulative-coef) $B_0(t), B_1(t), \ldots, B_p(t)$ together [\[8\]](#ref-wiktionary_estimator). At each event time, it regresses event [indicators](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) on the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), and it adds up the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) from those regressions [\[4, Sec. 3\]](#ref-lu2022additive):
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{B}}\vphantom{B}}}(t) \stackrel{\text{def}}{=}\sum_{i:\, t_i \le t}
> \underbrace{{\mathopen{}\left({\mathbf{X}_i}^{\top} \mathbf{X}_i\right)\mathclose{}}^{-1}}_{(p+1) \times (p+1)}
> \underbrace{{\mathbf{X}_i}^{\top}}_{(p+1) \times r_i}
> \; \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i}_{r_i \times 1}
> \tag{3.1}$$
>
> For the $i$-th distinct event time, $t_i$:
>
> - $r_i$ is the number of people [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk).
> - $\mathbf{X}_i$ is the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) for those people. It has a [column of 1s](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) and one [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) for each covariate.
> - $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i$ holds each person’s event indicator, which is 1 for a person whose event is at $t_i$ and 0 for the others.

> **NOTE:**
>
> **Example 3.1 (The first event time in the leukemia data)** In the `anderson` leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), all 42 patients are [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at week 1, and two of them relapse in that week, both men. The [`lm()`](https://rdrr.io/r/stats/lm.html) function computes the first term of the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in [Equation 3.1](#eq-aalen-est) for the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) sex:
>
> Show R code
>
> ``` downlit
> anderson_week1 <- anderson |>
>   dplyr::filter(survt >= 1) |>
>   dplyr::mutate(relapse_now = survt == 1 & status == "relapse")
>
> lm(relapse_now ~ sex, data = anderson_week1) |>
>   coef() |>
>   round(digits = 3)
> #> (Intercept)     sexmale 
> #>         0.0         0.1
> ```
>
> Show R code
>
> ``` downlit
> n_men <- sum(anderson_week1$sex == "male")
> n_women <- sum(anderson_week1$sex == "female")
> n_relapse <- sum(anderson_week1$relapse_now)
> ```
>
> The [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) for men is $2 / 20 = 0.1$, because 2 of the 20 men and none of the 22 women relapse in week 1. [Figure 3.1](#fig-aalen-est-first-step) shows the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(anderson_week1) +
> >   ggplot2::aes(x = as.integer(sex) - 1, y = as.integer(relapse_now)) +
> >   ggplot2::geom_point(
> >     position = ggplot2::position_jitter(width = 0.1, height = 0, seed = 1),
> >     alpha = 0.5
> >   ) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
> >   ggplot2::scale_x_continuous(breaks = 0:1, labels = c("Women", "Men")) +
> >   ggplot2::scale_y_continuous(breaks = c(0, 0.1, 1)) +
> >   ggplot2::labs(x = NULL, y = "Relapse in week 1 (1 = yes)")
> > ```
> >
> > [![Relapse indicators for 22 women and 20 men at week 1. All the women and 18 of the men are at 0, and two men are at 1. The line through the group averages rises from 0 for women to 0.1 for men.](additive-hazards-models_files/figure-revealjs/aalen-est-first-step-plot-1.png)](additive-hazards-models_files/figure-revealjs/aalen-est-first-step-plot-1.png "Figure 3.1: Relapse in week 1 by sex in the leukemia data, with the least squares line. The dots are spread sideways so that they do not overlap.")
> >
> > Figure 3.1: Relapse in week 1 by sex in the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line. The dots are spread sideways so that they do not overlap.

> **NOTE:**
>
> *Remark 3.1* (Omitting a regression that has no unique solution). The [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) in [Equation 3.1](#eq-aalen-est) is defined only if the [columns of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{X}_i$ are [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent). When it is not defined, that term of the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is set to 0 [\[4, Sec. 3\]](#ref-lu2022additive). For example, only men are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) in week 23 of the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) for that week cannot separate the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) for sex from the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept).

> **NOTE:**
>
> **Proposition 3.1 (With no covariates, the Aalen estimator is the Nelson-Aalen estimator)** Let an [additive hazards model](#def-additive-haz) have no [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Its only [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) is $\beta_0(t)$. Let $\hat{{\mathbb{H}}}(t)$ be the [Nelson-Aalen estimate](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) from everyone in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Then the [Aalen estimate](#def-aalen-est) of $B_0(t)$ equals the Nelson-Aalen estimate:
>
> $$\hat{B}_0(t) = \hat{{\mathbb{H}}}(t)
> \tag{3.2}$$

> **NOTE:**
>
> *Proof*. Let $d_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at time $t_i$. With no [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}_i$ is one [column of 1s](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}$, with $r_i$ entries.
>
> First, we find the two products in [Equation 3.1](#eq-aalen-est):
>
> - The [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of this [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) with itself adds up $r_i$ ones:
>
>   $${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}} = r_i
>   \tag{3.3}$$
>
> - The dot product of this column with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i$ adds up the event indicators, which counts the events:
>
>   $${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i = d_i
>   \tag{3.4}$$
>
> Next, we substitute [Equation 3.3](#eq-aalen-no-covariates-ones) and [Equation 3.4](#eq-aalen-no-covariates-events) into [Equation 3.1](#eq-aalen-est):
>
> $$\begin{aligned}
> \hat{B}_0(t)
> &= \sum_{i:\, t_i \le t} {\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}\right)\mathclose{}}^{-1} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i
> \\ &\quad \text{(Aalen estimator)}
> \\ &= \sum_{i:\, t_i \le t} \frac{1}{r_i} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i
> \\ &\quad \text{(product of the 1s)}
> \\ &= \sum_{i:\, t_i \le t} \frac{1}{r_i} d_i
> \\ &\quad \text{(count of the events)}
> \\ &= \sum_{i:\, t_i \le t} \frac{d_i}{r_i}
> \\ &\quad \text{(multiply the fraction)}
> \\ &= \hat{{\mathbb{H}}}(t)
> \\ &\quad \text{(Nelson-Aalen estimator)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> **Example 3.2 (The leukemia data without covariates)**
>
> [Table 3.1](#tbl-aalen-no-covariates) fits a [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with only an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) in each of the first four weeks with a relapse, to everyone in the `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) who is still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > anderson_km <- survival::survfit(
> >   Surv(survt, status == "relapse") ~ 1,
> >   data = anderson
> > )
> >
> > # intercept term of the regression at one event time
> > week_intercept <- function(week) {
> >   still_at_risk <- dplyr::filter(anderson, survt >= week)
> >   relapse_now <- with(still_at_risk, survt == week & status == "relapse")
> >   fit <- lm(relapse_now ~ 1)
> >   coef(fit)[["(Intercept)"]]
> > }
> >
> > aalen_none <- tibble::tibble(
> >   week = anderson_km$time,
> >   at_risk = anderson_km$n.risk,
> >   relapses = anderson_km$n.event,
> >   nelson_aalen = anderson_km$cumhaz
> > ) |>
> >   dplyr::filter(relapses > 0) |>
> >   dplyr::slice(1:4) |>
> >   dplyr::mutate(
> >     intercept = purrr::map_dbl(week, week_intercept),
> >     aalen = cumsum(intercept)
> >   )
> > largest_gap <- with(aalen_none, abs(aalen - nelson_aalen)) |> max()
> > stopifnot(largest_gap < 1e-10)
> >
> > none_names <- c(
> >   "Week", "At risk", "Relapses",
> >   "Intercept term", "Sum so far", "Nelson-Aalen"
> > )
> > none_digits <- c(0, 0, 0, 3, 3, 3)
> > aalen_none |>
> >   dplyr::select(week, at_risk, relapses, intercept, aalen, nelson_aalen) |>
> >   knitr::kable(col.names = none_names, digits = none_digits)
> > ```
> >
> > | Week | At risk | Relapses | Intercept term | Sum so far | Nelson-Aalen |
> > |-----:|--------:|---------:|---------------:|-----------:|-------------:|
> > |    1 |      42 |        2 |          0.048 |      0.048 |        0.048 |
> > |    2 |      40 |        2 |          0.050 |      0.098 |        0.098 |
> > |    3 |      38 |        1 |          0.026 |      0.124 |        0.124 |
> > |    4 |      37 |        2 |          0.054 |      0.178 |        0.178 |
> >
> > Table 3.1: [Intercept terms](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) of the weekly [regressions](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) without [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), their [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), and the [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est).
>
> In week 1, the intercept term is 2 / 42, or 0.048. As [Proposition 3.1](#prp-aalen-no-covariates) says, the intercept terms add up to the [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) from [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html).

> **NOTE:**
>
> **Theorem 3.1 (With one binary covariate, the Aalen estimator is a difference between two Nelson-Aalen estimates)** Suppose that the only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is an [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $x$ for group 1 versus group 0, and that both groups have someone [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at every event time up to time $t$. Let $\hat{{\mathbb{H}}}_1(t)$ and $\hat{{\mathbb{H}}}_0(t)$ be the [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) in the two groups. Then the [Aalen estimate](#def-aalen-est) for $x$ is their difference:
>
> $$\hat{B}_1(t) = \hat{{\mathbb{H}}}_1(t) - \hat{{\mathbb{H}}}_0(t)
> \tag{3.6}$$

> **NOTE:**
>
> *Proof*. At event time $t_i$, let $r_{1i}$ and $r_{0i}$ be the numbers [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) in groups 1 and 0, and let $d_{1i}$ and $d_{0i}$ be their numbers of events. Then $r_i = r_{1i} + r_{0i}$, and let $d_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $d_{1i} + d_{0i}$. The [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has a [column of 1s](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) and a [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) for $x$, so its cross-products are
>
> $$\underbrace{{\mathbf{X}_i}^{\top} \mathbf{X}_i}_{2 \times 2} = \begin{pmatrix} r_i & r_{1i} \\ r_{1i} & r_{1i} \end{pmatrix},
> \qquad
> \underbrace{{\mathbf{X}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i}_{2 \times 1} = \begin{pmatrix} d_i \\ d_{1i} \end{pmatrix}
> \tag{3.7}$$
>
> The [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant) of ${\mathbf{X}_i}^{\top} \mathbf{X}_i$ is
>
> $$\begin{aligned}
> r_i r_{1i} - r_{1i} r_{1i}
> &= r_{1i} (r_i - r_{1i})
> \\ &\quad \text{(factor out } r_{1i} \text{)}
> \\ &= r_{1i} r_{0i}
> \\ &\quad \text{(definition of } r_i \text{)}
> \end{aligned}
> \tag{3.8}$$
>
> The determinant is not 0, because both groups have someone at risk. The [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of a $2 \times 2$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) is therefore
>
> $$\underbrace{{\mathopen{}\left({\mathbf{X}_i}^{\top} \mathbf{X}_i\right)\mathclose{}}^{-1}}_{2 \times 2} = \frac{1}{r_{1i} r_{0i}} \begin{pmatrix} r_{1i} & -r_{1i} \\ -r_{1i} & r_i \end{pmatrix}
> \tag{3.9}$$
>
> The second entry of the $i$-th term in [Equation 3.1](#eq-aalen-est) is the second [row of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) this [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) times ${\mathbf{X}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}_i$:
>
> $$\begin{aligned}
> \frac{-r_{1i} d_i + r_i d_{1i}}{r_{1i} r_{0i}}
> &= \frac{-r_{1i} (d_{1i} + d_{0i}) + (r_{1i} + r_{0i}) d_{1i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(definitions of } d_i \text{ and } r_i \text{)}
> \\ &= \frac{-r_{1i} d_{1i} - r_{1i} d_{0i} + r_{1i} d_{1i} + r_{0i} d_{1i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(distribute)}
> \\ &= \frac{-r_{1i} d_{1i} + r_{1i} d_{1i} + r_{0i} d_{1i} - r_{1i} d_{0i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(reorder)}
> \\ &= \frac{r_{0i} d_{1i} - r_{1i} d_{0i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(the first two terms add to 0)}
> \\ &= \frac{r_{0i} d_{1i}}{r_{1i} r_{0i}} - \frac{r_{1i} d_{0i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{d_{1i}}{r_{1i}} - \frac{r_{1i} d_{0i}}{r_{1i} r_{0i}}
> \\ &\quad \text{(divide by } r_{0i} \text{)}
> \\ &= \frac{d_{1i}}{r_{1i}} - \frac{d_{0i}}{r_{0i}}
> \\ &\quad \text{(divide by } r_{1i} \text{)}
> \end{aligned}
> \tag{3.10}$$
>
> Adding these terms over the event times up to $t$ gives
>
> $$\begin{aligned}
> \hat{B}_1(t)
> &= {\sum_{i:\, t_i \le t} \mathopen{}\left(\frac{d_{1i}}{r_{1i}} - \frac{d_{0i}}{r_{0i}}\right)\mathclose{}}
> \\ &\quad \text{(Aalen estimator)}
> \\ &= \sum_{i:\, t_i \le t} \frac{d_{1i}}{r_{1i}} - \sum_{i:\, t_i \le t} \frac{d_{0i}}{r_{0i}}
> \\ &\quad \text{(sum of differences)}
> \\ &= \hat{{\mathbb{H}}}_1(t) - \hat{{\mathbb{H}}}_0(t)
> \\ &\quad \text{(Nelson-Aalen estimator)}
> \end{aligned}
> \tag{3.11}$$

> **NOTE:**
>
> **Example 3.3 (Sex and leukemia relapse)** In the `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the [cumulative hazard curves](../chapters/building-cox-models.llms.md#fig-cuhaz-anderson) for the two sexes cross, and a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) cannot describe that pattern with one [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio). The [`aareg()`](https://rdrr.io/pkg/survival/man/aareg.html) function in the `survival` package fits an [additive hazards model](#def-additive-haz):
>
> Show R code
>
> ``` downlit
> anderson_aareg_sex <- survival::aareg(
>   Surv(survt, status == "relapse") ~ sex,
>   data = anderson
> )
> ```
>
> [Figure 3.2](#fig-aalen-est-sex) shows the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative coefficient](#def-cumulative-coef) for men versus women. By [Theorem 3.1](#thm-aalen-est-binary), it is the men’s [Nelson-Aalen](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) curve minus the women’s. The curve rises until week 5, so the men’s estimated [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is higher in those weeks. It falls after week 5, when the women’s estimated hazard is higher, and it goes below 0 at week 12.
>
> Show R code
>
> ``` downlit
> # cumulative coefficients with pointwise 95% confidence limits,
> # computed as in the plot method for `aareg` objects
> aareg_curves <- function(fit) {
>   terms <- colnames(fit$coefficient)
>   rows <- !duplicated(fit$times, fromLast = TRUE)
>   estimate <- apply(fit$coefficient, 2, cumsum)[rows, ]
>   se <- sqrt(apply(fit$coefficient^2, 2, cumsum))[rows, ]
>   data.frame(
>     week = rep(c(0, fit$times[rows]), times = length(terms)),
>     term = rep(terms, each = sum(rows) + 1),
>     estimate = c(rbind(0, estimate)),
>     se = c(rbind(0, se))
>   ) |>
>     dplyr::mutate(
>       lower = estimate - qnorm(0.975) * se,
>       upper = estimate + qnorm(0.975) * se
>     )
> }
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > aareg_curves(anderson_aareg_sex) |>
> >   dplyr::filter(term == "sexmale") |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_step(ggplot2::aes(y = estimate)) +
> >   ggplot2::geom_step(ggplot2::aes(y = lower), linetype = "dashed") +
> >   ggplot2::geom_step(ggplot2::aes(y = upper), linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Weeks since remission",
> >     y = "Cumulative coefficient, men vs. women"
> >   )
> > ```
> >
> > [![Step curve of the cumulative coefficient for men versus women against weeks since remission, with dashed confidence limits. It rises from 0 to 0.44 at week 5, falls to just over 0 at week 11, drops below 0 at week 12, and ends at minus 1.6 at week 22.](additive-hazards-models_files/figure-revealjs/aalen-est-sex-plot-1.png)](additive-hazards-models_files/figure-revealjs/aalen-est-sex-plot-1.png "Figure 3.2: Aalen estimate of the cumulative coefficient for men versus women in the leukemia data. The dashed curves are pointwise 95% confidence limits.")
> >
> > Figure 3.2: [Aalen estimate](#def-aalen-est) of the [cumulative coefficient](#def-cumulative-coef) for men versus women in the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The dashed curves are pointwise 95% [confidence limits](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> For sex, [`aareg()`](https://rdrr.io/pkg/survival/man/aareg.html) gives a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.51. The p-value comes from [an average of the coefficient over time](https://search.r-project.org/CRAN/refmans/survival/html/aareg.html), and here the early and late differences have opposite signs, which makes them partly cancel.

> **NOTE:**
>
> **Example 3.4 (Treatment, sex, and white blood cell count)** We now fit an [additive hazards model](#def-additive-haz) with the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) as the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) `anderson_cox1` in the [Building Cox Models](../chapters/building-cox-models.llms.md) chapter:
>
> Show R code
>
> ``` downlit
> anderson_aareg <- survival::aareg(
>   Surv(survt, status == "relapse") ~ rx + sex + logwbc,
>   data = anderson
> )
> ```
>
> In [Figure 3.3](#fig-aalen-est-leukemia), the curve for the new treatment falls for the first 5 weeks, so its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is less than the standard treatment's in those weeks. After that, the curve moves up and down. The curve for `logwbc` rises through most of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), so patients with more white blood cells have a higher estimated hazard. The curve for sex rises until week 8 and then falls. Without the other two covariates, it peaks earlier, at week 5 ([Figure 3.2](#fig-aalen-est-sex)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > aareg_curves(anderson_aareg) |>
> >   dplyr::filter(term != "Intercept") |>
> >   dplyr::mutate(
> >     term = factor(
> >       term,
> >       levels = c("rxnew", "sexmale", "logwbc"),
> >       labels = c("New vs. standard", "Men vs. women", "Log WBC")
> >     )
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week) +
> >   ggplot2::facet_wrap(ggplot2::vars(term)) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_step(ggplot2::aes(y = estimate)) +
> >   ggplot2::geom_step(ggplot2::aes(y = lower), linetype = "dashed") +
> >   ggplot2::geom_step(ggplot2::aes(y = upper), linetype = "dashed") +
> >   ggplot2::labs(
> >     x = "Weeks since remission",
> >     y = "Cumulative coefficient"
> >   )
> > ```
> >
> > [![Three panels of step curves with dashed confidence limits, against weeks since remission. New versus standard treatment falls to about minus 0.5 at week 5 and ends near minus 0.8. Men versus women rises to 0.6 at week 8 and falls below 0 by week 22. Log WBC rises to 1.6 at week 22.](additive-hazards-models_files/figure-revealjs/aalen-est-leukemia-plot-1.png)](additive-hazards-models_files/figure-revealjs/aalen-est-leukemia-plot-1.png "Figure 3.3: Aalen estimates of the cumulative coefficients for treatment, sex, and logwbc, the logarithm of the white blood cell measurement. The dashed curves are pointwise 95% confidence limits.")
> >
> > Figure 3.3: [Aalen estimates](#def-aalen-est) of the [cumulative coefficients](#def-cumulative-coef) for treatment, sex, and `logwbc`, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the white blood cell measurement. The dashed curves are pointwise 95% [confidence limits](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> [Table 3.2](#tbl-aalen-est-leukemia) gives the [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) from [`aareg()`](https://rdrr.io/pkg/survival/man/aareg.html). The signs of the [test statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) agree with the signs of the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) in `anderson_cox1`: the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is less with the new treatment and greater with a larger `logwbc`.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > aareg_tests <- summary(anderson_aareg)$table[-1, ]
> > data.frame(
> >   Covariate = c("New vs. standard", "Men vs. women", "Log WBC"),
> >   z = unname(aareg_tests[, "z"]),
> >   p = unname(aareg_tests[, "p"])
> > ) |>
> >   knitr::kable(digits = c(0, 2, 3))
> > ```
> >
> > | Covariate        |     z |     p |
> > |:-----------------|------:|------:|
> > | New vs. standard | -2.15 | 0.032 |
> > | Men vs. women    |  1.21 | 0.225 |
> > | Log WBC          |  3.12 | 0.002 |
> >
> > Table 3.2: [Test statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) from [`aareg()`](https://rdrr.io/pkg/survival/man/aareg.html) for the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> *Remark 3.2* (Choosing between additive and proportional hazards).
>
> - An [additive hazards model](#def-additive-haz) gives a difference between [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and that difference can change over time. A [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) gives a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), which is constant unless the model has a term that depends on time.
> - Suppose we drop a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the others. An additive hazards model stays additive. A [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) can lose its [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) [\[4, Sec. 1\]](#ref-lu2022additive).
> - The [Aalen estimator](#def-aalen-est) can give negative [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) hazards [\[4, Sec. 1\]](#ref-lu2022additive). A Cox model cannot, because it multiplies the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) by an [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function).

# References

\[1\]

Wiktionary contributors, “Additive — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/additive>

\[2\]

Wiktionary contributors, “Hazards — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazards>

\[3\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[4\]

C. Lu, J. Goeman, and H. Putter, “Maximum likelihood estimation in the additive hazards model.” 2022. Available: <https://arxiv.org/abs/2004.06156v4>

\[5\]

O. O. Aalen, “A linear regression model for the analysis of life times,” *Statistics in Medicine*, vol. 8, no. 8, pp. 907–925, 1989, doi: [10.1002/sim.4780080803](https://doi.org/10.1002/sim.4780080803).

\[6\]

Wiktionary contributors, “Cumulative — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/cumulative>

\[7\]

Wiktionary contributors, “Coefficient — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/coefficient>

\[8\]

Wiktionary contributors, “Estimator — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/estimator>

Back to top
