# Introduction to Survival Analysis

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 12:59:45 (UTC)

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

# 1 Overview

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Introduction to Survival Analysis*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-27.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture9IntroductionSurvivalAnalysis.pdf)) covers censoring, survival, density, and hazard functions, the exponential model and its [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), the [Kaplan-Meier estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), and the [log-rank test](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test) [\[1\]](#ref-rocke2021epi204).

This chapter introduces **survival analysis** (also known as *time-to-event analysis*):

- Survival outcomes and censoring mechanisms
- Key distribution functions: [PDF](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf), [survival function](#def-surv-fn), [inverse survival (quantile) function](#def-inv-surv-fn), [hazard](#def-hazard), and [cumulative hazard](#def-cuhaz)
- Parametric models for survival data ([exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull))

The [Nonparametric Survival Analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter covers:

- the [Kaplan-Meier estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator)
- the [log-rank test](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test) for comparing [survival curves](#def-surv-fn)
- the [Nelson-Aalen cumulative hazard estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est)
- the [empirical inverse survival function](../chapters/nonparametric-survival-analysis.llms.md#def-emp-inv-surv-fn)
- [interval-censored](../chapters/nonparametric-survival-analysis.llms.md#def-interval-censoring) and [left-truncated](../chapters/nonparametric-survival-analysis.llms.md#def-left-truncation) data

# 2 Time-to-event outcomes

> **NOTE:**
>
> **Definition 2.1 (Time-to-event variable)**
>
> Let $C_0$ be the calendar time when a person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) starts, such as the date of a diagnosis. Let $C_1 \ge C_0$ be the calendar time of the event that the study is about, such as a relapse or a death. The **time-to-event variable** $T$ is the [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) that gives the time between the two [\[2\]](#ref-wikipedia_survival_analysis):
>
> $$T \stackrel{\text{def}}{=}C_1 - C_0 \tag{2.1}$$
>
> So $T$ takes values in $[0, \infty)$.

> **NOTE:**
>
> **Example 2.1 (Time from remission to relapse)** Freireich et al. [\[3\]](#ref-freireich1963effect) studied children whose acute leukemia was in remission. For each child who took the placebo, the [time-to-event variable](#def-time-to-event) $T$ is the number of weeks that the remission lasted before the relapse. [Figure 2.1](#fig-time-to-event) shows these times in four-week bars, because narrower bars would hold only one or two children each.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > data("drug6mp", package = "KMsurv")
> > median_weeks <- median(drug6mp$t1)
> > mean_weeks <- mean(drug6mp$t1)
> > relapse_breaks <- seq(0, 24, by = 4)
> >
> > ggplot(drug6mp) +
> >   aes(x = t1) +
> >   geom_histogram(
> >     breaks = relapse_breaks,
> >     closed = "left",
> >     fill = "#0072B2",
> >     color = "white"
> >   ) +
> >   scale_x_continuous(breaks = relapse_breaks) +
> >   labs(x = "Time in remission (weeks)", y = "Number of children")
> > ```
> >
> > [![Histogram of time in remission for 21 children on placebo, in bars four weeks wide from 0 to 24 weeks. The bars below 12 weeks hold 5, 4, and 6 children, and the bars from 12 to 24 weeks hold 3, 1, and 2.](intro-to-survival-analysis_files/figure-revealjs/time-to-event-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/time-to-event-plot-1.png "Figure 2.1: Time in remission for the 21 children who took the placebo.")
> >
> > Figure 2.1: Time in remission for the 21 children who took the placebo.
>
> The [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is right-skewed: the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) is 8 weeks, and the mean is 8.7 weeks.

Survival analysis is a framework for modeling [time-to-event variables](#def-time-to-event). It is used in:

- clinical trials, where the event is often death or recurrence of disease.
- engineering reliability analysis, where the event is failure of a device or system.
- insurance, particularly life insurance, where the event is death.

> **NOTE:**
>
> The term *survival analysis* is a bit misleading. Survival outcomes can sometimes be analyzed using binomial models ([logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression)). *Time-to-event models* or *survival time analysis* might be a better name.

# 3 Time-to-event outcome distributions

## 3.1 Distributions of Time-to-Event Data

- [Event times](#def-time-to-event) are never negative, and typically have skewed [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with long tails [\[4, p. 223\]](#ref-dobson4e).
- We start from the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), not from the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), which gives a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) to negative times.
- Some [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can be **[censored](#def-right-censor)**: we do not know when the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) happened.
- Often, these event times are **[right-censored](#def-right-censor)**, meaning that we know that the event occurred after some known time $t$, but we don’t know the actual event time, as when a patient is still alive at the end of the study.
- Observations can also be **[left-censored](#def-left-censor)**, meaning we know the event has already happened at time $t$, or **[interval-censored](../chapters/nonparametric-survival-analysis.llms.md#def-interval-censoring)**, meaning that we only know that the event happened between times $t_1$ and $t_2$.
- Censoring can be more common in one [treatment group](https://morrison-lab.github.io/pds/distributions.html#def-exposure) than in another. [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for each group are still valid if the participants who are censored at each time are representative of those in their group who are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at that time [\[5, pp. 38–41\]](#ref-kleinbaum2012survival).
- If the censored participants are not representative, then the estimates can be [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias), as in [Example 4.24](#exm-informative-censoring).

> **NOTE:**
>
> **Definition 3.1 (Right censoring)**
>
> **Right censoring** happens when a person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) ends before their event. We then know only that their event time $T$ is later than the time $y$ of their last contact [\[6, p. 65\]](#ref-klein2003survival), [\[7\]](#ref-wikipedia_censoring_statistics):
>
> $$T > y \tag{3.1}$$

> **NOTE:**
>
> **Example 3.1 (Right censoring in a cancer clinical trial)**
>
> - Patients are in a clinical trial for cancer, some on a new treatment and some on standard of care.
> - Some patients in each group have died by the end of the study. We know the survival time (measured for example from time of diagnosis—each person on their own clock).
> - Patients still alive at the end of the study are right censored.
> - Patients who are lost to follow-up or withdraw from the study may be right-censored.

> **NOTE:**
>
> **Definition 3.2 (Left censoring)**
>
> **Left censoring** happens when a person’s event has already happened before the start of their [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up). We then know only that their event time $T$ is earlier than the first time $t$ that we saw them [\[6, p. 70\]](#ref-klein2003survival), [\[7\]](#ref-wikipedia_censoring_statistics):
>
> $$T < t \tag{3.2}$$

> **NOTE:**
>
> **Example 3.2 (Left censoring in HIV testing)**
>
> - An individual tests positive for HIV.
> - If the event is infection with HIV, then we only know that it has occurred before the testing time $t$, so this observation is left censored.

See the [definition of interval censoring](../chapters/nonparametric-survival-analysis.llms.md#def-interval-censoring) in the [nonparametric survival analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter. In the notation of this chapter, the event is known to have occurred within an interval $(t_1, t_2]$.

> **NOTE:**
>
> **Example 3.3 (Interval censoring in HIV testing)**
>
> - If an individual has a negative HIV test at time $t_1$ and a positive HIV test at time $t_2$, then the infection event is interval censored.

## 3.2 Naive ways to handle censored people

The two naive approaches in [Example: Six patients followed for relapse](../chapters/time-to-event-models.llms.md#exm-tte-overview-censoring-bias) erred in opposite directions. [Proposition 3.1](#prp-observed-event-risk) and [Theorem 3.1](#thm-known-status-risk) show why, for studies of any size.

> **NOTE:**
>
> **Proposition 3.1 (The probability of an observed event is at most the risk)** Let $T$ be a person’s [event time](#def-time-to-event), and let $C$ be their [censoring](#def-right-censor) time. Their event is [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) by time $t$ if it happens by time $t$ ($T \le t$) and they are not censored before it ($T \le C$). The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(T \le t, T \le C\right)\mathclose{}}$ of an observed event by time $t$ is at most the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) ${\Pr\mathopen{}\left(T \le t\right)\mathclose{}}$ by time $t$:
>
> $${\Pr\mathopen{}\left(T \le t, T \le C\right)\mathclose{}} \le {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> \tag{3.3}$$

> **NOTE:**
>
> *Proof*. Split the people who have the event by time $t$ into two groups: the ones whose event is [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) ($T \le C$), and the ones who are [censored](#def-right-censor) first ($T > C$).
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T \le t, T \le C\right)\mathclose{}} + {\Pr\mathopen{}\left(T \le t, T > C\right)\mathclose{}}
> \\ &\quad \text{(add the probabilities of the two groups)}
> \\ &\ge {\Pr\mathopen{}\left(T \le t, T \le C\right)\mathclose{}}
> \\ &\quad \text{(a probability is never negative)}
> \end{aligned}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.4 (Relapse and withdrawal at constant rates)**
>
> Show R code
>
> ``` downlit
> # monthly rates, chosen for this example
> relapse_rate <- 0.05
> withdraw_rate <- 0.03
> total_rate <- relapse_rate + withdraw_rate
> months <- seq(0, 24, by = 0.5)
> naive_risks <- tibble::tibble(month = months) |>
>   dplyr::mutate(
>     risk = 1 - exp(-relapse_rate * month),
>     observed = relapse_rate * (1 - exp(-total_rate * month)) / total_rate,
>     event_free = exp(-total_rate * month),
>     known = observed + event_free,
>     dropped = observed / known
>   )
> at_12 <- dplyr::filter(naive_risks, month == 12)
> dplyr::select(at_12, month, risk, observed)
> ```
>
> Suppose that the time to relapse $T$ and the time to withdrawal $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and have [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), with [rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) of 0.05 and 0.03 per month. The 12-month [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of relapse is:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T \le 12\right)\mathclose{}}
> &= 1 - {\operatorname{exp}\mathopen{}\left\{-0.05 \cdot 12\right\}\mathclose{}}
> && \text{(exponential distribution)}
> \\ &\approx 0.451
> && \text{(evaluate)}
> \end{aligned}
> \tag{3.5}$$
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) relapse by month 12 is:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T \le 12, T \le C\right)\mathclose{}}
> &= \int_0^{12} 0.05 {\operatorname{exp}\mathopen{}\left\{-0.05 u\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{-0.03 u\right\}\mathclose{}} \, du
> \\ &\quad \text{(relapse at month } u \text{, with no withdrawal before then)}
> \\ &= 0.05 \int_0^{12} {\operatorname{exp}\mathopen{}\left\{-0.08 u\right\}\mathclose{}} \, du
> \\ &\quad \text{(multiply the exponentials)}
> \\ &= \frac{0.05}{0.08} \cdot\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{-0.08 \cdot 12\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(integrate)}
> \\ &\approx 0.386
> \\ &\quad \text{(evaluate)}
> \end{aligned}
> \tag{3.6}$$
>
> If we treat the patients who withdraw as relapse-free, then we report this second number, which is less than the true risk.

> **NOTE:**
>
> **Theorem 3.1 (The risk among people with a known status is at least the risk among everyone)** Let $T$ be a person’s [event time](#def-time-to-event), and let $C$ be their [censoring](#def-right-censor) time. Their status at time $t$ is known if one of these two conditions holds:
>
> - Their event was [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) by time $t$: $T \le t$ and $T \le C$.
> - They are still [under observation](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) and event-free at time $t$: $T > t$ and $C \ge t$.
>
> Let $K_t$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that their status at time $t$ is known. Suppose that $T$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), and that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(C \ge t\right)\mathclose{}}$ is positive. Then the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) among the people whose status is known is at least the risk among everyone:
>
> $${{\Pr\mathopen{}\left(T \le t \mid K_t\right)\mathclose{}}} \ge {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> \tag{3.7}$$

> **NOTE:**
>
> *Proof*. Suppose that a person is not [censored](#def-right-censor) before time $t$. If their event happens by time $t$, then it is [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) and the first condition holds. If it does not, then the second condition holds. Either way, their status at time $t$ is known, so the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $C \ge t$ is contained in $K_t$:
>
> $${\Pr\mathopen{}\left(C \ge t\right)\mathclose{}} \le {\Pr\mathopen{}\left(K_t\right)\mathclose{}}
> \tag{3.8}$$
>
> Next, find the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being event-free at time $t$ among the people whose status is known:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T > t \mid K_t\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(T > t, K_t\right)\mathclose{}}}{{\Pr\mathopen{}\left(K_t\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{{\Pr\mathopen{}\left(T > t, C \ge t\right)\mathclose{}}}{{\Pr\mathopen{}\left(K_t\right)\mathclose{}}}
> \\ &\quad \text{(when } T > t \text{, } K_t \text{ means } C \ge t \text{)}
> \\ &= {\Pr\mathopen{}\left(T > t\right)\mathclose{}} \cdot\frac{{\Pr\mathopen{}\left(C \ge t\right)\mathclose{}}}{{\Pr\mathopen{}\left(K_t\right)\mathclose{}}}
> \\ &\quad \text{(independence)}
> \\ &\le {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(} {\Pr\mathopen{}\left(C \ge t\right)\mathclose{}} \text{ is at most } {\Pr\mathopen{}\left(K_t\right)\mathclose{}} \text{)}
> \end{aligned}
> \tag{3.9}$$
>
> Then subtract both sides from 1:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T \le t \mid K_t\right)\mathclose{}}}
> &= 1 - {{\Pr\mathopen{}\left(T > t \mid K_t\right)\mathclose{}}}
> && \text{(complement)}
> \\ &\ge 1 - {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> && \text{(previous display)}
> \\ &= {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> && \text{(complement)}
> \end{aligned}
> \tag{3.10}$$

> **NOTE:**
>
> **Example 3.5 (Dropping the patients who withdraw)** In [Example 3.4](#exm-observed-event-risk), the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) relapse by month 12 was about 0.386. The probability of being [under observation](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) and relapse-free at month 12 is:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T > 12, C \ge 12\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T > 12\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(C \ge 12\right)\mathclose{}}
> \\ &\quad \text{(independence)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-0.05 \cdot 12\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{-0.03 \cdot 12\right\}\mathclose{}}
> \\ &\quad \text{(exponential distributions)}
> \\ &\approx 0.383
> \\ &\quad \text{(evaluate)}
> \end{aligned}
> \tag{3.11}$$
>
> The status at month 12 is known for the patients in these two groups, so the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) among them is:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T \le 12 \mid K_{12}\right)\mathclose{}}}
> &\approx \frac{0.386}{0.386 + 0.383}
> && \text{(definition of conditional probability)}
> \\ &\approx 0.502
> && \text{(evaluate)}
> \end{aligned}
> \tag{3.12}$$
>
> This number is more than the true risk, 0.451. [Figure 3.1](#fig-naive-censoring-bias) shows the same order at every month after month 0.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > approaches <- c(
> >   dropped = "Drop unknown status",
> >   risk = "True risk",
> >   observed = "Count as relapse-free"
> > )
> > approach_labels <- unname(approaches)
> > naive_risks |>
> >   dplyr::select(month, dropped, risk, observed) |>
> >   tidyr::pivot_longer(-month, names_to = "approach", values_to = "value") |>
> >   dplyr::mutate(
> >     label = approaches[approach],
> >     label = factor(label, levels = approach_labels)
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = month, y = value, color = label, linetype = label) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Time since remission (months)",
> >     y = "Risk of relapse",
> >     color = "Approach",
> >     linetype = "Approach"
> >   )
> > ```
> >
> > [![Three curves that rise from 0 over 24 months. The highest is the risk among patients whose status is known, the middle one is the true risk of relapse, and the lowest is the probability of an observed relapse. The gaps between them widen with time.](intro-to-survival-analysis_files/figure-revealjs/naive-censoring-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/naive-censoring-plot-1.png "Figure 3.1: Risk of relapse by month, and the values that the two naive approaches estimate, when patients relapse at 0.05 per month and withdraw at 0.03 per month.")
> >
> > Figure 3.1: [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of relapse by month, and the values that the two naive approaches [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), when patients relapse at 0.05 per month and withdraw at 0.03 per month.

# 4 Distribution functions for time-to-event variables

## 4.1 The Probability Density Function (PDF)

For a [time-to-event variable](#def-time-to-event) $T$ with a [continuous distribution](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), the [probability density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ is defined as usual.

A [time-to-event variable](#def-time-to-event) is never negative, so its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is 0 at every negative time: $\mathbb{f}(t) = 0$ for $t < 0$. In other words, the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of $T$ lies inside $[0, \infty)$.

> **NOTE:**
>
> **Example 4.1 (Density functions of exponential distributions)** The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}> 0$ has the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf):
>
> $$\mathbb{f}(t) =
> \begin{cases}
> {\lambda}\text{e}^{-{\lambda}t}, & t \ge 0 \\
> 0, & t < 0
> \end{cases}
> \tag{4.1}$$
>
> [Figure 4.1](#fig-exp-pdfs) shows this [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) for four rates.
>
> > **NOTE:**
> >
> > [![Four decreasing curves of density against time t from 0 to 2.5, one for each rate 0.5, 1, 1.5, and 5. Each curve starts at its rate and falls toward 0, and the curves with larger rates fall faster.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-1-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-1-1.png "Figure 4.1: Density functions of exponential distributions with four rates.")
> >
> > Figure 4.1: [Density functions](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with four [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).

## 4.2 The Cumulative Distribution Function (CDF)

The [cumulative distribution function (CDF)](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of a [time-to-event variable](#def-time-to-event) $T$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the event happens by time $t$. When $T$ has a [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), the CDF is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the density function up to $t$:

$$\begin{aligned}
{\mathbb{F}\mathopen{}\left(t\right)\mathclose{}}
&= {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
\\ &\quad \text{(definition of the CDF)}
\\ &= \int_{u=-\infty}^t \mathbb{f}(u) \, du
\\ &\quad \text{(probability from the density function)}
\end{aligned}
\tag{4.2}$$

> **NOTE:**
>
> **Example 4.2 (CDFs of exponential distributions)** The [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$ is:
>
> $${\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} =
> \begin{cases}
> 1 - \text{e}^{-{\lambda}t}, & t \ge 0 \\
> 0, & t < 0
> \end{cases}
> \tag{4.3}$$
>
> [Figure 4.2](#fig-exp-cdfs) shows some examples of [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) cdfs.
>
> > **NOTE:**
> >
> > [![Four increasing curves of cumulative probability against time t from 0 to 2.5, one for each rate 0.5, 1, 1.5, and 5. All start at 0, and the curves with larger rates approach 1 sooner.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-2-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 4.2: Cumulative distribution functions of exponential distributions with four rates.")
> >
> > Figure 4.2: [Cumulative distribution functions](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with four [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).

## 4.3 The Survival Function

For survival data, a more important quantity is the **survival function**:

> **NOTE:**
>
> **Definition 4.1 (Survival function, survivor function)**
>
> Given a [random time-to-event variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $T$, the **[survival function](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn)** or **survivor function**, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $\mathbb{S}(t)$, is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the event time is later than $t$ [\[8\]](#ref-wikipedia_survival_function), [\[9\]](#ref-wikipedia_survivor_function):
>
> $${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(T > t\right)\mathclose{}} \tag{4.4}$$
>
> If the [event](#def-time-to-event) in a clinical trial is death, then $\mathbb{S}(t)$ is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) fraction of the original population at time 0 who have survived up to time $t$ and are still alive at time $t$.

> **NOTE:**
>
> **Theorem 4.1 (Equivalent expressions for the survival function)**
>
> Suppose that the [event time](#def-time-to-event) $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) with [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}$ and [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) $\mathbb{F}$. Then at each time $t$, the [survival function](#def-surv-fn) is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the density function over the times after $t$, and it is also 1 minus the cumulative distribution function:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}
> &= \int_{u=t}^\infty \mathbb{f}(u) du
> \\
> &= 1 - {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}}
> \end{aligned}
> \tag{4.5}$$

> **NOTE:**
>
> *Proof*. The first [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) [integrates](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) over the times after $t$:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(definition of the survival function)}
> \\ &= \int_{u=t}^\infty \mathbb{f}(u) du
> \\ &\quad \text{(a density integrates to probabilities)}
> \end{aligned}
> \tag{4.6}$$
>
> The second expression uses the [complement rule](https://morrison-lab.github.io/pds/probability-basics.html#cor-p-neg0):
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(definition of the survival function)}
> \\ &= 1 - {\Pr\mathopen{}\left(T \le t\right)\mathclose{}}
> \\ &\quad \text{(complement rule)}
> \\ &= 1 - {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}}
> \\ &\quad \text{(definition of } \mathbb{F}\text{)}
> \end{aligned}
> \tag{4.7}$$

> **NOTE:**
>
> **Example 4.3 (Survival function of an exponential distribution)**
>
> Suppose that the [event time](#def-time-to-event) $T$, in years, has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}> 0$. [Integrating its density function](https://morrison-lab.github.io/pds/survival-hazard.html#exm-exp-survfn) ([Equation 4.1](#eq-exp-pdf)) over the times after $t$ gives the [survival function](#def-surv-fn):
>
> $${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} =
> \begin{cases}
> \text{e}^{-{\lambda}t}, & t \ge 0 \\
> 1, & t < 0
> \end{cases}
> \tag{4.8}$$
>
> If the rate is $0.5$ per year, then the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of surviving for more than 2 years is ${\mathbb{S}\mathopen{}\left(2\right)\mathclose{}} = \text{e}^{-0.5 \cdot 2}$, which is about 0.37.

In [Figure 4.3](#fig-exp-survfuns), a larger [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) makes the curve fall faster.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> rates <- c(0.5, 1, 1.5, 5)
> times <- seq(0, 2.5, by = 0.01)
> rate_symbol <- expression(lambda)
> tidyr::expand_grid(rate = rates, time = times) |>
>   dplyr::mutate(survival = exp(-rate * time), rate = factor(rate)) |>
>   ggplot() +
>   aes(x = time, y = survival, color = rate) +
>   geom_line() +
>   labs(x = "Time (t)", y = "Survival probability, S(t)", color = rate_symbol)
> ```
>
> [![Four falling curves of survival probability against time t from 0 to 2.5, one for each rate 0.5, 1, 1.5, and 5. All start at 1. At time 1, they are at about 0.61, 0.37, 0.22, and 0.01.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-3-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 4.3: Survival functions \mathbb{S}(t) = \text{e}^{-{\lambda}t} of four exponential distributions, with rates {\lambda} of 0.5, 1, 1.5, and 5. The larger the rate, the faster the curve falls.")
>
> Figure 4.3: [Survival functions](#def-surv-fn) $\mathbb{S}(t) = \text{e}^{-{\lambda}t}$ of four [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), with [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$ of 0.5, 1, 1.5, and 5. The larger the rate, the faster the curve falls.

> **NOTE:**
>
> **Theorem 4.2 (Survival function as expected survival status)** Let $A_t$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) whether a person is alive at time $t$: $A_t = 1$ if the person is alive at time $t$, and $A_t = 0$ if the person has died by then. Then the [survival function](#def-surv-fn) at $t$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being alive, which is also the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[A_t\right]\mathclose{}}$ of the status:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}
> &= {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\
> &= {\mathbb{E}\mathopen{}\left[A_t\right]\mathclose{}}
> \end{aligned}
> \tag{4.9}$$

> **NOTE:**
>
> *Proof*. A person is alive at time $t$ exactly when their event time is later than $t$, so $A_t = 1$ and $T > t$ are the same [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event):
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\mathbb{P}\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(definition of the survival function)}
> \\ &= {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\ &\quad \text{(same event)}
> \end{aligned}
> \tag{4.10}$$
>
> $A_t$ is either 0 or 1, so its [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is a [sum over those two values](https://morrison-lab.github.io/pds/expectation.html#cor-expectation-pmf-pdf):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[A_t\right]\mathclose{}}
> &= 0 \cdot {\mathbb{P}\mathopen{}\left(A_t = 0\right)\mathclose{}} + 1 \cdot {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\ &\quad \text{(expectation as a sum)}
> \\ &= 0 + 1 \cdot {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\ &\quad \text{(multiply by 0)}
> \\ &= 0 + {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\ &\quad \text{(multiply by 1)}
> \\ &= {\mathbb{P}\mathopen{}\left(A_t = 1\right)\mathclose{}}
> \\ &\quad \text{(add 0)}
> \end{aligned}
> \tag{4.11}$$
>
> [Equation 4.10](#eq-prf-surv-status-prob) and [Equation 4.11](#eq-prf-surv-status-mean) end in the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), so their left sides are equal:
>
> $${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = {\mathbb{E}\mathopen{}\left[A_t\right]\mathclose{}} \tag{4.12}$$

> **NOTE:**
>
> **Example 4.4 (Remission status after week 8 of the 6-MP study)**
>
> Choose one of the 21 children on placebo in [Example 2.1](#exm-time-to-event) [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice), and let $T$ be the week when that child relapsed. The [event](#def-time-to-event) here is a relapse, not a death, so let $A_8$ be 1 if the child was still in remission after week 8, and 0 otherwise.
>
> Show R code
>
> ``` downlit
> remission_status <- as.numeric(drug6mp$t1 > 8)
> table(remission_status)
> #> remission_status
> #>  0  1 
> #> 13  8
> ```
>
> [Theorem 4.2](#thm-surv-fn-as-mean-status) says that the [survival function](#def-surv-fn) at week 8 is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of these zeros and ones:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(8\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[A_8\right]\mathclose{}}
> && \text{(expected survival status)}
> \\
> &= \frac{8}{21}
> && \text{(average over the children)}
> \\
> &\approx 0.38
> && \text{(divide)}
> \end{aligned}
> \tag{4.13}$$

> **NOTE:**
>
> **Theorem 4.3 (Mean as the integral of the survival function)** If $T$ is a nonnegative [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with [survival function](#def-surv-fn) $\mathbb{S}(t)$, then its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}$ is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of $\mathbb{S}(t)$ from 0 to infinity:
>
> $${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} = \int_{t=0}^{\infty} \mathbb{S}(t) \, dt
> \tag{4.14}$$

> **NOTE:**
>
> *Proof*. This proof covers a $T$ with a [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$. It is adapted from the StatProofBook proof “Mean of non-negative random variable” [\[10\]](#ref-statproofbook) at <https://statproofbook.github.io/P/mean-nnrvar.html>.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > u_max <- 6
> > t_corners <- c(0, u_max, 0)
> > u_corners <- c(0, u_max, u_max)
> > tri_df <- data.frame(t = t_corners, u = u_corners)
> > ggplot(tri_df, aes(x = t, y = u)) +
> >   geom_polygon(fill = "steelblue", alpha = 0.3) +
> >   geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
> >   annotate(
> >     "text",
> >     x = 0.65 * u_max,
> >     y = 0.15 * u_max,
> >     label = "0 ≤ t ≤ u"
> >   ) +
> >   annotate(
> >     "text",
> >     x = 0.15 * u_max,
> >     y = 0.9 * u_max,
> >     label = "0 ≤ u < ∞"
> >   ) +
> >   coord_fixed() +
> >   labs(x = "Time, t", y = "Integration variable, u")
> > ```
> >
> > [![The region above the diagonal line u = t, with t on the horizontal axis and u on the vertical axis. Labels say that u runs from 0 to infinity and t runs from 0 to u. ](intro-to-survival-analysis_files/figure-revealjs/integration-before-1.png)](intro-to-survival-analysis_files/figure-revealjs/integration-before-1.png "Figure 4.4 (a): Original order: for each u, t goes from 0 to u.")
> >
> > \(a\) Original order: for each $u$, $t$ goes from 0 to $u$.
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > u_max <- 6
> > t_corners <- c(0, u_max, 0)
> > u_corners <- c(0, u_max, u_max)
> > tri_df <- data.frame(t = t_corners, u = u_corners)
> > ggplot(tri_df, aes(x = t, y = u)) +
> >   geom_polygon(fill = "tomato", alpha = 0.3) +
> >   geom_abline(slope = 1, intercept = 0, linetype = "dashed") +
> >   annotate(
> >     "text",
> >     x = 0.15 * u_max,
> >     y = 0.9 * u_max,
> >     label = "0 ≤ t < ∞"
> >   ) +
> >   annotate(
> >     "text",
> >     x = 0.65 * u_max,
> >     y = 0.15 * u_max,
> >     label = "t ≤ u < ∞"
> >   ) +
> >   coord_fixed() +
> >   labs(x = "Time, t", y = "Integration variable, u")
> > ```
> >
> > [![The same region above the diagonal line u = t, in another color. Labels say that t runs from 0 to infinity and u runs from t to infinity. ](intro-to-survival-analysis_files/figure-revealjs/integration-after-1.png)](intro-to-survival-analysis_files/figure-revealjs/integration-after-1.png "Figure 4.4 (b): Reversed order: for each t, u goes from t to infinity.")
> >
> > \(b\) Reversed order: for each $t$, $u$ goes from $t$ to infinity.
> >
> > Figure 4.4: The same triangular region in the $(t, u)$-plane, described in two orders: $t$ inside $u$ ([Figure 4.4 (a)](#fig-integration-before)) and $u$ inside $t$ ([Figure 4.4 (b)](#fig-integration-after)).
>
> [Figure 4.4](#fig-surv-and-mean-integration-bounds) shows the same region of [integration](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) in two equivalent orders. [Figure 4.4 (a)](#fig-integration-before) fixes $u$ first, and [Figure 4.4 (b)](#fig-integration-after) fixes $t$ first.
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \int_{u=0}^{\infty} u \, \mathbb{f}(u) \, du
> && \text{(mean from the density function)}
> \\
> &= \int_{u=0}^{\infty} \mathopen{}\left(\int_{t=0}^{u} 1 \, dt\right)\mathclose{} \mathbb{f}(u) \, du
> && \text{(express } u \text{ as an integral)}
> \\
> &= \int_{u=0}^{\infty} \int_{t=0}^{u} \mathbb{f}(u) \, dt \, du
> && \text{(move the density inside)}
> \\
> &= \int_{t=0}^{\infty} \int_{u=t}^{\infty} \mathbb{f}(u) \, du \, dt
> && \text{(swap the order of integration)}
> \\
> &= \int_{t=0}^{\infty} {\Pr\mathopen{}\left(T > t\right)\mathclose{}} \, dt
> && \text{(integrate the density function)}
> \\
> &= \int_{t=0}^{\infty} \mathbb{S}(t) \, dt
> && \text{(survival function)}
> \end{aligned}
> \tag{4.15}$$
>
> The fourth step uses [Tonelli’s theorem](https://morrison-lab.github.io/mds/calculus-double-integrals.html#thm-fubini-tonelli), which applies because $\mathbb{f}(u) \ge 0$. The proof of the [survival-function mean theorem](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-surv-mean) gives the details of that step.

> **NOTE:**
>
> **Example 4.5 (Mean of an event time spread evenly over 10 years)** Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$, in years, has a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) from 0 to 10. Its [survival function](#def-surv-fn) is $\mathbb{S}(t) = 1 - t/10$ up to 10 years, and 0 at later times. [Theorem 4.3](#thm-surv-and-mean) gives its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \int_{t=0}^{10} \mathopen{}\left(1 - \frac{t}{10}\right)\mathclose{} \, dt % <!-- check-macro-expansions: allow: a survival function, not a deviation -->
> && \text{(mean from survival)}
> \\
> &= \mathopen{}\left[t - \frac{t^2}{20}\right]\mathclose{}_{t=0}^{10}
> && \text{(antiderivative)}
> \\
> &= 10 - \frac{100}{20}
> && \text{(evaluate at both ends)}
> \\
> &= 5
> && \text{(subtract)}
> \end{aligned}
> \tag{4.16}$$
>
> The mean is 5 years. It equals the area of the triangle in [Figure 4.5](#fig-exm-surv-and-mean), which has width 10 and height 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > uniform_years <- c(0, 10)
> > uniform_survival <- tibble::tibble(year = uniform_years, survival = 1 - year / 10)
> >
> > ggplot(uniform_survival) +
> >   aes(x = year, y = survival) +
> >   geom_area(fill = "steelblue", alpha = 0.4) +
> >   geom_line() +
> >   labs(
> >     x = "Time (years)",
> >     y = "Probability of survival"
> >   )
> > ```
> >
> > [![A straight line falls from 1 at 0 years to 0 at 10 years. The triangle under the line is shaded.](intro-to-survival-analysis_files/figure-revealjs/exm-surv-and-mean-area-1.png)](intro-to-survival-analysis_files/figure-revealjs/exm-surv-and-mean-area-1.png "Figure 4.5: Survival function of a uniform event time from 0 to 10 years. The shaded area is the mean, in years.")
> >
> > Figure 4.5: [Survival function](#def-surv-fn) of a [uniform](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time from 0 to 10 years. The shaded area is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), in years.

## 4.4 The Inverse Survival Function

> **NOTE:**
>
> **Definition 4.2 (Inverse survival function (survival quantile function))**
>
> Let $T$ be a [random time-to-event variable](#def-time-to-event) with [survival function](#def-surv-fn) $\mathbb{S}$, and let $p$ be a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. The **inverse survival function** (ISF) of $T$ at $p$, also called the **survival quantile function** (SQF), is the earliest time at which the [survival probability](#def-surv-fn) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ is at most $p$ [\[6, p. 33\]](#ref-klein2003survival):
>
> $$\mathbb{S}^{-1}(p) \stackrel{\text{def}}{=}\inf\mathopen{}\left\{t \ge 0 : {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le p\right\}\mathclose{} \tag{4.17}$$
>
> The symbol $\inf$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [infimum](https://morrison-lab.github.io/mds/algebra-convexity.html#def-infimum) of a set.

> **NOTE:**
>
> **Proposition 4.1 (The inverse survival function of an exponential distribution is the negative logarithm divided by the rate)** Let $T$ have an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with a positive [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$. Let $p$ be a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. Then the [inverse survival function](#def-inv-surv-fn) of $T$ at $p$ is the negative [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $p$, divided by the rate:
>
> $$\mathbb{S}^{-1}(p) = \frac{-{\operatorname{log}\mathopen{}\left\{p\right\}\mathclose{}}}{{\lambda}} \tag{4.18}$$

> **NOTE:**
>
> *Proof*. The [survival function](#def-surv-fn) of $T$ is ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = \text{e}^{-{\lambda}t}$ for $t \ge 0$. It is at most $p$ at these times:
>
> $$\begin{aligned}
> \mathopen{}\left({\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le p\right)\mathclose{}
> &\iff \mathopen{}\left(\text{e}^{-{\lambda}t} \le p\right)\mathclose{} % <!-- check-macro-expansions: allow: a negative exponent, not a deviation -->
> && \text{(exponential survival function)}
> \\
> &\iff \mathopen{}\left(-{\lambda}t \le {\operatorname{log}\mathopen{}\left\{p\right\}\mathclose{}}\right)\mathclose{}
> && \text{(take logarithms)}
> \\
> &\iff \mathopen{}\left(t \ge \frac{-{\operatorname{log}\mathopen{}\left\{p\right\}\mathclose{}}}{{\lambda}}\right)\mathclose{}
> && \text{(divide by } -{\lambda}< 0 \text{)}
> \end{aligned}
> \tag{4.19}$$
>
> Because $p < 1$, the time $-{\operatorname{log}\mathopen{}\left\{p\right\}\mathclose{}}/{\lambda}$ is positive, so it is the earliest of these times. [Equation 4.17](#eq-def-inv-surv-fn) defines the [inverse survival function](#def-inv-surv-fn) as that earliest time.

> **NOTE:**
>
> **Example 4.6 (A larger rate gives an earlier time at every probability)** [Figure 4.6](#fig-isf-exp-rates) plots the [inverse survival function](#def-inv-surv-fn) from [Proposition 4.1](#prp-inv-surv-exp) for [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with four [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). A larger rate gives an earlier time at every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $p$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> >
> > p_seq <- seq(0.001, 0.999, length.out = 500)
> > rates <- c(0.5, 1, 2, 4)
> >
> > df_isf <- do.call(rbind, lapply(rates, function(lam) {
> >   data.frame(
> >     p = p_seq,
> >     isf = -log(p_seq) / lam,
> >     lambda = factor(
> >       paste0("λ = ", lam),
> >       levels = paste0("λ = ", rates)
> >     )
> >   )
> > }))
> >
> > ggplot(df_isf, aes(x = p, y = isf, color = lambda)) +
> >   geom_line() +
> >   labs(
> >     x = expression("Probability, " * p),
> >     y = expression("Survival time, " * S^-1 * (p)),
> >     color = NULL
> >   )
> > ```
> >
> > [![Four falling curves of survival time against the probability p, one for each rate 0.5, 1, 2, and 4. All reach 0 at p = 1 and climb steeply as p nears 0. At every p, the curve for rate 0.5 is highest and the curve for rate 4 is lowest.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-4-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-4-1.png "Figure 4.6: Exponential inverse survival function \mathbb{S}^{-1}(p) = -\log(p)/{\lambda} for various rate parameters {\lambda}.")
> >
> > Figure 4.6: [Exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [inverse survival function](#def-inv-surv-fn) $\mathbb{S}^{-1}(p) = -\log(p)/{\lambda}$ for various [rate parameters](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$.

> **NOTE:**
>
> **Definition 4.3 (Median survival time)** Let $T$ be a [random time-to-event variable](#def-time-to-event) with [survival function](#def-surv-fn) $\mathbb{S}$. The **median survival time** $t_{\text{med}}$ of $T$ is the earliest time at which the [survival probability](#def-surv-fn) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ is at most one half [\[6, p. 33\]](#ref-klein2003survival), [\[11\]](#ref-wiktionary_median_survival_time). It is the [inverse survival function](#def-inv-surv-fn) of $T$ at 0.5:
>
> $$\begin{aligned}
> t_{\text{med}}
> &\stackrel{\text{def}}{=}\mathbb{S}^{-1}(0.5) % <!-- check-macro-expansions: allow: this is an inverse function, not a reciprocal -->
> \\
> &\stackrel{\text{def}}{=}\inf\mathopen{}\left\{t \ge 0 : {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le 0.5\right\}\mathclose{}
> \end{aligned}
> \tag{4.20}$$

> **NOTE:**
>
> **Example 4.7 (Median survival time of an exponential distribution)** Suppose patients in a clinical trial have exponentially distributed [survival](#def-surv-fn) times with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 2$ events per year. What is the [median survival time](#def-median-survival)?
>
> [Proposition 4.1](#prp-inv-surv-exp) gives the [inverse survival function](#def-inv-surv-fn) at 0.5:
>
> $$\begin{aligned}
> t_{\text{med}}
> &= \mathbb{S}^{-1}(0.5)
> && \text{(definition of median survival time)}
> \\
> &= \frac{-{\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}}{2}
> && \text{(exponential inverse survival function with ${\lambda}= 2$)}
> \\
> &= \frac{{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}}{2}
> && \text{($-{\operatorname{log}\mathopen{}\left\{1/2\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$)}
> \\
> &\approx \frac{0.693}{2}
> && \text{(evaluate ${\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$)}
> \\
> &\approx 0.347 \text{ years}
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.21}$$
>
> [Figure 4.7](#fig-isf-exp-median) has two panels. [Figure 4.7 (a)](#fig-isf-surv-exp-median) and [Figure 4.7 (b)](#fig-isf-isf-exp-median) show the survival function ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = \text{e}^{-2t}$ and the inverse survival function $\mathbb{S}^{-1}(p) = -{\operatorname{log}\mathopen{}\left\{p\right\}\mathclose{}}/2$, each with the median survival time marked in red.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> >
> > lam <- 2
> > t_med <- log(2) / lam
> > t_seq <- seq(0, 2, length.out = 500)
> > p_seq <- seq(0.001, 0.999, length.out = 500)
> >
> > ggplot(
> >   data.frame(t = t_seq, s = exp(-lam * t_seq)),
> >   aes(x = t, y = s)
> > ) +
> >   geom_line() +
> >   geom_segment(
> >     aes(x = 0, xend = t_med, y = 0.5, yend = 0.5),
> >     linetype = "dashed", color = "red"
> >   ) +
> >   geom_segment(
> >     aes(x = t_med, xend = t_med, y = 0, yend = 0.5),
> >     linetype = "dashed", color = "red"
> >   ) +
> >   geom_point(aes(x = t_med, y = 0.5), color = "red", size = 3) +
> >   labs(
> >     x = "Time, t (years)",
> >     y = expression("Survival probability, " * S(t))
> >   )
> > ```
> >
> > [![A curve of survival probability against time from 0 to 2 years, falling from 1 toward 0. Dashed red lines run from 0.5 on the vertical axis to the curve and down to about 0.35 years, with a red point where they meet.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-5-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 4.7 (a): Survival function {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}.")
> >
> > \(a\) [Survival function](#def-surv-fn) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$.
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(
> >   data.frame(p = p_seq, isf = -log(p_seq) / lam),
> >   aes(x = p, y = isf)
> > ) +
> >   geom_line() +
> >   geom_segment(
> >     aes(x = 0.5, xend = 0.5, y = 0, yend = t_med),
> >     linetype = "dashed", color = "red"
> >   ) +
> >   geom_segment(
> >     aes(x = 0, xend = 0.5, y = t_med, yend = t_med),
> >     linetype = "dashed", color = "red"
> >   ) +
> >   geom_point(aes(x = 0.5, y = t_med), color = "red", size = 3) +
> >   labs(
> >     x = "Probability, p",
> >     y = expression("Survival time, " * S^-1 * (p))
> >   )
> > ```
> >
> > [![A curve of survival time against the probability p, falling from about 3.5 years near p = 0 to 0 at p = 1. Dashed red lines run from p = 0.5 up to the curve and across to about 0.35 years, with a red point where they meet.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-6-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-6-1.png "Figure 4.7 (b): Inverse survival function \mathbb{S}^{-1}(p).")
> >
> > \(b\) Inverse survival function $\mathbb{S}^{-1}(p)$.
> >
> > Figure 4.7: For ${\lambda}= 2$, the [survival function](#def-surv-fn) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ ([Figure 4.7 (a)](#fig-isf-surv-exp-median)) and inverse survival function $\mathbb{S}^{-1}(p)$ ([Figure 4.7 (b)](#fig-isf-isf-exp-median)), with the [median survival time](#def-median-survival) $\mathbb{S}^{-1}(0.5) \approx 0.347$ years shown as a red point.
>
> In R:
>
> Show R code
>
> ``` downlit
> qexp(p = 0.5, rate = 2)
> #> [1] 0.346574
> ```

> **NOTE:**
>
> **Proposition 4.2 (A continuous, strictly decreasing survival function equals one half only at the median survival time)** Suppose that a [random time-to-event variable](#def-time-to-event) $T$ has [median survival time](#def-median-survival) $t_{\text{med}}$, and that its [survival function](#def-surv-fn) $\mathbb{S}$ is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous), is strictly decreasing from time 0 onward, and falls to one half or less at some time. Then $t_{\text{med}}$ is the only time at which the [survival probability](#def-surv-fn) ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$ is one half:
>
> $$\mathopen{}\left({\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = 0.5\right)\mathclose{} \iff \mathopen{}\left(t = t_{\text{med}}\right)\mathclose{} \tag{4.22}$$
>
> Half of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has had the event by $t_{\text{med}}$, and half has not.

> **NOTE:**
>
> *Proof*. An [event time](#def-time-to-event) is never negative, so ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = 1$ at every negative $t$. Because $\mathbb{S}$ is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous), ${\mathbb{S}\mathopen{}\left(0\right)\mathclose{}} = 1$ too, and $t_{\text{med}}$ is positive.
>
> [Equation 4.20](#eq-def-median-survival) defines $t_{\text{med}}$ as an [infimum](https://morrison-lab.github.io/mds/algebra-convexity.html#def-infimum), which gives two [inequalities](https://morrison-lab.github.io/mds/algebra-basics.html#def-non-strict-inequality):
>
> - At every time before $t_{\text{med}}$, the [survival function](#def-surv-fn) is larger than 0.5. By [continuity](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous), ${\mathbb{S}\mathopen{}\left(t_{\text{med}}\right)\mathclose{}} \ge 0.5$.
> - There are times equal to $t_{\text{med}}$, or as close after it as we like, at which the survival function is at most 0.5. By continuity, ${\mathbb{S}\mathopen{}\left(t_{\text{med}}\right)\mathclose{}} \le 0.5$.
>
> Both inequalities hold only if ${\mathbb{S}\mathopen{}\left(t_{\text{med}}\right)\mathclose{}} = 0.5$. The survival function is strictly decreasing from time 0 onward, so it is larger than 0.5 at every earlier time and smaller than 0.5 at every later time. No other time gives 0.5.

> **NOTE:**
>
> **Example 4.8 (Half of the patients survive past the median of an exponential distribution)**
>
> [Example 4.7](#exm-median-survival-exp) found the [median survival time](#def-median-survival) $t_{\text{med}} = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}/2$ years of an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 2 per year. Its [survival function](#def-surv-fn), ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = \text{e}^{-2t}$, is [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) and strictly decreasing. As [Proposition 4.2](#prp-median-survival-continuous) says, the [survival probability](#def-surv-fn) at $t_{\text{med}}$ is one half:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t_{\text{med}}\right)\mathclose{}}
> &= \text{e}^{-2 t_{\text{med}}}
> && \text{(exponential survival function)}
> \\
> &= \text{e}^{-{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}}
> && \text{(substitute the median)}
> \\
> &= \frac{1}{2}
> && \text{(the exponential inverts the logarithm)}
> \end{aligned}
> \tag{4.23}$$

> **NOTE:**
>
> **Example 4.9 (A survival function with no finite median (counterexample))** Suppose 60% of patients are cured and never experience the event, while the other 40% have exponentially distributed event times with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 1$ per year, so that the [survival function](#def-surv-fn) is:
>
> $${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = 0.6 + 0.4\,\text{e}^{-t}
> \tag{4.24}$$
>
> The [median survival time](#def-median-survival) $t_{\text{med}}$ is the smallest time $t$ with ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le 0.5$, so we look for such times:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le 0.5
> &\iff 0.6 + 0.4\,\text{e}^{-t} \le 0.5
> && \text{(substitute ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$)}
> \\
> &\iff 0.4\,\text{e}^{-t} \le -0.1
> && \text{(subtract 0.6 from both sides)}
> \\
> &\iff \text{e}^{-t} \le -0.25
> && \text{(divide both sides by $0.4 > 0$)}
> \end{aligned}
> \tag{4.25}$$
>
> No $t$ satisfies $\text{e}^{-t} \le -0.25$, because $\text{e}^{-t} > 0$ for every $t$. The set $\mathopen{}\left\{t \ge 0 : {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le 0.5\right\}\mathclose{}$ is empty, so this population has no finite median survival time (by the convention $\inf \emptyset = \infty$, $t_{\text{med}} = \infty$). [Figure 4.8](#fig-surv-cure) shows that the curve levels off above the line at 0.5.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot() +
> >   ggplot2::geom_function(
> >     fun = \(t) 0.6 + 0.4 * exp(-t),
> >     xlim = c(0, 6)
> >   ) +
> >   ggplot2::geom_hline(yintercept = 0.5, linetype = "dashed") +
> >   ggplot2::ylim(0, 1) +
> >   ggplot2::labs(x = "Time, t (years)", y = "Survival probability, S(t)")
> > ```
> >
> > [![Survival probability against time from 0 to 6 years. The curve starts at 1, falls quickly at first, and levels off just above 0.6. A dashed horizontal line at 0.5 stays below the curve.](intro-to-survival-analysis_files/figure-revealjs/surv-cure-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-cure-plot-1.png "Figure 4.8: Survival function of the population in Example 4.9, where 60% of patients are cured. The dashed line marks a survival probability of 0.5.")
> >
> > Figure 4.8: [Survival function](#def-surv-fn) of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) in [Example 4.9](#exm-median-survival-cure), where 60% of patients are cured. The dashed line marks a [survival probability](#def-surv-fn) of 0.5.

> **NOTE:**
>
> **Theorem 4.4 (The inverse survival function is a reversed quantile function)** Suppose that a [random time-to-event variable](#def-time-to-event) $T$ has [quantile function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) $\mathbb{Q}$, and that $p$ is a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. Then the [inverse survival function](#def-inv-surv-fn) of $T$ at $p$ is the $(1-p)$th [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of $T$:
>
> $$\mathbb{S}^{-1}(p) = {\mathbb{Q}\mathopen{}\left(1 - p\right)\mathclose{}} \tag{4.26}$$

> **NOTE:**
>
> *Proof*. At any time $t$, the [survival function](#def-surv-fn) is at most $p$ exactly when the [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) is at least $1 - p$:
>
> $$\begin{aligned}
> \mathopen{}\left({\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le p\right)\mathclose{}
> &\iff \mathopen{}\left(1 - {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} \le p\right)\mathclose{} % <!-- check-macro-expansions: allow: a complement, not a deviation -->
> \\ &\quad \text{(survival function from the cumulative distribution function)}
> \\ &\iff \mathopen{}\left({\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} \ge 1 - p\right)\mathclose{}
> \\ &\quad \text{(add } {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} - p \text{ to both sides)}
> \end{aligned}
> \tag{4.27}$$
>
> An [event time](#def-time-to-event) is never negative, so ${\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} = 0$ at every negative $t$. Because $1 - p$ is positive, no negative $t$ satisfies the last line of [Equation 4.27](#eq-prf-inv-surv-condition), and the restriction to $t \ge 0$ can be dropped:
>
> $$\begin{aligned}
> \mathbb{S}^{-1}(p)
> &\stackrel{\text{def}}{=}\inf\mathopen{}\left\{t \ge 0 : {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} \le p\right\}\mathclose{}
> \\ &\quad \text{(definition of the inverse survival function)}
> \\ &= \inf\mathopen{}\left\{t \ge 0 : {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} \ge 1 - p\right\}\mathclose{}
> \\ &\quad \text{(the two inequalities are equivalent)}
> \\ &= \inf\mathopen{}\left\{t : {\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} \ge 1 - p\right\}\mathclose{}
> \\ &\quad \text{(no negative time satisfies the inequality)}
> \\ &\stackrel{\text{def}}{=}{\mathbb{Q}\mathopen{}\left(1 - p\right)\mathclose{}}
> \\ &\quad \text{(definition of the quantile function)}
> \end{aligned}
> \tag{4.28}$$

> **NOTE:**
>
> **Example 4.10 (The time by which 80% of patients have had the event)** Take the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 2 per year from [Example 4.7](#exm-median-survival-exp). The [inverse survival function](#def-inv-surv-fn) at 0.2 is the time at which 20% of patients are still event-free. By then, 80% of patients have had the event, so [Theorem 4.4](#thm-inv-surv-is-quantile) says that this time is also the 0.8 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function). R gives the same number both ways:
>
> Show R code
>
> ``` downlit
> isf_at_20 <- qexp(p = 0.2, rate = 2, lower.tail = FALSE)
> quantile_at_80 <- qexp(p = 0.8, rate = 2)
> c(inverse_survival = isf_at_20, quantile = quantile_at_80)
> #> inverse_survival         quantile 
> #>         0.804719         0.804719
> ```
>
> [Figure 4.9](#fig-inv-surv-is-quantile) shows why: the [survival curve](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) reaches 0.2 at the same time as the [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) reaches 0.8.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > curve_names <- c("Survival", "Cumulative distribution")
> > curve_heights <- c(0.2, 0.8)
> > time_grid <- seq(0, 2, length.out = 200)
> > survival_heights <- pexp(time_grid, rate = 2, lower.tail = FALSE)
> > cdf_heights <- pexp(time_grid, rate = 2)
> > survival_curve <- tibble::tibble(
> >   year = time_grid,
> >   probability = survival_heights,
> >   curve = curve_names[1]
> > )
> > cdf_curve <- tibble::tibble(
> >   year = time_grid,
> >   probability = cdf_heights,
> >   curve = curve_names[2]
> > )
> > both_curves <- dplyr::bind_rows(survival_curve, cdf_curve)
> > meeting_points <- tibble::tibble(
> >   year = isf_at_20,
> >   probability = curve_heights,
> >   curve = curve_names
> > )
> >
> > ggplot(both_curves) +
> >   aes(x = year, y = probability, color = curve, linetype = curve) +
> >   geom_line() +
> >   geom_vline(xintercept = isf_at_20, linetype = "dashed", color = "gray40") +
> >   geom_point(data = meeting_points, size = 3) +
> >   labs(x = "Time (years)", y = "Probability", color = NULL, linetype = NULL)
> > ```
> >
> > [![Two curves against time from 0 to 2 years. The survival curve falls from 1 toward 0, and the cumulative distribution curve rises from 0 toward 1. A dashed vertical line at 0.8 years meets the falling curve at 0.2 and the rising curve at 0.8, each marked with a point.](intro-to-survival-analysis_files/figure-revealjs/inv-surv-quantile-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/inv-surv-quantile-plot-1.png "Figure 4.9: Survival function and cumulative distribution function of an exponential event time with rate 2 per year.  The dashed line marks 0.8 years.")
> >
> > Figure 4.9: [Survival function](#def-surv-fn) and [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) event time with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 2 per year. The dashed line marks 0.8 years.

## 4.5 The Hazard Function

For a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) time $T$, ${\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of $T$ at $t$. It is not the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(T = t\right)\mathclose{}}$, which is 0.

Another important quantity is the **hazard function**:

> **NOTE:**
>
> **Definition 4.4 (Hazard function, hazard rate, hazard rate function)**
>
> The **hazard function** (also called the **hazard rate** or **hazard rate function**) of a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $T$ is the [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) whose value at $t$ is the [conditional density](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-pdf) of $T$ at $t$, given $T \ge t$ [\[12\]](#ref-wikipedia_hazard_function), [\[13\]](#ref-wikipedia_hazard_rate), [\[14\]](#ref-wiktionary_function):
>
> $${\mathbb{h}}(t) \stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}
> \tag{4.29}$$

Some sources [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [hazard function](#def-hazard) ${\mathbb{h}}(t)$. [^1] Others denote it $\lambda(t)$. [^2]

The hazard function also has a [more general form](https://morrison-lab.github.io/pds/survival-hazard.html#def-hazard): the [limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) of a [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob), divided by the width of the time [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).

> **NOTE:**
>
> *Remark 4.1* (Interpretation of the hazard function). If $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) representing the time at which an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) [occurs](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs), then ${\mathbb{h}}(t)$ is the event’s instantaneous [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of occurrence at time $t$, per unit of time, given that the event has not occurred prior to time $t$.
>
> This rate is not a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability): its value depends on the unit of time, and it can be larger than 1. Multiplying the rate by a small [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) width $\Delta t > 0$ gives an approximate probability:
>
> $${{\Pr\mathopen{}\left(T \in [t, t + \Delta t) \mid T \ge t\right)\mathclose{}}} \approx {\mathbb{h}}(t)\,\Delta t
> \tag{4.30}$$

> **NOTE:**
>
> **Example 4.11 (A hazard larger than 1)** Let $T$ be the time at which a person catches their first cold of the year. Suppose that at time $t$, the [hazard](#def-hazard) of that first cold is ${\mathbb{h}}(t) = 3$ [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). A [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) cannot equal 3, but a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) can.
>
> The approximate probability of catching the first cold in the next day, among people who have not caught one before time $t$ ($T \ge t$), is:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(T \in [t, t + \Delta t) \mid T \ge t\right)\mathclose{}}}
> &\approx {\mathbb{h}}(t)\,\Delta t
> && \text{(approximation for small } \Delta t \text{)}
> \\
> &= 3 \times \frac{1}{365}
> && \text{(substitute } {\mathbb{h}}(t) = 3,\ \Delta t = 1/365 \text{)}
> \\
> &\approx 0.0082
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.31}$$
>
> The approximation needs a small $\Delta t$: for half a year, ${\mathbb{h}}(t)\,\Delta t = 3 \times 0.5 = 1.5$, which cannot be a probability.
>
> [Figure 4.10](#fig-hazard-larger-than-one) compares the approximation with the exact probability, for a hazard that stays at 3 per year.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hazard_per_year <- 3
> > width_grid <- seq(0, 1, by = 0.01)
> > hazard_width_curves <- data.frame(
> >   width = rep(width_grid, times = 2),
> >   value = c(
> >     hazard_per_year * width_grid,
> >     1 - exp(-hazard_per_year * width_grid)
> >   ),
> >   curve = rep(
> >     c("Approximation: hazard times width", "Exact probability"),
> >     each = length(width_grid)
> >   )
> > )
> > ggplot2::ggplot(hazard_width_curves) +
> >   ggplot2::aes(x = width, y = value, color = curve, linetype = curve) +
> >   ggplot2::geom_hline(yintercept = 1, color = "gray50") +
> >   ggplot2::geom_line(linewidth = 0.9) +
> >   ggplot2::scale_color_manual(
> >     name = NULL,
> >     values = c("#D55E00", "#0072B2")
> >   ) +
> >   ggplot2::scale_linetype_manual(name = NULL, values = c("dashed", "solid")) +
> >   ggplot2::labs(
> >     x = "Interval width (years)",
> >     y = "Probability, exact or approximate"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Line graph of probability against interval width from 0 to 1 year. The approximation is a straight line that passes 1 at one third of a year. The exact probability starts along the same line, then bends and stays less than 1.](intro-to-survival-analysis_files/figure-revealjs/hazard-larger-than-one-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/hazard-larger-than-one-plot-1.png "Figure 4.10: Probability of catching a first cold within an interval, by interval width, when the hazard is 3 per year throughout. The two curves nearly agree for small widths. The approximation passes 1 (gray line) at a width of one third of a year.")
> >
> > Figure 4.10: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of catching a first cold within an [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), by interval width, when the [hazard](#def-hazard) is 3 per year throughout. The two curves nearly agree for small widths. The approximation passes 1 (gray line) at a width of one third of a year.

> **NOTE:**
>
> *Remark 4.2* (The hazard function is not a density function).
>
> At one fixed time $t$, the [conditional density](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of $T$ given $T \ge t$ is a function of a second time $u$. For $u \ge t$, it is the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of $T$ at $u$, divided by the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the condition:
>
> $${{\mathbb{p}\mathopen{}\left(T = u \mid T \ge t\right)\mathclose{}}} = \frac{{\mathbb{p}\mathopen{}\left(T = u\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \tag{4.32}$$
>
> For $u < t$, it is 0.
>
> The [hazard](#def-hazard) ${\mathbb{h}}(t)$ is the value of this conditional density at $u = t$:
>
> $$\begin{aligned}
> {\mathbb{h}}(t)
> &= {{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}
> && \text{(definition of the hazard)}
> \\
> &= \frac{{\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> && \text{(the conditional density at } u = t \text{)}
> \end{aligned}
> \tag{4.33}$$
>
> Like any density value, it can be larger than 1.
>
> The [hazard function](#def-hazard) as a whole is not a [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), because the condition $T \ge t$ changes with $t$. Each value ${\mathbb{h}}(t)$ comes from a different conditional density, so the hazard values need not [integrate](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) to 1. For example, if the hazard in [Example 4.11](#exm-hazard-larger-than-one) stays at 3 per year, its [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) over one year is already 3.

> **NOTE:**
>
> *Remark 4.3* (Naming the hazard by the valence of the event). The name “hazard” carries a connotation that the event is undesirable — death, relapse, equipment failure, etc. When the event in question is neutral or desirable (recovery, conception, graduation, response to treatment), the same quantity ${\mathbb{h}}(t)$ is often called the **event incidence rate** instead. This terminology is parallel to the convention that conditional probabilities of undesirable events are called **risks**, while the same conditional probabilities for neutral/desirable events are simply called **probabilities**. The math is identical; only the name changes with the valence of the event.

------------------------------------------------------------------------

> **NOTE:**
>
> **Definition 4.5 (Incidence rate)** The **incidence rate** of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) is the [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) at which new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) arise in it [\[19\]](#ref-wikipedia_incidence_rate).
>
> For $N$ individuals indexed by $i$, each with their own [hazard rate](#def-hazard) ${\mathbb{h}}_i(t)$, we define the incidence rate as the mean hazard rate:
>
> $$\bar{{\mathbb{h}}}(t) \stackrel{\text{def}}{=}\frac{1}{N}\sum_{i=1}^N{\mathbb{h}}_i(t) \tag{4.34}$$

> **NOTE:**
>
> **Example 4.12 (Incidence rate in a heterogeneous population)** Suppose that a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has $N = 3$ individuals, with [hazard rates](#def-hazard) 0.01, 0.02, and 0.06 [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) at every time $t$. Their [incidence rate](#def-incidence-rate) is:
>
> $$\begin{aligned}
> \bar{{\mathbb{h}}}(t)
> &= \frac{1}{3}\mathopen{}\left(0.01 + 0.02 + 0.06\right)\mathclose{}
> && \text{(definition of incidence rate)}
> \\ &= \frac{1}{3} \cdot 0.09
> && \text{(add)}
> \\ &= 0.03
> && \text{(divide)}
> \end{aligned}
> \tag{4.35}$$
>
> It is not equal to any individual’s hazard rate ([Figure 4.11](#fig-heterogeneous-incidence)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > individual_hazards <- c(0.01, 0.02, 0.06)
> > incidence_rate <- mean(individual_hazards)
> > curve_labels <- c("Individual 1", "Individual 2", "Individual 3", "Incidence rate")
> > curve_rates <- c(individual_hazards, incidence_rate)
> > curve_types <- c("individual", "individual", "individual", "mean")
> > incidence_curves <- tibble::tibble(
> >   curve = curve_labels,
> >   rate = curve_rates,
> >   type = curve_types
> > )
> > line_types <- c(individual = "solid", mean = "dashed")
> > rate_limits <- c(0, 0.07)
> > year_limits <- c(0, 13)
> >
> > ggplot(incidence_curves) +
> >   geom_segment(
> >     aes(x = 0, xend = 10, y = rate, yend = rate, linetype = type)
> >   ) +
> >   geom_text(aes(x = 10.2, y = rate, label = curve), hjust = 0) +
> >   scale_linetype_manual(values = line_types, guide = "none") +
> >   coord_cartesian(xlim = year_limits, ylim = rate_limits) +
> >   labs(
> >     x = "Time, t (years)",
> >     y = "Hazard rate, h(t) (events per person-year)"
> >   )
> > ```
> >
> > [![Four horizontal lines over 10 years. Three solid lines show individual hazard rates of 0.01, 0.02, and 0.06. A dashed line shows the incidence rate, 0.03, which lies between the second and third individuals' lines.](intro-to-survival-analysis_files/figure-revealjs/heterogeneous-incidence-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/heterogeneous-incidence-plot-1.png "Figure 4.11: Hazard rates of three individuals (solid lines) and the incidence rate of their population (dashed line).")
> >
> > Figure 4.11: [Hazard rates](#def-hazard) of three individuals (solid lines) and the [incidence rate](#def-incidence-rate) of their [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) (dashed line).

> **NOTE:**
>
> **Theorem 4.5 (The incidence rate in a homogeneous population is the common hazard rate)** Suppose that every individual in a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of $N$ individuals has the same [hazard rate](#def-hazard) ${\mathbb{h}}(t)$. Then the [incidence rate](#def-incidence-rate) for that population is equal to that common hazard rate:
>
> $$\bar{{\mathbb{h}}}(t) = {\mathbb{h}}(t) \tag{4.36}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \bar{{\mathbb{h}}}(t)
> &\stackrel{\text{def}}{=}\frac{1}{N}\sum_{i=1}^N{\mathbb{h}}_i(t)
> && \text{(definition of incidence rate)}
> \\ &= \frac{1}{N}\sum_{i=1}^N{\mathbb{h}}(t)
> && \text{(every individual has hazard rate } {\mathbb{h}}(t) \text{)}
> \\ &= \frac{1}{N} N {\mathbb{h}}(t)
> && \text{(add } N \text{ identical terms)}
> \\ &= {\mathbb{h}}(t)
> && \text{(} N / N = 1 \text{)}
> \end{aligned}
> \tag{4.37}$$

> **NOTE:**
>
> **Example 4.13 (Incidence rate in a homogeneous population)**
>
> Suppose instead that a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has $N = 3$ individuals, each with [hazard rate](#def-hazard) 0.02 [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). Their [incidence rate](#def-incidence-rate) is:
>
> $$\begin{aligned}
> \bar{{\mathbb{h}}}(t)
> &= \frac{1}{3}\mathopen{}\left(0.02 + 0.02 + 0.02\right)\mathclose{}
> && \text{(definition of incidence rate)}
> \\ &= \frac{1}{3} \cdot 0.06
> && \text{(add)}
> \\ &= 0.02
> && \text{(divide)}
> \end{aligned}
> \tag{4.38}$$
>
> It equals the common hazard rate, as [Theorem 4.5](#thm-homogenous-incidence) says. That result does not apply in [Example 4.12](#exm-heterogeneous-incidence), where the individuals have three distinct hazard rates.

------------------------------------------------------------------------

The hazard function has an important relationship to the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) and [survival functions](#def-surv-fn), which we can use to derive the hazard function for a given probability distribution ([Theorem 4.6](#thm-hazard-dens-surv)).

> **NOTE:**
>
> **Lemma 4.1 (Adding** $T \ge t$ to $T = t$ does not change the density) Let $T$ be a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) [event time](#def-time-to-event). Its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) at $t$, ${\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}$, does not change when we add the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that $T$ is at least $t$:
>
> $${\mathbb{p}\mathopen{}\left(T = t,\ T \ge t\right)\mathclose{}} = {\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}
> \tag{4.39}$$

> **NOTE:**
>
> *Proof*. A time that equals $t$ is also at least $t$, so the first [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) is a [subset of](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-subset) the second:
>
> $${\mathopen{}\left\{T = t\right\}\mathclose{}} \subseteq {\mathopen{}\left\{T \ge t\right\}\mathclose{}}
> \tag{4.40}$$
>
> The [intersection](https://morrison-lab.github.io/mcs/chapters/set-operations.html#def-intersection) of the two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) [is then the first one](https://morrison-lab.github.io/mcs/chapters/set-proofs.html#thm-subset-intersection):
>
> $${\mathopen{}\left\{T = t\right\}\mathclose{}} \cap {\mathopen{}\left\{T \ge t\right\}\mathclose{}} = {\mathopen{}\left\{T = t\right\}\mathclose{}}
> \tag{4.41}$$
>
> Substituting ${\mathopen{}\left\{T = t\right\}\mathclose{}}$ for the [intersection](https://morrison-lab.github.io/mcs/chapters/set-operations.html#def-intersection) gives [Equation 4.39](#eq-joint-prob-same-var).

> **NOTE:**
>
> **Theorem 4.6 (Hazard equals density over survival)**
>
> Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) with [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}$. Suppose also that the [survival function](#def-surv-fn) $\mathbb{S}(t)$ is positive. Then the [hazard](#def-hazard) at time $t$ is the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ divided by $\mathbb{S}(t)$:
>
> $${\mathbb{h}}(t) = \frac{\mathbb{f}(t)}{\mathbb{S}(t)}
> \tag{4.42}$$

> **NOTE:**
>
> *Proof*. The second step uses the [conditional density given a discrete variable](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-mixed), and the third uses [Lemma 4.1](#lem-joint-prob-same-var).
>
> $$\begin{aligned}
> {\mathbb{h}}(t)
> &\stackrel{\text{def}}{=}{{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(definition of the hazard)}
> \\ &= \frac{{\mathbb{p}\mathopen{}\left(T = t,\ T \ge t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional density)}
> \\ &= \frac{{\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(adding } T \ge t \text{ does not change the density)}
> \\ &= \frac{\mathbb{f}(t)}{{\Pr\mathopen{}\left(T \ge t\right)\mathclose{}}}
> \\ &\quad \text{(notation for the density)}
> \\ &= \frac{\mathbb{f}(t)}{{\Pr\mathopen{}\left(T > t\right)\mathclose{}}}
> \\ &\quad \text{(} {\Pr\mathopen{}\left(T = t\right)\mathclose{}} = 0 \text{ for a continuous } T \text{)}
> \\ &= \frac{\mathbb{f}(t)}{\mathbb{S}(t)}
> \\ &\quad \text{(definition of the survival function)}
> \end{aligned}
> \tag{4.43}$$

> **NOTE:**
>
> **Example 4.14 (exponential distribution)**
>
> Suppose $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. For $t \ge 0$, its [hazard function](#def-hazard) is:
>
> $$\begin{aligned}
> {\mathbb{h}}(t)
> &= \frac{\mathbb{f}(t)}{\mathbb{S}(t)}
> && \text{(hazard equals density over survival)}\\
> &= \frac{{\lambda}\text{e}^{-{\lambda}t}}{\text{e}^{-{\lambda}t}}
> && \text{(exponential density and survival function)}\\
> &= {\lambda}
> && \text{(divide top and bottom by } \text{e}^{-{\lambda}t} \text{)}
> \end{aligned}
> \tag{4.44}$$
>
> The first step uses [Theorem 4.6](#thm-hazard-dens-surv). The [hazard](#def-hazard) is the same at every time $t \ge 0$. [Figure 4.12](#fig-exp-hazard) shows some examples of exponential hazard functions.

------------------------------------------------------------------------

In [Figure 4.12](#fig-exp-hazard), each line is horizontal, because the [hazard](#def-hazard) is the same at every time.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> rates <- c(0.5, 1, 1.5, 5)
> times <- seq(0, 2.5, by = 0.01)
> rate_symbol <- expression(lambda)
> tidyr::expand_grid(rate = rates, time = times) |>
>   dplyr::mutate(hazard = rate, rate = factor(rate)) |>
>   ggplot() +
>   aes(x = time, y = hazard, color = rate) +
>   geom_line() +
>   labs(x = "Time (t)", y = "Hazard, h(t)", color = rate_symbol)
> ```
>
> [![Four horizontal lines of the hazard h(t) against time t from 0 to 2.5, one for each rate 0.5, 1, 1.5, and 5. The height of each line equals its rate.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-8-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-8-1.png "Figure 4.12: Hazard functions {\mathbb{h}}(t) = {\lambda} of four exponential distributions, with rates {\lambda} of 0.5, 1, 1.5, and 5.")
>
> Figure 4.12: [Hazard functions](#def-hazard) ${\mathbb{h}}(t) = {\lambda}$ of four [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), with [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$ of 0.5, 1, 1.5, and 5.

The [more general form of the hazard](https://morrison-lab.github.io/pds/survival-hazard.html#def-hazard) is a [limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) of [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of short [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval). [Lemma 4.2](#lem-interval-joint-prob) is the version of [Lemma 4.1](#lem-joint-prob-same-var) for those probabilities.

> **NOTE:**
>
> **Lemma 4.2 (An interval that starts at time** $t$ is part of the event $T \ge t$)
>
> Let $T$ be an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time, and let $\Delta$ be a positive number. The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $T$ is in the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) from $t$ up to $t + \Delta$ and is also at least $t$ is the probability that it is in the interval:
>
> $${\Pr\mathopen{}\left(T \in [t, t + \Delta),\ T \ge t\right)\mathclose{}} = {\Pr\mathopen{}\left(T \in [t, t + \Delta)\right)\mathclose{}}
> \tag{4.45}$$

> **NOTE:**
>
> *Proof*. Every time in the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $[t, t + \Delta)$ is at least $t$, so the first [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) is a [subset of](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-subset) the second. The [subset property](https://morrison-lab.github.io/pds/probability-basics.html#thm-prob-subset) then gives [Equation 4.45](#eq-interval-joint-prob).

> **NOTE:**
>
> **Theorem 4.7 (The derivative of the survival function is minus the density)** Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) whose [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}$ is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) time $t$. Then the [survival function](#def-surv-fn) $\mathbb{S}$ has a [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $\mathbb{S}'(t)$ at that time, and it is minus the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$:
>
> $$\mathbb{S}'(t) = -\mathbb{f}(t)
> \tag{4.46}$$

> **NOTE:**
>
> *Proof*. The first step uses [Theorem 4.1](#thm-survival-expressions-1), and the last uses the [derivative of a CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#thm-cdf-derivative-is-density):
>
> $$\begin{aligned}
> \mathbb{S}'(t) &= \frac{d }{d t}(1-\mathbb{F}(t))
> \\ &\quad \text{(survival is 1 minus the CDF)}
> \\ &= -\mathbb{F}'(t)
> \\ &\quad \text{(differentiate each term)}
> \\ &= -\mathbb{f}(t)
> \\ &\quad \text{(the CDF's derivative is the density)}
> \end{aligned}
> \tag{4.47}$$

> **NOTE:**
>
> **Example 4.15 (Slope of an exponential survival function)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. For $t > 0$, the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) its [survival function](#def-surv-fn) is:
>
> $$\begin{aligned}
> \mathbb{S}'(t)
> &= \frac{d }{d t} \text{e}^{-{\lambda}t}
> && \text{(exponential survival function)}
> \\
> &= -{\lambda}\text{e}^{-{\lambda}t}
> && \text{(chain rule)}
> \end{aligned}
> \tag{4.48}$$
>
> This [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is minus the [exponential density](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), ${\lambda}\text{e}^{-{\lambda}t}$, as [Theorem 4.7](#thm-surv-deriv) says. In [Figure 4.13](#fig-surv-deriv), the rate is 1, and the [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) touches the curve at time 1. Its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is $-\text{e}^{-1} \approx -0.37$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > touch_time <- 1
> > tangent_range <- c(0, 2)
> > touch_surv <- exp(-touch_time)
> > exp_surv <- function(t) exp(-t)
> > tangent <- function(t) touch_surv - touch_surv * (t - touch_time)
> >
> > ggplot() +
> >   geom_function(fun = exp_surv, linewidth = 1) +
> >   geom_function(
> >     fun = tangent,
> >     xlim = tangent_range,
> >     linetype = "dashed",
> >     color = "steelblue"
> >   ) +
> >   annotate("point", x = touch_time, y = touch_surv, size = 3) +
> >   xlim(0, 3) +
> >   labs(x = "Time (t)", y = "Survival probability, S(t)")
> > ```
> >
> > [![Survival probability against time from 0 to 3. The curve falls from 1 to about 0.05. A dashed straight line touches it at time 1, where the curve is at about 0.37.](intro-to-survival-analysis_files/figure-revealjs/exp-surv-tangent-1.png)](intro-to-survival-analysis_files/figure-revealjs/exp-surv-tangent-1.png "Figure 4.13: Survival function of an exponential distribution with rate 1, with its tangent line at time 1. The slope of the dashed line is minus the density at time 1.")
> >
> > Figure 4.13: [Survival function](#def-surv-fn) of an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 1, with its [tangent line](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) at time 1. The [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) the dashed line is minus the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) at time 1.

We can also view the hazard function as the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the negative of the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the survival function:

> **NOTE:**
>
> **Theorem 4.8 (The hazard is minus the derivative of the log of survival)** Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) whose [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) time $t$. Suppose also that some people survive past time $t$. Then the [hazard](#def-hazard) at time $t$ is the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of minus the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [survival function](#def-surv-fn):
>
> $${\mathbb{h}}(t) = \frac{d }{d t}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{} \tag{4.49}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{h}}(t)
> &= \frac{\mathbb{f}(t)}{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}}
> \\ &\quad \text{(hazard equals density over survival)}
> \\ &= \frac{-\mathbb{S}'(t)}{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}}
> \\ &\quad \text{(the density is minus the derivative of survival)}
> \\ &= -\frac{\mathbb{S}'(t)}{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}}
> \\ &\quad \text{(move the minus sign out)}
> \\ &= -\frac{d }{d t}{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(chain rule for a logarithm, read backward)}
> \\ &= \frac{d }{d t}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(move the minus sign in)}
> \end{aligned}
> \tag{4.50}$$

> **NOTE:**
>
> **Definition 4.6 (Hazard ratio)** Let ${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ be the [hazard](#def-hazard) at time $t$ among people with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, and suppose that ${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} > 0$. The **hazard ratio** at time $t$, comparing covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ to covariate pattern $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, is the hazard at time $t$ for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ divided by the hazard at the same time $t$ for $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ [\[20\]](#ref-wiktionary_hazard_ratio):
>
> $${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} \stackrel{\text{def}}{=}\frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> \tag{4.51}$$
>
> Some papers call it the *relative hazard* [\[21\]](#ref-HulleyStephen1998RToE).

> **NOTE:**
>
> *Remark 4.4* (Reading a hazard ratio). Among people who have not had the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) before time $t$, the [hazard ratio](#def-hazard-ratio) says how the [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) at time $t$ compare:
>
> - If $\text{ϙ}_{{\mathbb{h}}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = 1$, the two groups have the same [hazard](#def-hazard) at time $t$.
> - If $\text{ϙ}_{{\mathbb{h}}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) > 1$, the hazard at time $t$ is higher for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ than for $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
> - If $\text{ϙ}_{{\mathbb{h}}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) < 1$, the hazard at time $t$ is lower for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ than for $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
>
> The hazard ratio has no units, because the units of the two hazards cancel. It is a function of $t$, so it can differ from one time to another.

> **NOTE:**
>
> **Example 4.16 (Hazard ratio of death for US males versus females)** Let $T$ be age at death, and let the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) be sex. The `survexp.us` table in the [`survival` package](https://cran.r-project.org/package=survival) gives US death [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) by age, sex, and calendar year. We use the 2004 rates as the [hazards](#def-hazard) of death for a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) that has the 2004 rates at every age. Death rates change from year to year, so people born in the same year do not have exactly these hazards over their lives.
>
> Show R code
>
> ``` downlit
> load(here::here("Data", "survexp.rda"))
> # the table holds deaths per person-day
> us_death_rates <- 365.25 * 1e5 *
>   survexp.us[as.character(1:109), c("male", "female"), "2004"]
> us_hazard_ratios <- data.frame(
>   age = 1:109,
>   hazard_ratio = us_death_rates[, "male"] / us_death_rates[, "female"]
> )
> ```
>
> At age 22, the hazard of death is 142.1 per 100,000 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) for males and 47.0 per 100,000 person-years for females. The [hazard ratio](#def-hazard-ratio) at age 22, comparing males to females, is:
>
> $$\begin{aligned}
> {\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(22 \mid\text{male} : \text{female}\right)\mathclose{}}
> &= \frac{{{\mathbb{h}}\mathopen{}\left(22 \mid\text{male}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(22 \mid\text{female}\right)\mathclose{}}}
> && \text{(definition of the hazard ratio)}
> \\
> &= \frac{142.1}{47.0}
> && \text{(substitute the two hazards)}
> \\
> &\approx 3.02
> && \text{(arithmetic)}
> \end{aligned}
> \tag{4.52}$$
>
> Among people who reach age 22 in this population, males die at about 3 times the rate of females at that age.
>
> [Figure 4.14](#fig-hazard-ratio-us-sex) shows that this hazard ratio changes with age. Between ages 1 and 109, it is largest at age 22, and it falls to 1.45 at age 80. At age 10 it is 0.91, so the hazard is slightly lower for males than for females at that age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(us_hazard_ratios) +
> >   ggplot2::aes(x = age, y = hazard_ratio) +
> >   ggplot2::geom_hline(yintercept = 1, color = "gray50") +
> >   ggplot2::geom_line(linewidth = 0.9, color = "#0072B2") +
> >   ggplot2::labs(
> >     x = "Age (years)",
> >     y = "Hazard ratio, males to females"
> >   )
> > ```
> >
> > [![Line graph of the male-to-female hazard ratio of death against age from 1 to 109 years. The ratio dips just under 1 in late childhood, peaks in the early twenties, and then declines toward 1 at the oldest ages.](intro-to-survival-analysis_files/figure-revealjs/hazard-ratio-us-sex-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/hazard-ratio-us-sex-plot-1.png "Figure 4.14: Hazard ratio of death by age, comparing males to females at 2004 US death rates. The gray line marks a hazard ratio of 1, where the two hazards are equal.")
> >
> > Figure 4.14: [Hazard ratio](#def-hazard-ratio) of death by age, comparing males to females at 2004 US death [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). The gray line marks a hazard ratio of 1, where the two [hazards](#def-hazard) are equal.

> **NOTE:**
>
> **Example 4.17 (Time to death in the US in 2004)** The first day is the most dangerous:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # survexp.rda is stored locally in Data/survexp.rda
> > # newer versions of survival dropped the first-year age breakdown
> >
> > here::here("Data", "survexp.rda") |>
> >   load() |>
> >   invisible()
> > s1 <- survexp.us[, "female", "2004"]
> > age1 <- c(
> >   0.5 / 365.25,
> >   4 / 365.25,
> >   17.5 / 365.25,
> >   196.6 / 365.25,
> >   1:109 + 0.5
> > )
> > cols <- rep(1, 113)
> > cols[1] <- 2
> > cols[2] <- 3
> > cols[3] <- 4
> >
> > plot(
> >   age1, s1,
> >   type = "b", lwd = 2,
> >   xlab = "Age (years)", ylab = "Daily Hazard Rate",
> >   col = cols
> > )
> >
> > text(3, .003, "First Day", col = 2, adj = 0)
> > text(3, .00030, "Rest of First Week", col = 3, adj = 0)
> > text(3, .00015, "Rest of First Month", col = 4, adj = 0)
> > ```
> >
> > [![Points joined by lines show the daily hazard rate against age, from birth to 109 years. The first day has the highest rate, about 0.003. The rate then drops close to 0, stays there until about age 60, and climbs to about 0.002 at age 109. Colored labels name the points for the first day, the rest of the first week, and the rest of the first month.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-9-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-9-1.png "Figure 4.15: Daily hazard rates by age for US females in 2004. The colored marks are the first day, the rest of the first week, and the rest of the first month of life.")
> >
> > Figure 4.15: Daily [hazard rates](#def-hazard) by age for US females in 2004. The colored marks are the first day, the rest of the first week, and the rest of the first month of life.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # `_fig-haz-female-US.qmd` loads `survexp.us`
> > yrs <- 1:40
> > s1 <- survexp.us[5:113, "male", "2004"]
> > s2 <- survexp.us[5:113, "female", "2004"]
> >
> > age1 <- 1:109
> >
> > plot(
> >   age1[yrs], s1[yrs],
> >   type = "l", lwd = 2,
> >   xlab = "Age (years)", ylab = "Daily Hazard Rate"
> > )
> > lines(age1[yrs], s2[yrs], col = 2, lwd = 2)
> > sexes <- c("Males", "Females")
> > legend("topleft", sexes, col = 1:2, lwd = 2, bty = "n")
> > ```
> >
> > [![Two lines of the daily hazard rate against age from 1 to 40 years. Both fall from about 0.0000013 at age 1 to 0.0000003 at age 10. The line for males then climbs to about 0.0000039 at age 22, levels off until about age 30, and climbs again. The line for females climbs slowly and is about one third as high as the line for males at age 22.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-10-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-10-1.png "Figure 4.16: Daily hazard rates by age for US males and females aged 1 to 40 in 2004.")
> >
> > Figure 4.16: Daily [hazard rates](#def-hazard) by age for US males and females aged 1 to 40 in 2004.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # `_fig-haz-female-US.qmd` loads `survexp.us`
> > s1 <- survexp.us[, "female", "2004"]
> >
> > s2 <- 365.25 * s1[5:113]
> > s2 <- c(s1[1], 6 * s1[2], 21 * s1[3], 337.25 * s1[4], s2)
> > surv <- exp(-cumsum(s2))
> > age2 <- c(1 / 365.25, 7 / 365.25, 28 / 365.25, 1:110)
> > plot(age2, surv, type = "l", lwd = 2, xlab = "Age (years)", ylab = "Survival")
> > ```
> >
> > [![A survival curve against age from birth to 110 years. It stays above 0.95 until age 50, is about 0.81 at age 70 and 0.61 at age 80, and nearly reaches 0 at age 105.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-11-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-11-1.png "Figure 4.17: Survival curve for US females, computed from the 2004 hazard rates at each age.")
> >
> > Figure 4.17: [Survival curve](#def-surv-fn) for US females, computed from the 2004 [hazard rates](#def-hazard) at each age.

> **NOTE:**
>
> **Exercise 4.1** Why do the male and female hazard functions in [Figure 4.16](#fig-haz-mf) differ where they do?

> **NOTE:**
>
> **Exercise 4.2** Compare and contrast [Figure 4.17](#fig-surv-US-females) with [Figure 4.15](#fig-haz-female-US).

## 4.6 The Cumulative Hazard Function

According to [Theorem 4.8](#thm-h-logS), ${\mathbb{h}}(t) = \frac{d }{d t}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}$. Integrating both sides gives the [survival function](#def-surv-fn) from the [hazard](#def-hazard):

> **NOTE:**
>
> **Corollary 4.1 (Survival function from the cumulative hazard)**
>
> Suppose that $T$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) whose [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) all but [finitely many](https://morrison-lab.github.io/mcs/chapters/cardinality.html#def-finite-set) times. Suppose also that everyone survives past time 0, and that some people survive past time $t$:
>
> $${\mathbb{S}\mathopen{}\left(0\right)\mathclose{}} = 1, \quad {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} > 0 \tag{4.53}$$
>
> Then, by [Theorem 4.8](#thm-h-logS), the [survival function](#def-surv-fn) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of minus the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the [hazard function](#def-hazard):
>
> $${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\int_{u=0}^t {\mathbb{h}}(u) \, du\right\}\mathclose{}} \tag{4.54}$$

> **NOTE:**
>
> *Proof*. Surviving past time $t$ requires surviving past every earlier time $u$, so the [survival function](#def-surv-fn) is positive all the way from 0 to $t$:
>
> $${\mathbb{S}\mathopen{}\left(u\right)\mathclose{}} \ge {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}, \quad {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} > 0 \tag{4.55}$$
>
> The [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of ${\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}$ is therefore defined at these times. It is also [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous), because a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) has no single time with positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). According to [Theorem 4.8](#thm-h-logS), the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}$ is ${\mathbb{h}}(u)$, except at the [finitely many](https://morrison-lab.github.io/mcs/chapters/cardinality.html#def-finite-set) times where the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) isn’t [continuous](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous). Those times split the period from 0 to $t$ into stretches. On every [closed interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-closed-interval) inside a stretch, the [fundamental theorem of calculus](https://morrison-lab.github.io/mds/calculus-ftc.html#thm-ftc-part2) gives the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the [hazard](#def-hazard) as the change in $-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}$. Now let the ends of the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) approach the ends of the stretch. The change in $-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}$ approaches its change over the whole stretch, because $-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}$ is continuous. The integral approaches the integral over the whole stretch, because the pieces left out shrink to zero width. If the hazard has no [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) near an end, this [limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) defines the integral there. Adding the stretches cancels the values where they meet:
>
> $$\begin{aligned}
> \int_{u=0}^t {\mathbb{h}}(u) \, du
> &= \int_{u=0}^t \frac{d }{d u}\mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(u\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{} \, du
> \\ &\quad \text{(hazard from the survival function)}
> \\ &= \mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{} - \mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(0\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(fundamental theorem of calculus)}
> \\ &= -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(0\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(subtracting a negative)}
> \\ &= -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}
> \\ &\quad \text{(} {\mathbb{S}\mathopen{}\left(0\right)\mathclose{}} = 1 \text{)}
> \\ &= -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} + 0
> \\ &\quad \text{(} {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0 \text{)}
> \\ &= -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(add 0)}
> \end{aligned}
> \tag{4.56}$$
>
> Now solve [Equation 4.56](#eq-prf-surv-int-haz) for ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}$:
>
> $$\begin{aligned}
> -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} &= \int_{u=0}^t {\mathbb{h}}(u) \, du
> \\ &\quad \text{(swap sides)}
> \\ {\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} &= -\int_{u=0}^t {\mathbb{h}}(u) \, du
> \\ &\quad \text{(multiply by } -1 \text{)}
> \\ {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{-\int_{u=0}^t {\mathbb{h}}(u) \, du\right\}\mathclose{}}
> \\ &\quad \text{(exponentiate both sides)}
> \\ {\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{-\int_{u=0}^t {\mathbb{h}}(u) \, du\right\}\mathclose{}}
> \\ &\quad \text{(exponentiating undoes the logarithm)}
> \end{aligned}
> \tag{4.57}$$

The [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) in [Equation 4.54](#eq-surv-int-haz) is important enough to have its own name: [cumulative hazard](#def-cuhaz).

> **NOTE:**
>
> **Definition 4.7 (Cumulative hazard function, cumulative hazard)**
>
> Let $T$ be a nonnegative [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time with [hazard function](#def-hazard) ${\mathbb{h}}(t)$. The **cumulative hazard function**, also called the **cumulative hazard**, of $T$ at time $t$ is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the hazard function from 0 to $t$ [\[22\]](#ref-wiktionary_cumulative), [\[23\]](#ref-wiktionary_hazard):[^3]
>
> $${\mathbb{H}}(t) \stackrel{\text{def}}{=}\int_{u=0}^t {\mathbb{h}}(u) \, du
> \tag{4.58}$$

As shown in the [section on Nelson-Aalen estimates](../chapters/nonparametric-survival-analysis.llms.md#sec-nelson-aalen), ${\mathbb{H}}(t)$ is tractable to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), and we can then derive an estimate of the [hazard function](#def-hazard) using an approximate [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the estimated cumulative hazard.

> **NOTE:**
>
> **Example 4.18** The cumulative hazard function for the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate parameter](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$ is:
>
> $${\mathbb{H}}(t) = \mathbb{1}_{t \ge 0}\cdot {\lambda}t
> \tag{4.59}$$
>
> [Figure 4.18](#fig-cuhaz-exp) shows some examples of exponential cumulative hazard functions.

In [Figure 4.18](#fig-cuhaz-exp), each line has a [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) equal to its [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> rates <- c(0.5, 1, 1.5, 5)
> times <- seq(0, 2.5, by = 0.01)
> y_range <- c(0, 5)
> rate_symbol <- expression(lambda)
> tidyr::expand_grid(rate = rates, time = times) |>
>   dplyr::mutate(cuhaz = rate * time, rate = factor(rate)) |>
>   ggplot() +
>   aes(x = time, y = cuhaz, color = rate) +
>   geom_line() +
>   labs(x = "Time (t)", y = "Cumulative hazard, H(t)", color = rate_symbol) +
>   coord_cartesian(ylim = y_range)
> ```
>
> [![Four straight lines of the cumulative hazard H(t) against time t from 0 to 2.5, one for each rate 0.5, 1, 1.5, and 5. All start at 0, and the slope of each line equals its rate.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-12-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-12-1.png "Figure 4.18: Cumulative hazard functions {\mathbb{H}}(t) = {\lambda}t of four exponential distributions, with rates {\lambda} of 0.5, 1, 1.5, and 5.")
>
> Figure 4.18: [Cumulative hazard functions](#def-cuhaz) ${\mathbb{H}}(t) = {\lambda}t$ of four [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), with [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$ of 0.5, 1, 1.5, and 5.

## 4.7 Some Key Mathematical Relationships among Survival Concepts

#### Diagram:

$$\mathbb{f}(t)
\xleftarrow[\mathbb{S}(t){\mathbb{h}}(t)]{-S'(t)}
\mathbb{S}(t)
\xleftarrow[]{{\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t)\right\}\mathclose{}}}
{\mathbb{H}}(t)
\xleftarrow[]{\int_{u=0}^t {\mathbb{h}}(u)du}
{\mathbb{h}}(t)
\xleftarrow[]{{\operatorname{exp}\mathopen{}\left\{\eta(t)\right\}\mathclose{}}}
\eta(t)$$

$$\mathbb{f}(t)
\xrightarrow[\int_{u=t}^\infty \mathbb{f}(u)du]{\mathbb{f}(t)/{\mathbb{h}}(t)}
\mathbb{S}(t)
\xrightarrow[-\log{\mathbb{S}(t)}]{}
{\mathbb{H}}(t)
\xrightarrow[{\mathbb{H}}'(t)]{}
{\mathbb{h}}(t)
\xrightarrow[{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(t)\right\}\mathclose{}}]{}
\eta(t)$$

#### Identities:

[Table 4.1](#tbl-surv-identities) lists the relationships in these diagrams, and says where each one comes from.

> **NOTE:**
>
> | Function | Relationship | Source |
> |:---|:---|:---|
> | [Survival function](#def-surv-fn) | $\mathbb{S}(t) = 1 - \mathbb{F}(t)$ | [Expressions for the survival function](#thm-survival-expressions-1) |
> | Survival function | $\mathbb{S}(t) = {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t)\right\}\mathclose{}}$ | [Survival from the hazard](#cor-surv-int-haz) |
> | [Derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) survival | $\mathbb{S}'(t) = -\mathbb{f}(t)$ | [Derivative of the survival function](#thm-surv-deriv) |
> | [Cumulative hazard](#def-cuhaz) | ${\mathbb{H}}(t) = -{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}}$ | [Survival from the hazard](#cor-surv-int-haz), solved for ${\mathbb{H}}(t)$ |
> | Derivative of cumulative hazard | ${\mathbb{H}}'(t) = {\mathbb{h}}(t)$ | [Fundamental theorem of calculus](https://morrison-lab.github.io/mds/calculus-ftc.html#thm-ftc-at-continuity-point) |
> | Hazard | ${\mathbb{h}}(t) = \frac{\mathbb{f}(t)}{\mathbb{S}(t)}$ | [Hazard from density and survival](#thm-hazard-dens-surv) |
> | Hazard | ${\mathbb{h}}(t) = -\frac{d }{d t}{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}}$ | [Hazard from the log of survival](#thm-h-logS) |
> | Density | $\mathbb{f}(t) = {\mathbb{h}}(t) \mathbb{S}(t)$ | [Hazard from density and survival](#thm-hazard-dens-surv), solved for $\mathbb{f}(t)$ |
>
> Table 4.1: Relationships among the [survival function](#def-surv-fn), [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), [hazard function](#def-hazard), and [cumulative hazard function](#def-cuhaz) of a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) [time to event](#def-time-to-event).

## 4.8 Hazard versus risk

In discrete time, where follow-up is split into intervals, the hazard and the risk are easy to confuse, because both are probabilities of an event during follow-up. The risk is cumulative from baseline, while the [discrete-time hazard](#def-discrete-haz-risk) concerns a single interval (unlike the [continuous-time hazard](#def-hazard), which is a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), not a probability). They answer different questions [\[24, Ch. 17, Section 17.2\]](#ref-hernan2020causal):

> The risk and the hazard are different measures. The denominator of the risk—the number of individuals at baseline—is constant across times $k$ and its numerator—all events between baseline and $k$—is cumulative. That is, the risk will stay flat or increase as $k$ increases. On the other hand, the denominator of the hazard—the number of individuals alive at $k$—varies over time $t$ and its numerator includes only recent events—those during interval $k$. That is, the hazard may increase or decrease over time.

To make that comparison precise, consider an [event time](#def-time-to-event) $T$ that takes values in ${\mathopen{}\left\{1, 2, 3, \ldots\right\}\mathclose{}}$, such as the follow-up interval in which an event occurs.

> **NOTE:**
>
> **Definition 4.8 (Discrete-time risk)**
>
> Let $T$ be an [event time](#def-time-to-event) that takes values in ${\mathopen{}\left\{1, 2, 3, \ldots\right\}\mathclose{}}$. For each $k = 1, 2, \ldots$, the **discrete-time risk** by $k$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) in any [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) up to and including $k$, among everyone at baseline:
>
> $$\pi(k) \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(T \le k\right)\mathclose{}}
> \tag{4.60}$$

> **NOTE:**
>
> **Definition 4.9 (Discrete-time hazard)**
>
> For each $k$ with ${\Pr\mathopen{}\left(T \ge k\right)\mathclose{}} > 0$, so that someone is still event-free at the start of interval $k$, the **[discrete-time hazard](https://morrison-lab.github.io/pds/survival-hazard.html#def-discrete-hazard)** at $k$ is the probability of an event in interval $k$ among the people still event-free at the start of interval $k$ [\[23\]](#ref-wiktionary_hazard), [\[25\]](#ref-wiktionary_discrete-time):
>
> $${\mathbb{h}}_k \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T = k \mid T \ge k\right)\mathclose{}}} \tag{4.61}$$

> **NOTE:**
>
> **Example 4.19 (Hazard versus risk in a cohort)** Suppose 1000 people are followed for four years with no [censoring](#def-right-censor), and 100, 50, 40, and 60 of them have the event in years 1 through 4. The [hazard](#def-hazard) divides each year’s events by the number still event-free at the start of that year. The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) divides the running [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of events by the 1000 people who started. [Table 4.2](#tbl-haz-vs-risk) shows both.
>
> > **NOTE:**
> >
> > | Year $k$ | Events | Event-free at start of $k$ | ${\mathbb{h}}_k$ | Total events by $k$ | $\pi(k)$ |
> > |---:|---:|---:|---:|---:|---:|
> > | 1 | 100 | 1000 | $100/1000 = 0.100$ | 100 | $0.10$ |
> > | 2 | 50 | 900 | $50/900 \approx 0.056$ | 150 | $0.15$ |
> > | 3 | 40 | 850 | $40/850 \approx 0.047$ | 190 | $0.19$ |
> > | 4 | 60 | 810 | $60/810 \approx 0.074$ | 250 | $0.25$ |
> >
> > Table 4.2: [Hazard](#def-hazard) in each year and [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) by the end of each year, in a hypothetical cohort of 1000 people.
>
> The hazard falls and then rises, while the risk increases every year. [Figure 4.19](#fig-haz-vs-risk) plots both.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cohort_size <- 1000
> > events_by_year <- c(100, 50, 40, 60)
> > year_events <- tibble::tibble(year = 1:4, events = events_by_year) |>
> >   dplyr::mutate(
> >     total_events = cumsum(events),
> >     event_free = cohort_size - total_events + events,
> >     Hazard = events / event_free,
> >     Risk = total_events / cohort_size
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = Hazard:Risk,
> >     names_to = "measure",
> >     values_to = "value"
> >   )
> > ggplot2::ggplot(year_events) +
> >   ggplot2::aes(x = year, y = value, colour = measure, shape = measure) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(x = "Year", y = "Hazard or risk", colour = "", shape = "") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two lines over years 1 to 4. The risk rises from 0.10 to 0.25. The hazard starts at 0.10, falls to 0.047 in year 3, and rises to 0.074 in year 4.](intro-to-survival-analysis_files/figure-revealjs/haz-vs-risk-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/haz-vs-risk-plot-1.png "Figure 4.19: Hazard in each year and risk by the end of each year, in the cohort of Example 4.19.")
> >
> > Figure 4.19: [Hazard](#def-hazard) in each year and [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) by the end of each year, in the cohort of [Example 4.19](#exm-haz-vs-risk).

While anyone is still event-free, the risk can be recovered from the hazards, and [Corollary 4.2](#cor-risk-never-decreases) shows why it can never decrease.

> **NOTE:**
>
> **Theorem 4.9 (The discrete-time risk is a function of the hazards)**
>
> Suppose that the [event time](#def-time-to-event) $T$ takes values in the [positive integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers), and that some people are still event-free at the start of interval $k$, ${\Pr\mathopen{}\left(T \ge k\right)\mathclose{}} > 0$. Then the [risk](#def-discrete-risk) $\pi(k)$ by $k$ is one minus the product of the terms $1 - {\mathbb{h}}_j$ for $j$ up to $k$, where ${\mathbb{h}}_j$ is the [discrete-time hazard](#def-discrete-haz-risk) at $j$:
>
> $$\pi(k) = 1 - \prod_{j=1}^{k} \mathopen{}\left(1 - {\mathbb{h}}_j\right)\mathclose{} \tag{4.62}$$

> **NOTE:**
>
> *Proof*. First, we check that each [discrete-time hazard](#def-discrete-haz-risk) ${\mathbb{h}}_j$ with $j \le k$ is defined. Whenever $T \ge k$, also $T \ge j$. According to the [subset property](https://morrison-lab.github.io/pds/probability-basics.html#thm-prob-subset), ${\Pr\mathopen{}\left(T \ge k\right)\mathclose{}}$ equals ${\Pr\mathopen{}\left(T \ge k,\ T \ge j\right)\mathclose{}}$. ${\Pr\mathopen{}\left(T \ge j\right)\mathclose{}}$ is at least that positive value, so conditioning on $T \ge j$ is allowed.
>
> Next, we express the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(T > j\right)\mathclose{}}$ in terms of ${\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}}$. $T$ takes [integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers) values, so $T > j - 1$ and $T \ge j$ are the same [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event). The next display uses the [definition of](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) a [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob):
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T > j\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T > j,\ T > j - 1\right)\mathclose{}}
> \\ &\quad \text{(} T > j \text{ implies } T > j - 1\text{)}
> \\ &= {{\Pr\mathopen{}\left(T > j \mid T > j - 1\right)\mathclose{}}} {\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= {{\Pr\mathopen{}\left(T > j \mid T \ge j\right)\mathclose{}}} {\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}}
> \\ &\quad \text{(the same event)}
> \\ &= \mathopen{}\left(1 - {{\Pr\mathopen{}\left(T \le j \mid T \ge j\right)\mathclose{}}}\right)\mathclose{} {\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(complement rule)}
> \\ &= \mathopen{}\left(1 - {{\Pr\mathopen{}\left(T = j \mid T \ge j\right)\mathclose{}}}\right)\mathclose{} {\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(of the values from } j \text{ on, only } j \text{ is at most } j\text{)}
> \\ &= \mathopen{}\left(1 - {\mathbb{h}}_j\right)\mathclose{} {\Pr\mathopen{}\left(T > j - 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(definition of the discrete-time hazard)}
> \end{aligned}
> \tag{4.63}$$
>
> Finally, we use [Equation 4.63](#eq-surv-recursion-haz) for $j = k$, then for $j = k - 1$, and so on down to $j = 1$:
>
> $$\begin{aligned}
> \pi(k)
> &= {\Pr\mathopen{}\left(T \le k\right)\mathclose{}}
> \\ &\quad \text{(definition of the risk)}
> \\ &= 1 - {\Pr\mathopen{}\left(T > k\right)\mathclose{}}
> \\ &\quad \text{(complement rule)}
> \\ &= 1 - \mathopen{}\left[\prod_{j=1}^{k} \mathopen{}\left(1 - {\mathbb{h}}_j\right)\mathclose{}\right]\mathclose{} {\Pr\mathopen{}\left(T > 0\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(use the recursion } k \text{ times)}
> \\ &= 1 - \prod_{j=1}^{k} \mathopen{}\left(1 - {\mathbb{h}}_j\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(} T \text{ is at least 1, so } {\Pr\mathopen{}\left(T > 0\right)\mathclose{}} = 1\text{)}
> \end{aligned}
> \tag{4.64}$$

> **NOTE:**
>
> **Corollary 4.2 (The risk never decreases over time)**
>
> Suppose that the [event time](#def-time-to-event) $T$ takes values in the [positive integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers), and that some people are still event-free at the start of interval $k$, ${\Pr\mathopen{}\left(T \ge k\right)\mathclose{}} > 0$, where $k$ is at least 2, so that $\pi(k - 1)$ is defined. Then the [risk](#def-discrete-risk) $\pi(k)$ by $k$ is at least the risk $\pi(k - 1)$ by $k - 1$:
>
> $$\pi(k) \ge \pi(k - 1) \tag{4.65}$$

> **NOTE:**
>
> *Proof*. We use [Equation 4.63](#eq-surv-recursion-haz) with $j = k$:
>
> $$\begin{aligned}
> 1 - \pi(k)
> &= {\Pr\mathopen{}\left(T > k\right)\mathclose{}}
> \\ &\quad \text{(complement rule)}
> \\ &= \mathopen{}\left(1 - {\mathbb{h}}_k\right)\mathclose{} {\Pr\mathopen{}\left(T > k - 1\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(the recursion at } j = k\text{)}
> \\ &\le {\Pr\mathopen{}\left(T > k - 1\right)\mathclose{}}
> \\ &\quad \text{(} 1 - {\mathbb{h}}_k \text{ is at most 1)}
> \\ &= 1 - \pi(k - 1)
> \\ &\quad \text{(complement rule)}
> \end{aligned}
> \tag{4.66}$$
>
> The [discrete-time hazard](#def-discrete-haz-risk) ${\mathbb{h}}_k$ is [never negative](https://morrison-lab.github.io/pds/survival-hazard.html#cor-discrete-hazard-unit-interval), so $1 - {\mathbb{h}}_k$ is at most 1. [Equation 4.66](#eq-prf-risk-never-decreases) says that $1 - \pi(k)$ is at most $1 - \pi(k - 1)$, so $\pi(k)$ is at least $\pi(k - 1)$.

> **NOTE:**
>
> **Example 4.20 (Recovering the risk from the hazards)**
>
> In the cohort of [Example 4.19](#exm-haz-vs-risk), the [hazards](#def-discrete-haz-risk) in years 1 to 4 are $\frac{100}{1000}$, $\frac{50}{900}$, $\frac{40}{850}$, and $\frac{60}{810}$. [Theorem 4.9](#thm-risk-from-haz) gives the four-year [risk](#def-discrete-risk):
>
> $$\begin{aligned}
> \pi(4)
> &= 1 - \mathopen{}\left(1 - \frac{100}{1000}\right)\mathclose{} \mathopen{}\left(1 - \frac{50}{900}\right)\mathclose{} \mathopen{}\left(1 - \frac{40}{850}\right)\mathclose{} \mathopen{}\left(1 - \frac{60}{810}\right)\mathclose{}
> \\ &\quad \text{(substitute the hazards)}
> \\ &= 1 - \frac{900}{1000} \cdot \frac{850}{900} \cdot \frac{810}{850} \cdot \frac{750}{810}
> \\ &\quad \text{(subtract each hazard from 1)}
> \\ &= 1 - \frac{750}{1000}
> \\ &\quad \text{(divide top and bottom by 900, 850, and 810)}
> \\ &= 0.25
> \\ &\quad \text{(do the arithmetic)}
> \end{aligned}
> \tag{4.67}$$
>
> This risk matches the 250 [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) among 1000 people in [Table 4.2](#tbl-haz-vs-risk). The hazard goes down in years 2 and 3, and the risk still increases every year, as [Corollary 4.2](#cor-risk-never-decreases) allows.

> **NOTE:**
>
> **Definition 4.10 (Conditional survival probability at an event time)**
>
> The **conditional survival probability** $\kappa_i$ at event time $t_i$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) that a person’s event time $T$ is later than $t_i$, given that it is not earlier than $t_i$:
>
> $$\kappa_i \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T > t_i \mid T \ge t_i\right)\mathclose{}}} \tag{4.68}$$

> **NOTE:**
>
> **Theorem 4.10 (Conditional survival is the complement of the discrete-time hazard)** Suppose that the [event time](#def-time-to-event) $T$ is a [discrete random variable](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv), and that some people are still event-free just before its possible value $t_i$, ${\Pr\mathopen{}\left(T \ge t_i\right)\mathclose{}} > 0$. Then the [conditional survival probability](#def-kappa) $\kappa_i$ at $t_i$ is 1 minus the [discrete-time hazard](#def-discrete-haz-risk) ${\mathbb{h}}_i$ at $t_i$:
>
> $$\kappa_i = 1 - {\mathbb{h}}_i \tag{4.69}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \kappa_i
> &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(T > t_i \mid T \ge t_i\right)\mathclose{}}}
> \\ &\quad \text{(definition of the conditional survival probability)}
> \\ &= 1 - {{\Pr\mathopen{}\left(T \le t_i \mid T \ge t_i\right)\mathclose{}}}
> \\ &\quad \text{(complement rule)}
> \\ &= 1 - {{\Pr\mathopen{}\left(T = t_i \mid T \ge t_i\right)\mathclose{}}}
> \\ &\quad \text{(of the times from } t_i \text{ on, only } t_i \text{ is at most } t_i\text{)}
> \\ &\stackrel{\text{def}}{=}1 - {\mathbb{h}}_i
> \\ &\quad \text{(definition of the discrete-time hazard)}
> \end{aligned}
> \tag{4.70}$$

> **NOTE:**
>
> **Example 4.21 (Surviving year 2 in the cohort of 1000 people)**
>
> In [Table 4.2](#tbl-haz-vs-risk), 900 people are event-free at the start of year 2, and 50 of them have the [event](#def-time-to-event) during that year. The [discrete-time hazard](#def-discrete-haz-risk) in year 2 is therefore ${\mathbb{h}}_2 = 50/900$. [Theorem 4.10](#thm-kappa-complement) gives the [conditional survival probability](#def-kappa):
>
> $$\begin{aligned}
> \kappa_2
> &= 1 - {\mathbb{h}}_2
> && \text{(complement of the hazard)}
> \\
> &= 1 - \frac{50}{900}
> && \text{(substitute)}
> \\
> &= \frac{850}{900}
> && \text{(subtract)}
> \\
> &\approx 0.944
> && \text{(divide)}
> \end{aligned}
> \tag{4.71}$$
>
> The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator), 850, is the number of people who are still event-free at the start of year 3 in [Table 4.2](#tbl-haz-vs-risk).

## 4.9 Likelihood with censoring

> **NOTE:**
>
> **Proposition 4.3 (The log-likelihood of an exactly observed event time is the log of its hazard minus its cumulative hazard)**
>
> Suppose that we [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization) the [event time](#def-time-to-event) $T$ exactly, as $T = t$. Suppose also that the conditions of [Corollary 4.1](#cor-surv-int-haz) hold, and that the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}_T(t)$ is positive. Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of this [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [hazard](#def-hazard) at $t$, minus the [cumulative hazard](#def-cuhaz) at $t$:
>
> $$\ell(t) = {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(t)\right\}\mathclose{}} - {\mathbb{H}}_T(t)
> \tag{4.72}$$

> **NOTE:**
>
> *Proof*. The [likelihood of one observation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-obs) of a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) is its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), and [Theorem 4.6](#thm-hazard-dens-surv) gives the density as the [hazard](#def-hazard) times the [survival function](#def-surv-fn):
>
> $$\begin{aligned}
> \mathcal{L}(t)
> &= \mathbb{f}_T(t)
> && \text{(likelihood of an exact time)}
> \\
> &= {\mathbb{h}}_T(t)\, \mathbb{S}_T(t)
> && \text{(density as hazard times survival)}
> \end{aligned}
> \tag{4.73}$$
>
> Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log):
>
> $$\begin{aligned}
> \ell(t)
> &= {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(t)\, \mathbb{S}_T(t)\right\}\mathclose{}}
> && \text{(log of the likelihood)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(t)\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(t)\right\}\mathclose{}}
> && \text{(log of a product)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(t)\right\}\mathclose{}} - {\mathbb{H}}_T(t)
> && \text{(log-survival is minus } {\mathbb{H}}_T \text{)}
> \end{aligned}
> \tag{4.74}$$
>
> The last step uses [Corollary 4.1](#cor-surv-int-haz).

> **NOTE:**
>
> **Proposition 4.4 (An event time known only to be later than** $y$ contributes minus the cumulative hazard at $y$) Suppose that the [event time](#def-time-to-event) $T$ is [censored](#def-right-censor), so that we know only that $T > y$. Suppose also that the conditions of [Corollary 4.1](#cor-surv-int-haz) hold at time $y$. Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of this [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is minus the [cumulative hazard](#def-cuhaz) at $y$:
>
> $$\ell(y) = -{\mathbb{H}}_T(y)
> \tag{4.75}$$

> **NOTE:**
>
> *Proof*. The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of what we [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization):
>
> $$\begin{aligned}
> \mathcal{L}(y)
> &= {\Pr\mathopen{}\left(T > y\right)\mathclose{}}
> && \text{(probability of the observation)}
> \\
> &= \mathbb{S}_T(y)
> && \text{(definition of the survival function)}
> \end{aligned}
> \tag{4.76}$$
>
> Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log):
>
> $$\begin{aligned}
> \ell(y)
> &= {\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(y)\right\}\mathclose{}}
> && \text{(log of the likelihood)}
> \\
> &= -{\mathbb{H}}_T(y)
> && \text{(log-survival is minus } {\mathbb{H}}_T \text{)}
> \end{aligned}
> \tag{4.77}$$
>
> The last step uses [Corollary 4.1](#cor-surv-int-haz).

> **NOTE:**
>
> **Example 4.22 (An event at 3 years, and 3 years without the event)**
>
> Suppose that $T$ has a constant [hazard](#def-hazard) of 0.2 per year, so that its [cumulative hazard](#def-cuhaz) at 3 years is ${\mathbb{H}}_T(3) = 0.6$.
>
> - **If the event happens at 3 years:** [Proposition 4.3](#prp-loglik-exact-time) gives the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) ${\operatorname{log}\mathopen{}\left\{0.2\right\}\mathclose{}} - 0.6 \approx -2.21$.
> - **If we know only that the event happens later than 3 years:** [Proposition 4.4](#prp-loglik-censored-time) gives the log-likelihood $-0.6$.

These [likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) leave out how the [censoring](#def-right-censor) happens. We also [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization) whether each time was censored.

> **NOTE:**
>
> **Lemma 4.3 (The likelihood of a follow-up time and its event indicator has one factor for an event and one for censoring)**
>
> Let $C$ be the time at which [censoring](#def-right-censor) would [occur](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) if the event did not occur first. Suppose that $T$ and $C$ are [continuous random variables](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv). We [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization) the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time $Y\stackrel{\text{def}}{=}{\min\mathopen{}\left(T, C\right)\mathclose{}}$ and the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $D \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(T \le C\right)\mathclose{}}$ that the event was observed. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of $(Y, D) = (y, d)$ is:
>
> $$\mathcal{L}(y, d) = \mathopen{}\left[{\mathbb{p}\mathopen{}\left(T = y, C > y\right)\mathclose{}}\right]\mathclose{}^d \cdot\mathopen{}\left[{\mathbb{p}\mathopen{}\left(T > y, C = y\right)\mathclose{}}\right]\mathclose{}^{1 - d}
> \tag{4.78}$$
>
> Here ${\mathbb{p}\mathopen{}\left(T = y, C > y\right)\mathclose{}}$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of $T$ at $y$ among people whose [censoring](#def-right-censor) time is later than $y$ ($C > y$), and ${\mathbb{p}\mathopen{}\left(T > y, C = y\right)\mathclose{}}$ is the density of $C$ at $y$ among people whose [event time](#def-time-to-event) is later than $y$ ($T > y$).

> **NOTE:**
>
> *Proof*. **If** $d = 1$: then $T \le C$, so $T = y$ and $C \ge y$. Since $C$ is [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), $C = y$ has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0, and the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is ${\mathbb{p}\mathopen{}\left(T = y, C > y\right)\mathclose{}}$. This value is [Equation 4.78](#eq-lik-followup-and-status) with $d = 1$, because the second factor has the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) 0.
>
> **If** $d = 0$: then $T > C$, so $C = y$ and $T > y$. The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is ${\mathbb{p}\mathopen{}\left(T > y, C = y\right)\mathclose{}}$. This value is [Equation 4.78](#eq-lik-followup-and-status) with $d = 0$, because the first factor has the power 0.

> **NOTE:**
>
> **Definition 4.11 (Non-informative censoring)**
>
> Let $T$ be a participant’s event time, and let $C$ be their [censoring](#def-right-censor) time. Let $\theta_T$ be the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) of the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $T$, and let $\theta_C$ be the parameters of the distribution of $C$. **Non-informative censoring** is censoring for which both of these conditions hold [\[6, Ch. 3\]](#ref-klein2003survival):
>
> 1.  $T$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), $T \perp\!\!\!\perp C$, so that ${\Pr\mathopen{}\left(T > t, C > c\right)\mathclose{}} = \mathbb{S}_T(t)\,\mathbb{S}_C(c)$ [for all](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) $t, c \ge 0$, where $\mathbb{S}_T$ and $\mathbb{S}_C$ are the [survival functions](#def-surv-fn) of $T$ and $C$.
> 2.  $\theta_T$ and $\theta_C$ share no parameters, so that the distribution of $C$ tells us nothing about $\theta_T$.

Terminology varies across textbooks: some authors call condition 1 *independent censoring* and reserve *non-informative censoring* for condition 2 [\[5, Ch. 1\]](#ref-kleinbaum2012survival). In this chapter, “non-informative censoring” means both conditions together, since the likelihood factorization in this section uses both.

> **NOTE:**
>
> **Example 4.23 (Administrative censoring)**
>
> Show R code
>
> ``` downlit
> rate_event <- 0.2
> time_followup <- 3
> censor_first <- 2
> censor_last <- 4
> factor_event <- exp(-rate_event * time_followup)
> factor_censor <- 1 / (censor_last - censor_first)
> lik_censored <- factor_event * factor_censor
> stopifnot(factor_censor == dunif(time_followup, censor_first, censor_last))
> round(lik_censored, 3)
> #> [1] 0.274
> ```
>
> A trial enrolls patients at a steady [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) over two years, and it ends four years after the first enrollment. A patient’s [censoring](#def-right-censor) time $C$ is the time from their enrollment to the end of the trial, so $C$ has a [uniform distribution](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) between 2 and 4 years.
>
> [Censoring is non-informative](#def-noninformative-censoring) here, because both conditions hold:
>
> - The recruitment calendar sets the enrollment dates, not the patients’ health, so $T \perp\!\!\!\perp C$.
> - The numbers 2 and 4 come from the calendar, and they are unrelated to the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) of the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $T$.
>
> Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with ${\lambda}$ [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per year. One patient enrolled 3 years before the end of the trial, and they have had no event when it ends. So their [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time is $y= 3$ and their event [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is $d = 0$. The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-obs) of this patient’s $(y, d)$ is:
>
> $$\begin{aligned}
> \mathcal{L}(3, 0)
> &= {\mathopen{}\left[{\mathbb{p}\mathopen{}\left(T = 3, C > 3\right)\mathclose{}}\right]\mathclose{}}^0 \cdot{\mathopen{}\left[{\mathbb{p}\mathopen{}\left(T > 3, C = 3\right)\mathclose{}}\right]\mathclose{}}^1
> \\ &\quad \text{(one factor for an event, one for censoring)}
> \\
> &= {\mathbb{p}\mathopen{}\left(T > 3, C = 3\right)\mathclose{}}
> \\ &\quad \text{(powers of 0 and 1)}
> \\
> &= {\Pr\mathopen{}\left(T > 3\right)\mathclose{}} \cdot\mathbb{f}_C(3)
> \\ &\quad \text{(independence of } T \text{ and } C \text{)}
> \\
> &= \mathbb{S}_T(3) \cdot\mathbb{f}_C(3)
> \\ &\quad \text{(definition of the survival function)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-3 {\lambda}\right\}\mathclose{}} \cdot\frac{1}{4 - 2}
> \\ &\quad \text{(exponential survival function, uniform density)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-3 {\lambda}\right\}\mathclose{}} \cdot\frac{1}{2}
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{4.79}$$
>
> At ${\lambda}= 0.2$ per year, the first factor is about 0.549, and the likelihood is about 0.274.
>
> The second factor, $\mathbb{f}_C(3) = 1/2$, does not involve ${\lambda}$. So it does not affect which value of ${\lambda}$ [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the likelihood.

> **NOTE:**
>
> **Example 4.24 (Informative censoring (counterexample))**
>
> Suppose that a study has two kinds of patients, in equal numbers:
>
> - Frail patients have $T = 1$ year. They become too sick to attend visits, and they drop out at $C = 0.5$ years.
> - Healthier patients have $T = 5$ years. They stay in the study until it ends, at $C = 10$ years.
>
> Then ${{\Pr\mathopen{}\left(C = 0.5 \mid T = 1\right)\mathclose{}}} = 1$, but ${{\Pr\mathopen{}\left(C = 0.5 \mid T = 5\right)\mathclose{}}} = 0$. So $T$ and $C$ are not [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), and [censoring is informative](#def-noninformative-censoring).
>
> Nobody has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in the first half-year, and half of the patients have $T = 5$ years, so the true [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of surviving past 2 years is:
>
> $$\begin{aligned}
> \mathbb{S}_T(2)
> &= {\Pr\mathopen{}\left(T > 2\right)\mathclose{}}
> \\ &\quad \text{(definition of the survival function)}
> \\
> &= {\Pr\mathopen{}\left(T > 0.5\right)\mathclose{}} \cdot{{\Pr\mathopen{}\left(T > 2 \mid T > 0.5\right)\mathclose{}}}
> \\ &\quad \text{(surviving 2 years requires surviving half a year)}
> \\
> &= 1 \cdot\frac{1}{2}
> \\ &\quad \text{(half of the patients have } T = 5 \text{)}
> \\
> &= \frac{1}{2}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{4.80}$$
>
> After the frail patients drop out, we follow only the healthier patients. If we assumed that $T$ and $C$ were independent, we would use the patients who are still [under observation](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) to stand for everyone:
>
> $$\begin{aligned}
> &{\Pr\mathopen{}\left(T > 0.5\right)\mathclose{}} \cdot{{\Pr\mathopen{}\left(T > 2 \mid T > 0.5, C > 0.5\right)\mathclose{}}}
> \\
> &= 1 \cdot 1
> \\ &\quad \text{(all of these patients have } T = 5 \text{)}
> \\
> &= 1
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{4.81}$$
>
> This answer is twice the true value in [Equation 4.80](#eq-informative-censoring-truth).

The [Kaplan-Meier estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), the [log-rank test](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test), and the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) all need $T$ and $C$ to be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) for valid inference from [right-censored](#def-right-censor) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[5, p. 43\]](#ref-kleinbaum2012survival). The two times have to be independent within each group or [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) that the analysis compares, but not in all the groups combined [\[5, pp. 38–41\]](#ref-kleinbaum2012survival).

> **NOTE:**
>
> **Theorem 4.11 (The likelihood is an event-time factor times a censoring-time factor if censoring is non-informative)** Suppose that the conditions of [Lemma 4.3](#lem-lik-followup-and-status) hold, and that [censoring is non-informative](#def-noninformative-censoring). Let $\mathbb{f}_T$ and $\mathbb{f}_C$ be the [densities](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of $T$ and $C$, and let $\mathbb{S}_T$ and $\mathbb{S}_C$ be their [survival functions](#def-surv-fn). Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of $(Y, D) = (y, d)$ has one factor for the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $T$ and one for that of $C$:
>
> $$\mathcal{L}(y, d)
> = \mathopen{}\left[\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right]\mathclose{}
> \cdot\mathopen{}\left[\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right]\mathclose{}
> \tag{4.82}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \mathcal{L}(y, d)
> &= \mathopen{}\left[{\mathbb{p}\mathopen{}\left(T = y, C > y\right)\mathclose{}}\right]\mathclose{}^d \cdot\mathopen{}\left[{\mathbb{p}\mathopen{}\left(T > y, C = y\right)\mathclose{}}\right]\mathclose{}^{1-d}
> \\
> &\quad \text{(likelihood of } Y\text{ and } D \text{)}
> \\
> &= \mathopen{}\left[\mathbb{f}_T(y)\, {\Pr\mathopen{}\left(C > y\right)\mathclose{}}\right]\mathclose{}^d \cdot\mathopen{}\left[{\Pr\mathopen{}\left(T > y\right)\mathclose{}}\, \mathbb{f}_C(y)\right]\mathclose{}^{1-d}
> \\
> &\quad \text{(} T \text{ and } C \text{ are independent)}
> \\
> &= \mathopen{}\left[\mathbb{f}_T(y)\, \mathbb{S}_C(y)\right]\mathclose{}^d \cdot\mathopen{}\left[\mathbb{S}_T(y)\, \mathbb{f}_C(y)\right]\mathclose{}^{1-d}
> \\
> &\quad \text{(definition of the survival functions)}
> \\
> &= \mathbb{f}_T(y)^d\, \mathbb{S}_C(y)^d \cdot\mathbb{S}_T(y)^{1-d}\, \mathbb{f}_C(y)^{1-d}
> \\
> &\quad \text{(power of a product)}
> \\
> &= \mathopen{}\left[\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right]\mathclose{} \cdot\mathopen{}\left[\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right]\mathclose{}
> \\
> &\quad \text{(group the factors by variable)}
> \end{aligned}
> \tag{4.83}$$

> **NOTE:**
>
> **Example 4.25 (The likelihood of 3 years of follow-up when both hazards are constant)**
>
> Suppose that $T$ has a constant [hazard](#def-hazard) ${\lambda}$ per year, that $C$ has a constant hazard of 0.1 per year, and that [censoring is non-informative](#def-noninformative-censoring). The [survival functions](#def-surv-fn) at 3 years are $\mathbb{S}_T(3) = {\operatorname{exp}\mathopen{}\left\{-3{\lambda}\right\}\mathclose{}}$ and $\mathbb{S}_C(3) = {\operatorname{exp}\mathopen{}\left\{-0.3\right\}\mathclose{}}$. Each [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is the hazard times the survival function.
>
> - **If the event was observed at 3 years:** [Theorem 4.11](#thm-lik-noninformative-censoring) gives $\mathcal{L}(3, 1) = \mathopen{}\left[{\lambda}\, {\operatorname{exp}\mathopen{}\left\{-3{\lambda}\right\}\mathclose{}}\right]\mathclose{} \cdot{\operatorname{exp}\mathopen{}\left\{-0.3\right\}\mathclose{}}$.
> - **If the event was not observed by 3 years:** it gives $\mathcal{L}(3, 0) = {\operatorname{exp}\mathopen{}\left\{-3{\lambda}\right\}\mathclose{}} \cdot\mathopen{}\left[0.1 \cdot{\operatorname{exp}\mathopen{}\left\{-0.3\right\}\mathclose{}}\right]\mathclose{}$.
>
> The last factor does not involve ${\lambda}$ in either case.

> **NOTE:**
>
> **Corollary 4.3 (Under non-informative censoring, the score function for the event time’s parameters does not involve the censoring distribution)** Suppose that the conditions of [Theorem 4.11](#thm-lik-noninformative-censoring) hold, and that $\mathcal{L}(y, d)$ is positive. Let $\theta_T$ be the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) of the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $T$. Then the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for $\theta_T$ is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the first factor in [Theorem 4.11](#thm-lik-noninformative-censoring):
>
> $$\frac{\partial}{\partial \theta_T} \ell(y, d)
> = \frac{\partial}{\partial \theta_T} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}}
> \tag{4.84}$$

> **NOTE:**
>
> *Proof*. Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [Equation 4.82](#eq-lik-noninformative-censoring):
>
> $$\begin{aligned}
> \ell(y, d)
> &= {\operatorname{log}\mathopen{}\left\{\mathopen{}\left[\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right]\mathclose{} \cdot\mathopen{}\left[\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right]\mathclose{}\right\}\mathclose{}}
> \\
> &\quad \text{(log of the likelihood)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right\}\mathclose{}}
> \\
> &\quad \text{(log of a product)}
> \end{aligned}
> \tag{4.85}$$
>
> Let $\theta_C$ be the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) of the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $C$, and let $\theta\stackrel{\text{def}}{=}(\theta_T, \theta_C)$ hold all the parameters. The [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for $\theta$ is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \theta} \ell(y, d)
> &= \frac{\partial}{\partial \theta} \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right\}\mathclose{}}\right]\mathclose{}
> \\
> &\quad \text{(substitute the log-likelihood)}
> \\
> &= \frac{\partial}{\partial \theta} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}} + \frac{\partial}{\partial \theta} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right\}\mathclose{}}
> \\
> &\quad \text{(derivative of a sum)}
> \end{aligned}
> \tag{4.86}$$
>
> Now [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) in $\theta_T$ alone. By the second condition in [Definition 4.11](#def-noninformative-censoring), the last term does not involve $\theta_T$, so its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is 0:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \theta_T} \ell(y, d)
> &= \frac{\partial}{\partial \theta_T} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}} + \frac{\partial}{\partial \theta_T} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_C(y)^{1-d} \cdot\mathbb{S}_C(y)^{d}\right\}\mathclose{}}
> \\
> &\quad \text{(derivative of a sum)}
> \\
> &= \frac{\partial}{\partial \theta_T} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}} + 0
> \\
> &\quad \text{(the last term does not involve } \theta_T \text{)}
> \\
> &= \frac{\partial}{\partial \theta_T} {\operatorname{log}\mathopen{}\left\{\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}\right\}\mathclose{}}
> \\
> &\quad \text{(add 0)}
> \end{aligned}
> \tag{4.87}$$

> **NOTE:**
>
> **Example 4.26 (The score function of a constant hazard after an event at 3 years)**
>
> In [Example 4.25](#exm-lik-constant-hazards), the first factor of $\mathcal{L}(3, 1)$ is ${\lambda}\, {\operatorname{exp}\mathopen{}\left\{-3{\lambda}\right\}\mathclose{}}$. According to [Corollary 4.3](#cor-score-noninformative-censoring), its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is all we need for the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for ${\lambda}$:
>
> $$\begin{aligned}
> \frac{\partial}{\partial {\lambda}} \ell(3, 1)
> &= \frac{\partial}{\partial {\lambda}} {\operatorname{log}\mathopen{}\left\{{\lambda}\, {\operatorname{exp}\mathopen{}\left\{-3{\lambda}\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(first factor only)}
> \\
> &= \frac{\partial}{\partial {\lambda}} \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - 3{\lambda}\right]\mathclose{}
> && \text{(log of a product)}
> \\
> &= \frac{1}{{\lambda}} - 3
> && \text{(take each derivative)}
> \end{aligned}
> \tag{4.88}$$
>
> The [hazard](#def-hazard) of $C$, 0.1 per year, does not appear.

The second factor in [Theorem 4.11](#thm-lik-noninformative-censoring) multiplies the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) by the same number for every $\theta_T$. So the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\theta_T$ does not depend on the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\theta_C$ of the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $C$, and we can ignore that distribution when we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\theta_T$.

> **NOTE:**
>
> **Proposition 4.5 (The event time’s factor of the likelihood is its survival function, times its hazard if the event was observed)**
>
> Let $\mathcal{L}_T(y, d) \stackrel{\text{def}}{=}\mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the first factor in [Theorem 4.11](#thm-lik-noninformative-censoring), and suppose that $\mathbb{S}_T(y)$ is positive. Then this factor is the [survival function](#def-surv-fn) at $y$, times the [hazard](#def-hazard) at $y$ to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) $d$:
>
> $$\mathcal{L}_T(y, d) = \mathbb{S}_T(y) \cdot{\mathbb{h}}_T(y)^d
> \tag{4.89}$$

> **NOTE:**
>
> *Proof*. [Theorem 4.6](#thm-hazard-dens-surv) gives the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) as $\mathbb{f}_T(y) = {\mathbb{h}}_T(y)\, \mathbb{S}_T(y)$:
>
> $$\begin{aligned}
> \mathcal{L}_T(y, d)
> &= \mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}
> && \text{(definition of } \mathcal{L}_T \text{)}
> \\
> &= \mathopen{}\left[{\mathbb{h}}_T(y)\, \mathbb{S}_T(y)\right]\mathclose{}^d \cdot\mathbb{S}_T(y)^{1-d}
> && \text{(hazard times survival)}
> \\
> &= {\mathbb{h}}_T(y)^d \cdot\mathbb{S}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}
> && \text{(power of a product)}
> \\
> &= {\mathbb{h}}_T(y)^d \cdot\mathbb{S}_T(y)
> && \text{(add the exponents)}
> \\
> &= \mathbb{S}_T(y) \cdot{\mathbb{h}}_T(y)^d
> && \text{(reorder the factors)}
> \end{aligned}
> \tag{4.90}$$

> **NOTE:**
>
> **Corollary 4.4 (The log of the event time’s factor is minus the cumulative hazard, plus the log of the hazard if the event was observed)** Suppose that the conditions of [Proposition 4.5](#prp-lik-hazard-survival) and [Corollary 4.1](#cor-surv-int-haz) hold at time $y$, and that ${\mathbb{h}}_T(y)$ is positive. Then the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the factor $\mathcal{L}_T(y, d)$ in [Proposition 4.5](#prp-lik-hazard-survival) is minus the [cumulative hazard](#def-cuhaz) at $y$, plus $d$ times the logarithm of the [hazard](#def-hazard) at $y$:
>
> $$\ell_T(y, d) = -{\mathbb{H}}_T(y) + d \cdot{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(y)\right\}\mathclose{}}
> \tag{4.91}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \ell_T(y, d)
> &= {\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(y) \cdot{\mathbb{h}}_T(y)^d\right\}\mathclose{}}
> && \text{(log of the factor)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(y)\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(y)^d\right\}\mathclose{}}
> && \text{(log of a product)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(y)\right\}\mathclose{}} + d \cdot{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(y)\right\}\mathclose{}}
> && \text{(log of a power)}
> \\
> &= -{\mathbb{H}}_T(y) + d \cdot{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}_T(y)\right\}\mathclose{}}
> && \text{(log-survival is minus } {\mathbb{H}}_T \text{)}
> \end{aligned}
> \tag{4.92}$$
>
> The last step uses [Corollary 4.1](#cor-surv-int-haz).

> **NOTE:**
>
> **Example 4.27 (Log-likelihoods of a constant hazard after 3 years of follow-up)** Suppose that $T$ has a constant [hazard](#def-hazard) ${\lambda}$ per year, so that ${\mathbb{H}}_T(y) = {\lambda}y$. After 3 years of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), [Corollary 4.4](#cor-loglik-hazard-cuhaz) gives:
>
> - **If the event was observed:** $d = 1$ and $\ell_T(3, 1) = -3{\lambda}+ {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}}$.
> - **If the event was not observed:** $d = 0$ and $\ell_T(3, 0) = -3{\lambda}$.
>
> [Figure 4.20](#fig-loglik-hazard-cuhaz) shows both as [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of ${\lambda}$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rate_grid <- seq(0.02, 1.5, by = 0.01)
> > followup_years <- 3
> > loglik_event <- log(rate_grid) - followup_years * rate_grid
> > loglik_censored <- -followup_years * rate_grid
> > curve_labels <- c("Event observed", "Censored")
> > n_rates <- length(rate_grid)
> > curve_column <- rep(curve_labels, each = n_rates)
> > loglik_column <- c(loglik_event, loglik_censored)
> > rate_column <- rep(rate_grid, times = 2)
> > tibble::tibble(
> >   rate = rate_column,
> >   loglik = loglik_column,
> >   status = curve_column
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = rate, y = loglik, color = status, linetype = status) +
> >   ggplot2::geom_line(linewidth = 0.9) +
> >   ggplot2::labs(
> >     x = "Hazard (per year)",
> >     y = "Log-likelihood",
> >     color = "",
> >     linetype = ""
> >   )
> > ```
> >
> > [![Two curves of log-likelihood against the hazard, from 0.02 to 1.5 per year. The curve for an observed event rises steeply to a peak at one third, then falls slowly. The curve for a censored time is a straight line that falls from 0.](intro-to-survival-analysis_files/figure-revealjs/loglik-hazard-cuhaz-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/loglik-hazard-cuhaz-plot-1.png "Figure 4.20: Log-likelihood of a constant hazard from one person’s 3 years of follow-up, if the event was observed at 3 years and if the time was censored at 3 years ")
> >
> > Figure 4.20: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of a constant [hazard](#def-hazard) from one person’s 3 years of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), if the event was observed at 3 years and if the time was [censored](#def-right-censor) at 3 years
>
> An observed event is most likely when ${\lambda}$ is one per 3 years. The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of three years without the event is higher at a lower [hazard](#def-hazard).

# 5 Parametric Models for Time-to-Event Outcomes

## 5.1 Exponential Distribution

### 5.1.1 Properties of the exponential distribution

- The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) is the base distribution for survival analysis.
- The distribution has a constant [hazard](#def-hazard), equal to its [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate): ${\mathbb{h}}(t) = {\lambda}$
- The [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) survival time is ${{\lambda}^{-1}}$

#### Mathematical details of exponential distribution

Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. For $t \ge 0$:

- The [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is $\mathbb{f}(t) = {\lambda}\text{e}^{-{\lambda}t}$ ([Example 4.1](#exm-exp-pdf)).
- The [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) is ${\mathbb{F}\mathopen{}\left(t\right)\mathclose{}} = 1 - \text{e}^{-{\lambda}t}$.
- The [survival function](#def-surv-fn) is ${\mathbb{S}\mathopen{}\left(t\right)\mathclose{}} = \text{e}^{-{\lambda}t}$ ([Example 4.3](#exm-exp-survf)).
- The [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the survival function is ${\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}} = -{\lambda}t$.
- The [hazard function](#def-hazard) is ${\mathbb{h}}(t) = {\lambda}$ ([Example 4.14](#exm-exp-haz)).
- The logarithm of the density is ${\operatorname{log}\mathopen{}\left\{\mathbb{f}(t)\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - {\lambda}t$.

The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} = {{\lambda}^{-1}}$, which is the [gamma distribution’s mean](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-mean) with [shape 1](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-exponential).

> **NOTE:**
>
> **Corollary 5.1 (The variance of the exponential distribution is the square of its mean)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(T\right)\mathclose{}}$ is the [gamma distribution’s variance](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance) with shape 1. It is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} = {{\lambda}^{-1}}$:
>
> $${\operatorname{Var}\mathopen{}\left(T\right)\mathclose{}} = \frac{1}{{\lambda}^2}
> \tag{5.1}$$

> **NOTE:**
>
> *Proof*. An [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [is a gamma distribution with shape 1](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-exponential) and the same [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). Let $\alpha$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the shape of the [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma). Then:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(T\right)\mathclose{}}
> &= \frac{\alpha}{{\lambda}^2}
> && \text{(variance of the gamma distribution)}
> \\
> &= \frac{1}{{\lambda}^2}
> && \text{($\alpha= 1$)}
> \\
> &= {\mathopen{}\left(\frac{1}{{\lambda}}\right)\mathclose{}}^{2}
> && \text{(square of a fraction)}
> \\
> &= {\mathopen{}\left({\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(mean of the exponential distribution)}
> \end{aligned}
> \tag{5.2}$$

> **NOTE:**
>
> **Example 5.1 (Survival times with a mean of 10 years)**
>
> Suppose that [survival times](#def-time-to-event) have an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 0.1$ deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) survival time is ${{\lambda}^{-1}} = 10$ years. According to [Corollary 5.1](#cor-exp-variance), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(T\right)\mathclose{}}
> &= \frac{1}{{\lambda}^2}
> && \text{(variance of the exponential distribution)}
> \\
> &= \frac{1}{0.1^2}
> && \text{(substitute the rate)}
> \\
> &= 100 \text{ years}^2
> && \text{(arithmetic)}
> \end{aligned}
> \tag{5.3}$$
>
> The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is 10 years, the same as the mean.

> **NOTE:**
>
> **Proposition 5.1 (The score of one observed exponential time is the mean minus the time)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$, and that we [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization) $T = t$ without [censoring](#def-right-censor). The [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) ${\ell'\mathopen{}\left({\lambda}\right)\mathclose{}}$ is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) ${\ell\mathopen{}\left({\lambda}\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mathbb{f}(t)\right\}\mathclose{}}$ with respect to ${\lambda}$. The score function is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}$ minus the observed time $t$:
>
> $${\ell'\mathopen{}\left({\lambda}\right)\mathclose{}} = {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} - t
> \tag{5.4}$$

> **NOTE:**
>
> *Proof*. Start from the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score):
>
> $$\begin{aligned}
> {\ell'\mathopen{}\left({\lambda}\right)\mathclose{}}
> &= \frac{d {\operatorname{log}\mathopen{}\left\{\mathbb{f}(t)\right\}\mathclose{}}}{d {\lambda}}
> && \text{(definition of the score function)}
> \\
> &= \frac{d }{d {\lambda}} \mathopen{}\left({\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - {\lambda}t\right)\mathclose{}
> && \text{(exponential log density)}
> \\
> &= {{\lambda}^{-1}} - t
> && \text{(differentiate each term)}
> \\
> &= {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} - t
> && \text{(mean of the exponential distribution)}
> \\
> &= -{\mathopen{}\left(t - {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}\right)\mathclose{}}
> && \text{(factor out $-1$)}
> \end{aligned}
> \tag{5.5}$$
>
> Let $\varepsilon$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) ${\mathopen{}\left(t - {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}\right)\mathclose{}}$. Then the last line says that the score is $-\varepsilon$.

> **NOTE:**
>
> **Example 5.2 (Scores of a short and a long survival time)**
>
> Suppose that [survival times](#def-time-to-event) have an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 0.1$ deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), so the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) survival time is 10 years. [Proposition 5.1](#prp-exp-score) gives the [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) of each [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) death:
>
> - **Death at 4 years**: the score is $10 - 4 = 6$. A slightly larger rate would raise the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).
> - **Death at 15 years**: the score is $10 - 15 = -5$. A slightly smaller rate would raise the log-likelihood.

#### Prediction intervals for time-to-event outcomes

> **NOTE:**
>
> **Exercise 5.1 (Construct a prediction interval)** Suppose a cancer patient is predicted to have an [expected (mean)](https://morrison-lab.github.io/pds/expectation.html#def-expectation) lifetime of 7 years after diagnosis, and suppose the distribution is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).
>
> *(Hint: use the [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of that distribution.)*
>
> Construct a 95% [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for survival.

> **NOTE:**
>
> *Solution 5.1*. If the mean is 7 years until death, then the [hazard](#def-hazard) is ${\mathbb{h}}= 1/7$ deaths per year. The [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) of the [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) are two [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with that hazard:
>
> - The 0.025 quantile is `qexp(p = 0.025, rate = 1/7)` = 0.18 years.
> - The 0.975 quantile is `qexp(p = 0.975, rate = 1/7)` = 25.8 years.
>
> The 95% prediction interval therefore runs from 0.18 to 25.8 years.

> **NOTE:**
>
> **Exercise 5.2 (Plot the prediction interval against the mean)** Plot the 95% [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) against the mean, for the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) ($\sigma= 1$), [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) (20 trials), [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson), and [exponential distributions](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).

> **NOTE:**
>
> *Solution 5.2*. At each mean, the 0.025 and 0.975 [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) are the [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) of the [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > means <- seq(0.1, 19.9, by = 0.1)
> > pred_int <- function(distribution, quantile_at) {
> >   tibble::tibble(
> >     distribution,
> >     mean = means,
> >     lower = quantile_at(0.025),
> >     upper = quantile_at(0.975)
> >   )
> > }
> > dplyr::bind_rows(
> >   pred_int("Gaussian (SD 1)", \(p) qnorm(p, mean = means)),
> >   pred_int("Binomial (20 trials)", \(p) qbinom(p, 20, prob = means / 20)),
> >   pred_int("Poisson", \(p) qpois(p, lambda = means)),
> >   pred_int("Exponential", \(p) qexp(p, rate = 1 / means))
> > ) |>
> >   dplyr::mutate(distribution = forcats::fct_inorder(distribution)) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = mean) +
> >   ggplot2::geom_ribbon(
> >     ggplot2::aes(ymin = lower, ymax = upper),
> >     alpha = 0.3
> >   ) +
> >   ggplot2::geom_line(ggplot2::aes(y = mean)) +
> >   ggplot2::facet_wrap(~distribution) +
> >   ggplot2::labs(x = "Mean", y = "Outcome value")
> > ```
> >
> > [![Four panels with the same axes. The shaded interval around the line for the mean is narrow and even for the Gaussian, widest in the middle for the binomial, slowly widening for the Poisson, and a wide wedge for the exponential that passes 70 when the mean is 20.](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-14-1.png)](intro-to-survival-analysis_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 5.1: The exponential distribution has the widest 95% prediction intervals once the mean is large. Lines show the mean, and bands run from the 0.025 to the 0.975 quantile. ")
> >
> > Figure 5.1: The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) has the widest 95% [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) once the mean is large. Lines show the mean, and bands run from the 0.025 to the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function).
>
> [Figure 5.1](#fig-prediction-intervals-by-mean) shows the four [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) on the same axes. The width of the [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is 3.66 times the mean, so doubling the mean doubles the width. At a mean of 10, that interval is 36.6 units wide, and the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) interval is 13 units wide.

> **NOTE:**
>
> **Exercise 5.3 (Explain the wide prediction intervals)** *(Hint: compare how the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) depends on the mean in the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), and the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli).)*
>
> Why does the exponential distribution have such wide [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval)?

> **NOTE:**
>
> *Solution 5.3*. Let $\mu$ be the mean. The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) (SD) depends on $\mu$ in a different way for each of these [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution):
>
> - In the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is $\mu^2$, and the SD is $\mu$.
> - In the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), the variance is $\mu$, and the SD is $\sqrt{\mu}$.
> - In the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), the variance is $\mu- \mu^2$, and the SD is smaller than $\sqrt{\mu}$.
>
> The [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) SD always equals the mean. The [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) SD divided by the mean is $1 / \sqrt{\mu}$, which shrinks as $\mu$ grows.

------------------------------------------------------------------------

### 5.1.2 Estimating ${\lambda}$

Suppose $n$ people have independent event times, all with the same [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$, so that their [hazard](#def-hazard) is ${\mathbb{h}}(t) = {\lambda}$ at every time $t$, and that censoring is [non-informative](#def-noninformative-censoring). For person $i$, the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are two numbers:

- $y_i$, the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time: how long person $i$ was watched;
- $d_i$, the event indicator: $d_i = 1$ if the event happened at time $y_i$, and $d_i = 0$ if person $i$ was [right-censored](#def-right-censor) at time $y_i$.

For example, $(y_i, d_i) = (10, 1)$ says that person $i$ had the event at time 10, and $(y_i, d_i) = (10, 0)$ says that person $i$ had not had the event by time 10, and was not followed any longer.

> **NOTE:**
>
> **Theorem 5.1 (The estimated hazard of an exponential distribution is events divided by follow-up time)** Suppose $n$ people have independent event times, all with the same [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}$, so that their [hazard](#def-hazard) is ${\mathbb{h}}(t) = {\lambda}$ at every time $t$, that censoring is [non-informative](#def-noninformative-censoring), and that at least one event is observed. Then the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of ${\lambda}$ is the number of observed events divided by the follow-up time of all $n$ people together:
>
> $$\hat{{\lambda}}= \frac{\sum_{i=1}^nd_i}{\sum_{i=1}^ny_i} % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \tag{5.6}$$

> **NOTE:**
>
> *Proof*. With [non-informative censoring](#def-noninformative-censoring), the factors of the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) that involve ${\lambda}$ are the ones derived in [Section 4.9](#sec-likelihood-with-censoring). For person $i$, the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of ${\lambda}$ is, up to a constant:
>
> $$\begin{aligned}
> \ell_i({\lambda})
> &= {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(y_i)^{d_i} \cdot\mathbb{S}(y_i)\right\}\mathclose{}}
> \\ &= d_i {\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(y_i)\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\mathbb{S}(y_i)\right\}\mathclose{}}
> \\ &\quad \text{(logarithm of a product and of a power)}
> \\ &= d_i {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{\text{e}^{-{\lambda}y_i}\right\}\mathclose{}} % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &\quad \text{(hazard and survival function of the exponential)}
> \\ &= d_i {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - {\lambda}y_i % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &\quad \text{(the logarithm undoes the exponential)}
> \end{aligned}
> \tag{5.7}$$
>
> The people are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so their log-likelihoods add up, and each person’s part is [Equation 5.7](#eq-exp-loglik-i):
>
> $$\begin{aligned}
> \ell({\lambda})
> &= \sum_{i=1}^n\ell_i({\lambda})
> \\ &= \sum_{i=1}^n\mathopen{}\left(d_i {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - {\lambda}y_i\right)\mathclose{} % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &\quad \text{(substitute each person's part)}
> \\ &= \sum_{i=1}^nd_i {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - \sum_{i=1}^n{\lambda}y_i % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &\quad \text{(split the sum)}
> \\ &= {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} \sum_{i=1}^nd_i - {\lambda}\sum_{i=1}^ny_i
> \\ &\quad \text{(factor out what does not depend on $i$)}
> \end{aligned}
> \tag{5.8}$$
>
> The [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) is the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) with respect to ${\lambda}$:
>
> $$\begin{aligned}
> \ell'({\lambda}) &= \frac{1}{{\lambda}} \sum_{i=1}^nd_i - \sum_{i=1}^ny_i
> \\ &\quad \text{(the derivative of ${\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}}$ is $1/{\lambda}$)}
> \end{aligned}
> \tag{5.9}$$
>
> Set the score to 0 and solve for $\hat{{\lambda}}$:
>
> $$\begin{aligned}
> \frac{1}{\hat{{\lambda}}} \sum_{i=1}^nd_i - \sum_{i=1}^ny_i &= 0
> \\ \frac{1}{\hat{{\lambda}}} \sum_{i=1}^nd_i &= \sum_{i=1}^ny_i
> \\ &\quad \text{(add the follow-up time to both sides)}
> \\ \sum_{i=1}^nd_i &= \hat{{\lambda}}\sum_{i=1}^ny_i
> \\ &\quad \text{(multiply both sides by $\hat{{\lambda}}$)}
> \\ \hat{{\lambda}}&= \frac{\sum_{i=1}^nd_i}{\sum_{i=1}^ny_i} % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &\quad \text{(divide both sides by the follow-up time)}
> \end{aligned}
> \tag{5.10}$$
>
> The [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) is negative for every ${\lambda}> 0$, because at least one $d_i$ is 1:
>
> $$\begin{aligned}
> \ell''({\lambda}) &= -\frac{1}{{\lambda}^2} \sum_{i=1}^nd_i
> \\ &\quad \text{(the derivative of $1/{\lambda}$ is $-1/{\lambda}^2$)}
> \\ &< 0
> \end{aligned}
> \tag{5.11}$$
>
> So the log-likelihood is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave), and $\hat{{\lambda}}$ is its only [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum).

> **NOTE:**
>
> **Example 5.3 (Three events in 35 years of follow-up)**
>
> Show R code
>
> ``` downlit
> exp_mle_data <- tibble::tibble(y = c(2, 5, 8, 10, 10), d = c(1, 1, 1, 0, 0))
> exp_events <- sum(exp_mle_data$d)
> exp_time <- sum(exp_mle_data$y)
> exp_time_events <- sum(exp_mle_data$y[exp_mle_data$d == 1])
> exp_mle <- exp_events / exp_time
> ```
>
> Five people are followed for up to 10 years. Three have the event, at 2, 5, and 8 years. The other two are still event-free at 10 years. So $(y_i, d_i)$ is $(2, 1)$, $(5, 1)$, $(8, 1)$, $(10, 0)$, and $(10, 0)$. By [Theorem 5.1](#thm-mle-exp):
>
> $$\begin{aligned}
> \hat{{\lambda}}&= \frac{\sum_{i=1}^{5} d_i}{\sum_{i=1}^{5} y_i} % <!-- check-macro-expansions: allow: d_i is the event indicator, not a matrix entry -->
> \\ &= \frac{1 + 1 + 1 + 0 + 0}{2 + 5 + 8 + 10 + 10}
> \\ &= \frac{3}{35}
> \\ &\approx 0.0857
> \end{aligned}
> \tag{5.12}$$
>
> The estimated hazard is 0.0857 events per year, or about 8.6 events per 100 person-years. [Figure 5.2](#fig-mle-exp) shows that the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) peaks there.
>
> The two [censored](#def-right-censor) people add nothing to the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator), but their 20 years without the event add to the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator). Leaving them out would give $3/15 = 0.2$ events per year, which is more than twice as high.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > exp_loglik <- function(haz) log(haz) * exp_events - haz * exp_time
> > ggplot2::ggplot() +
> >   ggplot2::geom_function(fun = exp_loglik, xlim = c(0.01, 0.3)) +
> >   ggplot2::geom_vline(xintercept = exp_mle, linetype = "dotted") +
> >   ggplot2::labs(x = "Hazard (events per year)", y = "Log-likelihood")
> > ```
> >
> > [![Log-likelihood against the hazard from 0.01 to 0.3 events per year. The curve rises steeply, peaks at a dotted line at the maximum likelihood estimate, and then falls more slowly.](intro-to-survival-analysis_files/figure-revealjs/mle-exp-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/mle-exp-plot-1.png "Figure 5.2: Log-likelihood of the hazard for the five people in Example 5.3. The dotted line is the maximum likelihood estimate, 0.0857.")
> >
> > Figure 5.2: [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [hazard](#def-hazard) for the five people in [Example 5.3](#exm-mle-exp). The dotted line is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), 0.0857.

> **NOTE:**
>
> **Corollary 5.2 (The estimated mean survival time is follow-up time divided by events)** Under the conditions of [Theorem 5.1](#thm-mle-exp), the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the mean [survival](#def-surv-fn) time $\mu$ is the follow-up time of all $n$ people together divided by the number of observed events:
>
> $$\hat{\mu}= \frac{\sum_{i=1}^ny_i}{\sum_{i=1}^nd_i}
> \tag{5.13}$$

> **NOTE:**
>
> *Proof*. The mean of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) is $\mu= 1/{\lambda}$. Each ${\lambda}> 0$ has its own $\mu$, so the value of $\mu$ that maximizes the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is the one that belongs to $\hat{{\lambda}}$ in [Equation 5.6](#eq-mle-exp):
>
> $$\begin{aligned}
> \hat{\mu}&= \frac{1}{\hat{{\lambda}}}
> \\ &= \frac{\sum_{i=1}^ny_i}{\sum_{i=1}^nd_i}
> \\ &\quad \text{(invert the ratio)}
> \end{aligned}
> \tag{5.14}$$

> **NOTE:**
>
> **Example 5.4 (The estimated mean can be longer than the study)**
>
> For the five people in [Example 5.3](#exm-mle-exp), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean [survival time](#def-time-to-event) is $\hat{\mu}= 35/3 \approx 11.7$ years. Nobody was followed for more than 10 years, so this [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) depends on the assumption that the [hazard](#def-hazard) stays constant after year 10.

Later, the [Parametric Survival Models](../chapters/parametric-survival-models.llms.md#thm-se-mle-exp) chapter gives the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{{\lambda}}$.

------------------------------------------------------------------------

## 5.2 Other Parametric Survival Distributions

- Any [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) on $[0,\infty)$ can be a [survival](#def-surv-fn) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution).
- The long tail of a survival distribution can be on the right, as for the times in remission in [Example 2.1](#exm-time-to-event), or on the left, as for the ages at death in [Example 5.5](#exm-us-age-death-skew).
- The [Weibull](https://morrison-lab.github.io/pds/distributions.html#sec-weibull) is a generalization of the [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential). It is the most widely used parametric survival model [\[5, p. 304\]](#ref-kleinbaum2012survival).
- Other distributions for [survival times](#def-time-to-event) are the [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma), [log-normal](#def-lognormal), [log-logistic](#def-loglogistic), Gompertz, inverse Gaussian, and Pareto [\[6, p. 37\]](#ref-klein2003survival).
- Most of what we do going forward is non-parametric or semi-parametric, but sometimes these parametric distributions provide a useful approach.

> **NOTE:**
>
> **Example 5.5 (Ages at death in the US in 2004 are skewed to the left)** As in [Example 4.16](#exm-hazard-ratio-us-sex), we use the 2004 US death [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) as the [hazards](#def-hazard) of a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), here of females. The `survexp.us` table in the `survival` package gives one rate for each year of age [\[26\]](#ref-therneau2026survival). Let ${\mathbb{h}}_a$ be the rate for age $a$, and use it as the hazard at every time between ages $a$ and $a + 1$. Then the [survival function](#def-surv-fn) at each whole age $a \ge 0$ is:
>
> $$\mathbb{S}(a) = {\operatorname{exp}\mathopen{}\left\{-\sum_{k=0}^{a - 1} {\mathbb{h}}_k\right\}\mathclose{}}
> \tag{5.15}$$
>
> At age 0 the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) has no terms, and everyone is alive.
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death between ages $a$ and $a + 1$ comes from subtracting one value of the survival function from another:
>
> $${\Pr\mathopen{}\left(T \in [a, a + 1)\right)\mathclose{}} = \mathbb{S}(a) - \mathbb{S}(a + 1)
> \tag{5.16}$$
>
> [Figure 5.3](#fig-us-age-death-skew) shows these probabilities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > female_hazards <- 365.25 * survival::survexp.us[, "female", "2004"]
> > age_deaths <- tibble::tibble(age = 0:109, hazard = female_hazards) |>
> >   dplyr::mutate(
> >     surv_end = exp(-cumsum(hazard)),
> >     surv_start = dplyr::lag(surv_end, default = 1),
> >     prob = surv_start - surv_end
> >   )
> > ggplot2::ggplot(age_deaths) +
> >   ggplot2::aes(x = age, y = 100 * prob) +
> >   ggplot2::geom_col(fill = "#0072B2") +
> >   ggplot2::labs(
> >     x = "Age at death (years)",
> >     y = "Percentage of females"
> >   )
> > ```
> >
> > [![Bar chart of the percentage of females who die at each year of age from 0 to 109. Apart from a small bar at age 0, the bars are close to 0 until about age 50, climb to a peak in the late eighties, and fall to 0 by about age 105. The long tail is on the left.](intro-to-survival-analysis_files/figure-revealjs/us-age-death-skew-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/us-age-death-skew-plot-1.png "Figure 5.3: Probability of death at each year of age, in percent, for females with the 2004 US death rates.")
> >
> > Figure 5.3: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of death at each year of age, in [percent](https://morrison-lab.github.io/mds/algebra-basics.html#def-percent), for females with the 2004 US death [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate).
>
> Show R code
>
> ``` downlit
> # count each death at the middle of its year of age
> age_death_summary <- age_deaths |>
>   dplyr::summarize(
>     mean = weighted.mean(age + 0.5, prob),
>     median = approx(1 - surv_start, age, xout = 0.5)$y
>   )
> age_death_summary
> ```
>
> Most of the deaths happen after age 75, and the long tail of earlier deaths is on the left. The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) age at death is 79.9 years, which is less than the [median](#def-median-survival), 83.2 years. In [Example 2.1](#exm-time-to-event), the long tail is on the right, and the mean is more than the median.

[Example 5.6](#exm-surv-dist-weibull), [Example 5.7](#exm-surv-dist-lognormal), [Example 5.8](#exm-surv-dist-loglogistic), and [Example 5.9](#exm-surv-dist-gamma) work out the survival and [hazard functions](#def-hazard) of four of these distributions. They all have a [median](#def-median-survival) of 5 years, so the figures can compare each one with the same [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential).

Show R code

``` downlit
library(ggplot2)

# survival and hazard of one distribution,
# next to the exponential distribution with the same median (5 years)
plot_surv_dist <- function(surv, haz, name) {
  exp_rate <- log(2) / 5
  curves <- tibble::tibble(time = seq(0.01, 15, by = 0.01))
  exp_name <- "Exponential"
  dplyr::bind_rows(
    dplyr::mutate(
      curves,
      dist = name, survival = surv(time), hazard = haz(time)
    ),
    dplyr::mutate(
      curves,
      dist = exp_name, survival = exp(-exp_rate * time), hazard = exp_rate
    )
  ) |>
    tidyr::pivot_longer(c("survival", "hazard"), names_to = "fn") |>
    dplyr::mutate(
      dist = factor(.data$dist, c(name, exp_name)),
      fn = factor(
        .data$fn,
        c("survival", "hazard"),
        c("Survival probability", "Hazard (events per year)")
      )
    ) |>
    ggplot(
      aes(
        x = .data$time,
        y = .data$value,
        color = .data$dist,
        linetype = .data$dist
      )
    ) +
    geom_line() +
    geom_vline(xintercept = 5, linetype = "dotted") +
    facet_wrap(vars(.data$fn), scales = "free_y") +
    expand_limits(y = 0) +
    labs(x = "Time, t (years)", y = "Value", color = NULL, linetype = NULL) +
    theme(legend.position = "bottom")
}
```

> **NOTE:**
>
> **Example 5.6 (A Weibull distribution has a hazard that rises steadily)** Suppose the time to an event, $T$ years, has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2 and [median](#def-median-survival) 5. Its [survival function](#def-surv-fn) is $\mathbb{S}(t) = \text{e}^{-c t^2}$ for some $c > 0$. The definition’s $\lambda$ is $c$ here, and its shape $\alpha$ is 2. The median gives $c$:
>
> $$\begin{aligned}
> \mathbb{S}(5) &= \frac{1}{2}
> \\ &\quad \text{(5 is the median)}
> \\ \text{e}^{-25 c} &= \frac{1}{2}
> \\ &\quad \text{(substitute } t = 5 \text{)}
> \\ 25 c &= {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> \\ &\quad \text{(take logarithms, and change signs)}
> \\ c &= \frac{{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}}{25}
> \\ &\quad \text{(divide by 25)}
> \\ &\approx 0.0277
> \end{aligned}
> \tag{5.17}$$
>
> [The hazard follows from the survival function](#thm-h-logS):
>
> $$\begin{aligned}
> {\mathbb{h}}(t) &= \frac{d }{d t} \mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(hazard from the survival function)}
> \\ &= \frac{d }{d t} \mathopen{}\left\{c t^2\right\}\mathclose{}
> \\ &\quad \text{(the logarithm undoes the exponential)}
> \\ &= 2 c t
> \\ &\quad \text{(power rule)}
> \\ &\approx 0.0555 \, t
> \end{aligned}
> \tag{5.18}$$
>
> The hazard is a straight line through 0, as [Figure 5.4](#fig-surv-dist-weibull) shows: the longer someone has gone without the event, the higher their hazard is.
>
> The [parametric survival chapter](../chapters/parametric-survival-models.llms.md) writes a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [survival function](#def-surv-fn) as $\text{e}^{-(\lambda t)^p}$. In that form, this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) has $p = 2$ and $\lambda = \sqrt{c} \approx 0.167$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > weibull_rate <- log(2) / 25
> > plot_surv_dist(
> >   surv = \(t) exp(-weibull_rate * t^2),
> >   haz = \(t) 2 * weibull_rate * t,
> >   name = "Weibull, shape 2"
> > )
> > ```
> >
> > [![Two panels over 0 to 15 years. The Weibull survival curve is higher than the exponential curve before 5 years and lower after. The Weibull hazard is a rising line that starts at 0; the exponential hazard is flat at 0.139.](intro-to-survival-analysis_files/figure-revealjs/surv-dist-weibull-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-dist-weibull-plot-1.png "Figure 5.4: Survival and hazard of the Weibull distribution in Example 5.6, and of the exponential distribution with the same median. The dotted line is the median, 5 years.")
> >
> > Figure 5.4: [Survival](#def-surv-fn) and [hazard](#def-hazard) of the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) in [Example 5.6](#exm-surv-dist-weibull), and of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with the same [median](#def-median-survival). The dotted line is the median, 5 years.

> **NOTE:**
>
> **Definition 5.1 (Log-normal distribution)** A positive [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $T$ has a **log-normal distribution** if its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) has a [Gaussian (normal) distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [\[6, Sec. 2.5\]](#ref-klein2003survival), [\[27\]](#ref-wiktionary_log-normal_distribution):
>
> $${\operatorname{log}\mathopen{}\left\{T\right\}\mathclose{}} \sim {\operatorname{N}\mathopen{}\left(\mu, \sigma^2\right)\mathclose{}} \tag{5.19}$$

> **NOTE:**
>
> **Example 5.7 (A log-normal distribution has a hazard that rises and then falls)** Suppose the time $T$, in years, has a [log-normal distribution](#def-lognormal) with $\mu= {\operatorname{log}\mathopen{}\left\{5\right\}\mathclose{}}$ and $\sigma= 1$. Let $\Phi$ be the [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). The [survival function](#def-surv-fn) is:
>
> $$\begin{aligned}
> \mathbb{S}(t) &= {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \\ &\quad \text{(definition of the survival function)}
> \\ &= {\Pr\mathopen{}\left({\operatorname{log}\mathopen{}\left\{T\right\}\mathclose{}} > {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(the logarithm is an increasing function)}
> \\ &= {\Pr\mathopen{}\left(\frac{{\operatorname{log}\mathopen{}\left\{T\right\}\mathclose{}} - \mu}{\sigma} > \frac{{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - \mu}{\sigma}\right)\mathclose{}}
> \\ &\quad \text{(standardize both sides)}
> \\ &= 1 - \Phi\mathopen{}\left(\frac{{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - \mu}{\sigma}\right)\mathclose{}
> \\ &\quad \text{(the left side is standard Gaussian)}
> \\ &= 1 - \Phi\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{5\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(substitute } \mu= {\operatorname{log}\mathopen{}\left\{5\right\}\mathclose{}} \text{ and } \sigma= 1 \text{)}
> \\ &= 1 - \Phi\mathopen{}\left({\operatorname{log}\mathopen{}\left\{t/5\right\}\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(difference of logarithms)}
> \end{aligned}
> \tag{5.20}$$
>
> The [median](#def-median-survival) is 5 years, because $\mathbb{S}(5) = 1 - \Phi(0) = 1/2$. [The hazard is the density divided by the survival function](#thm-hazard-dens-surv). That [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) has no simpler form here, but R can compute both parts. [Figure 5.5](#fig-surv-dist-lognormal) shows that the hazard starts at 0, peaks at about 3.1 years, and then falls: in this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), those who get past the early years have a smaller and smaller hazard.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > lognormal_surv <- function(t) {
> >   plnorm(t, meanlog = log(5), sdlog = 1, lower.tail = FALSE)
> > }
> > lognormal_haz <- function(t) {
> >   dlnorm(t, meanlog = log(5), sdlog = 1) / lognormal_surv(t)
> > }
> > plot_surv_dist(lognormal_surv, lognormal_haz, name = "Log-normal")
> > ```
> >
> > [![Two panels over 0 to 15 years. The log-normal survival curve stays close to the exponential curve and crosses it at 5 years and again near 12 years. The log-normal hazard rises quickly from 0 to a peak and then falls slowly; the exponential hazard is flat at 0.139.](intro-to-survival-analysis_files/figure-revealjs/surv-dist-lognormal-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-dist-lognormal-plot-1.png "Figure 5.5: Survival and hazard of the log-normal distribution in Example 5.7, and of the exponential distribution with the same median. The dotted line is the median, 5 years.")
> >
> > Figure 5.5: [Survival](#def-surv-fn) and [hazard](#def-hazard) of the [log-normal distribution](#def-lognormal) in [Example 5.7](#exm-surv-dist-lognormal), and of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with the same [median](#def-median-survival). The dotted line is the median, 5 years.

> **NOTE:**
>
> **Definition 5.2 (Log-logistic distribution)** A positive [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $T$ has a **log-logistic distribution** with [median](#def-median-survival) $m > 0$ and shape $\alpha > 0$ if its [survival function](#def-surv-fn) is [\[6, Sec. 2.5\]](#ref-klein2003survival):
>
> $$\mathbb{S}(t) \stackrel{\text{def}}{=}\frac{1}{1 + (t/m)^{\alpha}}, \quad t \ge 0 \tag{5.21}$$

> **NOTE:**
>
> **Example 5.8 (A log-logistic distribution can have its highest hazard at the median)** Suppose the time $T$, in years, has a [log-logistic distribution](#def-loglogistic) with [median](#def-median-survival) $m = 5$ and shape $\alpha = 2$. Its [survival function](#def-surv-fn) is:
>
> $$\begin{aligned}
> \mathbb{S}(t) &= \frac{1}{1 + (t/5)^2}
> \\ &\quad \text{(log-logistic survival function)}
> \\ &= \frac{25}{25 + t^2}
> \\ &\quad \text{(multiply the top and bottom by 25)}
> \end{aligned}
> \tag{5.22}$$
>
> [The hazard follows from the survival function](#thm-h-logS):
>
> $$\begin{aligned}
> {\mathbb{h}}(t) &= \frac{d }{d t} \mathopen{}\left\{-{\operatorname{log}\mathopen{}\left\{\frac{25}{25 + t^2}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(hazard from the survival function)}
> \\ &= \frac{d }{d t} \mathopen{}\left\{-\mathopen{}\left({\operatorname{log}\mathopen{}\left\{25\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{25 + t^2\right\}\mathclose{}}\right)\mathclose{}\right\}\mathclose{}
> \\ &\quad \text{(logarithm of a ratio)}
> \\ &= \frac{d }{d t} \mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{25 + t^2\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{25\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= \frac{2t}{25 + t^2}
> \\ &\quad \text{(chain rule)}
> \end{aligned}
> \tag{5.23}$$
>
> Its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) shows where the hazard peaks:
>
> $$\begin{aligned}
> \frac{d }{d t} {\mathbb{h}}(t) &= \frac{2 (25 + t^2) - 2t \cdot 2t}{(25 + t^2)^2}
> \\ &\quad \text{(quotient rule)}
> \\ &= \frac{50 + 2t^2 - 4t^2}{(25 + t^2)^2}
> \\ &\quad \text{(multiply out)}
> \\ &= \frac{50 - 2t^2}{(25 + t^2)^2}
> \\ &\quad \text{(collect terms)}
> \end{aligned}
> \tag{5.24}$$
>
> The derivative is positive before 5 years, zero at 5 years, and negative after 5 years. So the hazard peaks at 5 years, where ${\mathbb{h}}(5) = 10/50 = 0.2$ events per year, as [Figure 5.6](#fig-surv-dist-loglogistic) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_surv_dist(
> >   surv = \(t) 25 / (25 + t^2),
> >   haz = \(t) 2 * t / (25 + t^2),
> >   name = "Log-logistic, shape 2"
> > )
> > ```
> >
> > [![Two panels over 0 to 15 years. The log-logistic survival curve is higher than the exponential curve before 5 years and slightly lower for some years after. The log-logistic hazard rises from 0 to 0.2 at 5 years and then falls; the exponential hazard is flat at 0.139.](intro-to-survival-analysis_files/figure-revealjs/surv-dist-loglogistic-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-dist-loglogistic-plot-1.png "Figure 5.6: Survival and hazard of the log-logistic distribution in Example 5.8, and of the exponential distribution with the same median. The dotted line is the median, 5 years.")
> >
> > Figure 5.6: [Survival](#def-surv-fn) and [hazard](#def-hazard) of the [log-logistic distribution](#def-loglogistic) in [Example 5.8](#exm-surv-dist-loglogistic), and of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with the same [median](#def-median-survival). The dotted line is the median, 5 years.

> **NOTE:**
>
> **Example 5.9 (A gamma distribution has a hazard that levels off)** Suppose the time $T$, in years, has a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with shape 2 and rate $c > 0$, so its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) is $\mathbb{f}(t) = c^2 t \text{e}^{-ct}$ for $t > 0$. Its [survival function](#def-surv-fn) is:
>
> $$\begin{aligned}
> \mathbb{S}(t) &= \int_t^{\infty} c^2 u \text{e}^{-cu} \, du
> \\ &\quad \text{(integrate the density from } t \text{ on)}
> \\ &= \mathopen{}\left[-cu \text{e}^{-cu}\right]\mathclose{}_{u=t}^{\infty} + \int_t^{\infty} c \text{e}^{-cu} \, du
> \\ &\quad \text{(integrate by parts)}
> \\ &= ct \text{e}^{-ct} + \int_t^{\infty} c \text{e}^{-cu} \, du
> \\ &\quad \text{(evaluate at both limits)}
> \\ &= ct \text{e}^{-ct} + \text{e}^{-ct}
> \\ &\quad \text{(integrate the exponential)}
> \\ &= (1 + ct) \text{e}^{-ct}
> \\ &\quad \text{(factor out } \text{e}^{-ct} \text{)}
> \end{aligned}
> \tag{5.25}$$
>
> The second equality uses [the rule for integration by parts up to infinity](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#thm-improper-by-parts).
>
> [The hazard is the density divided by the survival function](#thm-hazard-dens-surv):
>
> $$\begin{aligned}
> {\mathbb{h}}(t) &= \frac{c^2 t \text{e}^{-ct}}{(1 + ct) \text{e}^{-ct}}
> \\ &\quad \text{(hazard equals density over survival)}
> \\ &= \frac{c^2 t}{1 + ct}
> \\ &\quad \text{(divide top and bottom by } \text{e}^{-ct} \text{)}
> \end{aligned}
> \tag{5.26}$$
>
> A [median](#def-median-survival) of 5 years needs $(1 + 5c) \text{e}^{-5c} = 1/2$. This equation has no solution in closed form; R gives $c =$ `qgamma(0.5, shape = 2) / 5` $\approx 0.336$. As $t$ grows, the 1 in the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) matters less and less, and the hazard levels off at $c^2 t / (ct) = c$, as [Figure 5.7](#fig-surv-dist-gamma) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > gamma_rate <- qgamma(0.5, shape = 2) / 5
> > plot_surv_dist(
> >   surv = \(t) (1 + gamma_rate * t) * exp(-gamma_rate * t),
> >   haz = \(t) gamma_rate^2 * t / (1 + gamma_rate * t),
> >   name = "Gamma, shape 2"
> > )
> > ```
> >
> > [![Two panels over 0 to 15 years. The gamma survival curve is higher than the exponential curve before 5 years and lower after. The gamma hazard rises from 0 and bends over toward 0.336; the exponential hazard is flat at 0.139.](intro-to-survival-analysis_files/figure-revealjs/surv-dist-gamma-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-dist-gamma-plot-1.png "Figure 5.7: Survival and hazard of the gamma distribution in Example 5.9, and of the exponential distribution with the same median. The dotted line is the median, 5 years.")
> >
> > Figure 5.7: [Survival](#def-surv-fn) and [hazard](#def-hazard) of the [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) in [Example 5.9](#exm-surv-dist-gamma), and of the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with the same [median](#def-median-survival). The dotted line is the median, 5 years.

> **NOTE:**
>
> **Example 5.10 (Distributions with the same median can differ in their tails)** [Figure 5.8](#fig-surv-dist-compare) and [Table 5.1](#tbl-surv-dist-compare) put the five [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) together. All of them have a [median](#def-median-survival) of 5 years, but the chance of getting past 10 years runs from 6% for the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) to 25% for the [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential). All five chances are 50% at 5 years, so the order at 10 years depends on the area under each [hazard](#def-hazard) between 5 and 10 years. That area is largest for the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull), whose hazard keeps rising, and smallest for the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), whose hazard stays at 0.139.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dist_hazards <- list(
> >   Exponential = \(t) rep(log(2) / 5, length(t)),
> >   Weibull = \(t) 2 * weibull_rate * t,
> >   "Log-normal" = lognormal_haz,
> >   "Log-logistic" = \(t) 2 * t / (25 + t^2),
> >   Gamma = \(t) gamma_rate^2 * t / (1 + gamma_rate * t)
> > )
> > time_grid <- seq(0.01, 15, by = 0.01)
> > dist_hazards |>
> >   purrr::map(
> >     \(haz) tibble::tibble(time = time_grid, hazard = haz(time_grid))
> >   ) |>
> >   dplyr::bind_rows(.id = "dist") |>
> >   dplyr::mutate(dist = factor(dist, names(dist_hazards))) |>
> >   ggplot(aes(x = time, y = hazard, color = dist, linetype = dist)) +
> >   geom_line() +
> >   labs(
> >     x = "Time, t (years)",
> >     y = "Hazard (events per year)",
> >     color = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Hazards of five distributions over 0 to 15 years. The exponential hazard is flat. The Weibull hazard is a rising line. The gamma hazard rises and bends over. The log-logistic hazard rises to 0.2 at 5 years and then falls. The log-normal hazard peaks earlier and falls slowly.](intro-to-survival-analysis_files/figure-revealjs/surv-dist-compare-plot-1.png)](intro-to-survival-analysis_files/figure-revealjs/surv-dist-compare-plot-1.png "Figure 5.8: Hazards of five distributions that all have a median of 5 years.")
> >
> > Figure 5.8: [Hazards](#def-hazard) of five [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that all have a [median](#def-median-survival) of 5 years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > dist_survivals <- list(
> >   Exponential = \(t) exp(-log(2) / 5 * t),
> >   Weibull = \(t) exp(-weibull_rate * t^2),
> >   "Log-normal" = lognormal_surv,
> >   "Log-logistic" = \(t) 25 / (25 + t^2),
> >   Gamma = \(t) (1 + gamma_rate * t) * exp(-gamma_rate * t)
> > )
> > tibble::tibble(
> >   Distribution = names(dist_survivals),
> >   "Hazard over time" = c(
> >     "constant",
> >     "rises along a line",
> >     "rises, then falls",
> >     "rises, then falls",
> >     "rises, then levels off"
> >   ),
> >   "S(2)" = purrr::map_dbl(dist_survivals, \(surv) surv(2)),
> >   "S(5)" = purrr::map_dbl(dist_survivals, \(surv) surv(5)),
> >   "S(10)" = purrr::map_dbl(dist_survivals, \(surv) surv(10))
> > ) |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > | Distribution | Hazard over time       | S(2) | S(5) | S(10) |
> > |:-------------|:-----------------------|-----:|-----:|------:|
> > | Exponential  | constant               | 0.76 |  0.5 |  0.25 |
> > | Weibull      | rises along a line     | 0.90 |  0.5 |  0.06 |
> > | Log-normal   | rises, then falls      | 0.82 |  0.5 |  0.24 |
> > | Log-logistic | rises, then falls      | 0.86 |  0.5 |  0.20 |
> > | Gamma        | rises, then levels off | 0.85 |  0.5 |  0.15 |
> >
> > Table 5.1: Shape of the [hazard](#def-hazard), and chance of getting past 2, 5, and 10 years, for the same five [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution).

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

Wikipedia contributors, “Survival analysis — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Survival_analysis>

\[3\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

\[4\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[5\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[6\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[7\]

Wikipedia contributors, “Censoring (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Censoring_(statistics)>

\[8\]

Wikipedia contributors, “Survival function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Survival_function>

\[9\]

Wikipedia contributors, “Survival function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Survivor_function>

\[10\]

J. Soch, Ed., *The book of statistical proofs*. Zenodo, 2023. Available: <https://doi.org/10.5281/ZENODO.4305949>

\[11\]

Wiktionary contributors, “Median survival time — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/median_survival_time>

\[12\]

Wikipedia contributors, “Failure rate — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Hazard_function>

\[13\]

Wikipedia contributors, “Survival analysis — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Hazard_rate>

\[14\]

Wiktionary contributors, “Function — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/function>

\[15\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[16\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[17\]

J. D. Kalbfleisch and R. L. Prentice, *The statistical analysis of failure time data*. John Wiley & Sons, 2011.

\[18\]

Wikipedia contributors, “Proportional hazards model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Proportional_hazards_model>

\[19\]

Wikipedia contributors, “Incidence (epidemiology) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Incidence_(epidemiology)>

\[20\]

Wiktionary contributors, “Hazard ratio — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazard_ratio>

\[21\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[22\]

Wiktionary contributors, “Cumulative — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/cumulative>

\[23\]

Wiktionary contributors, “Hazard — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazard>

\[24\]

M. A. Hernán and J. M. Robins, *Causal inference: What if*. Chapman & Hall/CRC, 2020. Available: <https://www.hsph.harvard.edu/miguel-hernan/causal-inference-book/>

\[25\]

Wiktionary contributors, “Discrete-time — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/discrete-time>

\[26\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[27\]

Wiktionary contributors, “Log-normal distribution — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/log-normal_distribution>

Back to top

## Footnotes

[^1]: for example in Dobson and Barnett [\[4\]](#ref-dobson4e); Vittinghoff et al. [\[15\]](#ref-vittinghoff2e); Klein and Moeschberger [\[6\]](#ref-klein2003survival); Kleinbaum and Klein [\[5\]](#ref-kleinbaum2012survival); Wikipedia contributors [\[2\]](#ref-wikipedia_survival_analysis)

[^2]: for example, in Rothman et al. [\[16\]](#ref-me4); Kalbfleisch and Prentice [\[17\]](#ref-kalbfleisch2011statistical); Wikipedia contributors [\[18\]](#ref-wikipedia_proportional_hazards)

[^3]: Some sources write $\Lambda(t)$ instead of ${\mathbb{H}}(t)$. Wikipedia contributors [\[2\]](#ref-wikipedia_survival_analysis) gives both symbols. The [definition for any random variable](https://morrison-lab.github.io/pds/survival-hazard.html#def-cuhaz) [integrates](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) from $-\infty$.
