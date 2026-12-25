# Building Cox Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-25: 3:59:38 (UTC)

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
> - the [partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik)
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

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hodg_cox1 <- coxph(
>   formula = surv ~ gtype * dtype + score + wtime,
>   data = hodg2
> )
>
> summary(hodg_cox1)
> #> Call:
> #> coxph(formula = surv ~ gtype * dtype + score + wtime, data = hodg2)
> #> 
> #>   n= 43, number of events= 26 
> #> 
> #>                                  coef exp(coef) se(coef)     z Pr(>|z|)    
> #> gtypeAutologous                0.6394    1.8953   0.5937  1.08   0.2815    
> #> dtypeHodgkins                  2.7603   15.8050   0.9474  2.91   0.0036 ** 
> #> score                         -0.0495    0.9517   0.0124 -3.98  6.8e-05 ***
> #> wtime                         -0.0166    0.9836   0.0102 -1.62   0.1046    
> #> gtypeAutologous:dtypeHodgkins -2.3709    0.0934   1.0355 -2.29   0.0220 *  
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #>                               exp(coef) exp(-coef) lower .95 upper .95
> #> gtypeAutologous                  1.8953     0.5276    0.5920     6.068
> #> dtypeHodgkins                   15.8050     0.0633    2.4682   101.207
> #> score                            0.9517     1.0507    0.9288     0.975
> #> wtime                            0.9836     1.0167    0.9641     1.003
> #> gtypeAutologous:dtypeHodgkins    0.0934    10.7074    0.0123     0.711
> #> 
> #> Concordance= 0.776  (se = 0.059 )
> #> Likelihood ratio test= 32.1  on 5 df,   p=6e-06
> #> Wald test            = 27.2  on 5 df,   p=5e-05
> #> Score (logrank) test = 37.7  on 5 df,   p=4e-07
> ```
>
> Table 1: Summary of Proportional Hazards model for Hodgkins Lymphoma data

## 1.3 Diagnostic graphs for proportional hazards assumption

### 1.3.1 Analysis plan

- **[survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn)** for the four combinations of disease type and graft type.
- **observed (nonparametric) vs. expected (semiparametric) survival** functions. [Figure 2](#fig-km-cph-hodg) shows these curves.
- **complementary log-log survival** for the four groups.

### 1.3.2 Kaplan-Meier survival functions

Show R code

``` downlit
km_model <- survfit(
  formula = surv ~ dtype + gtype,
  data = hodg2
)

library(ggplot2)
library(ggfortify) # registers autoplot.survfit
km_model |>
  autoplot(conf.int = FALSE) +
  theme_bw() +
  theme(
    legend.position = "bottom",
    legend.title = element_blank(),
    legend.text = element_text(size = legend_text_size)
  ) +
  guides(col = guide_legend(ncol = 2)) +
  ylab("Survival probability, S(t)") +
  xlab("Time since transplant (days)")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-km-hodg2-1.png)](building-cox-models_files/figure-html/fig-km-hodg2-1.png "Figure 1: Kaplan-Meier Survival Curves for HOD/NHL and Allo/Auto Grafts")
>
> Figure 1: Kaplan-Meier Survival Curves for HOD/NHL and Allo/Auto Grafts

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

Show R code

``` downlit
km_and_cph |>
  ggplot(aes(x = time, y = surv, col = model)) +
  geom_step() +
  facet_wrap(~strata) +
  theme_bw() +
  ylab("Survival probability, S(t) = P(T > t)") +
  xlab("Survival time (t, days)") +
  theme(legend.position = "bottom")
```

> **NOTE:**
>
> [![Four panels of survival probability against days, each with a Cox model and a Kaplan-Meier step curve. In the Hodgkins allogenic panel both drop to 0 within 100 days. In the others they level off 0.06 to 0.13 apart.](building-cox-models_files/figure-html/fig-km-cph-hodg-1.png)](building-cox-models_files/figure-html/fig-km-cph-hodg-1.png "Figure 2: The Cox model curves follow the Kaplan-Meier curves in some hodg2 groups better than in others.")
>
> Figure 2: The Cox model curves follow the Kaplan-Meier curves in some `hodg2` groups better than in others.

### 1.3.4 Cumulative hazard (log-scale) curves

Also known as “complementary log-log (clog-log) survival curves”. In [Figure 3](#fig-cloglog-na), the Hodgkins allogenic curve stays higher than the others, and the other three curves cross.

Show R code

``` downlit
# draw cumulative hazard against time, both on log-spaced axes,
# so that the ticks are in days and in units of cumulative hazard
# rather than in the logs of those quantities:
# (`text_size` is the legend text size;
# 9 matches `legend_text_size` in r-config)
plot_cloglog <- function(curves, text_size = 9) {
  curves |>
    # log10(0) is not finite, so leave out the time-zero points
    filter(.data$time > 0, .data$cumhaz > 0) |>
    ggplot() +
    aes(x = .data$time, y = .data$cumhaz, col = .data$strata) +
    geom_step(linewidth = .5) +
    theme_bw() +
    scale_x_continuous(
      trans = "log10",
      labels = scales::label_number(drop0trailing = TRUE, big.mark = ","),
      name = "Time since transplant (days, log scale)"
    ) +
    scale_y_continuous(
      trans = "log10",
      labels = scales::label_number(drop0trailing = TRUE, big.mark = ","),
      name = "Cumulative hazard H(t) (log scale)"
    ) +
    theme(legend.position = "bottom", legend.title = element_blank()) +
    guides(
      col =
        guide_legend(
          ncol = 2,
          label.theme = element_text(size = text_size)
        )
    )
}

na_model <- survfit(
  formula = surv ~ dtype + gtype,
  data = hodg2,
  type = "fleming"
)

na_model |>
  fortify(fun = "cumhaz") |>
  # `fortify.survfit()` doesn't name cumhaz correctly:
  rename(cumhaz = surv) |>
  mutate(strata = trimws(strata)) |>
  plot_cloglog()
```

> **NOTE:**
>
> [![Four step curves of cumulative hazard against days since transplant, both on log scales. The Hodgkins allogenic curve starts on day 2 and stays the highest until it ends on day 79. The other three start between days 28 and 42 and cross one another.](building-cox-models_files/figure-html/fig-cloglog-na-1.png)](building-cox-models_files/figure-html/fig-cloglog-na-1.png "Figure 3: Cumulative hazard curves, on log-spaced axes (complementary log-log survival curves) - Nelson-Aalen estimates")
>
> Figure 3: Cumulative hazard curves, on log-spaced axes (complementary log-log survival curves) - Nelson-Aalen estimates

Let’s compare these empirical (i.e., non-parametric) curves with the fitted curves from our [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) model:

Show R code

``` downlit
cox_model |>
  stack_surv_ph() |>
  plot_cloglog()
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-cloglog-ph-1.png)](building-cox-models_files/figure-html/fig-cloglog-ph-1.png "Figure 4: Cumulative hazard curves, on log-spaced axes (complementary log-log survival curves) - PH estimates")
>
> Figure 4: Cumulative hazard curves, on log-spaced axes (complementary log-log survival curves) - PH estimates

Now let’s overlay these [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves. In [Figure 5](#fig-bmt-cumhaz), the two curves are closest in the non-Hodgkins autologous group:

Show R code

``` downlit
na_and_cph <-
  na_model |>
  fortify(fun = "cumhaz") |>
  # `fortify.survfit()` doesn't name cumhaz correctly:
  rename(cumhaz = surv) |>
  mutate(
    surv = exp(-cumhaz),
    strata = trimws(strata)
  ) |>
  mutate(model = "Nelson-Aalen") |>
  bind_rows(stack_surv_ph(cox_model))

na_and_cph |>
  ggplot(
    aes(
      x = time,
      y = cumhaz,
      col = model
    )
  ) +
  geom_step() +
  facet_wrap(~strata) +
  theme_bw() +
  scale_y_continuous(
    trans = "log10",
    name = "Cumulative hazard H(t) (log scale)"
  ) +
  scale_x_continuous(
    trans = "log10",
    name = "Survival time (t, days, log-scale)"
  ) +
  theme(legend.position = "bottom")
```

> **NOTE:**
>
> [![Four panels, one for each disease and graft group, of cumulative hazard against days, both on log scales. Each panel has a Cox model curve and a Nelson-Aalen curve. They are farthest apart for Hodgkins allogenic and nearly coincide for non-Hodgkins autologous.](building-cox-models_files/figure-html/fig-bmt-cumhaz-1.png)](building-cox-models_files/figure-html/fig-bmt-cumhaz-1.png "Figure 5: Observed and expected cumulative hazard curves for hodg2 data (cloglog format)")
>
> Figure 5: Observed and expected cumulative hazard curves for `hodg2` data (cloglog format)

## 1.4 Predictions and Residuals

### 1.4.1 Review: Predictions in Linear Regression

- In [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), we have a linear predictor for each data point $i$

$$\begin{aligned}
\eta_i &= \beta_0+\beta_1x_{1i}+\cdots+\beta_px_{pi}\\
\hat y_i &=\hat\eta_i = \hat\beta_0+\hat\beta_1x_{1i}+\cdots+\hat\beta_px_{pi}\\
y_i &\sim N(\eta_i,\sigma^2)
\end{aligned}$$

- $\hat y_i$ estimates the [conditional mean](https://morrison-lab.github.io/pds/expectation.html#def-cond-expectation) of $y_i$ given the covariate values $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$. This together with the [prediction error](https://morrison-lab.github.io/sds/prediction.html#def-prediction-error) says that we are predicting the distribution of values of $y$.

### 1.4.2 Review: Residuals in Linear Regression

- The usual [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) is $r_i=y_i-\hat y_i$, the difference between the actual value of $y$ and a prediction of its mean.
- The residuals are also the quantities the sum of whose squares is being minimized by the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols)/[MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) estimation.

### 1.4.3 Predictions and Residuals in survival models

- In survival analysis, the equivalent of $y_i$ is the event time $t_i$, which is unknown for the [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) observations.
- The [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) event time can be tricky to calculate:

$$\hat{\text{E}}[T|X=x] = \int_{t=0}^{\infty} \mathop{\hat{\mathbb{S}}}\nolimits(t)dt$$

### 1.4.4 Wide prediction intervals

The nature of time-to-event data results in very wide [prediction intervals](https://morrison-lab.github.io/sds/intro-MLEs.html#def-prediction-interval):

- Suppose a cancer patient is predicted to have a mean lifetime of 5 years after diagnosis and suppose the distribution is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).
- If we want a 95% interval for survival, the lower end is at the 0.025 [percentage point](https://morrison-lab.github.io/pds/random-variables.html#def-quantile-function) of the exponential which is `qexp(.025, rate = 1/5)` = 0.126589 years, or 1/40 of the mean lifetime.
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
  - **[dfbeta](#def-dfbeta)** for influence.

> **NOTE:**
>
> **Definition 1 (Estimated Risk Score)** The [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ depends on the true, unknown coefficient vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. After fitting the model, we estimate it by the **estimated risk score**, which substitutes the fitted coefficients $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}$$

### 1.4.6 Schoenfeld residuals

> **NOTE:**
>
> **Definition 2 (Schoenfeld Residual)** For each subject $i$ who experienced an event (not censored) and for each [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $k$, the **Schoenfeld residual** is defined as [\[2\]](#ref-grambsch1994proportional):
>
> $$r^S_{ik} =
> x_{ik}-\frac{\sum_{j\in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} x_{jk}\,{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}{\sum_{j\in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}$$
>
> where ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ is the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at event time $t_i$ of subject $i$, $x_{jk}$ is the value of predictor $k$ for subject $j$, and ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$ is the estimated risk score ([Definition 1](#def-estimated-risk-score)) for subject $j$.

Intuitively, $r^S_{ik}$ measures how unusual subject $i$’s covariate value is, relative to the risk-weighted average among those at risk when subject $i$ failed. If the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) holds, these residuals should show no systematic trend over time. A trend signals non-proportionality.

We can test for such a trend with the [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) between Schoenfeld residuals and a function of time. The default in [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) uses the [KM survival curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) as a transform, which handles censoring better than raw ranks. The [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) function implements a score test proposed in Grambsch and Therneau [\[2\]](#ref-grambsch1994proportional).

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

Show R code

``` downlit
ggcoxzph(hodg_zph, var = "gtype")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-3-1.png)](building-cox-models_files/figure-html/unnamed-chunk-3-1.png)

#### `dtype`

Show R code

``` downlit
ggcoxzph(hodg_zph, var = "dtype")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-4-1.png)](building-cox-models_files/figure-html/unnamed-chunk-4-1.png)

#### `score`

Show R code

``` downlit
ggcoxzph(hodg_zph, var = "score")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-5-1.png)](building-cox-models_files/figure-html/unnamed-chunk-5-1.png)

#### `wtime`

Show R code

``` downlit
ggcoxzph(hodg_zph, var = "wtime")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-6-1.png)](building-cox-models_files/figure-html/unnamed-chunk-6-1.png)

#### `gtype:dtype`

Show R code

``` downlit
ggcoxzph(hodg_zph, var = "gtype:dtype")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-7-1.png)](building-cox-models_files/figure-html/unnamed-chunk-7-1.png)

#### Conclusions

- By [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html), the Karnofsky score and the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type with disease type show modest but [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) non-proportionality.
- The sample size here is relatively small (26 events in 43 subjects). If the sample size is large, very small amounts of non-proportionality can induce a significant result.
- As time goes on, the [residuals](#def-schoenfeld-residual) trend upward for autologous grafts, and downward for the interaction of autologous graft with Hodgkin’s disease.
- Both the statistical tests and the plots are useful.

## 1.5 Goodness of Fit using the Cox-Snell Residuals

(references: Klein and Moeschberger [\[3\]](#ref-klein2003survival), §11.2, and Dobson and Barnett [\[4\]](#ref-dobson4e), §10.6)

------------------------------------------------------------------------

Suppose that an individual has a survival time $T$ which has [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$, meaning that $\Pr(T> t) = \mathbb{S}(t)$. Then $S(T)$ has a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) on $(0,1)$:

$$\begin{aligned}
\Pr(S(T_i) \le u)
&= \Pr(T_i > S_i^{-1}(u))\\
&= S_i(S_i^{-1}(u))\\
&= u
\end{aligned}$$

------------------------------------------------------------------------

Also, if $U$ has a uniform distribution on $(0,1)$, then what is the distribution of $-\ln(U)$?

------------------------------------------------------------------------

$$\begin{aligned}
\Pr(-\ln(U) < x) &= \Pr(U>{\operatorname{exp}\mathopen{}\left\{-x\right\}\mathclose{}})\\
&= 1-e^{-x}
\end{aligned}$$

which is the [CDF](https://morrison-lab.github.io/pds/random-variables.html#def-cdf) of an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with parameter $\lambda=1$.

> **NOTE:**
>
> **Definition 3 (Cox-Snell generalized residuals)**  
>
> The **Cox-Snell generalized residuals** are defined as:
>
> $$r^{CS}_i \stackrel{\text{def}}{=}\hat {\mathbb{H}}(t_i|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)$$

If the estimate $\hat S_i$ is accurate, $r^{CS}_i$ should have an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t)=1$, which means that these values should look like a censored sample from this exponential distribution.

------------------------------------------------------------------------

Show R code

``` downlit
hodg2 <- hodg2 |>
  mutate(cs = predict(hodg_cox1, type = "expected"))

surv_csr <- survfit(
  data = hodg2,
  formula = Surv(time = cs, event = delta == "dead") ~ 1,
  type = "fleming-harrington"
)

autoplot(surv_csr, fun = "cumhaz") +
  geom_abline(aes(intercept = 0, slope = 1), col = "red") +
  theme_bw()
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-cox-snell-cuhaz-hodg2-1.png)](building-cox-models_files/figure-html/fig-cox-snell-cuhaz-hodg2-1.png "Figure 6: Cumulative Hazard of Cox-Snell Residuals")
>
> Figure 6: Cumulative Hazard of Cox-Snell Residuals

The line with slope 1 and intercept 0 fits the curve relatively well, so we don’t see lack of fit using this procedure.

## 1.6 Martingale Residuals

> **NOTE:**
>
> **Definition 4 (Martingale Residual)** The **martingale residual** for subject $i$ is:
>
> $$r^M_i = \delta_i - r^{CS}_i$$
>
> where $\delta_i = 1$ if subject $i$ experienced the event ($0$ if censored) and $r^{CS}_i = \hat{{\mathbb{H}}}(t_i \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)$ is the Cox-Snell residual ([Definition 3](#def-CS-resid)) [\[3, Sec. 11.3\]](#ref-klein2003survival).

> **NOTE:**
>
> Martingale residuals estimate the excess number of events in the data relative to what the model predicted. They are bounded above by $1$ (a subject who died very early has residual close to $1 - 0 = 1$) but unbounded below (a long-lived censored subject in a high-risk group can have a very large negative residual). This asymmetry makes it harder to spot unexpectedly early deaths, motivating the deviance residual.
>
> We will use martingale residuals to examine the functional forms of [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) covariates.

> **NOTE:**
>
> Originally, a martingale referred to a betting strategy where you bet \$1 on the first play, then you double the bet if you lose and continue until you win. This strategy seems like a sure thing, because at the end of each series when you finally win, you are up \$1. For example, $-1-2-4-8+16=1$. But this assumes that you have infinite resources. Really, you have a large probability of winning \$1, and a small probability of losing everything you have, kind of the opposite of a lottery.
>
> martingale  
> In probability, a **martingale** is a sequence of [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) such that the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the next event at any time is the present observed value, and that no better predictor can be derived even with all past values of the series available. At least to a close approximation, the stock market is a martingale. Under the assumptions of the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model), the martingale residuals ordered in time form a martingale.

### 1.6.1 Using Martingale Residuals

Martingale residuals can be used to examine the functional form of a numeric variable.

- We fit the model without that variable and compute the martingale residuals.
- We then plot these martingale residuals against the values of the variable.
- We can see curvature, or a possible suggestion that the variable can be discretized.

Let’s use this to examine the `score` and `wtime` variables in the `hodg2` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

#### Karnofsky score

Show R code

``` downlit
hodg2 <- hodg2 |>
  mutate(
    mres = hodg_cox1 |>
      update(. ~ . - score) |>
      residuals(type = "martingale")
  )

hodg2 |>
  ggplot(aes(x = score, y = mres)) +
  geom_point() +
  geom_smooth(method = "loess", aes(col = "loess")) +
  geom_smooth(method = "lm", aes(col = "lm")) +
  theme_classic() +
  xlab("Karnofsky Score") +
  ylab("Martingale Residuals") +
  guides(col = guide_legend(title = ""))
```

[![Martingale Residuals vs. Karnofsky Score](building-cox-models_files/figure-html/unnamed-chunk-8-1.png)](building-cox-models_files/figure-html/unnamed-chunk-8-1.png "Martingale Residuals vs. Karnofsky Score")

Martingale Residuals vs. Karnofsky Score

The line is almost straight. It could be some modest transformation of the Karnofsky score would help, but it might not make much difference.

#### Waiting time

Show R code

``` downlit
hodg2$mres <-
  hodg_cox1 |>
  update(. ~ . - wtime) |>
  residuals(type = "martingale")

hodg2 |>
  ggplot(aes(x = wtime, y = mres)) +
  geom_point() +
  geom_smooth(method = "loess", aes(col = "loess")) +
  geom_smooth(method = "lm", aes(col = "lm")) +
  theme_classic() +
  xlab("Waiting Time") +
  ylab("Martingale Residuals") +
  guides(col = guide_legend(title = ""))
```

[![Martingale Residuals vs. Waiting Time](building-cox-models_files/figure-html/unnamed-chunk-9-1.png)](building-cox-models_files/figure-html/unnamed-chunk-9-1.png "Martingale Residuals vs. Waiting Time")

Martingale Residuals vs. Waiting Time

The line could suggest a step function. To see where the drop is, we can look at the largest waiting times and the associated martingale residual.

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

Show R code

``` downlit
hodg_cox1 |> drop1(test = "Chisq")
```

Model summary table with waiting time on continuous scale

Show R code

``` downlit
hodg_cox2 |> drop1(test = "Chisq")
```

Model summary table with dichotomized waiting time

The new model has better (lower) [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic).

## 1.7 Checking for Outliers and Influential Observations

We will check for outliers using the [deviance residuals](#def-deviance-residual). The martingale residuals show excess events or the opposite, but highly skewed, with the maximum possible value being 1, but the smallest value can be very large negative. Martingale residuals can detect unexpectedly long-lived patients, but patients who die unexpectedly early show up only in the deviance residual. Influence will be examined using [dfbeta](#def-dfbeta) in a similar way to [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), or Poisson regression.

### 1.7.1 Deviance Residuals

> **NOTE:**
>
> **Definition 5 (Deviance Residual)**  
>
> The **deviance residual** for subject $i$ is defined as [\[3, Sec. 11.5\]](#ref-klein2003survival), [\[5\]](#ref-wiktionary_deviance), [\[6\]](#ref-wiktionary_residual):
>
> $$\begin{aligned}
> r_i^D &\stackrel{\text{def}}{=}{\operatorname{sign}\mathopen{}\left\{r_i^M\right\}\mathclose{}}\sqrt{-2\mathopen{}\left[r_i^M+\delta_i{\ln\mathopen{}\left(\delta_i-r_i^M\right)\mathclose{}}\right]\mathclose{}}
> \end{aligned}
> \tag{1}$$
>
> where ${\operatorname{sign}\mathopen{}\left\{\cdot\right\}\mathclose{}}$ is the sign function and $r_i^M$ is the [martingale residual](#def-martingale-residual).

The [martingale residual](#def-martingale-residual) $r_i^M$ subtracts the [Cox-Snell residual](#def-CS-resid) $r_i^{CS}$ from $\delta_i$, so subtracting $r_i^M$ from $\delta_i$ gives the Cox-Snell residual back:

$$\delta_i - r_i^M = r_i^{CS}
\tag{2}$$

Substituting [Equation 2](#eq-martingale-cox-snell) into [Equation 1](#eq-deviance-residual) writes the [deviance residual](#def-deviance-residual) with the Cox-Snell residual:

$$r_i^D = {\operatorname{sign}\mathopen{}\left\{r_i^M\right\}\mathclose{}}\sqrt{-2\mathopen{}\left[r_i^M+\delta_i{\ln\mathopen{}\left(r_i^{CS}\right)\mathclose{}}\right]\mathclose{}}
\tag{3}$$

Deviance residuals are roughly centered on 0 with approximate [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 1. By symmetrizing the skewed martingale residuals, they make it equally easy to identify unexpectedly early events (large positive $r^D_i$) and unexpectedly long survival (large negative $r^D_i$).

### 1.7.2 Computing residuals

Show R code

``` downlit
hodg_mart <- residuals(hodg_cox2, type = "martingale")
hodg_dev <- residuals(hodg_cox2, type = "deviance")
hodg_dfb <- residuals(hodg_cox2, type = "dfbeta")
hodg_preds <- predict(hodg_cox2) # linear predictor
```

Show R code

``` downlit
data.frame(lp = hodg_preds, martingale = hodg_mart) |>
  ggplot(aes(x = lp, y = martingale)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Linear Predictor") +
  ylab("Martingale Residual")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-martingale-lp-1.png)](building-cox-models_files/figure-html/fig-martingale-lp-1.png "Figure 7: Martingale Residuals vs. Linear Predictor")
>
> Figure 7: Martingale Residuals vs. Linear Predictor

The largest three [martingale residuals](#def-martingale-residual) in order are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) 1, 29, and 18.

Show R code

``` downlit
data.frame(lp = hodg_preds, deviance = hodg_dev) |>
  ggplot(aes(x = lp, y = deviance)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Linear Predictor") +
  ylab("Deviance Residual")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-deviance-lp-1.png)](building-cox-models_files/figure-html/fig-deviance-lp-1.png "Figure 8: Deviance Residuals vs. Linear Predictor")
>
> Figure 8: Deviance Residuals vs. Linear Predictor

The two largest deviance residuals are observations 1 and 29. Worth examining.

### 1.7.3 dfbeta

> **NOTE:**
>
> **Definition 6 (dfbeta)**  
>
> The **dfbeta** for observation $i$ is the approximate change in the coefficient vector $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ if subject $i$ were removed from the data: $$\text{dfbeta}_i \approx \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{(-i)}$$ computed via a one-step [Newton](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) approximation rather than a full refit [\[3, Sec. 11.6\]](#ref-klein2003survival).

> **NOTE:**
>
> **Definition 7 (dfbetas)** The **dfbetas** for observation $i$ standardizes the dfbeta ([Definition 6](#def-dfbeta)) by the estimated [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of each coefficient: $$\text{dfbetas}_{ik} = \text{dfbeta}_{ik} / {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}$$

A useful rule of thumb is to examine the observations whose dfbeta values stand out from the rest — those whose removal would shift a coefficient the most — analogous to influence diagnostics such as [Cook’s distance](../chapters/linear-model-diagnostics.llms.md#def-cooks-distance) in linear regression.

#### Graft type

Show R code

``` downlit
data.frame(obs = seq_len(nrow(hodg_dfb)), dfbeta = hodg_dfb[, 1]) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta for Graft Type")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-dfbeta-gtype-1.png)](building-cox-models_files/figure-html/fig-dfbeta-gtype-1.png "Figure 9: dfbeta Values by Observation Order for Graft Type")
>
> Figure 9: dfbeta Values by Observation Order for Graft Type

The smallest dfbeta for graft type is observation 1.

#### Disease type

Show R code

``` downlit
data.frame(obs = seq_len(nrow(hodg_dfb)), dfbeta = hodg_dfb[, 2]) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta for Disease Type")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-dfbeta-dtype-1.png)](building-cox-models_files/figure-html/fig-dfbeta-dtype-1.png "Figure 10: dfbeta Values by Observation Order for Disease Type")
>
> Figure 10: dfbeta Values by Observation Order for Disease Type

The smallest two dfbeta values for disease type are observations 1 and 16.

#### Karnofsky score

Show R code

``` downlit
data.frame(obs = seq_len(nrow(hodg_dfb)), dfbeta = hodg_dfb[, 3]) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta for Karnofsky Score")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-dfbeta-score-1.png)](building-cox-models_files/figure-html/fig-dfbeta-score-1.png "Figure 11: dfbeta Values by Observation Order for Karnofsky Score")
>
> Figure 11: dfbeta Values by Observation Order for Karnofsky Score

The two highest dfbeta values for score are observations 1 and 18. The next three are observations 17, 29, and 19. The smallest value is observation 2.

#### Waiting time (dichotomized)

Show R code

``` downlit
data.frame(obs = seq_len(nrow(hodg_dfb)), dfbeta = hodg_dfb[, 4]) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta for Waiting Time > 80 months")
```

> **NOTE:**
>
> [![Points of dfbeta against observation index. Observation 15 is near 0.48 and observation 16 is near 0.20. All others are between -0.21 and 0.09. ](building-cox-models_files/figure-html/fig-dfbeta-wt2-1.png)](building-cox-models_files/figure-html/fig-dfbeta-wt2-1.png "Figure 12: dfbeta Values by Observation Order for Waiting Time (dichotomized)")
>
> Figure 12: dfbeta Values by Observation Order for Waiting Time (dichotomized)

The two large values of dfbeta for dichotomized waiting time are observations 15 and 16. They stand out in [Figure 12](#fig-dfbeta-wt2). This behavior may have to do with the discretization of waiting time.

#### Interaction: graft type and disease type

Show R code

``` downlit
data.frame(obs = seq_len(nrow(hodg_dfb)), dfbeta = hodg_dfb[, 5]) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta for dtype:gtype")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-dfbeta-interaction-1.png)](building-cox-models_files/figure-html/fig-dfbeta-interaction-1.png "Figure 13: dfbeta Values by Observation Order for dtype:gtype")
>
> Figure 13: dfbeta Values by Observation Order for dtype:gtype

The two largest values are observations 1 and 16. The smallest value is observation 35.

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
> Table 2: Observations to Examine by Residuals and Influence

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

Show R code

``` downlit
library(pander)
hodg_cox2 |>
  predict(
    reference = "zero",
    newdata = means |>
      mutate(
        wt2 = "short",
        score = 0
      ),
    type = "lp"
  ) |>
  data.frame("linear predictor" = _) |>
  pander()
```

|                         | linear.predictor |
|:-----------------------:|:----------------:|
| Non-Hodgkins,Allogenic  |        0         |
| Non-Hodgkins,Autologous |      0.6651      |
|   Hodgkins,Allogenic    |      2.327       |
|   Hodgkins,Autologous   |      0.9256      |

Linear Risk Predictors for Lymphoma {.caption-top .table .table-sm .table-striped .small}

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

Show R code

``` downlit
ggcoxzph(hodg_cox2_zph)
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-zph-hodg-cox2-1.png)](building-cox-models_files/figure-html/fig-zph-hodg-cox2-1.png "Figure 14: Scaled Schoenfeld residuals for hodg_cox2")
>
> Figure 14: Scaled Schoenfeld residuals for hodg_cox2

### 1.8.2 Strategy: stratify by disease type

The diagnostics suggest that the [hazard-ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) profile for disease type (and its interaction with graft type) is not constant over time. One remedy is a **stratified Cox model** that allows separate [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard) for each disease type, absorbing between-disease trajectory differences into two free baseline functions, while still estimating proportional effects of graft type, Karnofsky score, and waiting time.

Show R code

``` downlit
hodg_cox3 <- coxph(
  formula = surv ~ gtype + score + wt2 + strata(dtype),
  data = hodg2
)
summary(hodg_cox3)
#> Call:
#> coxph(formula = surv ~ gtype + score + wt2 + strata(dtype), data = hodg2)
#> 
#>   n= 43, number of events= 26 
#> 
#>                    coef exp(coef) se(coef)     z Pr(>|z|)    
#> gtypeAutologous  0.0660    1.0683   0.4631  0.14     0.89    
#> score           -0.0569    0.9447   0.0125 -4.55  5.4e-06 ***
#> wt2long         -1.5150    0.2198   1.0422 -1.45     0.15    
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                 exp(coef) exp(-coef) lower .95 upper .95
#> gtypeAutologous     1.068      0.936    0.4310     2.647
#> score               0.945      1.059    0.9218     0.968
#> wt2long             0.220      4.549    0.0285     1.695
#> 
#> Concordance= 0.77  (se = 0.056 )
#> Likelihood ratio test= 27.9  on 3 df,   p=4e-06
#> Wald test            = 23.6  on 3 df,   p=3e-05
#> Score (logrank) test = 32.4  on 3 df,   p=4e-07
```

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

Show R code

``` downlit
ggcoxzph(hodg_cox3_zph)
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-zph-hodg-cox3-1.png)](building-cox-models_files/figure-html/fig-zph-hodg-cox3-1.png "Figure 15: Scaled Schoenfeld residuals for stratified model hodg_cox3")
>
> Figure 15: Scaled Schoenfeld residuals for stratified model hodg_cox3

Stratifying by disease type does not fix the problem. [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) still rejects [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) for graft type ($p =$ 0.027) and for the whole model ($p =$ 0.041). This model also leaves out the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) of graft type with disease type, so it assumes the same graft-type [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for both diseases.

### 1.8.4 Checking the stratified model: residual diagnostics

Show R code

``` downlit
hodg3_dev <- residuals(hodg_cox3, type = "deviance")
hodg3_dfb <- residuals(hodg_cox3, type = "dfbeta")
hodg3_lp  <- predict(hodg_cox3)
```

Show R code

``` downlit
data.frame(lp = hodg3_lp, deviance = hodg3_dev) |>
  ggplot(aes(x = lp, y = deviance)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  theme_bw() +
  xlab("Linear Predictor") +
  ylab("Deviance Residual")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-deviance-hodg3-1.png)](building-cox-models_files/figure-html/fig-deviance-hodg3-1.png "Figure 16: Deviance residuals vs. linear predictor, hodg_cox3")
>
> Figure 16: Deviance residuals vs. linear predictor, `hodg_cox3`

Show R code

``` downlit
hodg3_dfb_mat <- as.matrix(hodg3_dfb)
colnames(hodg3_dfb_mat) <- names(coef(hodg_cox3))
data.frame(
  obs = rep(seq_len(nrow(hodg3_dfb_mat)), times = ncol(hodg3_dfb_mat)),
  coefficient = rep(colnames(hodg3_dfb_mat), each = nrow(hodg3_dfb_mat)),
  dfbeta = as.vector(hodg3_dfb_mat)
) |>
  ggplot(aes(x = obs, y = dfbeta)) +
  geom_point() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  facet_wrap(~coefficient, scales = "free_y") +
  theme_bw() +
  xlab("Observation Index") +
  ylab("dfbeta")
```

> **NOTE:**
>
> [![](building-cox-models_files/figure-html/fig-dfbeta-hodg3-1.png)](building-cox-models_files/figure-html/fig-dfbeta-hodg3-1.png "Figure 17: dfbeta values for stratified model hodg_cox3")
>
> Figure 17: dfbeta values for stratified model hodg_cox3

Comparing these panels with the subjects flagged earlier from the `hodg_cox2` diagnostics (1, 15, 16, 18, and 29): subjects 1 and 18 remain the most influential observations for the Karnofsky `score` coefficient, and subject 15 is still the most influential for dichotomized waiting time, so stratifying by disease type did not neutralize their leverage on the terms that remain in the model. Subject 16, by contrast, is no longer prominent: its earlier influence acted largely through the graft-by-disease-type [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction), which the stratified model leaves out.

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

Show R code

``` downlit
list(
  "hodg_cox2: gtype*dtype + score + wt2" = hodg_cox2_zph,
  "hodg_cox3: gtype + score + wt2 + strata(dtype)" = hodg_cox3_zph,
  "hodg_cox4: score + wt2 + strata(dtype, gtype)" = hodg_cox4_zph
) |>
  sapply(function(zph) zph$table["GLOBAL", "p"]) |>
  tibble::enframe("Model", "Global test p-value") |>
  knitr::kable(digits = 3)
```

> **NOTE:**
>
> | Model                                          | Global test p-value |
> |:-----------------------------------------------|--------------------:|
> | hodg_cox2: gtype\*dtype + score + wt2          |               0.023 |
> | hodg_cox3: gtype + score + wt2 + strata(dtype) |               0.041 |
> | hodg_cox4: score + wt2 + strata(dtype, gtype)  |               0.230 |
>
> Table 3: The global test rejects proportional hazards for every model except the one with four strata.

We deliberately omit [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) and [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) from this comparison: the [partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) of a stratified model is computed within strata and excludes the between-stratum comparisons that `hodg_cox2`’s partial likelihood includes, so the AIC values of these models are not comparable.

In [Table 3](#tbl-model-compare), [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) rejects [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) for every model except `hodg_cox4`. The trade-off is that `hodg_cox4` gives no [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for disease type or graft type, because their effects are absorbed into the four [baseline hazards](../chapters/proportional-hazards-models.llms.md#def-base-hazard). It also has only 26 deaths or relapses in four strata, so [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) has little [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) to detect non-proportionality that remains.

## 1.9 Stratified survival models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Stratified Cox Models*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-18.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture13StratifiedCoxModels.pdf)) covers the stratified Cox model for the `anderson` leukemia data, where the [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) fails for sex [\[1\]](#ref-rocke2021epi204).

### 1.9.1 Revisiting the leukemia dataset (`anderson`)

We will analyze remission survival times on 42 leukemia patients, half on new treatment, half on standard treatment.

This dataset is the same data as the `drug6mp` data from `KMsurv`, but with two other variables and without the pairing. This version comes from Kleinbaum and Klein [\[7\]](#ref-kleinbaum2012survival) (e.g., p281):

Show R code

``` downlit
anderson_raw <- haven::read_dta(paste0(
  "http://web1.sph.emory.edu/dkleinb/allDatasets/",
  "surv2datasets/anderson.dta"
))
```

Show R code

``` downlit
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

Show R code

``` downlit
anderson_km_model <- survfit(
  formula = surv ~ sex,
  data = anderson
)

anderson_km_model |>
  autoplot(conf.int = FALSE) +
  theme_bw() +
  theme(legend.position = "bottom")
```

[![](building-cox-models_files/figure-html/unnamed-chunk-25-1.png)](building-cox-models_files/figure-html/unnamed-chunk-25-1.png)

The survival curves cross, which indicates a problem in the proportionality assumption by sex.

### 1.9.3 Graph the Nelson-Aalen cumulative hazard

We can also look at the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) on a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) scale (the “cloglog” scale). The curves for the two sexes cross in [Figure 18](#fig-cuhaz-anderson):

Show R code

``` downlit
anderson_na_model <- survfit(
  formula = surv ~ sex,
  data = anderson,
  type = "fleming"
)

anderson_na_model |>
  autoplot(
    fun = "cumhaz",
    conf.int = FALSE
  ) +
  theme_classic() +
  theme(legend.position = "bottom") +
  scale_y_continuous(
    trans = "log10",
    name = "Cumulative hazard H(t) (log scale)"
  ) +
  scale_x_continuous(
    breaks = c(1, 2, 5, 10, 20, 50),
    trans = "log"
  )
```

> **NOTE:**
>
> [![Step curves of cumulative hazard against weeks, both on log scales. The male curve is higher until week 12, and the female curve is higher after that.](building-cox-models_files/figure-html/fig-cuhaz-anderson-1.png)](building-cox-models_files/figure-html/fig-cuhaz-anderson-1.png "Figure 18: Cumulative hazard (cloglog scale) for anderson data")
>
> Figure 18: Cumulative hazard (cloglog scale) for `anderson` data

This issue can be fixed by using strata or possibly by other model alterations.

### 1.9.4 The Stratified Cox Model

- In a stratified Cox model, each stratum, defined by one or more factors, has its own [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${\mathbb{h}}_0(t)$.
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
> **Definition 8 (Covariate-by-time interaction in a Cox model)**  
>
> A **covariate-by-time interaction** is a term in the [exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) of a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model). It multiplies a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), $x_j$, by a chosen function of time, $g(t)$, and by its own [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\gamma$ [\[8, Sec. 3.5.1\]](#ref-therneau2026survival):
>
> $${\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{\mathbb{h}}_0(t) \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}
> \tag{4}$$

> **NOTE:**
>
> **Theorem 1 (A covariate-by-time interaction makes the hazard ratio depend on time)** Suppose a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) has an [interaction](#def-ph-time-interaction) between the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $x_j$ and a function of time, $g(t)$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two [covariate patterns](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) that differ only in $x_j$, with $x_j = x^*_j + 1$. Then the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between them depends on time through $g(t)$:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\beta_j + \gamma \cdot g(t)\right\}\mathclose{}}
> \tag{5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{{\mathbb{h}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\mathbb{h}}(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> \\ &\quad \text{(definition of the hazard ratio)}
> \\ &= \frac{{\mathbb{h}}_0(t) \cdot {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}}{{\mathbb{h}}_0(t) \cdot {\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}}
> \\ &\quad \text{(model with a time interaction)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t)\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}}
> \\ &\quad \text{(cancel the baseline hazard)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \gamma \cdot x_j \cdot g(t) - \gamma \cdot x^*_j \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(quotient of exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \gamma \cdot (x_j - x^*_j) \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(factor out the coefficients)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\beta_j + \gamma \cdot g(t)\right\}\mathclose{}}
> \\ &\quad \text{(the patterns differ by 1, in the covariate } x_j \text{ only)}
> \end{aligned}
> \tag{6}$$

> **NOTE:**
>
> **Example 1 (Sex and leukemia relapse)**  
>
> Show R code
>
> ``` downlit
> zph_before <- survival::cox.zph(anderson_cox1)$table
> ```
>
> For the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), `cox.zph(anderson_cox1)` flagged sex ($p = 0.02$). The remedy tried here is an [interaction](#def-ph-time-interaction) between male sex and the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of time. In [Equation 4](#eq-ph-time-interaction), this choice is $g(t) = {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$.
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
> By [Theorem 1](#thm-ph-time-interaction-hr), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for male versus female patients at week $t$ is
>
> $$\hat{\text{ϙ}}_{{\mathbb{h}}}(t) = {\operatorname{exp}\mathopen{}\left\{4.31 - 2.01 \cdot {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}\right\}\mathclose{}}
> \tag{7}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is about 18 at week 2 and 0.28 at week 16. It crosses 1 between weeks 8 and 9 ([Figure 19](#fig-anderson-sex-hr)). The [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is wide, because only 30 patients relapsed.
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
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Estimated hazard ratio, on a log scale, against weeks since remission. The curve falls from about 74 at week 1, crosses 1 between weeks 8 and 9, and ends near 0.14 at week 23, inside a wide confidence band.](building-cox-models_files/figure-html/anderson-sex-hr-plot-1.png)](building-cox-models_files/figure-html/anderson-sex-hr-plot-1.png "Figure 19: Estimated relapse hazard ratio for male versus female leukemia patients by week since remission. The band shows pointwise 95% confidence intervals. The model adjusts for treatment and for logwbc, the logarithm of the white blood cell measurement.")
> >
> > Figure 19: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) relapse [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for male versus female leukemia patients by week since remission. The band shows pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The model adjusts for treatment and for `logwbc`, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the white blood cell measurement.
>
> [Table 4](#tbl-anderson-zph) repeats the [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) check for both models. After the change, the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for sex is 0.73. The new model also fits better: the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) for the added term is 6.3 ($p = 0.01$).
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
> > Table 4: [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) from [`cox.zph()`](https://rdrr.io/pkg/survival/man/cox.zph.html) for the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), before and after adding the [interaction](#def-ph-time-interaction) between sex and time. Small p-values suggest nonproportional [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard).

> **NOTE:**
>
> *Remark 1* (Choosing the function of time). In a [covariate-by-time interaction](#def-ph-time-interaction), the analyst chooses the function of time, $g(t)$, and the choice is arbitrary [\[8, Sec. 3.5.1\]](#ref-therneau2026survival). Examples are $t$, ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$, and an [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for times after a cutoff. Unlike [stratification](#the-stratified-cox-model), an [interaction](#def-ph-time-interaction) with time still gives an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

## 1.10 Time-varying covariates

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Time-Dependent Covariates and Multiple Events*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-18.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture14TimeDepVars.pdf)) covers time-dependent covariates in the `bmt` data with the counting-process formulation, and recurrent events in the bladder cancer data with robust variance estimates [\[1\]](#ref-rocke2021epi204).

(adapted from Klein and Moeschberger [\[3\]](#ref-klein2003survival), §9.2)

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

This dataset comes from the Copelan et al. [\[9\]](#ref-copelan1991treatment) study of allogenic bone marrow transplant therapy for acute myeloid leukemia (AML) and acute lymphoblastic leukemia (ALL).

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

- In addition, the time-varying covariates for acute GVHD, chronic GVHD, and platelet recovery may be useful.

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

- A **time-dependent covariate** (“**TDC**”) is a covariate whose value changes during the course of the study.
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
- Thus there are ten event sequences in the data set: None, A, C, P, AC, AP, PA, PC, APC, and PAC.
- In general, there could be as many as $1+3+(3)(2)+6=16$ sequences, but six of them do not occur in this data set: CA, CP, ACP, CAP, CPA, and PCA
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

Show R code

``` downlit
bmt1$mres <-
  bmt_coxph_TF |>
  update(. ~ . - `donor age`) |>
  residuals(type = "martingale")

bmt1 |>
  ggplot(aes(x = `donor age`, y = mres)) +
  geom_point() +
  geom_smooth(method = "loess", aes(col = "loess")) +
  geom_smooth(method = "lm", aes(col = "lm")) +
  theme_classic() +
  xlab("Donor age") +
  ylab("Martingale Residuals") +
  guides(col = guide_legend(title = ""))
```

[![Martingale residuals for Donor age](building-cox-models_files/figure-html/unnamed-chunk-39-1.png)](building-cox-models_files/figure-html/unnamed-chunk-39-1.png "Martingale residuals for Donor age")

Martingale residuals for `Donor age`

A more complex functional form for `donor age` seems warranted; left as an exercise for the reader.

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

## 1.11 Recurrent Events

(Adapted from Kleinbaum and Klein [\[7\]](#ref-kleinbaum2012survival), Ch 8)

- Sometimes an appropriate analysis requires consideration of recurrent events.
- A patient with arthritis may have more than one flareup. The same is true of many recurring-remitting diseases.
- In this case, we have more than one line in the data frame, but each line may have an event.
- We have to use a “robust” [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) to account for [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of time-to-events within a patient.

### 1.11.1 Bladder Cancer Data Set

The bladder cancer dataset from Kleinbaum and Klein [\[7\]](#ref-kleinbaum2012survival) contains recurrent event outcome information for eighty-six cancer patients followed for the recurrence of bladder cancer tumor after transurethral surgical excision (Byar and Green 1980). The exposure of interest is the effect of the drug treatment of thiotepa. Control variables are the initial number and initial size of tumors. The data layout is suitable for a counting processes approach.

This drug is still a possible choice for some patients. Another therapeutic choice is Bacillus Calmette-Guerin (BCG), a live bacterium related to cow tuberculosis.

#### Data dictionary

| Variable   | Definition                                         |
|------------|----------------------------------------------------|
| `id`       | Patient unique ID                                  |
| `status`   | for each time interval: 1 = recurred, 0 = censored |
| `interval` | 1 = first recurrence, etc.                         |
| `intime`   | \``tstop - tstart` (all times in months)           |
| `tstart`   | start of interval                                  |
| `tstop`    | end of interval                                    |
| `tx`       | treatment code, 1 = thiotepa                       |
| `num`      | number of initial tumors                           |
| `size`     | size of initial tumors (cm)                        |

Variables in the `bladder` dataset {.caption-top .table}

- There are 85 patients and 190 lines in the dataset, meaning that many patients have more than one line.
- Patient 1 with 0 observation time was removed.
- Of the 85 patients, 47 had at least one recurrence and 38 had none.
- 18 patients had exactly one recurrence.
- There were up to 4 recurrences in a patient.
- Of the 190 intervals, 112 terminated with a recurrence and 78 were [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

#### Different intervals for the same patient are correlated.

- Is the effective sample size 47 or 112? This difference might narrow [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) by as much as a factor of $\sqrt{112/47}=1.54$

- What happens if I have 5 treatment and 5 control values and want to do a [t-test](https://morrison-lab.github.io/sds/basic-statistical-methods.html#sec-two-sample-t-test) and I then duplicate the 10 values as if the sample size was 20? This falsely narrows confidence intervals by a factor of $\sqrt{2}=1.41$.

Show R code

``` downlit
bladder <-
  paste0(
    "http://web1.sph.emory.edu/dkleinb/allDatasets",
    "/surv2datasets/bladder.dta"
  ) |>
  read_dta() |>
  as_tibble()

bladder <- bladder[-1, ] # remove subject with 0 observation time
print(bladder)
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

See Canchola et al. [\[10\]](#ref-canchola2003cox).

# 2 Competing Risks

This section is adapted from [\[11, Ch. 6\]](#ref-vittinghoff2e).

### 2.0.1 What Are Competing Risks?

> **NOTE:**
>
> **Definition 9 (Competing Risks Data)** **Competing risks data** arise when multiple events can occur, and follow-up can end due to occurrence of one or more of those types of events, precluding observation of at least one of the other event types.

Competing risks are common in medical research. For example, in a study of bone fracture risk in elderly men, participants may:

- Experience the event of interest (fracture)
- Die before experiencing a fracture (competing event)
- Be lost to follow-up or reach the end of the study period ([censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor))

#### Why Competing Risks Matter

When analyzing time-to-event data, standard survival analysis methods make assumptions about censoring. The **independent censoring assumption** assumes that the future risk of censored observations can be represented by those who remain under follow-up.

This assumption is reasonable for:

- Administrative censoring (end of study)
- Loss to follow-up (if unrelated to outcome risk)

However, this assumption is questionable for competing events like death, because:

1.  We cannot extrapolate beyond participant lifetimes
2.  Death fundamentally alters the risk set for the primary outcome
3.  Projecting to a setting “without death” creates a hypothetical population

#### Approaches to Analyzing Competing Risks Data

Two main approaches exist for analyzing competing risks:

1.  **Elimination approach**: Extrapolates to a scenario where a competing event is not possible (appropriate for losses to follow-up)

2.  **Accommodation approach**: Acknowledges and allows for the competing risks in the analysis (appropriate for death and other true competing events)

### 2.0.2 Notation for Competing Risks

We denote competing risks outcome data using two variables:

- $Y$: time of the first observed event of any type
- $\delta = k$: if the $k$-th event type occurs first

where each of the $K$ possible types of failure are denoted by a numerical code.

**Example coding scheme:**

- 0: loss to follow-up (censored)
- 1: event of interest (e.g., fracture)
- 2: competing event (e.g., death)

A participant followed for 18 months who dies before experiencing a fracture would have $Y = 18$ months and $\delta = 2$.

### 2.0.3 Summaries for Competing Risks Data

#### Cause-Specific Hazard Functions

> **NOTE:**
>
> **Definition 10 (Cause-Specific Hazard Function)**  
>
> Let $T$ be the time of a participant’s first event of any type. The **cause-specific hazard function** for event type $k$, denoted ${\mathbb{h}}_k(t)$, is the part of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at time $t$ that comes from events of type $k$ [\[12\]](#ref-wikipedia_hazard_function):
>
> $${\mathbb{h}}_k(t) \stackrel{\text{def}}{=}\mathbb{p}(T = t, \text{ the event has type } k \mid T \ge t) \tag{8}$$
>
> It is the short-term [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) at which participants experience the onset of the $k$-th event among those who have not yet experienced the event of interest or a competing event prior to time $t$.

**Key properties:**

- The numerator counts only events of type $k$
- The denominator includes all participants who could have developed the event by time $t$
- Reduces to the ordinary [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) when there is only one failure type

**Estimation:**

To estimate and model cause-specific hazard functions:

1.  Set up data as ordinary survival data
2.  Define the $k$-th failure type as the only “event”
3.  Treat all competing causes (including death) as “censored”

You can then examine [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) effects on the cause-specific hazard using standard [Cox proportional hazards models](../chapters/proportional-hazards-models.llms.md#def-ph-model).

#### Cumulative Incidence Functions

> **NOTE:**
>
> **Definition 11 (Cumulative Incidence Function)** The **cumulative incidence function** (CIF) for cause type $k$ at time $t$, denoted $F_k(t)$, is the proportion of the population who have experienced the $k$-th event prior to time $t$.

The cumulative incidence function:

- Measures the prevalence of a particular event at each time $t$
- Accounts for all competing risks
- Differs from cause-specific hazards in how it treats competing events

**Interpretation (MrOS study):**

In the MrOS study, at 5 years of follow-up:

- 8% of men had experienced a hip fracture
- 9.3% had died without a fracture
- 82.7% remained alive without fracture

### 2.0.4 Estimation of Cumulative Incidence

The cumulative incidence at time $t$ is calculated as:

$$\hat{F}_k(t) = \sum_{t_i \le t} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} \times \frac{d_{ki}}{n_i}$$

where:

- $t_i$ are the ordered event times
- $d_{ki}$ is the number of type-$k$ events at time $t_i$
- $n_i$ is the [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time $t_i$
- ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}$ is the [Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) of event-free survival just before time $t_i$

The estimation proceeds in steps:

1.  Calculate the overall event-free probability at each time point using the Kaplan-Meier method (combining all event types)
2.  For each time interval, calculate the probability of a new type-$k$ event as:
    - Probability of being event-free at the start of the interval
    - Times the rate of type-$k$ events during the interval
3.  The cumulative incidence is the cumulative sum of these time-specific probabilities

#### Numerical Example: MrOS Study

The `mros` dataset from the `rmb` package contains data from the Osteoporotic Fractures in Men (MrOS) study [\[13\]](#ref-orwoll2005design), a prospective cohort study of older men. The outcome variable is coded as:

- 0: censored (no fracture or death during follow-up)
- 1: hip fracture (event of interest)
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
>   theme_bw() +
>   theme(legend.position = "bottom")
> ```
>
> [![Two step curves that rise from zero over six years of follow-up, each with a shaded band. The curves for hip fracture and death without fracture cross near year 3. By year 6 the death curve is clearly higher.](building-cox-models_files/figure-html/unnamed-chunk-52-1.png)](building-cox-models_files/figure-html/unnamed-chunk-52-1.png "Figure 20: Both cumulative incidences in the MrOS study rise steadily over six years. Bands show pointwise 95% confidence intervals.")
>
> Figure 20: Both [cumulative incidences](#def-cumulative-incidence) in the MrOS study rise steadily over six years. Bands show pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

In [Figure 20](#fig-mros-cif), the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at 5 years of follow-up are:

- 8.0% (95% CI: 7.4%, 8.8%) for hip fracture
- 9.3% (95% CI: 8.6%, 10.1%) for death without fracture

These two cumulative incidences sum to less than the overall event probability because many men are still event-free at 5 years.

#### Naive vs. Proper Cumulative Incidence

A naive approach treats competing events as censored and uses the standard Kaplan-Meier method: $1 - {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$. This naive Kaplan-Meier approach overestimates the true cumulative incidence because it assumes censored individuals (including those who died) have the same risk as those still event-free.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # Naive KM estimate for fracture (treating death as censored)
> naive_df <- survfit(Surv(years, status == 1) ~ 1, data = mros_data) |>
>   broom::tidy() |>
>   mutate(
>     method = "Naive KM",
>     # risk is 1 - survival; the two confidence limits trade places
>     across(c(estimate, conf.low, conf.high), \(x) 1 - x)
>   )
> proper_df <- cif_df |>
>   filter(state == "1") |>
>   mutate(method = "Proper CIF")
>
> ggplot(bind_rows(naive_df, proper_df)) +
>   aes(x = time, y = estimate, color = method, fill = method) +
>   geom_ribbon(
>     aes(ymin = conf.high, ymax = conf.low),
>     alpha = 0.2,
>     color = NA
>   ) +
>   geom_step() +
>   coord_cartesian(xlim = c(0, 6), ylim = c(0, 0.15)) +
>   labs(
>     x = "Years of follow-up",
>     y = "Estimated probability of fracture",
>     color = "Method", fill = "Method"
>   ) +
>   theme_bw() +
>   theme(legend.position = "bottom")
> ```
>
> [![Two step curves for hip fracture that rise from zero over six years, each with a shaded band. The naive Kaplan-Meier curve separates slowly from the cumulative incidence curve and is above it by year 6.](building-cox-models_files/figure-html/unnamed-chunk-53-1.png)](building-cox-models_files/figure-html/unnamed-chunk-53-1.png "Figure 21: The naive estimate of fracture risk in the MrOS study rises above the cumulative incidence. Bands show pointwise 95% confidence intervals.")
>
> Figure 21: The naive [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of fracture [risk](https://morrison-lab.github.io/sds/categorical-tests.html#def-outcome-risk) in the MrOS study rises above the [cumulative incidence](#def-cumulative-incidence). Bands show pointwise 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

In [Figure 21](#fig-mros-cif-vs-naive), the naive KM curve overestimates the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of fracture because it imagines a hypothetical world without competing mortality. The proper CIF curve represents the actual clinical probability of experiencing a fracture.

### 2.0.5 Modeling Competing Risks

When analyzing competing risks data with predictors, two main approaches are available:

#### Cause-Specific Hazards Models

Fit separate Cox models for each event type, treating other event types as censored:

**Advantages:**

- Standard software can be used
- Straightforward interpretation of [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio)
- Can assess effects on each failure type separately

**Limitations:**

- Results do not directly estimate cumulative incidence
- Interpretation can be challenging when effects differ across event types

#### Subdistribution Hazards Models (Fine-Gray Model)

An alternative approach directly models the [cumulative incidence function](#def-cumulative-incidence) [\[14\]](#ref-fine1999proportional).

> **NOTE:**
>
> **Definition 12 (Subdistribution hazard)**  
>
> Let $T$ be the time of a participant’s first event of any type. Let $T_k^*$ equal $T$ if that event has type $k$, and $\infty$ if it has any other type. The **subdistribution hazard** for event type $k$, denoted ${\mathbb{h}}_k^*(t)$, is the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $T_k^*$ [\[14\]](#ref-fine1999proportional), [\[15\]](#ref-wiktionary_subdistribution), [\[16\]](#ref-wiktionary_hazard):
>
> $${\mathbb{h}}_k^*(t) \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T_k^* = t \mid T_k^* \ge t\right)\mathclose{}}}
> \tag{9}$$
>
> Its [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) includes the participants who haven’t had an event before time $t$, and also those who have already had a [competing event](#def-competing-risks).

> **NOTE:**
>
> **Example 2 (Two hazards of fracture among 10 men)**  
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
> Follow 10 men with nobody [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). In year 1, 2 men die without a fracture. In year 2, 1 man has a hip fracture. For year 2:
>
> - the [cause-specific hazard](#def-cause-specific-hazard) of fracture is $1/8 = 0.125$ per year, because 8 men are still alive without a fracture;
> - the [subdistribution hazard](#def-subdist-hazard) of fracture is $1/10 = 0.1$ per year, because the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) still includes the 2 men who died.

> **NOTE:**
>
> **Theorem 2 (The subdistribution hazard determines the cumulative incidence)** Let the first event time $T$ be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) and positive. Then at every time $t$ when some people haven’t had an event of type $k$ ($F_k(t) < 1$), the [cumulative incidence](#def-cumulative-incidence) of event type $k$ depends only on the [subdistribution hazard](#def-subdist-hazard) for type $k$ [\[14\]](#ref-fine1999proportional):
>
> $$F_k(t) = 1 - {\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_k^*(u) \, du\right\}\mathclose{}}
> \tag{10}$$

> **NOTE:**
>
> *Proof*. The time $T_k^*$ in [Definition 12](#def-subdist-hazard) is at most $t$ exactly when an event of type $k$ comes first and happens by time $t$. So the [cumulative incidence](#def-cumulative-incidence) is $F_k(t) = {\Pr\mathopen{}\left(T_k^* \le t\right)\mathclose{}}$. The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of $T_k^*$ is therefore $1 - F_k(t)$. Let $f_k(t)$ be the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of $F_k(t)$. [The hazard is the density divided by the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv):
>
> $$\begin{aligned}
> {\mathbb{h}}_k^*(u)
> &= \frac{f_k(u)}{1 - F_k(u)}
> && \text{(density over survival)}
> \\
> &= -\frac{\partial}{\partial u} {\operatorname{log}\mathopen{}\left\{1 - F_k(u)\right\}\mathclose{}}
> && \text{(chain rule)}
> \end{aligned}
> \tag{11}$$
>
> Now [integrate](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) from 0 to $t$:
>
> $$\begin{aligned}
> \int_0^t {\mathbb{h}}_k^*(u) \, du
> &= -\int_0^t \frac{\partial}{\partial u} {\operatorname{log}\mathopen{}\left\{1 - F_k(u)\right\}\mathclose{}} \, du
> && \text{(substitute)}
> \\
> &= -\mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - F_k(t)\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - F_k(0)\right\}\mathclose{}}\right]\mathclose{}
> && \text{(fundamental theorem)}
> \\
> &= -\mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - F_k(t)\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}\right]\mathclose{}
> && (F_k(0) = 0)
> \\
> &= -{\operatorname{log}\mathopen{}\left\{1 - F_k(t)\right\}\mathclose{}}
> && ({\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0)
> \end{aligned}
> \tag{12}$$
>
> Finally, solve for $F_k(t)$:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{1 - F_k(t)\right\}\mathclose{}} &= -\int_0^t {\mathbb{h}}_k^*(u) \, du
> && \text{(multiply by } -1)
> \\
> 1 - F_k(t) &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_k^*(u) \, du\right\}\mathclose{}}
> && \text{(exponentiate)}
> \\
> F_k(t) &= 1 - {\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_k^*(u) \, du\right\}\mathclose{}}
> && \text{(rearrange)}
> \end{aligned}
> \tag{13}$$

> **NOTE:**
>
> **Example 3 (The average subdistribution hazard of fracture in the MrOS study)**  
>
> Show R code
>
> ``` downlit
> fracture_pct <- round(100 * fracture_cif_five_yr, 1)
> average_subdist <- -log(1 - fracture_pct / 100) / 5
> ```
>
> At 5 years, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative incidence](#def-cumulative-incidence) of hip fracture is 8%. By [Theorem 2](#thm-subdist-cif), the average [subdistribution hazard](#def-subdist-hazard) over those 5 years is $-{\operatorname{log}\mathopen{}\left\{1 - 0.08\right\}\mathclose{}} / 5 = 0.0167$ per year.
>
> Putting the [cause-specific hazard](#def-cause-specific-hazard) in place of the subdistribution hazard in [Equation 10](#eq-subdist-cif) would give the naive curve in [Figure 21](#fig-mros-cif-vs-naive), which is too high.

> **NOTE:**
>
> **Theorem 3 (The subdistribution hazard is the cause-specific hazard, shrunk by the share who are event-free)** Let the first event time $T$ be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), with [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$. At every time $t$ when some people are still event-free ($\mathbb{S}(t) > 0$), the [subdistribution hazard](#def-subdist-hazard) and the [cause-specific hazard](#def-cause-specific-hazard) for event type $k$ are related by:
>
> $${\mathbb{h}}_k^*(t) = {\mathbb{h}}_k(t) \cdot \frac{\mathbb{S}(t)}{1 - F_k(t)}
> \tag{14}$$
>
> The [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) is the share who are event-free, among everyone who hasn’t had an event of type $k$. It is at most 1.

> **NOTE:**
>
> *Proof*. First, express the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $f_k(t)$ of events of type $k$ in terms of the [cause-specific hazard](#def-cause-specific-hazard):
>
> $$\begin{aligned}
> f_k(t)
> &= \mathbb{p}(T = t, \text{ type } k)
> && \text{(density of type } k)
> \\
> &= \mathbb{p}(T = t, \text{ type } k, T \ge t)
> && (T = t \text{ gives } T \ge t)
> \\
> &= {{\mathbb{p}\mathopen{}\left(T = t, \text{ type } k \mid T \ge t\right)\mathclose{}}} \cdot {\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}
> && \text{(multiplication rule)}
> \\
> &= {\mathbb{h}}_k(t) \cdot {\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}
> && \text{(cause-specific hazard)}
> \\
> &= {\mathbb{h}}_k(t) \cdot \mathbb{S}(t)
> && (T \text{ is continuous})
> \end{aligned}
> \tag{15}$$
>
> Then divide by the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of $T_k^*$, as in [Equation 11](#eq-subdist-log-deriv):
>
> $$\begin{aligned}
> {\mathbb{h}}_k^*(t)
> &= \frac{f_k(t)}{1 - F_k(t)}
> && \text{(density over survival)}
> \\
> &= \frac{{\mathbb{h}}_k(t) \cdot \mathbb{S}(t)}{1 - F_k(t)}
> && \text{(substitute)}
> \\
> &= {\mathbb{h}}_k(t) \cdot \frac{\mathbb{S}(t)}{1 - F_k(t)}
> && \text{(regroup)}
> \end{aligned}
> \tag{16}$$
>
> The people who are event-free are among those who haven’t had an event of type $k$. So the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) of the last [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) is at most its [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator), and the fraction is at most 1.

> **NOTE:**
>
> **Example 4 (The 10 men again)**  
>
> In [Example 2](#exm-subdist-hazard), 8 of the 10 men are event-free at the start of year 2, and nobody has had a fracture yet. Treat each year’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) as constant. The share changes a little during the year, so use its value at the start. The share in [Theorem 3](#thm-subdist-cause) is $8/10 = 0.8$. The [cause-specific hazard](#def-cause-specific-hazard) times this share is the [subdistribution hazard](#def-subdist-hazard): $0.125 \times 0.8 = 0.1$ per year.

> **NOTE:**
>
> **Definition 13 (Fine-Gray model, proportional subdistribution hazards model)**  
>
> The **Fine-Gray model**, also called the **proportional subdistribution hazards model**, for event type $k$ is a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for the [subdistribution hazard](#def-subdist-hazard) [\[14\]](#ref-fine1999proportional), [\[15\]](#ref-wiktionary_subdistribution), [\[17\]](#ref-wiktionary_model), [\[18\]](#ref-wiktionary_proportional), [\[19\]](#ref-wiktionary_hazards):
>
> $${\mathbb{h}}_k^*(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{\mathbb{h}}_{k,0}^*(t) \cdot {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{17}$$
>
> Here ${\mathbb{h}}_{k,0}^*(t)$ is the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) subdistribution hazard. As in a Cox model, the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two people’s subdistribution hazards doesn’t change over time.

The Fine-Gray model:

- Models the [cumulative incidence](#def-cumulative-incidence) through its [subdistribution hazard](#def-subdist-hazard)
- Keeps participants who experience competing events in the risk set
- Requires specialized software (e.g., `cmprsk` package in R)

> **NOTE:**
>
> **Example 5 (Low bone density, hip fracture, and death in the MrOS study)**  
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
> Compare the men in the lowest third of bone mineral density (`bmd3 == 1`) with the other men. The [`crr()`](https://rdrr.io/pkg/cmprsk/man/crr.html) function in the `cmprsk` package fits the [Fine-Gray model](#def-fine-gray). The [ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for hip fracture are:
>
> - 2.58 (95% CI: 2.18, 3.06) for the [cause-specific hazard](#def-cause-specific-hazard);
> - 2.53 (95% CI: 2.14, 3.00) for the [subdistribution hazard](#def-subdist-hazard).
>
> The ratios for death without fracture are:
>
> - 1.26 (95% CI: 1.07, 1.47) for the cause-specific hazard;
> - 1.18 (95% CI: 1.00, 1.38) for the subdistribution hazard.
>
> [Figure 22](#fig-fine-gray-mros) compares the Fine-Gray models with the [cumulative incidences](#def-cumulative-incidence) from [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html). For hip fracture, the model’s curve for each group nearly covers the curve without a model. For death without fracture, the model’s two curves are closer together in the first few years than the curves without a model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > event_names <- c(fracture = "Hip fracture", death = "Death without fracture")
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
> >   theme_bw() +
> >   theme(legend.position = "bottom", legend.box = "vertical")
> > ```
> >
> > [![Two panels of rising step curves over six years of follow-up. In the hip fracture panel, the curves for the lowest third of bone density rise more than twice as high as the curves for the other men, and each solid line nearly covers its dashed line. In the panel for death without fracture, the two groups are close, with the lowest third a little higher. There the dashed lines are further apart than the solid lines in the first few years.](building-cox-models_files/figure-html/fine-gray-mros-plot-1.png)](building-cox-models_files/figure-html/fine-gray-mros-plot-1.png "Figure 22: Cumulative incidences of hip fracture and of death without fracture in the MrOS study, by bone mineral density.  Solid lines come from the two Fine-Gray models. Dashed lines are estimates without a model.")
> >
> > Figure 22: [Cumulative incidences](#def-cumulative-incidence) of hip fracture and of death without fracture in the MrOS study, by bone mineral density. Solid lines come from the two [Fine-Gray models](#def-fine-gray). Dashed lines are [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) without a model.

> **NOTE:**
>
> **Corollary 1 (A Fine-Gray model’s hazard ratio gives the direction of the change in cumulative incidence)** This result follows from [Theorem 2](#thm-subdist-cif), and needs the same conditions. In the [Fine-Gray model](#def-fine-gray), let $F_{k,0}(t)$ be the [cumulative incidence](#def-cumulative-incidence) for someone with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$. Then for every [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$F_k(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 1 - \mathopen{}\left\{1 - F_{k,0}(t)\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \tag{18}$$
>
> Someone whose [subdistribution hazard](#def-subdist-hazard) is above the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) has a cumulative incidence of at least $F_{k,0}(t)$ at every time, and someone whose subdistribution hazard is below it has one of at most $F_{k,0}(t)$.

> **NOTE:**
>
> *Proof*. Apply [Theorem 2](#thm-subdist-cif) to people with [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> 1 - F_k(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_k^*(u \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \, du\right\}\mathclose{}}
> \\ &\quad \text{(cumulative incidence from the subdistribution hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_{k,0}^*(u) \cdot {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \, du\right\}\mathclose{}}
> \\ &\quad \text{(Fine-Gray model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \cdot \int_0^t {\mathbb{h}}_{k,0}^*(u) \, du\right\}\mathclose{}}
> \\ &\quad \text{(factor out what doesn't depend on } u)
> \\
> &= \mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_{k,0}^*(u) \, du\right\}\mathclose{}}\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(power of a power)}
> \\
> &= \mathopen{}\left\{1 - F_{k,0}(t)\right\}\mathclose{}^{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(the same theorem, for } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}})
> \end{aligned}
> \tag{19}$$
>
> Subtract both sides from 1 to get [Equation 18](#eq-fine-gray-cif). Because $1 - F_{k,0}(t)$ is at most 1, raising it to a [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) above 1 makes it no larger, and so makes $F_k(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ no smaller. A power below 1 does the opposite.

> **NOTE:**
>
> **Example 6 (The model’s 5-year fracture incidence for men with low bone density)**  
>
> Show R code
>
> ``` downlit
> base_five <- model_cif |>
>   filter(event == "Hip fracture", group == "Other men", time <= 5) |>
>   slice_max(time)
> base_cif <- round(base_five$estimate, 3)
> fracture_ratio <- round(exp(fine_gray_fits$fracture$coef[[1]]), 2)
> low_cif <- 1 - (1 - base_cif)^fracture_ratio
> # the text says that the risk ratio is the smaller of the two
> stopifnot(low_cif / base_cif < fracture_ratio)
> ```
>
> In [Example 5](#exm-fine-gray-mros), the [Fine-Gray model](#def-fine-gray) gives the other men a 5-year [cumulative incidence](#def-cumulative-incidence) of hip fracture of 0.055, and the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [subdistribution hazards](#def-subdist-hazard) is 2.53. By [Corollary 1](#cor-fine-gray-cif), the men with low bone density have
>
> $$\begin{aligned}
> F_1(5)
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
> \tag{20}$$
>
> The [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio) at 5 years is then 2.42, which is a little below the ratio of subdistribution hazards.

> **NOTE:**
>
> **Example 7 (Fractures pull the subdistribution ratio for death toward 1)**  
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
> In [Example 5](#exm-fine-gray-mros), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for death without fracture is closer to 1 for the [subdistribution hazard](#def-subdist-hazard) than for the [cause-specific hazard](#def-cause-specific-hazard). [Theorem 3](#thm-subdist-cause) shows why. The subdistribution hazard of death is the cause-specific hazard times a share: the event-free men, among all the men who haven’t died without a fracture. At 5 years, this share is:
>
> - 0.855 for the men with low bone density;
> - 0.938 for the other men.
>
> The men with low bone density have more fractures, so fewer of them can still die without one. The share is smaller for them, and the ratio of the two shares is 0.91. This factor is below 1, so it makes the ratio for death smaller.

> **NOTE:**
>
> *Remark 2* (Choosing between cause-specific and subdistribution hazards).
>
> - *To study causes, model the [cause-specific hazards](#def-cause-specific-hazard).* They describe the people who can still have the event, and may suit questions of etiology better [\[20\]](#ref-austin2016introduction).
> - *To predict, or to describe who will have the event, model the [cumulative incidence](#def-cumulative-incidence).* The [Fine-Gray model](#def-fine-gray) is recommended for these questions [\[20\]](#ref-austin2016introduction).
> - *Don’t read a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [subdistribution hazards](#def-subdist-hazard) as a [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio).* By [Corollary 1](#cor-fine-gray-cif), it gives the direction of the change in cumulative incidence. The size of that change also depends on the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard).
> - *If one kind of [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is constant over time, the other usually isn’t.* By [Theorem 3](#thm-subdist-cause), the two [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) differ by a share that changes over time, and usually by different amounts in different groups.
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

P. M. Grambsch and T. M. Therneau, “Proportional hazards tests and diagnostics based on weighted residuals,” *Biometrika*, vol. 81, no. 3, pp. 515–526, 1994, Available: <https://doi.org/10.1093/biomet/81.3.515>

\[3\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[4\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[5\]

Wiktionary contributors, “Deviance — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/deviance>

\[6\]

Wiktionary contributors, “Residual — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/residual>

\[7\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[8\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[9\]

E. A. Copelan *et al.*, “Treatment for acute myelocytic leukemia with allogeneic bone marrow transplantation following preparation with BuCy2,” 1991, doi: [10.1182/blood.V78.3.838.838](https://doi.org/10.1182/blood.V78.3.838.838).

\[10\]

A. J. Canchola *et al.*, “Cox regression using different time-scales,” *Western Users of SAS Software*, 2003, Available: <https://www.lexjansen.com/wuss/2003/DataAnalysis/i-cox_time_scales.pdf>

\[11\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[12\]

Wikipedia contributors, “Failure rate — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Hazard_function>

\[13\]

E. Orwoll *et al.*, “Design and baseline characteristics of the osteoporotic fractures in men (MrOS) study – a large observational study of the determinants of fracture in older men,” *Contemporary Clinical Trials*, vol. 26, no. 5, pp. 569–585, 2005, doi: [10.1016/j.cct.2005.04.005](https://doi.org/10.1016/j.cct.2005.04.005).

\[14\]

J. P. Fine and R. J. Gray, “A proportional hazards model for the subdistribution of a competing risk,” *Journal of the American Statistical Association*, vol. 94, no. 446, pp. 496–509, 1999, doi: [10.1080/01621459.1999.10474144](https://doi.org/10.1080/01621459.1999.10474144).

\[15\]

Wiktionary contributors, “Subdistribution — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/subdistribution>

\[16\]

Wiktionary contributors, “Hazard — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazard>

\[17\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[18\]

Wiktionary contributors, “Proportional — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/proportional>

\[19\]

Wiktionary contributors, “Hazards — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazards>

\[20\]

P. C. Austin, D. S. Lee, and J. P. Fine, “Introduction to the analysis of survival data in the presence of competing risks,” *Circulation*, vol. 133, no. 6, pp. 601–609, 2016, doi: [10.1161/CIRCULATIONAHA.115.017719](https://doi.org/10.1161/CIRCULATIONAHA.115.017719).

Back to top
