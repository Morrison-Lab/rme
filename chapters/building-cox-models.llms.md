# Building Cox Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 18:05:28 (UTC)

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

This chapter checks and modifies a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model), and introduces [competing risks](#def-competing-risks). The [Additive Hazards Models](../chapters/additive-hazards-models.llms.md) chapter gives an alternative to the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model).

> **NOTE:**
>
> From the [Proportional Hazards Models](../chapters/proportional-hazards-models.llms.md) chapter:
>
> - the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha)
> - the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) and the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score)
>
> From the [Fitting Proportional Hazards Models](../chapters/fitting-proportional-hazards-models.llms.md) chapter:
>
> - the [partial likelihood](../chapters/exam-formula-sheet.llms.md#def-ph-partial-lik)
> - the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score), the [risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean), and the [risk-set covariance matrix](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov)
> - the [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score), the [partial Hessian](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian), and the [full score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-full-score)
> - the [Breslow estimator](../chapters/exam-formula-sheet.llms.md#def-breslow-baseline-cuhaz-est)
>
> From the [Nonparametric Survival Analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter:
>
> - the [Kaplan-Meier estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) and the [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est)

# 1 Checking and modifying a Cox model

> **TIP:**
>
> David Rocke’s two Epi 204 lectures on *Model Building and Checking for Cox Models* ([part 1](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-11.mp4), [part 2](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-13.mp4); [slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture12SurvivalAnalysisModelBuilding.pdf)) use the `hodg` lymphoma data to cover Schoenfeld residuals and [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html), Cox-Snell and martingale residuals, influence diagnostics, and stratification [\[1\]](#ref-rocke2021epi204).

## 1.1 `hodg` Lymphoma Data Set from `KMsurv`

### 1.1.1 Participants

43 bone marrow transplant patients at Ohio State University (Avalos 1993)

### 1.1.2 Variables

- `dtype`: Disease type (Hodgkin’s or non-Hodgkins lymphoma)
- `gtype`: Bone marrow graft type:
- allogeneic: from HLA-matched sibling
- autologous: from self (prior to chemo)
- `time`: time to study exit
- `delta`: study exit reason (death/relapse vs [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor))
- `wtime`: waiting time to transplant (in months)
- `score`: Karnofsky score:
- 80–100: Able to carry on normal activity and to work. No special care needed.
- 50–70: Unable to work. Able to live at home and care for most personal needs, with a varying amount of assistance needed.
- 0–40: Unable to care for self. Requires equivalent of institutional or hospital care. Disease may be progressing rapidly.

### 1.1.3 Data

Show R code

``` downlit
library(dplyr)
library(survival)
library(survminer)
data(hodg, package = "KMsurv")
hodg2 <- hodg |>
  as_tibble() |>
  mutate(
    # We add factor labels to the categorical variables:
    gtype = gtype |>
      case_match(
        1 ~ "Allogenic",
        2 ~ "Autologous"
      ),
    dtype = dtype |>
      case_match(
        1 ~ "Non-Hodgkins",
        2 ~ "Hodgkins"
      ) |>
      factor() |>
      relevel(ref = "Non-Hodgkins"),
    delta = delta |>
      case_match(
        1 ~ "dead",
        0 ~ "alive"
      ),
    surv = Surv(
      time = time,
      event = delta == "dead"
    )
  )
hodg2 |> print()
#> # A tibble: 43 × 7
#>    gtype     dtype         time delta score wtime   surv
#>    <chr>     <fct>        <int> <chr> <int> <int> <Surv>
#>  1 Allogenic Non-Hodgkins    28 dead     90    24    28 
#>  2 Allogenic Non-Hodgkins    32 dead     30     7    32 
#>  3 Allogenic Non-Hodgkins    49 dead     40     8    49 
#>  4 Allogenic Non-Hodgkins    84 dead     60    10    84 
#>  5 Allogenic Non-Hodgkins   357 dead     70    42   357 
#>  6 Allogenic Non-Hodgkins   933 alive    90     9   933+
#>  7 Allogenic Non-Hodgkins  1078 alive   100    16  1078+
#>  8 Allogenic Non-Hodgkins  1183 alive    90    16  1183+
#>  9 Allogenic Non-Hodgkins  1560 alive    80    20  1560+
#> 10 Allogenic Non-Hodgkins  2114 alive    80    27  2114+
#> # ℹ 33 more rows
```

## 1.2 Proportional hazards model

[Table 1.1](#tbl-summary-hodg_cox1) has the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), and [Table 1.2](#tbl-tests-hodg-cox1) [tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) all of the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) together.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox1 <- coxph(
>   formula = surv ~ gtype * dtype + score + wtime,
>   data = hodg2
> )
> hodg_cox1 |>
>   broom::tidy(conf.int = TRUE) |>
>   dplyr::transmute(
>     Covariate = term,
>     `Log hazard ratio` = estimate,
>     `Hazard ratio` = exp(estimate),
>     SE = std.error,
>     `95% CI, lower` = conf.low,
>     `95% CI, upper` = conf.high,
>     `p-value` = scales::pvalue(p.value)
>   ) |>
>   knitr::kable(digits = 3)
> ```
>
> | Covariate | Log hazard ratio | Hazard ratio | SE | 95% CI, lower | 95% CI, upper | p-value |
> |:---|---:|---:|---:|---:|---:|:---|
> | gtypeAutologous | 0.639 | 1.895 | 0.594 | -0.524 | 1.803 | 0.282 |
> | dtypeHodgkins | 2.760 | 15.805 | 0.947 | 0.903 | 4.617 | 0.004 |
> | score | -0.049 | 0.952 | 0.012 | -0.074 | -0.025 | \<0.001 |
> | wtime | -0.017 | 0.984 | 0.010 | -0.037 | 0.003 | 0.105 |
> | gtypeAutologous:dtypeHodgkins | -2.371 | 0.093 | 1.035 | -4.400 | -0.341 | 0.022 |
>
> Table 1.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log hazard ratios](../chapters/proportional-hazards-models.llms.md#def-loghaz) and [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) from a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of 43 lymphoma patients. The 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are for the log hazard ratios.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox1_glance <- broom::glance(hodg_cox1)
> tibble::tribble(
>   ~Test, ~Statistic, ~p,
>   "Likelihood ratio", hodg_cox1_glance$statistic.log, hodg_cox1_glance$p.value.log,
>   "Wald", hodg_cox1_glance$statistic.wald, hodg_cox1_glance$p.value.wald,
>   "Score (logrank)", hodg_cox1_glance$statistic.sc, hodg_cox1_glance$p.value.sc
> ) |>
>   dplyr::mutate(p = scales::pvalue(p)) |>
>   dplyr::rename(`p-value` = p) |>
>   knitr::kable(digits = 2)
> ```
>
> | Test             | Statistic | p-value |
> |:-----------------|----------:|:--------|
> | Likelihood ratio |     32.15 | \<0.001 |
> | Wald             |     27.19 | \<0.001 |
> | Score (logrank)  |     37.70 | \<0.001 |
>
> Table 1.2: Three [tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that every [log hazard ratio](../chapters/proportional-hazards-models.llms.md#def-loghaz) in [Table 1.1](#tbl-summary-hodg_cox1) is zero.

## 1.3 Diagnostic graphs for proportional hazards assumption

### 1.3.1 Analysis plan

- **[survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn)** for the four combinations of disease type and graft type.
- **observed (nonparametric) vs. expected (semiparametric) survival** functions. [Figure 1.2](#fig-km-cph-hodg) shows these curves.
- **complementary log-log survival** for the four groups.

### 1.3.2 Kaplan-Meier survival functions

[Figure 1.1](#fig-km-hodg2) shows the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) curves for the four groups:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> km_model <- survfit(
>   formula = surv ~ dtype + gtype,
>   data = hodg2
> )
>
> library(ggplot2)
> library(ggfortify) # registers autoplot.survfit
> legend_text <- element_text(size = legend_text_size)
> legend_guide <- guide_legend(ncol = 2)
> km_model |>
>   autoplot(conf.int = FALSE) +
>   theme(
>     legend.position = "bottom",
>     legend.text = legend_text
>   ) +
>   guides(col = legend_guide) +
>   labs(col = NULL) +
>   ylab("Survival probability, S(t)") +
>   xlab("Time since transplant (days)")
> ```
>
> [![Four step curves of survival probability against days since transplant. The Hodgkins allogenic curve drops to 0 by day 79. The non-Hodgkins autologous curve levels off at 0.16, and the Hodgkins autologous and non-Hodgkins allogenic curves level off near 0.54.](building-cox-models_files/figure-revealjs/km-hodg2-plot-1.png)](building-cox-models_files/figure-revealjs/km-hodg2-plot-1.png "Figure 1.1: Kaplan-Meier estimates of the survival function in the hodg2 data, by disease type and graft type. Plus signs mark censored patients.")
>
> Figure 1.1: [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in the `hodg2` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), by disease type and graft type. Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.

### 1.3.3 Observed and expected survival curves

Show R code

``` downlit
# we need to create a tibble of covariate patterns;
# we will set score and wtime to mean values for disease and graft types:
means <- hodg2 |>
  summarize(
    .by = c(dtype, gtype),
    score = mean(score),
    wtime = mean(wtime)
  ) |>
  arrange(dtype, gtype) |>
  mutate(strata = paste(dtype, gtype, sep = ",")) |>
  as.data.frame()

# survfit.coxph() will use the rownames of its `newdata`
# argument to label its output:
rownames(means) <- means$strata

cox_model <-
  hodg_cox1 |>
  survfit(
    data = hodg2, # ggsurvplot() will need this
    newdata = means
  )
```

Show R code

``` downlit
# I couldn't find a good function to reformat `cox_model` for ggplot,
# so I made my own:
stack_surv_ph <- function(cox_model) {
  cox_model$surv |>
    as_tibble() |>
    mutate(time = cox_model$time) |>
    tidyr::pivot_longer(
      cols = -time,
      names_to = "strata",
      values_to = "surv"
    ) |>
    mutate(
      cumhaz = -log(.data$surv),
      model = "Cox PH"
    )
}

km_and_cph <-
  km_model |>
  fortify(surv.connect = TRUE) |>
  mutate(
    strata = trimws(strata),
    model = "Kaplan-Meier",
    cumhaz = -log(surv)
  ) |>
  bind_rows(stack_surv_ph(cox_model))
```

[Figure 1.2](#fig-km-cph-hodg) compares the two kinds of curves in each group:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> km_and_cph |>
>   ggplot(aes(x = time, y = surv, col = model)) +
>   geom_step() +
>   facet_wrap(~strata) +
>   ylab("Survival probability, S(t) = P(T > t)") +
>   xlab("Survival time (t, days)") +
>   theme(legend.position = "bottom")
> ```
>
> [![Four panels of survival probability against days, each with a Cox model and a Kaplan-Meier step curve. In the Hodgkins allogenic panel both drop to 0 within 100 days. In the others they level off 0.06 to 0.13 apart.](building-cox-models_files/figure-revealjs/km-cph-hodg-plot-1.png)](building-cox-models_files/figure-revealjs/km-cph-hodg-plot-1.png "Figure 1.2: Kaplan-Meier (KM) and Cox model estimates of the survival function, by disease type and graft type. The two curves agree more closely in some groups than in others.")
>
> Figure 1.2: [Kaplan-Meier](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) (KM) and [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), by disease type and graft type. The two curves agree more closely in some groups than in others.

### 1.3.4 Cumulative hazard (log-scale) curves

Also known as “complementary log-log (clog-log) survival curves”. In [Figure 1.3](#fig-cloglog-na), the Hodgkins allogenic curve stays higher than the others, and the other three curves cross.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # draw cumulative hazard against time, both on log-spaced axes,
> # so that the ticks are in days and in units of cumulative hazard
> # rather than in the logs of those quantities:
> # (`text_size` is the legend text size;
> # 9 matches `legend_text_size` in r-config)
> plot_cloglog <- function(curves, text_size = 9) {
>   tick_labels <- scales::label_number(drop0trailing = TRUE, big.mark = ",")
>   legend_text <- element_text(size = text_size)
>   legend_guide <- guide_legend(ncol = 2)
>   curves |>
>     # log10(0) is not finite, so leave out the time-zero points
>     filter(.data$time > 0, .data$cumhaz > 0) |>
>     ggplot() +
>     aes(x = .data$time, y = .data$cumhaz, col = .data$strata) +
>     geom_step(linewidth = .5) +
>     scale_x_continuous(
>       trans = "log10",
>       labels = tick_labels,
>       name = "Time since transplant (days, log scale)"
>     ) +
>     scale_y_continuous(
>       trans = "log10",
>       labels = tick_labels,
>       name = "Cumulative hazard H(t) (log scale)"
>     ) +
>     theme(legend.position = "bottom", legend.text = legend_text) +
>     guides(col = legend_guide) +
>     labs(col = NULL)
> }
>
> na_model <- survfit(
>   formula = surv ~ dtype + gtype,
>   data = hodg2,
>   type = "fleming"
> )
>
> na_model |>
>   fortify(fun = "cumhaz") |>
>   # `fortify.survfit()` doesn't name cumhaz correctly:
>   rename(cumhaz = surv) |>
>   mutate(strata = trimws(strata)) |>
>   plot_cloglog()
> ```
>
> [![Four step curves of cumulative hazard against days since transplant, both on log scales. The Hodgkins allogenic curve starts on day 2 and stays the highest until it ends on day 79. The other three start between days 28 and 42 and cross one another.](building-cox-models_files/figure-revealjs/cloglog-na-plot-1.png)](building-cox-models_files/figure-revealjs/cloglog-na-plot-1.png "Figure 1.3: Nelson-Aalen estimates of the cumulative hazard, on log-spaced axes (complementary log-log survival curves)")
>
> Figure 1.3: [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), on [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log)-spaced axes (complementary log-log [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn))

Let’s compare these empirical (i.e., non-parametric) curves with the [fitted curves](../chapters/Linear-models-overview.llms.md#def-fitted-value) from our [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) model in [Figure 1.4](#fig-cloglog-ph):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_cloglog()` is defined in _fig-cloglog-na.qmd
> cox_model |>
>   stack_surv_ph() |>
>   plot_cloglog()
> ```
>
> [![Four parallel step curves of cumulative hazard against days since transplant, both on log scales. From highest to lowest they are Hodgkins allogenic, non-Hodgkins autologous, non-Hodgkins allogenic, and Hodgkins autologous. The highest curve is far above the other three.](building-cox-models_files/figure-revealjs/cloglog-ph-plot-1.png)](building-cox-models_files/figure-revealjs/cloglog-ph-plot-1.png "Figure 1.4: Cox model estimates of the cumulative hazard, on log-spaced axes (complementary log-log survival curves)")
>
> Figure 1.4: [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), on [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log)-spaced axes (complementary log-log [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn))

Now let’s overlay these [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves. In [Figure 1.5](#fig-bmt-cumhaz), the two curves are closest in the non-Hodgkins autologous group:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `na_model` is fitted in _fig-cloglog-na.qmd
> cph_curves <- stack_surv_ph(cox_model)
> na_and_cph <-
>   na_model |>
>   fortify(fun = "cumhaz") |>
>   # `fortify.survfit()` doesn't name cumhaz correctly:
>   rename(cumhaz = surv) |>
>   mutate(
>     surv = exp(-cumhaz),
>     strata = trimws(strata)
>   ) |>
>   mutate(model = "Nelson-Aalen") |>
>   bind_rows(cph_curves)
>
> na_and_cph |>
>   ggplot(
>     aes(
>       x = time,
>       y = cumhaz,
>       col = model
>     )
>   ) +
>   geom_step() +
>   facet_wrap(~strata) +
>   scale_y_continuous(
>     trans = "log10",
>     name = "Cumulative hazard H(t) (log scale)"
>   ) +
>   scale_x_continuous(
>     trans = "log10",
>     name = "Survival time (t, days, log-scale)"
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Four panels, one for each disease and graft group, of cumulative hazard against days, both on log scales. Each panel has a Cox model curve and a Nelson-Aalen curve. They are farthest apart for Hodgkins allogenic and nearly coincide for non-Hodgkins autologous.](building-cox-models_files/figure-revealjs/bmt-cumhaz-plot-1.png)](building-cox-models_files/figure-revealjs/bmt-cumhaz-plot-1.png "Figure 1.5: Nelson-Aalen and Cox model estimates of the cumulative hazard for the hodg2 data, on log-spaced axes")
>
> Figure 1.5: [Nelson-Aalen](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) and [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) for the `hodg2` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), on [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log)-spaced axes

## 1.4 Predictions and Residuals

### 1.4.1 Review: Predictions in Linear Regression

In [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ has a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):

$$\eta_i = \beta_0 + \beta_1 x_{i1} + \cdots + \beta_p x_{ip}
\tag{1.1}$$

The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) centered at the linear predictor:

$$Y_i \sim {\operatorname{N}\mathopen{}\left(\eta_i, \sigma^2\right)\mathclose{}}
\tag{1.2}$$

The [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) has an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in place of each unknown [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination):

$$\hat{y}_i = \hat{\beta}_0 + \hat{\beta}_1 x_{i1} + \cdots + \hat{\beta}_p x_{ip}
\tag{1.3}$$

The fitted value estimates the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the outcome, given the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$. Together with the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error), it describes the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) for the outcome.

### 1.4.2 Review: Residuals in Linear Regression

The [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ is its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value):

$$\hat{\varepsilon}_i = y_{i}- \hat{y}_i
\tag{1.4}$$

[Least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) minimizes the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the squared residuals. In the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) of [Equation 1.2](#eq-lm-review-outcome), [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) gives the same [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination).

### 1.4.3 Predictions and Residuals in survival models

In survival analysis, the outcome is the event time $T_i$, and we don’t observe it for the [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subjects. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) event time depends on the whole [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), including the part after the last observed time:

$${\mathop{\hat{\mathbb{E}}}\nolimits\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}} = \int_{t=0}^{\infty} \mathop{\hat{\mathbb{S}}}\nolimits(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \, dt
\tag{1.5}$$

### 1.4.4 Wide prediction intervals

The nature of time-to-event data results in very wide [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval):

- Suppose a cancer patient is predicted to have a mean lifetime of 5 years after diagnosis and suppose the distribution is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).
- If we want a 95% interval for survival, the lower end is at the 0.025 [percentage point](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the exponential which is `qexp(.025, rate = 1/5)` = 0.126589 years, or 1/40 of the mean lifetime.
- The upper end is at the 0.975 point which is `qexp(.975, rate = 1/5)` = 18.444397 years, or 3.7 times the mean lifetime.
- Saying that the survival time is somewhere between 6 weeks and 18 years does not seem very useful, but it may be the best we can do.
- For survival analysis, something is like a residual if it is small when the model is accurate or if the accumulation of them is in some way minimized by the estimation algorithm, but there is no exact equivalence to linear regression residuals.
- And if there is, they are mostly quite large!

### 1.4.5 Types of Residuals in Time-to-Event Models

- It is often hard to make a decision from graph appearances, though the process can reveal much.
- Some diagnostic tests are based on residuals as with other regression methods:
  - **[Schoenfeld residuals](#def-schoenfeld-residual)** (via `cox.zph`) for proportionality
  - **[Cox-Snell residuals](#def-CS-resid)** for goodness of fit ([Section 1.5](#sec-cox-snell))
  - **[martingale residuals](#def-martingale-residual)** for non-linearity
  - **[dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta)** for influence.

> **NOTE:**
>
> **Definition 1.1 (Estimated risk score)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) has been [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of its [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The **estimated risk score** of a subject with [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) with $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ in place of the unknown $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ [\[2\]](#ref-therneau2026survival):
>
> $${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}
> \tag{1.6}$$

> **NOTE:**
>
> **Example 1.1 (Estimated risk scores of the lymphoma patients)** [Figure 1.6](#fig-estimated-risk-score) shows the [estimated risk score](#def-estimated-risk-score) of each patient in the `hodg` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) in [Table 1.1](#tbl-summary-hodg_cox1). The setting `reference = "zero"` makes [`predict()`](https://rdrr.io/r/stats/predict.html) use ${\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}$ itself. Without this setting, [`predict()`](https://rdrr.io/r/stats/predict.html) divides every score by the same constant, which depends on the average [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values [\[2\]](#ref-therneau2026survival).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hodg_risk <-
> >   hodg2 |>
> >   mutate(
> >     risk_score = hodg_cox1 |>
> >       predict(type = "risk", reference = "zero"),
> >     group = paste(dtype, gtype, sep = ", ")
> >   )
> >
> > two_rows <- ggplot2::guide_legend(nrow = 2)
> >
> > hodg_risk |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = score,
> >     y = risk_score,
> >     color = group,
> >     shape = group
> >   ) +
> >   ggplot2::geom_point(size = 2.5) +
> >   ggplot2::scale_y_log10() +
> >   ggplot2::labs(
> >     x = "Karnofsky score",
> >     y = "Estimated risk score (log scale)",
> >     color = NULL,
> >     shape = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::guides(
> >     color = two_rows,
> >     shape = two_rows
> >   )
> > ```
> >
> > [![Scatterplot of the estimated risk score, on a logarithmic scale, against the Karnofsky score, for 43 patients in four groups. In every group the risk score falls as the Karnofsky score rises.](building-cox-models_files/figure-revealjs/estimated-risk-score-plot-1.png)](building-cox-models_files/figure-revealjs/estimated-risk-score-plot-1.png "Figure 1.6: Estimated risk scores of 43 lymphoma patients, by Karnofsky score and group")
> >
> > Figure 1.6: [Estimated risk scores](#def-estimated-risk-score) of 43 lymphoma patients, by Karnofsky score and group
>
> In each group, patients with higher Karnofsky scores tend to have smaller estimated risk scores. An increase of 10 in the Karnofsky score multiplies the estimated risk score by 0.61, if the other covariates stay the same.
>
> The estimated risk score is less than 1 for 42 of the 43 patients. These scores are small because the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) patient has a Karnofsky score of 0, and the lowest Karnofsky score in these data is 20.

### 1.4.6 Schoenfeld residuals

> **NOTE:**
>
> **Definition 1.2 (Schoenfeld residual)**
>
> Let $t_i$ be the time when subject $i$ has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and let $x_{jk}$ be the value of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $k$ for subject $j$. The **Schoenfeld residual** of subject $i$ for predictor $k$ is the subject’s own value, $x_{ik}$, minus the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the predictor over the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$. The weights are the [estimated risk scores](#def-estimated-risk-score) [\[3\]](#ref-grambsch1994proportional), [\[4, p. 385\]](#ref-klein2003survival):
>
> $$r^S_{ik} \stackrel{\text{def}}{=}
> x_{ik}
> - \frac{\sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} x_{jk}\,{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}
> \tag{1.7}$$
>
> A [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subject has no Schoenfeld residual.

Intuitively, $r^S_{ik}$ measures how unusual subject $i$’s covariate value is, relative to the risk-weighted average among those at risk when subject $i$ failed. If the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) holds, these residuals should show no systematic trend over time. A trend signals non-proportionality.

> **NOTE:**
>
> **Example 1.2 (Schoenfeld residuals for four subjects)**
>
> The [Fitting Proportional Hazards Models](../chapters/fitting-proportional-hazards-models.llms.md#tbl-cox-four) chapter fits a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) to four subjects. Subjects A, B, and C fail at years 2, 4, and 5, and subject D leaves at year 7 without failing. A and C are exposed.
>
> Show R code
>
> ``` downlit
> cox_four <- data.frame(
>   subject = c("A", "B", "C", "D"),
>   years = c(2, 4, 5, 7),
>   event = c(1, 1, 1, 0),
>   exposed = c(1, 0, 1, 0)
> )
> cox_four_fit <- survival::coxph(
>   survival::Surv(years, event) ~ exposed,
>   data = cox_four
> )
> residuals(cox_four_fit, type = "schoenfeld")
> #>         2         4         5 
> #>  0.280776 -0.561553  0.280776
> ```
>
> Show R code
>
> ``` downlit
> stopifnot(cox_four_fit$iter < 20)
> cox_four_ratio <- exp(coef(cox_four_fit)[["exposed"]])
> # exposed subjects' share of the risk scores at each event time:
> cox_four_share <- cox_four_ratio / (c(1, 2, 1) + cox_four_ratio)
> cox_four_schoenfeld <- c(1, 0, 1) - round(cox_four_share, 3)
> stopifnot(
>   all.equal(
>     c(1, 0, 1) - cox_four_share,
>     unname(residuals(cox_four_fit, type = "schoenfeld"))
>   )
> )
> ```
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 2.562. Subject B fails while B, C, and D are [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk). Only C is exposed, so the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of exposure at year 4 is
>
> $${{\bar{x}}_{2}}
> = \frac{2.562}{1 + 2.562 + 1}
> \approx 0.562
> \tag{1.8}$$
>
> B is unexposed, so the [Schoenfeld residual](#def-schoenfeld-residual) of B is $0 - 0.562 = -0.562$. The same steps give $1 - 0.719 = 0.281$ for A, and $1 - 0.719 = 0.281$ for C. Subject D didn’t fail, so D has no Schoenfeld residual.

> **NOTE:**
>
> **Theorem 1.1 (The sum of the Schoenfeld residuals of each predictor is zero)** Suppose that there are no tied event times, and that the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ make the [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) zero, $\ell'^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) = \mathbf{0}_{p \times 1}$. Then the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [Schoenfeld residuals](#def-schoenfeld-residual) over the $K$ subjects who fail is zero for each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $k$:
>
> $$\sum_{i=1}^{K} r^S_{ik} = 0
> \tag{1.9}$$

> **NOTE:**
>
> *Proof*. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [Schoenfeld residuals](#def-schoenfeld-residual) of the subject who fails at $t_i$. It subtracts the [risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean), ${{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})$, from that subject’s [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}$. So the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of these vectors is the [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) at the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \sum_{i=1}^{K} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i}_{p \times 1}
> &= \sum_{i=1}^{K} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> && \text{(definition)}
> \\
> &= \underbrace{\ell'^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})}_{p \times 1}
> && \text{(partial score)}
> \\
> &= \mathbf{0}_{p \times 1}
> && (\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{ makes it 0})
> \end{aligned}
> \tag{1.10}$$
>
> Element $k$ of this vector equation is [Equation 1.9](#eq-schoenfeld-sum).

> **NOTE:**
>
> **Example 1.3 (The four subjects’ Schoenfeld residuals add up to zero)**
>
> In [Example 1.2](#exm-schoenfeld-four), the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the three [Schoenfeld residuals](#def-schoenfeld-residual) is
>
> $$0.281 - 0.562 + 0.281 = 0
> \tag{1.11}$$
>
> The sum is 0 in every fitted model without tied event times, so it can’t tell us whether the model fits. We look at how [Schoenfeld residuals](#def-schoenfeld-residual) change over time instead.

> **NOTE:**
>
> **Definition 1.3 (Scaled Schoenfeld residual)**
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i$ be the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [Schoenfeld residuals](#def-schoenfeld-residual) of the subject who fails at $t_i$, and let $K$ be the number of failures. The **scaled Schoenfeld residuals** multiply $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i$ by $K$ and by the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of minus the [partial Hessian](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian), and then add the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ [\[2\]](#ref-therneau2026survival), [\[3\]](#ref-grambsch1994proportional):
>
> $$\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^{SS}_i}_{p \times 1} \stackrel{\text{def}}{=}
> \underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{p \times 1}
> + K \underbrace{{\mathopen{}\left(-\ell''^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1}}_{p \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i}_{p \times 1}
> \tag{1.12}$$

> **NOTE:**
>
> **Example 1.4 (Scaled Schoenfeld residuals for four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four_beta <- coef(cox_four_fit)[["exposed"]]
> cox_four_var <- vcov(cox_four_fit)[1, 1]
> cox_four_scaled <- unname(residuals(cox_four_fit, type = "scaledsch"))
> stopifnot(
>   all.equal(
>     cox_four_beta + 3 * cox_four_var * (c(1, 0, 1) - cox_four_share),
>     cox_four_scaled
>   )
> )
> ```
>
> Three of the four subjects in [Example 1.2](#exm-schoenfeld-four) failed, so $K = 3$. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) is 0.941. The [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of minus the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of the [log partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-loglik) is the estimated [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of that coefficient, 1.538. So the [scaled Schoenfeld residual](#def-scaled-schoenfeld) of subject B is
>
> $$0.941 + 3 \cdot 1.538 \cdot (-0.562) \approx -1.65
> \tag{1.13}$$
>
> The software gives the same number for B, and the values for A and C:
>
> Show R code
>
> ``` downlit
> residuals(cox_four_fit, type = "scaledsch")
> #>        2        4        5 
> #>  2.23632 -1.65080  2.23632
> ```
>
> By [Theorem 1.1](#thm-schoenfeld-sum), the average [Schoenfeld residual](#def-schoenfeld-residual) is 0, so the average of the three scaled values is the estimated coefficient, 0.941.

> **NOTE:**
>
> **Theorem 1.2 (Scaled Schoenfeld residuals follow a coefficient that changes over time)** Suppose that the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)$, of a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) change over time, which makes this the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t)\right\}\mathclose{}}
> \tag{1.14}$$
>
> Suppose also that there are no tied event times, that $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t_i)$ is close to the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ from a model with constant coefficients, and that the [risk-set covariance matrices](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov) $\mathbf{V}_i(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})$, computed with the risk scores at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, are nearly the same at every event time. Then, if we treat $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ as a [constant](https://morrison-lab.github.io/mcs/chapters/functions.html#def-constant), the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [scaled Schoenfeld residual](#def-scaled-schoenfeld) at $t_i$, given the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), is approximately the coefficient at $t_i$ [\[3\]](#ref-grambsch1994proportional):
>
> $${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^{SS}_i \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right]\mathclose{}}} \approx \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}(t_i)
> \tag{1.15}$$

> **NOTE:**
>
> *Proof*. Given the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) and one failure at $t_i$, [the probability that a given subject is the one who fails](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-which-subject) is the subject’s share of the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score). That share uses the subject’s [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) at $t_i$, with the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{}$. That result uses only the [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at $t_i$, so it also applies when $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t\right)\mathclose{}$ changes over time. Its approximation becomes an equality as the time step, $\Delta t$, shrinks to 0. So the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of the subject who fails is the [risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{}$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right]\mathclose{}}} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(definition; the mean at } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{ is fixed)}
> \\
> &= {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{}\right)\mathclose{} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}
> \\ &\quad \text{(expected covariate vector)}
> \\
> &\approx {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{} + \mathbf{V}_i\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}
> \\ &\quad \text{(linear approximation at } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \\
> &= \underbrace{\mathbf{V}_i\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}_{p \times p} \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}}_{p \times 1}
> \\ &\quad \text{(subtract the equal means)}
> \end{aligned}
> \tag{1.16}$$
>
> The [linear approximation](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-linear-approximation) uses the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the risk-set covariate mean, which is [the risk-set covariance matrix](../chapters/fitting-proportional-hazards-models.llms.md#eq-ph-deriv-mean).
>
> The [partial Hessian](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian) is minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the $K$ [risk-set covariance matrices](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov) $\mathbf{V}_i\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}$. They are nearly the same, so each one is close to their average:
>
> $$\begin{aligned}
> \mathbf{V}_i\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}
> &\approx \frac{1}{K}\sum_{j=1}^{K} \mathbf{V}_j\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}
> && \text{(nearly equal)}
> \\
> &= \frac{1}{K} \mathopen{}\left\{-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right\}\mathclose{}
> && \text{(partial Hessian)}
> \end{aligned}
> \tag{1.17}$$
>
> Substitute [Equation 1.16](#eq-schoenfeld-mean-steps) and [Equation 1.17](#eq-schoenfeld-mean-cov) into [Equation 1.12](#eq-scaled-schoenfeld):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^{SS}_i \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right]\mathclose{}}}
> &= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ K {\mathopen{}\left(-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right)\mathclose{}}^{-1} {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^S_i \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right]\mathclose{}}}
> \\ &\quad \text{(expectation of a linear function)}
> \\
> &\approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ K {\mathopen{}\left(-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right)\mathclose{}}^{-1} \mathbf{V}_i\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &\quad \text{(expected Schoenfeld residual)}
> \\
> &\approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ K {\mathopen{}\left(-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right)\mathclose{}}^{-1} \frac{1}{K} \mathopen{}\left\{-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right\}\mathclose{} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &\quad \text{(nearly equal covariance matrices)}
> \\
> &= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ {\mathopen{}\left(-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right)\mathclose{}}^{-1} \mathopen{}\left\{-\ell''^*\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}\right\}\mathclose{} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &\quad \text{(} K \cdot 1 / K = 1 \text{)}
> \\
> &= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{} - \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &\quad \text{(a matrix times its inverse)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\mathopen{}\left(t_i\right)\mathclose{}
> \\ &\quad \text{(} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Example 1.5 (The effect of the Karnofsky score early and late in follow-up)**
>
> Show R code
>
> ``` downlit
> relapse_days <- with(hodg2, sort(time[delta == "dead"]))
> half_time <- median(relapse_days)
> hodg_split <- hodg2 |>
>   as.data.frame() |>
>   dplyr::mutate(died = as.numeric(delta == "dead")) |>
>   dplyr::select(time, died, gtype, dtype, score, wtime) |>
>   survival::survSplit(
>     formula = Surv(time, died) ~ .,
>     cut = half_time,
>     episode = "period"
>   )
> hodg_split$early_score <- with(hodg_split, score * (period == 1))
> hodg_split$late_score <- with(hodg_split, score * (period == 2))
> two_period_fit <- survival::coxph(
>   survival::Surv(tstart, time, died) ~
>     gtype * dtype + early_score + late_score + wtime,
>   data = hodg_split
> )
> ```
>
> Show R code
>
> ``` downlit
> stopifnot(two_period_fit$iter < 20)
> period_coef <- coef(two_period_fit)[c("early_score", "late_score")]
> scaled_score <- data.frame(
>   days = as.numeric(rownames(residuals(hodg_cox1, "schoenfeld"))),
>   value = residuals(hodg_cox1, "scaledsch")[, "score"]
> )
> score_info <- survival::coxph.detail(hodg_cox1)$imat["score", "score", ]
> score_var <- c(score_info[1], score_info[length(score_info)])
> tied_day <- relapse_days[duplicated(relapse_days)]
> tied_patients <- subset(hodg2, time == tied_day & delta == "dead")
> stopifnot(
>   length(tied_day) == 1,
>   nrow(unique(tied_patients[c("gtype", "dtype", "score", "wtime")])) == 1
> )
> period_mean <- with(scaled_score, tapply(value, days > half_time, mean))
> period_lines <- data.frame(
>   start = rep(c(min(relapse_days), half_time), 2),
>   end = rep(c(half_time, max(relapse_days)), 2),
>   height = c(period_coef, period_mean),
>   kind = rep(c("Two-period model", "Average residual"), each = 2)
> )
> ```
>
> [Theorem 1.2](#thm-scaled-schoenfeld) says that the [scaled Schoenfeld residuals](#def-scaled-schoenfeld) of the Karnofsky score follow the score’s [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) over time. We can check this claim with a second model, which gives the score one coefficient until day 62.5 and another one afterward. Half of the 26 deaths and relapses came by day 62.5, so the two periods have the same number of failures. The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are -0.032 early and -0.089 late. The [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [scaled Schoenfeld residuals](#def-scaled-schoenfeld) in the two periods are -0.030 and -0.069, so [Figure 1.7](#fig-scaled-schoenfeld-score) shows a smaller change in the same direction, without the second model. Several patients with high scores died or relapsed early. Their scaled values are the most positive, and they pull the early average toward 0.
>
> The approximation in [Theorem 1.2](#thm-scaled-schoenfeld) is rough here, because the [risk-set covariance matrices](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov) are not nearly the same. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the score in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), weighted by the [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score), falls from 442 at the first failure to 29 at the last. Two patients also failed on day 81, but they have the same [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so the tie doesn’t change either comparison.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(scaled_score) +
> >   ggplot2::aes(x = days, y = value) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_point() +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(
> >       x = start, xend = end, y = height, yend = height,
> >       linetype = kind, colour = kind
> >     ),
> >     data = period_lines,
> >     linewidth = 1
> >   ) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = "Days since transplant (log scale)",
> >     y = "Scaled Schoenfeld residual of the score",
> >     linetype = NULL,
> >     colour = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Points of scaled Schoenfeld residuals of the Karnofsky score, from -0.15 to 0.1, against days since transplant on a log scale. Horizontal segments mark the average residual, about -0.03 before day 62.5 and -0.07 after it, and the two-period model's coefficients, about -0.03 and -0.09.](building-cox-models_files/figure-revealjs/scaled-schoenfeld-score-plot-1.png)](building-cox-models_files/figure-revealjs/scaled-schoenfeld-score-plot-1.png "Figure 1.7: Scaled Schoenfeld residuals of the Karnofsky score in hodg_cox1, with their average in each period, and the two estimated coefficients from the two-period model.")
> >
> > Figure 1.7: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) of the Karnofsky score in `hodg_cox1`, with their average in each period, and the two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) from the two-period model.

[Theorem 1.2](#thm-scaled-schoenfeld) is the reason that we plot [scaled Schoenfeld residuals](#def-scaled-schoenfeld) against time. A smooth curve through them [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) at each time. If the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) holds, the curve should be close to a horizontal line. A trend in the curve makes us doubt the assumption.

We can test for such a trend with the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between Schoenfeld residuals and a function of time. The default in [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) uses the [KM survival curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) as a transform, which handles censoring better than raw ranks. The [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) function implements a score test proposed in Grambsch and Therneau [\[3\]](#ref-grambsch1994proportional).

Show R code

``` downlit
hodg_zph <- cox.zph(hodg_cox1)
print(hodg_zph)
#>               chisq df     p
#> gtype        0.5400  1 0.462
#> dtype        1.8012  1 0.180
#> score        3.8805  1 0.049
#> wtime        0.0173  1 0.895
#> gtype:dtype  4.0474  1 0.044
#> GLOBAL      13.7573  5 0.017
```

#### `gtype`

[Figure 1.8](#fig-zph-gtype) shows the [scaled Schoenfeld residuals](#def-scaled-schoenfeld) for graft type.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_zph, var = "gtype")
> ```
>
> [![Points of scaled residuals against time, with a smooth curve between two dashed curves. The curve rises steadily from about -1 to 3.](building-cox-models_files/figure-revealjs/zph-gtype-plot-1.png)](building-cox-models_files/figure-revealjs/zph-gtype-plot-1.png "Figure 1.8: Scaled Schoenfeld residuals for graft type in hodg_cox1, against time. The curve is a smooth estimate of the coefficient over time. The dashed curves are two standard errors above and below it.")
>
> Figure 1.8: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) for graft type in `hodg_cox1`, against time. The curve is a smooth [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over time. The dashed curves are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) above and below it.

#### `dtype`

[Figure 1.9](#fig-zph-dtype) shows the [residuals](#def-scaled-schoenfeld) for disease type.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_zph, var = "dtype")
> ```
>
> [![Points of scaled residuals against time, with a smooth curve between two dashed curves. The curve falls from about 4 to below 0 near day 48, rises to about 6 near day 82, and falls again.](building-cox-models_files/figure-revealjs/zph-dtype-plot-1.png)](building-cox-models_files/figure-revealjs/zph-dtype-plot-1.png "Figure 1.9: Scaled Schoenfeld residuals for disease type in hodg_cox1, against time. The curve is a smooth estimate of the coefficient over time. The dashed curves are two standard errors above and below it.")
>
> Figure 1.9: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) for disease type in `hodg_cox1`, against time. The curve is a smooth [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over time. The dashed curves are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) above and below it.

#### `score`

[Figure 1.10](#fig-zph-score) shows the residuals for the Karnofsky score.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_zph, var = "score")
> ```
>
> [![Points of scaled residuals against time, with a smooth curve between two dashed curves. The curve rises to about -0.01 near day 45, falls to about -0.09 near day 82, and rises again.](building-cox-models_files/figure-revealjs/zph-score-plot-1.png)](building-cox-models_files/figure-revealjs/zph-score-plot-1.png "Figure 1.10: Scaled Schoenfeld residuals for the Karnofsky score in hodg_cox1, against time. The curve is a smooth estimate of the coefficient over time. The dashed curves are two standard errors above and below it.")
>
> Figure 1.10: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) for the Karnofsky score in `hodg_cox1`, against time. The curve is a smooth [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over time. The dashed curves are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) above and below it.

#### `wtime`

[Figure 1.11](#fig-zph-wtime) shows the residuals for waiting time.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_zph, var = "wtime")
> ```
>
> [![Points of scaled residuals against time, with a smooth curve between two dashed curves. The curve stays nearly flat, between about -0.025 and 0.](building-cox-models_files/figure-revealjs/zph-wtime-plot-1.png)](building-cox-models_files/figure-revealjs/zph-wtime-plot-1.png "Figure 1.11: Scaled Schoenfeld residuals for waiting time in hodg_cox1, against time. The curve is a smooth estimate of the coefficient over time. The dashed curves are two standard errors above and below it.")
>
> Figure 1.11: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) for waiting time in `hodg_cox1`, against time. The curve is a smooth [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over time. The dashed curves are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) above and below it.

#### `gtype:dtype`

[Figure 1.12](#fig-zph-gtype-dtype) shows the residuals for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type and disease type.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_zph, var = "gtype:dtype")
> ```
>
> [![Points of scaled residuals against time, with a smooth curve between two dashed curves. The curve rises to about 2 near day 45, falls to about -7 after day 82, and rises again.](building-cox-models_files/figure-revealjs/zph-gtype-dtype-plot-1.png)](building-cox-models_files/figure-revealjs/zph-gtype-dtype-plot-1.png "Figure 1.12: Scaled Schoenfeld residuals for the interaction of graft type and disease type in hodg_cox1, against time. The curve is a smooth estimate of the coefficient over time. The dashed curves are two standard errors above and below it.")
>
> Figure 1.12: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type and disease type in `hodg_cox1`, against time. The curve is a smooth [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over time. The dashed curves are two [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) above and below it.

#### Conclusions

- By [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html), the Karnofsky score and the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type with disease type show modest but [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) non-proportionality.
- The sample size here is relatively small (26 events in 43 subjects). If the sample size is large, very small amounts of non-proportionality can induce a significant result.
- As time goes on, the [residuals](#def-schoenfeld-residual) trend upward for autologous grafts, and downward for the interaction of autologous graft with Hodgkin’s disease.
- Both the statistical tests and the plots are useful.

## 1.5 Goodness of Fit using the Cox-Snell Residuals

(references: Klein and Moeschberger [\[4\]](#ref-klein2003survival), §11.2, and Dobson and Barnett [\[5\]](#ref-dobson4e), §10.6)

> **NOTE:**
>
> **Lemma 1.1 (The survival function at the event time has a uniform distribution)**
>
> Let $T_i$ be an event time whose [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}_i(t)$ is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) and is strictly decreasing from 1 to 0. Then $\mathbb{S}_i(T_i)$ has a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) on $(0, 1)$. For every number $u$ between 0 and 1:
>
> $${\Pr\mathopen{}\left(\mathbb{S}_i(T_i) \le u\right)\mathclose{}} = u
> \tag{1.19}$$

> **NOTE:**
>
> *Proof*. The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is strictly decreasing, so it has an [inverse function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function), ${\mathbb{S}_i^{-1}}$, and $\mathbb{S}_i(T_i) \le u$ exactly when $T_i \ge {\mathbb{S}_i^{-1}}(u)$:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(\mathbb{S}_i(T_i) \le u\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T_i \ge {\mathbb{S}_i^{-1}}(u)\right)\mathclose{}}
> && (\mathbb{S}_i \text{ falls})
> \\
> &= {\Pr\mathopen{}\left(T_i > {\mathbb{S}_i^{-1}}(u)\right)\mathclose{}}
> && \text{(no point mass)}
> \\
> &= \mathbb{S}_i\mathopen{}\left({\mathbb{S}_i^{-1}}(u)\right)\mathclose{}
> && \text{(definition)}
> \\
> &= u
> && \text{(inverse)}
> \end{aligned}
> \tag{1.20}$$
>
> A single time has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0 because $\mathbb{S}_i$ is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous).

> **NOTE:**
>
> **Lemma 1.2 (Minus the log of a uniform random variable has an exponential distribution with rate 1)**
>
> Let $U$ be a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) on $(0, 1)$. Then minus its [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with rate 1, with this [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) at every number $w > 0$:
>
> $${\Pr\mathopen{}\left(-{\operatorname{log}\mathopen{}\left\{U\right\}\mathclose{}} \le w\right)\mathclose{}} = 1 - \text{e}^{-w}
> \tag{1.21}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\Pr\mathopen{}\left(-{\operatorname{log}\mathopen{}\left\{U\right\}\mathclose{}} \le w\right)\mathclose{}}
> &= {\Pr\mathopen{}\left({\operatorname{log}\mathopen{}\left\{U\right\}\mathclose{}} \ge -w\right)\mathclose{}}
> && (\times -1)
> \\
> &= {\Pr\mathopen{}\left(U \ge {\operatorname{exp}\mathopen{}\left\{-w\right\}\mathclose{}}\right)\mathclose{}}
> && \text{(exponentiate)}
> \\
> &= 1 - {\Pr\mathopen{}\left(U < {\operatorname{exp}\mathopen{}\left\{-w\right\}\mathclose{}}\right)\mathclose{}}
> && \text{(complement)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-w\right\}\mathclose{}}
> && \text{(uniform)}
> \end{aligned}
> \tag{1.22}$$

> **NOTE:**
>
> **Theorem 1.3 (The cumulative hazard at the event time has an exponential distribution with rate 1)** Let $T_i$ be an event time that has a [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and whose [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) and is strictly decreasing from 1 to 0, and let ${\mathbb{H}}_i(t)$ be its [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz). Then ${\mathbb{H}}_i(T_i)$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with rate 1, whatever the shape of the hazard function:
>
> $${\Pr\mathopen{}\left({\mathbb{H}}_i(T_i) \le w\right)\mathclose{}} = 1 - \text{e}^{-w} \quad \text{for every } w > 0
> \tag{1.23}$$

> **NOTE:**
>
> *Proof*. Let $U \stackrel{\text{def}}{=}\mathbb{S}_i(T_i)$, which has a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) on $(0, 1)$ by [Lemma 1.1](#lem-surv-uniform).
>
> By the [relation between survival and hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz), $\mathbb{S}_i(t) = \text{e}^{-{\mathbb{H}}_i(t)}$, so ${\mathbb{H}}_i(t) = -{\operatorname{log}\mathopen{}\left\{\mathbb{S}_i(t)\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left({\mathbb{H}}_i(T_i) \le w\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(-{\operatorname{log}\mathopen{}\left\{\mathbb{S}_i(T_i)\right\}\mathclose{}} \le w\right)\mathclose{}}
> && \text{(substitute)}
> \\
> &= {\Pr\mathopen{}\left(-{\operatorname{log}\mathopen{}\left\{U\right\}\mathclose{}} \le w\right)\mathclose{}}
> && \text{(definition of } U)
> \\
> &= 1 - \text{e}^{-w}
> && \text{(previous lemma)}
> \end{aligned}
> \tag{1.24}$$
>
> The last step is [Lemma 1.2](#lem-nlog-uniform).

> **NOTE:**
>
> **Example 1.6 (Two different hazards, one distribution of cumulative hazards)**
>
> Show R code
>
> ``` downlit
> set.seed(1)
> n_sim <- 2000
> sim_times <- data.frame(
>   hazard = rep(
>     c("Constant, h(t) = 0.2", "Rising, h(t) = 0.02 t"),
>     each = n_sim
>   ),
>   years = c(rexp(n_sim, rate = 0.2), rweibull(n_sim, shape = 2, scale = 10))
> )
> sim_times$cuhaz <- ifelse(
>   sim_times$hazard == "Constant, h(t) = 0.2",
>   0.2 * sim_times$years,
>   0.01 * sim_times$years^2
> )
> ```
>
> Suppose that one group has the constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t) = 0.2$ deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), and that another has the rising hazard ${\mathbb{h}}(t) = 0.02 \, t$. Their [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) are $0.2 \, t$ and $0.01 \, t^2$. We simulated 2,000 lifetimes from each group. The [histograms](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) use 40 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin), because fewer bins would hide the shape and more bins would hold too few lifetimes each. The two sets of lifetimes have different [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). After we put each lifetime into its own group’s cumulative hazard, both sets follow the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with rate 1 ([Figure 1.13](#fig-cuhaz-exponential)), as [Theorem 1.3](#thm-cuhaz-exponential) says.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sim_long <- rbind(
> >   data.frame(
> >     sim_times["hazard"],
> >     what = "Lifetime (years)",
> >     x = sim_times$years
> >   ),
> >   data.frame(
> >     sim_times["hazard"],
> >     what = "Cumulative hazard at that lifetime",
> >     x = sim_times$cuhaz
> >   )
> > )
> > sim_long$what <- factor(sim_long$what, unique(sim_long$what))
> > sim_curve <- data.frame(
> >   what = factor(levels(sim_long$what)[2], levels(sim_long$what)),
> >   x = seq(0, 8, by = 0.05)
> > )
> > ggplot2::ggplot(sim_long) +
> >   ggplot2::aes(x = x, y = ggplot2::after_stat(density)) +
> >   ggplot2::geom_histogram(bins = 40, boundary = 0, fill = "grey70") +
> >   ggplot2::geom_line(
> >     ggplot2::aes(y = exp(-x)),
> >     data = sim_curve,
> >     colour = "red"
> >   ) +
> >   ggplot2::facet_wrap(~ hazard + what, scales = "free") +
> >   ggplot2::labs(x = NULL, y = "Density")
> > ```
> >
> > [![Four histograms, with one row for each hazard. On the left are lifetimes in years. With the constant hazard they are most common near 0, and with the rising hazard near 8 years. On the right are the cumulative hazards at those lifetimes. Both of these histograms follow the same exponential curve, which falls from 1 at 0.](building-cox-models_files/figure-revealjs/cuhaz-exponential-plot-1.png)](building-cox-models_files/figure-revealjs/cuhaz-exponential-plot-1.png "Figure 1.13: Simulated lifetimes from two hazards, and the cumulative hazard at each lifetime. The red curve is the density of the exponential distribution with rate 1. ")
> >
> > Figure 1.13: Simulated lifetimes from two [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at each lifetime. The red curve is the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with rate 1.

> **NOTE:**
>
> **Definition 1.4 (Cox-Snell residual, Cox-Snell generalized residual)** Let subject $i$ have [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$, and let $t_i$ be the time when that subject failed or was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). The **Cox-Snell residual** (or **Cox-Snell generalized residual**) of subject $i$ is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at that time:
>
> $$r^{CS}_i \stackrel{\text{def}}{=}\hat{{\mathbb{H}}}(t_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)
> \tag{1.25}$$
>
> [\[4, p. 355\]](#ref-klein2003survival).

> **NOTE:**
>
> *Remark 1.1* (Cox-Snell residuals of an accurate model look like a censored exponential sample). If the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathop{\hat{\mathbb{S}}}\nolimits_i$ is accurate, then $r^{CS}_i$ is close to the true [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at $t_i$. According to [Theorem 1.3](#thm-cuhaz-exponential), the [Cox-Snell residuals](#def-CS-resid) should then look like a [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t) = 1$ [\[4, p. 355\]](#ref-klein2003survival).

> **NOTE:**
>
> **Example 1.7 (Cox-Snell residuals for four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four_totals <- c(2, 2, 1) + c(2, 1, 1) * cox_four_ratio
> cox_four_base <- cumsum(1 / cox_four_totals)[c(1, 2, 3, 3)]
> cox_four$cox_snell <- cox_four_base * cox_four_ratio^cox_four$exposed
> stopifnot(
>   all.equal(
>     cox_four$cox_snell,
>     unname(predict(cox_four_fit, type = "expected"))
>   )
> )
> ```
>
> Take the four subjects in [Example 1.2](#exm-schoenfeld-four) again. The [Breslow estimate](../chapters/exam-formula-sheet.llms.md#def-breslow-baseline-cuhaz-est) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) at year 5 is 0.640, and subject C, who is exposed, failed then. So the [Cox-Snell residual](#def-CS-resid) of C is
>
> $$\begin{aligned}
> r^{CS}_C
> &= {{\hat{{\mathbb{H}}}_0}\mathopen{}\left(5\right)\mathclose{}} \cdot\text{e}^{\hat{\beta}}
> \\ &\quad \text{(formula for the Cox-Snell residual)}
> \\ &= 0.640 \cdot 2.56
> \\ &\quad \text{(substitute the two estimates)}
> \\ &\approx 1.64
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{1.26}$$
>
> The [Cox-Snell residuals](#def-CS-resid) of A, B, and D are 0.36, 0.36, and 0.64. The value for D belongs to a [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) time, so we treat it as a censored value from the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).

[Figure 1.14](#fig-cox-snell-cuhaz-hodg2) plots the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of the [Cox-Snell residuals](#def-CS-resid) of `hodg_cox1`:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg2 <- hodg2 |>
>   mutate(cs = predict(hodg_cox1, type = "expected"))
>
> surv_csr <- survfit(
>   data = hodg2,
>   formula = Surv(time = cs, event = delta == "dead") ~ 1,
>   type = "fleming-harrington"
> )
>
> autoplot(surv_csr, fun = "cumhaz") +
>   geom_abline(intercept = 0, slope = 1, col = "red") +
>   labs(x = "Cox-Snell residual", y = "Cumulative hazard")
> ```
>
> [![Step curve of cumulative hazard against Cox-Snell residual, with a gray band. The curve stays close to the red line until the last step, where it jumps above the line.](building-cox-models_files/figure-revealjs/cox-snell-cuhaz-hodg2-plot-1.png)](building-cox-models_files/figure-revealjs/cox-snell-cuhaz-hodg2-plot-1.png "Figure 1.14: Estimated cumulative hazard of the Cox-Snell residuals of hodg_cox1. The red line is the cumulative hazard of the exponential distribution with hazard 1.")
>
> Figure 1.14: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of the [Cox-Snell residuals](#def-CS-resid) of `hodg_cox1`. The red line is the cumulative hazard of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) 1.

In [Figure 1.14](#fig-cox-snell-cuhaz-hodg2), the line with [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 1 through the origin fits the curve relatively well, so we don’t see lack of fit here.

## 1.6 Martingale Residuals

> **NOTE:**
>
> **Definition 1.5 (Martingale residual)** Let $\delta_i = 1$ if subject $i$ failed, and let $\delta_i = 0$ if subject $i$ was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). The **martingale residual** of subject $i$ subtracts the [Cox-Snell residual](#def-CS-resid) $r^{CS}_i$ from $\delta_i$:
>
> $$r^M_i \stackrel{\text{def}}{=}\delta_i - r^{CS}_i
> \tag{1.27}$$
>
> [\[4, p. 360\]](#ref-klein2003survival).

> **NOTE:**
>
> *Remark 1.2* (Martingale residuals estimate excess events). A [martingale residual](#def-martingale-residual) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the excess number of events in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) relative to what the model [predicted](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [\[4, p. 360\]](#ref-klein2003survival). We will use martingale residuals to examine the functional forms of [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

> **NOTE:**
>
> **Example 1.8 (Martingale residuals for four subjects)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cox_four$martingale <- cox_four$event - cox_four$cox_snell
> > stopifnot(
> >   all.equal(cox_four$martingale, unname(residuals(cox_four_fit)))
> > )
> > cox_four |>
> >   dplyr::select(subject, event, cox_snell, martingale) |>
> >   knitr::kable(
> >     digits = 2,
> >     col.names = c("Subject", "Failed", "Cox-Snell", "Martingale")
> >   )
> > ```
> >
> > | Subject | Failed | Cox-Snell | Martingale |
> > |:--------|-------:|----------:|-----------:|
> > | A       |      1 |      0.36 |       0.64 |
> > | B       |      1 |      0.36 |       0.64 |
> > | C       |      1 |      1.64 |      -0.64 |
> > | D       |      0 |      0.64 |      -0.64 |
> >
> > Table 1.3: [Martingale residuals](#def-martingale-residual) of the four subjects in [Example 1.2](#exm-schoenfeld-four)
>
> In [Table 1.3](#tbl-martingale-four), A failed at year 2, when the model [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0.36 failures, so A has a positive [martingale residual](#def-martingale-residual). D was followed for 7 years without failing, so D has a negative one. C failed, but only after the model expected 1.64 failures, so C has a negative one too.

> **NOTE:**
>
> **Proposition 1.1 (A martingale residual is at most 1)** For every subject $i$, the [martingale residual](#def-martingale-residual) satisfies
>
> $$r^M_i \le 1
> \tag{1.28}$$

> **NOTE:**
>
> *Proof*. The [Cox-Snell residual](#def-CS-resid) $r^{CS}_i$ is an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), so it is at least 0.
>
> $$\begin{aligned}
> r^M_i
> &= \delta_i - r^{CS}_i
> && \text{(martingale residual)}
> \\ &\le \delta_i
> && \text{(} r^{CS}_i \ge 0 \text{)}
> \\ &\le 1
> && \text{(} \delta_i \text{ is 0 or 1)}
> \end{aligned}
> \tag{1.29}$$

> **NOTE:**
>
> **Example 1.9 (The largest and the smallest martingale residual in the lymphoma data)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hodg_martingale <-
> >   hodg2 |>
> >   mutate(
> >     failed = as.numeric(delta == "dead"),
> >     martingale = residuals(hodg_cox1),
> >     cox_snell = failed - martingale
> >   ) |>
> >   arrange(-martingale) |>
> >   dplyr::select(time, delta, cox_snell, martingale)
> > stopifnot(hodg_martingale$martingale <= 1)
> >
> > hodg_extremes <- hodg_martingale |> dplyr::slice(c(1, n()))
> > extreme_names <- c("Days", "Status", "Cox-Snell", "Martingale")
> > knitr::kable(hodg_extremes, digits = 2, col.names = extreme_names)
> > ```
> >
> > | Days | Status | Cox-Snell | Martingale |
> > |-----:|:-------|----------:|-----------:|
> > |   28 | dead   |      0.01 |       0.99 |
> > |  132 | dead   |      2.40 |      -1.40 |
> >
> > Table 1.4: Patients with the largest and the smallest [martingale residual](#def-martingale-residual) in the lymphoma model `hodg_cox1`. The status “dead” stands for a death or a relapse.
>
> In [Table 1.4](#tbl-martingale-bound), the largest [martingale residual](#def-martingale-residual) is 0.99, which is less than 1. The smallest is -1.40, which is farther from 0.

> **NOTE:**
>
> *Remark 1.3* (Martingale residuals are skewed). [Martingale residuals](#def-martingale-residual) have an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) but no [lower bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-lower-bound) [\[4, p. 381\]](#ref-klein2003survival). Unexpectedly early failures are therefore harder to see than unexpectedly long [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) times:
>
> - **If subject** $i$ failed very early: the [Cox-Snell residual](#def-CS-resid) $r^{CS}_i$ is near 0, and $r^M_i$ is near $1 - 0 = 1$.
> - **If subject** $i$ is in a high-risk group and was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) after a long follow-up: $r^{CS}_i$ is large, and $r^M_i = 0 - r^{CS}_i$ is far below 0.

> **NOTE:**
>
> **Theorem 1.4 (The sum of the martingale residuals is zero)** Let the [Cox-Snell residuals](#def-CS-resid) use the [Breslow estimator](../chapters/exam-formula-sheet.llms.md#def-breslow-baseline-cuhaz-est), ${{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}$, of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz). Then the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [martingale residuals](#def-martingale-residual) of all $n$ subjects is zero:
>
> $$\sum_{j=1}^{n} r^M_j = 0
> \tag{1.30}$$

> **NOTE:**
>
> *Proof*. Let $Y_j$ be the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time of subject $j$, let $\delta_j$ be 1 if the subject fails and 0 if not, let $d_i$ be the number of failures at the $i$th of the $K$ failure times, and let ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$ be the [estimated risk score](#def-estimated-risk-score) of subject $j$. Let $\hat{S}_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) at $t_i$:
>
> $$\hat{S}_i = \sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> \tag{1.31}$$
>
> First, we add up the [Cox-Snell residuals](#def-CS-resid). Subject $j$ is in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$ exactly when $t_i \le Y_j$, which lets us change the order of the [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation):
>
> $$\begin{aligned}
> \sum_{j=1}^{n} r^{CS}_j
> &= \sum_{j=1}^{n} \hat{{\mathbb{H}}}(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j)
> \\ &\quad \text{(definition of the Cox-Snell residual)}
> \\
> &= \sum_{j=1}^{n} {{\hat{{\mathbb{H}}}_0}\mathopen{}\left(Y_j\right)\mathclose{}} \, {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> \\ &\quad \text{(proportional hazards)}
> \\
> &= \sum_{j=1}^{n} \sum_{i:\, t_i \le Y_j} d_i \cdot \frac{1}{\hat{S}_i} \, {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here, not a gene -->
> \\ &\quad \text{(Breslow estimator)}
> \\
> &= \sum_{i=1}^{K} \sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} d_i \cdot \frac{1}{\hat{S}_i} \, {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here, not a gene -->
> \\ &\quad \text{(change the order of the sums)}
> \\
> &= \sum_{i=1}^{K} d_i \cdot \frac{1}{\hat{S}_i} \sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here, not a gene -->
> \\ &\quad \text{(factor out what does not depend on } j \text{)}
> \\
> &= \sum_{i=1}^{K} d_i \cdot \frac{1}{\hat{S}_i} \, \hat{S}_i % <!-- check-macro-expansions: allow: d_i counts failures here, not a gene -->
> \\ &\quad \text{(definition of } \hat{S}_i \text{)}
> \\
> &= \sum_{i=1}^{K} d_i
> \\ &\quad \text{(} \hat{S}_i \text{ times its reciprocal is 1)}
> \end{aligned}
> \tag{1.32}$$
>
> This sum is the number of failures. The sum of the failure [indicators](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $\delta_j$ is also the number of failures:
>
> $$\sum_{j=1}^{n} \delta_j = \sum_{i=1}^{K} d_i
> \tag{1.33}$$
>
> Finally, we add up the [martingale residuals](#def-martingale-residual):
>
> $$\begin{aligned}
> \sum_{j=1}^{n} r^M_j
> &= \sum_{j=1}^{n} {\mathopen{}\left(\delta_j - r^{CS}_j\right)\mathclose{}}
> && \text{(definition)}
> \\
> &= \sum_{j=1}^{n} \delta_j - \sum_{j=1}^{n} r^{CS}_j
> && \text{(split the sum)}
> \\
> &= \sum_{i=1}^{K} d_i - \sum_{i=1}^{K} d_i
> && \text{(both are the number of failures)}
> \\
> &= 0
> && \text{(subtract equal numbers)}
> \end{aligned}
> \tag{1.34}$$

> **NOTE:**
>
> **Example 1.10 (Expected and observed deaths and relapses in the lymphoma data)**
>
> Show R code
>
> ``` downlit
> hodg_expected <- predict(hodg_cox1, type = "expected")
> hodg_events <- sum(hodg2$delta == "dead")
> stopifnot(all.equal(sum(hodg_expected), hodg_events))
> ```
>
> In [Table 1.3](#tbl-martingale-four), the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [martingale residuals](#def-martingale-residual) is $2 \cdot 0.64 - 2 \cdot 0.64 = 0$. In the lymphoma [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the 43 patients had 26 deaths or relapses, and the [Cox-Snell residuals](#def-CS-resid) of `hodg_cox1` also add up to 26. Two of the failures were on the same day, and [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) then uses Efron’s correction instead of the plain [Breslow estimator](../chapters/exam-formula-sheet.llms.md#def-breslow-baseline-cuhaz-est), but the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the same. So a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) always [expects](https://morrison-lab.github.io/pds/expectation.html#def-expectation) as many failures as we observed. We learn about its fit from which patients have positive [martingale residuals](#def-martingale-residual) and which have negative ones.

> **NOTE:**
>
> **Definition 1.6 (Martingale)** A **martingale** is a [stochastic process](https://morrison-lab.github.io/pds/random-variables.html#def-stochastic-process) $M(t)$ whose [expected value](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) at any time $t$, given its history up to an earlier time $s$, equals its value at time $s$ [\[6\]](#ref-wiktionary_martingale), [\[7\]](#ref-wikipedia_martingale). [For all](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) $s < t$, the definition states that [\[4, p. 80\]](#ref-klein2003survival):
>
> $${{\mathbb{E}\mathopen{}\left[M(t) \mid\text{history up to time } s\right]\mathclose{}}} = M(s)
> \tag{1.35}$$

> **NOTE:**
>
> **Example 1.11 (The winnings from doubling a bet form a martingale)**
>
> A gambler bets \$1 on a fair coin, doubles the bet after each lost toss, and stops after the first win. The gambler starts with \$31, which pays for five bets: $1 + 2 + 4 + 8 + 16 = 31$. This betting strategy is itself called a [martingale](https://en.wikipedia.org/wiki/Martingale_%28betting_system%29).
>
> Let $M(t)$ be the gambler’s winnings after $t$ tosses. Let $k \in {\mathopen{}\left\{0, 1, 2, 3, 4\right\}\mathclose{}}$. After $k$ lost tosses, the winnings are $M(k) = 1 - 2^k$. The next bet is $2^k$. So the winnings after the next toss are 1 or $1 - 2^{k+1}$, each with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $1/2$. Their [expected value](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) is the current value, $1 - 2^k$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[M(k+1) \mid M(k) = 1 - 2^k\right]\mathclose{}}}
> &= \frac{1}{2} \cdot 1 + \frac{1}{2} \cdot \mathopen{}\left(1 - 2^{k+1}\right)\mathclose{}
> \\ &\quad \text{(definition of expected value)}
> \\ &= \frac{1}{2} + \frac{1}{2} - \frac{1}{2} \cdot 2^{k+1}
> \\ &\quad \text{(distribute the second } 1/2 \text{)}
> \\ &= 1 - \frac{1}{2} \cdot 2^{k+1}
> \\ &\quad \text{(add the halves)}
> \\ &= 1 - 2^k
> \\ &\quad \text{(half of } 2^{k+1} \text{ is } 2^k \text{)}
> \end{aligned}
> \tag{1.36}$$
>
> For instance, after four lost tosses the winnings are $-15$ and the next bet is \$16, so the gambler ends with winnings of 1 or $-31$, and the average of these two values is $-15$. A win on the fifth toss gives $-1 - 2 - 4 - 8 + 16 = 1$. After a win or five lost tosses, the gambler stops, so the winnings stay the same. So $M(t)$ is a [martingale](#def-martingale).
>
> The strategy looks certain to win, because the gambler is up \$1 as soon as a toss is won. But the gambler loses all \$31 if all five tosses are lost, which has probability $(1/2)^5 = 1/32$. Only a gambler with unlimited money could keep doubling until a win. The [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) final winnings are 0, the starting value $M(0)$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[M(5)\right]\mathclose{}}
> &= \frac{31}{32} \cdot 1 + \frac{1}{32} \cdot (-31) && \text{(definition of expected value)}
> \\ &= \frac{31}{32} - \frac{31}{32} && \text{(multiply)}
> \\ &= 0 && \text{(subtract the equal terms)}
> \end{aligned}
> \tag{1.37}$$

> **NOTE:**
>
> *Remark 1.4* (Martingale residuals are estimated martingales). For each subject, subtract the [expected number](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) of [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) up to time $t$ from the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) number. If we knew the true [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the true [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) of the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model), this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) would be a [martingale](#def-martingale) in $t$ [\[4, p. 360\]](#ref-klein2003survival). The [martingale residual](#def-martingale-residual) uses [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in their place, and gives the value at the end of the subject’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up).

### 1.6.1 Using Martingale Residuals

Martingale residuals can be used to examine the functional form of a numeric variable.

- We fit the model without that variable and compute the martingale residuals.
- We then plot these martingale residuals against the values of the variable.
- We can see curvature, or a possible suggestion that the variable can be discretized.

Let’s use this to examine the `score` and `wtime` variables in the `hodg2` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

#### Karnofsky score

[Figure 1.15](#fig-martingale-score) plots the [martingale residuals](#def-martingale-residual) of the model without the Karnofsky score against that score:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_martingale <- function(data, covariate, x_label) {
>   data |>
>     ggplot(aes(x = {{ covariate }}, y = mres)) +
>     geom_point() +
>     geom_smooth(method = "loess", formula = y ~ x, aes(col = "loess")) +
>     geom_smooth(method = "lm", formula = y ~ x, aes(col = "lm")) +
>     theme_classic() +
>     labs(x = x_label, y = "Martingale residual", col = NULL)
> }
>
> hodg2$mres <-
>   hodg_cox1 |>
>   update(. ~ . - score) |>
>   residuals(type = "martingale")
>
> plot_martingale(hodg2, score, "Karnofsky score")
> ```
>
> [![Points of martingale residuals against Karnofsky score, with a straight line and a loess curve. Both fall from about 1 at a score of 20 to about -0.5 at a score of 100, and they stay close together.](building-cox-models_files/figure-revealjs/martingale-score-plot-1.png)](building-cox-models_files/figure-revealjs/martingale-score-plot-1.png "Figure 1.15: Martingale residuals of the model without the Karnofsky score, against the score")
>
> Figure 1.15: [Martingale residuals](#def-martingale-residual) of the model without the Karnofsky score, against the score

The loess curve in [Figure 1.15](#fig-martingale-score) is almost straight. Some modest transformation of the Karnofsky score could improve the fit, but perhaps not by much.

#### Waiting time

[Figure 1.16](#fig-martingale-wtime) does the same for waiting time:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg2$mres <-
>   hodg_cox1 |>
>   update(. ~ . - wtime) |>
>   residuals(type = "martingale")
>
> # `plot_martingale()` is defined in _fig-martingale-score.qmd
> plot_martingale(hodg2, wtime, "Waiting time (months)")
> ```
>
> [![Points of martingale residuals against waiting time, with a straight line and a loess curve. The loess curve rises to about 0.4 near 40 months, then falls below -0.9 near 140 months. Only a few patients waited longer than 80 months.](building-cox-models_files/figure-revealjs/martingale-wtime-plot-1.png)](building-cox-models_files/figure-revealjs/martingale-wtime-plot-1.png "Figure 1.16: Martingale residuals of the model without waiting time, against waiting time")
>
> Figure 1.16: [Martingale residuals](#def-martingale-residual) of the model without waiting time, against waiting time

The loess curve in [Figure 1.16](#fig-martingale-wtime) could suggest a step function. To see where the drop is, we can look at the largest waiting times and the associated [martingale residuals](#def-martingale-residual).

The martingale residuals are all negative for `wtime` \>83 and positive for the next smallest value. A reasonable cut-point is 80 months.

#### Updating the model

Let’s reformulate the model with dichotomized `wtime`.

Show R code

``` downlit
hodg2 <-
  hodg2 |>
  mutate(
    wt2 = cut(
      wtime, c(0, 80, 200),
      labels = c("short", "long")
    )
  )

hodg_cox2 <-
  coxph(
    formula = Surv(time, event = delta == "dead") ~
      gtype * dtype + score + wt2,
    data = hodg2
  )
```

[Table 1.5](#tbl-drop1-hodg-cox1) and [Table 1.6](#tbl-drop1-hodg-cox2) compare the two versions of the model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox1 |>
>   drop1(test = "Chisq") |>
>   tibble::rownames_to_column("Term left out") |>
>   dplyr::transmute(
>     `Term left out` = stringr::str_remove_all(`Term left out`, "[<>]"),
>     AIC,
>     Df,
>     `Test statistic` = LRT,
>     `p-value` = scales::pvalue(`Pr(>Chi)`)
>   ) |>
>   knitr::kable(digits = 2)
> ```
>
> | Term left out |    AIC |  Df | Test statistic | p-value |
> |:--------------|-------:|----:|---------------:|:--------|
> | none          | 152.36 |  NA |             NA | NA      |
> | score         | 167.60 |   1 |          17.24 | \<0.001 |
> | wtime         | 153.64 |   1 |           3.28 | 0.070   |
> | gtype:dtype   | 155.80 |   1 |           5.44 | 0.020   |
>
> Table 1.5: [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [likelihood ratio tests](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) for leaving each term out of the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with waiting time in months.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox2 |>
>   drop1(test = "Chisq") |>
>   tibble::rownames_to_column("Term left out") |>
>   dplyr::transmute(
>     `Term left out` = stringr::str_remove_all(`Term left out`, "[<>]"),
>     AIC,
>     Df,
>     `Test statistic` = LRT,
>     `p-value` = scales::pvalue(`Pr(>Chi)`)
>   ) |>
>   knitr::kable(digits = 2)
> ```
>
> | Term left out |    AIC |  Df | Test statistic | p-value |
> |:--------------|-------:|----:|---------------:|:--------|
> | none          | 149.03 |  NA |             NA | NA      |
> | score         | 168.64 |   1 |          21.60 | \<0.001 |
> | wt2           | 153.64 |   1 |           6.61 | 0.010   |
> | gtype:dtype   | 152.00 |   1 |           4.97 | 0.026   |
>
> Table 1.6: [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [likelihood ratio tests](https://morrison-lab.github.io/sds/intro-MLEs.html#sec-lrt-mles) for leaving each term out of the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with waiting time split at 80 months.

The new model has better (lower) [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic).

> **NOTE:**
>
> **Example 1.12 (Martingale residuals before and after changing the form of waiting time)**
>
> Show R code
>
> ``` downlit
> wtime_fits <- list(
>   "No waiting time" = update(hodg_cox1, . ~ . - wtime),
>   "Linear waiting time" = hodg_cox1,
>   "Cut at 80 months" = hodg_cox2
> )
> wtime_resid <- lapply(names(wtime_fits), function(name) {
>   data.frame(
>     model = factor(name, names(wtime_fits)),
>     wtime = hodg2$wtime,
>     long = hodg2$wtime > 80,
>     resid = residuals(wtime_fits[[name]], type = "martingale")
>   )
> }) |>
>   do.call(what = rbind)
> wtime_long <- with(subset(wtime_resid, long), tapply(resid, model, mean))
> wtime_aic <- sapply(wtime_fits, AIC)
> long_waits <- subset(hodg2, wtime > 80)
> ```
>
> [Figure 1.17](#fig-wtime-form) plots the [martingale residuals](#def-martingale-residual) of three models against waiting time. The 5 patients who waited more than 80 months are on the right of each panel.
>
> - Without waiting time in the model, their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [martingale residual](#def-martingale-residual) is -0.79: they had fewer deaths or relapses than the model [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
> - A linear term for waiting time leaves a mean of -0.31.
> - With the cut at 80 months, the mean is 0, and the smooth curve is close to 0 for long waits.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(wtime_resid) +
> >   ggplot2::aes(x = wtime, y = resid) +
> >   ggplot2::geom_hline(yintercept = 0, linetype = "dashed") +
> >   ggplot2::geom_point(ggplot2::aes(shape = long)) +
> >   ggplot2::geom_smooth(
> >     method = "loess",
> >     formula = y ~ x,
> >     se = FALSE,
> >     linewidth = 0.7
> >   ) +
> >   ggplot2::facet_wrap(~model) +
> >   ggplot2::scale_shape_manual(
> >     values = c(1, 16),
> >     labels = c("80 months or less", "More than 80 months"),
> >     name = "Waiting time"
> >   ) +
> >   ggplot2::labs(x = "Waiting time (months)", y = "Martingale residual") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Three panels of martingale residuals against waiting time in months, each with a smooth curve. For waits over 80 months, the curve falls to about -1 without waiting time in the model and to about -0.4 with a linear term. It stays near 0 with the cut at 80 months. In every panel the curve rises to between 0.3 and 0.4 near 40 months.](building-cox-models_files/figure-revealjs/wtime-form-plot-1.png)](building-cox-models_files/figure-revealjs/wtime-form-plot-1.png "Figure 1.17: Martingale residuals of the lymphoma patients from three Cox models, which differ only in how they use waiting time.")
> >
> > Figure 1.17: [Martingale residuals](#def-martingale-residual) of the lymphoma patients from three [Cox models](../chapters/proportional-hazards-models.llms.md#def-ph-model), which differ only in how they use waiting time.
>
> Two cautions apply:
>
> - The mean of 0 in the third panel doesn’t show that 80 is the right cut. By [Theorem 1.4](#thm-martingale-sum), the martingale residuals of all patients add up to 0. The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) also make the [full score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-full-score) 0. So the [martingale residuals](#def-martingale-residual) of each group add up to 0 for any two-group [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that is in the model.
> - We chose the cut after looking at the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), so the drop in [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), from 152.4 to 149.0, overstates the improvement. Only 1 of the 5 patients with long waits died or relapsed.

## 1.7 Checking for Outliers and Influential Observations

We will check for outliers using the [deviance residuals](#def-deviance-residual). The [martingale residuals](#def-martingale-residual) also show excess events, but they are highly skewed ([Remark 1.3](#rem-martingale-skewed)). They can detect unexpectedly long-lived patients. Patients who die unexpectedly early show up only in the deviance residual. Influence will be examined using [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) in a similar way to [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), or Poisson regression.

### 1.7.1 Deviance Residuals

> **NOTE:**
>
> **Definition 1.7 (Deviance Residual)**
>
> The **deviance residual** for subject $i$ is defined as [\[4, Sec. 11.5\]](#ref-klein2003survival), [\[8\]](#ref-wiktionary_deviance), [\[9\]](#ref-wiktionary_residual):
>
> $$\begin{aligned}
> r_i^D &\stackrel{\text{def}}{=}{\operatorname{sign}\mathopen{}\left\{r_i^M\right\}\mathclose{}}\sqrt{-2\mathopen{}\left[r_i^M+\delta_i{\ln\mathopen{}\left(\delta_i-r_i^M\right)\mathclose{}}\right]\mathclose{}}
> \end{aligned}
> \tag{1.38}$$
>
> where ${\operatorname{sign}\mathopen{}\left\{\cdot\right\}\mathclose{}}$ is the sign function and $r_i^M$ is the [martingale residual](#def-martingale-residual).

The [martingale residual](#def-martingale-residual) $r_i^M$ subtracts the [Cox-Snell residual](#def-CS-resid) $r_i^{CS}$ from $\delta_i$, so subtracting $r_i^M$ from $\delta_i$ gives the Cox-Snell residual back:

$$\delta_i - r_i^M = r_i^{CS}
\tag{1.39}$$

Substituting [Equation 1.39](#eq-martingale-cox-snell) into [Equation 1.38](#eq-deviance-residual) writes the [deviance residual](#def-deviance-residual) with the Cox-Snell residual:

$$r_i^D = {\operatorname{sign}\mathopen{}\left\{r_i^M\right\}\mathclose{}}\sqrt{-2\mathopen{}\left[r_i^M+\delta_i{\ln\mathopen{}\left(r_i^{CS}\right)\mathclose{}}\right]\mathclose{}}
\tag{1.40}$$

The sign of a [deviance residual](#def-deviance-residual) shows the direction of the surprise:

- **Positive**: the subject failed earlier than the model [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction).
- **Negative**: the subject survived longer than the model predicts.

The [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the deviance residuals is closer to [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) than that of the [martingale residuals](#def-martingale-residual) [\[4, p. 381\]](#ref-klein2003survival). A plot of the deviance residuals can therefore show both kinds of surprise.

When [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) is light to moderate, the deviance residuals should look like Gaussian [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise). When censoring is heavy, many of them are close to 0 [\[4, p. 382\]](#ref-klein2003survival), as [Example 1.14](#exm-deviance-censoring) shows.

> **NOTE:**
>
> **Example 1.13 (Deviance residuals for four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four$deviance <- with(
>   cox_four,
>   sign(martingale) *
>     sqrt(-2 * (martingale + ifelse(event == 1, log(cox_snell), 0)))
> )
> stopifnot(
>   all.equal(
>     cox_four$deviance,
>     unname(residuals(cox_four_fit, type = "deviance"))
>   )
> )
> four_val <- function(what, row, values = get("cox_four")) {
>   sprintf("%.3f", abs(values[[what]][row]))
> }
> ```
>
> Put the values in [Table 1.3](#tbl-martingale-four) into [Equation 1.40](#eq-deviance-residual-cox-snell). Subject A failed, with [martingale residual](#def-martingale-residual) 0.640 and [Cox-Snell residual](#def-CS-resid) 0.360:
>
> $$r^D_A
> = +\sqrt{-2 \mathopen{}\left[0.640 + {\operatorname{log}\mathopen{}\left\{0.360\right\}\mathclose{}}\right]\mathclose{}}
> \approx 0.87
> \tag{1.41}$$
>
> Subject D was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), so $\delta_D = 0$ removes the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) term:
>
> $$r^D_D
> = -\sqrt{-2 \cdot (-0.640)}
> \approx -1.13
> \tag{1.42}$$
>
> A and D have [martingale residuals](#def-martingale-residual) of the same size, but D has the larger [deviance residual](#def-deviance-residual).

> **NOTE:**
>
> **Example 1.14 (Heavy censoring puts most deviance residuals close to 0)** We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) 500 subjects from a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Then we [censor](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) the same event times twice, once lightly and once heavily, and fit the correct model to each [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(1)
> > n_subjects <- 500
> > censoring_rates <- c(Light = 0.3, Heavy = 15)
> > censoring_levels <- names(censoring_rates)
> > covariate <- rnorm(n_subjects)
> > deviance_sim <-
> >   tibble::tibble(covariate) |>
> >   dplyr::mutate(
> >     risk_score = exp(0.5 * covariate),
> >     event_time = rexp(n_subjects, rate = risk_score),
> >     unit_censoring_time = rexp(n_subjects)
> >   ) |>
> >   tidyr::expand_grid(censoring = censoring_levels) |>
> >   dplyr::mutate(
> >     censoring_time = unit_censoring_time / censoring_rates[censoring],
> >     time = pmin(event_time, censoring_time),
> >     failed = event_time <= censoring_time
> >   )
> > add_deviance <- function(patients) {
> >   fit <- coxph(Surv(time, failed) ~ covariate, data = patients)
> >   patients |>
> >     dplyr::mutate(
> >       linear_predictor = predict(fit),
> >       deviance = residuals(fit, type = "deviance")
> >     )
> > }
> > deviance_sim <- deviance_sim |>
> >   split(~censoring) |>
> >   purrr::map(add_deviance) |>
> >   purrr::list_rbind()
> > deviance_summary <- deviance_sim |>
> >   dplyr::summarize(
> >     .by = censoring,
> >     `Percent censored` = 100 * mean(!failed),
> >     `Standard deviation` = sd(deviance),
> >     `Percent within 0.5 of 0` = 100 * mean(abs(deviance) < 0.5)
> >   ) |>
> >   dplyr::arrange(`Percent censored`) |>
> >   dplyr::rename(Censoring = censoring)
> > deviance_digits <- c(0, 0, 2, 0)
> > knitr::kable(deviance_summary, digits = deviance_digits)
> > ```
> >
> > | Censoring | Percent censored | Standard deviation | Percent within 0.5 of 0 |
> > |:----------|-----------------:|-------------------:|------------------------:|
> > | Light     |               26 |               1.13 |                      29 |
> > | Heavy     |               94 |               0.61 |                      85 |
> >
> > Table 1.7: [Deviance residuals](#def-deviance-residual) of a correct model under light and heavy [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).
>
> [Table 1.7](#tbl-deviance-censoring) summarizes the [deviance residuals](#def-deviance-residual), and [Figure 1.18](#fig-deviance-censoring) plots them. Both models are correct, so the cluster near 0 under heavy censoring does not show a lack of fit.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > deviance_sim |>
> >   dplyr::mutate(censoring = factor(censoring, censoring_levels)) |>
> >   ggplot() +
> >   aes(x = linear_predictor, y = deviance) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_point(alpha = 0.4) +
> >   facet_wrap(~censoring, labeller = label_both) +
> >   labs(x = "Linear predictor", y = "Deviance residual")
> > ```
> >
> > [![Two panels of deviance residuals against the linear predictor. Under light censoring, most points spread between about -2.5 and 3. Under heavy censoring, most points form a band just below 0, and the few failures are a separate group above 1.](building-cox-models_files/figure-revealjs/deviance-censoring-plot-1.png)](building-cox-models_files/figure-revealjs/deviance-censoring-plot-1.png "Figure 1.18: Deviance residuals against the linear predictor in Example 1.14.")
> >
> > Figure 1.18: [Deviance residuals](#def-deviance-residual) against the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Example 1.14](#exm-deviance-censoring).

### 1.7.2 Computing residuals

Show R code

``` downlit
hodg_mart <- residuals(hodg_cox2, type = "martingale")
hodg_dev <- residuals(hodg_cox2, type = "deviance")
hodg_dfb <- residuals(hodg_cox2, type = "dfbeta")
hodg_preds <- predict(hodg_cox2) # linear predictor
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_resid_lp <- function(lp, resid, y_label) {
>   tibble(lp, resid) |>
>     ggplot(aes(x = lp, y = resid)) +
>     geom_point() +
>     geom_hline(yintercept = 0, linetype = "dashed") +
>     labs(x = "Linear predictor", y = y_label)
> }
>
> plot_resid_lp(hodg_preds, hodg_mart, "Martingale residual")
> ```
>
> [![Points of martingale residuals against the linear predictor, with a dashed line at zero. The residuals run from about -1.5 to 1.0. The points with the lowest linear predictors all lie just below zero.](building-cox-models_files/figure-revealjs/martingale-lp-plot-1.png)](building-cox-models_files/figure-revealjs/martingale-lp-plot-1.png "Figure 1.19: Martingale residuals of hodg_cox2 against its linear predictor")
>
> Figure 1.19: [Martingale residuals](#def-martingale-residual) of `hodg_cox2` against its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

In [Figure 1.19](#fig-martingale-lp), the largest three [martingale residuals](#def-martingale-residual) in order are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1, 29, and 18.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_resid_lp()` is defined in _fig-martingale-lp.qmd
> plot_resid_lp(hodg_preds, hodg_dev, "Deviance residual")
> ```
>
> [![Points of deviance residuals against the linear predictor, with a dashed line at zero. Most residuals lie between -1.4 and 1.8. Two points stand out, near 2.8 and 2.3.](building-cox-models_files/figure-revealjs/deviance-lp-plot-1.png)](building-cox-models_files/figure-revealjs/deviance-lp-plot-1.png "Figure 1.20: Deviance residuals of hodg_cox2 against its linear predictor")
>
> Figure 1.20: [Deviance residuals](#def-deviance-residual) of `hodg_cox2` against its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

The two largest [deviance residuals](#def-deviance-residual) in [Figure 1.20](#fig-deviance-lp) are observations 1 and 29. They are worth examining.

### 1.7.3 dfbeta

The [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for subject $i$ is the change in the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ if subject $i$ were removed from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). [`residuals()`](https://rdrr.io/r/stats/residuals.html) approximates that change with one [Newton](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) step instead of a new fit [\[4, Sec. 11.6\]](#ref-klein2003survival):

$$\text{dfbeta}_i \approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}
\tag{1.43}$$

The [dfbetas](../chapters/multiple-logistic-regression.llms.md#def-dfbetas) divides each dfbeta by the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of its coefficient:

$$\text{dfbetas}_{ik} = \frac{\text{dfbeta}_{ik}}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}}
\tag{1.44}$$

If a dfbeta is close to 0, the subject has little influence on that coefficient. A dfbeta far from 0 suggests a large influence [\[4, p. 385\]](#ref-klein2003survival).

When we find an influential subject, we check the original data for recording errors, and we decide together with the clinician whether to delete that subject [\[4, p. 386\]](#ref-klein2003survival). We recommend reporting the fit with the subject and the fit without the subject.

[Cook’s distance](../chapters/linear-model-diagnostics.llms.md#def-cooks-distance) has a similar purpose in [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression).

> **NOTE:**
>
> **Definition 1.8 (Score residual)**
>
> Suppose that there are no tied event times. The **score residual** of subject $j$ is the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of that subject’s contributions to the [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score). If the subject fails, it starts with the subject’s own [Schoenfeld residual](#def-schoenfeld-residual). Then it subtracts a term for each failure while the subject is [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) [\[2\]](#ref-therneau2026survival), [\[9\]](#ref-wiktionary_residual):
>
> $$\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j}_{p \times 1} \stackrel{\text{def}}{=}
> \delta_j \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i(j)}}\right)\mathclose{}}}_{p \times 1}
> - \sum_{i:\, t_i \le Y_j} \frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i} \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}_{p \times 1}
> \tag{1.45}$$
>
> Here
>
> - $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j$ is the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of subject $j$, $Y_j$ is the subject’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time, and $\delta_j$ is 1 if the subject fails and 0 if not;
> - ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$ is the subject’s [estimated risk score](#def-estimated-risk-score);
> - $t_i$ is the $i$th failure time;
> - $\hat{S}_i$ and ${{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}$ are the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) and the [risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean) at $t_i$, computed with the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$;
> - ${{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i(j)}}$ is the risk-set covariate mean at subject $j$’s own failure time, $t_{i(j)}$.
>
> The first term is 0 for a subject who doesn’t fail.

> **NOTE:**
>
> **Example 1.15 (Score residuals for four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four_score <- unname(residuals(cox_four_fit, type = "score"))
> score_a <- c(1 - cox_four_share[1], cox_four$cox_snell[1])
> stopifnot(all.equal(score_a[1] - score_a[2] * score_a[1], cox_four_score[1]))
> ```
>
> In [Example 1.2](#exm-schoenfeld-four), subject A is exposed and is the first to fail. The [Schoenfeld residual](#def-schoenfeld-residual) of A is 0.281, and A was [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) for one failure, A’s own. A’s share of the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score), ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_A\right)\mathclose{}} / \hat{S}_1$, is 2.56 / 7.12 = 0.360, so the [score residual](#def-score-residual) of A is
>
> $$0.281 - 0.360 \cdot 0.281 \approx 0.18
> \tag{1.46}$$
>
> The software gives all four, which [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to 0:
>
> Show R code
>
> ``` downlit
> residuals(cox_four_fit, type = "score")
> #>         1         2         3         4 
> #>  0.179806 -0.337477 -0.268346  0.426017
> ```
>
> C and D were both at risk at each of the three failures. C’s own [Schoenfeld residual](#def-schoenfeld-residual) is positive and cancels part of the terms that we subtract. D never failed, so nothing cancels D’s three terms, and D has the largest score residual.

> **NOTE:**
>
> **Theorem 1.5 (The change from removing one subject is approximately the score residual times the estimated covariance matrix)** Suppose that there are no tied event times, that each subject has a small share of the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) in every [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), that removing subject $j$ changes the [partial Hessian](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian) little, and that one step of [Newton’s method](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) from $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ lands close to the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) without subject $j$. Then the change in the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) estimates $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ from removing subject $j$ is approximately the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of minus the partial Hessian times the subject’s [score residual](#def-score-residual), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j$ [\[2\]](#ref-therneau2026survival):
>
> $$\underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-j)}}_{p \times 1} \approx
> \underbrace{{\mathopen{}\left(-\ell''^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1}}_{p \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j}_{p \times 1}
> \tag{1.47}$$
>
> The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathopen{}\left(-\ell''^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1}$ is the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) that [`vcov()`](https://rdrr.io/r/stats/vcov.html) returns, and [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) reports the right side as the [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta).

> **NOTE:**
>
> *Proof*. Let $Y_j$ be the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time of subject $j$. Remove this subject from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and evaluate everything at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Let $t_i$ be a failure time when subject $j$ was in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), and let ${{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}^{(-j)}$ be the [risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean) without $j$. The [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) without $j$ is $\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$. Multiply the change in the mean by $\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$:
>
> $$\begin{aligned}
> \mathopen{}\left(\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{} {\mathopen{}\left({{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}^{(-j)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> &= \mathopen{}\left(\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}^{(-j)} - \mathopen{}\left(\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> \\ &\quad \text{(distribute)}
> \\
> &= \hat{S}_i {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - \mathopen{}\left(\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> \\ &\quad \text{(the weighted sum without } j \text{)}
> \\
> &= \hat{S}_i {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - \hat{S}_i {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} + {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> \\ &\quad \text{(distribute)}
> \\
> &= -{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j + {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= -{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(factor out)}
> \end{aligned}
> \tag{1.48}$$
>
> Divide by the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) without $j$, and use the small share of subject $j$ in $\hat{S}_i$:
>
> $$\begin{aligned}
> {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}^{(-j)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> &= -\frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i - {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(divide)}
> \\
> &\approx -\frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(small share of the total)}
> \end{aligned}
> \tag{1.49}$$
>
> The [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) without $j$ has no term for $j$’s own failure, and it uses the risk-set covariate means without $j$ in the other terms. If $j$ fails, let $t_{i(j)}$ be that failure time. Each [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) runs over the failure times $t_i$ that meet the condition under its sum sign:
>
> $$\begin{aligned}
> \ell'^*_{(-j)}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})
> &= \sum_{i:\, (i) \ne j} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}^{(-j)}\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(partial score without } j \text{)}
> \\
> &\approx \sum_{i:\, (i) \ne j} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> + \sum_{i:\, (i) \ne j, \, t_i \le Y_j} \frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(change in the means)}
> \\
> &= \ell'^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) - \delta_j {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i(j)}}\right)\mathclose{}}
> + \sum_{i:\, (i) \ne j, \, t_i \le Y_j} \frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(the full score also has } j \text{'s own term)}
> \\
> &\approx \ell'^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) - \delta_j {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i(j)}}\right)\mathclose{}}
> + \sum_{i:\, t_i \le Y_j} \frac{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\hat{S}_i} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}
> \\ &\quad \text{(one more term with a small share)}
> \\
> &= \ell'^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j
> \\ &\quad \text{(definition of the score residual)}
> \\
> &= -\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j
> \\ &\quad \text{(} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{ solves the score equation)}
> \end{aligned}
> \tag{1.50}$$
>
> One step of [Newton’s method](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) from $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ toward the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) without $j$ is
>
> $$\begin{aligned}
> \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-j)}
> &\approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ {\mathopen{}\left(-\ell''^*_{(-j)}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1} \ell'^*_{(-j)}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})
> \\ &\quad \text{(one Newton step)}
> \\
> &\approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ {\mathopen{}\left(-\ell''^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1} \ell'^*_{(-j)}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})
> \\ &\quad \text{(the Hessian changes little)}
> \\
> &\approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- {\mathopen{}\left(-\ell''^*(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}})\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{r}}\vphantom{r}}^U_j
> \\ &\quad \text{(substitute the score without } j \text{)}
> \end{aligned}
> \tag{1.51}$$
>
> Subtract both sides from $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ to get [Equation 1.47](#eq-dfbeta-score).

> **NOTE:**
>
> **Example 1.16 (Comparing dfbeta with models that leave one patient out)**
>
> Show R code
>
> ``` downlit
> # the dfbeta that coxph() reports is the product in the theorem:
> stopifnot(
>   all.equal(
>     unname(residuals(hodg_cox2, type = "score") %*% vcov(hodg_cox2)),
>     unname(residuals(hodg_cox2, type = "dfbeta"))
>   )
> )
>
> # refit the model without one patient, for each patient in turn;
> # patient 15 is left out here and handled separately below
> leave_one_out <- function(i, fit, patients) {
>   coef(fit) - coef(update(fit, data = patients[-i, ]))
> }
> others <- setdiff(seq_len(nrow(hodg2)), 15)
> exact_change <- others |>
>   sapply(leave_one_out, fit = hodg_cox2, patients = hodg2) |>
>   t()
> approx_change <- residuals(hodg_cox2, type = "dfbeta")[others, ]
> ```
>
> Show R code
>
> ``` downlit
> wt2_dfbeta <- residuals(hodg_cox2, type = "dfbeta")[15, 4]
> wt2_dfbetas <- residuals(hodg_cox2, type = "dfbetas")[15, 4]
> wt2_coef <- unname(coef(hodg_cox2)["wt2long"])
> wt2_se <- sqrt(vcov(hodg_cox2)["wt2long", "wt2long"])
> long_wait <- subset(hodg2, wt2 == "long")
> wt2_sixteen <- c(
>   exact_change[others == 16, 4],
>   approx_change[others == 16, 4]
> )
> risk_scores <- predict(hodg_cox2, type = "risk")
> top_share <- max(risk_scores) / sum(risk_scores)
> # one step with the exact score and Hessian without patient 16:
> without_sixteen <- coxph(
>   formula(hodg_cox2),
>   data = hodg2[-16, ],
>   init = coef(hodg_cox2),
>   iter.max = 0
> )
> sixteen_score <- colSums(residuals(without_sixteen, type = "score"))
> sixteen_step <- function(covariance) -(covariance %*% sixteen_score)[4]
> wt2_steps <- c(
>   sixteen_step(vcov(hodg_cox2)),
>   sixteen_step(vcov(without_sixteen))
> )
> twelve <- c(exact_change[others == 12, 2], approx_change[others == 12, 2])
> stopifnot(
>   which.max(risk_scores) == 12,
>   hodg2$time[12] == min(hodg2$time[hodg2$delta == "dead"]),
>   sum(long_wait$delta == "dead") == 1,
>   which(hodg2$wt2 == "long" & hodg2$delta == "dead") == 15
> )
> ```
>
> In [Figure 1.21](#fig-dfbeta-refit), the [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) values of `hodg_cox2` are close to the changes that we get by refitting the model without each patient, for most patients. Two patients show why the approximation can be too small:
>
> - Without patient 16, the long-wait [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) falls by 0.39, and the dfbeta is 0.20. Removing this patient changes the [partial Hessian](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian). With the [partial score](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) recomputed without this patient, one step of [Newton’s method](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) gives a fall of 0.23 with the old Hessian and 0.40 with the new one.
> - Without patient 12, the Hodgkin’s disease coefficient falls by 0.14, and the dfbeta is 0.05. This patient was the first to fail, and has 56% of the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) then. [Theorem 1.5](#thm-dfbeta-score) needs a small share.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dfbeta_terms <- c(
> >   "Autologous graft", "Hodgkin's disease", "Karnofsky score",
> >   "Long wait", "Graft by disease"
> > )
> > data.frame(
> >   term = factor(rep(dfbeta_terms, each = length(others)), dfbeta_terms),
> >   exact = as.vector(exact_change),
> >   approx = as.vector(approx_change)
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = exact, y = approx) +
> >   ggplot2::geom_abline(colour = "grey50", linetype = "dashed") +
> >   ggplot2::geom_point() +
> >   ggplot2::facet_wrap(~term, scales = "free") +
> >   ggplot2::scale_x_continuous(n.breaks = 4) +
> >   ggplot2::labs(
> >     x = "Change in the coefficient from refitting without the patient",
> >     y = "dfbeta"
> >   )
> > ```
> >
> > [![Five panels, one per coefficient, of the dfbeta against the change in the coefficient from refitting without one patient, with the line where the two are equal. Most points are near the line. The largest changes from refitting are farther from 0 than their dfbeta, such as 0.39 against 0.2 for the long-wait coefficient.](building-cox-models_files/figure-revealjs/dfbeta-refit-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-refit-plot-1.png "Figure 1.21: dfbeta values of hodg_cox2 against the changes from refitting the model, for every patient except patient 15. The two values are equal on the dashed line.")
> >
> > Figure 1.21: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) values of `hodg_cox2` against the changes from refitting the model, for every patient except patient 15. The two values are equal on the dashed line.
>
> [Theorem 1.5](#thm-dfbeta-score) also assumes no ties, and two failures were on the same day. With ties, [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) computes the [score residuals](#def-score-residual) with Efron’s correction.
>
> Patient 15 isn’t in the figure, because the change from refitting is infinite. Only 5 patients waited more than 80 months, and patient 15 is the only one of them who died or relapsed. Without this patient, the long-wait group has no failures, and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) goes to $-\infty$. The [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) of patient 15 is only 0.48, or 0.476 / 1.051 = 0.45 [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) as a [dfbetas](../chapters/multiple-logistic-regression.llms.md#def-dfbetas). Patient 15 breaks two conditions in [Theorem 1.5](#thm-dfbeta-score): removing this patient changes the partial Hessian a lot, and one step of Newton’s method can’t land close to an infinite value.
>
> The largest dfbeta in a plot tells us which patient to look at, and refitting the model without that patient tells us how much the patient matters. Here the coefficient of long waiting time, -2.06, depends on one patient.

#### Graft type

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_dfbeta <- function(dfbeta, term) {
>   y_label <- paste("dfbeta for", term)
>   tibble(dfbeta) |>
>     mutate(obs = row_number()) |>
>     ggplot(aes(x = obs, y = dfbeta)) +
>     geom_point() +
>     geom_hline(yintercept = 0, linetype = "dashed") +
>     labs(x = "Observation index", y = y_label)
> }
>
> plot_dfbeta(hodg_dfb[, 1], "graft type")
> ```
>
> [![Points of dfbeta against observation index, with a dashed line at zero. The values run from about -0.20, at observation 1, to about 0.15.](building-cox-models_files/figure-revealjs/dfbeta-gtype-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-gtype-plot-1.png "Figure 1.22: dfbeta for graft type in hodg_cox2, by observation")
>
> Figure 1.22: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for graft type in `hodg_cox2`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

The smallest [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) in [Figure 1.22](#fig-dfbeta-gtype) is [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1.

#### Disease type

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_dfbeta()` is defined in _fig-dfbeta-gtype.qmd
> plot_dfbeta(hodg_dfb[, 2], "disease type")
> ```
>
> [![Points of dfbeta against observation index, with a dashed line at zero. Observations 1 and 16 lie near -0.3, and all others lie between about -0.13 and 0.17.](building-cox-models_files/figure-revealjs/dfbeta-dtype-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-dtype-plot-1.png "Figure 1.23: dfbeta for disease type in hodg_cox2, by observation")
>
> Figure 1.23: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for disease type in `hodg_cox2`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

The smallest two values in [Figure 1.23](#fig-dfbeta-dtype) are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1 and 16.

#### Karnofsky score

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_dfbeta()` is defined in _fig-dfbeta-gtype.qmd
> plot_dfbeta(hodg_dfb[, 3], "Karnofsky score")
> ```
>
> [![Points of dfbeta against observation index, with a dashed line at zero. Observations 1 and 18 lie just above 0.005, three more lie near 0.004, and most others lie between -0.002 and 0.](building-cox-models_files/figure-revealjs/dfbeta-score-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-score-plot-1.png "Figure 1.24: dfbeta for the Karnofsky score in hodg_cox2, by observation")
>
> Figure 1.24: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for the Karnofsky score in `hodg_cox2`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

The two highest values in [Figure 1.24](#fig-dfbeta-score) are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1 and 18. The next three are observations 17, 29, and 19. The smallest value is observation 2.

#### Waiting time (dichotomized)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_dfbeta()` is defined in _fig-dfbeta-gtype.qmd
> plot_dfbeta(hodg_dfb[, 4], "waiting time > 80 months")
> ```
>
> [![Points of dfbeta against observation index. Observation 15 is near 0.48 and observation 16 is near 0.20. All others are between -0.21 and 0.09.](building-cox-models_files/figure-revealjs/dfbeta-wt2-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-wt2-plot-1.png "Figure 1.25: dfbeta for waiting time over 80 months in hodg_cox2, by observation")
>
> Figure 1.25: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for waiting time over 80 months in `hodg_cox2`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

The two large values of dfbeta for dichotomized waiting time are observations 15 and 16. They stand out in [Figure 1.25](#fig-dfbeta-wt2). This behavior may have to do with the discretization of waiting time.

#### Interaction: graft type and disease type

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_dfbeta()` is defined in _fig-dfbeta-gtype.qmd
> plot_dfbeta(hodg_dfb[, 5], "dtype:gtype")
> ```
>
> [![Points of dfbeta against observation index, with a dashed line at zero. Observation 16 is near 0.32, observation 1 is near 0.25, and observation 35 is near -0.28.](building-cox-models_files/figure-revealjs/dfbeta-interaction-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-interaction-plot-1.png "Figure 1.26: dfbeta for the interaction of disease type and graft type in hodg_cox2, by observation")
>
> Figure 1.26: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of disease type and graft type in `hodg_cox2`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

The two largest values in [Figure 1.26](#fig-dfbeta-interaction) are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1 and 16. The smallest value is observation 35.

[Table 1.8](#tbl-obs-to-examine) lists the observations that stand out in each diagnostic.

> **NOTE:**
>
> | Diagnostic                 | Observations to Examine |
> |----------------------------|-------------------------|
> | Martingale Residuals       | 1, 29, 18               |
> | Deviance Residuals         | 1, 29                   |
> | Graft Type Influence       | 1                       |
> | Disease Type Influence     | 1, 16                   |
> | Karnofsky Score Influence  | 1, 18 (17, 29, 19)      |
> | Waiting Time Influence     | 15, 16                  |
> | Graft by Disease Influence | 1, 16, 35               |
>
> Table 1.8: [Observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) to examine, by [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) and influence.

The most important observations to examine seem to be 1, 15, 16, 18, and 29.

### 1.7.4 Examining influential observations

Show R code

``` downlit
with(hodg, summary(time[delta == 1]))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>     2.0    41.2    62.5    97.6    83.2   524.0
```

Show R code

``` downlit
with(hodg, summary(wtime))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>     5.0    16.0    24.0    37.7    55.5   171.0
```

Show R code

``` downlit
with(hodg, summary(score))
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>    20.0    60.0    80.0    76.3    90.0   100.0
```

Show R code

``` downlit
hodg_cox2
#> Call:
#> coxph(formula = Surv(time, event = delta == "dead") ~ gtype * 
#>     dtype + score + wt2, data = hodg2)
#> 
#>                                  coef exp(coef) se(coef)     z       p
#> gtypeAutologous                0.6651    1.9447   0.5943  1.12  0.2631
#> dtypeHodgkins                  2.3273   10.2505   0.7332  3.17  0.0015
#> score                         -0.0550    0.9464   0.0123 -4.46 8.2e-06
#> wt2long                       -2.0598    0.1275   1.0507 -1.96  0.0499
#> gtypeAutologous:dtypeHodgkins -2.0668    0.1266   0.9258 -2.23  0.0256
#> 
#> Likelihood ratio test=35.5  on 5 df, p=1.21e-06
#> n= 43, number of events= 26
```

Show R code

``` downlit
hodg2[c(1, 15, 16, 18, 29), ] |>
  select(gtype, dtype, time, delta, score, wtime) |>
  mutate(
    comment =
      c(
        "early death, good score, low risk",
        "high risk grp, long wait, poor score",
        "high risk grp, short wait, poor score",
        "early death, good score, med risk grp",
        "early death, good score, med risk grp"
      )
  )
```

### 1.7.5 Action Items

- Unusual points may need checking, particularly if the data are not completely cleaned. In this case, observations 15 and 16 may show some trouble with the dichotomization of waiting time, but it still may be useful.
- The two largest residuals seem to be due to unexpectedly early deaths, but unfortunately this phenomenon can occur.
- If hazards don’t look [proportional](../chapters/proportional-hazards-models.llms.md#def-pha), then we may need to use strata, between which the [base hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard) are permitted to be different. For this problem, the natural strata are the two diseases, because they could need to be managed differently anyway.
- A main point that we want to be sure of is the relative risk difference by disease type and graft type.

[Table 1.9](#tbl-hodg-cox2-lp) compares the four groups.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox2_lp <- hodg_cox2 |>
>   predict(
>     reference = "zero",
>     newdata = means |>
>       mutate(
>         wt2 = "short",
>         score = 0
>       ),
>     type = "lp"
>   )
> means |>
>   dplyr::transmute(
>     Disease = dtype,
>     Graft = gtype,
>     `Linear predictor` = hodg_cox2_lp
>   ) |>
>   knitr::kable(digits = 3, row.names = FALSE)
> ```
>
> | Disease      | Graft      | Linear predictor |
> |:-------------|:-----------|-----------------:|
> | Non-Hodgkins | Allogenic  |            0.000 |
> | Non-Hodgkins | Autologous |            0.665 |
> | Hodgkins     | Allogenic  |            2.327 |
> | Hodgkins     | Autologous |            0.926 |
>
> Table 1.9: [Linear predictors](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with dichotomized waiting time for each disease and graft type, at a short waiting time and a Karnofsky score of 0.

For non-Hodgkin’s, the allogenic graft has the smaller [estimated hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), but this result is not [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) ($p =$ 0.26). For Hodgkin’s, the autologous graft has a much smaller estimated hazard.

## 1.8 Addressing Diagnostic Issues Through Model Modification

The diagnostic tests and plots reveal two key concerns:

1.  **Non-proportionality** of the `gtype:dtype` interaction and `score`, flagged by `cox.zph` on the original model `hodg_cox1`.
2.  **Influential observations** (from the `hodg_cox2` dfbeta diagnostics): subjects 1, 15, 16, 18, and 29 have large dfbeta values for specific coefficients.

This section tries two ways to address the non-proportionality finding, and checks whether each one helps.

### 1.8.1 Checking PH for `hodg_cox2`

Let’s verify whether non-proportionality persists in `hodg_cox2` (which already dichotomized `wtime`):

Show R code

``` downlit
hodg_cox2_zph <- cox.zph(hodg_cox2)
print(hodg_cox2_zph)
#>                chisq df     p
#> gtype        0.75420  1 0.385
#> dtype        1.61479  1 0.204
#> score        3.49389  1 0.062
#> wt2          0.00638  1 0.936
#> gtype:dtype  3.56165  1 0.059
#> GLOBAL      13.01172  5 0.023
```

[Figure 1.27](#fig-zph-hodg-cox2) plots the [scaled Schoenfeld residuals](#def-scaled-schoenfeld) behind this table:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_cox2_zph)
> ```
>
> [![Five panels of scaled residuals against time, each with a smooth curve between two dashed curves. The graft type curve rises, the interaction curve falls overall, and the disease type and score curves bend. The waiting time curve is nearly flat, and one of its points lies far above the rest.](building-cox-models_files/figure-revealjs/zph-hodg-cox2-plot-1.png)](building-cox-models_files/figure-revealjs/zph-hodg-cox2-plot-1.png "Figure 1.27: Scaled Schoenfeld residuals of hodg_cox2 against time, one panel per coefficient")
>
> Figure 1.27: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) of `hodg_cox2` against time, one panel per [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

### 1.8.2 Strategy: stratify by disease type

The diagnostics suggest that the [hazard-ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) profile for disease type (and its interaction with graft type) is not constant over time. One remedy allows separate [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard) for each disease type, absorbing between-disease trajectory differences into two free baseline functions, while still estimating proportional effects of graft type, Karnofsky score, and waiting time.

> **NOTE:**
>
> **Definition 1.9 (Stratified Cox model)**
>
> A **stratified Cox model** (also called a **stratified proportional hazards model**) is a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) in which each [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) $z$ has its own [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard), ${\mathbb{h}}_{0,z}(t)$, and all strata share the same [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ [\[4, p. 308\]](#ref-klein2003survival):
>
> $${\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z) \stackrel{\text{def}}{=}{\mathbb{h}}_{0,z}(t) \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.52}$$
>
> The model puts no restriction on how the baseline hazards of different strata relate to each other.

> **NOTE:**
>
> **Example 1.17 (Lymphoma patients, stratified by disease)** We stratify the 43 lymphoma patients by disease type, $z$. The [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are graft type, Karnofsky score, and waiting time. [Table 1.10](#tbl-stratified-cox) has the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hodg_cox3 <- coxph(
> >   formula = surv ~ gtype + score + wt2 + strata(dtype),
> >   data = hodg2
> > )
> > hodg_cox3 |>
> >   broom::tidy() |>
> >   dplyr::transmute(
> >     Term = term,
> >     Coefficient = estimate,
> >     `Standard error` = std.error,
> >     `Hazard ratio` = exp(estimate),
> >     `p-value` = scales::pvalue(p.value)
> >   ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Term            | Coefficient | Standard error | Hazard ratio | p-value |
> > |:----------------|------------:|---------------:|-------------:|:--------|
> > | gtypeAutologous |       0.066 |          0.463 |        1.068 | 0.887   |
> > | score           |      -0.057 |          0.013 |        0.945 | \<0.001 |
> > | wt2long         |      -1.515 |          1.042 |        0.220 | 0.146   |
> >
> > Table 1.10: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) from a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of 43 lymphoma patients, stratified by disease.
>
> The table has no row for disease type, because its effect is in the two [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard). [Figure 1.28](#fig-stratified-cox) shows the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) that the model [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in each [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum), for patients with the same [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > diseases <- levels(hodg2$dtype)
> > hodg_same_patient <- tibble::tibble(
> >   gtype = "Allogenic",
> >   score = 90,
> >   wt2 = "short",
> >   dtype = diseases
> > )
> > hodg_strata_cuhaz <- hodg_cox3 |>
> >   basehaz(newdata = hodg_same_patient) |>
> >   dplyr::mutate(disease = diseases[as.integer(strata)])
> > hodg_strata_start <- tibble::tibble(hazard = 0, time = 0, disease = diseases)
> > hodg_strata_start |>
> >   dplyr::bind_rows(hodg_strata_cuhaz) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = time, y = hazard, colour = disease, linetype = disease) +
> >   ggplot2::geom_step() +
> >   ggplot2::labs(
> >     x = "Days since transplant",
> >     y = "Estimated cumulative hazard",
> >     colour = "Disease",
> >     linetype = "Disease"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two step curves of estimated cumulative hazard against days since transplant. The Hodgkin's curve rises faster in the first 100 days and is then flat. The non-Hodgkin's curve rises more slowly, for more than 500 days.](building-cox-models_files/figure-revealjs/stratified-cox-curves-1.png)](building-cox-models_files/figure-revealjs/stratified-cox-curves-1.png "Figure 1.28: Estimated cumulative hazard of death or relapse for each disease, from a Cox model of 43 lymphoma patients, stratified by disease. Both curves are for an allogenic graft, a Karnofsky score of 90, and a short waiting time.")
> >
> > Figure 1.28: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of death or relapse for each disease, from a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of 43 lymphoma patients, stratified by disease. Both curves are for an allogenic graft, a Karnofsky score of 90, and a short waiting time.

> **NOTE:**
>
> **Theorem 1.6 (The hazard ratio between strata is the ratio of their baseline hazards times a constant)** In a [stratified Cox model](#def-stratified-cox), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ in [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) $z$ and covariate pattern $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ in stratum $z^*$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard) times a factor that does not depend on time:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, z^*) = \frac{{\mathbb{h}}_{0,z}(t)}{{\mathbb{h}}_{0,z^*}(t)} \cdot {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.53}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, z^*)
> &= \frac{{\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z)}{{\mathbb{h}}(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, z^*)}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\ &= \frac{{\mathbb{h}}_{0,z}(t) \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\mathbb{h}}_{0,z^*}(t) \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(stratified Cox model)}
> \\ &= \frac{{\mathbb{h}}_{0,z}(t)}{{\mathbb{h}}_{0,z^*}(t)} \cdot \frac{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{{\mathbb{h}}_{0,z}(t)}{{\mathbb{h}}_{0,z^*}(t)} \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(quotient of exponentials)}
> \\ &= \frac{{\mathbb{h}}_{0,z}(t)}{{\mathbb{h}}_{0,z^*}(t)} \cdot {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(factor out the coefficients)}
> \end{aligned}
> \tag{1.54}$$

> **NOTE:**
>
> **Example 1.18 (Hazard ratio between two diseases in two periods)**
>
> Show R code
>
> ``` downlit
> period_end <- 90
> period_last <- 365
> period_labels <- c("early", "late")
> cuhaz_at <- function(day) {
>   hodg_strata_cuhaz |>
>     dplyr::filter(time <= day) |>
>     dplyr::slice_max(time, by = disease) |>
>     dplyr::select(disease, hazard)
> }
> cuhaz_last <- cuhaz_at(period_last)
> hodg_periods <- cuhaz_at(period_end) |>
>   dplyr::left_join(cuhaz_last, by = "disease") |>
>   dplyr::transmute(
>     disease = disease,
>     early = 1000 * hazard.x / period_end,
>     late = 1000 * (hazard.y - hazard.x) / (period_last - period_end)
>   ) |>
>   tidyr::pivot_longer(cols = -disease, names_to = "period", values_to = "rate")
> hodg_period_hr <- hodg_periods |>
>   tidyr::pivot_wider(names_from = disease, values_from = rate) |>
>   dplyr::mutate(hr = Hodgkins / `Non-Hodgkins`)
> hr_early <- hodg_period_hr$hr[1]
> hr_late <- hodg_period_hr$hr[2]
> hodg_period_hr
> ```
>
> We compare two patients with the same [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) and different diseases. The second factor in [Equation 1.53](#eq-stratified-cox-hr) is then 1. The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is therefore the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard).
>
> The [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) each curve in [Figure 1.28](#fig-stratified-cox) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in that [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum). [Figure 1.29](#fig-stratified-cox-hr) shows its average over two periods. In the first 90 days, the Hodgkin’s hazard is 2.1 times the non-Hodgkin’s hazard. From then to day 365, it is only 0.8 times as large.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hodg_periods |>
> >   dplyr::mutate(
> >     start = dplyr::if_else(period == "early", 0, period_end),
> >     end = dplyr::if_else(period == "early", period_end, period_last)
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = start,
> >     xend = end,
> >     y = rate,
> >     yend = rate,
> >     colour = disease,
> >     linetype = disease
> >   ) +
> >   ggplot2::geom_segment(linewidth = 1) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Days since transplant",
> >     y = "Average hazard per 1,000 days",
> >     colour = "Disease",
> >     linetype = "Disease"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two horizontal lines per period, showing the average estimated hazard. In the first 90 days the Hodgkin's line is about twice as high. After day 90 both lines are much lower and the Hodgkin's line is below.](building-cox-models_files/figure-revealjs/stratified-cox-period-plot-1.png)](building-cox-models_files/figure-revealjs/stratified-cox-period-plot-1.png "Figure 1.29: Average hazard of death or relapse before and after day 90, for each disease, estimated from a Cox model of 43 lymphoma patients, stratified by disease. Both lines are for an allogenic graft, a Karnofsky score of 90, and a short waiting time.")
> >
> > Figure 1.29: Average [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of death or relapse before and after day 90, for each disease, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of 43 lymphoma patients, stratified by disease. Both lines are for an allogenic graft, a Karnofsky score of 90, and a short waiting time.
>
> An unstratified [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with the same [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) and disease type would give one [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for both periods.

> **NOTE:**
>
> **Corollary 1.1 (Hazards are proportional within a stratum)** In a [stratified Cox model](#def-stratified-cox), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) in the same [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) does not depend on time or on the stratum. [Theorem 1.6](#thm-stratified-cox-hr) with $z^* = z$ gives:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, z) = {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.55}$$

> **NOTE:**
>
> *Proof*. The first step is [Theorem 1.6](#thm-stratified-cox-hr).
>
> $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, z : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}, z)
> &= \frac{{\mathbb{h}}_{0,z}(t)}{{\mathbb{h}}_{0,z}(t)} \cdot {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(hazard ratio between strata, with } z^* = z \text{)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(the baseline hazard divided by itself is 1)}
> \end{aligned}
> \tag{1.56}$$

> **NOTE:**
>
> **Example 1.19 (Karnofsky score in the stratified lymphoma model)**
>
> Show R code
>
> ``` downlit
> score_gap <- 10
> score_coef <- coef(hodg_cox3)[["score"]]
> score_hr <- exp(score_gap * score_coef)
> score_hr
> #> [1] 0.566166
> ```
>
> Compare two patients with the same disease, graft type, and waiting time, whose Karnofsky scores [differ by](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) 10. [Corollary 1.1](#cor-stratified-cox-within) gives the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for the higher score, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model):
>
> $$\hat{\text{ϙ}}_{{\mathbb{h}}}= {\operatorname{exp}\mathopen{}\left\{10 \cdot \mathopen{}\left(-0.0569\right)\mathclose{}\right\}\mathclose{}} \approx 0.57
> \tag{1.57}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is the same on every day, for Hodgkin’s and for non-Hodgkin’s lymphoma.

### 1.8.3 Checking the stratified model: `cox.zph`

Show R code

``` downlit
hodg_cox3_zph <- cox.zph(hodg_cox3)
print(hodg_cox3_zph)
#>        chisq df     p
#> gtype  4.921  1 0.027
#> score  1.307  1 0.253
#> wt2    0.132  1 0.717
#> GLOBAL 8.230  3 0.041
```

[Figure 1.30](#fig-zph-hodg-cox3) plots the [scaled Schoenfeld residuals](#def-scaled-schoenfeld) behind this table:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggcoxzph(hodg_cox3_zph)
> ```
>
> [![Three panels of scaled residuals against time, each with a smooth curve between two dashed curves. The graft type curve rises at late times, the score curve bends gently, and the waiting time curve is nearly flat, with one point far above the rest.](building-cox-models_files/figure-revealjs/zph-hodg-cox3-plot-1.png)](building-cox-models_files/figure-revealjs/zph-hodg-cox3-plot-1.png "Figure 1.30: Scaled Schoenfeld residuals of the stratified model hodg_cox3 against time, one panel per coefficient")
>
> Figure 1.30: [Scaled Schoenfeld residuals](#def-scaled-schoenfeld) of the stratified model `hodg_cox3` against time, one panel per [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

Stratifying by disease type does not fix the problem. [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) still rejects [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) for graft type ($p =$ 0.027) and for the whole model ($p =$ 0.041). This model also leaves out the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type with disease type, so it assumes the same graft-type [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for both diseases.

### 1.8.4 Checking the stratified model: residual diagnostics

Show R code

``` downlit
hodg3_dev <- residuals(hodg_cox3, type = "deviance")
hodg3_dfb <- residuals(hodg_cox3, type = "dfbeta")
hodg3_lp  <- predict(hodg_cox3)
```

[Figure 1.31](#fig-deviance-hodg3) shows the [deviance residuals](#def-deviance-residual), and [Figure 1.32](#fig-dfbeta-hodg3) shows the [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) values:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `plot_resid_lp()` is defined in _fig-martingale-lp.qmd
> plot_resid_lp(hodg3_lp, hodg3_dev, "Deviance residual")
> ```
>
> [![Points of deviance residuals against the linear predictor, with a dashed line at zero. Most residuals lie between -1.5 and 2.1, and one point lies near 2.8.](building-cox-models_files/figure-revealjs/deviance-hodg3-plot-1.png)](building-cox-models_files/figure-revealjs/deviance-hodg3-plot-1.png "Figure 1.31: Deviance residuals of the stratified model hodg_cox3 against its linear predictor")
>
> Figure 1.31: [Deviance residuals](#def-deviance-residual) of the stratified model `hodg_cox3` against its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> coef_names <- hodg_cox3 |>
>   coef() |>
>   names()
> colnames(hodg3_dfb) <- coef_names
>
> hodg3_dfb |>
>   as_tibble() |>
>   mutate(obs = row_number()) |>
>   tidyr::pivot_longer(
>     cols = -obs,
>     names_to = "coefficient",
>     values_to = "dfbeta"
>   ) |>
>   ggplot(aes(x = obs, y = dfbeta)) +
>   geom_point() +
>   geom_hline(yintercept = 0, linetype = "dashed") +
>   facet_wrap(~coefficient, scales = "free_y") +
>   labs(x = "Observation index", y = "dfbeta")
> ```
>
> [![Three panels of dfbeta against observation index. The graft type values lie between about -0.12 and 0.13. In the score panel, observations 1 and 18 are the largest. In the waiting time panel, observation 15 is near 0.57, and all others lie between about -0.23 and 0.16.](building-cox-models_files/figure-revealjs/dfbeta-hodg3-plot-1.png)](building-cox-models_files/figure-revealjs/dfbeta-hodg3-plot-1.png "Figure 1.32: dfbeta for each coefficient of the stratified model hodg_cox3, by observation")
>
> Figure 1.32: [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) for each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the stratified model `hodg_cox3`, by [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

Comparing the panels of [Figure 1.32](#fig-dfbeta-hodg3) with the subjects flagged earlier from the `hodg_cox2` diagnostics (1, 15, 16, 18, and 29): subjects 1 and 18 remain the most influential observations for the Karnofsky `score` coefficient, and subject 15 is still the most influential for dichotomized waiting time, so stratifying by disease type did not neutralize their leverage on the terms that remain in the model. Subject 16, by contrast, is no longer prominent: its earlier influence acted largely through the graft-by-disease-type [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction), which the stratified model leaves out.

### 1.8.5 Strategy: stratify by disease type and graft type

A second remedy gives each of the four groups its own [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard):

Show R code

``` downlit
hodg_cox4 <- coxph(
  formula = surv ~ score + wt2 + strata(dtype, gtype),
  data = hodg2
)
hodg_cox4_zph <- cox.zph(hodg_cox4)
print(hodg_cox4_zph)
#>          chisq df     p
#> score  2.93364  1 0.087
#> wt2    0.00177  1 0.966
#> GLOBAL 2.93838  2 0.230
```

### 1.8.6 Comparing models

[Table 1.11](#tbl-model-compare) compares the three models.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> list(
>   "hodg_cox2: gtype*dtype + score + wt2" = hodg_cox2_zph,
>   "hodg_cox3: gtype + score + wt2 + strata(dtype)" = hodg_cox3_zph,
>   "hodg_cox4: score + wt2 + strata(dtype, gtype)" = hodg_cox4_zph
> ) |>
>   purrr::map_dbl(\(zph) zph$table["GLOBAL", "p"]) |>
>   tibble::enframe("Model", "Global test p-value") |>
>   knitr::kable(digits = 3)
> ```
>
> | Model                                          | Global test p-value |
> |:-----------------------------------------------|--------------------:|
> | hodg_cox2: gtype\*dtype + score + wt2          |               0.023 |
> | hodg_cox3: gtype + score + wt2 + strata(dtype) |               0.041 |
> | hodg_cox4: score + wt2 + strata(dtype, gtype)  |               0.230 |
>
> Table 1.11: [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) from the global [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) in [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) for three [Cox models](../chapters/proportional-hazards-models.llms.md#def-ph-model) of 43 lymphoma patients.

We deliberately omit [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) and [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) from this comparison: the [partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) of a stratified model is computed within strata and excludes the between-stratum comparisons that `hodg_cox2`’s partial likelihood includes, so the AIC values of these models are not comparable.

In [Table 1.11](#tbl-model-compare), [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) rejects [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) for every model except `hodg_cox4`. The trade-off is that `hodg_cox4` gives no [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for disease type or graft type, because their effects are absorbed into the four [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard). It also has only 26 deaths or relapses in four strata, so [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) has little [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) to detect non-proportionality that remains.

## 1.9 Stratified survival models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Stratified Cox Models*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-18.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture13StratifiedCoxModels.pdf)) covers the stratified Cox model for the `anderson` leukemia data, where the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) fails for sex [\[1\]](#ref-rocke2021epi204).

### 1.9.1 Revisiting the leukemia dataset (`anderson`)

We will analyze remission survival times on 42 leukemia patients, half on new treatment, half on standard treatment.

This dataset is the same data as the `drug6mp` data from `KMsurv`, but with two other variables and without the pairing. This version comes from Kleinbaum and Klein [\[10\]](#ref-kleinbaum2012survival) (e.g., p281):

The code reads the copy of the data that comes with the [`rme` package](https://github.com/Morrison-Lab/rme).

Show R code

``` downlit
anderson_raw <-
  fs::path_package("rme", "extdata/anderson.dta") |>
  haven::read_dta()

anderson <-
  anderson_raw |>
  dplyr::mutate(
    status = status |>
      case_match(
        1 ~ "relapse",
        0 ~ "censored"
      ),
    sex = sex |>
      case_match(
        0 ~ "female",
        1 ~ "male"
      ) |>
      factor(levels = c("female", "male")),
    rx = rx |>
      case_match(
        0 ~ "new",
        1 ~ "standard"
      ) |>
      factor(levels = c("standard", "new")),
    surv = Surv(time = survt, event = (status == "relapse"))
  )

print(anderson)
#> # A tibble: 42 × 7
#>    survt status   sex    logwbc rx    lwbc3   surv
#>    <dbl> <chr>    <fct>   <dbl> <fct> <dbl> <Surv>
#>  1    35 censored male     1.45 new       1    35+
#>  2    34 censored male     1.47 new       1    34+
#>  3    32 censored male     2.2  new       1    32+
#>  4    32 censored male     2.53 new       2    32+
#>  5    25 censored male     1.78 new       1    25+
#>  6    23 relapse  male     2.57 new       2    23 
#>  7    22 relapse  male     2.32 new       2    22 
#>  8    20 censored male     2.01 new       1    20+
#>  9    19 censored female   2.05 new       1    19+
#> 10    17 censored female   2.16 new       1    17+
#> # ℹ 32 more rows
```

### 1.9.2 Cox semi-parametric proportional hazards model

Show R code

``` downlit
anderson_cox1 <- coxph(
  formula = surv ~ rx + sex + logwbc,
  data = anderson
)

summary(anderson_cox1)
#> Call:
#> coxph(formula = surv ~ rx + sex + logwbc, data = anderson)
#> 
#>   n= 42, number of events= 30 
#> 
#>           coef exp(coef) se(coef)     z Pr(>|z|)    
#> rxnew   -1.504     0.222    0.462 -3.26   0.0011 ** 
#> sexmale  0.315     1.370    0.455  0.69   0.4887    
#> logwbc   1.682     5.376    0.337  5.00  5.8e-07 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>         exp(coef) exp(-coef) lower .95 upper .95
#> rxnew       0.222      4.498     0.090     0.549
#> sexmale     1.370      0.730     0.562     3.338
#> logwbc      5.376      0.186     2.779    10.398
#> 
#> Concordance= 0.851  (se = 0.041 )
#> Likelihood ratio test= 47.2  on 3 df,   p=3e-10
#> Wald test            = 33.5  on 3 df,   p=2e-07
#> Score (logrank) test = 48  on 3 df,   p=2e-10
```

#### Test the proportional hazards assumption

Show R code

``` downlit
cox.zph(anderson_cox1)
#>        chisq df    p
#> rx     0.036  1 0.85
#> sex    5.420  1 0.02
#> logwbc 0.142  1 0.71
#> GLOBAL 5.879  3 0.12
```

#### Graph the K-M survival curves

> **NOTE:**
>
> Show R code
>
> ``` downlit
> anderson_km_model <- survfit(
>   formula = surv ~ sex,
>   data = anderson
> )
>
> anderson_km_model |>
>   autoplot(conf.int = FALSE) +
>   theme(legend.position = "bottom") +
>   labs(
>     x = "Time (weeks)",
>     y = "Survival probability, S(t)",
>     col = NULL
>   )
> ```
>
> [![Two step curves of survival probability against weeks. The male curve is lower until they cross at week 12, and then it levels off at 0.28 from week 23. The female curve drops to 0 at week 22.](building-cox-models_files/figure-revealjs/km-anderson-plot-1.png)](building-cox-models_files/figure-revealjs/km-anderson-plot-1.png "Figure 1.33: Kaplan-Meier estimates of the survival function in the anderson data, by sex. Plus signs mark censored patients.")
>
> Figure 1.33: [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in the `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), by sex. Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.

The [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in [Figure 1.33](#fig-km-anderson) cross, which indicates a problem in the proportionality assumption by sex.

### 1.9.3 Graph the Nelson-Aalen cumulative hazard

We can also look at the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) on a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) scale (the “cloglog” scale). The curves for the two sexes cross in [Figure 1.34](#fig-cuhaz-anderson):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> anderson_na_model <- survfit(
>   formula = surv ~ sex,
>   data = anderson,
>   type = "fleming"
> )
>
> anderson_na_model |>
>   autoplot(
>     fun = "cumhaz",
>     conf.int = FALSE
>   ) +
>   theme(legend.position = "bottom") +
>   scale_y_log10(name = "Cumulative hazard H(t) (log scale)") +
>   scale_x_log10(name = "Time (weeks, log scale)") +
>   labs(col = NULL)
> ```
>
> [![Step curves of cumulative hazard against weeks, both on log scales. The male curve is higher until week 12, and the female curve is higher after that.](building-cox-models_files/figure-revealjs/cuhaz-anderson-plot-1.png)](building-cox-models_files/figure-revealjs/cuhaz-anderson-plot-1.png "Figure 1.34: Nelson-Aalen estimates of the cumulative hazard in the anderson data, by sex, on log-spaced axes")
>
> Figure 1.34: [Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) in the `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), by sex, on [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log)-spaced axes

This violation can be handled by using [strata](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) or possibly by other model alterations.

### 1.9.4 The Stratified Cox Model

- In a [stratified Cox model](#def-stratified-cox), each stratum, defined by one or more factors, has its own [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$.
- But the coefficients for each variable not used in the strata definitions are assumed to be the same across strata.
- To check if this assumption is reasonable one can include interactions with strata and see if they are [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) (this specification may generate a warning and NA lines, but these warnings and NA lines can be ignored).
- Since the `sex` variable shows possible non-proportionality, we try stratifying on `sex`.

Show R code

``` downlit
anderson_coxph_strat <-
  coxph(
    formula = surv ~ rx + logwbc + strata(sex),
    data = anderson
  )

summary(anderson_coxph_strat)
#> Call:
#> coxph(formula = surv ~ rx + logwbc + strata(sex), data = anderson)
#> 
#>   n= 42, number of events= 30 
#> 
#>          coef exp(coef) se(coef)     z Pr(>|z|)    
#> rxnew  -0.998     0.369    0.474 -2.11    0.035 *  
#> logwbc  1.454     4.279    0.344  4.22  2.4e-05 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>        exp(coef) exp(-coef) lower .95 upper .95
#> rxnew      0.369      2.713     0.146     0.932
#> logwbc     4.279      0.234     2.180     8.398
#> 
#> Concordance= 0.812  (se = 0.059 )
#> Likelihood ratio test= 32.1  on 2 df,   p=1e-07
#> Wald test            = 22.8  on 2 df,   p=1e-05
#> Score (logrank) test = 30.8  on 2 df,   p=2e-07
```

Let’s compare this to a model fit only on the subset of males:

Show R code

``` downlit
anderson_coxph_male <-
  coxph(
    formula = surv ~ rx + logwbc,
    subset = sex == "male",
    data = anderson
  )

summary(anderson_coxph_male)
#> Call:
#> coxph(formula = surv ~ rx + logwbc, data = anderson, subset = sex == 
#>     "male")
#> 
#>   n= 20, number of events= 14 
#> 
#>          coef exp(coef) se(coef)     z Pr(>|z|)   
#> rxnew  -1.978     0.138    0.739 -2.68   0.0075 **
#> logwbc  1.743     5.713    0.536  3.25   0.0011 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>        exp(coef) exp(-coef) lower .95 upper .95
#> rxnew      0.138      7.227    0.0325     0.589
#> logwbc     5.713      0.175    1.9991    16.328
#> 
#> Concordance= 0.905  (se = 0.043 )
#> Likelihood ratio test= 29.2  on 2 df,   p=5e-07
#> Wald test            = 15.3  on 2 df,   p=5e-04
#> Score (logrank) test = 26.4  on 2 df,   p=2e-06
```

Show R code

``` downlit
anderson_coxph_female <-
  coxph(
    formula = surv ~ rx + logwbc,
    subset = sex == "female",
    data = anderson
  )

summary(anderson_coxph_female)
#> Call:
#> coxph(formula = surv ~ rx + logwbc, data = anderson, subset = sex == 
#>     "female")
#> 
#>   n= 22, number of events= 16 
#> 
#>          coef exp(coef) se(coef)     z Pr(>|z|)  
#> rxnew  -0.311     0.733    0.564 -0.55    0.581  
#> logwbc  1.206     3.341    0.503  2.40    0.017 *
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>        exp(coef) exp(-coef) lower .95 upper .95
#> rxnew      0.733      1.365     0.243      2.21
#> logwbc     3.341      0.299     1.245      8.96
#> 
#> Concordance= 0.692  (se = 0.085 )
#> Likelihood ratio test= 6.65  on 2 df,   p=0.04
#> Wald test            = 6.36  on 2 df,   p=0.04
#> Score (logrank) test = 6.74  on 2 df,   p=0.03
```

The coefficients of treatment look different. Are they statistically different?

Show R code

``` downlit
anderson_coxph_strat_intxn <-
  coxph(
    formula = surv ~ strata(sex) * (rx + logwbc),
    data = anderson
  )

anderson_coxph_strat_intxn |> summary()
#> Call:
#> coxph(formula = surv ~ strata(sex) * (rx + logwbc), data = anderson)
#> 
#>   n= 42, number of events= 30 
#> 
#>                          coef exp(coef) se(coef)     z Pr(>|z|)  
#> rxnew                  -0.311     0.733    0.564 -0.55    0.581  
#> logwbc                  1.206     3.341    0.503  2.40    0.017 *
#> strata(sex)male:rxnew  -1.667     0.189    0.930 -1.79    0.073 .
#> strata(sex)male:logwbc  0.537     1.710    0.735  0.73    0.465  
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                        exp(coef) exp(-coef) lower .95 upper .95
#> rxnew                      0.733      1.365    0.2427      2.21
#> logwbc                     3.341      0.299    1.2452      8.96
#> strata(sex)male:rxnew      0.189      5.294    0.0305      1.17
#> strata(sex)male:logwbc     1.710      0.585    0.4048      7.23
#> 
#> Concordance= 0.797  (se = 0.058 )
#> Likelihood ratio test= 35.8  on 4 df,   p=3e-07
#> Wald test            = 21.7  on 4 df,   p=2e-04
#> Score (logrank) test = 33.1  on 4 df,   p=1e-06
```

Show R code

``` downlit
anova(
  anderson_coxph_strat_intxn,
  anderson_coxph_strat
)
```

We don’t have enough evidence to tell the difference between these two models.

### 1.9.5 Conclusions

- We chose to use a stratified model because of the apparent non-proportionality of the hazard for the sex variable.
- When we fit interactions with the strata variable, we did not get an improved model (via the [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt)).
- So we use the stratifed model with coefficients that are the same across strata.

### 1.9.6 Another Modeling Approach

- We used an additive model without interactions and saw that we might need to stratify by sex.
- Instead, we could try to improve the model’s functional form - maybe the interaction of treatment and sex is real, and after fitting that we might not need separate [hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard).
- Either approach may work.

Show R code

``` downlit
anderson_coxph_intxn <-
  coxph(
    formula = surv ~ (rx + logwbc) * sex,
    data = anderson
  )

anderson_coxph_intxn |> summary()
#> Call:
#> coxph(formula = surv ~ (rx + logwbc) * sex, data = anderson)
#> 
#>   n= 42, number of events= 30 
#> 
#>                   coef exp(coef) se(coef)     z Pr(>|z|)  
#> rxnew          -0.3748    0.6874   0.5545 -0.68    0.499  
#> logwbc          1.0637    2.8971   0.4726  2.25    0.024 *
#> sexmale        -2.8052    0.0605   2.0323 -1.38    0.167  
#> rxnew:sexmale  -2.1782    0.1132   0.9109 -2.39    0.017 *
#> logwbc:sexmale  1.2303    3.4223   0.6301  1.95    0.051 .
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                exp(coef) exp(-coef) lower .95 upper .95
#> rxnew             0.6874      1.455   0.23185     2.038
#> logwbc            2.8971      0.345   1.14730     7.315
#> sexmale           0.0605     16.531   0.00113     3.248
#> rxnew:sexmale     0.1132      8.830   0.01899     0.675
#> logwbc:sexmale    3.4223      0.292   0.99539    11.766
#> 
#> Concordance= 0.861  (se = 0.036 )
#> Likelihood ratio test= 57  on 5 df,   p=5e-11
#> Wald test            = 35.6  on 5 df,   p=1e-06
#> Score (logrank) test = 57.1  on 5 df,   p=5e-11
```

Show R code

``` downlit
cox.zph(anderson_coxph_intxn)
#>            chisq df    p
#> rx         0.136  1 0.71
#> logwbc     1.652  1 0.20
#> sex        1.266  1 0.26
#> rx:sex     0.149  1 0.70
#> logwbc:sex 0.102  1 0.75
#> GLOBAL     3.747  5 0.59
```

### 1.9.7 Letting a hazard ratio change over time

A third approach keeps sex in the model, and lets its [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) change over time.

> **NOTE:**
>
> **Definition 1.10 (Covariate-by-time interaction in a Cox model)**
>
> A **covariate-by-time interaction** is a term in the [exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) of a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model). It multiplies a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), $x_j$, by a chosen function of time, $g(t)$, and by its own [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\gamma$ [\[2, Sec. 3.5.1\]](#ref-therneau2026survival):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}
> \tag{1.58}$$

> **NOTE:**
>
> **Theorem 1.7 (A covariate-by-time interaction makes the hazard ratio depend on time)** Suppose a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) has an [interaction](#def-ph-time-interaction) between the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $x_j$ and a function of time, $g(t)$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) that differ only in $x_j$, with $x_j = x^*_j + 1$. Then the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between them depends on time through $g(t)$:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\beta_j + \gamma \cdot g(t)\right\}\mathclose{}}
> \tag{1.59}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\ &= \frac{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}}{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}}
> \\ &\quad \text{(model with a time interaction)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by the baseline hazard)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t) - \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(quotient of exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \gamma \cdot (x_j - x^*_j) \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(factor out the coefficients)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\beta_j + \gamma \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(the patterns differ by 1, in the covariate } x_j \text{ only)}
> \end{aligned}
> \tag{1.60}$$

> **NOTE:**
>
> **Example 1.20 (Sex and leukemia relapse)**
>
> Show R code
>
> ``` downlit
> zph_before <- survival::cox.zph(anderson_cox1)$table
> ```
>
> For the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), `cox.zph(anderson_cox1)` flagged sex ($p = 0.02$). The remedy tried here is an [interaction](#def-ph-time-interaction) between male sex and the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of time. In [Equation 1.58](#eq-ph-time-interaction), this choice is $g(t) = {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$.
>
> The logarithm of time changes during [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), so we first split each patient’s follow-up at every relapse time. In the split data, `survt` is the end of a follow-up period, not the patient’s own relapse time:
>
> Show R code
>
> ``` downlit
> anderson_split <- anderson |>
>   dplyr::mutate(relapse = status == "relapse") |>
>   dplyr::select(survt, relapse, rx, sex, logwbc) |>
>   as.data.frame() |>
>   survival::survSplit(
>     formula = Surv(survt, relapse) ~ .,
>     cut = with(anderson, unique(survt[status == "relapse"]))
>   ) |>
>   dplyr::mutate(male_log_week = (sex == "male") * log(survt))
>
> anderson_cox_time <- survival::coxph(
>   formula = Surv(tstart, survt, relapse) ~ rx + sex + logwbc + male_log_week,
>   data = anderson_split
> )
> coef(summary(anderson_cox_time))
> #>                   coef exp(coef) se(coef)        z    Pr(>|z|)
> #> rxnew         -1.07479  0.341371 0.482308 -2.22842 2.58524e-02
> #> sexmale        4.30840 74.321821 1.963432  2.19432 2.82122e-02
> #> logwbc         1.49276  4.449371 0.342057  4.36407 1.27663e-05
> #> male_log_week -2.01041  0.133934 0.927779 -2.16690 3.02425e-02
> ```
>
> Show R code
>
> ``` downlit
> sex_coef <- unname(coef(anderson_cox_time)[c("sexmale", "male_log_week")])
> zph_after <- survival::cox.zph(anderson_cox_time)$table
> time_lrt <- 2 * as.numeric(logLik(anderson_cox_time) - logLik(anderson_cox1))
> time_lrt_p <- pchisq(time_lrt, df = 1, lower.tail = FALSE)
> ```
>
> By [Theorem 1.7](#thm-ph-time-interaction-hr), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for male versus female patients at week $t$ is
>
> $$\hat{\text{ϙ}}_{{\mathbb{h}}}(t) = {\operatorname{exp}\mathopen{}\left\{4.31 - 2.01 \cdot {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}\right\}\mathclose{}}
> \tag{1.61}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is about 18 at week 2 and 0.28 at week 16. It crosses 1 between weeks 8 and 9 ([Figure 1.35](#fig-anderson-sex-hr)). The [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is wide, because only 30 patients relapsed.
>
> Show R code
>
> ``` downlit
> sex_terms <- c("sexmale", "male_log_week")
> sex_design <- cbind(1, log(seq(1, 23, by = 0.1)))
> sex_log_hr <- drop(sex_design %*% coef(anderson_cox_time)[sex_terms])
> sex_vcov <- vcov(anderson_cox_time)[sex_terms, sex_terms]
> sex_se <- sqrt(rowSums((sex_design %*% sex_vcov) * sex_design))
> sex_hr <- data.frame(
>   week = seq(1, 23, by = 0.1),
>   hr = exp(sex_log_hr),
>   lower = exp(sex_log_hr - qnorm(0.975) * sex_se),
>   upper = exp(sex_log_hr + qnorm(0.975) * sex_se)
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(sex_hr) +
> >   ggplot2::aes(x = week, y = hr) +
> >   ggplot2::geom_ribbon(
> >     ggplot2::aes(ymin = lower, ymax = upper),
> >     alpha = 0.2
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_hline(yintercept = 1, linetype = "dashed") +
> >   ggplot2::scale_y_log10(
> >     breaks = 10^(-2:3),
> >     labels = c("0.01", "0.1", "1", "10", "100", "1000")
> >   ) +
> >   ggplot2::labs(
> >     x = "Weeks since remission",
> >     y = "Relapse hazard ratio, male vs. female"
> >   )
> > ```
> >
> > [![Estimated hazard ratio, on a log scale, against weeks since remission. The curve falls from about 74 at week 1, crosses 1 between weeks 8 and 9, and ends near 0.14 at week 23, inside a wide confidence band.](building-cox-models_files/figure-revealjs/anderson-sex-hr-plot-1.png)](building-cox-models_files/figure-revealjs/anderson-sex-hr-plot-1.png "Figure 1.35: Estimated relapse hazard ratio for male versus female leukemia patients by week since remission. The band shows pointwise 95% confidence intervals. The model adjusts for treatment and for logwbc, the logarithm of the white blood cell measurement.")
> >
> > Figure 1.35: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) relapse [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for male versus female leukemia patients by week since remission. The band shows pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The model adjusts for treatment and for `logwbc`, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the white blood cell measurement.
>
> [Table 1.12](#tbl-anderson-zph) repeats the [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) check for both models. After the change, the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for sex is 0.73. The new model also fits better: the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) for the added term is 6.3 ($p = 0.01$).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > zph_rows <- c("rx", "sex", "logwbc", "male_log_week", "GLOBAL")
> > data.frame(
> >   Term = c("Treatment", "Sex", "Log WBC", "Male x log(week)", "All terms"),
> >   Before = unname(zph_before[match(zph_rows, rownames(zph_before)), "p"]),
> >   After = unname(zph_after[zph_rows, "p"])
> > ) |>
> >   knitr::kable(digits = 2, row.names = FALSE)
> > ```
> >
> > | Term             | Before | After |
> > |:-----------------|-------:|------:|
> > | Treatment        |   0.85 |  0.48 |
> > | Sex              |   0.02 |  0.73 |
> > | Log WBC          |   0.71 |  0.72 |
> > | Male x log(week) |     NA |  0.26 |
> > | All terms        |   0.12 |  0.47 |
> >
> > Table 1.12: [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) from [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) for the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), before and after adding the [interaction](#def-ph-time-interaction) between sex and time. Small p-values suggest nonproportional [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard).

> **NOTE:**
>
> *Remark 1.5* (Choosing the function of time). In a [covariate-by-time interaction](#def-ph-time-interaction), the analyst chooses the function of time, $g(t)$, and the choice is arbitrary [\[2, Sec. 3.5.1\]](#ref-therneau2026survival). Examples are $t$, ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$, and an [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for times after a cutoff. Unlike [stratification](#the-stratified-cox-model), an [interaction](#def-ph-time-interaction) with time still gives an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

## 1.10 Time-varying covariates

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Time-Dependent Covariates and Multiple Events*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-18.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture14TimeDepVars.pdf)) covers time-dependent covariates in the `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with the counting-process formulation, and recurrent events in the bladder cancer data with robust variance estimates [\[1\]](#ref-rocke2021epi204).

(adapted from Klein and Moeschberger [\[4\]](#ref-klein2003survival), §9.2)

### 1.10.1 Motivating example: back to the leukemia dataset

``` downlit
# load the data:
data(bmt, package = "KMsurv")
bmt |>
  as_tibble() |>
  print(n = 5)
#> # A tibble: 137 × 22
#>   group    t1    t2    d1    d2    d3    ta    da    tc    dc    tp    dp    z1
#>   <int> <int> <int> <int> <int> <int> <int> <int> <int> <int> <int> <int> <int>
#> 1     1  2081  2081     0     0     0    67     1   121     1    13     1    26
#> 2     1  1602  1602     0     0     0  1602     0   139     1    18     1    21
#> 3     1  1496  1496     0     0     0  1496     0   307     1    12     1    26
#> 4     1  1462  1462     0     0     0    70     1    95     1    13     1    17
#> 5     1  1433  1433     0     0     0  1433     0   236     1    12     1    32
#> # ℹ 132 more rows
#> # ℹ 9 more variables: z2 <int>, z3 <int>, z4 <int>, z5 <int>, z6 <int>,
#> #   z7 <int>, z8 <int>, z9 <int>, z10 <int>
```

This dataset comes from the Copelan et al. [\[11\]](#ref-copelan1991treatment) study of allogenic bone marrow transplant therapy for acute myeloid leukemia (AML) and acute lymphoblastic leukemia (ALL).

#### Outcomes (endpoints)

- The main endpoint is disease-free survival (`t2` and `d3`) for the three risk groups, “ALL”, “AML Low Risk”, and “AML High Risk”.

#### Possible intermediate events

- graft vs. host disease (**GVHD**), in which [the transplanted cells attack the patient’s healthy tissues](https://www.cancer.gov/publications/dictionaries/cancer-terms/def/graft-versus-host-disease) (bad)
- acute (**AGVHD**)
- chronic (**CGVHD**)
- platelet recovery, a return of platelet count to normal levels (good)

One or the other, both in either order, or neither may occur.

#### Covariates

- We are interested in possibly using the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) `z1`-`z10` to adjust for other factors.

> **NOTE:**
>
> **Definition 1.11 (Time-dependent covariate, time-varying covariate)**
>
> A **time-dependent covariate** (also called a **time-varying covariate**, or **TDC**) is a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) whose value can change during a person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) [\[4, p. 296\]](#ref-klein2003survival), [\[12\]](#ref-wikipedia_time-varying_covariate). We [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its value at time $t$ by $x(t)$.

> **NOTE:**
>
> **Example 1.21 (Three time-dependent covariates of one transplant patient)**
>
> Show R code
>
> ``` downlit
> tdc_patient <- bmt |>
>   dplyr::slice(1) |>
>   dplyr::select(tp, ta, tc)
> tdc_patient
> ```
>
> The first patient’s platelets recovered on day 13. The patient’s platelet recovery [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is then a [time-dependent covariate](#def-time-dependent-covariate):
>
> $$x(t) = {\mathbb{1}\mathopen{}\left(t > 13\right)\mathclose{}}
> \tag{1.62}$$
>
> Acute GVHD started on day 67 and chronic GVHD on day 121. [Figure 1.36](#fig-time-dependent-covariate) shows all three indicators.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tdc_last_day <- 200
> > tdc_names <- c(
> >   tp = "Platelet recovery",
> >   ta = "Acute GVHD",
> >   tc = "Chronic GVHD"
> > )
> > tdc_steps <- tdc_patient |>
> >   tidyr::pivot_longer(
> >     cols = dplyr::everything(),
> >     names_to = "event",
> >     values_to = "start"
> >   ) |>
> >   tidyr::expand_grid(day = 0:tdc_last_day) |>
> >   dplyr::mutate(
> >     value = dplyr::if_else(day > start, "1", "0"),
> >     event = factor(tdc_names[event], levels = tdc_names)
> >   )
> > ggplot2::ggplot(tdc_steps) +
> >   ggplot2::aes(x = day, y = value, group = event) +
> >   ggplot2::geom_step() +
> >   ggplot2::facet_wrap(facets = "event", ncol = 1) +
> >   ggplot2::labs(x = "Days since transplant", y = "Value of the indicator")
> > ```
> >
> > [![Three step curves against days since transplant, one panel each. Each is 0 at first and jumps once to 1: platelet recovery first, then acute GVHD, then chronic GVHD.](building-cox-models_files/figure-revealjs/tdc-patient-plot-1.png)](building-cox-models_files/figure-revealjs/tdc-patient-plot-1.png "Figure 1.36: Three time-dependent covariates of one bone marrow transplant patient, in the first 200 days after the transplant. Each indicator is 0 until its condition starts and 1 afterward.")
> >
> > Figure 1.36: Three [time-dependent covariates](#def-time-dependent-covariate) of one bone marrow transplant patient, in the first 200 days after the transplant. Each [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is 0 until its condition starts and 1 afterward.
>
> The patient’s age at transplant is not time-dependent: it is one number, measured once.

- In addition, the [time-varying covariates](#def-time-dependent-covariate) for acute GVHD, chronic GVHD, and platelet recovery may be useful.

#### Preprocessing

We reformat the data before analysis:

Show R code

``` downlit
# reformat the data:
bmt1 <-
  bmt |>
  as_tibble() |>
  mutate(
    # `id` will be used to connect multiple records for the same individual:
    id = dplyr::row_number(),

    group = group |>
      case_match(
        1 ~ "ALL",
        2 ~ "Low Risk AML",
        3 ~ "High Risk AML"
      ) |>
      factor(levels = c("ALL", "Low Risk AML", "High Risk AML")),
    `patient age` = z1,
    `donor age` = z2,
    `patient sex` = z3 |>
      case_match(
        0 ~ "Female",
        1 ~ "Male"
      ),
    `donor sex` = z4 |>
      case_match(
        0 ~ "Female",
        1 ~ "Male"
      ),
    `Patient CMV Status` = z5 |>
      case_match(
        0 ~ "CMV Negative",
        1 ~ "CMV Positive"
      ),
    `Donor CMV Status` = z6 |>
      case_match(
        0 ~ "CMV Negative",
        1 ~ "CMV Positive"
      ),
    `Waiting Time to Transplant` = z7,
    FAB = z8 |>
      case_match(
        1 ~ "Grade 4 Or 5 (AML only)",
        0 ~ "Other"
      ) |>
      factor() |>
      relevel(ref = "Other"),
    hospital = z9 |> # `z9` is hospital
      case_match(
        1 ~ "Ohio State University",
        2 ~ "Alfred",
        3 ~ "St. Vincent",
        4 ~ "Hahnemann"
      ) |>
      factor() |>
      relevel(ref = "Ohio State University"),
    MTX = (z10 == 1) # a prophylatic treatment for GVHD
  ) |>
  select(-(z1:z10)) # don't need these anymore

bmt1 |>
  select(group, id:MTX) |>
  print(n = 10)
#> # A tibble: 137 × 12
#>    group    id `patient age` `donor age` `patient sex` `donor sex`
#>    <fct> <int>         <int>       <int> <chr>         <chr>      
#>  1 ALL       1            26          33 Male          Female     
#>  2 ALL       2            21          37 Male          Male       
#>  3 ALL       3            26          35 Male          Male       
#>  4 ALL       4            17          21 Female        Male       
#>  5 ALL       5            32          36 Male          Male       
#>  6 ALL       6            22          31 Male          Male       
#>  7 ALL       7            20          17 Male          Female     
#>  8 ALL       8            22          24 Male          Female     
#>  9 ALL       9            18          21 Female        Male       
#> 10 ALL      10            24          40 Male          Male       
#> # ℹ 127 more rows
#> # ℹ 6 more variables: `Patient CMV Status` <chr>, `Donor CMV Status` <chr>,
#> #   `Waiting Time to Transplant` <int>, FAB <fct>, hospital <fct>, MTX <lgl>
```

### 1.10.2 Time-Dependent Covariates

- For variables like age that change in a linear manner with time, we can just use the value at the start.
- But it may be plausible that when and if GVHD occurs, the risk of relapse or death increases, and when and if platelet recovery occurs, the risk decreases.

### 1.10.3 Analysis in R

- We form a variable `precovery` which is = 0 before platelet recovery and is = 1 after platelet recovery, if it occurs.
- For each subject where platelet recovery occurs, we set up multiple records (lines in the data frame). For example, one goes from t = 0 to the time of platelet recovery, and one goes from that time to relapse, death, or the end of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up).
- We do the same for acute GVHD and chronic GVHD.
- For each record, the covariates are constant.

Show R code

``` downlit
bmt2 <- bmt1 |>
  # set up new long-format data set:
  tmerge(bmt1, id = id, tstop = t2) |>
  # the following three steps can be in any order,
  # and will still produce the same result:
  # add aghvd as tdc:
  tmerge(bmt1, id = id, agvhd = tdc(ta)) |>
  # add cghvd as tdc:
  tmerge(bmt1, id = id, cgvhd = tdc(tc)) |>
  # add platelet recovery as tdc:
  tmerge(bmt1, id = id, precovery = tdc(tp))

bmt2 <- bmt2 |>
  as_tibble() |>
  mutate(status = as.numeric((tstop == t2) & d3))
# status only = 1 if at end of t2 and not censored
```

Let’s see how we’ve rearranged the first row of the data:

Show R code

``` downlit
bmt1 |>
  dplyr::filter(id == 1) |>
  dplyr::select(id, t1, d1, t2, d2, d3, ta, da, tc, dc, tp, dp)
```

The event times for this individual are:

- `t` = 0 time of transplant
- `tp` = 13 platelet recovery
- `ta` = 67 acute GVHD onset
- `tc` = 121 chronic GVHD onset
- `t2` = 2081 end of study, patient not relapsed or dead

After converting the data to long-format, we have:

Show R code

``` downlit
bmt2 |>
  select(
    id,
    tstart,
    tstop,
    agvhd,
    cgvhd,
    precovery,
    status
  ) |>
  dplyr::filter(id == 1)
```

Note that `status` could have been `1` on the last row, indicating that relapse or death occurred; since it is false, the participant must have exited the study without experiencing relapse or death (i.e., they were [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor)).

### 1.10.4 Event sequences

Let:

- A = acute GVHD
- C = chronic GVHD
- P = platelet recovery

Each of the eight possible combinations of A or not-A, with C or not-C, with P or not-P occurs in this data set.

- A always occurs before C, and P always occurs before C, if both occur.

> **NOTE:**
>
> **Example 1.22 (Orders of the three transplant events)**
>
> A patient can have none, one, two, or all three of acute GVHD (A), chronic GVHD (C), and platelet recovery (P). Each one happens at most once, so a patient’s order is a $k$-permutation of the three letters, where $k$ is how many of them the patient has. [Theorem 4 in Counting (Mathematics for Computational Sciences)](https://morrison-lab.github.io/mcs/chapters/counting.html#thm-permutations-count) gives the [number](https://morrison-lab.github.io/sds/data.html#def-count) of orders for each $k$, and their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the number of possible orders:
>
> $$\begin{aligned}
> \sum_{k=0}^{3} \frac{3!}{\mathopen{}\left(3 - k\right)\mathclose{}!} % <!-- check-macro-expansions: allow: a count minus a count, not a deviation -->
> &= \frac{3!}{3!} + \frac{3!}{2!} + \frac{3!}{1!} + \frac{3!}{0!}
> && \text{(write out the sum)}
> \\ &= 1 + 3 + 6 + 6
> && \text{(evaluate each term)}
> \\ &= 16
> && \text{(add)}
> \end{aligned}
> \tag{1.63}$$
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data(bmt, package = "KMsurv")
> > bmt_order_names <- c(
> >   "None", "A", "C", "P",
> >   "AC", "AP", "CA", "CP", "PA", "PC",
> >   "ACP", "APC", "CAP", "CPA", "PAC", "PCA"
> > )
> > bmt_event_times <- bmt |>
> >   dplyr::mutate(
> >     id = dplyr::row_number(),
> >     A = dplyr::if_else(da == 1, ta, NA),
> >     C = dplyr::if_else(dc == 1, tc, NA),
> >     P = dplyr::if_else(dp == 1, tp, NA)
> >   ) |>
> >   tidyr::pivot_longer(cols = "A":"P", names_to = "event", values_to = "day") |>
> >   dplyr::arrange(id, day)
> > # No patient has two of the events on the same day.
> > bmt_same_day <- bmt_event_times |>
> >   tidyr::drop_na(day) |>
> >   dplyr::count(id, day) |>
> >   dplyr::filter(n > 1)
> > stopifnot(nrow(bmt_same_day) == 0)
> > bmt_orders <- bmt_event_times |>
> >   dplyr::summarize(
> >     order = stringr::str_flatten(event[!is.na(day)]),
> >     .by = id
> >   ) |>
> >   dplyr::mutate(
> >     order = dplyr::if_else(order == "", "None", order),
> >     order = factor(order, levels = bmt_order_names)
> >   ) |>
> >   dplyr::count(order, .drop = FALSE)
> > stopifnot(sum(bmt_orders$n) == nrow(bmt))
> > bmt_orders_seen <- sum(bmt_orders$n > 0)
> > bmt_orders_unseen <- sum(bmt_orders$n == 0)
> > bmt_orders |>
> >   dplyr::rename(`Order of the events` = order, `Number of patients` = n) |>
> >   knitr::kable()
> > ```
> >
> > | Order of the events | Number of patients |
> > |:--------------------|-------------------:|
> > | None                |                 12 |
> > | A                   |                  2 |
> > | C                   |                  1 |
> > | P                   |                 52 |
> > | AC                  |                  2 |
> > | AP                  |                  2 |
> > | CA                  |                  0 |
> > | CP                  |                  0 |
> > | PA                  |                  8 |
> > | PC                  |                 46 |
> > | ACP                 |                  0 |
> > | APC                 |                  1 |
> > | CAP                 |                  0 |
> > | CPA                 |                  0 |
> > | PAC                 |                 11 |
> > | PCA                 |                  0 |
> >
> > Table 1.13: [Numbers](https://morrison-lab.github.io/sds/data.html#def-count) of bone marrow transplant patients with each possible order of acute GVHD (A), chronic GVHD (C), and platelet recovery (P).
>
> [Table 1.13](#tbl-bmt-event-orders) shows that 10 of the 16 possible orders appear in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). In the other 6, chronic GVHD comes before acute GVHD or before platelet recovery.

The long-format records have this structure:

- Different subjects could have 1, 2, 3, or 4 intervals, depending on which of acute GVHD, chronic GVHD, and/or platelet recovery occurred.
- The final interval for any subject has `status` = 1 if the subject relapsed or died at that time; otherwise `status` = 0.
- Any earlier intervals have `status` = 0.
- Even though there might be multiple lines per ID in the dataset, there is never more than one event, so no alterations need be made in the estimation procedures or in the interpretation of the output.
- The function `tmerge` in the `survival` package eases the process of constructing the new long-format dataset.

### 1.10.5 Model with Time-Fixed Covariates

Show R code

``` downlit
bmt1 <-
  bmt1 |>
  mutate(surv = Surv(t2, d3))

bmt_coxph_TF <- coxph(
  formula = surv ~ group + `patient age` * `donor age` + FAB,
  data = bmt1
)
summary(bmt_coxph_TF)
#> Call:
#> coxph(formula = surv ~ group + `patient age` * `donor age` + 
#>     FAB, data = bmt1)
#> 
#>   n= 137, number of events= 83 
#> 
#>                                 coef exp(coef)  se(coef)     z Pr(>|z|)    
#> groupLow Risk AML          -1.090648  0.335999  0.354279 -3.08  0.00208 ** 
#> groupHigh Risk AML         -0.403905  0.667707  0.362777 -1.11  0.26555    
#> `patient age`              -0.081639  0.921605  0.036107 -2.26  0.02376 *  
#> `donor age`                -0.084587  0.918892  0.030097 -2.81  0.00495 ** 
#> FABGrade 4 Or 5 (AML only)  0.837416  2.310388  0.278464  3.01  0.00264 ** 
#> `patient age`:`donor age`   0.003159  1.003164  0.000951  3.32  0.00089 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                            exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML              0.336      2.976     0.168     0.673
#> groupHigh Risk AML             0.668      1.498     0.328     1.360
#> `patient age`                  0.922      1.085     0.859     0.989
#> `donor age`                    0.919      1.088     0.866     0.975
#> FABGrade 4 Or 5 (AML only)     2.310      0.433     1.339     3.988
#> `patient age`:`donor age`      1.003      0.997     1.001     1.005
#> 
#> Concordance= 0.665  (se = 0.033 )
#> Likelihood ratio test= 32.8  on 6 df,   p=1e-05
#> Wald test            = 33  on 6 df,   p=1e-05
#> Score (logrank) test = 35.8  on 6 df,   p=3e-06
drop1(bmt_coxph_TF, test = "Chisq")
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bmt1$mres <-
>   bmt_coxph_TF |>
>   update(. ~ . - `donor age`) |>
>   residuals(type = "martingale")
>
> # `plot_martingale()` is defined in _fig-martingale-score.qmd
> plot_martingale(bmt1, `donor age`, "Donor age (years)")
> ```
>
> [![Points of martingale residuals against donor age, with a straight line and a loess curve. The line is nearly flat. The loess curve is U-shaped: it falls from about 0.7 at age 2 to about -0.2 at age 36, then rises to about 1 at age 56.](building-cox-models_files/figure-revealjs/martingale-donor-age-plot-1.png)](building-cox-models_files/figure-revealjs/martingale-donor-age-plot-1.png "Figure 1.37: Martingale residuals of the model without the main effect of donor age, against donor age")
>
> Figure 1.37: [Martingale residuals](#def-martingale-residual) of the model without the main effect of donor age, against donor age

Judging by [Figure 1.37](#fig-martingale-donor-age), a more complex functional form for `donor age` seems warranted. Finding one is left as an exercise for the reader.

Now we will add the time-varying covariates:

Show R code

``` downlit
# add counting process formulation of Surv():
bmt2 <-
  bmt2 |>
  mutate(
    surv = Surv(
      time = tstart,
      time2 = tstop,
      event = status,
      type = "counting"
    )
  )
```

Let’s see how the data looks for patient 15:

Show R code

``` downlit
bmt1 |>
  dplyr::filter(id == 15) |>
  dplyr::select(tp, dp, tc, dc, ta, da, FAB, surv, t1, d1, t2, d2, d3)
```

Show R code

``` downlit
bmt2 |>
  dplyr::filter(id == 15) |>
  dplyr::select(id, agvhd, cgvhd, precovery, surv)
```

### 1.10.6 Model with Time-Dependent Covariates

> **NOTE:**
>
> **Definition 1.12 (Cox model with time-dependent covariates)**
>
> A [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with one or more [time-dependent covariates](#def-time-dependent-covariate) is called a **Cox model with time-dependent covariates**. Its [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at time $t$ depends on the values of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) at that time, $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t)$ [\[4, p. 296\]](#ref-klein2003survival):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t)\right)\mathclose{}} \stackrel{\text{def}}{=}{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.64}$$
>
> The [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, do not change over time.

> **NOTE:**
>
> **Example 1.23 (Hazard of relapse or death before and after platelet recovery)**
>
> Suppose platelet recovery, $x(t)$, is the only [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) in a [Cox model with time-dependent covariates](#def-cox-time-dependent). A patient whose platelets recover on day 13 has two forms of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid x(t)\right)\mathclose{}} =
> \begin{cases}
> {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}, & t \le 13 \\
> {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}}, & t > 13
> \end{cases}
> \tag{1.65}$$
>
> The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is multiplied by ${\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}}$ after the day of recovery.

Show R code

``` downlit
bmt_coxph_TV <- coxph(
  formula = surv ~
    group + `patient age` * `donor age` + FAB + agvhd + cgvhd + precovery,
  data = bmt2
)

summary(bmt_coxph_TV)
#> Call:
#> coxph(formula = surv ~ group + `patient age` * `donor age` + 
#>     FAB + agvhd + cgvhd + precovery, data = bmt2)
#> 
#>   n= 341, number of events= 83 
#> 
#>                                 coef exp(coef)  se(coef)     z Pr(>|z|)   
#> groupLow Risk AML          -1.038514  0.353980  0.358220 -2.90   0.0037 **
#> groupHigh Risk AML         -0.380481  0.683533  0.374867 -1.01   0.3101   
#> `patient age`              -0.073351  0.929275  0.035956 -2.04   0.0413 * 
#> `donor age`                -0.076406  0.926440  0.030196 -2.53   0.0114 * 
#> FABGrade 4 Or 5 (AML only)  0.805700  2.238263  0.284273  2.83   0.0046 **
#> agvhd                       0.150565  1.162491  0.306848  0.49   0.6237   
#> cgvhd                      -0.116136  0.890354  0.289046 -0.40   0.6878   
#> precovery                  -0.941123  0.390190  0.347861 -2.71   0.0068 **
#> `patient age`:`donor age`   0.002895  1.002899  0.000944  3.07   0.0022 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                            exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML              0.354      2.825     0.175     0.714
#> groupHigh Risk AML             0.684      1.463     0.328     1.425
#> `patient age`                  0.929      1.076     0.866     0.997
#> `donor age`                    0.926      1.079     0.873     0.983
#> FABGrade 4 Or 5 (AML only)     2.238      0.447     1.282     3.907
#> agvhd                          1.162      0.860     0.637     2.121
#> cgvhd                          0.890      1.123     0.505     1.569
#> precovery                      0.390      2.563     0.197     0.772
#> `patient age`:`donor age`      1.003      0.997     1.001     1.005
#> 
#> Concordance= 0.702  (se = 0.028 )
#> Likelihood ratio test= 40.3  on 9 df,   p=7e-06
#> Wald test            = 42.4  on 9 df,   p=3e-06
#> Score (logrank) test = 47.2  on 9 df,   p=4e-07
```

Platelet recovery is highly [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant).

Neither acute GVHD (`agvhd`) nor chronic GVHD (`cgvhd`) has a statistically significant effect here, nor are they significant in models with the other one removed.

Show R code

``` downlit
update(bmt_coxph_TV, . ~ . - agvhd) |> summary()
#> Call:
#> coxph(formula = surv ~ group + `patient age` + `donor age` + 
#>     FAB + cgvhd + precovery + `patient age`:`donor age`, data = bmt2)
#> 
#>   n= 341, number of events= 83 
#> 
#>                                 coef exp(coef)  se(coef)     z Pr(>|z|)   
#> groupLow Risk AML          -1.049870  0.349983  0.356727 -2.94   0.0032 **
#> groupHigh Risk AML         -0.417049  0.658988  0.365348 -1.14   0.2537   
#> `patient age`              -0.070749  0.931696  0.035477 -1.99   0.0461 * 
#> `donor age`                -0.075693  0.927101  0.030075 -2.52   0.0118 * 
#> FABGrade 4 Or 5 (AML only)  0.807035  2.241253  0.283437  2.85   0.0044 **
#> cgvhd                      -0.095393  0.909015  0.285979 -0.33   0.7387   
#> precovery                  -0.983653  0.373942  0.338170 -2.91   0.0036 **
#> `patient age`:`donor age`   0.002859  1.002863  0.000936  3.05   0.0023 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                            exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML              0.350      2.857     0.174     0.704
#> groupHigh Risk AML             0.659      1.517     0.322     1.349
#> `patient age`                  0.932      1.073     0.869     0.999
#> `donor age`                    0.927      1.079     0.874     0.983
#> FABGrade 4 Or 5 (AML only)     2.241      0.446     1.286     3.906
#> cgvhd                          0.909      1.100     0.519     1.592
#> precovery                      0.374      2.674     0.193     0.726
#> `patient age`:`donor age`      1.003      0.997     1.001     1.005
#> 
#> Concordance= 0.701  (se = 0.027 )
#> Likelihood ratio test= 40  on 8 df,   p=3e-06
#> Wald test            = 42.4  on 8 df,   p=1e-06
#> Score (logrank) test = 47.2  on 8 df,   p=1e-07
update(bmt_coxph_TV, . ~ . - cgvhd) |> summary()
#> Call:
#> coxph(formula = surv ~ group + `patient age` + `donor age` + 
#>     FAB + agvhd + precovery + `patient age`:`donor age`, data = bmt2)
#> 
#>   n= 341, number of events= 83 
#> 
#>                                 coef exp(coef)  se(coef)     z Pr(>|z|)   
#> groupLow Risk AML          -1.019638  0.360725  0.355311 -2.87   0.0041 **
#> groupHigh Risk AML         -0.381356  0.682935  0.374568 -1.02   0.3086   
#> `patient age`              -0.073189  0.929426  0.035890 -2.04   0.0414 * 
#> `donor age`                -0.076753  0.926118  0.030121 -2.55   0.0108 * 
#> FABGrade 4 Or 5 (AML only)  0.811716  2.251769  0.284012  2.86   0.0043 **
#> agvhd                       0.131621  1.140676  0.302623  0.43   0.6636   
#> precovery                  -0.946697  0.388021  0.347265 -2.73   0.0064 **
#> `patient age`:`donor age`   0.002904  1.002908  0.000943  3.08   0.0021 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                            exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML              0.361      2.772     0.180     0.724
#> groupHigh Risk AML             0.683      1.464     0.328     1.423
#> `patient age`                  0.929      1.076     0.866     0.997
#> `donor age`                    0.926      1.080     0.873     0.982
#> FABGrade 4 Or 5 (AML only)     2.252      0.444     1.291     3.929
#> agvhd                          1.141      0.877     0.630     2.064
#> precovery                      0.388      2.577     0.196     0.766
#> `patient age`:`donor age`      1.003      0.997     1.001     1.005
#> 
#> Concordance= 0.701  (se = 0.027 )
#> Likelihood ratio test= 40.1  on 8 df,   p=3e-06
#> Wald test            = 42.1  on 8 df,   p=1e-06
#> Score (logrank) test = 47.1  on 8 df,   p=1e-07
```

Let’s drop them both:

Show R code

``` downlit
bmt_coxph_TV2 <- update(bmt_coxph_TV, . ~ . - agvhd - cgvhd)
bmt_coxph_TV2 |> summary()
#> Call:
#> coxph(formula = surv ~ group + `patient age` + `donor age` + 
#>     FAB + precovery + `patient age`:`donor age`, data = bmt2)
#> 
#>   n= 341, number of events= 83 
#> 
#>                                 coef exp(coef)  se(coef)     z Pr(>|z|)   
#> groupLow Risk AML          -1.032520  0.356108  0.353202 -2.92   0.0035 **
#> groupHigh Risk AML         -0.413888  0.661075  0.365209 -1.13   0.2571   
#> `patient age`              -0.070965  0.931495  0.035453 -2.00   0.0453 * 
#> `donor age`                -0.076052  0.926768  0.030007 -2.53   0.0113 * 
#> FABGrade 4 Or 5 (AML only)  0.811926  2.252242  0.283231  2.87   0.0041 **
#> precovery                  -0.983505  0.373998  0.337997 -2.91   0.0036 **
#> `patient age`:`donor age`   0.002872  1.002876  0.000936  3.07   0.0021 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                            exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML              0.356      2.808     0.178     0.712
#> groupHigh Risk AML             0.661      1.513     0.323     1.352
#> `patient age`                  0.931      1.074     0.869     0.999
#> `donor age`                    0.927      1.079     0.874     0.983
#> FABGrade 4 Or 5 (AML only)     2.252      0.444     1.293     3.924
#> precovery                      0.374      2.674     0.193     0.725
#> `patient age`:`donor age`      1.003      0.997     1.001     1.005
#> 
#> Concordance= 0.7  (se = 0.027 )
#> Likelihood ratio test= 39.9  on 7 df,   p=1e-06
#> Wald test            = 42.2  on 7 df,   p=5e-07
#> Score (logrank) test = 47.1  on 7 df,   p=5e-08
```

> **NOTE:**
>
> **Theorem 1.8 (The hazard ratio depends on the covariate values at that time)** In a [Cox model with time-dependent covariates](#def-cox-time-dependent), two people with [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) values $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t)$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t)$ at time $t$ have a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) that depends on time only through those values:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t) : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t)) = {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t) - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t)\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.66}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t) : \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t))
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t)\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t)\right)\mathclose{}}}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\ &= \frac{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(Cox model with time-dependent covariates)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by the baseline hazard)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t))}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(quotient of exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}(t) - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}(t)\right)\mathclose{}}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(factor out the coefficients)}
> \end{aligned}
> \tag{1.67}$$

> **NOTE:**
>
> **Example 1.24 (Hazard ratio before and after platelet recovery)**
>
> Show R code
>
> ``` downlit
> recovery_hr <- bmt_coxph_TV2 |>
>   broom::tidy(exponentiate = TRUE, conf.int = TRUE) |>
>   dplyr::filter(term == "precovery") |>
>   dplyr::select(estimate, conf.low, conf.high)
> recovery_hr
> ```
>
> Compare the first patient, whose platelets recovered on day 13, with a patient whose platelets have not recovered and whose other [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are the same. The two patients have the same [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) values until day 13, so [Theorem 1.8](#thm-cox-time-dependent-hr) gives a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of 1. After that day, the values [differ](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) only in platelet recovery. In the final model, the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) after recovery is 0.37 (95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) 0.19 to 0.73). [Figure 1.38](#fig-cox-time-dependent-hr) shows both periods.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > recovery_day <- tdc_patient$tp
> > recovery_steps <- tibble::tribble(
> >   ~start, ~end, ~hr,
> >   0, recovery_day, 1,
> >   recovery_day, 100, recovery_hr$estimate
> > )
> > ggplot2::ggplot(recovery_steps) +
> >   ggplot2::annotate(
> >     "rect",
> >     xmin = recovery_day,
> >     xmax = 100,
> >     ymin = recovery_hr$conf.low,
> >     ymax = recovery_hr$conf.high,
> >     alpha = 0.2
> >   ) +
> >   ggplot2::aes(x = start, xend = end, y = hr, yend = hr) +
> >   ggplot2::geom_segment(linewidth = 1) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Days since transplant",
> >     y = "Hazard ratio, recovered vs. not recovered"
> >   )
> > ```
> >
> > [![A step curve of the hazard ratio against days since transplant. It is 1 until the day of platelet recovery and then drops well below 1, where it stays. A band shows the confidence interval after recovery.](building-cox-models_files/figure-revealjs/tdc-recovery-hr-plot-1.png)](building-cox-models_files/figure-revealjs/tdc-recovery-hr-plot-1.png "Figure 1.38: Hazard ratio of relapse or death, estimated from the final model, for a patient whose platelets recover on day 13, versus a patient with no recovery and the same other covariates. The band is the 95% confidence interval.")
> >
> > Figure 1.38: [Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of relapse or death, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the final model, for a patient whose platelets recover on day 13, versus a patient with no recovery and the same other [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). The band is the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 1.11 Recurrent Events

(Adapted from Kleinbaum and Klein [\[10\]](#ref-kleinbaum2012survival), Ch 8)

- Sometimes an appropriate analysis requires consideration of recurrent events.
- A patient with arthritis may have more than one flareup. The same is true of many recurring-remitting diseases.
- In this case, we have more than one line in the data frame, but each line may have an event.
- We have to use a “robust” [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) to account for [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of time-to-events within a patient.

### 1.11.1 Bladder Cancer Data Set

The bladder cancer dataset from Kleinbaum and Klein [\[10\]](#ref-kleinbaum2012survival) contains recurrent event outcome information for eighty-six cancer patients followed for the recurrence of bladder cancer tumor after transurethral surgical excision (Byar and Green 1980). The exposure of interest is the effect of the drug treatment of thiotepa. Control variables are the initial number and initial size of tumors. The data layout is suitable for a counting processes approach.

This drug is still a possible choice for some patients. Another therapeutic choice is Bacillus Calmette-Guerin (BCG), a live bacterium related to cow tuberculosis.

#### Data dictionary

[Table 1.14](#tbl-bladder-variables) lists the variables.

> **NOTE:**
>
> | Variable   | Definition                                         |
> |------------|----------------------------------------------------|
> | `id`       | Patient unique ID                                  |
> | `status`   | for each time interval: 1 = recurred, 0 = censored |
> | `interval` | 1 = first recurrence, etc.                         |
> | `intime`   | `tstop - tstart` (all times in months)             |
> | `tstart`   | start of interval                                  |
> | `tstop`    | end of interval                                    |
> | `tx`       | treatment code, 1 = thiotepa                       |
> | `num`      | number of initial tumors                           |
> | `size`     | size of initial tumors (cm)                        |
>
> Table 1.14: Variables in the `bladder` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

- There are 85 patients and 190 lines in the dataset, meaning that many patients have more than one line.
- Patient 1 with 0 observation time was removed.
- Of the 85 patients, 47 had at least one recurrence and 38 had none.
- 18 patients had exactly one recurrence.
- There were up to 4 recurrences in a patient.
- Of the 190 intervals, 112 terminated with a recurrence and 78 were [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

#### Different intervals for the same patient are correlated.

How much do the 112 recurrences of 47 patients tell us? If the later recurrences of a patient told us nothing new, the effective [number of events](https://morrison-lab.github.io/sds/data.html#def-count) would be 47 rather than 112. [Confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) that treat all 112 as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) would then be too narrow, by a factor of about $\sqrt{112/47} \approx 1.54$.

> **NOTE:**
>
> **Theorem 1.9 (Copying every row makes the standard errors too small by a factor of the square root of the number of copies)** Suppose that we fit a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) by [Breslow’s partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-ties). Let a second [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold $m$ copies of every row, and suppose that we fit the same model to it as if all its rows were [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Then the [estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ do not change. Let $s_j$ and $s_j^{(m)}$ be the [estimated standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\hat{\beta}_j$ in the two fits, computed from the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf). The second one is smaller by a factor of $\sqrt{m}$:
>
> $$s_j^{(m)} = \frac{s_j}{\sqrt{m}}
> \tag{1.68}$$

> **NOTE:**
>
> *Proof*. At each failure time $t_i$, the copied [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has $m d_i$ failures and the [risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) $m S_i$. Each subject in the set of failures $D_i$ appears $m$ times.
>
> First, we write the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the copied data set, which is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [Breslow’s partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-ties):
>
> $$\begin{aligned}
> \ell^{(m)}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^{K} \frac{{\mathopen{}\left(\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{}}^m}{{\mathopen{}\left(m S_i\right)\mathclose{}}^{m d_i}}\right\}\mathclose{}}
> \\ &\quad \text{(copied failures and totals)}
> \\ &= \sum_{i=1}^{K} {\operatorname{log}\mathopen{}\left\{\frac{{\mathopen{}\left(\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{}}^m}{{\mathopen{}\left(m S_i\right)\mathclose{}}^{m d_i}}\right\}\mathclose{}}
> \\ &\quad \text{(log of a product)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{{\mathopen{}\left(\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right)\mathclose{}}^m\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{\mathopen{}\left(m S_i\right)\mathclose{}}^{m d_i}\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(log of a fraction)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left(m {\operatorname{log}\mathopen{}\left\{\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - m d_i {\operatorname{log}\mathopen{}\left\{m S_i\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(log of a power)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left(m {\operatorname{log}\mathopen{}\left\{\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - m d_i \mathopen{}\left({\operatorname{log}\mathopen{}\left\{S_i\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{m\right\}\mathclose{}}\right)\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(log of a product)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left(m {\operatorname{log}\mathopen{}\left\{\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - m d_i {\operatorname{log}\mathopen{}\left\{S_i\right\}\mathclose{}} - m d_i {\operatorname{log}\mathopen{}\left\{m\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(distribute)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left(m {\operatorname{log}\mathopen{}\left\{\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - m d_i {\operatorname{log}\mathopen{}\left\{S_i\right\}\mathclose{}}\right)\mathclose{}} - \sum_{i=1}^{K} m d_i {\operatorname{log}\mathopen{}\left\{m\right\}\mathclose{}}
> \\ &\quad \text{(split the sum)}
> \\ &= m {\sum_{i=1}^{K} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{\prod_{j \in D_i} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - d_i {\operatorname{log}\mathopen{}\left\{S_i\right\}\mathclose{}}\right)\mathclose{}} - m {\operatorname{log}\mathopen{}\left\{m\right\}\mathclose{}} \sum_{i=1}^{K} d_i
> \\ &\quad \text{(factor out constants)}
> \\ &= m \, \ell^{(1)}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) - m {\operatorname{log}\mathopen{}\left\{m\right\}\mathclose{}} \sum_{i=1}^{K} d_i
> \\ &\quad \text{(the case } m = 1 \text{)}
> \end{aligned}
> \tag{1.69}$$
>
> The last term does not contain $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, and $m$ is positive. Both log-likelihoods are therefore largest at the same $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$.
>
> Next, we take minus the [second derivatives](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of [Equation 1.69](#eq-copied-rows-loglik) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. They give the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) of the copied data set:
>
> $$I^{(m)} = m \, I^{(1)}
> \tag{1.70}$$
>
> Finally, we [invert](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) both sides:
>
> $${\mathopen{}\left(I^{(m)}\right)\mathclose{}}^{-1} = \frac{1}{m} {\mathopen{}\left(I^{(1)}\right)\mathclose{}}^{-1}
> \tag{1.71}$$
>
> The [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) are the [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) of these [inverses](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse):
>
> $${\mathopen{}\left(s_j^{(m)}\right)\mathclose{}}^2 = \frac{s_j^2}{m}
> \tag{1.72}$$
>
> Taking [square roots](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) gives [Equation 1.68](#eq-copied-rows).

> **NOTE:**
>
> **Example 1.25 (Entering every leukemia patient twice)**
>
> [Table 1.15](#tbl-copied-rows) shows two fits of a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to the `anderson` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set): one with a single row for each patient, and one with every row entered twice.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > once <- dplyr::mutate(anderson, patient = dplyr::row_number())
> > twice <- dplyr::bind_rows(once, once)
> >
> > fit_rows <- function(data) {
> >   fit <- survival::coxph(
> >     survival::Surv(survt, status == "relapse") ~ rx,
> >     data = data,
> >     cluster = patient,
> >     ties = "breslow"
> >   )
> >   stopifnot(fit$iter < survival::coxph.control()$iter.max)
> >   broom::tidy(fit)
> > }
> >
> > copied_rows <- list(Once = once, Twice = twice) |>
> >   purrr::map(fit_rows) |>
> >   dplyr::bind_rows(.id = "rows") |>
> >   dplyr::select(rows, estimate, std.error, robust.se)
> >
> > usual_ratio <- copied_rows$std.error[1] / copied_rows$std.error[2]
> > robust_ratio <- copied_rows$robust.se[1] / copied_rows$robust.se[2]
> > stopifnot(abs(usual_ratio - sqrt(2)) < 1e-6)
> > stopifnot(abs(robust_ratio - 1) < 1e-6)
> >
> > copied_names <- c(
> >   "Rows entered", "Coefficient", "Usual standard error",
> >   "Robust standard error"
> > )
> > three_places <- list(nsmall = 3)
> > copied_rows |>
> >   knitr::kable(col.names = copied_names, digits = 3, format.args = three_places)
> > ```
> >
> > | Rows entered | Coefficient | Usual standard error | Robust standard error |
> > |:-------------|------------:|---------------------:|----------------------:|
> > | Once         |      -1.509 |                0.410 |                 0.367 |
> > | Twice        |      -1.509 |                0.290 |                 0.367 |
> >
> > Table 1.15: [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with every row entered once or twice.
>
> As [Theorem 1.9](#thm-copied-rows) says, the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) is the same in both fits, and the usual [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) in the second fit is smaller by a factor of $\sqrt{2} \approx 1.41$. The [robust standard error](../chapters/overdispersion-excess-zeros.llms.md#def-robust-se) groups the rows of each patient, and the copies do not change it.

> **NOTE:**
>
> **Exercise 1.1 (Copying the values of a t-test)** A study has 5 [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) values and 5 [control](../chapters/binary-outcome-associations.llms.md#def-control-group) values. Someone enters each of the 10 values twice, and does a [pooled two-sample t-test](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-pooled-t-test) as if the [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) were 20.
>
> Find the factor by which the copies shrink the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).

> **NOTE:**
>
> *Solution 1.1* (Copying the values of a t-test).
>
> Copying the values does not change the two [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). Let $\operatorname{RSS}$ be the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) of the 10 values. The 20 values have $2 \operatorname{RSS}$, with $20 - 2 = 18$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) in place of $10 - 2 = 8$. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is:
>
> $$\begin{aligned}
> \frac{\frac{\operatorname{RSS}}{8} \mathopen{}\left(\frac{1}{5} + \frac{1}{5}\right)\mathclose{}}{\frac{2 \operatorname{RSS}}{18} \mathopen{}\left(\frac{1}{10} + \frac{1}{10}\right)\mathclose{}}
> &= \frac{\frac{\operatorname{RSS}}{8} \cdot \frac{2}{5}}{\frac{2 \operatorname{RSS}}{18} \cdot \frac{1}{5}}
> \\ &\quad \text{(add the fractions)}
> \\ &= \frac{\frac{2}{8}}{\frac{2}{18}}
> \\ &\quad \text{(divide by } \operatorname{RSS}/ 5 \text{)}
> \\ &= \frac{\frac{1}{8}}{\frac{1}{18}}
> \\ &\quad \text{(divide by 2)}
> \\ &= \frac{18}{8}
> \\ &\quad \text{(multiply by 18)}
> \end{aligned}
> \tag{1.73}$$
>
> The standard error is smaller by a factor of $\sqrt{18 / 8} = 1.5$. This factor is larger than $\sqrt{2} \approx 1.41$, because the copies also add 10 degrees of freedom that the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) do not have. The [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) shrinks even more, because the [t distribution](https://morrison-lab.github.io/sds/inference.html#def-t-dist) with 18 degrees of freedom has a smaller [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) than the one with 8.

#### Fitting the model to the bladder cancer data

The code reads the copy of the bladder cancer [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that comes with the [`rme` package](https://github.com/Morrison-Lab/rme).

Show R code

``` downlit
bladder <-
  fs::path_package(
    "rme", "extdata/bladder.dta"
  ) |>
  read_dta() |>
  as_tibble()

bladder <- bladder[-1, ] # remove subject with 0 observation time
print(bladder)
#> # A tibble: 190 × 8
#>       id event interval start  stop    tx   num  size
#>    <dbl> <dbl>    <dbl> <dbl> <dbl> <dbl> <dbl> <dbl>
#>  1     2     0        1     0     1     0     1     3
#>  2     3     0        1     0     4     0     2     1
#>  3     4     0        1     0     7     0     1     1
#>  4     5     0        1     0    10     0     5     1
#>  5     6     1        1     0     6     0     4     1
#>  6     6     0        2     6    10     0     4     1
#>  7     7     0        1     0    14     0     1     1
#>  8     8     0        1     0    18     0     1     1
#>  9     9     1        1     0     5     0     1     3
#> 10     9     0        2     5    18     0     1     3
#> # ℹ 180 more rows
```

Show R code

``` downlit
bladder <-
  bladder |>
  mutate(
    surv = Surv(
      time = start,
      time2 = stop,
      event = event,
      type = "counting"
    )
  )

bladder_cox1 <- coxph(
  formula = surv ~ tx + num + size,
  data = bladder
)

# results with biased variance-covariance matrix:
summary(bladder_cox1)
#> Call:
#> coxph(formula = surv ~ tx + num + size, data = bladder)
#> 
#>   n= 190, number of events= 112 
#> 
#>         coef exp(coef) se(coef)     z Pr(>|z|)    
#> tx   -0.4116    0.6626   0.1999 -2.06  0.03947 *  
#> num   0.1637    1.1778   0.0478  3.43  0.00061 ***
#> size -0.0411    0.9598   0.0703 -0.58  0.55897    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>      exp(coef) exp(-coef) lower .95 upper .95
#> tx       0.663      1.509     0.448      0.98
#> num      1.178      0.849     1.073      1.29
#> size     0.960      1.042     0.836      1.10
#> 
#> Concordance= 0.624  (se = 0.032 )
#> Likelihood ratio test= 14.7  on 3 df,   p=0.002
#> Wald test            = 15.9  on 3 df,   p=0.001
#> Score (logrank) test = 16.2  on 3 df,   p=0.001
```

> **NOTE:**
>
> The [likelihood ratio](../chapters/multiple-logistic-regression.llms.md#def-lrt) and score tests assume [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) of observations within a cluster. The [Wald](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and robust score tests do not.

#### adding `cluster = id`

If we add `cluster= id` to the call to `coxph`, the coefficient estimates don’t change, but we get an additional column in the [`summary()`](https://rdrr.io/r/base/summary.html) output: `robust se`:

Show R code

``` downlit
bladder_cox2 <- coxph(
  formula = surv ~ tx + num + size,
  cluster = id,
  data = bladder
)

# unbiased though this reduces power:
summary(bladder_cox2)
#> Call:
#> coxph(formula = surv ~ tx + num + size, data = bladder, cluster = id)
#> 
#>   n= 190, number of events= 112 
#> 
#>         coef exp(coef) se(coef) robust se     z Pr(>|z|)   
#> tx   -0.4116    0.6626   0.1999    0.2488 -1.65   0.0980 . 
#> num   0.1637    1.1778   0.0478    0.0584  2.80   0.0051 **
#> size -0.0411    0.9598   0.0703    0.0742 -0.55   0.5799   
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>      exp(coef) exp(-coef) lower .95 upper .95
#> tx       0.663      1.509     0.407      1.08
#> num      1.178      0.849     1.050      1.32
#> size     0.960      1.042     0.830      1.11
#> 
#> Concordance= 0.624  (se = 0.031 )
#> Likelihood ratio test= 14.7  on 3 df,   p=0.002
#> Wald test            = 11.2  on 3 df,   p=0.01
#> Score (logrank) test = 16.2  on 3 df,   p=0.001,   Robust = 10.8  p=0.01
#> 
#>   (Note: the likelihood ratio and score tests assume independence of
#>      observations within a cluster, the Wald and robust score tests do not).
```

`robust se` is larger than `se`, and accounts for the repeated observations from the same individuals:

Show R code

``` downlit
round(bladder_cox2$naive.var, 4)
#>         [,1]    [,2]   [,3]
#> [1,]  0.0400 -0.0014 0.0000
#> [2,] -0.0014  0.0023 0.0007
#> [3,]  0.0000  0.0007 0.0049
round(bladder_cox2$var, 4)
#>         [,1]    [,2]    [,3]
#> [1,]  0.0619 -0.0026 -0.0004
#> [2,] -0.0026  0.0034  0.0013
#> [3,] -0.0004  0.0013  0.0055
```

These values are the ratios of correct confidence intervals to naive ones:

Show R code

``` downlit
with(bladder_cox2, diag(var) / diag(naive.var)) |> sqrt()
#> [1] 1.24449 1.22309 1.05576
```

We might try dropping the non-significant `size` variable:

Show R code

``` downlit
# remove non-significant size variable:
bladder_cox3 <- bladder_cox2 |> update(. ~ . - size)
summary(bladder_cox3)
#> Call:
#> coxph(formula = surv ~ tx + num, data = bladder, cluster = id)
#> 
#>   n= 190, number of events= 112 
#> 
#>        coef exp(coef) se(coef) robust se     z Pr(>|z|)   
#> tx  -0.4117    0.6625   0.2003    0.2515 -1.64   0.1017   
#> num  0.1700    1.1853   0.0465    0.0564  3.02   0.0026 **
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>     exp(coef) exp(-coef) lower .95 upper .95
#> tx      0.663      1.509     0.405      1.08
#> num     1.185      0.844     1.061      1.32
#> 
#> Concordance= 0.623  (se = 0.031 )
#> Likelihood ratio test= 14.3  on 2 df,   p=8e-04
#> Wald test            = 10.2  on 2 df,   p=0.006
#> Score (logrank) test = 15.8  on 2 df,   p=4e-04,   Robust = 10.6  p=0.005
#> 
#>   (Note: the likelihood ratio and score tests assume independence of
#>      observations within a cluster, the Wald and robust score tests do not).
```

## 1.12 Age as the time scale

See Canchola et al. [\[13\]](#ref-canchola2003cox).

# 2 Competing Risks

This section is adapted from [\[14, Ch. 6\]](#ref-vittinghoff2e).

## 2.1 Define competing risks

> **NOTE:**
>
> **Definition 2.1 (Competing Risks Data)**
>
> **Competing risks data** are [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) on the times of two or more types of event, in which the first event keeps us from observing at least one of the other types in the same person [\[4, p. 50\]](#ref-klein2003survival).

Competing risks are common in medical research. For example, in a study of bone fracture risk in elderly men, participants may:

- Experience the event of interest (fracture)
- Die before experiencing a fracture (competing event)
- Be lost to follow-up or reach the end of the study period ([censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor))

### 2.1.1 Competing risks undermine the independent censoring assumption

When analyzing time-to-event data, standard survival analysis methods make assumptions about censoring. The **independent censoring assumption** assumes that the future risk of censored observations can be represented by those who remain under follow-up.

This assumption is reasonable for:

- Administrative censoring (end of study)
- Loss to follow-up (if unrelated to outcome risk)

However, this assumption is questionable for competing events like death, because:

1.  We cannot extrapolate beyond participant lifetimes
2.  Death fundamentally alters the risk set for the primary outcome
3.  Projecting to a setting “without death” creates a hypothetical population

### 2.1.2 Approaches to Analyzing Competing Risks Data

Two main approaches exist for analyzing competing risks:

1.  **Elimination approach**: Extrapolates to a scenario where a competing event is not possible (appropriate for losses to follow-up)

2.  **Accommodation approach**: Acknowledges and allows for the competing risks in the analysis (appropriate for death and other true competing events)

## 2.2 Notation for Competing Risks

We record two variables for each participant: the time when [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ended, and what ended it.

> **NOTE:**
>
> **Definition 2.2 (Event type indicator)**
>
> Let $Y$ be the time at which a participant’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ends, in a study with $K$ types of event. The **event type indicator** $\delta$ is the code for what happened at time $Y$ [\[14, p. 240\]](#ref-vittinghoff2e):
>
> $$\delta\stackrel{\text{def}}{=}
> \begin{cases}
> k & \text{if an event of type } k \text{ happened, for } k = 1, \ldots, K \\
> 0 & \text{if the participant was censored}
> \end{cases}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Three men in the MrOS study)**
>
> We use [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) on older men from the Osteoporotic Fractures in Men (MrOS) study [\[15\]](#ref-orwoll2005design). A man can die before he has a fracture, so there are $K = 2$ types of event. [Table 2.1](#tbl-event-type-indicator) shows the [event type indicators](#def-event-type-indicator) of three men.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > three_men <- rmb::mros[c(1, 5, 7), c("months", "status")]
> > endings <- c("censored", "fracture", "death without fracture")
> > three_men$ending <- endings[three_men$status + 1]
> > men_columns <- c("Months of follow-up, $\\Outvar$", "Code, $\\event$", "What happened")
> > knitr::kable(three_men, col.names = men_columns)
> > ```
> >
> > | Months of follow-up, $Y$ | Code, $\delta$ | What happened          |
> > |-------------------------:|---------------:|:-----------------------|
> > |                       80 |              0 | censored               |
> > |                       37 |              2 | death without fracture |
> > |                       55 |              1 | fracture               |
> >
> > Table 2.1: [Follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time and [event type indicator](#def-event-type-indicator) of three men in the MrOS study
>
> The man who died has $Y= 37$ months and $\delta= 2$.

## 2.3 Summaries for Competing Risks Data

### 2.3.1 Cause-Specific Hazard Functions

> **NOTE:**
>
> **Definition 2.3 (Cause-Specific Hazard Function)**
>
> Let $T$ be the time of a participant’s first event of any type. The **cause-specific hazard function** for event type $k$, denoted ${\mathbb{h}}_k(t)$, is the part of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at time $t$ that comes from events of type $k$ [\[16\]](#ref-wikipedia_hazard_function):
>
> $${\mathbb{h}}_k(t) \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t, \text{ the event has type } k \mid T \ge t\right)\mathclose{}}} \tag{2.2}$$
>
> It is the short-term [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) at which participants experience the onset of the $k$-th event among those who have not yet experienced the event of interest or a competing event prior to time $t$.

> **NOTE:**
>
> **Theorem 2.1 (The hazard is the sum of the cause-specific hazards)** Suppose that each [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has exactly one of the types $1$ to $K$. Let ${\mathbb{h}}(t)$ be the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the time $T$ of the first event of any type. At every time $t$, the hazard is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [cause-specific hazards](#def-cause-specific-hazard) ${\mathbb{h}}_k(t)$:
>
> $${\mathbb{h}}(t) = \sum_{k=1}^{K} {\mathbb{h}}_k(t)
> \tag{2.3}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \sum_{k=1}^{K} {\mathbb{h}}_k(t)
> &= \sum_{k=1}^{K} {{\mathbb{p}\mathopen{}\left(T = t, \text{ the event has type } k \mid T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(definition of the cause-specific hazard)}
> \\ &= {{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(each event has exactly one type)}
> \\ &= {\mathbb{h}}(t)
> \\ &\quad \text{(definition of the hazard)}
> \end{aligned}
> \tag{2.4}$$

> **NOTE:**
>
> **Example 2.2 (Rates of fracture and death in the MrOS study)**
>
> The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of the Osteoporotic Fractures in Men (MrOS) study record how long each man was followed, and whether a fracture or death without a fracture ended that time [\[14, p. 240\]](#ref-vittinghoff2e). The men were followed for 30,483 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) in all. In that time, 531 men had a fracture, and 657 men died without a fracture. If each [cause-specific hazard](#def-cause-specific-hazard) is constant, then its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) divided by the person-years:
>
> - $\hat{{\mathbb{h}}}_1 = 17.4$ fractures per 1,000 person-years;
> - $\hat{{\mathbb{h}}}_2 = 21.6$ deaths per 1,000 person-years.
>
> According to [Theorem 2.1](#thm-cause-hazard-sum), the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of either one is their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), 39.0 per 1,000 person-years.

> **NOTE:**
>
> **Proposition 2.1 (Each type’s share of the hazard is its probability for an event at that time)** Suppose that each [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has exactly one of the types $1$ to $K$. Let $T$ be the time of the first event of any type, with [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t)$. At a time $t$ when that hazard is positive (${\mathbb{h}}(t) > 0$), the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) that an event at time $t$ has type $k$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [cause-specific hazard](#def-cause-specific-hazard) to the hazard:
>
> $${{\Pr\mathopen{}\left(\text{the event has type } k \mid T = t\right)\mathclose{}}} = \frac{{\mathbb{h}}_k(t)}{{\mathbb{h}}(t)}
> \tag{2.5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> &{{\Pr\mathopen{}\left(\text{the event has type } k \mid T = t\right)\mathclose{}}}
> \\ &= \frac{{\mathbb{p}\mathopen{}\left(T = t, \text{ the event has type } k\right)\mathclose{}}}{{\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{{\mathbb{p}\mathopen{}\left(T = t, \text{ the event has type } k\right)\mathclose{}} / {\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}{{\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}} / {\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(divide both parts by the same number)}
> \\ &= \frac{{{\mathbb{p}\mathopen{}\left(T = t, \text{ the event has type } k \mid T \ge t\right)\mathclose{}}}}{{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}}
> \\ &\quad \text{(} T = t \text{ gives } T \ge t \text{)}
> \\ &= \frac{{\mathbb{h}}_k(t)}{{\mathbb{h}}(t)}
> \\ &\quad \text{(definitions of the two hazards)}
> \end{aligned}
> \tag{2.6}$$

> **NOTE:**
>
> **Example 2.3 (The share of fractures among the events in the MrOS study)**
>
> In [Example 2.2](#exm-cause-hazard-sum), both [cause-specific hazards](#def-cause-specific-hazard) are constant. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that an [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) is a fracture is then the same at every time:
>
> $$\begin{aligned}
> \frac{\hat{{\mathbb{h}}}_1}{\hat{{\mathbb{h}}}}
> &= \frac{17.4}{39.0}
> && \text{(substitute the estimates)}
> \\ &\approx 0.45
> && \text{(divide)}
> \end{aligned}
> \tag{2.7}$$
>
> It is also the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of fractures among the events of the study, because the [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) divide out: 531 of 1,188.

**Key properties:**

- The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) counts only events of type $k$
- The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) counts only the participants who are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time $t$: they have had no event of any type before $t$, and their [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) has not ended
- Reduces to the ordinary [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) when there is only one failure type, as [Theorem 2.1](#thm-cause-hazard-sum) shows with $K = 1$

**Estimation:**

To estimate and model cause-specific hazard functions:

1.  Set up data as ordinary survival data
2.  Define the $k$-th failure type as the only “event”
3.  Treat all competing causes (including death) as “censored”

You can then examine [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) effects on the cause-specific hazard using standard [Cox proportional hazards models](../chapters/proportional-hazards-models.llms.md#def-ph-model).

### 2.3.2 Cumulative Incidence Functions

> **NOTE:**
>
> **Definition 2.4 (Cumulative Incidence Function)**
>
> Let $T$ be the time of a participant’s first event of any type. The **cumulative incidence function** (CIF) for event type $k$, denoted ${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}$, is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the first event happens by time $t$ and has type $k$ [\[4, p. 52\]](#ref-klein2003survival):
>
> $${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(T \le t, \text{ the event has type } k\right)\mathclose{}} \tag{2.8}$$

The cumulative incidence function:

- Gives the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a particular type of [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has happened by each time $t$
- Accounts for all competing risks
- Differs from cause-specific hazards in how it treats competing events

**Interpretation (MrOS study):**

In the MrOS study, at 5 years of follow-up:

- 8% of men had experienced a fracture
- 9.3% had died without a fracture
- 82.7% remained alive without fracture

## 2.4 Estimation of Cumulative Incidence

The cumulative incidence at time $t$ is calculated as:

$${{\mathop{\hat{\mathbb{F}}}\nolimits_{k}}\mathopen{}\left(t\right)\mathclose{}} = \sum_{t_i \le t} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} \cdot\frac{d_{ki}}{n_i}
\tag{2.9}$$

where:

- $t_i$ are the ordered event times
- $d_{ki}$ is the number of type-$k$ events at time $t_i$
- $n_i$ is the [number at risk at time](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) $t_i$
- ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}$ is the [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) of event-free survival just before time $t_i$

The estimation proceeds in steps:

1.  Calculate the overall event-free probability at each time point using the Kaplan-Meier method (combining all event types)
2.  For each time interval, calculate the probability of a new type-$k$ event as:
    - Probability of being event-free at the start of the interval
    - Times the rate of type-$k$ events during the interval
3.  The cumulative incidence is the cumulative sum of these time-specific probabilities

### 2.4.1 Numerical Example: MrOS Study

The `mros` dataset from the `rmb` package contains data from the Osteoporotic Fractures in Men (MrOS) study [\[15\]](#ref-orwoll2005design), a prospective cohort study of older men. The [outcome variable](../chapters/Intro-to-GLMs.llms.md#def-outcome) is coded as follows [\[14, p. 240\]](#ref-vittinghoff2e):

- 0: censored (no fracture or death during follow-up)
- 1: fracture ([event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) of interest)
- 2: death without fracture (competing event)

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ggplot(cif_df) +
>   aes(x = time, y = estimate, color = event, fill = event) +
>   geom_ribbon(
>     aes(ymin = conf.low, ymax = conf.high),
>     alpha = 0.2,
>     color = NA
>   ) +
>   geom_step() +
>   coord_cartesian(xlim = c(0, 6), ylim = c(0, 0.15)) +
>   labs(
>     x = "Years of follow-up",
>     y = "Cumulative incidence",
>     color = "Event type", fill = "Event type"
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Two step curves that rise from zero over six years of follow-up, each with a shaded band. The curves for fracture and death without fracture cross near year 3. By year 6 the death curve is clearly higher.](building-cox-models_files/figure-revealjs/unnamed-chunk-39-1.png)](building-cox-models_files/figure-revealjs/unnamed-chunk-39-1.png "Figure 2.1: Both cumulative incidences in the MrOS study rise steadily over six years. Bands show pointwise 95% confidence intervals.")
>
> Figure 2.1: Both [cumulative incidences](#def-cumulative-incidence) in the MrOS study rise steadily over six years. Bands show pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

In [Figure 2.1](#fig-mros-cif), the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at 5 years of follow-up are:

- 8.0% (95% CI: 7.4%, 8.8%) for fracture
- 9.3% (95% CI: 8.6%, 10.1%) for death without fracture

> **NOTE:**
>
> **Theorem 2.2 (Cumulative incidences add up to the probability of any event)** Suppose that each [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has exactly one of the types $1$ to $K$. Let $\mathbb{S}(t)$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a participant is still event-free after time $t$. The [cumulative incidences](#def-cumulative-incidence) of all the types add up to the probability of an event of any type by time $t$:
>
> $$\sum_{k=1}^{K} {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} = 1 - \mathbb{S}(t)
> \tag{2.10}$$

> **NOTE:**
>
> *Proof*. Let $T$ be the time of the participant’s first [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event).
>
> $$\begin{aligned}
> \sum_{k=1}^{K} {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}
> &= \sum_{k=1}^{K} {\Pr\mathopen{}\left(T \le t, \text{ the event has type } k\right)\mathclose{}}
> \\ &\quad \text{(definition of cumulative incidence)}
> \\
> &= {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> \\ &\quad \text{(the types are disjoint and cover every event)}
> \\
> &= 1 - {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(complement rule)}
> \\
> &= 1 - \mathbb{S}(t)
> \\ &\quad \text{(definition of } \mathbb{S}\text{)}
> \end{aligned}
> \tag{2.11}$$

> **NOTE:**
>
> **Example 2.4 (Fractures and deaths in the MrOS study)**
>
> At 5 years of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative incidence](#def-cumulative-incidence) is 8% for fracture and 9.3% for death without fracture. [Theorem 2.2](#thm-cif-sum) says that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of either one by 5 years is their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), estimated here as 17.3%. The other 82.7% of men are estimated to be alive without a fracture at 5 years.

### 2.4.2 Naive vs. Proper Cumulative Incidence

A naive approach treats competing events as censored and uses the standard [Kaplan-Meier](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) method. The naive Kaplan-Meier approach overestimates the true [cumulative incidence](#def-cumulative-incidence) because it assumes censored individuals (including those who died) have the same risk as those still event-free.

> **NOTE:**
>
> **Theorem 2.3 (The naive Kaplan-Meier estimate is at least as large as the estimated cumulative incidence)** Suppose that each [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) has exactly one type. Let $t_1, t_2, \dots$ be the times of the events of any type, in increasing order. Several events, of the same type or of different types, can share a time. At each time $t_i$, let $n_i$ be the [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk), let $d_i$ be the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) of any type, and let $d_{ki}$ be the number of events of type $k$. Let $\mathop{\hat{\mathbb{S}}}\nolimits_k(t)$ be the [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) that treats every event of another type as [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).
>
> At every time $t$, the naive [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $1 - \mathop{\hat{\mathbb{S}}}\nolimits_k(t)$ is at least as large as the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative incidence](#def-cumulative-incidence) ${{\mathop{\hat{\mathbb{F}}}\nolimits_{k}}\mathopen{}\left(t\right)\mathclose{}}$ in [Equation 2.9](#eq-cumulative-incidence-est):
>
> $$1 - \mathop{\hat{\mathbb{S}}}\nolimits_k(t) \ge {{\mathop{\hat{\mathbb{F}}}\nolimits_{k}}\mathopen{}\left(t\right)\mathclose{}}
> \tag{2.12}$$

> **NOTE:**
>
> *Proof*. *The two [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).* Let ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ be the [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) of event-free survival, which counts events of every type. At each time $t_j$, the [count](https://morrison-lab.github.io/sds/data.html#def-count) of type-$k$ [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) is at most the count of all events, which is at most the [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk). Each factor of ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_i\right)\mathclose{}}$ is therefore at most the matching factor of $\mathop{\hat{\mathbb{S}}}\nolimits_k(t_i)$, and no factor is negative:
>
> $$\begin{aligned}
> \mathop{\hat{\mathbb{S}}}\nolimits_k(t_i)
> &= \prod_{j=1}^{i} \mathopen{}\left(1 - \frac{d_{kj}}{n_j}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(only type-} k \text{ events count)}
> \\
> &\ge \prod_{j=1}^{i} \mathopen{}\left(1 - \frac{d_j}{n_j}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(compare the factors)}
> \\
> &= {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_i\right)\mathclose{}}
> && \text{(every type counts)}
> \end{aligned}
> \tag{2.13}$$
>
> *The drop at one time.* Let $t_0 = 0$, where both estimates are 1. From $t_{i-1}$ to $t_i$, the estimate $\mathop{\hat{\mathbb{S}}}\nolimits_k$ decreases by:
>
> $$\begin{aligned}
> \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) - \mathop{\hat{\mathbb{S}}}\nolimits_k(t_i)
> &= \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) - \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) \cdot\mathopen{}\left(1 - \frac{d_{ki}}{n_i}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(the last factor of the product)}
> \\ &= \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) - \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) + \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) \cdot\frac{d_{ki}}{n_i}
> \\ &\quad \text{(distribute)}
> \\ &= \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) \cdot\frac{d_{ki}}{n_i}
> \\ &\quad \text{(subtract the equal terms)}
> \end{aligned}
> \tag{2.14}$$
>
> *The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the drops.* Adding the drops up to time $t$ gives the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) decrease from 1:
>
> $$\begin{aligned}
> 1 - \mathop{\hat{\mathbb{S}}}\nolimits_k(t)
> &= \sum_{t_i \le t} \mathopen{}\left(\mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) - \mathop{\hat{\mathbb{S}}}\nolimits_k(t_i)\right)\mathclose{}
> && \text{(add the drops)}
> \\
> &= \sum_{t_i \le t} \mathop{\hat{\mathbb{S}}}\nolimits_k(t_{i-1}) \cdot\frac{d_{ki}}{n_i}
> && \text{(the drop at each time)}
> \\
> &\ge \sum_{t_i \le t} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} \cdot\frac{d_{ki}}{n_i}
> && \text{(compare the survival estimates)}
> \\
> &= {{\mathop{\hat{\mathbb{F}}}\nolimits_{k}}\mathopen{}\left(t\right)\mathclose{}}
> && \text{(estimated cumulative incidence)}
> \end{aligned}
> \tag{2.15}$$

> **NOTE:**
>
> **Example 2.5 (The naive estimate of fracture risk in the MrOS study)** [Figure 2.2](#fig-mros-cif-vs-naive) compares the naive [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for fracture, which treats deaths as [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), with the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative incidence](#def-cumulative-incidence).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # Naive KM estimate for fracture (treating death as censored)
> > naive_df <- survfit(Surv(years, status == 1) ~ 1, data = mros_data) |>
> >   broom::tidy() |>
> >   mutate(
> >     method = "Naive KM",
> >     # risk is 1 - survival; the two confidence limits trade places
> >     across(c(estimate, conf.low, conf.high), \(x) 1 - x)
> >   )
> > proper_df <- cif_df |>
> >   filter(state == "1") |>
> >   mutate(method = "Proper CIF")
> >
> > ggplot(bind_rows(naive_df, proper_df)) +
> >   aes(x = time, y = estimate, color = method, fill = method) +
> >   geom_ribbon(
> >     aes(ymin = conf.high, ymax = conf.low),
> >     alpha = 0.2,
> >     color = NA
> >   ) +
> >   geom_step() +
> >   coord_cartesian(xlim = c(0, 6), ylim = c(0, 0.15)) +
> >   labs(
> >     x = "Years of follow-up",
> >     y = "Estimated probability of fracture",
> >     color = "Method", fill = "Method"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two step curves for fracture that rise from zero over six years, each with a shaded band. The naive Kaplan-Meier curve separates slowly from the cumulative incidence curve and is above it by year 6.](building-cox-models_files/figure-revealjs/unnamed-chunk-40-1.png)](building-cox-models_files/figure-revealjs/unnamed-chunk-40-1.png "Figure 2.2: The naive estimate of fracture risk in the MrOS study rises above the cumulative incidence. Bands show pointwise 95% confidence intervals.")
> >
> > Figure 2.2: The naive [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of fracture [risk](https://morrison-lab.github.io/sds/categorical-tests.html#def-outcome-risk) in the MrOS study rises above the [cumulative incidence](#def-cumulative-incidence). Bands show pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> At 5 years, the naive estimate is 8.4%, and the estimated cumulative incidence is 8.0%. The naive estimate is the larger one, as [Theorem 2.3](#thm-naive-km-cif) states.

> **NOTE:**
>
> **Theorem 2.4 (The risk computed from one cause-specific hazard alone is at least as large as the cumulative incidence)** Suppose that each [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has exactly one of the types $1$ to $K$. Let the time $T$ of the first event be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) and positive. Let ${\mathbb{H}}_k(t)$ be the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the [cause-specific hazard](#def-cause-specific-hazard) ${\mathbb{h}}_k(u)$ from time 0 to time $t$.
>
> At every time $t$, the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $1 - {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(t)\right\}\mathclose{}}$ is at least as large as the [cumulative incidence](#def-cumulative-incidence) ${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $$1 - {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(t)\right\}\mathclose{}} \ge {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}
> \tag{2.16}$$

> **NOTE:**
>
> *Proof*. According to [Theorem 2.1](#thm-cause-hazard-sum), the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of an event of any type is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [cause-specific hazards](#def-cause-specific-hazard). None of them is negative, so the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}(u)$ of an event of any type is at least ${\mathbb{H}}_k(u)$. The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) then has an upper limit:
>
> $$\begin{aligned}
> \mathbb{S}(u)
> &= {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(u)\right\}\mathclose{}}
> && \text{(survival from cumulative hazard)}
> \\
> &\le {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(u)\right\}\mathclose{}}
> && \text{(} {\mathbb{H}}(u) \ge {\mathbb{H}}_k(u) \text{)}
> \end{aligned}
> \tag{2.17}$$
>
> A first event of type $k$ at time $u$ needs event-free [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) up to $u$, which has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\mathbb{S}(u)$. [Equation 2.2](#eq-cause-specific-hazard) gives the [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) of type-$k$ events among the people who are still event-free then. The [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of a first event of type $k$ at time $u$ is therefore ${\mathbb{h}}_k(u) \cdot\mathbb{S}(u)$:
>
> $$\begin{aligned}
> {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}
> &= \int_0^t {\mathbb{h}}_k(u) \cdot\mathbb{S}(u) \, du
> && \text{(integral of the density function)}
> \\
> &\le \int_0^t {\mathbb{h}}_k(u) \cdot{\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(u)\right\}\mathclose{}} \, du
> && \text{(the upper limit on } \mathbb{S}\text{)}
> \\
> &= \mathopen{}\left[-{\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(u)\right\}\mathclose{}}\right]\mathclose{}_0^t
> && \text{(chain rule in reverse)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_k(t)\right\}\mathclose{}}
> && \text{(} {\mathbb{H}}_k(0) = 0 \text{)}
> \end{aligned}
> \tag{2.18}$$

> **NOTE:**
>
> **Example 2.6 (Two constant cause-specific hazards)**
>
> Suppose that the [cause-specific hazards](#def-cause-specific-hazard) are constant: 0.02 per year for fracture and 0.05 per year for death without fracture. The 10-year [cumulative incidence](#def-cumulative-incidence) of fracture is:
>
> $$\begin{aligned}
> {{\mathbb{F}_{1}}\mathopen{}\left(10\right)\mathclose{}}
> &= \int_0^{10} 0.02 \cdot{\operatorname{exp}\mathopen{}\left\{-0.07 u\right\}\mathclose{}} \, du
> \\ &\quad \text{(} {\mathbb{h}}_1 \text{ times } \mathbb{S}\text{)}
> \\ &= \frac{0.02}{0.07} \cdot\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{-0.7\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(integrate)}
> \\ &\approx 0.144
> \\ &\quad \text{(evaluate)}
> \end{aligned}
> \tag{2.19}$$
>
> The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) from the fracture [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) alone is $1 - {\operatorname{exp}\mathopen{}\left\{-0.2\right\}\mathclose{}} \approx 0.181$. It is larger, as [Theorem 2.4](#thm-naive-cause-risk) states: it includes fractures that would have come after a death.

In [Figure 2.2](#fig-mros-cif-vs-naive), the naive KM curve overestimates the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of fracture because it imagines a hypothetical world without competing mortality. The proper CIF curve represents the actual clinical probability of experiencing a fracture.

## 2.5 Modeling Competing Risks

When analyzing competing risks data with predictors, two main approaches are available:

### 2.5.1 Cause-Specific Hazards Models

Fit separate Cox models for each event type, treating other event types as censored:

**Advantages:**

- Standard software can be used
- Straightforward interpretation of [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio)
- Can assess effects on each failure type separately

**Limitations:**

- Results do not directly estimate cumulative incidence
- Interpretation can be challenging when effects differ across event types

### 2.5.2 Subdistribution Hazards Models (Fine-Gray Model)

An alternative approach directly models the [cumulative incidence function](#def-cumulative-incidence) [\[17\]](#ref-fine1999proportional).

> **NOTE:**
>
> **Definition 2.5 (Subdistribution hazard)**
>
> Let $T$ be the time of a participant’s first event of any type. Let $T_k^*$ equal $T$ if that event has type $k$, and $\infty$ if it has any other type. The **subdistribution hazard** for event type $k$, denoted ${{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(t\right)\mathclose{}}$, is the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $T_k^*$ [\[17\]](#ref-fine1999proportional), [\[18\]](#ref-wiktionary_subdistribution), [\[19\]](#ref-wiktionary_hazard):
>
> $${{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T_k^* = t \mid T_k^* \ge t\right)\mathclose{}}}
> \tag{2.20}$$
>
> Its [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) includes the participants who haven’t had an event before time $t$, and also those who have already had a [competing event](#def-competing-risks).

> **NOTE:**
>
> **Example 2.7 (Two hazards of fracture among 10 men)**
>
> Show R code
>
> ``` downlit
> men <- 10
> year1_deaths <- 2
> year2_fractures <- 1
> still_event_free <- men - year1_deaths
> ```
>
> Follow 10 men with nobody [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). In year 1, 2 men die without a fracture. In year 2, 1 man has a fracture. For year 2:
>
> - the [cause-specific hazard](#def-cause-specific-hazard) of fracture is $1/8 = 0.125$ per year, because 8 men are still alive without a fracture;
> - the [subdistribution hazard](#def-subdist-hazard) of fracture is $1/10 = 0.1$ per year, because the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) still includes the 2 men who died.

> **NOTE:**
>
> **Theorem 2.5 (The subdistribution hazard determines the cumulative incidence)** Let the first event time $T$ be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) and positive. Then at every time $t$ when some people haven’t had an event of type $k$ (${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} < 1$), the [cumulative incidence](#def-cumulative-incidence) of event type $k$ depends only on the [subdistribution hazard](#def-subdist-hazard) for type $k$ [\[17\]](#ref-fine1999proportional):
>
> $${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} = 1 - {\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du\right\}\mathclose{}}
> \tag{2.21}$$

> **NOTE:**
>
> *Proof*. The time $T_k^*$ in [Definition 2.5](#def-subdist-hazard) is at most $t$ exactly when an event of type $k$ comes first and happens by time $t$. So the [cumulative incidence](#def-cumulative-incidence) is ${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} = {\Pr\mathopen{}\left(T_k^* \le t\right)\mathclose{}}$. The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of $T_k^*$ is therefore $1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}$. Let $\mathbb{f}_k(t)$ be the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}$. [The hazard is the density divided by the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv):
>
> $$\begin{aligned}
> {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}}
> &= \frac{\mathbb{f}_k(u)}{1 - {{\mathbb{F}_{k}}\mathopen{}\left(u\right)\mathclose{}}}
> && \text{(density over survival)}
> \\
> &= -\frac{d }{d u} {\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(chain rule)}
> \end{aligned}
> \tag{2.22}$$
>
> Now [integrate](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) from 0 to $t$:
>
> $$\begin{aligned}
> \int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du
> &= -\int_0^t \frac{d }{d u} {\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}} \, du
> \\ &\quad \text{(substitute)}
> \\
> &= -\mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(0\right)\mathclose{}}\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(fundamental theorem)}
> \\
> &= -\mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(} {{\mathbb{F}_{k}}\mathopen{}\left(0\right)\mathclose{}} = 0 \text{)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(} {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0 \text{)}
> \end{aligned}
> \tag{2.23}$$
>
> Finally, solve for ${{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} &= -\int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du
> && \text{(multiply by } -1)
> \\
> 1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du\right\}\mathclose{}}
> && \text{(exponentiate)}
> \\
> {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}} &= 1 - {\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du\right\}\mathclose{}}
> && \text{(rearrange)}
> \end{aligned}
> \tag{2.24}$$

> **NOTE:**
>
> **Example 2.8 (The average subdistribution hazard of fracture in the MrOS study)**
>
> Show R code
>
> ``` downlit
> fracture_pct <- round(100 * fracture_cif_five_yr, 1)
> average_subdist <- -log(1 - fracture_pct / 100) / 5
> ```
>
> At 5 years, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative incidence](#def-cumulative-incidence) of fracture is 8%. By [Theorem 2.5](#thm-subdist-cif), the average [subdistribution hazard](#def-subdist-hazard) over those 5 years is $-{\operatorname{log}\mathopen{}\left\{1 - 0.08\right\}\mathclose{}} / 5 = 0.0167$ per year.
>
> Putting the [cause-specific hazard](#def-cause-specific-hazard) in place of the subdistribution hazard in [Equation 2.21](#eq-subdist-cif) would give the naive curve in [Figure 2.2](#fig-mros-cif-vs-naive), which is too high.

> **NOTE:**
>
> **Theorem 2.6 (The subdistribution hazard is the cause-specific hazard, shrunk by the share who are event-free)** Let the first event time $T$ be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), with [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$. At every time $t$ when some people are still event-free ($\mathbb{S}(t) > 0$), the [subdistribution hazard](#def-subdist-hazard) and the [cause-specific hazard](#def-cause-specific-hazard) for event type $k$ are related by:
>
> $${{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(t\right)\mathclose{}} = {\mathbb{h}}_k(t) \cdot\frac{\mathbb{S}(t)}{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}}
> \tag{2.25}$$
>
> The [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) is the share who are event-free, among everyone who hasn’t had an event of type $k$. It is at most 1.

> **NOTE:**
>
> *Proof*. First, express the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}_k(t)$ of events of type $k$ in terms of the [cause-specific hazard](#def-cause-specific-hazard):
>
> $$\begin{aligned}
> \mathbb{f}_k(t)
> &= {\mathbb{p}\mathopen{}\left(T = t, \text{ type } k\right)\mathclose{}}
> && \text{(density of type } k)
> \\
> &= {\mathbb{p}\mathopen{}\left(T = t, \text{ type } k, T \ge t\right)\mathclose{}}
> && (T = t \text{ gives } T \ge t)
> \\
> &= {{\mathbb{p}\mathopen{}\left(T = t, \text{ type } k \mid T \ge t\right)\mathclose{}}} \cdot{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}
> && \text{(multiplication rule)}
> \\
> &= {\mathbb{h}}_k(t) \cdot{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}
> && \text{(cause-specific hazard)}
> \\
> &= {\mathbb{h}}_k(t) \cdot\mathbb{S}(t)
> && (T \text{ is continuous})
> \end{aligned}
> \tag{2.26}$$
>
> Then divide by the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of $T_k^*$, as in [Equation 2.22](#eq-subdist-log-deriv):
>
> $$\begin{aligned}
> {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(t\right)\mathclose{}}
> &= \frac{\mathbb{f}_k(t)}{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}}
> && \text{(density over survival)}
> \\
> &= \frac{{\mathbb{h}}_k(t) \cdot\mathbb{S}(t)}{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}}
> && \text{(substitute)}
> \\
> &= {\mathbb{h}}_k(t) \cdot\frac{\mathbb{S}(t)}{1 - {{\mathbb{F}_{k}}\mathopen{}\left(t\right)\mathclose{}}}
> && \text{(regroup)}
> \end{aligned}
> \tag{2.27}$$
>
> The people who are event-free are among those who haven’t had an event of type $k$. So the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) of the last [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) is at most its [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator), and the fraction is at most 1.

> **NOTE:**
>
> **Example 2.9 (The 10 men again)**
>
> In [Example 2.7](#exm-subdist-hazard), 8 of the 10 men are event-free at the start of year 2, and nobody has had a fracture yet. Treat each year’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) as constant. The share changes a little during the year, so use its value at the start. The share in [Theorem 2.6](#thm-subdist-cause) is $8/10 = 0.8$. The [cause-specific hazard](#def-cause-specific-hazard) times this share is the [subdistribution hazard](#def-subdist-hazard): $0.125 \times 0.8 = 0.1$ per year.

> **NOTE:**
>
> **Definition 2.6 (Fine-Gray model, proportional subdistribution hazards model)**
>
> The **Fine-Gray model**, also called the **proportional subdistribution hazards model**, for event type $k$ is a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for the [subdistribution hazard](#def-subdist-hazard) [\[17\]](#ref-fine1999proportional), [\[18\]](#ref-wiktionary_subdistribution), [\[20\]](#ref-wiktionary_model), [\[21\]](#ref-wiktionary_proportional), [\[22\]](#ref-wiktionary_hazards):
>
> $${{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{{{{\mathbb{h}}_{k,0}^{*}}}\mathopen{}\left(t\right)\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{2.28}$$
>
> Here ${{{{\mathbb{h}}_{k,0}^{*}}}\mathopen{}\left(t\right)\mathclose{}}$ is the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) subdistribution hazard. As in a Cox model, the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two people’s subdistribution hazards doesn’t change over time.

The Fine-Gray model:

- Models the [cumulative incidence](#def-cumulative-incidence) through its [subdistribution hazard](#def-subdist-hazard)
- Keeps participants who experience competing events in the risk set
- Requires specialized software (e.g., `cmprsk` package in R)

> **NOTE:**
>
> **Example 2.10 (Low bone density, fracture, and death in the MrOS study)**
>
> Show R code
>
> ``` downlit
> library(cmprsk)
> mros_bmd <- mros_data |>
>   mutate(low_bmd = as.numeric(bmd3 == 1))
>
> # cause-specific hazards: a Cox model that censors the other event type
> cause_fits <- lapply(
>   c(fracture = 1, death = 2),
>   \(k) coxph(Surv(years, status == k) ~ low_bmd, data = mros_bmd)
> )
>
> # subdistribution hazards: one Fine-Gray model for each event type
> fine_gray_fits <- lapply(
>   c(fracture = 1, death = 2),
>   \(k) {
>     crr(
>       ftime = mros_bmd$years,
>       fstatus = mros_bmd$status,
>       cov1 = cbind(low_bmd = mros_bmd$low_bmd),
>       failcode = k,
>       cencode = 0
>     )
>   }
> )
> stopifnot(vapply(fine_gray_fits, \(fit) fit$converged, logical(1)))
> ```
>
> Compare the men in the lowest third of bone mineral density (`bmd3 == 1`) with the other men. Men in that third had less than 0.895 g/cm² at enrollment [\[14, p. 245\]](#ref-vittinghoff2e). The [`crr()`](https://rdrr.io/pkg/cmprsk/man/crr.html) function in the `cmprsk` package fits the [Fine-Gray model](#def-fine-gray). The [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for fracture are:
>
> - 2.58 (95% CI: 2.18, 3.06) for the [cause-specific hazard](#def-cause-specific-hazard);
> - 2.53 (95% CI: 2.14, 3.00) for the [subdistribution hazard](#def-subdist-hazard).
>
> The ratios for death without fracture are:
>
> - 1.26 (95% CI: 1.07, 1.47) for the cause-specific hazard;
> - 1.18 (95% CI: 1.00, 1.38) for the subdistribution hazard.
>
> [Figure 2.3](#fig-fine-gray-mros) compares the Fine-Gray models with the [cumulative incidences](#def-cumulative-incidence) from [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html). For fracture, the model’s curve for each group nearly covers the curve without a model. For death without fracture, the model’s two curves are closer together in the first few years than the curves without a model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > event_names <- c(fracture = "Fracture", death = "Death without fracture")
> > bmd_names <- c("Other men", "Lowest third of bone density")
> >
> > model_cif <- lapply(names(fine_gray_fits), \(event) {
> >   # one column of times, then one column for each group
> >   p <- predict(fine_gray_fits[[event]], cbind(low_bmd = c(0, 1)))
> >   tibble(
> >     time = rep(p[, 1], 2),
> >     estimate = c(p[, 2], p[, 3]),
> >     group = rep(bmd_names, each = nrow(p)),
> >     event = event_names[[event]],
> >     method = "Fine-Gray model"
> >   )
> > }) |>
> >   bind_rows()
> >
> > direct_cif <- survfit(
> >   Surv(years, factor(status)) ~ low_bmd,
> >   data = mros_bmd
> > ) |>
> >   broom::tidy() |>
> >   filter(state != "(s0)") |>
> >   mutate(
> >     group = if_else(strata == "low_bmd=1", bmd_names[2], bmd_names[1]),
> >     event = event_names[as.integer(state)],
> >     method = "No model"
> >   )
> >
> > bind_rows(model_cif, direct_cif) |>
> >   mutate(event = factor(event, levels = event_names)) |>
> >   ggplot() +
> >   aes(x = time, y = estimate, color = group, linetype = method) +
> >   geom_step() +
> >   facet_wrap(~event) +
> >   coord_cartesian(xlim = c(0, 6), ylim = c(0, 0.18)) +
> >   labs(
> >     x = "Years of follow-up",
> >     y = "Cumulative incidence",
> >     color = NULL, linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom", legend.box = "vertical")
> > ```
> >
> > [![Two panels of rising step curves over six years of follow-up. In the fracture panel, the curves for the lowest third of bone density rise more than twice as high as the curves for the other men, and each solid line nearly covers its dashed line. In the panel for death without fracture, the two groups are close, with the lowest third a little higher. There the dashed lines are further apart than the solid lines in the first few years.](building-cox-models_files/figure-revealjs/fine-gray-mros-plot-1.png)](building-cox-models_files/figure-revealjs/fine-gray-mros-plot-1.png "Figure 2.3: Cumulative incidences of fracture and of death without fracture in the MrOS study, by bone mineral density.  Solid lines come from the two Fine-Gray models. Dashed lines are estimates without a model.")
> >
> > Figure 2.3: [Cumulative incidences](#def-cumulative-incidence) of fracture and of death without fracture in the MrOS study, by bone mineral density. Solid lines come from the two [Fine-Gray models](#def-fine-gray). Dashed lines are [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) without a model.

> **NOTE:**
>
> **Corollary 2.1 (A Fine-Gray model’s hazard ratio gives the direction of the change in cumulative incidence)** This result follows from [Theorem 2.5](#thm-subdist-cif), and needs the same conditions. In the [Fine-Gray model](#def-fine-gray), let ${{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}$ be the [cumulative incidence](#def-cumulative-incidence) for someone with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. Then for every [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${{\mathbb{F}_{k}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 1 - \mathopen{}\left\{1 - {{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \tag{2.29}$$
>
> Someone whose [subdistribution hazard](#def-subdist-hazard) is above the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) has a cumulative incidence of at least ${{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}$ at every time, and someone whose subdistribution hazard is below it has one of at most ${{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}$.

> **NOTE:**
>
> *Proof*. Apply [Theorem 2.5](#thm-subdist-cif) to people with [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> 1 - {{\mathbb{F}_{k}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k}^{*}}}\mathopen{}\left(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \, du\right\}\mathclose{}}
> \\ &\quad \text{(cumulative incidence from the subdistribution hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k,0}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \, du\right\}\mathclose{}}
> \\ &\quad \text{(Fine-Gray model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \cdot\int_0^t {{{{\mathbb{h}}_{k,0}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du\right\}\mathclose{}}
> \\ &\quad \text{(factor out what doesn't depend on } u)
> \\
> &= \mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\int_0^t {{{{\mathbb{h}}_{k,0}^{*}}}\mathopen{}\left(u\right)\mathclose{}} \, du\right\}\mathclose{}}\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(power of a power)}
> \\
> &= \mathopen{}\left\{1 - {{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(the same theorem, for } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}})
> \end{aligned}
> \tag{2.30}$$
>
> Subtract both sides from 1 to get [Equation 2.29](#eq-fine-gray-cif). Because $1 - {{\mathbb{F}_{k,0}}\mathopen{}\left(t\right)\mathclose{}}$ is at most 1, raising it to a [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) above 1 makes it no larger, and so makes ${{\mathbb{F}_{k}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ no smaller. A power below 1 does the opposite.

> **NOTE:**
>
> **Example 2.11 (The model’s 5-year fracture incidence for men with low bone density)**
>
> Show R code
>
> ``` downlit
> base_five <- model_cif |>
>   filter(event == "Fracture", group == "Other men", time <= 5) |>
>   slice_max(time)
> base_cif <- round(base_five$estimate, 3)
> fracture_ratio <- round(exp(fine_gray_fits$fracture$coef[[1]]), 2)
> low_cif <- 1 - (1 - base_cif)^fracture_ratio
> # the text says that the risk ratio is the smaller of the two
> stopifnot(low_cif / base_cif < fracture_ratio)
> ```
>
> In [Example 2.10](#exm-fine-gray-mros), the [Fine-Gray model](#def-fine-gray) gives the other men a 5-year [cumulative incidence](#def-cumulative-incidence) of fracture of 0.055, and the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [subdistribution hazards](#def-subdist-hazard) is 2.53. By [Corollary 2.1](#cor-fine-gray-cif), the men with low bone density have
>
> $$\begin{aligned}
> {{\mathbb{F}_{1}}\mathopen{}\left(5\right)\mathclose{}}
> &= 1 - (1 - 0.055)^{2.53}
> && \text{(substitute)}
> \\
> &= 1 - 0.945^{2.53}
> && \text{(subtract)}
> \\
> &= 1 - 0.867
> && \text{(take the power)}
> \\
> &= 0.133
> && \text{(subtract)}
> \end{aligned}
> \tag{2.31}$$
>
> The [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio) at 5 years is then 2.42, which is a little below the ratio of subdistribution hazards.

> **NOTE:**
>
> **Example 2.12 (Fractures pull the subdistribution ratio for death toward 1)**
>
> Show R code
>
> ``` downlit
> # the last cumulative incidences at or before 5 years, then
> # the share without a fracture among men who haven't died without one
> shares <- direct_cif |>
>   filter(time <= 5) |>
>   slice_max(time, by = c(group, event)) |>
>   summarize(
>     .by = group,
>     event_free = 1 - sum(estimate),
>     no_death = 1 - sum(estimate[event == "Death without fracture"])
>   ) |>
>   mutate(share = round(event_free / no_death, 3))
> share_low <- shares$share[shares$group == bmd_names[2]]
> share_other <- shares$share[shares$group == bmd_names[1]]
> ```
>
> In [Example 2.10](#exm-fine-gray-mros), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for death without fracture is closer to 1 for the [subdistribution hazard](#def-subdist-hazard) than for the [cause-specific hazard](#def-cause-specific-hazard). [Theorem 2.6](#thm-subdist-cause) shows why. The subdistribution hazard of death is the cause-specific hazard times a share: the event-free men, among all the men who haven’t died without a fracture. At 5 years, this share is:
>
> - 0.855 for the men with low bone density;
> - 0.938 for the other men.
>
> The men with low bone density have more fractures, so fewer of them can still die without one. The share is smaller for them, and the ratio of the two shares is 0.91. This factor is below 1, so it makes the ratio for death smaller.

> **NOTE:**
>
> *Remark 2.1* (Choosing between cause-specific and subdistribution hazards).
>
> - *To study causes, model the [cause-specific hazards](#def-cause-specific-hazard).* They describe the people who can still have the event, and may suit questions of etiology better [\[23\]](#ref-austin2016introduction).
> - *To predict, or to describe who will have the event, model the [cumulative incidence](#def-cumulative-incidence).* The [Fine-Gray model](#def-fine-gray) is recommended for these questions [\[23\]](#ref-austin2016introduction).
> - *Don’t read a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [subdistribution hazards](#def-subdist-hazard) as a [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio).* By [Corollary 2.1](#cor-fine-gray-cif), it gives the direction of the change in cumulative incidence. The size of that change also depends on the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard).
> - *If one kind of [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is constant over time, the other usually isn’t.* By [Theorem 2.6](#thm-subdist-cause), the two [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) differ by a share that changes over time, and usually by different amounts in different groups.
>
> In either case, fit a model for each event type. A [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) can change one cumulative incidence through its effect on the other event, so explaining a change takes a cause-specific model for every event type. A second Fine-Gray model shows what happens to the incidence of the other event.

Counterparts in the lab’s other notes:

- [Competing Risks Data](#def-competing-risks): [competing event in cie](https://morrison-lab.github.io/cie/competing-events.html#def-competing-event) and [competing event in win](https://morrison-lab.github.io/win/chapters/08-selection-bias.html#def-competing-event). Both define the [competing event](#def-competing-risks) itself, and the definition here is of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that result.

- [Cause-Specific Hazard Function](#def-cause-specific-hazard): [cause-specific hazard in cie](https://morrison-lab.github.io/cie/competing-events.html#def-cause-specific-hazard) and [cause-specific hazard in win](https://morrison-lab.github.io/win/chapters/17-causal-survival-analysis.html#def-cause-specific-hazard). Both are [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) for one period of time, not [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). The one in win also conditions on the treatment and on being uncensored, and it leaves out people who had a competing event only if they are coded as [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

- [Cumulative Incidence Function](#def-cumulative-incidence): [cumulative incidence in cie](https://morrison-lab.github.io/cie/competing-events.html#def-cumulative-incidence) and [cumulative incidence (risk) in win](https://morrison-lab.github.io/win/chapters/17-causal-survival-analysis.html#def-survival-risk-hazard-time). The one in win is 1 minus the [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), and its definition does not mention [competing risks](#def-competing-risks). The two definitions match only if a person who has a [competing event](#def-competing-risks) first gets an infinite survival time.

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[3\]

P. M. Grambsch and T. M. Therneau, “Proportional hazards tests and diagnostics based on weighted residuals,” *Biometrika*, vol. 81, no. 3, pp. 515–526, 1994, Available: <https://doi.org/10.1093/biomet/81.3.515>

\[4\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[5\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[6\]

Wiktionary contributors, “Martingale — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/martingale>

\[7\]

Wikipedia contributors, “Martingale (probability theory) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Martingale_(probability_theory)>

\[8\]

Wiktionary contributors, “Deviance — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/deviance>

\[9\]

Wiktionary contributors, “Residual — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/residual>

\[10\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[11\]

E. A. Copelan *et al.*, “Treatment for acute myelocytic leukemia with allogeneic bone marrow transplantation following preparation with BuCy2,” 1991, doi: [10.1182/blood.V78.3.838.838](https://doi.org/10.1182/blood.V78.3.838.838).

\[12\]

Wikipedia contributors, “Time-varying covariate — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Time-varying_covariate>

\[13\]

A. J. Canchola *et al.*, “Cox regression using different time-scales,” *Western Users of SAS Software*, 2003, Available: <https://www.lexjansen.com/wuss/2003/DataAnalysis/i-cox_time_scales.pdf>

\[14\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[15\]

E. Orwoll *et al.*, “Design and baseline characteristics of the osteoporotic fractures in men (MrOS) study – a large observational study of the determinants of fracture in older men,” *Contemporary Clinical Trials*, vol. 26, no. 5, pp. 569–585, 2005, doi: [10.1016/j.cct.2005.04.005](https://doi.org/10.1016/j.cct.2005.04.005).

\[16\]

Wikipedia contributors, “Failure rate — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Hazard_function>

\[17\]

J. P. Fine and R. J. Gray, “A proportional hazards model for the subdistribution of a competing risk,” *Journal of the American Statistical Association*, vol. 94, no. 446, pp. 496–509, 1999, doi: [10.1080/01621459.1999.10474144](https://doi.org/10.1080/01621459.1999.10474144).

\[18\]

Wiktionary contributors, “Subdistribution — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/subdistribution>

\[19\]

Wiktionary contributors, “Hazard — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazard>

\[20\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[21\]

Wiktionary contributors, “Proportional — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/proportional>

\[22\]

Wiktionary contributors, “Hazards — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazards>

\[23\]

P. C. Austin, D. S. Lee, and J. P. Fine, “Introduction to the analysis of survival data in the presence of competing risks,” *Circulation*, vol. 133, no. 6, pp. 601–609, 2016, doi: [10.1161/CIRCULATIONAHA.115.017719](https://doi.org/10.1161/CIRCULATIONAHA.115.017719).

Back to top
