# Nonparametric Survival Analysis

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

This chapter [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and compares [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) without assuming a parametric model for the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times.

> **NOTE:**
>
> From the [Introduction to Survival Analysis](../chapters/intro-to-survival-analysis.llms.md) chapter:
>
> - [right censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor)
> - the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) and the [inverse survival function](../chapters/intro-to-survival-analysis.llms.md#def-inv-surv-fn)
> - the [median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival)
> - the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), the [discrete-time hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk), and the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio)
> - the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) and [its relationship to the survival function](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz)

- Mostly, we work without a parametric model.

- The first task is to estimate a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) from data listing survival times, and censoring times for censored data.

- For example one patient may have relapsed at 10 weeks. Another might have been followed for 32 weeks without a relapse having occurred, so their time is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

- The minimum information we need for each patient is a time and a censoring variable which is 1 if the event occurred at the indicated time and 0 if this recorded time is a censoring time.

> **NOTE:**
>
> **Example 1 (Clinical Trial for Pediatric Acute Leukemia)**
>
> ##### Overview of study
>
> This dataset originates from a clinical trial in 1963 for 6-MP treatment vs. placebo for acute leukemia in 42 children [\[1\]](#ref-freireich1963effect).
>
> - Pairs of children:
>
> - matched by remission status at the time of treatment (`remstat`: `1` = partial, `2` = complete)
>
> - randomized to 6-MP (exit times in `t2`) or placebo (exit times in `t1`)
>
> - Followed until relapse or end of study.
>
> - `t1` and `t2` are times in remission, in weeks.
>
> - All of the placebo group relapsed, but some of the 6-MP group were censored (which means they were still in remission); indicated by `relapse` variable (`0` = censored, `1` = relapse).
>
> - 6-MP = 6-Mercaptopurine (Purinethol) is an anti-cancer (“antineoplastic” or “cytotoxic”) chemotherapy drug used currently for Acute lymphoblastic leukemia (ALL). It is classified as an antimetabolite.
>
> [Table 1](#tbl-drug6mp) shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(KMsurv)
> > data(drug6mp)
> > drug6mp <- drug6mp |> tibble::as_tibble()
> > drug6mp
> > ```
> >
> > Table 1: Times in remission of 42 children with acute leukemia, from the `drug6mp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of the `KMsurv` package.
>
> ##### Data documentation for `drug6mp`
>
> [Table 2](#tbl-drug6mp-dictionary) describes the variables, following the help page ([`?KMsurv::drug6mp`](https://rdrr.io/pkg/KMsurv/man/drug6mp.html)).
>
> > **NOTE:**
> >
> > | Variable | Meaning |
> > |----|----|
> > | `pair` | Number of the pair of children |
> > | `remstat` | Remission status at randomization (1 = partial, 2 = complete) |
> > | `t1` | Time to relapse for the placebo patient, in weeks |
> > | `t2` | Time to relapse or [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) for the 6-MP patient, in weeks |
> > | `relapse` | Relapse [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for the 6-MP patient (0 = censored, 1 = relapse) |
> >
> > Table 2: Variables in the `drug6mp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> The help page gives the times in months, but they are in weeks. Other copies of the same 42 times say so: the `gehan` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `MASS` package [\[2\]](#ref-venables2002modern) and the [`leuk2` data](https://search.r-project.org/CRAN/refmans/bpcp/html/leuk2.html) in the `bpcp` package.
>
> ##### Descriptive Statistics
>
> [Table 3](#tbl-drug6mp-summary) summarizes each variable.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > drug6mp |>
> >   summary() |>
> >   knitr::kable(row.names = FALSE)
> > ```
> >
> > | pair       | remstat      | t1            | t2           | relapse       |
> > |:-----------|:-------------|:--------------|:-------------|:--------------|
> > | Min. : 1   | Min. :1.00   | Min. : 1.00   | Min. : 6.0   | Min. :0.000   |
> > | 1st Qu.: 6 | 1st Qu.:2.00 | 1st Qu.: 4.00 | 1st Qu.: 9.0 | 1st Qu.:0.000 |
> > | Median :11 | Median :2.00 | Median : 8.00 | Median :16.0 | Median :0.000 |
> > | Mean :11   | Mean :1.76   | Mean : 8.67   | Mean :17.1   | Mean :0.429   |
> > | 3rd Qu.:16 | 3rd Qu.:2.00 | 3rd Qu.:12.00 | 3rd Qu.:23.0 | 3rd Qu.:1.000 |
> > | Max. :21   | Max. :2.00   | Max. :23.00   | Max. :35.0   | Max. :1.000   |
> >
> > Table 3: Summary [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) of the `drug6mp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> - The sample mean time in each group is not useful. Some of the 6-MP patients have not relapsed at the time recorded, while all of the placebo patients have relapsed.
> - The median time is not really useful either because so many of the 6-MP patients have not relapsed (12/21).
> - Both are [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias) down in the 6-MP group. Remember that lower times are worse since they indicate sooner recurrence.
>
> ##### Exponential model
>
> - We *can* compute the [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard), assuming an [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential): its [maximum likelihood estimate](../chapters/intro-to-survival-analysis.llms.md#eq-mle-exp) is the number of relapses divided by the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the exit times.
>
> $$\hat{{\lambda}}= \frac{\sum_{i=1}^nD_i}{\sum_{i=1}^nY_i} \tag{1}$$
>
> - For the placebo group, the estimated hazard is just the reciprocal of the sample mean time:
>
> $$\begin{aligned}
> \hat{{\lambda}}_{\text{placebo}}
> &= \frac{\sum_{i=1}^nD_i}{\sum_{i=1}^nY_i}
> \\ &= \frac{\sum_{i=1}^n1}{\sum_{i=1}^nY_i}
> \\ &= \frac{n}{\sum_{i=1}^nY_i}
> \\ &= \frac{1}{\bar{Y}}
> \\ &= \frac{1}{8.666667}
> \\ &= 0.115385
> \end{aligned}
> \tag{2}$$
>
> The unit of this [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is relapses per child-week of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up).
>
> - For the 6-MP group, $\hat{{\lambda}}= 9/359 = 0.025$ relapses per child-week:
>
> $$\begin{aligned}
> \hat{{\lambda}}_{\text{6-MP}}
> &= \frac{\sum_{i=1}^nD_i}{\sum_{i=1}^nY_i}
> \\ &= \frac{9}{359}
> \\ &= 0.02507
> \end{aligned}
> \tag{3}$$
>
> - The estimated hazard in the placebo group is 4.6 times as large as in the 6-MP group (assuming the hazard is constant over time).

# 1 The Kaplan-Meier Product Limit Estimator

Before deriving the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator), we prove [a lemma](#lem-cond-surv-ratio) that its [derivation](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-derivation) relies on. The lemma writes the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of surviving past one time, given [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) past an earlier one, as a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) values.

> **NOTE:**
>
> **Lemma 1.1 (Conditional survival is a ratio of survival function values)** Let $\tau_2$ be a later time than $\tau_1$, that is, $\tau_1 < \tau_2$. Suppose that the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is positive at $\tau_1$, that is, ${\mathbb{S}\mathopen{}\left(\tau_1\right)\mathclose{}} > 0$. Then the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of surviving past $\tau_2$, given [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) past $\tau_1$, is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at the two times:
>
> $${{\Pr\mathopen{}\left(T > \tau_2 \mid T > \tau_1\right)\mathclose{}}} = \frac{{\mathbb{S}\mathopen{}\left(\tau_2\right)\mathclose{}}}{{\mathbb{S}\mathopen{}\left(\tau_1\right)\mathclose{}}}
> \tag{1.1}$$

> **NOTE:**
>
> *Proof*. Everyone who survives past $\tau_2$ has also survived past the earlier time $\tau_1$. So the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that both $T > \tau_2$ and $T > \tau_1$ happen is the event that $T > \tau_2$:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T > \tau_2 \mid T > \tau_1\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(T > \tau_2, \; T > \tau_1\right)\mathclose{}}}{{\Pr\mathopen{}\left(T > \tau_1\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{{\Pr\mathopen{}\left(T > \tau_2\right)\mathclose{}}}{{\Pr\mathopen{}\left(T > \tau_1\right)\mathclose{}}}
> \\ &\quad \text{(} T > \tau_2 \text{ implies } T > \tau_1 \text{)}
> \\ &= \frac{{\mathbb{S}\mathopen{}\left(\tau_2\right)\mathclose{}}}{{\mathbb{S}\mathopen{}\left(\tau_1\right)\mathclose{}}}
> \\ &\quad \text{(definition of the survival function)}
> \end{aligned}
> \tag{1.2}$$

> **NOTE:**
>
> **Example 1.1 (Conditional survival ratio for an exponential lifetime)**
>
> Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$, so that ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-{\lambda}t\right\}\mathclose{}}$. For $\tau_1 < \tau_2$, [Lemma 1.1](#lem-cond-surv-ratio) gives:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T > \tau_2 \mid T > \tau_1\right)\mathclose{}}}
> &= \frac{{\mathbb{S}\mathopen{}\left(\tau_2\right)\mathclose{}}}{{\mathbb{S}\mathopen{}\left(\tau_1\right)\mathclose{}}}
> \\ &\quad \text{(conditional survival ratio)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{-{\lambda}\tau_2\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{-{\lambda}\tau_1\right\}\mathclose{}}}
> \\ &\quad \text{(exponential survival function)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-{\lambda}\tau_2 + {\lambda}\tau_1\right\}\mathclose{}}
> \\ &\quad \text{(quotient of exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-{\lambda}\mathopen{}\left(\tau_2 - \tau_1\right)\mathclose{}\right\}\mathclose{}}
> \\ &\quad \text{(factor out } -{\lambda}\text{)}
> \end{aligned}
> \tag{1.3}$$
>
> This [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) depends only on the elapsed time $\tau_2 - \tau_1$, not on $\tau_1$ itself. This property is the [memoryless property](../chapters/parametric-survival-models.llms.md#thm-exp-memoryless) of the exponential distribution.

## 1.1 Estimating survival in datasets without censoring

When the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) contain no [censored observations](../chapters/intro-to-survival-analysis.llms.md#def-right-censor), we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). We observe every patient’s event time, so for any time $t$ we simply count the fraction of patients whose event time is greater than $t$.

> **NOTE:**
>
> **Definition 1.1 (Empirical survival function without censoring)**
>
> Let $Y_1, \dots, Y_{n}$ be event times with no [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). The **empirical survival function** $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of those event times that are later than $t$:
>
> $$\mathop{\hat{\mathbb{S}}}\nolimits(t) \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n{\mathbb{1}\mathopen{}\left(Y_i > t\right)\mathclose{}} \tag{1.4}$$

> **NOTE:**
>
> **Theorem 1.1 (Empirical survival function and empirical CDF)** Without censoring, the empirical survival function equals one minus the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) $\mathop{\hat{\mathbb{F}}}\nolimits(t)$ of the event times:
>
> $$\mathop{\hat{\mathbb{S}}}\nolimits(t) = 1 - \mathop{\hat{\mathbb{F}}}\nolimits(t) \tag{1.5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \mathop{\hat{\mathbb{S}}}\nolimits(t)
> &= \frac{1}{n} \sum_{i=1}^n{\mathbb{1}\mathopen{}\left(Y_i > t\right)\mathclose{}}
> \\ &\quad \text{(definition of } \mathop{\hat{\mathbb{S}}}\nolimits(t) \text{)}
> \\ &= \frac{1}{n} \sum_{i=1}^n\mathopen{}\left(1 - {\mathbb{1}\mathopen{}\left(Y_i \le t\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(each time is either later than } t \text{ or not)}
> \\ &= \frac{1}{n} \mathopen{}\left(n- \sum_{i=1}^n{\mathbb{1}\mathopen{}\left(Y_i \le t\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(add up the terms)}
> \\ &= 1 - \frac{1}{n} \sum_{i=1}^n{\mathbb{1}\mathopen{}\left(Y_i \le t\right)\mathclose{}}
> \\ &\quad \text{(multiply by } 1 / n\text{)}
> \\ &= 1 - \mathop{\hat{\mathbb{F}}}\nolimits(t)
> \\ &\quad \text{(definition of the empirical CDF)}
> \end{aligned}
> \tag{1.6}$$

$\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is a right-continuous step function that starts at $\mathop{\hat{\mathbb{S}}}\nolimits(0) = 1$ and drops by $d_j/n$ at each distinct event time $t_j$, where $d_j$ is the number of events at $t_j$. Without censoring, [Equation 1.5](#eq-emp-surv-no-cens) matches the [Kaplan-Meier estimator](#def-KM-estimator), as we prove later in [Theorem 1.4](#thm-KM-est-no-cens).

> **NOTE:**
>
> **Example 1.2 (Estimated survival function for placebo arm of 6-MP study)**
>
> In the `drug6mp` dataset ([Example 1](#exm-6mp-leukemia)), all of the placebo patients ($n = 21$) relapsed (exit times `t1`, no censoring), so we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) their [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) using [Definition 1.1](#def-emp-surv-no-cens). [Table 1.1](#tbl-surv-placebo-no-cens) lists the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), and [Figure 1.1](#fig-surv-placebo-no-cens) shows them as a step function that reaches 0 at the last relapse time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(KMsurv)
> > library(dplyr)
> > data(drug6mp)
> >
> > placebo_times <- drug6mp$t1
> > emp_cdf <- ecdf(placebo_times)
> >
> > placebo_surv <-
> >   tibble(t = sort(unique(placebo_times))) |>
> >   mutate(
> >     `n with time > t` = purrr::map_int(t, \(time) sum(placebo_times > time)),
> >     `S-hat(t)` = 1 - emp_cdf(t)
> >   )
> >
> > placebo_surv
> > ```
> >
> > Table 1.1: Empirical survival function $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ for the placebo arm of `drug6mp`
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> >
> > placebo_surv_plot <-
> >   placebo_surv |>
> >   select(t, `S-hat(t)`) |>
> >   add_row(t = 0, `S-hat(t)` = 1, .before = 1)
> >
> > survival_title <- expression("Survival probability, " * hat(S)(t))
> > ggplot(placebo_surv_plot) +
> >   aes(x = t, y = `S-hat(t)`) +
> >   geom_step(direction = "hv") +
> >   expand_limits(y = c(0, 1)) +
> >   xlab("Time in remission (weeks)") +
> >   ylab(survival_title)
> > ```
> >
> > [![A decreasing step function of time in remission in weeks, from 0 to 23. It starts at 1, drops below 0.5 at week 8, and reaches 0 at week 23.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-2-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 1.1: Empirical survival curve \mathop{\hat{\mathbb{S}}}\nolimits(t) for the placebo arm of drug6mp")
> >
> > Figure 1.1: Empirical survival curve $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ for the placebo arm of `drug6mp`

## 1.2 Estimating survival in datasets with censoring

- For the 6-MP patients, we cannot ignore the [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) data because we know that the time to relapse is greater than the censoring time.

- For any time $t$ in weeks, we know that 6-MP patients with times greater than $t$ have not relapsed, and those with relapse time less than $t$ have relapsed, but we don’t know if patients with censored time less than $t$ have relapsed or not.

- The standard [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is the [Kaplan-Meier product-limit estimator](#def-KM-estimator) [\[3, p. 92\]](#ref-klein2003survival).

- The [Kaplan-Meier estimator](#def-KM-estimator) is a step function (like the [empirical cdf](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf)), which changes value only at the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times, not at the censoring times.

- At each event time $t_i$, we compute the [at-risk set](#def-risk-set), which includes all observations whose event time or censoring time is at least $t_i$. Its size is $r_i$.

- If $d_i$ of the observations have an event time (not a censoring time) of $t_i$, then the group of survivors immediately following time $t_i$ is reduced by the fraction $$\frac{r_i-d_i}{r_i}=1-\frac{d_i}{r_i}$$

> **NOTE:**
>
> Show R code
>
> ``` downlit
> risk_cartoon <- tibble::tibble(
>   person = paste("Person", 1:8),
>   exit_time = c(2, 3, 4, 5, 6, 6, 7, 8),
>   status = c(
>     "Event",
>     "Censored",
>     "Event",
>     "Censored",
>     "Event",
>     "Censored",
>     "Event",
>     "Censored"
>   )
> ) |>
>   dplyr::mutate(person_id = dplyr::row_number())
>
> risk_counts <- tibble::tibble(time = c(0, 2, 4, 6, 8)) |>
>   dplyr::mutate(
>     at_risk = purrr::map_int(
>       time,
>       \(current_time) sum(risk_cartoon$exit_time >= current_time)
>     ),
>     label = paste(at_risk, "at risk")
>   )
>
> # leave room at both sides for the labels at times 0 and 8
> wide_margins <- ggplot2::expansion(mult = 0.08)
>
> ggplot2::ggplot(risk_cartoon) +
>   ggplot2::scale_x_continuous(expand = wide_margins) +
>   ggplot2::aes(y = person_id) +
>   ggplot2::geom_segment(
>     ggplot2::aes(
>       x = 0,
>       xend = exit_time,
>       yend = person_id
>     ),
>     linewidth = 1,
>     color = "grey50"
>   ) +
>   ggplot2::geom_point(
>     ggplot2::aes(
>       x = exit_time,
>       shape = status,
>       fill = status
>     ),
>     size = 3,
>     color = "black"
>   ) +
>   ggplot2::geom_vline(
>     data = dplyr::filter(risk_counts, time > 0),
>     ggplot2::aes(xintercept = time),
>     linetype = "dashed",
>     color = "grey85"
>   ) +
>   ggplot2::geom_text(
>     data = risk_counts,
>     ggplot2::aes(
>       x = time,
>       y = max(risk_cartoon$person_id) + 0.8,
>       label = label
>     ),
>     size = 3.4,
>     vjust = 0
>   ) +
>   ggplot2::scale_shape_manual(values = c(Event = 21, Censored = 22)) +
>   ggplot2::scale_fill_manual(
>     values = c(Event = "#F8766D", Censored = "#00BFC4")
>   ) +
>   ggplot2::scale_y_continuous(
>     breaks = risk_cartoon$person_id,
>     labels = risk_cartoon$person
>   ) +
>   ggplot2::coord_cartesian(ylim = c(0.5, max(risk_cartoon$person_id) + 1.6)) +
>   ggplot2::labs(
>     x = "Time",
>     y = NULL,
>     shape = NULL,
>     fill = NULL
>   ) +
>   ggplot2::theme_minimal() +
>   ggplot2::theme(
>     legend.position = "bottom",
>     panel.grid.minor = ggplot2::element_blank()
>   )
> ```
>
> [![Eight horizontal lines, one per person, start at time 0 and end at times from 2 to 8. Four end in a circle for an event, and four end in a square for a censoring time. Labels along the top give the number at risk: 8 at times 0 and 2, 6 at time 4, 4 at time 6, and 1 at time 8.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-3-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 1.2: Cartoon risk-set view showing individual follow-up lines. Filled circles indicate events, filled squares indicate censoring times, and dashed lines mark selected times. Labels in Figure 1.2 show the number at risk at each marked time.")
>
> Figure 1.2: Cartoon risk-set view showing individual follow-up lines. Filled circles indicate events, filled squares indicate censoring times, and dashed lines mark selected times. Labels in [Figure 1.2](#fig-risk-set-dropout-cartoon) show the number at risk at each marked time.

> **NOTE:**
>
> **Definition 1.2 (Risk set, at-risk set)**
>
> Suppose that a study follows $n$ subjects. Let $T_i$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time of subject $i$, and let $C_i$ be the subject’s [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) time. [Follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ends at the earlier of the two, $\tilde{T}_i= {\min\mathopen{}\left(T_i, C_i\right)\mathclose{}}$.
>
> The **risk set**, also called the **at-risk set**, at time $t$ is the [set](https://morrison-lab.github.io/mcs/chapters/sets.html#def-set) of subjects whose follow-up has not ended before $t$ [\[3, p. 253\]](#ref-klein2003survival):
>
> $${\mathcal{R}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{{\mathopen{}\left\{i : \tilde{T}_i\ge t\right\}\mathclose{}}}
> \tag{1.7}$$

> **NOTE:**
>
> **Example 1.3 (Risk set in a study of eight people)** In [Figure 1.2](#fig-risk-set-dropout-cartoon), [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ends at the times in [Table 1.2](#tbl-risk-set-cartoon):
>
> > **NOTE:**
> >
> > | Person, $i$ | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
> > |:---|---:|---:|---:|---:|---:|---:|---:|---:|
> > | End of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), $\tilde{T}_i$ | 2 | 3 | 4 | 5 | 6 | 6 | 7 | 8 |
> >
> > Table 1.2: End of follow-up for the eight people in [Figure 1.2](#fig-risk-set-dropout-cartoon)
>
> By time 4, persons 1 and 2 have left the study. Person 3 has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at time 4, so person 3 was still in the study just before then. The [risk set](#def-risk-set) at time 4 is:
>
> $${\mathcal{R}\mathopen{}\left(4\right)\mathclose{}} = {\mathopen{}\left\{3, 4, 5, 6, 7, 8\right\}\mathclose{}}
> \tag{1.8}$$

> **NOTE:**
>
> **Definition 1.3 (Interval failure probability)**
>
> Choose a positive [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) width $\Delta t$ and a grid of times $\tau$. Let $T_j$ be the time of subject $j$’s [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event). The **interval failure probability** of subject $j$ at $\tau$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) that the event happens during the interval that starts at $\tau$, given that the subject is in the [risk set](#def-risk-set) ${\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}$ [\[3, p. 153\]](#ref-klein2003survival):
>
> $$q_j(\tau) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T_j \in [\tau,\, \tau + \Delta t) \mid j \in {\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}\right)\mathclose{}}}
> \tag{1.9}$$

> **NOTE:**
>
> **Example 1.4 (Interval failure probability: exact value)**
>
> Suppose that subject $j$ has a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of ${\mathbb{h}}(t) = 0.1$ per year, and that [censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring). Consider the half-year [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $[4.0,\, 4.5)$, with $\Delta t = 0.5$ years. The [interval failure probability](#def-interval-fail-prob) at year 4 is:
>
> $$\begin{aligned}
> q_j(4.0)
> &= {{\Pr\mathopen{}\left(T_j \in [4.0,\, 4.5) \mid j \in {\mathcal{R}\mathopen{}\left(4.0\right)\mathclose{}}\right)\mathclose{}}}
> && \text{(definition of } q_j \text{)}
> \\
> &= {{\Pr\mathopen{}\left(T_j \in [4.0,\, 4.5) \mid T_j \ge 4.0\right)\mathclose{}}}
> && \text{(non-informative censoring)}
> \\
> &= 1 - {{\Pr\mathopen{}\left(T_j \ge 4.5 \mid T_j \ge 4.0\right)\mathclose{}}}
> && \text{(complement rule)}
> \\
> &= 1 - \frac{{\mathbb{S}\mathopen{}\left(4.5\right)\mathclose{}}}{{\mathbb{S}\mathopen{}\left(4.0\right)\mathclose{}}}
> && \text{(conditional survival ratio)}
> \\
> &= 1 - \frac{{\operatorname{exp}\mathopen{}\left\{-\int_{0}^{4.5} {\mathbb{h}}(u)\,du\right\}\mathclose{}}}
>             {{\operatorname{exp}\mathopen{}\left\{-\int_{0}^{4.0} {\mathbb{h}}(u)\,du\right\}\mathclose{}}}
> && \text{(survival from cumulative hazard)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-\int_{4.0}^{4.5} {\mathbb{h}}(u)\,du\right\}\mathclose{}}
> && \text{(quotient of exponentials)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-\int_{4.0}^{4.5} 0.1 \,du\right\}\mathclose{}}
> && \text{(substitute } {\mathbb{h}}(u) = 0.1\text{)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-0.1 \cdot 0.5\right\}\mathclose{}}
> && \text{(integral of a constant)}
> \\
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}}
> && \text{(multiply)}
> \\
> &\approx 0.0488
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.10}$$
>
> The fourth step uses [Lemma 1.1](#lem-cond-surv-ratio), and the fifth uses the [relationship between survival and cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz).

> **NOTE:**
>
> **Definition 1.4 (Number at risk)**
>
> The **number at risk** at time $t$ is the number of subjects in the [risk set](#def-risk-set) ${\mathcal{R}\mathopen{}\left(t\right)\mathclose{}}$ [\[3, pp. 91–92\]](#ref-klein2003survival):
>
> $$r(t) \stackrel{\text{def}}{=}{\mathopen{}\left|{\mathcal{R}\mathopen{}\left(t\right)\mathclose{}}\right|\mathclose{}}
> \tag{1.11}$$
>
> At the $i$th [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $t_i$, the number at risk is denoted $r_i$, as a short form of $r(t_i)$.

> **NOTE:**
>
> **Example 1.5 (Number at risk in a study of eight people)** The [risk set](#def-risk-set) at time 4 in [Example 1.3](#exm-risk-set-cartoon) has six people in it, so the [number at risk at time](#def-number-at-risk) 4 is:
>
> $$\begin{aligned}
> r(4)
> &= {\mathopen{}\left|{\mathopen{}\left\{3, 4, 5, 6, 7, 8\right\}\mathclose{}}\right|\mathclose{}}
> && \text{(the risk set at time 4)}
> \\
> &= 6
> && \text{(count the people)}
> \end{aligned}
> \tag{1.12}$$
>
> [Figure 1.2](#fig-risk-set-dropout-cartoon) prints this number above time 4.

> **NOTE:**
>
> **Definition 1.5 (Kaplan-Meier estimator, product-limit estimator)**
>
> Let $t_1, t_2, \dots$ be the times of the [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), in increasing order. For each time $t_i$:
>
> - $d_i$ is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at $t_i$;
> - $r_i$ is the [number at risk](#def-number-at-risk) at $t_i$;
> - $\hat{{\mathbb{h}}}_i \stackrel{\text{def}}{=}d_i/r_i$ is the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of those $r_i$ people who have the event at $t_i$;
> - $\hat{\kappa}_i \stackrel{\text{def}}{=}1 - \hat{{\mathbb{h}}}_i$ is the fraction of them who do not.
>
> The **Kaplan-Meier estimator** of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), also called the **product-limit estimator**, is the product of the fractions $\hat{\kappa}_i$ over the event times up to $t$ [\[3, p. 92\]](#ref-klein2003survival), [\[4\]](#ref-wikipedia_kaplan_meier):
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}\prod_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} \hat{\kappa}_i
> \tag{1.13}$$

> **NOTE:**
>
> **Example 1.6 (Kaplan-Meier estimate for the 6-MP patients)** Of the 21 patients who received 6-MP, 3 relapsed in week 6. In week 7, 17 patients were still [at risk](#def-number-at-risk), and 1 relapsed. The [Kaplan-Meier estimate](#def-KM-estimator) at week 7 has two factors:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(7\right)\mathclose{}}
> &= \hat{\kappa}_1 \cdot\hat{\kappa}_2
> && \text{(two event times up to week 7)}
> \\
> &= {\mathopen{}\left(1 - \frac{3}{21}\right)\mathclose{}} \cdot{\mathopen{}\left(1 - \frac{1}{17}\right)\mathclose{}}
> && \text{(definition of } \hat{\kappa}_i \text{)}
> \\
> &= \frac{18}{21} \cdot\frac{16}{17}
> && \text{(subtract)}
> \\
> &\approx 0.807
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.14}$$
>
> So the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of staying in remission for more than 7 weeks is about 81%. [Figure 1.3](#fig-KM-mp6) shows the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at every time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(KMsurv)
> > data(drug6mp)
> > library(dplyr)
> > library(survival)
> >
> > km_6mp <-
> >   drug6mp |>
> >   mutate(surv = Surv(t2, relapse)) |>
> >   survfit(formula = surv ~ 1, data = _)
> >
> > km_6mp_steps <-
> >   tibble::tibble(
> >     week = km_6mp$time,
> >     surv = km_6mp$surv,
> >     n_censored = km_6mp$n.censor
> >   ) |>
> >   tibble::add_row(week = 0, surv = 1, n_censored = 0, .before = 1)
> > km_6mp_censored <- km_6mp_steps |> filter(n_censored > 0)
> >
> > library(ggfortify)
> > km_6mp_steps |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week, y = surv) +
> >   ggplot2::geom_step() +
> >   ggplot2::geom_point(data = km_6mp_censored, shape = "cross", size = 2) +
> >   ggplot2::ylim(0, 1) +
> >   ggplot2::labs(
> >     x = "Time in remission (weeks)",
> >     y = "Estimated probability of remission"
> >   )
> > ```
> >
> > [![A decreasing step function of time in remission in weeks, from 0 to 35. It starts at 1, first drops at week 6, and ends near 0.45 after week 23. Crosses mark the censoring times.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-4-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-4-1.png "Figure 1.3: Kaplan-Meier estimate of the survival function for the 21 patients who received 6-MP. Crosses mark the censored times.")
> >
> > Figure 1.3: [Kaplan-Meier estimate](#def-KM-estimator) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the 21 patients who received 6-MP. Crosses mark the [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) times.

The [Kaplan-Meier estimator](#def-KM-estimator) is a product because the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of a [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) event time is a product too [\[3, pp. 101–102\]](#ref-klein2003survival).

> **NOTE:**
>
> **Theorem 1.2 (Reaching a possible event time is equivalent to surviving past the previous one)** Suppose that the event time $T$ is [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv). Let $t_1, t_2, \dots$ be its possible values in increasing order, all of them positive. Let $t_0 \stackrel{\text{def}}{=}0$. Then reaching a possible event time $t_i$ is equivalent to surviving past the previous one, $t_{i-1}$, and the two have the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $${\Pr\mathopen{}\left(T \ge t_i\right)\mathclose{}} = {\Pr\mathopen{}\left(T > t_{i-1}\right)\mathclose{}}
> \tag{1.15}$$

> **NOTE:**
>
> *Proof*. No possible value of $T$ is between $t_{i-1}$ and $t_i$. So whenever $T$ is greater than $t_{i-1}$, it is at least $t_i$. Conversely, $t_i$ is greater than $t_{i-1}$, so whenever $T$ is at least $t_i$, it is greater than $t_{i-1}$. The two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) are therefore the same:
>
> $${\mathopen{}\left\{T \ge t_i\right\}\mathclose{}} = {\mathopen{}\left\{T > t_{i-1}\right\}\mathclose{}}
> \tag{1.16}$$
>
> One event has one [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), and [Equation 1.15](#eq-km-gaps) follows.

> **NOTE:**
>
> **Example 1.7 (Placebo patients between weeks 5 and 8)**
>
> [Table 1.1](#tbl-surv-placebo-no-cens) lists the relapse weeks of the 21 placebo patients in the 6-MP study. Choose one of these patients [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice), and let $T$ be the patient’s relapse week. Nobody relapsed in week 6 or 7, so weeks 5 and 8 are consecutive possible values of $T$. [Theorem 1.2](#thm-km-gaps) says that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of reaching week 8 is the probability of surviving past week 5:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T \ge 8\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T > 5\right)\mathclose{}}
> && \text{(no possible values between 5 and 8)}
> \\
> &= \frac{12}{21}
> && \text{(patients who relapsed after week 5)}
> \end{aligned}
> \tag{1.17}$$

> **NOTE:**
>
> **Theorem 1.3 (The survival function is a product of conditional survival probabilities)** Suppose that the event time $T$ is [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv). Let $t_1, t_2, \dots$ be its possible values in increasing order, all of them positive. Let $\kappa_k$ be the [conditional survival probability](../chapters/intro-to-survival-analysis.llms.md#def-kappa) at $t_k$. Then the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at each $t_i$ is:
>
> $${\mathbb{S}\mathopen{}\left(t_i\right)\mathclose{}} = \prod_{k=1}^{i} \kappa_k
> \tag{1.18}$$

> **NOTE:**
>
> *Proof*. Let $t_0 \stackrel{\text{def}}{=}0$. For each $k$ from 1 to $i$:
>
> $$\begin{aligned}
> \kappa_k
> &= {{\Pr\mathopen{}\left(T > t_k \mid T \ge t_k\right)\mathclose{}}}
> && \text{(definition of } \kappa_k \text{)}
> \\
> &= {{\Pr\mathopen{}\left(T > t_k \mid T > t_{k-1}\right)\mathclose{}}}
> && \text{(no possible values between } t_{k-1} \text{ and } t_k \text{)}
> \\
> &= \frac{{\mathbb{S}\mathopen{}\left(t_k\right)\mathclose{}}}{{\mathbb{S}\mathopen{}\left(t_{k-1}\right)\mathclose{}}}
> && \text{(conditional survival as a ratio)}
> \end{aligned}
> \tag{1.19}$$
>
> The second step uses [Theorem 1.2](#thm-km-gaps), and the third step uses [Lemma 1.1](#lem-cond-surv-ratio). Multiply both sides by ${\mathbb{S}\mathopen{}\left(t_{k-1}\right)\mathclose{}}$:
>
> $${\mathbb{S}\mathopen{}\left(t_k\right)\mathclose{}} = \kappa_k {\mathbb{S}\mathopen{}\left(t_{k-1}\right)\mathclose{}}
> \tag{1.20}$$
>
> Every possible value of $T$ is positive, so the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) starts at 1:
>
> $${\mathbb{S}\mathopen{}\left(t_0\right)\mathclose{}} = 1
> \tag{1.21}$$
>
> Apply [Equation 1.20](#eq-surv-product-recursion) for $k = i$, then for $k = i - 1$, and so on down to $k = 1$:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t_i\right)\mathclose{}}
> &= \kappa_i {\mathbb{S}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> && \text{(recursion with } k = i \text{)}
> \\
> &= \kappa_i \kappa_{i-1} {\mathbb{S}\mathopen{}\left(t_{i-2}\right)\mathclose{}}
> && \text{(recursion with } k = i - 1 \text{)}
> \\
> &\;\;\vdots
> \\
> &= \kappa_i \kappa_{i-1} \cdots \kappa_1 {\mathbb{S}\mathopen{}\left(t_0\right)\mathclose{}}
> && \text{(recursion with } k = 1 \text{)}
> \\
> &= \kappa_i \kappa_{i-1} \cdots \kappa_1
> && \text{(} {\mathbb{S}\mathopen{}\left(t_0\right)\mathclose{}} = 1 \text{)}
> \\
> &= \prod_{k=1}^{i} \kappa_k
> && \text{(product notation)}
> \end{aligned}
> \tag{1.22}$$

> **NOTE:**
>
> **Example 1.8 (Survival past week 3 for the placebo patients)** Again choose one of the 21 placebo patients in [Table 1.1](#tbl-surv-placebo-no-cens) [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice), and let $T$ be the patient’s relapse week. The first three possible values of $T$ are weeks 1, 2, and 3. [Table 1.3](#tbl-surv-product) [counts](https://morrison-lab.github.io/sds/data.html#def-count) the patients at each of them.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > placebo_first <- placebo_surv |>
> >   slice_head(n = 3) |>
> >   select(week = t, n_past = `n with time > t`) |>
> >   mutate(
> >     n_reach = dplyr::lag(n_past, default = 21),
> >     factor = n_past / n_reach,
> >     surv = cumprod(factor)
> >   ) |>
> >   relocate(n_reach, .before = n_past)
> > same_value <- all.equal(placebo_first$surv, placebo_first$n_past / 21)
> > stopifnot(same_value)
> > table_names <- c("Week", "Reached it", "Survived past it", "Factor", "Product")
> > placebo_first |>
> >   knitr::kable(
> >     digits = 3,
> >     align = "c",
> >     col.names = table_names
> >   )
> > ```
> >
> > | Week | Reached it | Survived past it | Factor | Product |
> > |:----:|:----------:|:----------------:|:------:|:-------:|
> > |  1   |     21     |        19        | 0.905  |  0.905  |
> > |  2   |     19     |        17        | 0.895  |  0.810  |
> > |  3   |     17     |        16        | 0.941  |  0.762  |
> >
> > Table 1.3: Placebo patients who reached each week and who survived past it. The factor divides the second number by the first, and the last entry multiplies the factors so far.
>
> Each factor in [Table 1.3](#tbl-surv-product) is a [conditional survival probability](../chapters/intro-to-survival-analysis.llms.md#def-kappa). [Theorem 1.3](#thm-surv-product) multiplies these three factors:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(3\right)\mathclose{}}
> &= \kappa_1 \cdot\kappa_2 \cdot\kappa_3
> && \text{(product of conditional survival probabilities)}
> \\
> &= \frac{19}{21} \cdot
> \frac{17}{19} \cdot
> \frac{16}{17}
> && \text{(count the patients)}
> \\
> &= \frac{16}{21}
> && \text{(divide out the repeated counts)}
> \end{aligned}
> \tag{1.23}$$
>
> This number is the share of the 21 patients who relapsed after week 3. [Figure 1.4](#fig-surv-product) shows the three factors as steps down the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > placebo_steps <- placebo_first |>
> >   add_row(week = 0, surv = 1, .before = 1) |>
> >   add_row(week = 4) |>
> >   tidyr::fill(surv)
> > placebo_labels <- placebo_first |>
> >   mutate(label = paste0("\u00d7 ", n_past, "/", n_reach))
> > ggplot(placebo_steps) +
> >   aes(x = week, y = surv) +
> >   geom_step() +
> >   geom_point(data = placebo_first) +
> >   geom_text(
> >     data = placebo_labels,
> >     aes(label = label),
> >     hjust = -0.2,
> >     vjust = -0.8
> >   ) +
> >   ylim(0, 1) +
> >   labs(x = "Time in remission (weeks)", y = "Probability of remission")
> > ```
> >
> > [![A step function that starts at 1 and drops at weeks 1, 2, and 3, to 19/21, 17/21, and 16/21. A label at each drop gives the factor: 19/21, 17/19, and 16/17.](nonparametric-survival-analysis_files/figure-revealjs/surv-product-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/surv-product-plot-1.png "Figure 1.4: Survival function of the chosen placebo patient, for the first weeks of the 6-MP study. The text at each drop is the factor that multiplies the previous value.")
> >
> > Figure 1.4: [Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of the chosen placebo patient, for the first weeks of the 6-MP study. The text at each drop is the factor that multiplies the previous value.

> **NOTE:**
>
> *Remark 1.1* (The Kaplan-Meier estimator replaces each factor with a fraction).
>
> The factors $\kappa_k$ in [Theorem 1.3](#thm-surv-product) are unknown. The [Kaplan-Meier estimator](#def-KM-estimator) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each one with the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of the $r_k$ people [at risk](#def-number-at-risk) at $t_k$ who don’t have the event then, $\hat{\kappa}_k$:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}
> &= \prod_{{\mathopen{}\left\{k:\ t_k \le t\right\}\mathclose{}}} \hat{\kappa}_k
> && \text{(estimate each factor)}
> \\
> &= \prod_{{\mathopen{}\left\{k:\ t_k \le t\right\}\mathclose{}}} \frac{r_k - d_k}{r_k} % <!-- check-macro-expansions: allow: d_k counts events here -->
> && \text{(} d_k \text{ of the } r_k \text{ people have the event)}
> \end{aligned}
> \tag{1.24}$$
>
> People who are [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at $t_k$ stay in the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator). A censored person’s event time is later than the censoring time, so that person did survive past $t_k$.

> **NOTE:**
>
> *Remark 1.2* (The Kaplan-Meier curve is constant between event times). Between two consecutive event times, the product in [Equation 1.24](#eq-km-from-product) gains no new factor, so the [Kaplan-Meier estimate](#def-KM-estimator) stays constant. At a time when people are [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) and nobody has the event, the factor would be 1. Censoring affects the later factors, because it reduces the [number at risk](#def-number-at-risk).

> **NOTE:**
>
> **Example 1.9 (Computing a Kaplan-Meier curve by hand)** This example builds the [Kaplan-Meier estimate](#def-KM-estimator) for a small simulated [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), one quantity at a time. [Table 1.4](#tbl-surv1) lists the nine subjects and [Figure 1.5](#fig-km-data) draws them, where:
>
> - $Y$ is study exit time;
> - $D$ is the reason for study exit: $D = 1$ if the event was seen, and $D = 0$ if the subject was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor);
> - `S` combines $Y$ and $D$ into a single [`Surv()`](https://rdrr.io/pkg/survival/man/Surv.html) variable.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(tibble)
> > data1 <- tibble(
> >   Y = c(1, 3, 7, 10, 13, 15, 16, 16, 16),
> >   D = c(1, 1, 1,  1,  0,  1,  0,  0,  0),
> >   S = survival::Surv(Y, D)
> > )
> > knitr::kable(data1)
> > ```
> >
> > |   Y |   D |   S |
> > |----:|----:|----:|
> > |   1 |   1 |   1 |
> > |   3 |   1 |   3 |
> > |   7 |   1 |   7 |
> > |  10 |   1 |  10 |
> > |  13 |   0 | 13+ |
> > |  15 |   1 |  15 |
> > |  16 |   0 | 16+ |
> > |  16 |   0 | 16+ |
> > |  16 |   0 | 16+ |
> >
> > Table 1.4: Simulated exit times for [Example 1.9](#exm-km-curve-by-hand).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > data1 |>
> >   dplyr::mutate(subject = factor(dplyr::row_number())) |>
> >   ggplot(aes(x = Y, y = subject)) +
> >   geom_segment(aes(x = 0, xend = Y)) +
> >   geom_point(aes(shape = factor(D, 1:0, c("event", "censored"))), size = 3) +
> >   scale_shape_manual(values = c(16, 1)) +
> >   labs(x = "Study exit time, y", y = "Subject", shape = "Exit")
> > ```
> >
> > [![One horizontal line per subject, from time 0 to study exit. Subjects exit with the event at times 1, 3, 7, 10, and 15; one subject is censored at 13, and three are censored at 16.](nonparametric-survival-analysis_files/figure-revealjs/km-data-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-data-plot-1.png "Figure 1.5: Time to study exit for each subject in Table 1.4.")
> >
> > Figure 1.5: Time to study exit for each subject in [Table 1.4](#tbl-surv1).
>
> R code can compute every quantity that the steps of [Example 1.9](#exm-km-curve-by-hand) define:
>
> Show R code
>
> ``` downlit
> library(dplyr)
> km_curve <-
>   data1 |>
>   summarise(
>     .by = Y,
>     events = sum(D == 1),
>     censored = sum(D == 0)
>   ) |>
>   arrange(Y) |>
>   mutate(
>     exiting = events + censored,
>     exited = cumsum(exiting) |> dplyr::lag(default = 0),
>     at_risk = nrow(data1) - exited,
>     event_free = at_risk - events,
>     hazard = events / at_risk,
>     km_factor = event_free / at_risk,
>     km_surv_curve = cumprod(km_factor)
>   )
> ```
>
> This code formats those quantities, with each symbol in its own color:
>
> Show R code
>
> ``` downlit
> # write a number, or its ratio to the number at risk, in color
> in_color <- function(color, x) paste0("\\", color, "{", x, "}")
> over_at_risk <- function(top, color, at_risk) {
>   paste0(in_color(color, top), " / ", in_color("teal", at_risk))
> }
> # the inner braces keep each entry on one line
> as_math <- function(x) paste0("${", x, "}$")
>
> # the finished columns, as they are printed in the tables
> km_columns <-
>   km_curve |>
>   mutate(
>     hazard_text = over_at_risk(events, "red", at_risk),
>     factor_text = over_at_risk(event_free, "magenta", at_risk),
>     previous = dplyr::lag(round(km_surv_curve, 4)),
>     surv_product = dplyr::if_else(
>       is.na(previous),
>       factor_text,
>       paste0(previous, " \\times (", factor_text, ")")
>     )
>   ) |>
>   transmute(
>     `$y$` = as_math(Y),
>     `$\\red{d(y)}$` = as_math(in_color("red", events)),
>     `$\\orange{c(y)}$` = as_math(in_color("orange", censored)),
>     `$e(y)$` = as_math(exiting),
>     `$E(y)$` = as_math(exited),
>     `$\\teal{r(y)}$` = as_math(in_color("teal", at_risk)),
>     `$\\magenta{d^*(y)}$` = as_math(in_color("magenta", event_free)),
>     `$\\ehaz(y)$` = as_math(paste0(hazard_text, " = ", round(hazard, 4))),
>     `$\\est{\\cs}(y)$` = as_math(
>       paste0(factor_text, " = ", round(km_factor, 4))
>     ),
>     `$\\eskmf{y}$` = as_math(
>       paste0(surv_product, " = ", round(km_surv_curve, 4))
>     )
>   )
> ```
>
> **Step 1: tally the exits.** For each exit time $y$, let:
>
> - ${{\color{red}{d(y)}}}$ be the number who have the event at $y$;
> - ${{\color{orange}{c(y)}}}$ be the number whose exit at $y$ is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor);
> - $e(y) \stackrel{\text{def}}{=}{{\color{red}{d(y)}}} + {{\color{orange}{c(y)}}}$ be the number who exit at $y$ for either reason.
>
> [Table 1.5](#tbl-km-exits) lists these numbers.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(km_columns[, 1:4], align = "c")
> > ```
> >
> > |  $y$   | ${{\color{red}{d(y)}}}$ | ${{\color{orange}{c(y)}}}$ | $e(y)$ |
> > |:------:|:-----------------------:|:--------------------------:|:------:|
> > | ${1}$  | ${{{\color{red}{1}}}}$  | ${{{\color{orange}{0}}}}$  | ${1}$  |
> > | ${3}$  | ${{{\color{red}{1}}}}$  | ${{{\color{orange}{0}}}}$  | ${1}$  |
> > | ${7}$  | ${{{\color{red}{1}}}}$  | ${{{\color{orange}{0}}}}$  | ${1}$  |
> > | ${10}$ | ${{{\color{red}{1}}}}$  | ${{{\color{orange}{0}}}}$  | ${1}$  |
> > | ${13}$ | ${{{\color{red}{0}}}}$  | ${{{\color{orange}{1}}}}$  | ${1}$  |
> > | ${15}$ | ${{{\color{red}{1}}}}$  | ${{{\color{orange}{0}}}}$  | ${1}$  |
> > | ${16}$ | ${{{\color{red}{0}}}}$  | ${{{\color{orange}{3}}}}$  | ${3}$  |
> >
> > Table 1.5: Step 1: exits with the event, without it, and in all, at each exit time.
>
> **Step 2: find who is left.** Let $n = 9$ be the number of subjects in [Table 1.4](#tbl-surv1), and let:
>
> - $E(y)$ be the number who exited before $y$, found by adding up the earlier values of $e$;
> - ${{\color{teal}{r(y)}}} \stackrel{\text{def}}{=}n - E(y)$ be the [number at risk](#def-number-at-risk) at $y$.
>
> [Table 1.6](#tbl-km-at-risk) adds these two quantities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(km_columns[, 1:6], align = "c")
> > ```
> >
> > | $y$ | ${{\color{red}{d(y)}}}$ | ${{\color{orange}{c(y)}}}$ | $e(y)$ | $E(y)$ | ${{\color{teal}{r(y)}}}$ |
> > |:--:|:--:|:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}}}$ | ${{{\color{orange}{0}}}}$ | ${1}$ | ${0}$ | ${{{\color{teal}{9}}}}$ |
> > | ${3}$ | ${{{\color{red}{1}}}}$ | ${{{\color{orange}{0}}}}$ | ${1}$ | ${1}$ | ${{{\color{teal}{8}}}}$ |
> > | ${7}$ | ${{{\color{red}{1}}}}$ | ${{{\color{orange}{0}}}}$ | ${1}$ | ${2}$ | ${{{\color{teal}{7}}}}$ |
> > | ${10}$ | ${{{\color{red}{1}}}}$ | ${{{\color{orange}{0}}}}$ | ${1}$ | ${3}$ | ${{{\color{teal}{6}}}}$ |
> > | ${13}$ | ${{{\color{red}{0}}}}$ | ${{{\color{orange}{1}}}}$ | ${1}$ | ${4}$ | ${{{\color{teal}{5}}}}$ |
> > | ${15}$ | ${{{\color{red}{1}}}}$ | ${{{\color{orange}{0}}}}$ | ${1}$ | ${5}$ | ${{{\color{teal}{4}}}}$ |
> > | ${16}$ | ${{{\color{red}{0}}}}$ | ${{{\color{orange}{3}}}}$ | ${3}$ | ${6}$ | ${{{\color{teal}{3}}}}$ |
> >
> > Table 1.6: Step 2: [number at risk](#def-number-at-risk) at each exit time.
>
> **Step 3: divide** ${{\color{red}{d(y)}}}$ by ${{\color{teal}{r(y)}}}$. The [Kaplan-Meier hazard estimate](#def-KM-estimator) at $y$ is the share of the ${{\color{teal}{r(y)}}}$ subjects who are counted in ${{\color{red}{d(y)}}}$:
>
> $$\hat{{\mathbb{h}}}(y) \stackrel{\text{def}}{=}{\mathop{\widehat{\Pr}}\nolimits\mathopen{}\left(T = y \mid T \ge y\right)\mathclose{}} = \frac{{{\color{red}{d(y)}}}}{{{\color{teal}{r(y)}}}} \tag{1.25}$$
>
> [Table 1.7](#tbl-km-hazard) adds this quantity. From here on, the tables leave out the quantities that are no longer needed.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(km_columns[, c(1, 2, 6, 8)], align = "c")
> > ```
> >
> > | $y$ | ${{\color{red}{d(y)}}}$ | ${{\color{teal}{r(y)}}}$ | $\hat{{\mathbb{h}}}(y)$ |
> > |:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{9}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ |
> > | ${3}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{8}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{8}}} = 0.125}$ |
> > | ${7}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{7}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{7}}} = 0.1429}$ |
> > | ${10}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{6}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{6}}} = 0.1667}$ |
> > | ${13}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{5}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{5}}} = 0}$ |
> > | ${15}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{4}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{4}}} = 0.25}$ |
> > | ${16}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{3}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{3}}} = 0}$ |
> >
> > Table 1.7: Step 3: [estimated hazard](#def-KM-estimator) at each exit time.
>
> **Step 4: divide** ${{\color{magenta}{d^*(y)}}}$ by ${{\color{teal}{r(y)}}}$. Let ${{\color{magenta}{d^*(y)}}} \stackrel{\text{def}}{=}{{\color{teal}{r(y)}}} - {{\color{red}{d(y)}}}$ be the number who are counted in ${{\color{teal}{r(y)}}}$ but not in ${{\color{red}{d(y)}}}$. The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [conditional survival probability](../chapters/intro-to-survival-analysis.llms.md#def-kappa) at $y$ is the share of the ${{\color{teal}{r(y)}}}$ subjects who are counted in ${{\color{magenta}{d^*(y)}}}$:
>
> $$\hat{\kappa}(y) \stackrel{\text{def}}{=}\frac{{{\color{magenta}{d^*(y)}}}}{{{\color{teal}{r(y)}}}} = 1 - \hat{{\mathbb{h}}}(y) \tag{1.26}$$
>
> [Table 1.8](#tbl-km-factor) adds these two quantities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(km_columns[, c(1, 2, 6, 8, 7, 9)], align = "c")
> > ```
> >
> > | $y$ | ${{\color{red}{d(y)}}}$ | ${{\color{teal}{r(y)}}}$ | $\hat{{\mathbb{h}}}(y)$ | ${{\color{magenta}{d^*(y)}}}$ | $\hat{\kappa}(y)$ |
> > |:--:|:--:|:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{9}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ | ${{{\color{magenta}{8}}}}$ | ${{{\color{magenta}{8}}} / {{\color{teal}{9}}} = 0.8889}$ |
> > | ${3}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{8}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{8}}} = 0.125}$ | ${{{\color{magenta}{7}}}}$ | ${{{\color{magenta}{7}}} / {{\color{teal}{8}}} = 0.875}$ |
> > | ${7}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{7}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{7}}} = 0.1429}$ | ${{{\color{magenta}{6}}}}$ | ${{{\color{magenta}{6}}} / {{\color{teal}{7}}} = 0.8571}$ |
> > | ${10}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{6}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{6}}} = 0.1667}$ | ${{{\color{magenta}{5}}}}$ | ${{{\color{magenta}{5}}} / {{\color{teal}{6}}} = 0.8333}$ |
> > | ${13}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{5}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{5}}} = 0}$ | ${{{\color{magenta}{5}}}}$ | ${{{\color{magenta}{5}}} / {{\color{teal}{5}}} = 1}$ |
> > | ${15}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{4}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{4}}} = 0.25}$ | ${{{\color{magenta}{3}}}}$ | ${{{\color{magenta}{3}}} / {{\color{teal}{4}}} = 0.75}$ |
> > | ${16}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{3}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{3}}} = 0}$ | ${{{\color{magenta}{3}}}}$ | ${{{\color{magenta}{3}}} / {{\color{teal}{3}}} = 1}$ |
> >
> > Table 1.8: Step 4: the value of $\hat{\kappa}(y)$, for the [conditional survival probability](../chapters/intro-to-survival-analysis.llms.md#def-kappa) at each exit time.
>
> **Step 5: multiply the factors.** The [Kaplan-Meier estimate](#def-KM-estimator) starts at 1: let $y_0 \stackrel{\text{def}}{=}0$ and ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y_0\right)\mathclose{}} \stackrel{\text{def}}{=}1$. At each exit time $y_k$, multiply the previous value by the new factor:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y_k\right)\mathclose{}} = {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y_{k-1}\right)\mathclose{}} \cdot \hat{\kappa}(y_k) \tag{1.27}$$
>
> Repeating that step from $y_0$ gives the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) as one product, over all the exit times up to $y$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y\right)\mathclose{}} = \prod_{{\mathopen{}\left\{k:\ y_k \le y\right\}\mathclose{}}} \hat{\kappa}(y_k) \tag{1.28}$$
>
> [Table 1.9](#tbl-km-curve) adds the result.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(km_columns[, c(1, 2, 6, 8, 7, 9, 10)], align = "c")
> > ```
> >
> > | $y$ | ${{\color{red}{d(y)}}}$ | ${{\color{teal}{r(y)}}}$ | $\hat{{\mathbb{h}}}(y)$ | ${{\color{magenta}{d^*(y)}}}$ | $\hat{\kappa}(y)$ | ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y\right)\mathclose{}}$ |
> > |:--:|:--:|:--:|:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{9}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ | ${{{\color{magenta}{8}}}}$ | ${{{\color{magenta}{8}}} / {{\color{teal}{9}}} = 0.8889}$ | ${{{\color{magenta}{8}}} / {{\color{teal}{9}}} = 0.8889}$ |
> > | ${3}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{8}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{8}}} = 0.125}$ | ${{{\color{magenta}{7}}}}$ | ${{{\color{magenta}{7}}} / {{\color{teal}{8}}} = 0.875}$ | ${0.8889 \times ({{\color{magenta}{7}}} / {{\color{teal}{8}}}) = 0.7778}$ |
> > | ${7}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{7}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{7}}} = 0.1429}$ | ${{{\color{magenta}{6}}}}$ | ${{{\color{magenta}{6}}} / {{\color{teal}{7}}} = 0.8571}$ | ${0.7778 \times ({{\color{magenta}{6}}} / {{\color{teal}{7}}}) = 0.6667}$ |
> > | ${10}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{6}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{6}}} = 0.1667}$ | ${{{\color{magenta}{5}}}}$ | ${{{\color{magenta}{5}}} / {{\color{teal}{6}}} = 0.8333}$ | ${0.6667 \times ({{\color{magenta}{5}}} / {{\color{teal}{6}}}) = 0.5556}$ |
> > | ${13}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{5}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{5}}} = 0}$ | ${{{\color{magenta}{5}}}}$ | ${{{\color{magenta}{5}}} / {{\color{teal}{5}}} = 1}$ | ${0.5556 \times ({{\color{magenta}{5}}} / {{\color{teal}{5}}}) = 0.5556}$ |
> > | ${15}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{4}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{4}}} = 0.25}$ | ${{{\color{magenta}{3}}}}$ | ${{{\color{magenta}{3}}} / {{\color{teal}{4}}} = 0.75}$ | ${0.5556 \times ({{\color{magenta}{3}}} / {{\color{teal}{4}}}) = 0.4167}$ |
> > | ${16}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{3}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{3}}} = 0}$ | ${{{\color{magenta}{3}}}}$ | ${{{\color{magenta}{3}}} / {{\color{teal}{3}}} = 1}$ | ${0.4167 \times ({{\color{magenta}{3}}} / {{\color{teal}{3}}}) = 0.4167}$ |
> >
> > Table 1.9: Step 5: [Kaplan-Meier estimate](#def-KM-estimator) at each exit time.
>
> At $y = 13$ and $y = 16$ every exit is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). So ${{\color{red}{d(y)}}} = {{\color{red}{0}}}$, the factor is 1, and ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(y\right)\mathclose{}}$ does not change.

> **NOTE:**
>
> **Exercise 1.1** Implement the [KM survival curve](#def-KM-estimator) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) in R.

> **NOTE:**
>
> *Solution 1.1*. See [Table 1.9](#tbl-km-curve) in [Example 1.9](#exm-km-curve-by-hand) for the manual implementation.

> **NOTE:**
>
> **Exercise 1.2** In the setting of [Exercise 1.1](#exr-km-survfit), check the output of your implementation against the version in the `survival` package.

> **NOTE:**
>
> *Solution 1.2*. Compare [Solution 1.1](#sol-km-survfit) with the version from the `survival` package:
>
> Show R code
>
> ``` downlit
> library(survival)
> data1 |>
>   survfit(Surv(time = Y, event = D) ~ 1, data = _) |>
>   summary()
> #> Call: survfit(formula = Surv(time = Y, event = D) ~ 1, data = data1)
> #> 
> #>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
> #>     1      9       1    0.889   0.105        0.706        1.000
> #>     3      8       1    0.778   0.139        0.549        1.000
> #>     7      7       1    0.667   0.157        0.420        1.000
> #>    10      6       1    0.556   0.166        0.310        0.997
> #>    15      4       1    0.417   0.173        0.185        0.940
> ```

> **NOTE:**
>
> **Exercise 1.3** Graph the KM estimated survival curve for the data in [Table 1.4](#tbl-surv1).

> **NOTE:**
>
> *Solution 1.3*. [Figure 1.6](#fig-sol-km-ggplot) draws the curve from the table of [Kaplan-Meier estimates](#def-KM-estimator):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > km_curve_censored <- km_curve |> filter(censored > 0)
> > km_curve |>
> >   ggplot() +
> >   aes(x = Y, y = km_surv_curve) +
> >   geom_step() +
> >   geom_point(data = km_curve_censored, shape = 3) +
> >   labs(x = "Survival time (t)", y = "KM Survival Curve") +
> >   expand_limits(x = 0, y = 0) +
> >   expand_limits(y = 1) +
> >   scale_y_continuous(labels = scales::percent)
> > ```
> >
> > [![A decreasing step curve of survival against time from 1 to 16. It starts at 89% at time 1, drops at times 3, 7, 10, and 15, and ends at 42%. Plus signs mark the censoring times 13 and 16.](nonparametric-survival-analysis_files/figure-revealjs/km-fig-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-fig-1.png "Figure 1.6: Kaplan-Meier curve for the nine subjects of Table 1.4, by ggplot(). Plus signs mark censoring times.")
> >
> > Figure 1.6: [Kaplan-Meier curve](#def-KM-estimator) for the nine subjects of [Table 1.4](#tbl-surv1), by [`ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html). Plus signs mark [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) times.
>
> [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) draws the curve directly from a [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) model, and adds a [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) ([Figure 1.7](#fig-sol-km-autoplot)):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggfortify)
> > data1 <- data1 |>
> >   mutate(
> >     surv = Surv(time = Y, event = D)
> >   )
> > KM_model <- survfit(surv ~ 1, data = data1)
> > KM_model |> autoplot()
> > ```
> >
> > [![The same decreasing step curve, from 89% at time 1 to 42% at time 16, with a wide gray band around it. The band at the end runs from about 18% to 94%.](nonparametric-survival-analysis_files/figure-revealjs/autoplot-fig-1.png)](nonparametric-survival-analysis_files/figure-revealjs/autoplot-fig-1.png "Figure 1.7: Kaplan-Meier curve for the nine subjects of Table 1.4, by autoplot(), with a 95% confidence band. Plus signs mark censoring times.")
> >
> > Figure 1.7: [Kaplan-Meier curve](#def-KM-estimator) for the nine subjects of [Table 1.4](#tbl-surv1), by [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html), with a 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Plus signs mark [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) times.

> **NOTE:**
>
> **Exercise 1.4** Find the KM estimate of [median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival).

> **NOTE:**
>
> *Solution 1.4*.
>
> Show R code
>
> ``` downlit
> KM_model |> quantile(prob = 0.5) |> as_tibble()
> ```

> **NOTE:**
>
> **Theorem 1.4 (Without censoring, the Kaplan-Meier estimate is one minus the empirical CDF)** Suppose that $n$ people all have the event, with no [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). Then at every time $t$, the [Kaplan-Meier estimate](#def-KM-estimator) equals one minus the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) $\mathop{\hat{\mathbb{F}}}\nolimits(t)$ of the event times:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} = 1 - \mathop{\hat{\mathbb{F}}}\nolimits(t)
> \tag{1.29}$$

> **NOTE:**
>
> *Proof*. As in [Definition 1.5](#def-KM-estimator), let $t_1, \ldots, t_k$ be the distinct event times in increasing order, let $d_i$ be the [number of events](#def-KM-estimator) at time $t_i$, and let $r_i$ be the [number at risk at time](#def-number-at-risk) $t_i$. Let $m$ be the number of these times that are at most $t$.
>
> First, suppose that $t$ is before $t_1$. The product in [Equation 1.13](#eq-km-estimator) has no factors, so ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ is 1. Nobody has had the event by time $t$, so $\mathop{\hat{\mathbb{F}}}\nolimits(t)$ is 0. Both sides of [Equation 1.29](#eq-km-no-cens) are 1.
>
> Now suppose that $t$ is at least $t_1$, so that $m$ is at least 1.
>
> At the first of the $k$ times, everyone is [at risk](#def-risk-set):
>
> $$r_1 = n \tag{1.30}$$
>
> Without censoring, people leave the [risk set](#def-risk-set) only by having the event, so from each of these times to the next, the [number at risk](#def-number-at-risk) falls by $d_i$:
>
> $$r_{i+1} = r_i - d_i \tag{1.31}$$
>
> At the last of these times, $t_k$, everyone still at risk leaves, so $d_k = r_k$. We also define $r_{k+1}$, which comes after all $k$ times:
>
> $$r_{k+1} \stackrel{\text{def}}{=}0 \tag{1.32}$$
>
> With [Equation 1.32](#eq-km-no-cens-last), [Equation 1.31](#eq-km-no-cens-risk) holds for every $i$ from 1 to $k$. Applying it $m$ times, starting from [Equation 1.30](#eq-km-no-cens-start), gives:
>
> $$\begin{aligned}
> r_2 &= n- d_1
> \\ r_3 &= r_2 - d_2
> \\ &= n- d_1 - d_2
> \\ &\;\;\vdots
> \\ r_{m+1} &= n- \sum_{i=1}^{m} d_i
> \end{aligned}
> \tag{1.33}$$
>
> At least one person has the event at each $t_i$, so none of $r_1, \ldots, r_k$ is 0, and we can divide by them. In the [Kaplan-Meier estimate](#def-KM-estimator), each [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) then equals the next [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator), so the product keeps only its first denominator and its last numerator:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}
> &= \prod_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} \hat{\kappa}_i
> \\ &\quad \text{(definition of the Kaplan-Meier estimate)}
> \\ &= \prod_{i=1}^{m} \hat{\kappa}_i
> \\ &\quad \text{(definition of } m \text{)}
> \\ &= \prod_{i=1}^{m} \frac{(r_i - d_i)}{r_i}
> \\ &\quad \text{(definition of } \hat{\kappa}_i \text{)}
> \\ &= \prod_{i=1}^{m} \frac{r_{i+1}}{r_i}
> \\ &\quad \text{(number at risk falls by } d_i \text{)}
> \\ &= \frac{r_2}{r_1} \cdot \frac{r_3}{r_2} \cdots \frac{r_{m+1}}{r_m}
> \\ &\quad \text{(write out the product)}
> \\ &= \frac{r_{m+1}}{r_1}
> \\ &\quad \text{(divide by the shared factors } r_2, \ldots, r_m \text{)}
> \\ &= \frac{r_{m+1}}{n}
> \\ &\quad \text{(everyone is at risk at } t_1 \text{)}
> \\ &= \frac{1}{n} \mathopen{}\left[n- \sum_{i=1}^{m} d_i\right]\mathclose{}
> \\ &\quad \text{(substitute } r_{m+1} \text{)}
> \\ &= \frac{n}{n} - \frac{1}{n} \sum_{i=1}^{m} d_i
> \\ &\quad \text{(distribute } 1 / n\text{)}
> \\ &= 1 - \frac{1}{n} \sum_{i=1}^{m} d_i
> \\ &\quad \text{(} n/ n= 1 \text{)}
> \end{aligned}
> \tag{1.34}$$
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in [Equation 1.34](#eq-prf-km-no-cens) [counts](https://morrison-lab.github.io/sds/data.html#def-count) the people who have had the event by time $t$. Dividing it by $n$ gives the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf):
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}
> &= 1 - \frac{1}{n} \sum_{i=1}^{m} d_i
> \\ &\quad \text{(previous result)}
> \\ &= 1 - \mathop{\hat{\mathbb{F}}}\nolimits(t)
> \\ &\quad \text{(definition of the empirical CDF)}
> \end{aligned}
> \tag{1.35}$$

> **NOTE:**
>
> **Example 1.10 (Kaplan-Meier estimate for the placebo patients at week 3)**
>
> All 21 placebo patients in [Example 1.2](#exm-surv-6mp-placebo) relapsed, and no relapse time was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). Two patients relapsed in week 1, two in week 2, and one in week 3. The [Kaplan-Meier estimate](#def-KM-estimator) at week 3 has three factors:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(3\right)\mathclose{}}
> &= \hat{\kappa}_1 \cdot\hat{\kappa}_2 \cdot\hat{\kappa}_3
> \\ &\quad \text{(three event times up to week 3)}
> \\ &= \frac{19}{21} \cdot\frac{17}{19} \cdot\frac{16}{17}
> \\ &\quad \text{(fraction who do not relapse each week)}
> \\ &= \frac{16}{21}
> \\ &\quad \text{(divide by the shared factors 19 and 17)}
> \end{aligned}
> \tag{1.36}$$
>
> Five of the 21 patients relapsed by week 3. One minus the [empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) is the same number:
>
> $$\begin{aligned}
> 1 - \mathop{\hat{\mathbb{F}}}\nolimits(3)
> &= 1 - \frac{5}{21}
> && \text{(five relapses by week 3)}
> \\ &= \frac{16}{21}
> && \text{(subtract)}
> \end{aligned}
> \tag{1.37}$$
>
> Both ways [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of about 76% of staying in remission for more than 3 weeks.

## 1.3 Variance of the Kaplan-Meier estimator

The estimated [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ at a single time point $t$ is given by **Greenwood’s formula**:

> **NOTE:**
>
> **Theorem 1.5 (Greenwood’s estimator for variance of Kaplan-Meier survival estimator)** Suppose that [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) can happen only at particular times. Call those times $t_1, t_2, \ldots$ in increasing order, and let $\kappa_i$ be the [conditional survival probability](../chapters/intro-to-survival-analysis.llms.md#def-kappa) at $t_i$. As a working simplification, treat the [numbers at risk](#def-number-at-risk) $r_i$ as constants, and treat the numbers of people who survive past each time, $r_i - d_i$, as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) variables ${\operatorname{Bin}\mathopen{}\left(r_i, \kappa_i\right)\mathclose{}}$. Suppose also that some of the people [at risk](#def-number-at-risk) survive past each $t_i$ up to $t$, so that $d_i < r_i$. Then in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [Kaplan-Meier estimator](#def-KM-estimator) $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by the squared [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) times a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the event times up to $t$:
>
> $${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\mathop{\hat{\mathbb{S}}}\nolimits(t)\right)\mathclose{}} = \mathop{\hat{\mathbb{S}}}\nolimits(t)^2\sum_{t_i \le t}\frac{d_i}{r_i(r_i-d_i)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \tag{1.38}$$
>
> [\[3, Sec. 4.2, eq. (4.2.2)\]](#ref-klein2003survival)

> **NOTE:**
>
> *Proof*. This proof is optional reading. The [numbers at risk](#def-number-at-risk) are not really constants, because each one depends on how many people had the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) or were [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) earlier. Treating them as constants ignores that dependence.
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\kappa_i$ is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the people [at risk](#def-number-at-risk) who survive past $t_i$, $\hat{\kappa}_i \stackrel{\text{def}}{=}(r_i-d_i)/r_i$. Its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\hat{\kappa}_i\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\frac{r_i-d_i}{r_i}\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(definition of } \hat{\kappa}_i \text{)}
> \\
> &= \frac{1}{r_i^2} {\operatorname{Var}\mathopen{}\left(r_i-d_i\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(variance of a constant times a variable)}
> \\
> &= \frac{1}{r_i^2}\, r_i \kappa_i (1-\kappa_i)
> && \text{(binomial variance)}
> \\
> &= \frac{\kappa_i (1-\kappa_i)}{r_i}
> && \text{(} r_i / r_i^2 = 1 / r_i \text{)}
> \end{aligned}
> \tag{1.39}$$
>
> Both the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) and the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) are products over the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times: $\mathop{\hat{\mathbb{S}}}\nolimits(t) = \prod_{t_i \le t} \hat{\kappa}_i$ and $\mathbb{S}(t) = \prod_{t_i \le t} \kappa_i$, so their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is:
>
> $$\begin{aligned}
> \frac{\mathop{\hat{\mathbb{S}}}\nolimits(t)}{\mathbb{S}(t)}
> &= \prod_{t_i \le t} \frac{\hat{\kappa}_i}{\kappa_i}
> \\ &\quad \text{(ratio of the two products)}
> \\
> &= \prod_{t_i \le t} \mathopen{}\left(1+\frac{\hat{\kappa}_i-\kappa_i}{\kappa_i}\right)\mathclose{}
> \\ &\quad \text{(the estimate is } \kappa_i \text{ plus its deviation from } \kappa_i \text{)}
> \\
> &\approx 1+\sum_{t_i \le t} \frac{\hat{\kappa}_i-\kappa_i}{\kappa_i}
> \\ &\quad \text{(drop products of two or more deviations)}
> \end{aligned}
> \tag{1.40}$$
>
> In large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) each [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\hat{\kappa}_i-\kappa_i$ is small, so a product of two or more of them is much smaller than the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the ratio, ${\operatorname{Var}\mathopen{}\left(\mathop{\hat{\mathbb{S}}}\nolimits(t)/\mathbb{S}(t)\right)\mathclose{}}$, is then:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\frac{\mathop{\hat{\mathbb{S}}}\nolimits(t)}{\mathbb{S}(t)}\right)\mathclose{}}
> &\approx {\operatorname{Var}\mathopen{}\left(1+\sum_{t_i \le t} \frac{\hat{\kappa}_i-\kappa_i}{\kappa_i}\right)\mathclose{}}
> \\ &\quad \text{(approximation of the ratio)}
> \\
> &= {\operatorname{Var}\mathopen{}\left(\sum_{t_i \le t} \frac{\hat{\kappa}_i-\kappa_i}{\kappa_i}\right)\mathclose{}}
> \\ &\quad \text{(adding a constant does not change a variance)}
> \\
> &= \sum_{t_i \le t} {\operatorname{Var}\mathopen{}\left(\frac{\hat{\kappa}_i-\kappa_i}{\kappa_i}\right)\mathclose{}}
> \\ &\quad \text{(independence)}
> \\
> &= \sum_{t_i \le t} \frac{1}{\kappa_i^2}{\operatorname{Var}\mathopen{}\left(\hat{\kappa}_i-\kappa_i\right)\mathclose{}}
> \\ &\quad \text{(variance of a constant times a variable)}
> \\
> &= \sum_{t_i \le t} \frac{1}{\kappa_i^2}{\operatorname{Var}\mathopen{}\left(\hat{\kappa}_i\right)\mathclose{}}
> \\ &\quad \text{(subtracting a constant does not change a variance)}
> \\
> &= \sum_{t_i \le t} \frac{1}{\kappa_i^2}\frac{\kappa_i(1-\kappa_i)}{r_i}
> \\ &\quad \text{(variance of } \hat{\kappa}_i \text{)}
> \\
> &= \sum_{t_i \le t} \frac{1-\kappa_i}{\kappa_i r_i}
> \\ &\quad \text{(divide top and bottom by } \kappa_i \text{)}
> \end{aligned}
> \tag{1.41}$$
>
> The estimator is the constant $\mathbb{S}(t)$ times that ratio, so its variance is $\mathbb{S}(t)^2$ times the variance of the ratio:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\mathop{\hat{\mathbb{S}}}\nolimits(t)\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\mathbb{S}(t)\, \frac{\mathop{\hat{\mathbb{S}}}\nolimits(t)}{\mathbb{S}(t)}\right)\mathclose{}}
> \\ &\quad \text{(multiply and divide by } \mathbb{S}(t) \text{)}
> \\
> &= \mathbb{S}(t)^2\, {\operatorname{Var}\mathopen{}\left(\frac{\mathop{\hat{\mathbb{S}}}\nolimits(t)}{\mathbb{S}(t)}\right)\mathclose{}}
> \\ &\quad \text{(variance of a constant times a variable)}
> \\
> &\approx \mathbb{S}(t)^2 \sum_{t_i \le t} \frac{1-\kappa_i}{\kappa_i r_i}
> \\ &\quad \text{(variance of the ratio)}
> \end{aligned}
> \tag{1.42}$$
>
> To [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) this variance, replace $\mathbb{S}(t)$ with $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ and each $\kappa_i$ with $\hat{\kappa}_i$. Each term of the sum becomes:
>
> $$\begin{aligned}
> \frac{1-\hat{\kappa}_i}{\hat{\kappa}_i r_i}
> &= \frac{1-\hat{\kappa}_i}{r_i-d_i} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(} \hat{\kappa}_i r_i = r_i-d_i \text{)}
> \\
> &= \frac{d_i/r_i}{r_i-d_i} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(} 1-\hat{\kappa}_i = d_i/r_i \text{)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\
> &= \frac{d_i}{r_i(r_i-d_i)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(simplify the fraction)}
> \end{aligned}
> \tag{1.43}$$

> **NOTE:**
>
> **Example 1.11 (Greenwood standard errors for the 6-MP patients)** [Figure 1.8](#fig-greenwood-drug6mp) shows the [Kaplan-Meier estimate](#def-KM-estimator) for the patients who received 6-MP, with a band of 1.96 [Greenwood](#thm-greenwood) [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) on each side.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data("drug6mp", package = "KMsurv")
> > km_drug_arm <- survival::survfit(
> >   survival::Surv(t2, relapse) ~ 1,
> >   data = drug6mp,
> >   conf.type = "plain"
> > )
> > km_drug_arm_steps <- with(
> >   summary(km_drug_arm, censored = TRUE),
> >   tibble::tibble(
> >     from = c(0, time),
> >     to = c(time, max(time)),
> >     estimate = c(1, surv),
> >     se = c(0, std.err)
> >   )
> > )
> > ggplot2::ggplot(km_drug_arm_steps) +
> >   ggplot2::geom_rect(
> >     ggplot2::aes(
> >       xmin = from, xmax = to,
> >       ymin = pmax(estimate - 1.96 * se, 0),
> >       ymax = pmin(estimate + 1.96 * se, 1)
> >     ),
> >     alpha = 0.25
> >   ) +
> >   ggplot2::geom_step(
> >     ggplot2::aes(x = from, y = estimate),
> >     linewidth = 1
> >   ) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(x = "Time in remission (weeks)", y = "Survival probability")
> > ```
> >
> > [![Decreasing step function of time in weeks, from 1 at week 0, with a shaded band around it. The band starts with no width, appears at the first event in week 6, and is widest after the last event in week 23.](nonparametric-survival-analysis_files/figure-revealjs/greenwood-drug6mp-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/greenwood-drug6mp-plot-1.png "Figure 1.8: Kaplan-Meier estimate of the time in remission for the 6-MP patients. The band extends 1.96 Greenwood standard errors to each side, but never below 0 or over 1.")
> >
> > Figure 1.8: [Kaplan-Meier estimate](#def-KM-estimator) of the time in remission for the 6-MP patients. The band extends 1.96 Greenwood [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) to each side, but never below 0 or over 1.
>
> Show R code
>
> ``` downlit
> events_drug_arm <- with(
>   summary(km_drug_arm),
>   tibble::tibble(time, d = n.event, r = n.risk, surv, se = std.err)
> )
> first_two <- events_drug_arm[1:2, ]
> greenwood_sum <- sum(first_two$d / (first_two$r * (first_two$r - first_two$d)))
> stopifnot(all.equal(first_two$surv[2] * sqrt(greenwood_sum), first_two$se[2]))
> ```
>
> At week 7, two [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times have passed. At week 6, 3 of the 21 patients [at risk](#def-number-at-risk) relapsed, and at week 7, 1 of 17 did. The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in [Equation 1.38](#eq-var-est-surv) is:
>
> $$\begin{aligned}
> \sum_{t_i \le 7}\frac{d_i}{r_i(r_i-d_i)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &= \frac{3}{21 \cdot 18}
> + \frac{1}{17 \cdot 16}
> && \text{(substitute the counts)}
> \\
> &\approx 0.01161
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.44}$$
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at that week is $\mathop{\hat{\mathbb{S}}}\nolimits(7) \approx 0.807$, so its standard error is about $0.807 \cdot \sqrt{0.01161} \approx 0.087$. The [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) function reports the same standard error.

We can use [Equation 1.38](#eq-var-est-surv) for [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for a survival function or a difference of [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).

## 1.4 Kaplan-Meier calculations

Let’s compute these estimates and build the chart by hand:

Show R code

``` downlit
library(KMsurv)
library(dplyr)
data(drug6mp)

data_v2 <-
  drug6mp |>
  as_tibble() |>
  mutate(
    remstat = remstat |>
      case_match(
        1 ~ "partial",
        2 ~ "complete"
      ),
    # renaming to "outcome" while relabeling is just a style choice:
    outcome = relapse |>
      case_match(
        0 ~ "censored",
        1 ~ "relapsed"
      )
  )

km_table <-
  data_v2 |>
  summarize(
    .by = t2,
    Relapses = sum(outcome == "relapsed"),
    Censored = sum(outcome == "censored")
  ) |>
  # here we add a start time row, so the graph starts at time 0:
  bind_rows(
    tibble(
      t2 = 0,
      Relapses = 0,
      Censored = 0
    )
  ) |>
  # sort in time order:
  arrange(t2) |>
  mutate(
    Exiting = Relapses + Censored,
    `Study Size` = sum(Exiting),
    Exited = cumsum(Exiting) |> dplyr::lag(default = 0),
    `At Risk` = `Study Size` - Exited,
    Hazard = Relapses / `At Risk`,
    `KM Factor` = 1 - Hazard,
    `Cumulative Hazard` = cumsum(`Hazard`),
    `KM Survival Curve` = cumprod(`KM Factor`)
  )

library(pander)
pander(km_table)
```

| t2 | Relapses | Censored | Exiting | Study Size | Exited | At Risk | Hazard | KM Factor | Cumulative Hazard | KM Survival Curve |
|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|:--:|
| 0 | 0 | 0 | 0 | 21 | 0 | 21 | 0 | 1 | 0 | 1 |
| 6 | 3 | 1 | 4 | 21 | 0 | 21 | 0.1429 | 0.8571 | 0.1429 | 0.8571 |
| 7 | 1 | 0 | 1 | 21 | 4 | 17 | 0.05882 | 0.9412 | 0.2017 | 0.8067 |
| 9 | 0 | 1 | 1 | 21 | 5 | 16 | 0 | 1 | 0.2017 | 0.8067 |
| 10 | 1 | 1 | 2 | 21 | 6 | 15 | 0.06667 | 0.9333 | 0.2683 | 0.7529 |
| 11 | 0 | 1 | 1 | 21 | 8 | 13 | 0 | 1 | 0.2683 | 0.7529 |
| 13 | 1 | 0 | 1 | 21 | 9 | 12 | 0.08333 | 0.9167 | 0.3517 | 0.6902 |
| 16 | 1 | 0 | 1 | 21 | 10 | 11 | 0.09091 | 0.9091 | 0.4426 | 0.6275 |
| 17 | 0 | 1 | 1 | 21 | 11 | 10 | 0 | 1 | 0.4426 | 0.6275 |
| 19 | 0 | 1 | 1 | 21 | 12 | 9 | 0 | 1 | 0.4426 | 0.6275 |
| 20 | 0 | 1 | 1 | 21 | 13 | 8 | 0 | 1 | 0.4426 | 0.6275 |
| 22 | 1 | 0 | 1 | 21 | 14 | 7 | 0.1429 | 0.8571 | 0.5854 | 0.5378 |
| 23 | 1 | 0 | 1 | 21 | 15 | 6 | 0.1667 | 0.8333 | 0.7521 | 0.4482 |
| 25 | 0 | 1 | 1 | 21 | 16 | 5 | 0 | 1 | 0.7521 | 0.4482 |
| 32 | 0 | 2 | 2 | 21 | 17 | 4 | 0 | 1 | 0.7521 | 0.4482 |
| 34 | 0 | 1 | 1 | 21 | 19 | 2 | 0 | 1 | 0.7521 | 0.4482 |
| 35 | 0 | 1 | 1 | 21 | 20 | 1 | 0 | 1 | 0.7521 | 0.4482 |

### 1.4.1 Summary

For the 6-MP patients at time 6 weeks, there are 21 patients [at risk](#def-number-at-risk). At $t=6$ there are 3 relapses and 1 censored observations.

The Kaplan-Meier factor is $(21-3)/21 = 0.857$. The number at risk for the next time ($t=7$) is $21-3-1=17$.

At time 7 weeks, there are 17 patients at risk. At $t=7$ there is 1 relapse and 0 censored observations. The Kaplan-Meier factor is $(17-1)/17 = 0.941$. The [Kaplan Meier estimate](#def-KM-estimator) is $0.857\times0.941=0.807$. The number at risk for the next time ($t=9$) is $17-1=16$.

Now, let’s [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) this [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [survival curve](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) using [`ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html) ([Figure 1.9](#fig-km-by-hand)):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> conflicts_prefer(dplyr::filter)
> km_table_censored <- km_table |> filter(Censored > 0)
> km_table |>
>   ggplot() +
>   aes(x = t2, y = `KM Survival Curve`) +
>   geom_step() +
>   geom_point(data = km_table_censored, shape = 3) +
>   expand_limits(x = 0, y = 0) +
>   xlab("Time in remission (weeks)") +
>   ylab("KM Survival Curve") +
>   scale_y_continuous(labels = scales::percent)
> ```
>
> [![A decreasing step function of time in remission in weeks, from 0 to 35. It starts at 100%, first drops at week 6, and ends near 45% after week 23. Plus signs mark the censoring times.](nonparametric-survival-analysis_files/figure-revealjs/km-by-hand-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-by-hand-plot-1.png "Figure 1.9: Kaplan-Meier curve for the 6-MP patients, calculated by hand. Plus signs mark the times at which patients were censored.")
>
> Figure 1.9: [Kaplan-Meier curve](#def-KM-estimator) for the 6-MP patients, calculated by hand. Plus signs mark the times at which patients were [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

# 2 Using the `survival` package in R

We don’t have to do these calculations by hand every time; the `survival` package and several others have functions available to automate many of these tasks (full list: <https://cran.r-project.org/web/views/Survival.html>).

## 2.1 The `Surv` function

To use the `survival` package, the first step is telling R how to combine the exit time and exit reason (censoring versus event) columns. The [`Surv()`](https://rdrr.io/pkg/survival/man/Surv.html) function accomplishes this task.

> **NOTE:**
>
> **Example 2.1 ([`Surv()`](https://rdrr.io/pkg/survival/man/Surv.html) with `drug6mp` data)**
>
> Show R code
>
> ``` numberSource
> library(survival)
> data_v3 <-
>   data_v2 |>
>   mutate(
>     surv2 = Surv(
>       time = t2,
>       event = (outcome == "relapsed")
>     )
>   )
>
> print(data_v3)
> #> # A tibble: 21 × 7
> #>     pair remstat     t1    t2 relapse outcome   surv2
> #>    <int> <chr>    <int> <int>   <int> <chr>    <Surv>
> #>  1     1 partial      1    10       1 relapsed    10 
> #>  2     2 complete    22     7       1 relapsed     7 
> #>  3     3 complete     3    32       0 censored    32+
> #>  4     4 complete    12    23       1 relapsed    23 
> #>  5     5 complete     8    22       1 relapsed    22 
> #>  6     6 partial     17     6       1 relapsed     6 
> #>  7     7 complete     2    16       1 relapsed    16 
> #>  8     8 complete    11    34       0 censored    34+
> #>  9     9 complete     8    32       0 censored    32+
> #> 10    10 complete    12    25       0 censored    25+
> #> # ℹ 11 more rows
> ```
>
> The output of [`Surv()`](https://rdrr.io/pkg/survival/man/Surv.html) is a vector of objects with class `Surv`. When we print this vector:
>
> - observations where the event was observed are printed as the event time (for example, `surv2 = 10` on line 1)
>
> - observations where the event was [right-censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) are printed as the censoring time with a plus sign (`+`; for example, `surv2 = 32+` on line 3).

## 2.2 The `survfit` function

Once we have constructed our `Surv` variable, we can calculate the [Kaplan-Meier estimate](#def-KM-estimator) of the [survival curve](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) using the [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) function.

> **NOTE:**
>
> The documentation for [`?survfit`](https://rdrr.io/pkg/survival/man/survfit.html) isn’t too helpful; the `survfit.formula` documentation is better.

> **NOTE:**
>
> **Example 2.2 ([`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) with `drug6mp` data)** Here we use [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) to create a `survfit` object, which contains the Kaplan-Meier estimate:
>
> Show R code
>
> ``` downlit
> km_model <- survfit(
>   formula = surv2 ~ 1,
>   data = data_v3
> )
> ```
>
> `print.survfit()` just gives some summary statistics:
>
> Show R code
>
> ``` downlit
> print(km_model)
> #> Call: survfit(formula = surv2 ~ 1, data = data_v3)
> #> 
> #>       n events median 0.95LCL 0.95UCL
> #> [1,] 21      9     23      16      NA
> ```
>
> `summary.survfit()` shows us the underlying Kaplan-Meier table:
>
> Show R code
>
> ``` downlit
> summary(km_model)
> #> Call: survfit(formula = surv2 ~ 1, data = data_v3)
> #> 
> #>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
> #>     6     21       3    0.857  0.0764        0.720        1.000
> #>     7     17       1    0.807  0.0869        0.653        0.996
> #>    10     15       1    0.753  0.0963        0.586        0.968
> #>    13     12       1    0.690  0.1068        0.510        0.935
> #>    16     11       1    0.627  0.1141        0.439        0.896
> #>    22      7       1    0.538  0.1282        0.337        0.858
> #>    23      6       1    0.448  0.1346        0.249        0.807
> ```
>
> We can specify which time points we want using the `times` argument:
>
> Show R code
>
> ``` downlit
> exit_times <- c(0, data_v3$t2)
> summary(km_model, times = exit_times)
> #> Call: survfit(formula = surv2 ~ 1, data = data_v3)
> #> 
> #>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
> #>     0     21       0    1.000  0.0000        1.000        1.000
> #>    10     15       1    0.753  0.0963        0.586        0.968
> #>     7     17       1    0.807  0.0869        0.653        0.996
> #>    32      4       0    0.448  0.1346        0.249        0.807
> #>    23      6       1    0.448  0.1346        0.249        0.807
> #>    22      7       1    0.538  0.1282        0.337        0.858
> #>     6     21       3    0.857  0.0764        0.720        1.000
> #>    16     11       1    0.627  0.1141        0.439        0.896
> #>    34      2       0    0.448  0.1346        0.249        0.807
> #>    32      4       0    0.448  0.1346        0.249        0.807
> #>    25      5       0    0.448  0.1346        0.249        0.807
> #>    11     13       0    0.753  0.0963        0.586        0.968
> #>    20      8       0    0.627  0.1141        0.439        0.896
> #>    19      9       0    0.627  0.1141        0.439        0.896
> #>     6     21       3    0.857  0.0764        0.720        1.000
> #>    17     10       0    0.627  0.1141        0.439        0.896
> #>    35      1       0    0.448  0.1346        0.249        0.807
> #>     6     21       3    0.857  0.0764        0.720        1.000
> #>    13     12       1    0.690  0.1068        0.510        0.935
> #>     9     16       0    0.807  0.0869        0.653        0.996
> #>     6     21       3    0.857  0.0764        0.720        1.000
> #>    10     15       1    0.753  0.0963        0.586        0.968
> ```
>
> [Figure 2.1](#fig-km-6mp) draws this curve.
>
> Show R code
>
> ``` downlit
> ?summary.survfit
> ```

## 2.3 Plotting estimated survival functions

We can plot `survfit` objects with [`plot()`](https://rdrr.io/r/graphics/plot.default.html), [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html), or [`ggsurvplot()`](https://rdrr.io/pkg/survminer/man/ggsurvplot.html). [Figure 2.1](#fig-km-6mp) uses [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> autoplot(km_model)
> ```
>
> [![A decreasing step curve with a wide gray band, for survival against time from 6 to 35. The curve starts at 86% at time 6 and ends at 45% after time 23. The band at the end runs from 25% to 81%. Plus signs lie on the curve at the censoring times.](nonparametric-survival-analysis_files/figure-revealjs/km-6mp-autoplot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-6mp-autoplot-1.png "Figure 2.1: Kaplan-Meier curve for the 6-MP patients, by autoplot(), with a 95% confidence band. Plus signs mark censored patients.")
>
> Figure 2.1: [Kaplan-Meier curve](#def-KM-estimator) for the 6-MP patients, by [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html), with a 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.

### 2.3.1 quantiles of survival curve

We can extract [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) with [`quantile()`](https://rdrr.io/r/stats/quantile.html):

Show R code

``` numberSource
km_model |>
  quantile(p = c(.25, .5)) |>
  as_tibble() |>
  mutate(p = c(.25, .5)) |>
  relocate(p, .before = everything())
```

## 2.4 R Packages Ecosystem for Survival Analysis

R provides a rich ecosystem of packages for survival analysis, ranging from core functionality to specialized visualization tools and advanced modeling capabilities.

### 2.4.1 Visualization Packages

#### ggsurvfit

**[`ggsurvfit`](https://www.danieldsjoberg.com/ggsurvfit/)** is a modern package for creating publication-ready survival plots using ggplot2.

- Developed by [Daniel D. Sjoberg](https://www.danieldsjoberg.com/) and collaborators
- Seamlessly integrates with ggplot2, allowing full customization using familiar ggplot2 syntax
- Key features:
  - Create [Kaplan-Meier](#def-KM-estimator) plots with `ggsurvfit()`
  - Add [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) with `add_confidence_interval()`
  - Add risk tables with `add_risktable()`
  - Add quantile annotations with `add_quantile()`
  - Support for [competing risks](../chapters/building-cox-models.llms.md#def-competing-risks) with `ggcuminc()`
- Produces publication-ready legends without showing raw variable names
- All plot elements are native ggplot2 layers, making customization straightforward
- Available on [CRAN](https://cran.r-project.org/web/packages/ggsurvfit/index.html) and [GitHub](https://github.com/pharmaverse/ggsurvfit)

#### survminer

**[`survminer`](https://cran.r-project.org/web/packages/survminer/index.html)** is another popular visualization package for survival analysis.

- Creates ggplot2-based survival plots using [`ggsurvplot()`](https://rdrr.io/pkg/survminer/man/ggsurvplot.html)
- Provides functions for visualizing [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) results
- Includes tools for testing [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) assumptions
- Offers built-in themes and color palettes for publication-quality plots
- Can display risk tables, cumulative events, and censoring counts

#### ggfortify

**[`ggfortify`](https://cran.r-project.org/web/packages/ggfortify/index.html)** extends ggplot2 with automatic plotting capabilities.

- Provides [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) method for `survfit` objects (demonstrated in [Example 2.2](#exm-survfit-drug6mp))
- One-line code to create survival curves with confidence intervals
- Automatically handles grouping variables and creates legends
- Shows censoring marks on plots by default
- Returns ggplot2 objects for further customization
- Also supports many other statistical objects beyond survival analysis

### 2.4.2 Additional Modeling Packages

Several packages extend the modeling capabilities beyond the core `survival` package:

- **[`flexsurv`](https://cran.r-project.org/web/packages/flexsurv/index.html)**: Flexible parametric survival models with a wide range of distributions
- **[`rms`](https://cran.r-project.org/web/packages/rms/index.html)** (Regression Modeling Strategies): Advanced regression modeling including survival models with tools for model validation and calibration
- **[`cmprsk`](https://cran.r-project.org/web/packages/cmprsk/index.html)**: [Competing risks](../chapters/building-cox-models.llms.md#def-competing-risks) regression using the [Fine-Gray model](../chapters/building-cox-models.llms.md#def-fine-gray)
- **[`mstate`](https://cran.r-project.org/web/packages/mstate/index.html)**: Multi-state survival models for complex event histories
- **[`timereg`](https://cran.r-project.org/web/packages/timereg/index.html)**: Flexible regression models for survival data, including [additive hazards models](../chapters/additive-hazards-models.llms.md#def-additive-haz)
- **[`frailtypack`](https://cran.r-project.org/web/packages/frailtypack/index.html)**: Frailty models for clustered or recurrent event data
- **[`riskRegression`](https://cran.r-project.org/web/packages/riskRegression/index.html)**: Risk prediction models and performance evaluation
- **[`pec`](https://cran.r-project.org/web/packages/pec/index.html)**: Prediction error curves for survival model validation
- **[`prodlim`](https://cran.r-project.org/web/packages/prodlim/index.html)**: Fast estimation of survival models including competing risks

### 2.4.3 Package Selection Guidance

For most standard survival analyses:

- Use **`survival`** for core functionality (Kaplan-Meier, Cox models, parametric models)
- Choose **`ggsurvfit`** for modern, customizable survival plots if you’re familiar with ggplot2
- Consider **`survminer`** as an alternative visualization package with many built-in features
- Use **`ggfortify`** if you want quick, automatic plots with minimal code

For specialized analyses:

- **Competing risks**: `cmprsk` or `riskRegression`
- **Multi-state models**: `mstate`
- **Flexible parametric models**: `flexsurv`
- **Clustered/recurrent events**: `frailtypack`
- **Model validation**: `rms` or `pec`

The [CRAN Survival Analysis Task View](https://cran.r-project.org/web/views/Survival.html) provides the most comprehensive and up-to-date list of available packages.

# 3 The log-rank test

(a.k.a. the Mantel-Cox test)

> **NOTE:**
>
> **Exercise 3.1** How do we test the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that two or more groups have the same time-to-event distribution?

> **NOTE:**
>
> *Solution 3.1*. One option is the **log-rank test**, which compares the [Kaplan-Meier estimates](#def-KM-estimator) of the [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of those groups.

Adapted from [\[5, Sec. IV, pp. 67–68\]](#ref-kleinbaum2012survival):

- The [log-rank test](#def-logrank-test) is a large-sample [chi-square test](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist).

- The log-rank test uses a [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) that compares KM curves between groups across all survival times.

- Like many other statistics used in chi-square tests, the log-rank statistic compares observed versus expected cell counts over categories of outcomes.

- The categories for the log-rank statistic are defined by each of the ordered failure times for the entire set of data being analyzed.

## 3.1 Notation

Suppose we are comparing $G\ge 2$ groups, indexed by $g = 1, \ldots, G$. Pool the failure times across all groups and let

- $t_1 < t_2 < \cdots < t_k$ be the **distinct ordered failure times** in the pooled data ($i = 1, \ldots, k$ indexes these times).

[Table 3.1](#tbl-logrank-notation) defines four [counts](https://morrison-lab.github.io/sds/data.html#def-count) for each ordered failure time $t_i$ and each group $g$.

> **NOTE:**
>
> | Symbol | Meaning |
> |----|----|
> | $d_{gi}$ | number of failures in group $g$ at time $t_i$ |
> | $r_{gi}$ | [number at risk](#def-number-at-risk) in group $g$ just before time $t_i$ |
> | $d_i = \sum_{g=1}^{G} d_{gi}$ | [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) failures at $t_i$ (pooled across groups) |
> | $r_i = \sum_{g=1}^{G} r_{gi}$ | total [at risk](#def-number-at-risk) at $t_i$ (pooled across groups) |
>
> Table 3.1: [Counts](https://morrison-lab.github.io/sds/data.html#def-count) at each ordered failure time $t_i$, by group and in total.

The notation of [Table 3.1](#tbl-logrank-notation) matches the $(d_i, r_i)$ notation used for the [Kaplan-Meier estimator](#def-KM-estimator) elsewhere in this chapter. Here we additionally split each count by group.

Kleinbaum [\[5, pp. 67–69\]](#ref-kleinbaum2012survival) uses $m_{if}$ and $n_{if}$ in place of $d_{gi}$ and $r_{gi}$; we changed letters here to stay consistent with the $(d_i, r_i)$ already used throughout this chapter.

## 3.2 Expected counts under the null

> **NOTE:**
>
> **Definition 3.1 (Expected number of failures under the null hypothesis)**
>
> Let $H_0$ be the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that all $G$ groups have the same [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). The **expected number of failures** in group $g$ at failure time $t_i$ is the product of the group’s [number at risk](#def-number-at-risk) $r_{gi}$ and the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{{\mathbb{h}}}_i= d_i/ r_i$ of the pooled groups [\[5, p. 68\]](#ref-kleinbaum2012survival):
>
> $$e_{gi} \stackrel{\text{def}}{=}r_{gi} \cdot\hat{{\mathbb{h}}}_i
> \tag{3.1}$$

The [expected number of failures](#def-logrank-expected) is also the group’s [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the people [at risk](#def-number-at-risk), times the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [number of failures](https://morrison-lab.github.io/sds/data.html#def-count):

$$e_{gi} = \underbrace{\frac{r_{gi}}{r_i}}_{\text{proportion at risk}} \cdot\underbrace{d_i}_{\text{total failures}}
\tag{3.2}$$

> **NOTE:**
>
> **Definition 3.2 (Observed minus expected score)**
>
> Let $O_g \stackrel{\text{def}}{=}\sum_{i=1}^{k} d_{gi}$ be the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [number of failures](https://morrison-lab.github.io/sds/data.html#def-count) in group $g$, and let $E_g \stackrel{\text{def}}{=}\sum_{i=1}^{k} e_{gi}$ be the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the group’s [expected numbers of failures](#def-logrank-expected). The **observed minus expected score** of group $g$ is the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) them [\[5, p. 69\]](#ref-kleinbaum2012survival):
>
> $$O_g - E_g \stackrel{\text{def}}{=}\sum_{i=1}^{k} \mathopen{}\left(d_{gi} - e_{gi}\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \tag{3.3}$$

> **NOTE:**
>
> **Example 3.1 (Observed and expected failures of four participants)**
>
> Group 1 has two participants, with events at times 1 and 2. Group 2 has two participants, one with an event at time 3 and one censored at time 4. The distinct failure times in the pooled data are $t_1 = 1$, $t_2 = 2$, and $t_3 = 3$, with the counts ([Section 3.1](#sec-logrank-notation)) in [Table 3.2](#tbl-logrank-hand).
>
> > **NOTE:**
> >
> > | $i$ | $t_i$ | $r_{1i}$ | $r_{2i}$ | $r_i$ | $d_{1i}$ | $d_i$ |
> > |-----|-------|----------|----------|-------|----------|-------|
> > | 1   | 1     | 2        | 2        | 4     | 1        | 1     |
> > | 2   | 2     | 1        | 2        | 3     | 1        | 1     |
> > | 3   | 3     | 0        | 2        | 2     | 0        | 1     |
> >
> > Table 3.2: [Numbers at risk](#def-number-at-risk) and [numbers of failures](https://morrison-lab.github.io/sds/data.html#def-count) for four participants in two groups.
>
> Group 1 had two failures, so $O_1 = 2$. Its [expected number of failures](#def-logrank-expected), according to [Equation 3.2](#eq-logrank-expected-share), is:
>
> $$\begin{aligned}
> E_1
> &= \sum_{i=1}^{3} \frac{r_{1i}}{r_i} \cdot d_i
> && \text{(sum of the expected counts over failure times)}
> \\
> &= \frac{2}{4} \cdot 1 + \frac{1}{3} \cdot 1 + \frac{0}{2} \cdot 1
> && \text{(substitute the counts)}
> \\
> &= \frac{1}{2} + \frac{1}{3} + 0
> && \text{(arithmetic)}
> \\
> &= \frac{5}{6}
> && \text{(common denominator 6)}
> \end{aligned}
> \tag{3.4}$$
>
> The [observed minus expected score](#def-logrank-score) of group 1 is $2 - 5/6 = 7/6$: group 1 had more failures than [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis).

> **NOTE:**
>
> **Proposition 3.1 (The observed minus expected scores of all groups add up to zero)**
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [observed minus expected scores](#def-logrank-score) of all $G$ groups is zero:
>
> $$\sum_{g=1}^{G} \mathopen{}\left(O_g - E_g\right)\mathclose{} = 0 % <!-- check-macro-expansions: allow: a gap between two counts -->
> \tag{3.5}$$

> **NOTE:**
>
> *Proof*. First, we add up the [expected numbers of failures](#def-logrank-expected) at one failure time $t_i$:
>
> $$\begin{aligned}
> \sum_{g=1}^{G} e_{gi}
> &= \sum_{g=1}^{G} r_{gi} \cdot\frac{d_i}{r_i}
> && \text{(definition)}
> \\
> &= \frac{d_i}{r_i} \cdot\sum_{g=1}^{G} r_{gi}
> && \text{(constant factor)}
> \\
> &= \frac{d_i}{r_i} \cdot r_i
> && \text{(total at risk)}
> \\
> &= d_i
> && \text{(multiply)}
> \end{aligned}
> \tag{3.6}$$
>
> Next, we add up the scores of the groups:
>
> $$\begin{aligned}
> \sum_{g=1}^{G} \mathopen{}\left(O_g - E_g\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> &= \sum_{g=1}^{G} \sum_{i=1}^{k} \mathopen{}\left(d_{gi} - e_{gi}\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> && \text{(definition)}
> \\
> &= \sum_{i=1}^{k} \sum_{g=1}^{G} \mathopen{}\left(d_{gi} - e_{gi}\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> && \text{(change the order)}
> \\
> &= \sum_{i=1}^{k} \mathopen{}\left(\sum_{g=1}^{G} d_{gi} - \sum_{g=1}^{G} e_{gi}\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> && \text{(split the sum)}
> \\
> &= \sum_{i=1}^{k} \mathopen{}\left(d_i- \sum_{g=1}^{G} e_{gi}\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> && \text{(total failures)}
> \\
> &= \sum_{i=1}^{k} \mathopen{}\left(d_i- d_i\right)\mathclose{} % <!-- check-macro-expansions: allow: a gap between two counts -->
> && \text{(sum of expected numbers)}
> \\
> &= 0
> && \text{(every term is zero)}
> \end{aligned}
> \tag{3.7}$$

> **NOTE:**
>
> **Example 3.2 (The score of the second group)**
>
> In [Example 3.1](#exm-logrank-score), group 2 had one failure, at time 3. Its [expected number of failures](#def-logrank-expected) is:
>
> $$\begin{aligned}
> E_2
> &= \frac{2}{4} \cdot 1 + \frac{2}{3} \cdot 1 + \frac{2}{2} \cdot 1
> && \text{(substitute the counts)}
> \\
> &= \frac{13}{6}
> && \text{(common denominator 6)}
> \end{aligned}
> \tag{3.8}$$
>
> Its [observed minus expected score](#def-logrank-score) is $1 - 13/6 = -7/6$. The score of group 1 is $7/6$, and the two scores add up to zero, as [Proposition 3.1](#prp-logrank-scores-sum) says.

## 3.3 Log-rank statistic (two groups)

According to [Proposition 3.1](#prp-logrank-scores-sum), the [observed minus expected scores](#def-logrank-score) of two groups add up to zero, so $O_1 - E_1 = -\mathopen{}\left(O_2 - E_2\right)\mathclose{}$. Both groups then give the same [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic).

> **NOTE:**
>
> **Theorem 3.1 (Log-rank statistic, two groups)** Suppose that the people are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), and that the [censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring). With two groups, the squared gap between the observed and [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) numbers of failures in either group, $(O_g - E_g)^2$, divided by the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_g - E_g\right)\mathclose{}}$ of that gap, approximately has the [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) $\chi^2_1$ when the groups have the same [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). The [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) is:
>
> $$\chi^2_{\text{LR}}
> \;=\; \frac{(O_g - E_g)^2}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_g - E_g\right)\mathclose{}}}
> \;\stackrel{H_0}{\ \dot{\sim} \ }\; \chi^2_1.
> \tag{3.9}$$
>
> Let $r_{1i}$ and $r_{2i}$ be the [numbers at risk](#def-number-at-risk) in groups 1 and 2 at time $t_i$ (i.e., $r_{gi}$ from [Section 3.1](#sec-logrank-notation)). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_g - E_g\right)\mathclose{}}$, summed over the failure times with more than one person [at risk](#def-number-at-risk), is
>
> $${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_g - E_g\right)\mathclose{}}
> \;=\; \sum_{i=1}^{k}
>    \frac{r_{1i}\, r_{2i}\, d_i\, (r_i - d_i)}{r_i^2\,(r_i - 1)}. % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \tag{3.10}$$
>
> For two groups, the variance is the same whether computed for group 1 or group 2. The [chi-squared](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is an approximation for large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) when the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $H_0$ is true.
>
> [\[5, pp. 69–70, two-group variance formula\]](#ref-kleinbaum2012survival)

> **NOTE:**
>
> *Proof*. **One failure time.** Consider a failure time $t_i$ with at least two people [at risk](#def-number-at-risk), and take the [counts](https://morrison-lab.github.io/sds/data.html#def-count) $d_i$, $r_{1i}$, and $r_{2i}$ as given. For each person $j$ at risk, let $F_j$ be 1 if that person fails at $t_i$, and 0 otherwise. Under $H_0$, with [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) people and [non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring), each person at risk has the same chance of failing at $t_i$. Every set of $d_i$ people among the $r_i$ people at risk is equally likely to be the set that fails. One person is then among the failures with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $d_i/r_i$, and two particular people both are with probability $\frac{d_i(d_i-1)}{r_i(r_i-1)}$. So $F_j$ is a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) variable with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $d_i/r_i$ and:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(F_j\right)\mathclose{}}
> &= \frac{d_i}{r_i}\mathopen{}\left(1-\frac{d_i}{r_i}\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(Bernoulli variance)}
> \\
> &= \frac{d_i(r_i-d_i)}{r_i^2} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(common denominator)}
> \end{aligned}
> \tag{3.11}$$
>
> For two different people $j$ and $l$, the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(F_j, F_l\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[F_j F_l\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[F_j\right]\mathclose{}}{\mathbb{E}\mathopen{}\left[F_l\right]\mathclose{}}
> \\ &\quad \text{(covariance identity)}
> \\
> &= \frac{d_i(d_i-1)}{r_i(r_i-1)} - \frac{d_i^2}{r_i^2} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(probabilities that both fail, and that each fails)}
> \\
> &= \frac{r_i d_i(d_i-1) - d_i^2(r_i-1)}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(common denominator)}
> \\
> &= \frac{d_i\mathopen{}\left[r_i(d_i-1) - d_i(r_i-1)\right]\mathclose{}}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(factor out } d_i \text{)}
> \\
> &= \frac{d_i\mathopen{}\left[r_i d_i - r_i - d_i r_i + d_i\right]\mathclose{}}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(distribute)}
> \\
> &= \frac{d_i(d_i - r_i)}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(} r_i d_i - d_i r_i = 0 \text{)}
> \\
> &= -\frac{d_i(r_i-d_i)}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(factor out } -1 \text{)}
> \end{aligned}
> \tag{3.12}$$
>
> The number of failures in group $g$, $d_{gi}$, adds $F_j$ over the $r_{gi}$ people of that group at risk, so its mean is $r_{gi}\hat{{\mathbb{h}}}_i$ with $\hat{{\mathbb{h}}}_i \stackrel{\text{def}}{=}d_i/r_i$, the same [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) number as in [Equation 3.1](#eq-logrank-expected). Its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) adds $r_{gi}$ variances and $r_{gi}(r_{gi}-1)$ covariances:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(d_{gi} - r_{gi}\hat{{\mathbb{h}}}_i\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &= {\operatorname{Var}\mathopen{}\left(d_{gi}\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(} r_{gi}\hat{{\mathbb{h}}}_i \text{ is a constant, given the counts)}
> \\
> &= r_{gi} \frac{d_i(r_i-d_i)}{r_i^2} - r_{gi}(r_{gi}-1)\frac{d_i(r_i-d_i)}{r_i^2(r_i-1)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(variance of a sum)}
> \\
> &= r_{gi} \frac{d_i(r_i-d_i)}{r_i^2} \mathopen{}\left(1 - \frac{r_{gi}-1}{r_i-1}\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(factor)}
> \\
> &= r_{gi} \frac{d_i(r_i-d_i)}{r_i^2} \cdot \frac{r_i-r_{gi}}{r_i-1} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(common denominator)}
> \\
> &= \frac{r_{1i}\, r_{2i}\, d_i (r_i-d_i)}{r_i^2 (r_i-1)}
> \\ &\quad \text{(} r_i - r_{gi} \text{ is the other group's number at risk)}
> \end{aligned}
> \tag{3.13}$$
>
> If only one person is at risk, then that person is the one who fails, so $d_{gi} - r_{gi}\hat{{\mathbb{h}}}_i$ is 0 for certain, and that failure time adds nothing to the variance.
>
> **All failure times.** Given everything that happened before $t_i$ and the counts at $t_i$, $d_{gi} - r_{gi}\hat{{\mathbb{h}}}_i$ has mean 0 under $H_0$. It is therefore [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with the same quantity at every earlier failure time, so the variance of $O_g - E_g = \sum_{i=1}^{k} (d_{gi} - r_{gi}\hat{{\mathbb{h}}}_i)$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the variances at the separate times. Each of those variances is the mean of [Equation 3.13](#eq-logrank-var-one-time) over the possible counts, because the mean given the counts is always 0. So the sum of [Equation 3.13](#eq-logrank-var-one-time) at the observed counts, which is [Equation 3.10](#eq-logrank-var-2grp), [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the variance of $O_g - E_g$.
>
> **Large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).** $O_g - E_g$ is a sum of uncorrelated terms with mean 0. Dividing it by its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) gives approximately a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variable in large samples, by the martingale version of the [central limit theorem](https://morrison-lab.github.io/pds/limit-theorems.html#thm-clt) [\[3, Sec. 3.6, p. 85\]](#ref-klein2003survival). Its proof is beyond these notes. In large samples the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) variance is close to the true one, so dividing by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the estimate gives the same approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). The [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of a standard Gaussian variable has the $\chi^2_1$ distribution.

[Equation 3.10](#eq-logrank-var-2grp) is the hypergeometric variance for the count of failures from group 1 at $t_i$ conditional on $(d_i, r_{1i}, r_{2i})$, summed over failure times. Each summand has the form $r_{1i} r_{2i} d_i (r_i - d_i) / [r_i^2 (r_i - 1)]$.

> **NOTE:**
>
> **Definition 3.3 (Log-rank test, Mantel-Cox test)** The **log-rank test**, also called the **Mantel-Cox test**, compares the [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}_1(t)$ and $\mathbb{S}_2(t)$ of two groups [\[6\]](#ref-wikipedia_log_rank_test), [\[7\]](#ref-wikipedia_mantel_cox_test). Its [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is $H_0:\; \mathbb{S}_1(t) = \mathbb{S}_2(t)$ [for all](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) $t \ge 0$. Its [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) is the log-rank [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) $\chi^2_{\text{LR}}$. [Theorem 3.1](#thm-logrank-two-group) states its equation and its approximate [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) under $H_0$, the [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) $\chi^2_1$. If $X\sim \chi^2_1$, then the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) $p$ of the log-rank test is [\[3, Ch. 7\]](#ref-klein2003survival), [\[5, Ch. 2\]](#ref-kleinbaum2012survival):
>
> $$p \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(X\ge \chi^2_{\text{LR}}\right)\mathclose{}} \tag{3.14}$$

> **NOTE:**
>
> *Remark 3.1* (The log-rank test compares its statistic with a quantile). At [significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) $\alpha$, the [log-rank test](#def-logrank-test) rejects $H_0$ when its [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is at most $\alpha$. The p-value is at most $\alpha$ exactly when $\chi^2_{\text{LR}}$ is at least the $1 - \alpha$ [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $\chi^2_1$ [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution).

> **NOTE:**
>
> **Example 3.3 (A log-rank test by hand)**
>
> We use the [log-rank test](#def-logrank-test) to compare the [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of the two groups in [Example 3.1](#exm-logrank-score). The [observed minus expected score](#def-logrank-score) of group 1 is $O_1 - E_1 = 7/6$. The variance estimate ([Equation 3.10](#eq-logrank-var-2grp)) is
>
> $$\begin{aligned}
> &{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_1 - E_1\right)\mathclose{}}
> \\
> &= \sum_{i=1}^{3} \frac{r_{1i}\, r_{2i}\, d_i\mathopen{}\left(r_i- d_i\right)\mathclose{}}{r_i^2 \mathopen{}\left(r_i- 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(variance estimate)}
> \\
> &= \frac{2 \cdot 2 \cdot 1 \cdot 3}{4^2 \cdot 3}
> + \frac{1 \cdot 2 \cdot 1 \cdot 2}{3^2 \cdot 2}
> + \frac{0 \cdot 2 \cdot 1 \cdot 1}{2^2 \cdot 1}
> && \text{(substitute the counts)}
> \\
> &= \frac{12}{48} + \frac{4}{18} + 0
> && \text{(arithmetic)}
> \\
> &= \frac{1}{4} + \frac{2}{9}
> && \text{(reduce fractions)}
> \\
> &= \frac{17}{36}
> && \text{(common denominator 36)}
> \end{aligned}
> \tag{3.15}$$
>
> The log-rank statistic ([Equation 3.9](#eq-logrank-stat-2grp)) is then
>
> $$\begin{aligned}
> \chi^2_{\text{LR}}
> &= \frac{(O_1 - E_1)^2}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_1 - E_1\right)\mathclose{}}}
> && \text{(log-rank statistic for two groups)}
> \\
> &= \frac{(7/6)^2}{17/36}
> && \text{(substitute)}
> \\
> &= \frac{49/36}{17/36}
> && \text{(square the numerator)}
> \\
> &= \frac{49}{17}
> && \text{(multiply top and bottom by 36)}
> \\
> &\approx 2.88.
> && \text{(arithmetic)}
> \end{aligned}
> \tag{3.16}$$
>
> The $0.95$ quantile of $\chi^2_1$ is approximately $3.84$, and $2.88 < 3.84$, so the log-rank test ([Definition 3.3](#def-logrank-test)) does not reject $H_0$ at $\alpha = 0.05$ (the p-value is approximately $0.09$). With only four participants, the large-sample $\chi^2_1$ approximation is rough; this example only illustrates the arithmetic.

## 3.4 Log-rank statistic (more than two groups)

For two or more groups, the [log-rank statistic](#def-logrank-test) uses the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [observed minus expected scores](#def-logrank-score), which we [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) by $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}$:

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}= {\mathopen{}\left(O_1 - E_1, \ldots, O_G - E_G\right)\mathclose{}}^{\top} % <!-- check-macro-expansions: allow: a gap between two counts -->
\tag{3.17}$$

According to [Proposition 3.1](#prp-logrank-scores-sum), the scores add up to zero, so they are not [linearly independent](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent). Let $\hat{\Sigma}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance–covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}$, and let $\hat{\Sigma}^{-}$ be a [generalized inverse](https://morrison-lab.github.io/lads/linear-algebra-generalized-inverses.html#def-generalized-inverse) of $\hat{\Sigma}$, for which any $G - 1$ of its rows and columns are enough. The [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) is a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form), and approximately has a [chi-squared distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) under $H_0$ [\[5, pp. 71–72\]](#ref-kleinbaum2012survival):

$$\chi^2_{\text{LR}}
= \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}}^{\top}}_{1 \times G} \; \underbrace{\hat{\Sigma}^{-}}_{G \times G} \; \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{D}}\vphantom{D}}}_{G \times 1}
\stackrel{H_0}{\ \dot{\sim} \ } \chi^2_{G - 1}
\tag{3.18}$$

In practice we don’t compute this by hand — every standard survival package ([`survival::survdiff`](https://rdrr.io/pkg/survival/man/survdiff.html) in R, `sts test` in Stata, `LIFETEST` in SAS) returns the exact log-rank statistic. Kleinbaum and Klein give the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) [formula](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) in the appendix to their Chapter 2 [\[5, p. 71\]](#ref-kleinbaum2012survival).

## 3.5 Approximate (Pearson-style) statistic

Sometimes only $O_g$ and $E_g$ are available, for example from a printed summary. Then the [variance–covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) can be replaced by a [diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) with the numbers $E_g$ on its diagonal, which gives the classic Pearson-style approximation.

> **NOTE:**
>
> **Definition 3.4 (Approximate log-rank statistic)**
>
> Let $O_g$ and $E_g$ be the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) and [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [numbers of failures](https://morrison-lab.github.io/sds/data.html#def-count) in each of $G$ groups, as in [Section 3.1](#sec-logrank-notation). The **approximate log-rank statistic** is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the groups of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) gap between $O_g$ and $E_g$, divided by $E_g$ [\[5, p. 71\]](#ref-kleinbaum2012survival):
>
> $$\chi^2_{\text{approx}} \stackrel{\text{def}}{=}\sum_{g=1}^{G} \frac{\mathopen{}\left(O_g - E_g\right)\mathclose{}^2}{E_g} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \tag{3.19}$$

> **NOTE:**
>
> **Theorem 3.2 (With two groups, the approximate log-rank statistic is at most the log-rank statistic)** Suppose that there are two groups, and that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_1 - E_1\right)\mathclose{}}$ of [Equation 3.10](#eq-logrank-var-2grp) is positive. Then the [approximate log-rank statistic](#def-approx-logrank) $\chi^2_{\text{approx}}$ is at most the [log-rank statistic](#def-logrank-test) $\chi^2_{\text{LR}}$:
>
> $$\chi^2_{\text{approx}} \le \chi^2_{\text{LR}}
> \tag{3.20}$$

> **NOTE:**
>
> *Proof*. Let $q_i \stackrel{\text{def}}{=}r_{1i}/r_i$ be the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the people [at risk](#def-number-at-risk) at time $t_i$ who are in group 1, and let $d \stackrel{\text{def}}{=}\sum_{i=1}^{k} d_i$ be the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [number of failures](https://morrison-lab.github.io/sds/data.html#def-count). According to [Equation 3.1](#eq-logrank-expected), $E_1 = \sum_{i=1}^{k} d_i q_i$. The two [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) numbers add up to $d$, so $E_2 = d - E_1$.
>
> First, we find an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) for the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate). At a failure time with at least two people at risk, its term is:
>
> $$\begin{aligned}
> \frac{r_{1i}\, r_{2i}\, d_i \mathopen{}\left(r_i - d_i\right)\mathclose{}}{r_i^2 \mathopen{}\left(r_i - 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &= d_i \cdot\frac{r_{1i}}{r_i} \cdot\frac{r_{2i}}{r_i} \cdot\frac{r_i - d_i}{r_i - 1} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(split the fraction)}
> \\
> &= d_i q_i \mathopen{}\left(1 - q_i\right)\mathclose{} \cdot\frac{r_i - d_i}{r_i - 1} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(definition of } q_i \text{)}
> \\
> &\le d_i q_i \mathopen{}\left(1 - q_i\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(} d_i \ge 1 \text{)}
> \end{aligned}
> \tag{3.21}$$
>
> At a failure time with one person at risk, $q_i$ is 0 or 1, so $d_i q_i \mathopen{}\left(1 - q_i\right)\mathclose{}$ is 0. We [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) [Equation 3.21](#eq-approx-logrank-term) over the failure times:
>
> $${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_1 - E_1\right)\mathclose{}} \le \sum_{i=1}^{k} d_i q_i \mathopen{}\left(1 - q_i\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \tag{3.22}$$
>
> Next, we use the fact that a sum of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) is not negative:
>
> $$\begin{aligned}
> 0
> &\le \sum_{i=1}^{k} d_i {\mathopen{}\left(q_i - \frac{E_1}{d}\right)\mathclose{}}^2 % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(no term is negative)}
> \\
> &= \sum_{i=1}^{k} d_i \mathopen{}\left(q_i^2 - 2 q_i \frac{E_1}{d} + \frac{E_1^2}{d^2}\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(expand the square)}
> \\
> &= \sum_{i=1}^{k} d_i q_i^2 - 2 \frac{E_1}{d} \sum_{i=1}^{k} d_i q_i + \frac{E_1^2}{d^2} \sum_{i=1}^{k} d_i % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(split the sum)}
> \\
> &= \sum_{i=1}^{k} d_i q_i^2 - 2 \frac{E_1^2}{d} + \frac{E_1^2}{d} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(substitute } E_1 \text{ and } d \text{)}
> \\
> &= \sum_{i=1}^{k} d_i q_i^2 - \frac{E_1^2}{d} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(add the last two terms)}
> \end{aligned}
> \tag{3.23}$$
>
> According to [Equation 3.23](#eq-approx-logrank-squares), $\sum_{i=1}^{k} d_i q_i^2$ is at least $E_1^2/d$. This fact gives an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) for the right side of [Equation 3.22](#eq-approx-logrank-var-bound):
>
> $$\begin{aligned}
> \sum_{i=1}^{k} d_i q_i \mathopen{}\left(1 - q_i\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &= \sum_{i=1}^{k} d_i q_i - \sum_{i=1}^{k} d_i q_i^2 % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(distribute)}
> \\
> &= E_1 - \sum_{i=1}^{k} d_i q_i^2 % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(substitute } E_1 \text{)}
> \\
> &\le E_1 - \frac{E_1^2}{d} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(result of the last display)}
> \\
> &= \frac{\mathopen{}\left(d - E_1\right)\mathclose{} E_1}{d} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(factor out } E_1/d \text{)}
> \\
> &= \frac{E_1 E_2}{d}
> \\ &\quad \text{(substitute } E_2 \text{)}
> \end{aligned}
> \tag{3.24}$$
>
> Finally, we compare the two [statistics](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic). The gaps in the two groups have the same square, because $O_2 - E_2 = -\mathopen{}\left(O_1 - E_1\right)\mathclose{}$. The variance estimate is positive, so $E_1 E_2$ is positive too:
>
> $$\begin{aligned}
> \chi^2_{\text{approx}}
> &= \frac{\mathopen{}\left(O_1 - E_1\right)\mathclose{}^2}{E_1} + \frac{\mathopen{}\left(O_1 - E_1\right)\mathclose{}^2}{E_2} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \\ &\quad \text{(the gaps have the same square)}
> \\
> &= \mathopen{}\left(O_1 - E_1\right)\mathclose{}^2 \cdot\frac{E_2 + E_1}{E_1 E_2} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \\ &\quad \text{(common denominator)}
> \\
> &= \mathopen{}\left(O_1 - E_1\right)\mathclose{}^2 \cdot\frac{d}{E_1 E_2} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \\ &\quad \text{(} E_1 + E_2 = d \text{)}
> \\
> &\le \frac{\mathopen{}\left(O_1 - E_1\right)\mathclose{}^2}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(O_1 - E_1\right)\mathclose{}}} % <!-- check-macro-expansions: allow: a gap between two counts -->
> \\ &\quad \text{(the variance bounds)}
> \\
> &= \chi^2_{\text{LR}}
> \\ &\quad \text{(log-rank statistic)}
> \end{aligned}
> \tag{3.25}$$

> **NOTE:**
>
> **Example 3.4 (The approximate statistic for four participants)**
>
> [Example 3.3](#exm-logrank-test) has 3 failures and gives two of the three numbers that we need:
>
> - $O_1 - E_1 = 7/6$;
> - $E_1 = 5/6$.
>
> The two [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) numbers add up to 3, so $E_2 = 13/6$. The [approximate log-rank statistic](#def-approx-logrank) is:
>
> $$\begin{aligned}
> \chi^2_{\text{approx}}
> &= \frac{(7/6)^2}{5/6} + \frac{(7/6)^2}{13/6}
> && \text{(one term for each group)}
> \\
> &= \frac{49}{30} + \frac{49}{78}
> && \text{(simplify each fraction)}
> \\
> &\approx 1.63 + 0.63
> && \text{(divide)}
> \\
> &= 2.26
> && \text{(add)}
> \end{aligned}
> \tag{3.26}$$
>
> The [log-rank statistic](#def-logrank-test) in [Example 3.3](#exm-logrank-test) is larger, about $2.88$, as [Theorem 3.2](#thm-approx-logrank) says.

> **NOTE:**
>
> *Remark 3.2* (The approximate log-rank statistic rejects less often). A smaller [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) has a larger [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value). So with two groups, the [approximate log-rank statistic](#def-approx-logrank) never rejects the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) when the [log-rank test](#def-logrank-test) does not. Peto and Pike [\[8\]](#ref-peto1973conservatism) proved that the approximation is conservative in this sense.

## 3.6 The `survdiff` function

Show R code

``` downlit
?survdiff
```

> **NOTE:**
>
> **Example 3.5 ([`survdiff()`](https://rdrr.io/pkg/survival/man/survdiff.html) with `drug6mp` data)**
>
> Now we are going to compare the placebo and 6-MP data. We need to reshape the data to make it usable with the standard `survival` workflow:
>
> Show R code
>
> ``` downlit
> library(survival)
> library(tidyr)
> data_v4 <-
>   data_v3 |>
>   select(pair, remstat, t1, t2, outcome) |>
>   # here we are going to change the data from a wide format to long:
>   pivot_longer(
>     cols = c(t1, t2),
>     names_to = "treatment",
>     values_to = "exit_time"
>   ) |>
>   mutate(
>     treatment = treatment |>
>       case_match(
>         "t1" ~ "placebo",
>         "t2" ~ "6-MP"
>       ),
>     outcome = if_else(
>       treatment == "placebo",
>       "relapsed",
>       outcome
>     ),
>     surv = Surv(
>       time = exit_time,
>       event = (outcome == "relapsed")
>     )
>   )
> ```
>
> Using this long data format, we can fit a [Kaplan-Meier curve](#def-KM-estimator) for each treatment group simultaneously:
>
> Show R code
>
> ``` downlit
> km_model2 <-
>   survfit(
>     formula = surv ~ treatment,
>     data = data_v4
>   )
> ```
>
> [Figure 3.1](#fig-km-6mp-placebo) plots both curves together:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > km_model2 |> autoplot()
> > ```
> >
> > [![Two decreasing step curves with shaded bands, for survival against time from 1 to 35. The placebo curve falls from 90% at time 1 to 0% at time 23. The 6-MP curve is higher at every time, falls from 86% at time 6 to 45% at time 23, and stays there. The two bands overlap in part until about time 11 and are apart after that.](nonparametric-survival-analysis_files/figure-revealjs/km-6mp-placebo-autoplot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-6mp-placebo-autoplot-1.png "Figure 3.1: Kaplan-Meier curves for the 6-MP and placebo patients, with 95% confidence bands. Plus signs mark censored patients.")
> >
> > Figure 3.1: [Kaplan-Meier curves](#def-KM-estimator) for the 6-MP and placebo patients, with 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.
>
> We can also perform something like a [t-test](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-two-sample-t-test), where the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is that the curves are the same. [Table 3.3](#tbl-logrank-6mp) shows the per-time $(d_{gi}, r_{gi})$ counts and the expected counts $e_{gi}$ from [Equation 3.1](#eq-logrank-expected):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > o_e <- data_v4 |>
> >   arrange(exit_time) |>
> >   mutate(
> >     .by = treatment,
> >     n_exited = row_number(),
> >     n_at_risk = n() - n_exited + 1
> >   ) |>
> >   dplyr::summarize(
> >     .by = all_of(c("exit_time", "treatment")),
> >     n_at_risk = max(n_at_risk),
> >     n_events = sum(outcome == "relapsed")
> >   ) |>
> >   tidyr::pivot_wider(
> >     names_from = "treatment",
> >     values_from = c(n_at_risk, n_events)
> >   ) |>
> >   tidyr::fill(
> >     starts_with("n_at_risk"),
> >     .direction = "up"
> >   ) |>
> >   replace_na(list("n_events_placebo" = 0,
> >                   "n_events_6-MP" = 0)) |>
> >   mutate(
> >     n_at_risk = rowSums(across(starts_with("n_at_risk"))),
> >     n_events = rowSums(across(starts_with("n_events"))),
> >     marginal_hazard = n_events / n_at_risk,
> >     expected_6mp = marginal_hazard * `n_at_risk_6-MP`,
> >     expected_plc = marginal_hazard * n_at_risk_placebo,
> >     diff_6mp = `n_events_6-MP` - expected_6mp,
> >     diff_plc = n_events_placebo - expected_plc
> >   ) |>
> >   filter(n_events > 0)
> >
> > o_e
> > ```
> >
> > Table 3.3: [Observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) and [expected](#def-logrank-expected) [event counts](https://morrison-lab.github.io/sds/data.html#def-count) for the 6-MP [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), for the [log-rank test](#def-logrank-test). Each row is one exit time $t_i$ (`exit_time`). In group $g$, `n_at_risk_*` is the [number at risk](#def-number-at-risk) $r_{gi}$, and `n_events_*` is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) $d_{gi}$. Over both groups, `n_at_risk` is $r_i$, `n_events` is $d_i$, and `marginal_hazard` is the pooled [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $\hat{{\mathbb{h}}}_i = d_i / r_i$. The [expected count](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) $e_{gi}$ from [Equation 3.1](#eq-logrank-expected) is `expected_*`. The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $d_{gi} - e_{gi}$ at each time, which adds to $O_g - E_g$, is `diff_*`.
>
> [Table 3.4](#tbl-sum-obs-exp) shows $O_g$ and $E_g$ for each group:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > o_e_summ <- o_e |>
> >   select(expected_6mp, expected_plc, `n_events_6-MP`, n_events_placebo) |>
> >   colSums() |>
> >   tibble::as_tibble_row()
> > pander::pander(o_e_summ)
> > ```
> >
> > | expected_6mp | expected_plc | n_events_6-MP | n_events_placebo |
> > |:------------:|:------------:|:-------------:|:----------------:|
> > |    19.25     |    10.75     |       9       |        21        |
> >
> > Table 3.4: Sums of observed and expected events for the 6-MP data.
>
> Let group $g = 1$ be 6-MP and group $g = 2$ be placebo. The [approximate log-rank statistic](#def-approx-logrank) is
>
> $$\chi^2_{\text{approx}} = \sum_{g=1}^{2} \frac{\mathopen{}\left(O_g - E_g\right)\mathclose{}^2}{E_g}, \tag{3.27}$$
>
> which [Table 3.5](#tbl-logrank-pearson) computes from [Table 3.4](#tbl-sum-obs-exp):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > o_e_summ |>
> >   mutate(
> >     "6mp" = (`n_events_6-MP` - expected_6mp)^2 / expected_6mp,
> >     "placebo" = (n_events_placebo - expected_plc)^2 / expected_plc,
> >     sum = `6mp` + placebo,
> >     .keep = "none"
> >   ) |>
> >   pander::pander()
> > ```
> >
> > |  6mp  | placebo |  sum  |
> > |:-----:|:-------:|:-----:|
> > | 5.458 |  9.775  | 15.23 |
> >
> > Table 3.5: Each group’s term in [Equation 3.27](#eq-logrank-pearson-approx), and their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), for the 6-MP [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> R gives us both the exact and approximate results:
>
> Show R code
>
> ``` downlit
> survdiff(
>   formula = surv ~ treatment,
>   data = data_v4
> )
> #> Call:
> #> survdiff(formula = surv ~ treatment, data = data_v4)
> #> 
> #>                    N Observed Expected (O-E)^2/E (O-E)^2/V
> #> treatment=6-MP    21        9     19.3      5.46      16.8
> #> treatment=placebo 21       21     10.7      9.77      16.8
> #> 
> #>  Chisq= 16.8  on 1 degrees of freedom, p= 4e-05
> ```
>
> By default, [`survdiff()`](https://rdrr.io/pkg/survival/man/survdiff.html) ignores any pairing, but we can use [`strata()`](https://rdrr.io/pkg/survival/man/strata.html) to perform something similar to a [paired t-test](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-paired-t-test):
>
> Show R code
>
> ``` downlit
> lrank_test <- survdiff(
>   formula = surv ~ treatment + strata(pair),
>   data = data_v4
> )
> lrank_test
> #> Call:
> #> survdiff(formula = surv ~ treatment + strata(pair), data = data_v4)
> #> 
> #>                    N Observed Expected (O-E)^2/E (O-E)^2/V
> #> treatment=6-MP    21        9     16.5      3.41      10.7
> #> treatment=placebo 21       21     13.5      4.17      10.7
> #> 
> #>  Chisq= 10.7  on 1 degrees of freedom, p= 0.001
> ```
>
> Accounting for pairing reduces the significance of the difference.

> **NOTE:**
>
> **Example 3.6 (Bone Marrow Transplant Data)** Data from Copelan et al. [\[9\]](#ref-copelan1991treatment)
>
> [Figure 3.2](#fig-bmt-mst) shows the states that a patient can pass through.
>
> > **NOTE:**
> >
> > [![Diagram with arrows from transplant to platelet recovery, acute GVHD, relapse, and death, where platelet recovery and acute GVHD can follow each other in either order and each can lead to relapse or death](../images/bone%20marrow%20multi-stage%20model.png)](../images/bone%20marrow%20multi-stage%20model.png "Figure 3.2: Recovery process from a bone marrow transplant (Figure 1.1 of @klein2003survival).")
> >
> > Figure 3.2: Recovery process from a bone marrow transplant (Figure 1.1 of Klein and Moeschberger [\[3\]](#ref-klein2003survival)).
>
> ##### Study design
>
> ###### Treatment
>
> - **allogeneic** (from a donor) **bone marrow transplant therapy**
>
> ###### Inclusion criteria
>
> - **acute myeloid leukemia (AML)**
> - **acute lymphoblastic leukemia (ALL).**
>
> ###### Possible intermediate events
>
> - **graft vs. host disease (GVHD)**: an immunological rejection response to the transplant
> - **platelet recovery**: a return of platelet count to normal levels.
>
> One or the other, both in either order, or neither may occur.
>
> ###### End point events
>
> - relapse of the disease
> - death
>
> Any or all of these events may be censored.
>
> ##### `KMsurv::bmt` data in R
>
> Show R code
>
> ``` downlit
> library(KMsurv)
> ?bmt
> ```
>
> ##### Analysis plan
>
> - We concentrate for now on disease-free survival (`t2` and `d3`) for the three risk groups, ALL, AML Low Risk, and AML High Risk.
> - We will construct the Kaplan-Meier survival curves, compare them, and test for differences.
> - We will construct the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves and compare them.
> - We will estimate the [hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard), interpret, and compare them.
>
> ##### Kaplan-Meier survival curves
>
> code to preprocess and model `bmt` data
>
> ``` downlit
> library(KMsurv)
> library(survival)
> data(bmt)
>
> bmt <-
>   bmt |>
>   as_tibble() |>
>   mutate(
>     group = group |>
>       factor(
>         labels = c("ALL", "Low Risk AML", "High Risk AML")
>       ),
>     surv = Surv(t2, d3)
>   )
>
> km_model1 <- survfit(
>   formula = surv ~ group,
>   data = bmt
> )
> ```
>
> [Figure 3.3](#fig-km-bmt) shows one curve for each group.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggfortify)
> > autoplot(
> >   km_model1,
> >   conf.int = TRUE,
> >   ylab = "Pr(disease-free survival)",
> >   xlab = "Time since transplant (days)"
> > ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three decreasing step curves with shaded bands over about 2600 days. The curve for low-risk AML is highest: it levels off near 55%, then drops to 46% near day 2200. The curve for ALL levels off near 35%, and the curve for high-risk AML near 24%. The band for ALL overlaps both others.](nonparametric-survival-analysis_files/figure-revealjs/km-bmt-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-bmt-plot-1.png "Figure 3.3: Kaplan-Meier curves of disease-free survival by disease group, with 95% confidence bands. Plus signs mark censored patients.")
> >
> > Figure 3.3: [Kaplan-Meier curves](#def-KM-estimator) of disease-free [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) by disease group, with 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.
>
> ##### Test for differences among the disease groups
>
> Here we compute a chi-square test for assocation between disease group (`group`) and disease-free survival:
>
> Show R code
>
> ``` downlit
> survdiff(surv ~ group, data = bmt)
> #> Call:
> #> survdiff(formula = surv ~ group, data = bmt)
> #> 
> #>                      N Observed Expected (O-E)^2/E (O-E)^2/V
> #> group=ALL           38       24     21.9     0.211     0.289
> #> group=Low Risk AML  54       25     40.0     5.604    11.012
> #> group=High Risk AML 45       34     21.2     7.756    10.529
> #> 
> #>  Chisq= 13.8  on 2 degrees of freedom, p= 0.001
> ```
>
> ##### Cumulative Hazard Curves for Bone-Marrow Transplant (`bmt`) data
>
> The [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}(t)$ is defined in the [introductory survival chapter](../chapters/intro-to-survival-analysis.llms.md), and the [Kaplan-Meier (product-limit) estimator](#def-KM-estimator) gives the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{{\mathbb{H}}}_{KM}(t) = -{\operatorname{log}\mathopen{}\left\{{\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}$, which is discussed in [Chapter 4](#sec-nelson-aalen) alongside the [Nelson-Aalen estimator](#def-na-cuhaz-est).
>
> [Figure 3.4](#fig-cuhaz-bmt-km) draws one curve for each group.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > autoplot(
> >   km_model1,
> >   fun = "cumhaz",
> >   conf.int = FALSE,
> >   ylab = "Cumulative hazard (disease-free survival)",
> >   xlab = "Time since transplant (days)"
> > ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three rising step curves over about 2600 days. The curve for high-risk AML is highest and levels off at 1.4. The curve for ALL levels off at 1.0. The curve for low-risk AML reaches 0.6, then steps up to 0.8 near day 2200.](nonparametric-survival-analysis_files/figure-revealjs/cuhaz-bmt-km-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/cuhaz-bmt-km-plot-1.png "Figure 3.4: Estimated cumulative hazard of relapse or death by disease group: minus the log of each Kaplan-Meier curve. Plus signs mark censored patients.")
> >
> > Figure 3.4: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse or death by disease group: minus the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of each [Kaplan-Meier curve](#def-KM-estimator). Plus signs mark [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) patients.

# 4 Nelson-Aalen Estimates of Cumulative Hazard and Survival

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Survival Regression with the Cox Model I*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-04.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture10ProportionalHazardsModel.pdf)) covers [Greenwood’s variance](#thm-greenwood) for the [Kaplan-Meier estimator](#def-KM-estimator), the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), and the [Nelson-Aalen estimator](#def-na-cuhaz-est), using the `bmt` data [\[10\]](#ref-rocke2021epi204).

## 4.1 The Nelson-Aalen estimator and its variance

> **NOTE:**
>
> **Definition 4.1 (Nelson-Aalen estimator)** Let $t_1, t_2, \dots$ be the times of the [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), in increasing order. For each time $t_i$:
>
> - $d_i$ is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at $t_i$;
> - $r_i$ is the [number at risk](#def-number-at-risk) at $t_i$;
> - $\hat{{\mathbb{h}}}_i \stackrel{\text{def}}{=}d_i/r_i$ is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [discrete-time hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) at $t_i$.
>
> The **Nelson-Aalen estimator** of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the estimates $\hat{{\mathbb{h}}}_i$ over the event times up to $t$ [\[3, p. 94\]](#ref-klein2003survival), [\[11\]](#ref-wikipedia_nelson_aalen):
>
> $$\hat{{\mathbb{H}}}_{NA}(t) \stackrel{\text{def}}{=}\sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}}\hat{{\mathbb{h}}}_i \tag{4.1}$$

> **NOTE:**
>
> **Example 4.1 (Cumulative hazard of relapse for the 6-MP patients)** Of the 21 patients who received 6-MP, 3 relapsed in week 6. In week 7, 17 patients were still [at risk](#def-number-at-risk), and 1 relapsed. The [Nelson-Aalen estimate](#def-na-cuhaz-est) at week 7 adds the two [hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \hat{{\mathbb{H}}}_{NA}(7)
> &= \hat{{\mathbb{h}}}_1 + \hat{{\mathbb{h}}}_2
> && \text{(two event times up to week 7)}
> \\
> &= \frac{3}{21} + \frac{1}{17}
> && \text{(events divided by number at risk)}
> \\
> &\approx 0.202
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.2}$$
>
> [Figure 4.1](#fig-na-cuhaz-est) shows the estimate at every time. It stays constant between relapses.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > na_6mp <- survival::survfit(
> >   survival::Surv(t2, relapse) ~ 1,
> >   data = drug6mp
> > )
> > na_6mp_steps <-
> >   tibble::tibble(
> >     week = na_6mp$time,
> >     cuhaz = na_6mp$cumhaz
> >   ) |>
> >   tibble::add_row(week = 0, cuhaz = 0, .before = 1) |>
> >   dplyr::mutate(surv = exp(-cuhaz))
> > na_6mp_week_7 <- na_6mp_steps |> dplyr::filter(week == 7)
> >
> > na_6mp_steps |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week, y = cuhaz) +
> >   ggplot2::geom_step(linewidth = 1) +
> >   ggplot2::geom_point(data = na_6mp_week_7, size = 3) +
> >   ggplot2::labs(
> >     x = "Time in remission (weeks)",
> >     y = "Estimated cumulative hazard of relapse"
> >   )
> > ```
> >
> > [![Increasing step function of time in weeks. It is 0 until week 6, jumps to about 0.14, and rises in six more jumps to about 0.75 at week 23. A point marks the value 0.20 at week 7.](nonparametric-survival-analysis_files/figure-revealjs/na-cuhaz-est-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/na-cuhaz-est-plot-1.png "Figure 4.1: Nelson-Aalen estimate for the 21 patients who received 6-MP. The point marks week 7.")
> >
> > Figure 4.1: [Nelson-Aalen estimate](#def-na-cuhaz-est) for the 21 patients who received 6-MP. The [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) marks week 7.

> **NOTE:**
>
> **Theorem 4.1 (Variance of Nelson-Aalen estimator)** Suppose that [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) can happen only at particular times. Call those times $t_1, t_2, \ldots$ in increasing order, and let ${\mathbb{h}}_i$ be the [discrete-time hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) at $t_i$. As in [Greenwood’s estimator](#thm-greenwood), treat the [numbers at risk](#def-number-at-risk) $r_i$ as constants, and treat the numbers of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $d_i$ as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) variables ${\operatorname{Bin}\mathopen{}\left(r_i, {\mathbb{h}}_i\right)\mathclose{}}$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [Nelson-Aalen estimator](#def-na-cuhaz-est), ${\operatorname{Var}\mathopen{}\left(\hat{{\mathbb{H}}}_{NA}(t)\right)\mathclose{}}$, is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{{\mathbb{H}}}_{NA}(t)\right)\mathclose{}}
> &= \sum_{t_i \le t}\frac{(d_i/r_i)(1-d_i/r_i)}{r_i}\\ % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &\approx \sum_{t_i \le t}\frac{d_i}{r_i^2} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \end{aligned}
> \tag{4.3}$$
>
> The second line is close to the first when few of the people [at risk](#def-number-at-risk) have the event at any one time.

> **NOTE:**
>
> *Proof*. The [Nelson-Aalen estimator](#def-na-cuhaz-est) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{{\mathbb{h}}}_i \stackrel{\text{def}}{=}d_i/r_i$:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\hat{{\mathbb{H}}}_{NA}(t)\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\sum_{t_i \le t} \frac{d_i}{r_i}\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(definition of the estimator)}
> \\
> &= \sum_{t_i \le t} {\operatorname{Var}\mathopen{}\left(\frac{d_i}{r_i}\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(independence)}
> \\
> &= \sum_{t_i \le t} \frac{1}{r_i^2} {\operatorname{Var}\mathopen{}\left(d_i\right)\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\ &\quad \text{(variance of a constant times a variable)}
> \\
> &= \sum_{t_i \le t} \frac{1}{r_i^2}\, r_i {\mathbb{h}}_i (1-{\mathbb{h}}_i)
> \\ &\quad \text{(binomial variance)}
> \\
> &= \sum_{t_i \le t} \frac{{\mathbb{h}}_i (1-{\mathbb{h}}_i)}{r_i}
> \\ &\quad \text{(} r_i / r_i^2 = 1 / r_i \text{)}
> \end{aligned}
> \tag{4.4}$$
>
> Replacing each unknown ${\mathbb{h}}_i$ with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $d_i/r_i$ gives the first line of [Equation 4.3](#eq-var-NA-cuhaz-est). When $d_i$ is small compared with $r_i$, the factor $1-d_i/r_i$ is close to 1, and leaving it out gives the second line:
>
> $$\begin{aligned}
> \frac{(d_i/r_i)(1-d_i/r_i)}{r_i} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> &\approx \frac{d_i/r_i}{r_i} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(} 1-d_i/r_i \approx 1 \text{)} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> \\
> &= \frac{d_i}{r_i^2} % <!-- check-macro-expansions: allow: d_i counts failures here -->
> && \text{(dividing by } r_i \text{ twice divides by } r_i^2 \text{)}
> \end{aligned}
> \tag{4.5}$$

> **NOTE:**
>
> **Example 4.2 (Two variance estimates for the 6-MP patients)** [Figure 4.2](#fig-var-NA-drug6mp) compares the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) from the two lines of [Equation 4.3](#eq-var-NA-cuhaz-est) for the patients who received 6-MP.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data("drug6mp", package = "KMsurv")
> > na_drug_arm <- survival::survfit(
> >   survival::Surv(t2, relapse) ~ 1,
> >   data = drug6mp
> > )
> > na_drug_arm_se <- with(
> >   summary(na_drug_arm),
> >   tibble::tibble(
> >     time,
> >     reported = std.chaz,
> >     `First line` = sqrt(
> >       cumsum((n.event / n.risk) * (1 - n.event / n.risk) / n.risk)
> >     ),
> >     `Second line` = sqrt(cumsum(n.event / n.risk^2))
> >   )
> > )
> > stopifnot(all.equal(na_drug_arm_se$reported, na_drug_arm_se$`Second line`))
> > na_drug_arm_last <- tail(na_drug_arm_se, 1)
> >
> > na_drug_arm_se |>
> >   tibble::add_row(
> >     time = 0, `First line` = 0, `Second line` = 0,
> >     .before = 1
> >   ) |>
> >   tidyr::pivot_longer(
> >     c("First line", "Second line"),
> >     names_to = "formula",
> >     values_to = "se"
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = time, y = se, color = formula, linetype = formula) +
> >   ggplot2::geom_step(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Time in remission (weeks)",
> >     y = "Standard error of the cumulative hazard",
> >     color = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two increasing step functions of time in weeks, both starting at 0. The one for the second line of the formula lies a little higher from the first event on. Both jump most at the first event, in week 6, and then rise in smaller steps, the largest in weeks 22 and 23.](nonparametric-survival-analysis_files/figure-revealjs/var-NA-drug6mp-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/var-NA-drug6mp-plot-1.png "Figure 4.2: Standard errors of the Nelson-Aalen estimate for the 6-MP patients, from the two lines of Equation 4.3.")
> >
> > Figure 4.2: [Standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [Nelson-Aalen estimate](#def-na-cuhaz-est) for the 6-MP patients, from the two lines of [Equation 4.3](#eq-var-NA-cuhaz-est).
>
> After the last [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), in week 23, the two standard errors are 0.260 and 0.279. From the first event on, the second line is the larger one, because it leaves out a factor that is less than 1. By default, the [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) function reports the second line.

> **NOTE:**
>
> **Definition 4.2 (Nelson-Aalen estimator of the survival function)**
>
> Let ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ be a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), and let $\hat{{\mathbb{H}}}_{NA}(t)$ be the [Nelson-Aalen estimator](#def-na-cuhaz-est) of its [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}(t)$. The **Nelson-Aalen estimator of the survival function** ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ replaces the cumulative hazard with $\hat{{\mathbb{H}}}_{NA}(t)$ in the [identity](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t)\right\}\mathclose{}}$ [\[3, p. 94\]](#ref-klein2003survival):
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}_{NA}(t)\right\}\mathclose{}}
> \tag{4.6}$$

> **NOTE:**
>
> **Example 4.3 (Probability of staying in remission for 7 weeks)** In [Example 4.1](#exm-na-cuhaz-est), the [Nelson-Aalen estimate](#def-na-cuhaz-est) of the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at week 7 is about 0.202. The [Nelson-Aalen estimate of the survival function](#def-na-surv-est) is:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(7\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}_{NA}(7)\right\}\mathclose{}}
> && \text{(definition of the estimator)}
> \\
> &\approx 0.817
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.7}$$
>
> So the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of staying in remission for more than 7 weeks is about 82%. [Figure 4.3](#fig-na-surv-est) shows ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ at every time $t$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > na_6mp_steps |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week, y = surv) +
> >   ggplot2::geom_step(linewidth = 1) +
> >   ggplot2::geom_point(data = na_6mp_week_7, size = 3) +
> >   ggplot2::ylim(0, 1) +
> >   ggplot2::labs(
> >     x = "Time in remission (weeks)",
> >     y = "Estimated probability of remission"
> >   )
> > ```
> >
> > [![Decreasing step function of time in weeks. It is 1 until week 6, drops to about 0.87, and falls in six smaller drops to about 0.47 at week 23. A point marks the value 0.82 at week 7.](nonparametric-survival-analysis_files/figure-revealjs/na-surv-est-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/na-surv-est-plot-1.png "Figure 4.3: Nelson-Aalen estimate of the survival function for the 21 patients who received 6-MP. The point marks week 7.")
> >
> > Figure 4.3: [Nelson-Aalen estimate of the survival function](#def-na-surv-est) for the 21 patients who received 6-MP. The [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) marks week 7.

> **NOTE:**
>
> **Theorem 4.2 (The Nelson-Aalen survival estimate is a product over the event times)** The [Nelson-Aalen estimator of the survival function](#def-na-surv-est) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ is the product of one factor for each [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time up to $t$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} = \prod_{t_i \le t}{\operatorname{exp}\mathopen{}\left\{-\frac{d_i}{r_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts events here -->
> \tag{4.8}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}_{NA}(t)\right\}\mathclose{}}
> && \text{(definition of the estimator)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\sum_{t_i \le t}\frac{d_i}{r_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts events here -->
> && \text{(definition of } \hat{{\mathbb{H}}}_{NA}(t) \text{)}
> \\
> &= \prod_{t_i \le t}{\operatorname{exp}\mathopen{}\left\{-\frac{d_i}{r_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: d_i counts events here -->
> && \text{(exponential of a sum)}
> \end{aligned}
> \tag{4.9}$$

> **NOTE:**
>
> **Example 4.4 (Two factors for the first 7 weeks)**
>
> For the 6-MP patients, two [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times are at most 7 weeks:
>
> - in week 6, 3 of 21 patients relapsed;
> - in week 7, 1 of 17 patients relapsed.
>
> [Theorem 4.2](#thm-na-surv-product) gives:
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(7\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-\frac{3}{21}\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{-\frac{1}{17}\right\}\mathclose{}}
> && \text{(one factor for each event time)}
> \\
> &\approx 0.867 \cdot 0.943
> && \text{(evaluate the exponentials)}
> \\
> &\approx 0.817
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.10}$$
>
> This value agrees with [Example 4.3](#exm-na-surv-est).

> **NOTE:**
>
> *Remark 4.1* (The Nelson-Aalen and Kaplan-Meier estimates use different factors). At each [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $t_i$, the [Nelson-Aalen estimate of the survival function](#def-na-surv-est) has the factor $\hat{\kappa}^{NA}_i = {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}}$. The [Kaplan-Meier estimate](#def-KM-estimator) has the factor $\hat{\kappa}^{KM}_i = 1 - \hat{{\mathbb{h}}}_i$ there. The two factors are close when few of the people [at risk](#def-number-at-risk) have the event at $t_i$. In that case $\hat{{\mathbb{h}}}_i$ is near 0, and $1 - \hat{{\mathbb{h}}}_i$ is the [linear approximation](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-linear-approximation) of ${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}}$ at 0.

> **NOTE:**
>
> **Theorem 4.3 (The Nelson-Aalen survival estimate is at least the Kaplan-Meier estimate)** In every [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and at every time $t$, the [Nelson-Aalen estimate of the survival function](#def-na-surv-est) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ is at least as large as the [Kaplan-Meier estimate](#def-KM-estimator) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} \ge {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}
> \tag{4.11}$$

> **NOTE:**
>
> *Proof*. At each [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $t_i$, the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{{\mathbb{h}}}_i = d_i/r_i$ is at least 0 and at most 1.
>
> First, we compare the two factors at $t_i$. According to [Theorem 7 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-exp-above-tangent), applied at $-\hat{{\mathbb{h}}}_i$:
>
> $${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}} \ge 1 - \hat{{\mathbb{h}}}_i
> \tag{4.12}$$
>
> Next, we multiply these [inequalities](https://morrison-lab.github.io/mds/algebra-basics.html#def-non-strict-inequality) over the event times up to $t$. No factor is negative, because $\hat{{\mathbb{h}}}_i \le 1$, so the product keeps the direction of the inequality:
>
> $$\prod_{t_i \le t}{\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}} \ge \prod_{t_i \le t}\mathopen{}\left(1 - \hat{{\mathbb{h}}}_i\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{4.13}$$
>
> The left side is ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$, according to [Theorem 4.2](#thm-na-surv-product). The right side is ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$, according to [Equation 1.13](#eq-km-estimator).

> **NOTE:**
>
> **Example 4.5 (The two estimates for the 6-MP patients at week 7)**
>
> In [Example 4.4](#exm-na-surv-product), the [Nelson-Aalen estimate](#def-na-surv-est) at week 7 is ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(7\right)\mathclose{}} \approx 0.817$. The [Kaplan-Meier estimate](#def-KM-estimator) uses the same two [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event):
>
> $$\begin{aligned}
> {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(7\right)\mathclose{}}
> &= \mathopen{}\left(1 - \frac{3}{21}\right)\mathclose{} \cdot\mathopen{}\left(1 - \frac{1}{17}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(one factor for each event time)}
> \\
> &= \frac{18}{21} \cdot\frac{16}{17}
> && \text{(subtract)}
> \\
> &\approx 0.807
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.14}$$
>
> The Nelson-Aalen estimate is larger by 0.01, as [Theorem 4.3](#thm-na-above-km) says.

> **NOTE:**
>
> **Theorem 4.4 (The Nelson-Aalen survival estimate minus the Kaplan-Meier estimate is at most half the sum of the squared hazard estimates)** Let $d_i$ be the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at the [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $t_i$, let $r_i$ be the [number at risk](#def-number-at-risk) at $t_i$, and let $\hat{{\mathbb{h}}}_i \stackrel{\text{def}}{=}d_i/r_i$ be the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at $t_i$. At every time $t$, the [Nelson-Aalen estimate](#def-na-surv-est) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ minus the [Kaplan-Meier estimate](#def-KM-estimator) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ is at most half the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the estimated hazards up to $t$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} - {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} \le \frac{1}{2} {\sum_{t_i \le t} \mathopen{}\left(\hat{{\mathbb{h}}}_i^2\right)\mathclose{}}
> \tag{4.15}$$

> **NOTE:**
>
> *Proof*. First, we compare the two factors at one [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $t_i$. According to [Theorem 7 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-exp-above-tangent), $1 - u \le {\operatorname{exp}\mathopen{}\left\{-u\right\}\mathclose{}}$ [for every](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) $u$. We [integrate](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) both sides from 0 to $\hat{{\mathbb{h}}}_i$:
>
> $$\int_{u=0}^{\hat{{\mathbb{h}}}_i} \mathopen{}\left(1 - u\right)\mathclose{} \, du \le \int_{u=0}^{\hat{{\mathbb{h}}}_i} {\operatorname{exp}\mathopen{}\left\{-u\right\}\mathclose{}} \, du
> \tag{4.16}$$
>
> Evaluating both sides gives:
>
> $$\hat{{\mathbb{h}}}_i - \frac{1}{2} \hat{{\mathbb{h}}}_i^2 \le 1 - {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}}
> \tag{4.17}$$
>
> We add ${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}}$ to both sides:
>
> $${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}} + \hat{{\mathbb{h}}}_i - \frac{1}{2} \hat{{\mathbb{h}}}_i^2 \le 1
> \tag{4.18}$$
>
> We add $\frac{1}{2} \hat{{\mathbb{h}}}_i^2$ to both sides:
>
> $${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}} + \hat{{\mathbb{h}}}_i \le 1 + \frac{1}{2} \hat{{\mathbb{h}}}_i^2
> \tag{4.19}$$
>
> We subtract $1$ from both sides:
>
> $${\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}} - \mathopen{}\left(1 - \hat{{\mathbb{h}}}_i\right)\mathclose{} \le \frac{1}{2} \hat{{\mathbb{h}}}_i^2 % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{4.20}$$
>
> Next, we follow the gap from one event time to the next. Let $t_1, t_2, \ldots$ be the event times in increasing order, and let $\delta_i \stackrel{\text{def}}{=}{\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_i\right)\mathclose{}} - {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_i\right)\mathclose{}}$ be the gap at $t_i$. Before $t_1$, both [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are 1, so let $t_0 \stackrel{\text{def}}{=}0$ and $\delta_0 \stackrel{\text{def}}{=}0$. Let $a_i \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}_i\right\}\mathclose{}}$ be the [Nelson-Aalen](#def-na-surv-est) factor at $t_i$, and let $b_i \stackrel{\text{def}}{=}1 - \hat{{\mathbb{h}}}_i$ be the [Kaplan-Meier](#def-KM-estimator) factor. Each estimate at $t_i$ is its value at $t_{i-1}$ times its factor at $t_i$, so $\delta_i$ has two parts:
>
> $$\delta_i = a_i \delta_{i-1} + \mathopen{}\left(a_i - b_i\right)\mathclose{} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \tag{4.21}$$
>
> To check [Equation 4.21](#eq-na-km-gap-parts), we start from its right side:
>
> $$\begin{aligned}
> &a_i \delta_{i-1} + \mathopen{}\left(a_i - b_i\right)\mathclose{} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &= a_i \mathopen{}\left({\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} - {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}\right)\mathclose{} + \mathopen{}\left(a_i - b_i\right)\mathclose{} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &\quad \text{(definition of } \delta_{i-1} \text{)}
> \\
> &= a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} - a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} + \mathopen{}\left(a_i - b_i\right)\mathclose{} {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &\quad \text{(distribute the first factor)}
> \\
> &= a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} - a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} + a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} - b_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &\quad \text{(distribute the last factor)}
> \\
> &= a_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_{i-1}\right)\mathclose{}} - b_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &\quad \text{(the two middle terms add to 0)}
> \\
> &= {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_i\right)\mathclose{}} - b_i {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}
> \\
> &\quad \text{(one more Nelson-Aalen factor)}
> \\
> &= {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t_i\right)\mathclose{}} - {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_i\right)\mathclose{}}
> \\
> &\quad \text{(one more Kaplan-Meier factor)}
> \\
> &= \delta_i
> \\
> &\quad \text{(definition of } \delta_i \text{)}
> \end{aligned}
> \tag{4.22}$$
>
> Each part has an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound):
>
> - **First part:** $\delta_{i-1} \ge 0$, according to [Theorem 4.3](#thm-na-above-km). The factor $a_i$ is at most 1, because $\hat{{\mathbb{h}}}_i$ is at least 0. So the first part is at most $\delta_{i-1}$.
> - **Second part:** $a_i - b_i$ is at least 0, according to [Equation 4.12](#eq-na-km-factor-order). It is at most $\frac{1}{2} \hat{{\mathbb{h}}}_i^2$, according to [Equation 4.20](#eq-na-km-gap-factor). The factor ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_{i-1}\right)\mathclose{}}$ is at most 1. So the second part is at most $\frac{1}{2} \hat{{\mathbb{h}}}_i^2$.
>
> Together, these [bounds](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) show how much the gap can grow at $t_i$:
>
> $$\delta_i \le \delta_{i-1} + \frac{1}{2} \hat{{\mathbb{h}}}_i^2
> \tag{4.23}$$
>
> Finally, consider any time $t$. Before $t_1$, both sides of [Equation 4.15](#eq-na-km-gap) are 0. From $t_1$ on, let $t_k$ be the last event time up to $t$. We apply [Equation 4.23](#eq-na-km-gap-growth) at $t_k$, then at $t_{k-1}$, and so on back to $t_1$:
>
> $$\delta_k \le \delta_0 + \frac{1}{2} \sum_{i=1}^{k} \hat{{\mathbb{h}}}_i^2
> \tag{4.24}$$
>
> Here $\delta_0 = 0$. Neither estimate changes between event times, so $\delta_k$ is the gap at $t$, and [Equation 4.24](#eq-na-km-gap-total) is [Equation 4.15](#eq-na-km-gap).

> **NOTE:**
>
> **Example 4.6 (The two survival estimates for the placebo patients)** [Figure 4.4](#fig-na-km-gap) shows both [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the 21 patients in the `drug6mp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) who received the placebo. All of them relapsed.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > placebo_fit <- survival::survfit(survival::Surv(t1) ~ 1, data = drug6mp)
> > placebo_gap <-
> >   tibble::tibble(
> >     week = placebo_fit$time,
> >     at_risk = placebo_fit$n.risk,
> >     relapses = placebo_fit$n.event
> >   ) |>
> >   dplyr::mutate(
> >     hazard = relapses / at_risk,
> >     na = exp(-cumsum(hazard)),
> >     km = cumprod(1 - hazard),
> >     gap = na - km,
> >     bound = cumsum(hazard^2) / 2
> >   )
> > stopifnot(
> >   "the gap is largest at week 12" =
> >     placebo_gap$week[which.max(placebo_gap$gap)] == 12
> > )
> >
> > placebo_gap |>
> >   tibble::add_row(week = 0, na = 1, km = 1, .before = 1) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = week) +
> >   ggplot2::geom_step(ggplot2::aes(y = na, colour = "Nelson-Aalen")) +
> >   ggplot2::geom_step(ggplot2::aes(y = km, colour = "Kaplan-Meier")) +
> >   ggplot2::labs(
> >     x = "Time in remission (weeks)",
> >     y = "Estimated probability of remission",
> >     colour = "Estimate"
> >   )
> > ```
> >
> > [![Two decreasing step functions of time in weeks, both 1 at week 0. They nearly coincide for the first 4 weeks. The Nelson-Aalen curve is then higher, by up to 0.05 at week 12. At week 23 the Kaplan-Meier curve is 0 and the Nelson-Aalen curve is 0.03.](nonparametric-survival-analysis_files/figure-revealjs/na-km-gap-placebo-1.png)](nonparametric-survival-analysis_files/figure-revealjs/na-km-gap-placebo-1.png "Figure 4.4: Nelson-Aalen and Kaplan-Meier estimates of the survival function for the 21 placebo patients.")
> >
> > Figure 4.4: [Nelson-Aalen](#def-na-surv-est) and [Kaplan-Meier estimates](#def-KM-estimator) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the 21 placebo patients.
>
> - **Week 1:** 2 of 21 patients relapse. The [Nelson-Aalen estimate](#def-na-surv-est) is larger by 0.004, and the [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) in [Theorem 4.4](#thm-na-km-gap) is 0.005.
> - **Week 12:** only 6 patients are still [at risk](#def-number-at-risk), and 2 of them relapse. The gap reaches its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum), 0.046, and the [bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) is 0.172.
> - **Week 23:** the last patient relapses. The [Kaplan-Meier estimate](#def-KM-estimator) is 0. The Nelson-Aalen estimate is 0.029, because an [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is never 0.
>
> The bound is close to the gap at week 1. Later, as fewer patients remain at risk, the bound is much larger than the gap.

> **NOTE:**
>
> **Definition 4.3 (Kaplan-Meier estimator of the cumulative hazard)**
>
> Let ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ be the [Kaplan-Meier estimator](#def-KM-estimator) of a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}(t)$, and let $t$ be a time at which ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ is positive. The **Kaplan-Meier estimator of the cumulative hazard** is an [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) of ${\mathbb{H}}(t)$. It is minus the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ [\[3, p. 93\]](#ref-klein2003survival):
>
> $$\hat{{\mathbb{H}}}_{KM}(t) \stackrel{\text{def}}{=}-{\operatorname{log}\mathopen{}\left\{{\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \tag{4.25}$$

> **NOTE:**
>
> **Proposition 4.1 (The Kaplan-Meier cumulative hazard estimate is a sum over the event times)** Let $t$ be a time at which the [Kaplan-Meier estimate](#def-KM-estimator) ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ is positive. The [Kaplan-Meier estimator of the cumulative hazard](#def-km-cuhaz-est) $\hat{{\mathbb{H}}}_{KM}(t)$ is minus a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) with one term, ${\operatorname{log}\mathopen{}\left\{1 - d_i/r_i\right\}\mathclose{}}$, for each of the [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) up to $t$:
>
> $$\hat{{\mathbb{H}}}_{KM}(t) = -{\sum_{t_i \le t} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{1 - \frac{d_i}{r_i}\right\}\mathclose{}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{4.26}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \hat{{\mathbb{H}}}_{KM}(t)
> &= -{\operatorname{log}\mathopen{}\left\{{\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(definition)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{\prod_{t_i \le t}\mathopen{}\left(1 - \frac{d_i}{r_i}\right)\mathclose{}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(definition of } {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} \text{)}
> \\
> &= -{\sum_{t_i \le t} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{1 - \frac{d_i}{r_i}\right\}\mathclose{}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(log of a product)}
> \end{aligned}
> \tag{4.27}$$

> **NOTE:**
>
> **Example 4.7 (Two cumulative hazard estimates for the 6-MP patients)**
>
> At week 7, [Proposition 4.1](#prp-km-cuhaz-sum) gives:
>
> $$\begin{aligned}
> \hat{{\mathbb{H}}}_{KM}(7)
> &= -{\operatorname{log}\mathopen{}\left\{\frac{18}{21}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\frac{16}{17}\right\}\mathclose{}}
> && \text{(two event times)}
> \\
> &\approx 0.154 + 0.061
> && \text{(evaluate the logs)}
> \\
> &= 0.215
> && \text{(add)}
> \end{aligned}
> \tag{4.28}$$
>
> The [Nelson-Aalen estimate](#def-na-cuhaz-est) in [Example 4.1](#exm-na-cuhaz-est) is smaller, at $\hat{{\mathbb{H}}}_{NA}(7) \approx 0.202$. The order is the reverse of the order of the [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), because minus the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of a larger number is smaller.

[Theorem 4.4](#thm-na-km-gap) gives an [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) on how far the [Nelson-Aalen estimate](#def-na-surv-est) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) can be from the [product-limit estimate](#def-KM-estimator). The two are close while the [estimated hazards](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are small. For the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz), the [Nelson-Aalen estimator](#def-na-cuhaz-est) performs better in small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) than the [estimator](#def-km-cuhaz-est) based on the product-limit estimate [\[3, pp. 93–94\]](#ref-klein2003survival). It also directly [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the cumulative hazard. The `"fleming-harrington"` method for [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) reduces to Nelson-Aalen when the data are unweighted.

## 4.2 Application to `bmt` dataset

Show R code

``` downlit
na_fit <- survfit(
  formula = surv ~ group,
  type = "fleming-harrington",
  data = bmt
)

km_fit <- survfit(
  formula = surv ~ group,
  type = "kaplan-meier",
  data = bmt
)

km_and_na <-
  bind_rows(
    .id = "model",
    "Kaplan-Meier" = km_fit |> fortify(surv.connect = TRUE),
    "Nelson-Aalen" = na_fit |> fortify(surv.connect = TRUE)
  ) |>
  as_tibble()
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> km_and_na |>
>   ggplot() +
>   aes(x = time, y = surv, col = model) +
>   geom_step() +
>   facet_grid(. ~ strata) +
>   labs(
>     x = "Survival time (t, days)",
>     y = "Survival probability, S(t) = P(T>t)",
>     col = NULL
>   ) +
>   theme(legend.position = "bottom")
> ```
>
> [![Three panels, one for each disease group, with two decreasing step curves in each. The Nelson-Aalen curve lies just above the Kaplan-Meier curve, and the two are never more than about 0.01 apart.](nonparametric-survival-analysis_files/figure-revealjs/km-na-bmt-plot-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-na-bmt-plot-1.png "Figure 4.5: Kaplan-Meier and Nelson-Aalen estimates of the survival function for each disease group.")
>
> Figure 4.5: [Kaplan-Meier](#def-KM-estimator) and [Nelson-Aalen estimates](#def-na-cuhaz-est) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for each disease group.

In [Figure 4.5](#fig-km-na-bmt), the [Kaplan-Meier](#def-KM-estimator) and [Nelson-Aalen estimates](#def-na-cuhaz-est) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) are very similar for this dataset.

> **NOTE:**
>
> **Exercise 4.1** Compute the Nelson-Aalen (NA) estimated survival curve for the data in [Table 1.4](#tbl-surv1), by hand.

> **NOTE:**
>
> *Solution 4.1*. [Example 1.9](#exm-km-curve-by-hand) has the same first three steps, so start from the values of $\hat{{\mathbb{h}}}(y)$ in [Table 1.7](#tbl-km-hazard). Steps 4 and 5 are different.
>
> This code computes the new quantities:
>
> Show R code
>
> ``` downlit
> na_curve <-
>   km_curve |>
>   mutate(
>     cusum_hazard = cumsum(hazard),
>     na_surv_curve = exp(-cusum_hazard)
>   )
>
> na_columns <-
>   na_curve |>
>   mutate(
>     hazard_text = over_at_risk(events, "red", at_risk),
>     previous = dplyr::lag(round(cusum_hazard, 4)),
>     hazard_sum = dplyr::if_else(
>       is.na(previous),
>       hazard_text,
>       paste0(previous, " + ", hazard_text)
>     )
>   ) |>
>   transmute(
>     `$\\ecuhaz_{NA}(y)$` = as_math(
>       paste0(hazard_sum, " = ", round(cusum_hazard, 4))
>     ),
>     `$\\esnaaf{y}$` = as_math(round(na_surv_curve, 4))
>   )
> ```
>
> **Step 4: add up the values of** $\hat{{\mathbb{h}}}(y)$. The [Nelson-Aalen cumulative hazard estimate](#def-na-cuhaz-est) is $\hat{{\mathbb{H}}}_{NA}(y) = \sum_{{\mathopen{}\left\{j:\ y_j \le y\right\}\mathclose{}}} \hat{{\mathbb{h}}}(y_j)$. It starts at 0: let $y_0 \stackrel{\text{def}}{=}0$ and $\hat{{\mathbb{H}}}_{NA}(y_0) \stackrel{\text{def}}{=}0$. At each exit time $y_k$, add the new value of $\hat{{\mathbb{h}}}$ to the previous result:
>
> $$\hat{{\mathbb{H}}}_{NA}(y_k) = \hat{{\mathbb{H}}}_{NA}(y_{k-1}) + \hat{{\mathbb{h}}}(y_k) \tag{4.29}$$
>
> [Table 4.1](#tbl-na-cuhaz) adds this quantity. The code keeps every digit and rounds only what it prints, so the last printed digit can be off by 1, as it is at $y= 10$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(cbind(km_columns[, c(1, 2, 6, 8)], na_columns[, 1]), align = "c")
> > ```
> >
> > | $y$ | ${{\color{red}{d(y)}}}$ | ${{\color{teal}{r(y)}}}$ | $\hat{{\mathbb{h}}}(y)$ | $\hat{{\mathbb{H}}}_{NA}(y)$ |
> > |:--:|:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{9}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ |
> > | ${3}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{8}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{8}}} = 0.125}$ | ${0.1111 + {{\color{red}{1}}} / {{\color{teal}{8}}} = 0.2361}$ |
> > | ${7}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{7}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{7}}} = 0.1429}$ | ${0.2361 + {{\color{red}{1}}} / {{\color{teal}{7}}} = 0.379}$ |
> > | ${10}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{6}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{6}}} = 0.1667}$ | ${0.379 + {{\color{red}{1}}} / {{\color{teal}{6}}} = 0.5456}$ |
> > | ${13}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{5}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{5}}} = 0}$ | ${0.5456 + {{\color{red}{0}}} / {{\color{teal}{5}}} = 0.5456}$ |
> > | ${15}$ | ${{{\color{red}{1}}}}$ | ${{{\color{teal}{4}}}}$ | ${{{\color{red}{1}}} / {{\color{teal}{4}}} = 0.25}$ | ${0.5456 + {{\color{red}{1}}} / {{\color{teal}{4}}} = 0.7956}$ |
> > | ${16}$ | ${{{\color{red}{0}}}}$ | ${{{\color{teal}{3}}}}$ | ${{{\color{red}{0}}} / {{\color{teal}{3}}} = 0}$ | ${0.7956 + {{\color{red}{0}}} / {{\color{teal}{3}}} = 0.7956}$ |
> >
> > Table 4.1: Step 4: [Nelson-Aalen cumulative hazard estimate](#def-na-cuhaz-est) at each exit time.
>
> **Step 5: convert the result.** The [Nelson-Aalen](#def-na-cuhaz-est) version of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(y\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}_{NA}(y)\right\}\mathclose{}} \tag{4.30}$$
>
> The [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the [product of the exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#cor-exp-sum), so this [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is also a product over the exit times up to $y$:
>
> $${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(y\right)\mathclose{}} = \prod_{{\mathopen{}\left\{j:\ y_j \le y\right\}\mathclose{}}} {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{h}}}(y_j)\right\}\mathclose{}} \tag{4.31}$$
>
> [Table 4.2](#tbl-na-curve) adds this quantity, and leaves out ${{\color{red}{d(y)}}}$ and ${{\color{teal}{r(y)}}}$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > knitr::kable(cbind(km_columns[, c(1, 8)], na_columns), align = "c")
> > ```
> >
> > | $y$ | $\hat{{\mathbb{h}}}(y)$ | $\hat{{\mathbb{H}}}_{NA}(y)$ | ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(y\right)\mathclose{}}$ |
> > |:--:|:--:|:--:|:--:|
> > | ${1}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ | ${{{\color{red}{1}}} / {{\color{teal}{9}}} = 0.1111}$ | ${0.8948}$ |
> > | ${3}$ | ${{{\color{red}{1}}} / {{\color{teal}{8}}} = 0.125}$ | ${0.1111 + {{\color{red}{1}}} / {{\color{teal}{8}}} = 0.2361}$ | ${0.7897}$ |
> > | ${7}$ | ${{{\color{red}{1}}} / {{\color{teal}{7}}} = 0.1429}$ | ${0.2361 + {{\color{red}{1}}} / {{\color{teal}{7}}} = 0.379}$ | ${0.6846}$ |
> > | ${10}$ | ${{{\color{red}{1}}} / {{\color{teal}{6}}} = 0.1667}$ | ${0.379 + {{\color{red}{1}}} / {{\color{teal}{6}}} = 0.5456}$ | ${0.5795}$ |
> > | ${13}$ | ${{{\color{red}{0}}} / {{\color{teal}{5}}} = 0}$ | ${0.5456 + {{\color{red}{0}}} / {{\color{teal}{5}}} = 0.5456}$ | ${0.5795}$ |
> > | ${15}$ | ${{{\color{red}{1}}} / {{\color{teal}{4}}} = 0.25}$ | ${0.5456 + {{\color{red}{1}}} / {{\color{teal}{4}}} = 0.7956}$ | ${0.4513}$ |
> > | ${16}$ | ${{{\color{red}{0}}} / {{\color{teal}{3}}} = 0}$ | ${0.7956 + {{\color{red}{0}}} / {{\color{teal}{3}}} = 0.7956}$ | ${0.4513}$ |
> >
> > Table 4.2: Step 5: [Nelson-Aalen](#def-na-cuhaz-est) version of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at each exit time.

> **NOTE:**
>
> **Exercise 4.2** Implement the NA [survival curve](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) in R.

> **NOTE:**
>
> *Solution 4.2*. See [Table 4.2](#tbl-na-curve) in [Solution 4.1](#sol-na-curve-by-hand) for the manual implementation.

> **NOTE:**
>
> **Exercise 4.3** In the setting of [Exercise 4.2](#exr-na-survfit), check the output of your implementation against the version in the `survival` package.

> **NOTE:**
>
> *Solution 4.3*. Compare [Solution 4.2](#sol-na-survfit) with the version from the `survival` package:
>
> Show R code
>
> ``` downlit
> NA_model <-
>   data1 |>
>   survfit(formula = surv ~ 1,
>           type = "fleming-harrington")
>
> NA_model |> summary()
> #> Call: survfit(formula = surv ~ 1, data = data1, type = "fleming-harrington")
> #> 
> #>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
> #>     1      9       1    0.895  0.0994        0.720        1.000
> #>     3      8       1    0.790  0.1321        0.569        1.000
> #>     7      7       1    0.685  0.1506        0.445        1.000
> #>    10      6       1    0.579  0.1599        0.337        0.995
> #>    15      4       1    0.451  0.1680        0.218        0.936
> ```

> **NOTE:**
>
> **Exercise 4.4** Add the NA estimated survival curve to the graph from [Exercise 1.3](#exr-km-graph-1).

> **NOTE:**
>
> *Solution 4.4*. [Figure 4.6](#fig-sol-km-na) draws both curves:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > km_points <- fortify(KM_model, surv.connect = FALSE)
> > na_points <- fortify(NA_model, surv.connect = FALSE)
> > km_and_na <-
> >   bind_rows(
> >     .id = "model",
> >     "Kaplan-Meier" = km_points,
> >     "Nelson-Aalen" = na_points
> >   ) |>
> >   as_tibble()
> >
> > km_and_na |>
> >   ggplot() +
> >   aes(x = time, y = surv, col = model) +
> >   geom_step() +
> >   labs(
> >     x = "Survival time (t, days)",
> >     y = "Survival probability, S(t) = P(T>t)",
> >     col = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two decreasing step curves from time 1 to 16, which drop at times 3, 7, 10, and 15. The Nelson-Aalen curve is always the higher one. The gap grows from less than 0.01 at time 1 to about 0.03 at time 15.](nonparametric-survival-analysis_files/figure-revealjs/km-na-fig-1.png)](nonparametric-survival-analysis_files/figure-revealjs/km-na-fig-1.png "Figure 4.6: Kaplan-Meier and Nelson-Aalen estimates of the survival function for the nine subjects of Table 1.4.")
> >
> > Figure 4.6: [Kaplan-Meier](#def-KM-estimator) and [Nelson-Aalen estimates](#def-na-cuhaz-est) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the nine subjects of [Table 1.4](#tbl-surv1).

> **NOTE:**
>
> **Exercise 4.5** Find the NA estimate of [median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival).

> **NOTE:**
>
> *Solution 4.5*.
>
> Show R code
>
> ``` downlit
> NA_model |> quantile(prob = 0.5) |> as_tibble()
> ```

> **NOTE:**
>
> **Exercise 4.6** Describe the similarities and differences between the graphs of the KM and NA survival function estimates.

> **NOTE:**
>
> *Solution 4.6*. The two curves are very similar for this [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [Kaplan-Meier curve](#def-KM-estimator) gives slightly smaller [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), as it does in every data set, according to [Theorem 4.3](#thm-na-above-km).

# 5 Empirical Inverse Survival Function

> **NOTE:**
>
> **Definition 5.1 (Empirical inverse survival function (empirical survival quantile function))**
>
> Let $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ be an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $\mathbb{S}(t)$, and let $p$ be a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. The **empirical inverse survival function** (empirical ISF) at $p$, also called the **empirical survival quantile function** (empirical SQF), is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [inverse survival function](../chapters/intro-to-survival-analysis.llms.md#def-inv-surv-fn) that uses $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ in place of $\mathbb{S}(t)$:
>
> $$\mathop{\hat{\mathbb{S}}}\nolimits^{-1}(p) \stackrel{\text{def}}{=}\inf\mathopen{}\left\{t \ge 0 : \mathop{\hat{\mathbb{S}}}\nolimits(t) \le p\right\}\mathclose{} % <!-- check-macro-expansions: allow: this is an inverse function, not a reciprocal -->
> \tag{5.1}$$

Since $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is a non-increasing step function, $\mathop{\hat{\mathbb{S}}}\nolimits^{-1}(p)$ equals the smallest observed event time at which the estimated survival probability has dropped to or below $p$.

- **If** $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is the [Kaplan-Meier estimate](#def-KM-estimator): we substitute the product ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$:

$$\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}^{-1}(p)
= \inf\mathopen{}\left\{t \ge 0 : \prod_{t_i \le t}\mathopen{}\left(1 - \frac{d_i}{r_i}\right)\mathclose{} \le p\right\}\mathclose{} % <!-- check-macro-expansions: allow: this is an inverse function, not a reciprocal -->
\tag{5.2}$$

- **If** $\mathop{\hat{\mathbb{S}}}\nolimits(t)$ is the [Nelson-Aalen estimate](#def-na-surv-est): we substitute ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\hat{{\mathbb{H}}}_{NA}(t)\right\}\mathclose{}}$:

$$\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}^{-1}(p)
= \inf\mathopen{}\left\{t \ge 0 : {\operatorname{exp}\mathopen{}\left\{-\sum_{t_i \le t}\frac{d_i}{r_i}\right\}\mathclose{}} \le p\right\}\mathclose{} % <!-- check-macro-expansions: allow: this is an inverse function, not a reciprocal -->
\tag{5.3}$$

In R, both estimators are computed from a [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) object using [`quantile()`](https://rdrr.io/r/stats/quantile.html).

> **NOTE:**
>
> **Example 5.1 (Empirical ISF for 6-MP patients)** Using the `drug6mp` dataset, we compute the empirical ISF for the 6-MP patients. [Table 5.1](#tbl-emp-surv-drug6mp) gives the KM and [Nelson-Aalen estimates](#def-na-cuhaz-est) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at each relapse time. [Figure 5.1](#fig-emp-surv-drug6mp) plots both curves, and [Figure 5.2](#fig-emp-isf-drug6mp) plots their [inverses](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(KMsurv)
> > library(dplyr)
> > library(survival)
> > data(drug6mp)
> >
> > km_fit <- drug6mp |>
> >   mutate(surv = Surv(t2, relapse)) |>
> >   survfit(formula = surv ~ 1, data = _)
> >
> > na_fit <- drug6mp |>
> >   mutate(surv = Surv(t2, relapse)) |>
> >   survfit(formula = surv ~ 1, type = "fleming-harrington", data = _)
> >
> > tbl <- tibble(
> >   time = km_fit$time,
> >   n.risk = km_fit$n.risk,
> >   n.event = km_fit$n.event,
> >   surv_km = km_fit$surv,
> >   surv_na = na_fit$surv
> > ) |>
> >   filter(n.event > 0)
> >
> > library(knitr)
> > kable(
> >   tbl,
> >   digits = 3,
> >   col.names = c(
> >     "Time (weeks)",
> >     "At risk $r_i$",
> >     "Events $d_i$",
> >     "$\\eskmf{t}$",
> >     "$\\esnaaf{t}$"
> >   )
> > )
> > ```
> >
> > | Time (weeks) | At risk $r_i$ | Events $d_i$ | ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ | ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(t\right)\mathclose{}}$ |
> > |---:|---:|---:|---:|---:|
> > | 6 | 21 | 3 | 0.857 | 0.867 |
> > | 7 | 17 | 1 | 0.807 | 0.817 |
> > | 10 | 15 | 1 | 0.753 | 0.765 |
> > | 13 | 12 | 1 | 0.690 | 0.704 |
> > | 16 | 11 | 1 | 0.627 | 0.642 |
> > | 22 | 7 | 1 | 0.538 | 0.557 |
> > | 23 | 6 | 1 | 0.448 | 0.471 |
> >
> > Table 5.1: [Kaplan-Meier](#def-KM-estimator) and [Nelson-Aalen estimates](#def-na-cuhaz-est) of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the 6-MP patients.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> >
> > curves <-
> >   list("Kaplan-Meier" = km_fit, "Nelson-Aalen" = na_fit) |>
> >   purrr::map(\(fit) {
> >     tibble(
> >       time = c(0, fit$time),
> >       surv = c(1, fit$surv),
> >       n_event = c(0, fit$n.event),
> >       n_censor = c(0, fit$n.censor)
> >     )
> >   }) |>
> >   bind_rows(.id = "estimator") |>
> >   mutate(.by = estimator, surv_before = dplyr::lag(surv))
> > relapses <- curves |> dplyr::filter(n_event > 0)
> > censored <- curves |> dplyr::filter(n_censor > 0)
> >
> > ggplot(curves, aes(x = time, y = surv, color = estimator)) +
> >   geom_step() +
> >   geom_point(data = censored, shape = 3, size = 2, show.legend = FALSE) +
> >   geom_point(aes(y = surv_before), data = relapses, shape = 1, size = 2) +
> >   geom_point(data = relapses, shape = 19, size = 2) +
> >   scale_color_manual(
> >     values = c("Kaplan-Meier" = "steelblue", "Nelson-Aalen" = "darkorange")
> >   ) +
> >   coord_cartesian(ylim = c(0, 1.05)) +
> >   labs(
> >     x = "Time in remission (weeks)",
> >     y = expression("Survival probability, " * widehat(S)(t)),
> >     color = NULL
> >   ) +
> >   theme(legend.position = "top")
> > ```
> >
> > [![Two decreasing step functions of time in remission in weeks, from 0 to 35. Both start at 1 and first drop at week 6. The Nelson-Aalen curve lies slightly above the Kaplan-Meier curve after that, and both fall below 0.5 at week 23.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-28-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-28-1.png "Figure 5.1: Estimated survival functions for 6-MP patients from the KM and Nelson-Aalen estimators.")
> >
> > Figure 5.1: Estimated survival functions for 6-MP patients from the KM and Nelson-Aalen estimators.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > isf_points <- relapses |>
> >   mutate(.by = estimator, next_time = dplyr::lead(time))
> > # extend each curve to p = 1 at its first relapse time:
> > isf_steps <- isf_points |>
> >   slice_min(time, by = estimator) |>
> >   mutate(surv = 1) |>
> >   bind_rows(isf_points)
> > isf_jumps <- isf_points |> dplyr::filter(!is.na(next_time))
> >
> > ggplot(isf_steps, aes(x = surv, y = time, color = estimator)) +
> >   geom_step() +
> >   geom_point(aes(y = next_time), data = isf_jumps, shape = 1, size = 2) +
> >   geom_point(data = isf_points, shape = 19, size = 2) +
> >   scale_color_manual(
> >     values = c("Kaplan-Meier" = "steelblue", "Nelson-Aalen" = "darkorange")
> >   ) +
> >   coord_cartesian(xlim = c(0, 1)) +
> >   labs(
> >     x = "Probability, p",
> >     y = expression("Time in remission (weeks), " * widehat(S)^{-1} * (p)),
> >     color = NULL
> >   ) +
> >   theme(legend.position = "top")
> > ```
> >
> > [![Two decreasing step functions of probability p, from about 0.45 to 1. Both start at 23 weeks on the left and step down to 6 weeks at p = 1. Both equal 23 weeks at p = 0.5.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-29-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-29-1.png "Figure 5.2: Empirical inverse survival function \mathop{\hat{\mathbb{S}}}\nolimits^{-1}(p) for 6-MP patients from the KM and Nelson-Aalen estimators.")
> >
> > Figure 5.2: Empirical inverse survival function $\mathop{\hat{\mathbb{S}}}\nolimits^{-1}(p)$ for 6-MP patients from the KM and Nelson-Aalen estimators.
>
> The rightmost step is drawn out to $p = 1$ for visual continuity only. The [inverse survival function](../chapters/intro-to-survival-analysis.llms.md#def-inv-surv-fn) is defined for a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $p$ that is neither 0 nor 1. If we applied its rule at $p = 1$, we would get 0 weeks, because $\mathop{\hat{\mathbb{S}}}\nolimits(0) = 1$ and so 0 is the smallest time $t \ge 0$ with $\mathop{\hat{\mathbb{S}}}\nolimits(t) \le 1$.
>
> The empirical [median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) is the smallest event time $t$ at which the estimated survival probability falls to or below 0.5.
>
> From [Table 5.1](#tbl-emp-surv-drug6mp):
>
> - ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(22\right)\mathclose{}} \approx 0.538 > 0.5$, but ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(23\right)\mathclose{}} \approx 0.448 \le 0.5$. So $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}^{-1}(0.5) = 23$ weeks.
>
> - ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(22\right)\mathclose{}} \approx 0.557 > 0.5$, but ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}\mathopen{}\left(23\right)\mathclose{}} \approx 0.471 \le 0.5$. So $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{NA}}^{-1}(0.5) = 23$ weeks.
>
> In R:
>
> Show R code
>
> ``` downlit
> quantile(km_fit, probs = 0.5)
> #> $quantile
> #> 50 
> #> 23 
> #> 
> #> $lower
> #> 50 
> #> 16 
> #> 
> #> $upper
> #> 50 
> #> NA
> ```
>
> Show R code
>
> ``` downlit
> quantile(na_fit, probs = 0.5)
> #> $quantile
> #> 50 
> #> 23 
> #> 
> #> $lower
> #> 50 
> #> 16 
> #> 
> #> $upper
> #> 50 
> #> NA
> ```
>
> Both the KM and Nelson-Aalen estimators give an estimated median time in remission of **23 weeks** for the 6-MP patients.

# 6 Interval Censoring

This section is adapted from [\[12, Ch. 6\]](#ref-vittinghoff2e).

Standard survival analysis assumes that the time of events occurring during the study is known more or less exactly. This situation is almost always the case for well-documented events like:

- Death
- Hospitalization
- Diagnosis of AIDS

However, the timing of many events is not observed with this level of precision.

## 6.1 What is Interval Censoring?

> **NOTE:**
>
> **Definition 6.1 (Interval censoring)**
>
> **Interval censoring** happens when the exact time $T$ of an event is not known, but we know that $T$ is after one time $t_1$ of the person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) and no later than another time $t_2$ [\[3, p. 71\]](#ref-klein2003survival), [\[13\]](#ref-wikipedia_censoring_statistics):
>
> $$T \in (t_1, t_2] \tag{6.1}$$

## 6.2 Common Examples

1.  **HIV infection in prospective cohort studies**: Participants are tested for infection at semi-annual visits. The actual time of infection is only known to fall between the last negative test and the first positive test.

2.  **Development of cervical abnormalities**: Clinical exams may be performed periodically, months or years apart. Newly observed changes may have occurred at any time since the last exam.

## 6.3 Approaches to Interval Censoring

**When intervals are regularly spaced:**

- Pooled [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) [\[12, Sec. 5.5.2\]](#ref-vittinghoff2e) can handle [interval censoring](#def-interval-censoring) when intervals arise from a regular study follow-up schedule

**When intervals are irregular:**

- Unequal spacing between intervals
- Intervals that vary by individual
- Requires specialized methods beyond the scope of these notes

## 6.4 Numerical Example: MIRA HSV-2 Study

The `mira_hsv` dataset from the `rmb` package contains data from the MIRA [randomized trial](../chapters/causal-inference.llms.md#sec-causal-rct) evaluating HIV prevention [\[14\]](#ref-debruyn2011mira). Participants were tested for HSV-2 antibodies every 3 months.

The data have a **panel structure**: one row per participant per visit, with the HSV-2 test result at each visit.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(rmb)
>
> # Show panel data for three example participants
> example_ids <- c(28, 103, 119)
>
> mira_hsv_example <- mira_hsv[
>   mira_hsv$id %in% example_ids,
>   c("id", "mos", "hsv2")
> ]
>
> knitr::kable(
>   mira_hsv_example,
>   col.names = c("Subject ID", "Months", "HSV-2 positive")
> )
> ```
>
> | Subject ID | Months | HSV-2 positive |
> |-----------:|-------:|---------------:|
> |         28 |      3 |              0 |
> |         28 |      6 |              0 |
> |         28 |      9 |              0 |
> |         28 |     12 |              0 |
> |         28 |     15 |              0 |
> |         28 |     18 |              1 |
> |        103 |      3 |              0 |
> |        103 |      6 |              0 |
> |        103 |      9 |              0 |
> |        103 |     12 |              0 |
> |        103 |     15 |              0 |
> |        103 |     18 |              1 |
> |        119 |      3 |              0 |
> |        119 |      6 |              0 |
> |        119 |      9 |              0 |
> |        119 |     12 |              1 |
>
> Table 6.1: HSV-2 test results for three example participants in the MIRA study. For subjects 28 and 103, the seroconversion time is known only to fall in the interval (15, 18\] months. For subject 119, seroconversion occurred in (9, 12\] months.

For participants who seroconverted, the exact time of infection is unknown, but bounded by the last negative and first positive test. This uncertainty is the defining feature of [interval censoring](#def-interval-censoring).

[Table 6.2](#tbl-mira-hsv-intervals) has the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) for each of these three participants.

> **NOTE:**
>
> | Subject | Last negative visit (months) | First positive visit (months) | Interval |
> |----|----|----|----|
> | 28 | 15 | 18 | (15, 18\] |
> | 103 | 15 | 18 | (15, 18\] |
> | 119 | 9 | 12 | (9, 12\] |
>
> Table 6.2: [Intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that contain the time of HSV-2 infection for the three participants of [Table 6.1](#tbl-mira-hsv-example).

Since visits occur every 3 months, the infection time is known to within a 3-month window. This regular spacing allows pooled [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) to handle the interval censoring, as described in [\[12, Sec. 5.5.2\]](#ref-vittinghoff2e).

# 7 Left-Truncation

This section is adapted from [\[12, Ch. 6\]](#ref-vittinghoff2e).

## 7.1 Choosing the Time Origin

Survival times are measured from some initial time, with more than one possible choice of origin.

> **NOTE:**
>
> **Example 7.1 (Time origin choice in the PBC study)**
>
> In the Dickson et al. [\[15\]](#ref-dickson1989prognosis) Primary Biliary Cholangitis (PBC) study, survival time could be measured from:
>
> - **Cohort enrollment**: time from when the patient entered the study
> - **Diagnosis**: time from PBC diagnosis (more biologically meaningful)
>
> A patient who died between the diagnosis and the enrollment is not in the study.

## 7.2 What is Left-Truncation?

> **NOTE:**
>
> **Definition 7.1 (Left truncation)**
>
> Let $T$ be the time of a person’s [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and let $V$ be the time at which the person can enter the study, both measured from the same time origin. The event times are **left-truncated** by the entry times if the study only includes people whose event has not happened before they enter [\[3\]](#ref-klein2003survival):
>
> $$T > V
> \tag{7.1}$$

> **NOTE:**
>
> **Definition 7.2 (Staggered entry)**
>
> A study has **staggered entry** if its participants start their [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) on different calendar dates.

> **NOTE:**
>
> **Example 7.2 (Enrollment at a referral center)**
>
> A referral center enrolls patients months or years after their diagnosis, and time 0 is the diagnosis. A patient who dies before the referral never enters the study, so the times to death are [left-truncated](#def-left-truncation).
>
> If the center enrolled every patient on the day of the diagnosis instead, the entry time $V$ would be 0 for everyone. The patients would still have [staggered entry](#def-staggered-entry), because their diagnoses fall on different dates, but no time to death would be left-truncated.

> **NOTE:**
>
> **Definition 7.3 (Right truncation)**
>
> Let $T$ be the time of a person’s [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and let $W$ be the time at which the study looks for people to include, both measured from the same time origin. The event times are **right-truncated** by the times $W$ if the study only includes people whose event has already happened by then [\[3\]](#ref-klein2003survival):
>
> $$T \le W
> \tag{7.2}$$

> **NOTE:**
>
> **Example 7.3 (Couples who conceived)**
>
> A study of the time that couples need to conceive recruits pregnant women. Couples who have not conceived yet, and couples who never will, are not in the study. The times to conception are [right-truncated](#def-right-truncation), and long times are missing from the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> *Remark 7.1* (A truncated person is missing from the data, unlike a censored one). A person with a [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time is in the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set): the study knows about the person, and it knows a time that the person survived. A truncated person is not in the data set at all, and the study has no record of how many such people there are.

## 7.3 Risk Sets with Delayed Entry

> **NOTE:**
>
> **Definition 7.4 (Risk set with delayed entry)**
>
> Let $V_i$ be the entry time of person $i$, and let $\tilde{T}_i$ be the time at which the person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ends, by the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) or by [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). The **risk set with delayed entry** at time $t$ is the part of the [risk set](#def-risk-set) that has already entered the study:
>
> $${\mathcal{R}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}\mathopen{}\left\{i\in \mathopen{}\left\{1, \ldots, n\right\}\mathclose{} : t \in (V_i, \tilde{T}_i]\right\}\mathclose{}
> \tag{7.3}$$

> **NOTE:**
>
> **Example 7.4 (Four patients with different entry times)** Four patients enter a study at different times since their diagnosis. Patients A, C, and D die, and patient B is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor):
>
> Show R code
>
> ``` downlit
> library(survival)
> library(ggplot2)
> library(dplyr)
> four_patients <- tibble::tribble(
>   ~patient, ~entry, ~exit, ~died,
>   "A", 0, 4, 1,
>   "B", 0, 9, 0,
>   "C", 2, 6, 1,
>   "D", 7, 8, 1
> )
> four_patients
> ```
>
> [Figure 7.1](#fig-delayed-entry-risk-set) draws the time that each patient was [under observation](#def-delayed-entry-risk-set). The axis has a tick at every year, because all times are whole years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > four_deaths <- filter(four_patients, died == 1)
> > four_patients |>
> >   mutate(outcome = if_else(died == 1, "died", "censored")) |>
> >   ggplot() +
> >   aes(y = patient) +
> >   geom_vline(
> >     aes(xintercept = exit),
> >     data = four_deaths, linetype = "dashed", color = "gray50"
> >   ) +
> >   geom_segment(aes(x = entry, xend = exit, yend = patient), linewidth = 1) +
> >   geom_point(aes(x = exit, shape = outcome), size = 3) +
> >   scale_y_discrete(limits = rev) +
> >   scale_x_continuous(breaks = 0:9) +
> >   labs(x = "Years since diagnosis", y = "Patient", shape = "End of follow-up") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Four horizontal lines, one for each patient, from entry to the end of follow-up. Patient A is observed from 0 to 4, B from 0 to 9, C from 2 to 6, and D from 7 to 8. A, C, and D end in death, and B is censored. Vertical dashed lines mark the death times 4, 6, and 8. The line at 6 crosses only patients B and C.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-35-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-35-1.png "Figure 7.1: Time from entry to exit for four patients, with dashed lines at the three death times")
> >
> > Figure 7.1: Time from entry to exit for four patients, with dashed lines at the three death times
>
> At time 6, only patients B and C are between their entry and their exit, so the [risk set with delayed entry](#def-delayed-entry-risk-set) is ${\mathcal{R}\mathopen{}\left(6\right)\mathclose{}} = \mathopen{}\left\{B, C\right\}\mathclose{}$. Patient D is still alive at time 6 but has not entered the study yet. If D had died at time 6, we would never have known.

## 7.4 Independent Truncation Assumption

> **NOTE:**
>
> **Definition 7.5 (Independent truncation)**
>
> [Left truncation](#def-left-truncation) is **independent** if the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ and the entry time $V$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $$T \perp\!\!\!\perp V
> \tag{7.4}$$

> **NOTE:**
>
> **Example 7.5 (Two reasons for a late referral)**
>
> Suppose that patients reach a referral center late because the center has a long waiting list, and that the list is in order of arrival. The length of the wait then has nothing to do with how long a patient will live, so the truncation is [independent](#def-independent-truncation).
>
> Suppose instead that doctors refer patients whose condition gets worse. The entry time then says something about the time of death, and the truncation is not independent.

> **NOTE:**
>
> **Theorem 7.1 (With independent truncation, the people under observation have the population’s chance of an event)** Let the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ be [independently truncated](#def-independent-truncation) by the entry time $V$. At any time $t$ at which it is possible to be [under observation](#def-delayed-entry-risk-set), so that ${\Pr\mathopen{}\left(t \in (V, T]\right)\mathclose{}} > 0$, the people under observation have the same [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of an event in the next $\Delta$ units of time as everyone in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) who is still event-free, for every positive length $\Delta$:
>
> $${{\Pr\mathopen{}\left(T \in [t, t + \Delta) \mid t \in (V, T]\right)\mathclose{}}} = {{\Pr\mathopen{}\left(T \in [t, t + \Delta) \mid T \ge t\right)\mathclose{}}}
> \tag{7.5}$$

> **NOTE:**
>
> *Proof*. Everyone with $t \in (V, T]$ has $T > V$, so these people are all in the study. Saying that $t \in (V, T]$ is the same as saying that $V < t$ and $T \ge t$, and every $T \in [t, t + \Delta)$ already has $T \ge t$. The last step also uses [Lemma: An interval that starts at time](../chapters/intro-to-survival-analysis.llms.md#lem-interval-joint-prob) $t$ is part of the event $T \ge t$. Then:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T \in [t, t + \Delta) \mid t \in (V, T]\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(T \in [t, t + \Delta), t \in (V, T]\right)\mathclose{}}}{{\Pr\mathopen{}\left(t \in (V, T]\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{{\Pr\mathopen{}\left(T \in [t, t + \Delta), V < t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t, V < t\right)\mathclose{}}}
> \\ &\quad \text{(rewrite both events)}
> \\ &= \frac{{\Pr\mathopen{}\left(T \in [t, t + \Delta)\right)\mathclose{}} {\Pr\mathopen{}\left(V < t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}} {\Pr\mathopen{}\left(V < t\right)\mathclose{}}}
> \\ &\quad \text{(independence of } T \text{ and } V \text{)}
> \\ &= \frac{{\Pr\mathopen{}\left(T \in [t, t + \Delta)\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by } {\Pr\mathopen{}\left(V < t\right)\mathclose{}} \text{)}
> \\ &= {{\Pr\mathopen{}\left(T \in [t, t + \Delta) \mid T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \end{aligned}
> \tag{7.6}$$

> **NOTE:**
>
> **Example 7.6 (The chance of death at one year, with and without the late entries)**
>
> In a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of patients, the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death at exactly 1, 2, and 3 years after diagnosis are 0.2, 0.3, and 0.5. The patients can enter a study at the diagnosis with probability ${\Pr\mathopen{}\left(V = 0\right)\mathclose{}} = 0.6$ or one year later with probability ${\Pr\mathopen{}\left(V = 1\right)\mathclose{}} = 0.4$, [independently](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the time of death.
>
> At time $t = 1$, the patients [under observation](#def-delayed-entry-risk-set) are the ones with $V = 0$. Their chance of death at year 1 is the one in the population, as [Theorem 7.1](#thm-delayed-entry-hazard) says:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T = 1 \mid 1 \in (V, T]\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(T = 1\right)\mathclose{}} {\Pr\mathopen{}\left(V = 0\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge 1\right)\mathclose{}} {\Pr\mathopen{}\left(V = 0\right)\mathclose{}}}
> \\ &\quad \text{(independence)}
> \\ &= \frac{0.2 \cdot 0.6}{1 \cdot 0.6}
> \\ &\quad \text{(substitute)}
> \\ &= 0.2
> \\ &\quad \text{(divide top and bottom by 0.6)}
> \end{aligned}
> \tag{7.7}$$
>
> If we ignore the entry times, we also include the patients who enter later, as if they had been [at risk](#def-number-at-risk) at year 1. They are the ones with $V = 1$ and $T > 1$, because the others died before they could enter:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T = 1 \mid T > V\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(T = 1, V = 0\right)\mathclose{}}}{{\Pr\mathopen{}\left(V = 0\right)\mathclose{}} + {\Pr\mathopen{}\left(V = 1, T > 1\right)\mathclose{}}}
> \\ &\quad \text{(who is in the study)}
> \\ &= \frac{0.2 \cdot 0.6}{0.6 + 0.4 \cdot 0.8}
> \\ &\quad \text{(independence; substitute)}
> \\ &= \frac{0.12}{0.92}
> \\ &\quad \text{(multiply and add)}
> \\ &\approx 0.13
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{7.8}$$
>
> This number is smaller than 0.2, the population’s chance of death at year 1.

> **NOTE:**
>
> **Corollary 7.1 (With independent truncation, the people under observation have the population’s hazard)** By [Theorem 7.1](#thm-delayed-entry-hazard), if the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ is [independently truncated](#def-independent-truncation) by the entry time $V$, then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) at time $t$ among the people [under observation](#def-delayed-entry-risk-set) is the hazard ${\mathbb{h}}(t)$ in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $$\lim_{\Delta \to 0} \frac{{{\Pr\mathopen{}\left(T \in [t, t + \Delta) \mid t \in (V, T]\right)\mathclose{}}}}{\Delta} = {\mathbb{h}}(t)
> \tag{7.9}$$

> **NOTE:**
>
> *Proof*. Divide both sides of [Equation 7.5](#eq-delayed-entry-hazard) by $\Delta$, and let $\Delta$ go to 0. The right side becomes the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t)$, by its definition.

> **NOTE:**
>
> **Example 7.7 (Counterexample: referral in the last year of life)**
>
> In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 7.6](#exm-delayed-entry-hazard), suppose that every patient enters the study one year before death, $V = T - 1$. The truncation is not [independent](#def-independent-truncation). A patient is [under observation](#def-delayed-entry-risk-set) at time $t \in \mathopen{}\left\{1, 2, 3\right\}\mathclose{}$ only if $t \in (T - 1, T]$. Then $T = t$. Everyone under observation dies at that time, so the chance of death among them is 1 at each year, although it is 0.2 in the population at year 1.

## 7.5 Effect of Ignoring Left-Truncation

> **NOTE:**
>
> **Theorem 7.2 (Ignoring delayed entry never lowers the Kaplan-Meier estimate)** In a [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with delayed entry, let ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}$ be the [Kaplan-Meier estimate](#def-KM-estimator) from the [risk sets with delayed entry](#def-delayed-entry-risk-set), and let $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}^*\mathopen{}\left(t\right)\mathclose{}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that treats everyone as if they had entered at time 0. At every time $t$, the estimate that ignores the entry times is at least as large as the one that uses them:
>
> $$\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}^*\mathopen{}\left(t\right)\mathclose{} \ge {\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}}
> \tag{7.10}$$

> **NOTE:**
>
> *Proof*. Let $t_1, t_2, \ldots$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times, in increasing order. Both [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) use the same event times and the same numbers of events $d_i$. They differ in the [numbers at risk](#def-number-at-risk) $r_i$ and $r^*_i$. Everyone in the [risk set with delayed entry](#def-delayed-entry-risk-set) at $t_i$ is also in the one that ignores the entry times, so $r^*_i$ is at least $r_i$. The people with an event at $t_i$ are in both sets, so both numbers are at least $d_i$, which is positive. Each factor of the [Kaplan-Meier estimate](#def-KM-estimator) then satisfies
>
> $$\begin{aligned}
> 1 - \frac{d_i}{r^*_i}
> &\ge 1 - \frac{d_i}{r_i}
> \\ &\quad \text{(a larger denominator makes the fraction smaller)}
> \\ &\ge 0
> \\ &\quad \text{(} d_i \le r_i \text{)}
> \end{aligned}
> \tag{7.11}$$
>
> A product of nonnegative factors does not get smaller if some of the factors get larger. The products over the event times $t_i \le t$ then give [Equation 7.10](#eq-ignored-delayed-entry).

> **NOTE:**
>
> **Example 7.8 (Kaplan-Meier estimates for the four patients)** [Table 7.1](#tbl-ignored-delayed-entry) computes both [Kaplan-Meier estimates](#def-KM-estimator) for the patients of [Example 7.4](#exm-delayed-entry-risk-set). Patient D is in the first two [risk sets](#def-risk-set) only if we ignore the entry times. Patient C has entered by time 4 either way.
>
> > **NOTE:**
> >
> > | Death time $t_i$ | $r_i$ with delayed entry | ${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t_i\right)\mathclose{}}$ | $r^*_i$ without entry times | $\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}^*\mathopen{}\left(t_i\right)\mathclose{}$ |
> > |:--:|:--:|:--:|:--:|:--:|
> > | 4 | 3 (A, B, C) | $2/3 \approx 0.67$ | 4 (A, B, C, D) | $3/4 = 0.75$ |
> > | 6 | 2 (B, C) | $2/3 \cdot 1/2 \approx 0.33$ | 3 (B, C, D) | $3/4 \cdot 2/3 = 0.50$ |
> > | 8 | 2 (B, D) | $1/3 \cdot 1/2 \approx 0.17$ | 2 (B, D) | $1/2 \cdot 1/2 = 0.25$ |
> >
> > Table 7.1: [Kaplan-Meier estimates](#def-KM-estimator) for four patients, with and without their entry times
>
> As [Theorem 7.2](#thm-ignored-delayed-entry) says, the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that ignores the entry times is never below the other one. The [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) function gives the same numbers:
>
> Show R code
>
> ``` downlit
> km_four <- survfit(Surv(entry, exit, died) ~ 1, data = four_patients)
> km_four_ignored <- survfit(Surv(exit, died) ~ 1, data = four_patients)
> death_times <- c(4, 6, 8)
> four_with <- summary(km_four, times = death_times)
> four_without <- summary(km_four_ignored, times = death_times)
> tibble(
>   time = death_times,
>   with_entry = four_with$surv,
>   without_entry = four_without$surv
> )
> ```
>
> [Figure 7.2](#fig-ignored-delayed-entry) draws the two curves. The axis has a tick at every year, because all times are whole years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > curve_times <- c(0, death_times, 9)
> > curve_with <- summary(km_four, times = curve_times)
> > curve_without <- summary(km_four_ignored, times = curve_times)
> > four_curves <- tibble(
> >   time = curve_times,
> >   `With delayed entry` = curve_with$surv,
> >   `Entry times ignored` = curve_without$surv
> > ) |>
> >   tidyr::pivot_longer(!time, names_to = "method", values_to = "estimate")
> > ggplot(four_curves) +
> >   aes(x = time, y = estimate, color = method, linetype = method) +
> >   geom_step(linewidth = 1) +
> >   scale_x_continuous(breaks = 0:9) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Years since diagnosis", y = "Estimated survival probability",
> >     color = NULL, linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two Kaplan-Meier step curves from 0 to 9 years that both start at 1. The curve that ignores the entry times drops to 0.75, 0.50, and 0.25 at years 4, 6, and 8. The curve with delayed entry drops to 0.67, 0.33, and 0.17 at the same times, so it is lower after year 4.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-37-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-37-1.png "Figure 7.2: Kaplan-Meier curves for four patients, with and without their entry times")
> >
> > Figure 7.2: [Kaplan-Meier curves](#def-KM-estimator) for four patients, with and without their entry times

> **NOTE:**
>
> *Remark 7.2* (The estimate starts at the first entry time). Let $v_0$ be the first entry time. Nobody is [under observation](#def-delayed-entry-risk-set) before $v_0$, so the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) says nothing about [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) up to $v_0$. If the truncation is [independent](#def-independent-truncation), the [Kaplan-Meier estimate](#def-KM-estimator) with delayed entry is an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of ${{\Pr\mathopen{}\left(T > t \mid T > v_0\right)\mathclose{}}}$, the chance of surviving past $t$ among people who survive past $v_0$. The first [risk sets](#def-risk-set) can also be small, so that one early [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) changes the whole curve by a large amount.

> **NOTE:**
>
> **Example 7.9 (Survival by age in the PBC study)** The `pbc` dataset from the `rmb` package contains data from a clinical trial of D-penicillamine treatment in primary biliary cholangitis (PBC) [\[15\]](#ref-dickson1989prognosis). If time is the patient’s age, the ages at death are [left-truncated](#def-left-truncation), because each patient is only observed from the age at enrollment. We compute the [Kaplan-Meier estimate](#def-KM-estimator) with delayed entry at that age, and the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that ignores it:
>
> Show R code
>
> ``` downlit
> library(survival)
> library(ggplot2)
> library(dplyr)
> pbc_ages <- rmb::pbc |>
>   transmute(
>     age_entry = as.numeric(age),
>     age_exit = age_entry + as.numeric(years),
>     died = as.numeric(status)
>   )
> km_age <- survfit(Surv(age_entry, age_exit, died) ~ 1, data = pbc_ages)
> km_age_ignored <- survfit(Surv(age_exit, died) ~ 1, data = pbc_ages)
> age_60 <- summary(km_age, times = 60)
> age_60_ignored <- summary(km_age_ignored, times = 60)
> tribble(
>   ~method, ~survival_to_60,
>   "With delayed entry", age_60$surv,
>   "Entry ages ignored", age_60_ignored$surv
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > curve_with <- tibble(
> >   age = km_age$time, estimate = km_age$surv,
> >   method = "With delayed entry"
> > )
> > curve_ignored <- tibble(
> >   age = km_age_ignored$time, estimate = km_age_ignored$surv,
> >   method = "Entry ages ignored"
> > )
> > bind_rows(curve_with, curve_ignored) |>
> >   ggplot() +
> >   aes(x = age, y = estimate, color = method, linetype = method) +
> >   geom_step(linewidth = 1) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Age (years)", y = "Estimated survival probability",
> >     color = NULL, linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two Kaplan-Meier curves by age, from about 30 to 83 years. The curve that ignores the entry ages stays near 1 until age 40 and is about 0.65 at age 60. The curve with delayed entry falls much earlier, to about 0.8 at age 40 and 0.22 at age 60. It is the lower curve at every age after the first death.](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-39-1.png)](nonparametric-survival-analysis_files/figure-revealjs/unnamed-chunk-39-1.png "Figure 7.3: Kaplan-Meier estimates of survival by age in the PBC study, with and without the ages at enrollment")
> >
> > Figure 7.3: [Kaplan-Meier estimates](#def-KM-estimator) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) by age in the PBC study, with and without the ages at enrollment
>
> The estimate of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) to age 60 is 64.8% if we ignore the entry ages, and 22.3% if we use them. The first estimate is too high, because it includes patients [at risk](#def-number-at-risk) at ages before they enrolled, when their deaths could not have been recorded. [Figure 7.3](#fig-pbc-km-truncation) shows both curves.
>
> If time 0 is the enrollment instead, every patient enters at time 0, and the times to death are not left-truncated.

## 7.6 Implementation

**In R:**

Use the [`Surv()`](https://rdrr.io/pkg/survival/man/Surv.html) function with entry time:

``` downlit
Surv(time  = entry_time,
     time2 = exit_time,
     event = status)
```

**In Stata:**

``` stata
stset years_since_diag, failure(status) enter(time disease_dur)
```

# References

\[1\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

\[2\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[3\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[4\]

Wikipedia contributors, “Kaplan–Meier estimator — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Kaplan%E2%80%93Meier_estimator>

\[5\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[6\]

Wikipedia contributors, “Logrank test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Log-rank_test>

\[7\]

Wikipedia contributors, “Logrank test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Mantel-Cox_test>

\[8\]

R. Peto and M. C. Pike, “Conservatism of the approximation $\Sigma (O - E)^2 / E$ in the logrank test for survival data or tumor incidence data,” *Biometrics*, vol. 29, no. 3, pp. 579–584, 1973, doi: [10.2307/2529177](https://doi.org/10.2307/2529177).

\[9\]

E. A. Copelan *et al.*, “Treatment for acute myelocytic leukemia with allogeneic bone marrow transplantation following preparation with BuCy2,” 1991, doi: [10.1182/blood.V78.3.838.838](https://doi.org/10.1182/blood.V78.3.838.838).

\[10\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[11\]

Wikipedia contributors, “Nelson–Aalen estimator — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Nelson%E2%80%93Aalen_estimator>

\[12\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[13\]

Wikipedia contributors, “Censoring (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Censoring_(statistics)>

\[14\]

G. de Bruyn *et al.*, “Safety and effectiveness of the diaphragm used with lubricant gel for prevention of HIV acquisition in southern african women: A randomised controlled trial,” *Sexually Transmitted Infections*, vol. 87, no. 4, pp. 309–315, 2011, doi: [10.1136/sti.2010.044990](https://doi.org/10.1136/sti.2010.044990).

\[15\]

E. R. Dickson, P. M. Grambsch, T. R. Fleming, L. D. Fisher, and A. Langworthy, “Prognosis in primary biliary cirrhosis: Model for decision making,” *Hepatology*, vol. 10, no. 1, pp. 1–7, 1989, doi: [10.1002/hep.1840100102](https://doi.org/10.1002/hep.1840100102).

Back to top
