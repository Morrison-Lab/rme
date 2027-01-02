# Parametric Survival Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 23:53:50 (UTC)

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

# 1 Parametric Survival Models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Parametric Survival Regression*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-20.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture%20Parametric%20Survival%20Models.pdf)) covers exponential and Weibull models, accelerated failure time models, the [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) function, and complementary log-log plots, using the `anderson` data [\[1\]](#ref-rocke2021epi204).

## 1.1 Exponential Distribution

The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) is the baseline parametric model in survival analysis. It assumes a constant [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $\lambda > 0$ over time. This constant hazard implies that the event probability in any short interval depends only on the interval duration and not on elapsed time ([the memoryless property](#thm-exp-memoryless)).

[Table 1.1](#tbl-exp-functions) summarizes the exponential distribution.

> **NOTE:**
>
> | Quantity | Value for $t \ge 0$ | Where it comes from |
> |:---|:---|:---|
> | [Density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) | $\mathbb{f}(t) = {\lambda}\text{e}^{-{\lambda}t}$ | [definition](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) |
> | [Log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) density | ${\operatorname{log}\mathopen{}\left\{\mathbb{f}(t)\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\lambda}\right\}\mathclose{}} - {\lambda}t$ | [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of a product |
> | [Survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) | $\mathbb{S}(t) = \text{e}^{-{\lambda}t}$ | [integral of the density](../chapters/proportional-hazards-models.llms.md#thm-exp-surv) |
> | [CDF](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) | $\mathbb{F}(t) = 1 - \text{e}^{-{\lambda}t}$ | one minus survival |
> | [Cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) | ${\mathbb{H}}(t) = {\lambda}t$ | [Theorem 1.1](#thm-exp-cuhaz) |
> | [Hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) | ${\mathbb{h}}(t) = {\lambda}$ | [density over survival](../chapters/proportional-hazards-models.llms.md#thm-exp-hazard) |
>
> Table 1.1: Density, survival, and hazard of an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) time with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$

> **NOTE:**
>
> **Theorem 1.1 (The cumulative hazard of the exponential distribution is its rate times the time)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. For $t \ge 0$, its [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is:
>
> $${\mathbb{H}}(t) = {\lambda}t
> \tag{1.1}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{H}}(t)
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{\text{e}^{-{\lambda}t}\right\}\mathclose{}}
> && \text{(exponential survival function)}
> \\
> &= -(-{\lambda}t)
> && \text{(log undoes the exponential)}
> \\
> &= {\lambda}t
> && \text{(multiply the two minus signs)}
> \end{aligned}
> \tag{1.2}$$
>
> The first step solves the [survival function written with the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz) for the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz). Taking the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) [Equation 1.1](#eq-thm-exp-cuhaz) recovers the [constant hazard](../chapters/proportional-hazards-models.llms.md#thm-exp-hazard):
>
> $$\frac{d }{d t} \mathopen{}\left({\lambda}t\right)\mathclose{} = {\lambda}
> \tag{1.3}$$

> **NOTE:**
>
> **Example 1.1 (Cumulative hazard at a rate of 0.1 per week)** Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time in weeks is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 0.1$. [Theorem 1.1](#thm-exp-cuhaz) gives the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at 10 weeks:
>
> $$\begin{aligned}
> {\mathbb{H}}(10)
> &= 0.1 \cdot 10
> && \text{(exponential cumulative hazard)}
> \\
> &= 1
> && \text{(multiply)}
> \end{aligned}
> \tag{1.4}$$
>
> [Figure 1.1](#fig-exp-cuhaz-rate) shows the whole function. It is a straight line, and its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is the rate.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > event_rate <- 0.1
> > exp_cuhaz <- function(t) event_rate * t
> > marked_week <- 10
> > marked_cuhaz <- exp_cuhaz(marked_week)
> >
> > ggplot() +
> >   geom_function(fun = exp_cuhaz) +
> >   annotate("point", x = marked_week, y = marked_cuhaz, size = 3) +
> >   xlim(0, 30) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Cumulative hazard"
> >   )
> > ```
> >
> > [![A straight line from 0, cumulative hazard against weeks from 0 to 30. A dot marks the point at 10 weeks, where the cumulative hazard is 1. The line reaches 3 at 30 weeks.](parametric-survival-models_files/figure-revealjs/exp-cuhaz-rate-line-1.png)](parametric-survival-models_files/figure-revealjs/exp-cuhaz-rate-line-1.png "Figure 1.1: Cumulative hazard of an exponential time with rate 0.1 per week. The dot is at 10 weeks.")
> >
> > Figure 1.1: [Cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) time with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 0.1 per week. The dot is at 10 weeks.

> **NOTE:**
>
> **Theorem 1.2 (The mean of the exponential distribution is the reciprocal of its rate)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. Then its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}$ is:
>
> $${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} = \frac{1}{{\lambda}}
> \tag{1.5}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \int_{t=0}^{\infty} \mathbb{S}(t) \, dt
> && \text{(mean from survival)}
> \\
> &= \int_{t=0}^{\infty} \text{e}^{-{\lambda}t} \, dt
> && \text{(exponential survival function)}
> \\
> &= \lim_{b \to \infty} \int_{t=0}^{b} \text{e}^{-{\lambda}t} \, dt
> && \text{(improper integral)}
> \\
> &= \lim_{b \to \infty} \mathopen{}\left[-\frac{1}{{\lambda}} \text{e}^{-{\lambda}t}\right]\mathclose{}_{t=0}^{b}
> && \text{(antiderivative)}
> \\
> &= \lim_{b \to \infty} \mathopen{}\left(\frac{1}{{\lambda}} - \frac{1}{{\lambda}} \text{e}^{-{\lambda}b}\right)\mathclose{}
> && \text{(evaluate at both ends)}
> \\
> &= \frac{1}{{\lambda}} - \frac{1}{{\lambda}} \cdot 0
> && \text{(} \text{e}^{-{\lambda}b} \to 0 \text{ as } {\lambda}> 0 \text{)}
> \\
> &= \frac{1}{{\lambda}}
> && \text{(subtract 0)}
> \end{aligned}
> \tag{1.6}$$
>
> The first step uses the [mean as an integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean).

> **NOTE:**
>
> **Example 1.2 (Mean survival at a rate of 0.1 per week)** For the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time in [Example 1.1](#exm-exp-cuhaz-rate), [Theorem 1.2](#thm-exp-mean) gives a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of 10 weeks:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \frac{1}{0.1}
> && \text{(exponential mean)}
> \\
> &= 10
> && \text{(divide)}
> \end{aligned}
> \tag{1.7}$$
>
> In [Figure 1.2](#fig-exp-mean-rate), the area under the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) equals the area of a rectangle. The rectangle has height 1, so its width is the mean.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > event_rate <- 0.1
> > mean_weeks <- 1 / event_rate
> > weeks <- seq(0, 50, by = 0.1)
> > exp_curve <-
> >   tibble::tibble(week = weeks) |>
> >   dplyr::mutate(survival = exp(-event_rate * week))
> >
> > ggplot(exp_curve) +
> >   aes(x = week, y = survival) +
> >   geom_area(fill = "steelblue", alpha = 0.4) +
> >   geom_line() +
> >   annotate(
> >     "rect",
> >     xmin = 0,
> >     xmax = mean_weeks,
> >     ymin = 0,
> >     ymax = 1,
> >     fill = NA,
> >     color = "black",
> >     linetype = "dashed"
> >   ) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Probability of survival"
> >   )
> > ```
> >
> > [![A falling survival curve against weeks from 0 to 50, with the area under it shaded. A dashed rectangle of height 1 runs from 0 to 10 weeks.](parametric-survival-models_files/figure-revealjs/exp-mean-rate-area-1.png)](parametric-survival-models_files/figure-revealjs/exp-mean-rate-area-1.png "Figure 1.2: Survival function of an exponential time with rate 0.1 per week. The dashed rectangle has area 10. The whole area under the curve is also 10, and the plot shows the part up to 50 weeks.")
> >
> > Figure 1.2: [Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) time with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 0.1 per week. The dashed rectangle has area 10. The whole area under the curve is also 10, and the plot shows the part up to 50 weeks.

> **NOTE:**
>
> **Theorem 1.3 (The exponential distribution is memoryless)** Suppose that $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}> 0$. Let $s$ and $t$ be nonnegative times. For a subject who survives past time $s$, the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of surviving more than $t$ longer is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a new subject survives past time $t$:
>
> $${{\Pr\mathopen{}\left(T > s + t \mid T > s\right)\mathclose{}}} = {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> \tag{1.8}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> &{{\Pr\mathopen{}\left(T > s + t \mid T > s\right)\mathclose{}}}
> \\
> &= \frac{{\Pr\mathopen{}\left(T > s + t,\ T > s\right)\mathclose{}}}{{\Pr\mathopen{}\left(T > s\right)\mathclose{}}}
> && \text{(conditional probability)}
> \\
> &= \frac{{\Pr\mathopen{}\left(T > s + t\right)\mathclose{}}}{{\Pr\mathopen{}\left(T > s\right)\mathclose{}}}
> && \text{(} T > s + t \text{ implies } T > s \text{)}
> \\
> &= \frac{\mathbb{S}(s + t)}{\mathbb{S}(s)}
> && \text{(definition of survival function)}
> \\
> &= \frac{\text{e}^{-{\lambda}(s + t)}}{\text{e}^{-{\lambda}s}}
> && \text{(exponential survival function)}
> \\
> &= \text{e}^{-{\lambda}(s + t) + {\lambda}s}
> && \text{(divide exponentials)}
> \\
> &= \text{e}^{-{\lambda}s - {\lambda}t + {\lambda}s}
> && \text{(distribute)}
> \\
> &= \text{e}^{-{\lambda}t}
> && \text{(} {-{\lambda}s} + {\lambda}s = 0 \text{)}
> \\
> &= \mathbb{S}(t)
> && \text{(exponential survival function)}
> \\
> &= {\Pr\mathopen{}\left(T > t\right)\mathclose{}}
> && \text{(definition of survival function)}
> \end{aligned}
> \tag{1.9}$$

> **NOTE:**
>
> **Example 1.3 (Remaining survival after 10 event-free weeks)** Suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ in weeks is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}= 0.1$. For a subject with no event in the first 10 weeks, the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of lasting at least 5 more weeks is:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(T > 15 \mid T > 10\right)\mathclose{}}}
> \\
> &= \frac{\text{e}^{-0.1 \cdot 15}}{\text{e}^{-0.1 \cdot 10}}
> && \text{(ratio of survival functions)}
> \\
> &= \frac{\text{e}^{-1.5}}{\text{e}^{-1}}
> && \text{(multiply)}
> \\
> &= \text{e}^{-0.5}
> && \text{(divide exponentials)}
> \\
> &\approx 0.6065
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.10}$$
>
> A new subject lasts 5 weeks with the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), as [Theorem 1.3](#thm-exp-memoryless) says:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T > 5\right)\mathclose{}}
> &= \text{e}^{-0.1 \cdot 5}
> && \text{(exponential survival function)}
> \\
> &= \text{e}^{-0.5}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.11}$$
>
> The 10 weeks already survived do not change the outlook. In [Figure 1.3](#fig-exp-memoryless), the two curves agree at every number of further weeks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > exp_surv <- function(t) exp(-0.1 * t)
> > weeks_survived <- 10
> > exp_surv_later <- function(t) {
> >   exp_surv(weeks_survived + t) / exp_surv(weeks_survived)
> > }
> > group_colors <- c("New subject" = "skyblue", "After 10 weeks" = "black")
> > group_lines <- c("New subject" = "solid", "After 10 weeks" = "dashed")
> >
> > ggplot() +
> >   geom_function(
> >     aes(color = "New subject", linetype = "New subject"),
> >     fun = exp_surv,
> >     linewidth = 2
> >   ) +
> >   geom_function(
> >     aes(color = "After 10 weeks", linetype = "After 10 weeks"),
> >     fun = exp_surv_later,
> >     linewidth = 1
> >   ) +
> >   scale_color_manual(values = group_colors) +
> >   scale_linetype_manual(values = group_lines) +
> >   xlim(0, 30) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Further weeks",
> >     y = "Probability of lasting that long",
> >     color = "",
> >     linetype = ""
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Probability of lasting longer against further weeks, from 0 to 30. A thick curve for new subjects falls from 1 to about 0.05. A dashed curve for subjects with 10 event-free weeks lies on top of it.](parametric-survival-models_files/figure-revealjs/exp-memoryless-curves-1.png)](parametric-survival-models_files/figure-revealjs/exp-memoryless-curves-1.png "Figure 1.3: Probability of lasting a further number of weeks when the event time is exponential with rate 0.1 per week. The curve for subjects with 10 event-free weeks is the same as the curve for new subjects.")
> >
> > Figure 1.3: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of lasting a further number of weeks when the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) 0.1 per week. The curve for subjects with 10 event-free weeks is the same as the curve for new subjects.

> **NOTE:**
>
> **Example 1.4 (A Weibull distribution with shape 2 is not memoryless (counterexample))** Now suppose that the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ in weeks has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2 and this [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), for $t \ge 0$:
>
> $$\mathbb{S}(t) = \text{e}^{-(0.1 t)^2}
> \tag{1.12}$$
>
> Its [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) [increases over time](https://morrison-lab.github.io/pds/distributions.html#cor-weibull-hazard-monotone). For a subject with no event in the first 10 weeks, the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of lasting at least 5 more weeks is:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(T > 15 \mid T > 10\right)\mathclose{}}}
> \\
> &= \frac{\text{e}^{-(0.1 \cdot 15)^2}}{\text{e}^{-(0.1 \cdot 10)^2}}
> && \text{(ratio of survival functions)}
> \\
> &= \frac{\text{e}^{-(1.5)^2}}{\text{e}^{-(1)^2}}
> && \text{(multiply)}
> \\
> &= \frac{\text{e}^{-2.25}}{\text{e}^{-1}}
> && \text{(square)}
> \\
> &= \text{e}^{-1.25}
> && \text{(divide exponentials)}
> \\
> &\approx 0.2865
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.13}$$
>
> For a new subject, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of lasting 5 weeks is larger:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T > 5\right)\mathclose{}}
> &= \text{e}^{-(0.1 \cdot 5)^2}
> && \text{(survival function)}
> \\
> &= \text{e}^{-(0.5)^2}
> && \text{(multiply)}
> \\
> &= \text{e}^{-0.25}
> && \text{(square)}
> \\
> &\approx 0.7788
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.14}$$
>
> The hazard has risen during the first 10 weeks, so a subject who has lasted that long is less likely to last 5 more. [Figure 1.4](#fig-weibull-not-memoryless) shows the gap at other numbers of further weeks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > weibull_surv <- function(t) exp(-(0.1 * t)^2)
> > weeks_survived <- 10
> > weibull_surv_later <- function(t) {
> >   weibull_surv(weeks_survived + t) / weibull_surv(weeks_survived)
> > }
> > group_colors <- c("New subject" = "skyblue", "After 10 weeks" = "black")
> > group_lines <- c("New subject" = "solid", "After 10 weeks" = "dashed")
> >
> > ggplot() +
> >   geom_function(
> >     aes(color = "New subject", linetype = "New subject"),
> >     fun = weibull_surv,
> >     linewidth = 2
> >   ) +
> >   geom_function(
> >     aes(color = "After 10 weeks", linetype = "After 10 weeks"),
> >     fun = weibull_surv_later,
> >     linewidth = 1
> >   ) +
> >   scale_color_manual(values = group_colors) +
> >   scale_linetype_manual(values = group_lines) +
> >   xlim(0, 30) +
> >   labs(
> >     x = "Further weeks",
> >     y = "Probability of lasting that long",
> >     color = "",
> >     linetype = ""
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Probability of lasting longer against further weeks, from 0 to 30. The curve for new subjects starts flat at 1 and nears 0 at 25 weeks. The dashed curve for subjects with 10 event-free weeks falls steeply from 1 and nears 0 at 15 weeks.](parametric-survival-models_files/figure-revealjs/weibull-not-memoryless-curves-1.png)](parametric-survival-models_files/figure-revealjs/weibull-not-memoryless-curves-1.png "Figure 1.4: Probability of lasting a further number of weeks when the event time has a Weibull distribution with shape 2. Subjects with 10 event-free weeks are less likely than new subjects to last any given number of further weeks.")
> >
> > Figure 1.4: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of lasting a further number of weeks when the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2. Subjects with 10 event-free weeks are less likely than new subjects to last any given number of further weeks.

> **NOTE:**
>
> **Theorem 1.4 (The standard error of the estimated hazard is the estimate divided by the square root of the number of events)** Suppose we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t) = {\lambda}$ of an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) by [the number of events divided by the follow-up time](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp), under the conditions given there. Let $d_i$ be 1 if we observe the event of person $i$ and 0 otherwise. Then the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{{\lambda}}$ from the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#rem-observed-information-se) is the estimated hazard divided by the square root of the number of observed events:
>
> $${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{{\lambda}}\right)\mathclose{}} = \frac{\hat{{\lambda}}}{\sqrt{\sum_{i=1}^nd_i}}
> \tag{1.15}$$

> **NOTE:**
>
> *Proof*. The [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) is the negative of the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of the [log-likelihood](../chapters/intro-to-survival-analysis.llms.md#eq-exp-cens-hess), and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is its [inverse](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) at ${\lambda}= \hat{{\lambda}}$:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{{\lambda}}\right)\mathclose{}}
> &= \sqrt{{\mathopen{}\left(-\ell''(\hat{{\lambda}})\right)\mathclose{}}^{-1}}
> \\ &= \sqrt{{\mathopen{}\left(\frac{1}{\hat{{\lambda}}^2} \sum_{i=1}^nd_i\right)\mathclose{}}^{-1}}
> \\ &\quad \text{(substitute the second derivative)}
> \\ &= \sqrt{\frac{\hat{{\lambda}}^2}{\sum_{i=1}^nd_i}}
> \\ &\quad \text{(invert the product)}
> \\ &= \frac{\hat{{\lambda}}}{\sqrt{\sum_{i=1}^nd_i}}
> \\ &\quad \text{(square root of a ratio, and $\hat{{\lambda}}> 0$)}
> \end{aligned}
> \tag{1.16}$$

> **NOTE:**
>
> **Example 1.5 (Watching longer without new events does not make the estimate relatively more precise)**
>
> Show R code
>
> ``` downlit
> exp_mle_data <- tibble::tibble(y = c(2, 5, 8, 10, 10), d = c(1, 1, 1, 0, 0))
> exp_events <- sum(exp_mle_data$d)
> exp_time <- sum(exp_mle_data$y)
> exp_time_events <- sum(exp_mle_data$y[exp_mle_data$d == 1])
> exp_mle <- exp_events / exp_time
> exp_time_longer <- exp_time + 2 * (20 - 10)
> exp_mle_longer <- exp_events / exp_time_longer
> ```
>
> Three of the [five people in the earlier example](../chapters/intro-to-survival-analysis.llms.md#exm-mle-exp) have the event, at 2, 5, and 8 years, and the other two are still event-free at 10 years. The estimated hazard is 0.0857 events per year. Its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{{\lambda}}\right)\mathclose{}} = 0.0857 / \sqrt{3} \approx 0.0495$ events per year, which is 58% of the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> Suppose the two event-free people had been followed for 20 years instead of 10, still without the event. The [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time would be $15 + 20 + 20 = 55$ years, and the estimate would fall to $3/55 \approx 0.0545$. Its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) would fall too, to $0.0545 / \sqrt{3} \approx 0.0315$, which is still 58% of the estimate.
>
> Relative to the estimate, the standard error is $1/\sqrt{\sum_{i=1}^nd_i}$, so only more events can make it smaller.

## 1.2 Weibull Distribution

The [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) generalizes the exponential distribution by introducing a shape parameter $p > 0$ alongside the scale parameter $\lambda > 0$ [\[2\]](#ref-kalbfleisch2011statistical). This flexibility allows the hazard rate to change monotonically over time, accommodating situations where risk increases or decreases as time elapses.

In the parametrization of Kalbfleisch and Prentice [\[2\]](#ref-kalbfleisch2011statistical), the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) for $t > 0$ is:

$$\mathbb{f}(t) \stackrel{\text{def}}{=}\lambda p (\lambda t)^{p-1} \text{e}^{-(\lambda t)^p} % <!-- check-informal-definitions: allow: the linked definition gives this distribution; this display fixes the parametrization -->
\tag{1.17}$$

The linked definition uses one symbol for $\lambda^p$.

[Figure 1.5](#fig-weibull-densities) shows how the shape $p$ changes the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf). For $p > 1$, the density rises from 0 to a peak and then falls. For $p \leq 1$, it falls from the start.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> weibull_densities <-
>   expand.grid(
>     t = seq(0.01, 2.5, by = 0.01),
>     p = c(0.25, 0.5, 1, 1.5, 2, 5)
>   ) |>
>   dplyr::mutate(
>     density = dweibull(t, shape = p, scale = 1),
>     p = factor(p)
>   )
> ggplot(weibull_densities) +
>   aes(x = t, y = density, color = p) +
>   geom_line() +
>   coord_cartesian(ylim = c(0, 3)) +
>   labs(x = "Time, t", y = "Density,\nf(t)", color = "p") +
>   theme(
>     axis.title.y = element_text(angle = 0),
>     legend.position = "bottom"
>   )
> ```
>
> [![Six Weibull density curves for t from 0 to 2.5, one for each shape p. The curves for p = 0.25, 0.5, and 1 fall from the start, and the first two shoot up near t = 0. The curves for p = 1.5, 2, and 5 start at 0, rise to a peak, and fall. The curve for p = 5 has the tallest and narrowest peak, near t = 1.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-1-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-1-1.png "Figure 1.5: Density functions of six Weibull distributions with \lambda = 1 and different shapes p. The vertical axis stops at 3, because the density grows without bound near t = 0 if p < 1.")
>
> Figure 1.5: [Density functions](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of six [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$ and different shapes $p$. The vertical axis stops at 3, because the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) grows without [bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-bounded) near $t = 0$ if $p < 1$.

> **NOTE:**
>
> **Theorem 1.5 (The Weibull survival function is the exponential of a negative power of time)** Suppose that $T$ has the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ in [Equation 1.17](#eq-weibull-density). For $t \ge 0$, its [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is:
>
> $$\mathbb{S}(t) = \text{e}^{-(\lambda t)^p}
> \tag{1.18}$$

> **NOTE:**
>
> *Proof*. Here, $\mathbb{F}$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) of $T$:
>
> $$\begin{aligned}
> \mathbb{F}(t)
> &= \int_{u=0}^{t} \mathbb{f}(u) \, du
> && \text{(integrate the density function)}
> \\
> &= \int_{u=0}^{t} \lambda p (\lambda u)^{p-1} \text{e}^{-(\lambda u)^p} \, du
> && \text{(Weibull density)}
> \\
> &= \mathopen{}\left[-\text{e}^{-(\lambda u)^p}\right]\mathclose{}_{u=0}^{t}
> && \text{(antiderivative)}
> \\
> &= -\text{e}^{-(\lambda t)^p} + 1
> && \text{(evaluate at both ends)}
> \\
> &= 1 - \text{e}^{-(\lambda t)^p}
> && \text{(reorder)}
> \end{aligned}
> \tag{1.19}$$
>
> Then find the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn):
>
> $$\begin{aligned}
> \mathbb{S}(t)
> &= 1 - \mathbb{F}(t)
> && \text{(survival function from the CDF)}
> \\
> &= 1 - \mathopen{}\left(1 - \text{e}^{-(\lambda t)^p}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivation step, not a deviation -->
> && \text{(substitute the CDF)}
> \\
> &= \text{e}^{-(\lambda t)^p}
> && \text{(simplify)}
> \end{aligned}
> \tag{1.20}$$

> **NOTE:**
>
> **Example 1.6 (Relapse-free fraction for three Weibull shapes)** Suppose that the time to relapse in months has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 0.1$. At 10 months, [Theorem 1.5](#thm-weibull-survfn) gives:
>
> $$\begin{aligned}
> \mathbb{S}(10)
> &= \text{e}^{-(0.1 \cdot 10)^p}
> && \text{(Weibull survival function)}
> \\
> &= \text{e}^{-1^p}
> && \text{(multiply)}
> \\
> &= \text{e}^{-1}
> && \text{(1 to any power is 1)}
> \\
> &\approx 0.37
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.21}$$
>
> This value does not depend on $p$. In [Figure 1.6](#fig-exm-weibull-survfn), all three curves therefore meet at 10 months.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > survfn_shapes <- c(0.5, 1, 2)
> > survfn_months <- seq(0, 25, by = 0.1)
> > weibull_survival <-
> >   tidyr::expand_grid(shape = survfn_shapes, month = survfn_months) |>
> >   dplyr::mutate(
> >     survival = exp(-(0.1 * month)^shape),
> >     shape = factor(shape)
> >   )
> > meeting_height <- exp(-1)
> >
> > ggplot(weibull_survival) +
> >   aes(x = month, y = survival) +
> >   geom_line(aes(color = shape, linetype = shape)) +
> >   annotate("point", x = 10, y = meeting_height, size = 3) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Time since treatment (months)",
> >     y = "Probability of no relapse",
> >     color = "p",
> >     linetype = "p"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three falling survival curves against months from 0 to 25, for shapes 0.5, 1 and 2. The curve for shape 0.5 drops fastest at first and slowest later. The curve for shape 2 does the opposite. All three cross at a dot at 10 months, near 0.37.](parametric-survival-models_files/figure-revealjs/exm-weibull-survfn-curves-1.png)](parametric-survival-models_files/figure-revealjs/exm-weibull-survfn-curves-1.png "Figure 1.6: Survival functions of three Weibull distributions with different shapes p, all with \lambda = 0.1 per month. The dot is at 10 months.")
> >
> > Figure 1.6: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of three [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with different shapes $p$, all with $\lambda = 0.1$ per month. The dot is at 10 months.

> **NOTE:**
>
> **Theorem 1.6 (The Weibull cumulative hazard is a power of time)** Suppose that $T$ has the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ in [Equation 1.17](#eq-weibull-density). For $t \ge 0$, its [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is:
>
> $${\mathbb{H}}(t) = (\lambda t)^p
> \tag{1.22}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{H}}(t)
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{\text{e}^{-(\lambda t)^p}\right\}\mathclose{}}
> && \text{(Weibull survival function)}
> \\
> &= -\mathopen{}\left(-(\lambda t)^p\right)\mathclose{}
> && \text{(log undoes the exponential)}
> \\
> &= (\lambda t)^p
> && \text{(multiply the two minus signs)}
> \end{aligned}
> \tag{1.23}$$
>
> The first step solves the [survival function written with the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz) for the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz). The second step uses [Theorem 1.5](#thm-weibull-survfn).

> **NOTE:**
>
> **Example 1.7 (Cumulative hazard of relapse for three Weibull shapes)** In [Example 1.6](#exm-weibull-survfn), take the time 20 months. [Theorem 1.6](#thm-weibull-cuhaz) gives:
>
> $$\begin{aligned}
> {\mathbb{H}}(20)
> &= (0.1 \cdot 20)^p
> && \text{(Weibull cumulative hazard)}
> \\
> &= 2^p
> && \text{(multiply)}
> \end{aligned}
> \tag{1.24}$$
>
> [Figure 1.7](#fig-exm-weibull-cuhaz) shows this value at the right end of each curve.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > cuhaz_shapes <- c(0.5, 1, 2)
> > cuhaz_months <- seq(0, 20, by = 0.1)
> > weibull_cuhaz <-
> >   tidyr::expand_grid(shape = cuhaz_shapes, month = cuhaz_months) |>
> >   dplyr::mutate(
> >     cuhaz = (0.1 * month)^shape,
> >     shape = factor(shape)
> >   )
> >
> > ggplot(weibull_cuhaz) +
> >   aes(x = month, y = cuhaz, color = shape, linetype = shape) +
> >   geom_line() +
> >   labs(
> >     x = "Time since treatment (months)",
> >     y = "Cumulative hazard of relapse",
> >     color = "p",
> >     linetype = "p"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three rising cumulative hazard curves against months from 0 to 20. The curve for shape 0.5 bends downward and ends near 1.4. The curve for shape 1 is a straight line that ends at 2. The curve for shape 2 bends upward and ends at 4.](parametric-survival-models_files/figure-revealjs/exm-weibull-cuhaz-curves-1.png)](parametric-survival-models_files/figure-revealjs/exm-weibull-cuhaz-curves-1.png "Figure 1.7: Cumulative hazards of relapse for three Weibull distributions with different shapes p, all with \lambda = 0.1 per month.")
> >
> > Figure 1.7: [Cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse for three [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with different shapes $p$, all with $\lambda = 0.1$ per month.
>
> At 20 months, the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is:
>
> - 1.41 for $p = 0.5$
> - 2 for $p = 1$
> - 4 for $p = 2$

> **NOTE:**
>
> **Theorem 1.7 (The Weibull hazard is a constant times a power of time)** Suppose that $T$ has the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ in [Equation 1.17](#eq-weibull-density). For $t > 0$, its [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is:
>
> $${\mathbb{h}}(t) = \lambda p (\lambda t)^{p-1}
> \tag{1.25}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{h}}(t)
> &= \frac{d }{d t} {\mathbb{H}}(t)
> && \text{(differentiate the cumulative hazard)}
> \\
> &= \frac{d }{d t} \mathopen{}\left((\lambda t)^p\right)\mathclose{}
> && \text{(Weibull cumulative hazard)}
> \\
> &= p (\lambda t)^{p-1} \cdot\lambda
> && \text{(power rule and chain rule)}
> \\
> &= \lambda p (\lambda t)^{p-1}
> && \text{(reorder the factors)}
> \end{aligned}
> \tag{1.26}$$
>
> The first step holds because the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) of the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard). The second step uses [Theorem 1.6](#thm-weibull-cuhaz).

> **NOTE:**
>
> **Example 1.8 (Evaluating Weibull hazards under three shape parameters)** Consider a clinical trial that follows patients from the end of cancer [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) to relapse, with time $t$ in months. Suppose the time to relapse has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 0.1$. Put this value into the [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in [Theorem 1.7](#thm-weibull-haz). For three shapes $p$, the result is:
>
> $${\mathbb{h}}(t) =
> \begin{cases}
> 0.05 (0.1 t)^{-0.5} & \text{if } p = 0.5 \\
> 0.1 & \text{if } p = 1 \\
> 0.02 t & \text{if } p = 2
> \end{cases}
> \tag{1.27}$$
>
> [Figure 1.8](#fig-weibull-haz-relapse) plots the three [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in [Equation 1.27](#eq-weibull-haz-three-shapes), and [Table 1.2](#tbl-weibull-haz-relapse) lists their values at three times.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > relapse_months <- seq(0.1, 12, by = 0.1)
> > relapse_shapes <- c(0.5, 1, 2)
> > tidyr::expand_grid(shape = relapse_shapes, time = relapse_months) |>
> >   dplyr::mutate(
> >     hazard = eha::hweibull(time, shape = shape, scale = 10),
> >     shape = factor(shape)
> >   ) |>
> >   ggplot() +
> >   aes(x = time, y = hazard, color = shape, linetype = shape) +
> >   geom_line() +
> >   labs(
> >     x = "Time since treatment (months)",
> >     y = "Hazard of relapse, h(t)\n(events per month)",
> >     color = "p",
> >     linetype = "p"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three curves of the relapse hazard against months since treatment, from 0 to 12. The curve for shape 0.5 falls steeply and then levels off. The curve for shape 1 is flat at 0.1. The curve for shape 2 is a straight line that rises from 0.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-2-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-2-1.png "Figure 1.8: Hazards of relapse for three Weibull distributions with different shapes p, all with \lambda = 0.1 per month.")
> >
> > Figure 1.8: [Hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of relapse for three [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with different shapes $p$, all with $\lambda = 0.1$ per month.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > relapse_times <- c(1, 6, 12)
> > tidyr::expand_grid(shape = relapse_shapes, time = relapse_times) |>
> >   dplyr::mutate(
> >     hazard = eha::hweibull(time, shape = shape, scale = 10),
> >     time = paste("Month", time)
> >   ) |>
> >   tidyr::pivot_wider(names_from = time, values_from = hazard) |>
> >   dplyr::rename(`Shape p` = shape) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Shape p | Month 1 | Month 6 | Month 12 |
> > |--------:|--------:|--------:|---------:|
> > |     0.5 |  0.1581 |  0.0645 |   0.0456 |
> > |     1.0 |  0.1000 |  0.1000 |   0.1000 |
> > |     2.0 |  0.0200 |  0.1200 |   0.2400 |
> >
> > Table 1.2: [Hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of relapse, in [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) per month, at three times.
>
> - $p = 0.5$: the hazard is highest right after treatment and declines over time.
> - $p = 1$: the hazard is the same at every time.
> - $p = 2$: the hazard rises in a straight line.

> **NOTE:**
>
> [Theorem 1.8](#thm-weibull-scale-mean) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) in terms of the [gamma function](https://morrison-lab.github.io/mds/calculus-ftc.html#def-gamma-function) $\Gamma$. Recall from calculus:
>
> - $\Gamma(t) \stackrel{\text{def}}{=}\int_{u=0}^{\infty} u^{t-1} \text{e}^{-u} \, du$ for $t > 0$.
>
> - $\Gamma(t + 1) = t \, \Gamma(t)$ for $t > 0$, by [integration by parts](https://en.wikipedia.org/wiki/Integration_by_parts):
>
>   $$\begin{aligned}
>   \Gamma(t + 1)
>   &= \int_{u=0}^{\infty} u^{t} \text{e}^{-u} \, du
>   \\
>   &\quad \text{(definition of } \Gamma\text{)}
>   \\
>   &= \mathopen{}\left[-u^{t} \text{e}^{-u}\right]\mathclose{}_{u=0}^{\infty} + \int_{u=0}^{\infty} t u^{t-1} \text{e}^{-u} \, du
>   \\
>   &\quad \text{(by parts)}
>   \\
>   &= \int_{u=0}^{\infty} t u^{t-1} \text{e}^{-u} \, du
>   \\
>   &\quad \text{(first term is 0)}
>   \\
>   &= t \int_{u=0}^{\infty} u^{t-1} \text{e}^{-u} \, du
>   \\
>   &\quad \text{(factor out } t \text{)}
>   \\
>   &= t \, \Gamma(t)
>   \\
>   &\quad \text{(definition of } \Gamma\text{)}
>   \end{aligned}
>   \tag{1.28}$$
>
>   The first term is 0 because $u^{t} \text{e}^{-u}$ [tends to](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) 0 as $u \to 0$ and as $u \to \infty$.
>
> - $\Gamma(t) = (t-1)!$ for [positive integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-positive-integer) $t$. [Equation 1.28](#eq-gamma-recursion) gives this one, starting from $\Gamma(1) = 1$.
>
> - The R function [`gamma()`](https://rdrr.io/r/base/Special.html) computes it.
>
> [Figure 1.9](#fig-gamma-factorials) plots it.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > gamma_points <- tibble::tibble(t = 1:5, value = gamma(t))
> > ggplot(gamma_points) +
> >   aes(x = t, y = value) +
> >   geom_function(fun = gamma) +
> >   geom_point() +
> >   expand_limits(y = 0) +
> >   labs(x = "Argument, t", y = "Gamma function,\nΓ(t)") +
> >   theme(axis.title.y = element_text(angle = 0))
> > ```
> >
> > [![The Gamma function for t from 1 to 5. The curve is nearly flat at about 1 between t = 1 and t = 2, and then climbs steeply to 24 at t = 5. Points mark the values 1, 1, 2, 6, and 24 at the whole numbers.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-4-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-4-1.png "Figure 1.9: The Gamma function, with dots at (t-1)! for each positive integer t.")
> >
> > Figure 1.9: The [Gamma function](https://morrison-lab.github.io/mds/calculus-ftc.html#def-gamma-function), with dots at $(t-1)!$ for each [positive integer](https://morrison-lab.github.io/mcs/chapters/sets.html#def-positive-integer) $t$.

> **NOTE:**
>
> **Theorem 1.8 (The Weibull mean is a gamma function value divided by the rate)** Suppose that $T$ has the [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}(t)$ in [Equation 1.17](#eq-weibull-density). Then its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}$ is:
>
> $${\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} = \frac{1}{\lambda} \, \Gamma\mathopen{}\left(1 + \frac{1}{p}\right)\mathclose{}
> \tag{1.29}$$

> **NOTE:**
>
> *Proof*. In the third step, substitute $u = (\lambda t)^p$. Then $t = u^{1/p} / \lambda$ and $dt = \frac{1}{\lambda p} u^{1/p - 1} \, du$.
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \int_{t=0}^{\infty} \mathbb{S}(t) \, dt
> && \text{(mean from survival)}
> \\
> &= \int_{t=0}^{\infty} \text{e}^{-(\lambda t)^p} \, dt
> && \text{(Weibull survival function)}
> \\
> &= \frac{1}{\lambda p} \int_{u=0}^{\infty} u^{1/p - 1} \text{e}^{-u} \, du
> && \text{(substitute } u = (\lambda t)^p \text{)}
> \\
> &= \frac{1}{\lambda} \cdot\frac{1}{p} \, \Gamma\mathopen{}\left(\frac{1}{p}\right)\mathclose{}
> && \text{(definition of the gamma function)}
> \\
> &= \frac{1}{\lambda} \, \Gamma\mathopen{}\left(1 + \frac{1}{p}\right)\mathclose{}
> && \text{(} a \, \Gamma(a) = \Gamma(1 + a) \text{)}
> \end{aligned}
> \tag{1.30}$$
>
> The first step uses the [mean as an integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean). The second step uses [Theorem 1.5](#thm-weibull-survfn). The fourth step replaces the integral with a value of the [gamma function](https://morrison-lab.github.io/mds/calculus-ftc.html#def-gamma-function).

> **NOTE:**
>
> **Example 1.9 (Mean time to relapse for shape 2)** In [Example 1.6](#exm-weibull-survfn), take the shape $p = 2$. [Theorem 1.8](#thm-weibull-scale-mean) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) time to relapse:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[T\right]\mathclose{}}
> &= \frac{1}{0.1} \, \Gamma\mathopen{}\left(1 + \frac{1}{2}\right)\mathclose{}
> && \text{(Weibull mean)}
> \\
> &= 10 \, \Gamma(1.5)
> && \text{(simplify)}
> \\
> &\approx 8.86
> && \text{(evaluate the gamma function)}
> \end{aligned}
> \tag{1.31}$$
>
> [Figure 1.10](#fig-exm-weibull-scale-mean) shows how the mean changes with the shape.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > weibull_mean <- function(shape) gamma(1 + 1 / shape) / 0.1
> > mean_at_two <- weibull_mean(2)
> >
> > ggplot() +
> >   geom_function(fun = weibull_mean) +
> >   annotate("point", x = 2, y = mean_at_two, size = 3) +
> >   xlim(0.5, 5) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Shape, p",
> >     y = "Mean time to relapse (months)"
> >   )
> > ```
> >
> > [![The mean time to relapse in months against the shape from 0.5 to 5. The curve falls from 20 at shape 0.5 to 10 at shape 1, is lowest near shape 2, and then rises slowly. A dot marks shape 2, at about 8.9 months.](parametric-survival-models_files/figure-revealjs/exm-weibull-scale-mean-curve-1.png)](parametric-survival-models_files/figure-revealjs/exm-weibull-scale-mean-curve-1.png "Figure 1.10: Mean of a Weibull distribution with \lambda = 0.1 per month, for shapes p from 0.5 to 5. The dot is at p = 2.")
> >
> > Figure 1.10: [Mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 0.1$ per month, for shapes $p$ from 0.5 to 5. The dot is at $p = 2$.
>
> The dot is at a mean of 8.86 months.

### 1.2.1 Properties of Weibull hazard functions

> **NOTE:**
>
> **Exercise 1.1 (Direction of the Weibull hazard)** Suppose $T$ has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape parameter $p$. Its [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is in [Theorem 1.7](#thm-weibull-haz).
>
> Find the values of $p$ for which the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) increases over time, stays constant, or decreases.

> **NOTE:**
>
> *Solution 1.1* (Direction of the Weibull hazard). First bring the [powers](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of $t$ together in the [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard):
>
> $$\begin{aligned}
> {\mathbb{h}}(t)
> &= \lambda p (\lambda t)^{p-1}
> && \text{(Weibull hazard)}
> \\
> &= \lambda p \lambda^{p-1} t^{p-1}
> && \text{(power of a product)}
> \\
> &= p \lambda^p t^{p-1}
> && \text{(combine the powers of } \lambda \text{)}
> \end{aligned}
> \tag{1.32}$$
>
> Then [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative):
>
> $$\begin{aligned}
> \frac{d {\mathbb{h}}(t)}{d t}
> &= \frac{d \mathopen{}\left(p \lambda^p t^{p-1}\right)\mathclose{}}{d t}
> && \text{(substitute the hazard)}
> \\
> &= p \lambda^p (p-1) t^{p-2}
> && \text{(power rule)}
> \end{aligned}
> \tag{1.33}$$
>
> The factors $p$, $\lambda^p$, and $t^{p-2}$ are positive for $t > 0$, so the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) has the same sign as $p - 1$:
>
> - $p > 1$: the derivative is positive, and the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) increases.
> - $p = 1$: the derivative is 0, and the hazard is the constant $\lambda$. The [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) is then the [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with that constant hazard.
> - $p < 1$: the derivative is negative, and the hazard decreases.
>
> Two facts in this list also appear as separate [results](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-result): [the direction of the hazard](https://morrison-lab.github.io/pds/distributions.html#cor-weibull-hazard-monotone) and [the exponential special case](https://morrison-lab.github.io/pds/distributions.html#cor-weibull-exponential). Those results use one symbol for $\lambda^p$.

> **NOTE:**
>
> **Exercise 1.2** Verify the calculations in [Example 1.8](#exm-weibull-props).

> **NOTE:**
>
> **Exercise 1.3** In the setting of [Example 1.8](#exm-weibull-props), explain how the shape parameter $p$ affects [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves.

> **NOTE:**
>
> **Theorem 1.9 (The Weibull log cumulative hazard is linear in log time)** If $T$ has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) in [Equation 1.17](#eq-weibull-density), then its [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) is a [linear function](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) of ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ for $t > 0$, with [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $p$:
>
> $${\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}} = p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}
> \tag{1.34}$$

> **NOTE:**
>
> *Proof*. [Theorem 1.6](#thm-weibull-cuhaz) gives the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz). Take its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log):
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{(\lambda t)^p\right\}\mathclose{}}
> && \text{(Weibull cumulative hazard)}
> \\
> &= p {\operatorname{log}\mathopen{}\left\{\lambda t\right\}\mathclose{}}
> && \text{(logarithm of a power)}
> \\
> &= p \mathopen{}\left({\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}\right)\mathclose{}
> && \text{(logarithm of a product)}
> \\
> &= p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}
> && \text{(distribute)}
> \end{aligned}
> \tag{1.35}$$

> **NOTE:**
>
> **Example 1.10 (Log cumulative hazards of relapse)** [Figure 1.11](#fig-weibull-log-cuhaz) plots the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of the three relapse models in [Example 1.8](#exm-weibull-props). Each [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) is a straight line, as [Theorem 1.9](#thm-weibull-props) says, and its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is the shape parameter $p$. The three lines cross at $t = 10$ months. There $\lambda t = 1$, so the cumulative hazard is 1 for every $p$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > log_months <- seq(-1, 4, by = 0.5)
> > log_cuhaz_shapes <- c(0.5, 1, 2)
> > tidyr::expand_grid(shape = log_cuhaz_shapes, log_time = log_months) |>
> >   dplyr::mutate(
> >     time = exp(log_time),
> >     cuhaz = eha::Hweibull(time, shape = shape, scale = 10),
> >     log_cuhaz = log(cuhaz),
> >     shape = factor(shape)
> >   ) |>
> >   ggplot() +
> >   aes(x = log_time, y = log_cuhaz, color = shape, linetype = shape) +
> >   geom_line() +
> >   labs(
> >     x = "Log time, log(t)",
> >     y = "Log cumulative hazard, log H(t)",
> >     color = "p",
> >     linetype = "p"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three rising straight lines of the log cumulative hazard against log time. The line for shape 0.5 is the least steep, and the line for shape 2 is the steepest. All three cross where the log cumulative hazard is 0.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-5-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 1.11: Log cumulative hazards of relapse against log time in months, for three Weibull distributions with different shapes p, all with \lambda = 0.1 per month.")
> >
> > Figure 1.11: [Log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) of relapse against log time in months, for three [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with different shapes $p$, all with $\lambda = 0.1$ per month.

> **NOTE:**
>
> **Exercise 1.4 (Weibull parameters from a line)** Suppose $T$ has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull), and the [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) of its [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) against ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ is the line
>
> $${\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}} = -3 + 1.5 {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}.
> \tag{1.36}$$
>
> Find $p$ and $\lambda$.

> **NOTE:**
>
> *Solution 1.2* (Weibull parameters from a line). Compare [Equation 1.36](#eq-weibull-line-example) with [Equation 1.34](#eq-weibull-log-cuhaz). The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is $p = 1.5$. The constant term is $p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} = -3$. Solve it for $\lambda$:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}
> &= \frac{-3}{p}
> && \text{(divide by } p \text{)}
> \\
> &= \frac{-3}{1.5}
> && \text{(substitute } p = 1.5 \text{)}
> \\
> &= -2
> && \text{(divide)}
> \\
> \lambda
> &= \text{e}^{-2}
> && \text{(exponentiate both sides)}
> \\
> &\approx 0.135
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.37}$$

The Weibull distribution provides more flexibility than the exponential. [Figure 1.12](#fig-exm-weibull-hazards) shows some Weibull hazard functions, with $\lambda = 1$ and $p$ varying:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> shapes <- c(0.25, 0.5, 1, 1.5, 2)
> times <- seq(0.02, 2.5, by = 0.02)
> tidyr::expand_grid(shape = shapes, time = times) |>
>   dplyr::mutate(
>     hazard = eha::hweibull(time, shape = shape, scale = 1),
>     shape = factor(shape)
>   ) |>
>   ggplot() +
>   aes(x = time, y = hazard, color = shape) +
>   geom_line() +
>   labs(x = "Time (t)", y = "Hazard, h(t)", color = "p") +
>   theme(legend.position = "bottom")
> ```
>
> [![Five curves of the hazard h(t) against time t from 0 to 2.5, one for each shape p. The curves for p = 0.25 and 0.5 fall, the curve for p = 1 is flat at 1, and the curves for p = 1.5 and 2 rise from 0.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-6-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-6-1.png "Figure 1.12: Hazard functions of five Weibull distributions with \lambda = 1. Their shapes p are 0.25, 0.5, 1, 1.5, and 2. The hazard falls over time when p < 1 and rises when p > 1.")
>
> Figure 1.12: [Hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of five [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$. Their shapes $p$ are 0.25, 0.5, 1, 1.5, and 2. The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) falls over time when $p < 1$ and rises when $p > 1$.

------------------------------------------------------------------------

[Figure 1.13](#fig-surv-weibull) shows the [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of the same [distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> shapes <- c(0.25, 0.5, 1, 1.5, 2)
> times <- seq(0, 2.5, by = 0.01)
> tidyr::expand_grid(shape = shapes, time = times) |>
>   dplyr::mutate(
>     survival = pweibull(
>       time,
>       shape = shape, scale = 1, lower.tail = FALSE
>     ),
>     shape = factor(shape)
>   ) |>
>   ggplot() +
>   aes(x = time, y = survival, color = shape) +
>   geom_line() +
>   labs(x = "Time (t)", y = "Survival probability, S(t)", color = "p") +
>   theme(legend.position = "bottom")
> ```
>
> [![Five falling curves of survival probability against time t from 0 to 2.5, one for each shape p. All start at 1 and cross at time 1, where they are about 0.37. The curve for p = 0.25 drops fastest before time 1 and is highest after it. The curve for p = 2 does the opposite.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-7-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-7-1.png "Figure 1.13: Survival functions of five Weibull distributions with \lambda = 1. Their shapes p are 0.25, 0.5, 1, 1.5, and 2. All five curves cross at t = 1.")
>
> Figure 1.13: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of five [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$. Their shapes $p$ are 0.25, 0.5, 1, 1.5, and 2. All five curves cross at $t = 1$.

## 1.3 Exponential Regression

> **NOTE:**
>
> **Definition 1.1 (Exponential regression model)** An **exponential regression model** for an event time $T$ with [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ assumes that, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) whose [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is the exponentiated [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $${\mathbb{h}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}},
> \quad \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \tag{1.38}$$

> **NOTE:**
>
> **Example 1.11 (Exponential regression with one binary covariate)** Let $x_1 = 1$ for patients on a standard treatment and $x_1 = 0$ for patients on a new treatment, and suppose $\beta_0 = {\operatorname{log}\mathopen{}\left\{0.025\right\}\mathclose{}}$ and $\beta_1 = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}$, with time measured in weeks. By [Equation 1.38](#eq-exp-reg-haz):
>
> $$\begin{aligned}
> {\mathbb{h}}(t \mid x_1 = 0)
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> && \text{(exponential regression hazard with } x_1 = 0 \text{)} \\
> &= 0.025
> && \text{(} {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{0.025\right\}\mathclose{}}\right\}\mathclose{}} = 0.025 \text{)} \\
> {\mathbb{h}}(t \mid x_1 = 1)
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1\right\}\mathclose{}}
> && \text{(exponential regression hazard with } x_1 = 1 \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} \cdot {\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}
> && \text{(product rule for exponentials)} \\
> &= 0.025 \cdot 4
> && \text{(evaluate each factor)} \\
> &= 0.1
> && \text{(multiply)}
> \end{aligned}$$
>
> Each group’s mean event time is the reciprocal of its hazard rate, as derived in [Section 1.1](#sec-psm-exp-dist): $1/0.025 = 40$ weeks on the new treatment and $1/0.1 = 10$ weeks on the standard treatment.

Exponential regression models the hazard rate using a log [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function). This model uses a log link as in a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) or rate outcomes.

> **NOTE:**
>
> **Theorem 1.10 (The baseline hazard in exponential regression is constant)** In an [exponential regression model](#def-exp-reg) with [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0$, the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) has the same value at every time $t \ge 0$:
>
> $${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> \tag{1.39}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> &= {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the baseline hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}})\right\}\mathclose{}}
> \\ &\quad \text{(exponential regression model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0 + \beta_1 \cdot 0 + \dots + \beta_p \cdot 0\right\}\mathclose{}}
> \\ &\quad \text{(linear predictor at } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> \\ &\quad \text{(terms with a factor of 0 vanish)}
> \end{aligned}
> \tag{1.40}$$

> **NOTE:**
>
> **Example 1.12 (Baseline hazard in the two-treatment model)**
>
> The model in [Example 1.11](#exm-exp-reg) has $\beta_0 = {\operatorname{log}\mathopen{}\left\{0.025\right\}\mathclose{}}$. [Theorem 1.10](#thm-exp-reg-base-haz) gives its [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) per week:
>
> $$\begin{aligned}
> {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{0.025\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(exponential regression baseline hazard)}
> \\
> &= 0.025
> && \text{(the exponential undoes the log)}
> \end{aligned}
> \tag{1.41}$$
>
> This value is the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the patients on the new [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), who have $x_1 = 0$.

> **NOTE:**
>
> **Theorem 1.11 (The hazard ratio in exponential regression is constant over time)** In an [exponential regression model](#def-exp-reg), the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ has the same value at every time $t \ge 0$:
>
> $$\text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} \cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.42}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}}
> && \text{(definition of the hazard ratio)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}}
> && \text{(exponential regression model)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}
> && \text{(quotient rule for exponentials)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(linear predictors)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} \cdot\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(collect the common factor } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{1.43}$$
>
> The last line does not contain $t$. So the model has [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha).

> **NOTE:**
>
> **Example 1.13 (Hazard ratio in the two-treatment model)** The model in [Example 1.11](#exm-exp-reg) has $\beta_1 = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}$. [Theorem 1.11](#thm-exp-reg-hr) gives the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) for the standard [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) compared with the new one:
>
> $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}(t \mid 1 : 0)
> &= {\operatorname{exp}\mathopen{}\left\{{\mathopen{}\left(1 - 0\right)\mathclose{}} \cdot{\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(exponential regression hazard ratio)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(subtract, then multiply by 1)}
> \\
> &= 4
> && \text{(the exponential undoes the log)}
> \end{aligned}
> \tag{1.44}$$
>
> In [Figure 1.14](#fig-exp-reg-hr), the two [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) are horizontal lines. The one for the standard treatment is 4 times as high at every time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > base_hazard <- 0.025
> > hazard_ratio <- 4
> > treatment_hazards <-
> >   tibble::tribble(
> >     ~treatment, ~hazard,
> >     "New", base_hazard,
> >     "Standard", base_hazard * hazard_ratio
> >   )
> >
> > ggplot(treatment_hazards) +
> >   geom_hline(aes(yintercept = hazard, color = treatment, linetype = treatment)) +
> >   xlim(0, 40) +
> >   ylim(0, 0.12) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Hazard (per week)",
> >     color = "Treatment",
> >     linetype = "Treatment"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two horizontal lines, hazard per week against weeks from 0 to 40. The line for the standard treatment is at 0.1. The line for the new treatment is at 0.025.](parametric-survival-models_files/figure-revealjs/exp-reg-flat-hazards-1.png)](parametric-survival-models_files/figure-revealjs/exp-reg-flat-hazards-1.png "Figure 1.14: Hazards of patients on two treatments in an exponential regression model. The model is the one in Example 1.11.")
> >
> > Figure 1.14: [Hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of patients on two [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in an [exponential regression model](#def-exp-reg). The model is the one in [Example 1.11](#exm-exp-reg).

## 1.4 Accelerated Failure Time

In a [proportional hazards (PH) model](../chapters/proportional-hazards-models.llms.md#def-ph-model), the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) multiply the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) by the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. That one assumption also fixes the [cumulative hazard](../chapters/proportional-hazards-models.llms.md#thm-ph-cuhaz) and the [survival function](../chapters/proportional-hazards-models.llms.md#thm-ph-surv):

$$\begin{aligned}
{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} \cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
\\
{{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}
\\
{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
\end{aligned}
\tag{1.45}$$

An alternative modeling framework is the **Accelerated Failure Time (AFT)** model. Rather than multiplying the hazard rate, covariates accelerate or decelerate the progression of time itself.

> **NOTE:**
>
> **Definition 1.2 (Acceleration factor)**
>
> Let $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_1 x_1 + \dots + \beta_p x_p$ for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with no [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **acceleration factor** for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, denoted ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of that linear predictor [\[3, p. 394\]](#ref-klein2003survival):
>
> $${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}
> \tag{1.46}$$

> **NOTE:**
>
> **Example 1.14 (Computing an acceleration factor)** Suppose there is one [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), with [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_1 = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$. A subject has $x_1 = 2$. Then the subject’s [acceleration factor](#def-acceleration-factor) is:
>
> $$\begin{aligned}
> {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}
> && \text{(definition of the acceleration factor)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1 x_1\right\}\mathclose{}}
> && \text{(one covariate, no intercept term)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{2 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(substitute)}
> \\
> &= {\mathopen{}\left({\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}\right\}\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(power of an exponential)}
> \\
> &= 2^2
> && \text{(exponential of a logarithm)}
> \\
> &= 4
> && \text{(square)}
> \end{aligned}
> \tag{1.47}$$
>
> [Figure 1.15](#fig-acceleration-factor) shows the acceleration factor at other values of $x_1$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > accel_coef <- log(2)
> > accel_factor <- function(x) exp(accel_coef * x)
> > subject_x <- 2
> > subject_accel <- accel_factor(subject_x)
> >
> > ggplot() +
> >   geom_function(fun = accel_factor) +
> >   annotate("point", x = subject_x, y = subject_accel, size = 3) +
> >   xlim(-2, 3) +
> >   labs(
> >     x = "Covariate",
> >     y = "Acceleration factor"
> >   )
> > ```
> >
> > [![A rising curve of the acceleration factor against the covariate from -2 to 3. It passes through 1 where the covariate is 0, and a dot marks the height 4 where the covariate is 2.](parametric-survival-models_files/figure-revealjs/acceleration-factor-curve-1.png)](parametric-survival-models_files/figure-revealjs/acceleration-factor-curve-1.png "Figure 1.15: The acceleration factor for one covariate with coefficient {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}. It doubles each time the covariate goes up by 1. The dot marks a subject whose covariate is 2.")
> >
> > Figure 1.15: The [acceleration factor](#def-acceleration-factor) for one [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) with [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) ${\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$. It doubles each time the covariate goes up by 1. The dot marks a subject whose covariate is 2.

> **NOTE:**
>
> **Definition 1.3 (Accelerated failure time model, AFT model)** An **accelerated failure time model** (also called an **AFT model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for a time $T$ in which the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) ${\mathbb{S}_0}$, evaluated at the time multiplied by the [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ [\[3, p. 394\]](#ref-klein2003survival), [\[4\]](#ref-wikipedia_aft):
>
> $${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \stackrel{\text{def}}{=}{{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> \tag{1.48}$$

The [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {{\Pr\mathopen{}\left(T > t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}}$.

The [acceleration factor](#def-acceleration-factor) says how fast time passes for a subject with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, compared with a [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) subject:

- ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} > 1$: time passes faster than at baseline, and [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) happen sooner.
- ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} < 1$: time passes more slowly than at baseline, and events happen later.

> **NOTE:**
>
> **Example 1.15 (An acceleration factor of 4)** Suppose the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 40 weeks, ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-t/40\right\}\mathclose{}}$. [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. [Equation 1.48](#eq-aft-surv) gives the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a subject with covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is still event-free at 10 weeks:
>
> $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(10 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= {{\mathbb{S}_0}\mathopen{}\left(10 \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(AFT survival function)}
> \\
> &= {{\mathbb{S}_0}\mathopen{}\left(10 \cdot 4\right)\mathclose{}}
> && \text{(substitute)}
> \\
> &= {{\mathbb{S}_0}\mathopen{}\left(40\right)\mathclose{}}
> && \text{(multiply)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-40/40\right\}\mathclose{}}
> && \text{(baseline survival function)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(divide)}
> \\
> &\approx 0.368
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.49}$$
>
> A subject with covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has the same chance of lasting 10 weeks that a baseline subject has of lasting 40 weeks. [Figure 1.16](#fig-aft-curves) shows the two [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > baseline_survival <- function(t) exp(-t / 40)
> > accelerated_survival <- function(t) baseline_survival(4 * t)
> > survival_at_10 <- accelerated_survival(10)
> >
> > ggplot() +
> >   geom_function(fun = baseline_survival, aes(col = "1 (baseline)")) +
> >   geom_function(fun = accelerated_survival, aes(col = "4")) +
> >   geom_hline(yintercept = survival_at_10, linetype = "dotted") +
> >   xlim(0, 80) +
> >   ylim(0, 1) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Probability of survival",
> >     col = "Acceleration factor"
> >   )
> > ```
> >
> > [![Two decreasing survival curves against weeks from 0 to 80. The curve with acceleration factor 4 falls much faster. A horizontal dotted line at 0.368 meets it at 10 weeks and meets the baseline curve at 40 weeks.](parametric-survival-models_files/figure-revealjs/aft-curves-1.png)](parametric-survival-models_files/figure-revealjs/aft-curves-1.png "Figure 1.16: Survival functions with acceleration factors 1 and 4. The dotted line is at {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}.")
> >
> > Figure 1.16: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [acceleration factors](#def-acceleration-factor) 1 and 4. The dotted line is at ${\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}$.

> **NOTE:**
>
> **Theorem 1.12 (An AFT model divides every baseline quantile by the acceleration factor)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Suppose also that the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) ${\mathbb{S}_0}$ has no jumps and is [strictly](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) decreasing. Let $t_q^0$ be the time by which a [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) $q$ of [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) subjects have had the event, so that ${{\mathbb{S}_0}\mathopen{}\left(t_q^0\right)\mathclose{}} = 1 - q$. Then the corresponding time for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $$t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \frac{t_q^0}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \tag{1.50}$$

> **NOTE:**
>
> *Proof*. At time $t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, a [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) $1 - q$ of the subjects with [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ are still event-free:
>
> $$\begin{aligned}
> 1 - q
> &= {{\mathbb{S}\mathopen{}\left(t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(definition of } t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \text{)}
> \\
> &= {{\mathbb{S}_0}\mathopen{}\left(t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(AFT survival function)}
> \end{aligned}
> \tag{1.51}$$
>
> The [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) ${\mathbb{S}_0}$ is [strictly](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) decreasing. So $t_q^0$ is the only time at which ${\mathbb{S}_0}$ equals $1 - q$:
>
> $$\begin{aligned}
> t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= t_q^0
> && \text{(} {\mathbb{S}_0}\text{ is one-to-one)}
> \\
> t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \frac{t_q^0}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(divide by } {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} > 0 \text{)}
> \end{aligned}
> \tag{1.52}$$

> **NOTE:**
>
> **Example 1.16 (Median event times with an acceleration factor of 4)** In [Example 1.15](#exm-aft), the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-t/40\right\}\mathclose{}}$. Its [median](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) is the time $t_{0.5}^0$ that solves ${{\mathbb{S}_0}\mathopen{}\left(t_{0.5}^0\right)\mathclose{}} = 0.5$:
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{-t_{0.5}^0 / 40\right\}\mathclose{}}
> &= 0.5
> && \text{(definition of the median)}
> \\
> -t_{0.5}^0 / 40
> &= {\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}
> && \text{(take logarithms)}
> \\
> t_{0.5}^0
> &= -40 {\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}
> && \text{(multiply by } -40 \text{)}
> \\
> &= 40 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(logarithm of a reciprocal)}
> \\
> &\approx 27.73
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.53}$$
>
> [Theorem 1.12](#thm-aft-quantiles) gives the median for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, whose [acceleration factor](#def-acceleration-factor) is ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$:
>
> $$\begin{aligned}
> t_{0.5}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \frac{t_{0.5}^0}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(AFT quantile)}
> \\
> &= \frac{40 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}}{4}
> && \text{(substitute)}
> \\
> &= 10 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(divide)}
> \\
> &\approx 6.93
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.54}$$
>
> [Figure 1.17](#fig-aft-medians) marks the two medians, in weeks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > base_surv <- function(t) exp(-t / 40)
> > accel_surv <- function(t) base_surv(4 * t)
> > base_median <- 40 * log(2)
> > medians <-
> >   tibble::tribble(
> >     ~accel, ~week,
> >     "1 (baseline)", base_median,
> >     "4", base_median / 4
> >   )
> >
> > ggplot() +
> >   geom_function(fun = base_surv, aes(col = "1 (baseline)")) +
> >   geom_function(fun = accel_surv, aes(col = "4")) +
> >   geom_hline(yintercept = 0.5, linetype = "dotted") +
> >   geom_point(data = medians, aes(x = week, y = 0.5, col = accel), size = 3) +
> >   xlim(0, 80) +
> >   ylim(0, 1) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Probability of survival",
> >     col = "Acceleration factor"
> >   )
> > ```
> >
> > [![Two decreasing survival curves against weeks from 0 to 80. A horizontal dotted line at 0.5 meets the curve for acceleration factor 4 at 6.9 weeks and the baseline curve at 27.7 weeks, both marked with dots.](parametric-survival-models_files/figure-revealjs/aft-median-curves-1.png)](parametric-survival-models_files/figure-revealjs/aft-median-curves-1.png "Figure 1.17: Survival functions with acceleration factors 1 and 4. The dots mark the median times, where each curve crosses 0.5.")
> >
> > Figure 1.17: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [acceleration factors](#def-acceleration-factor) 1 and 4. The dots mark the [median](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) times, where each curve crosses 0.5.

> **NOTE:**
>
> **Theorem 1.13 (An AFT model divides the baseline mean by the acceleration factor)** Suppose that a nonnegative [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Suppose also that its [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}$ is finite. Then the mean ${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$ for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \tag{1.55}$$

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ be the rescaled time. Its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) in $t$ is constant:
>
> $$\frac{d u}{d t} = {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> \tag{1.56}$$
>
> Substitute $u$ in the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral). The [acceleration factor](#def-acceleration-factor) is positive, so $u$ also runs from 0 to $\infty$.
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> &= \int_{t=0}^{\infty} {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \, dt
> && \text{(mean from survival)}
> \\
> &= \int_{t=0}^{\infty} {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}} \, dt
> && \text{(AFT survival function)}
> \\
> &= \int_{u=0}^{\infty} {{\mathbb{S}_0}\mathopen{}\left(u\right)\mathclose{}} \, \frac{du}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(change of variable)}
> \\
> &= \frac{1}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} \int_{u=0}^{\infty} {{\mathbb{S}_0}\mathopen{}\left(u\right)\mathclose{}} \, du
> && \text{(move the constant out)}
> \\
> &= \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(mean from survival)}
> \end{aligned}
> \tag{1.57}$$
>
> The first and last steps use the [mean as an integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean).

> **NOTE:**
>
> **Example 1.17 (Mean survival with an acceleration factor of 4)** In [Example 1.15](#exm-aft), the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 40 weeks, and [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. [Theorem 1.13](#thm-aft-mean) gives the mean for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> &= \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(AFT mean)}
> \\
> &= \frac{40}{4}
> && \text{(substitute)}
> \\
> &= 10
> && \text{(divide)}
> \end{aligned}
> \tag{1.58}$$
>
> Each mean is the area under a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). [Figure 1.18](#fig-aft-mean) shows the two areas.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > baseline_mean <- 40
> > factors <- c(1, 4)
> > weeks <- seq(0, 160, by = 0.5)
> > panel_levels <- c("Baseline", "Acceleration factor 4")
> > aft_curves <-
> >   tidyr::expand_grid(accel = factors, week = weeks) |>
> >   dplyr::mutate(
> >     survival = exp(-accel * week / baseline_mean),
> >     panel = ifelse(accel == 1, panel_levels[1], panel_levels[2]),
> >     panel = factor(panel, levels = panel_levels)
> >   )
> > aft_areas <-
> >   aft_curves |>
> >   dplyr::distinct(accel, panel) |>
> >   dplyr::mutate(
> >     mean_weeks = baseline_mean / accel,
> >     area_label = paste("Area =", mean_weeks, "weeks")
> >   )
> >
> > ggplot(aft_curves) +
> >   aes(x = week, y = survival) +
> >   geom_area(fill = "steelblue", alpha = 0.4) +
> >   geom_line() +
> >   geom_text(
> >     data = aft_areas,
> >     aes(x = 100, y = 0.75, label = area_label)
> >   ) +
> >   facet_wrap(vars(panel)) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Probability of survival"
> >   )
> > ```
> >
> > [![Two panels, each with a survival curve against weeks from 0 to 160 and the area under it shaded. The baseline curve falls slowly and has a large area, labelled 40 weeks. The curve with acceleration factor 4 falls to near 0 by week 40 and has a small area, labelled 10 weeks.](parametric-survival-models_files/figure-revealjs/aft-mean-areas-1.png)](parametric-survival-models_files/figure-revealjs/aft-mean-areas-1.png "Figure 1.18: The area under each survival function is the mean survival time. An acceleration factor of 4 divides the area by 4.")
> >
> > Figure 1.18: The area under each [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) time. An [acceleration factor](#def-acceleration-factor) of 4 divides the area by 4.

> **NOTE:**
>
> **Theorem 1.14 (The cumulative hazard in an AFT model is the baseline one at the rescaled time)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$, and that ${{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}} > 0$. Let ${{\mathbb{H}}_0}$ be the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz). Then the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{H}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> \tag{1.59}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= -{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(AFT survival function)}
> \\
> &= {{{\mathbb{H}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \end{aligned}
> \tag{1.60}$$
>
> The first and last steps use the [survival function written with the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz), solved for the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz).

> **NOTE:**
>
> **Example 1.18 (Cumulative hazard with a Weibull baseline)** Suppose the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2 and [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}} = {\mathopen{}\left(t/40\right)\mathclose{}}^{2}$. [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. [Theorem 1.14](#thm-aft-cuhaz) gives the cumulative hazard for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at week $t$:
>
> $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {{{\mathbb{H}}_0}\mathopen{}\left(4t\right)\mathclose{}}
> && \text{(AFT cumulative hazard)}
> \\
> &= {\mathopen{}\left(\frac{4t}{40}\right)\mathclose{}}^{2}
> && \text{(substitute)}
> \\
> &= {\mathopen{}\left(\frac{t}{10}\right)\mathclose{}}^{2}
> && \text{(divide top and bottom by 4)}
> \end{aligned}
> \tag{1.61}$$
>
> At 10 weeks, the cumulative hazard for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is 1. The [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) takes 40 weeks to reach 1, as [Figure 1.19](#fig-aft-cuhaz) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > baseline_cuhaz <- function(t) (t / 40)^2
> > aft_cuhaz <- function(t) baseline_cuhaz(4 * t)
> > weeks <- seq(0, 45, by = 0.1)
> > cuhaz_curves <-
> >   tibble::tibble(week = weeks) |>
> >   dplyr::mutate(
> >     `1 (baseline)` = baseline_cuhaz(week),
> >     `4` = aft_cuhaz(week)
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = -week,
> >     names_to = "accel",
> >     values_to = "cuhaz"
> >   ) |>
> >   dplyr::filter(cuhaz <= 1.5)
> >
> > ggplot(cuhaz_curves) +
> >   aes(x = week, y = cuhaz, col = accel) +
> >   geom_line() +
> >   geom_hline(yintercept = 1, linetype = "dotted") +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Cumulative hazard",
> >     col = "Acceleration factor"
> >   )
> > ```
> >
> > [![Two rising curves of cumulative hazard against weeks from 0 to 45. A horizontal dotted line at 1 meets the curve for acceleration factor 4 at 10 weeks and the baseline curve at 40 weeks.](parametric-survival-models_files/figure-revealjs/aft-cuhaz-curves-1.png)](parametric-survival-models_files/figure-revealjs/aft-cuhaz-curves-1.png "Figure 1.19: Cumulative hazards with acceleration factors 1 and 4, for a Weibull baseline with shape 2. The dotted line is at 1.")
> >
> > Figure 1.19: [Cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) with [acceleration factors](#def-acceleration-factor) 1 and 4, for a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) with shape 2. The dotted line is at 1.

> **NOTE:**
>
> **Theorem 1.15 (An AFT model rescales both the time and the size of the baseline hazard)** Suppose that the conditions of [Theorem 1.14](#thm-aft-cuhaz) hold, and that the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${{\mathbb{h}}_0}$ is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) time $t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> \tag{1.62}$$

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ be the rescaled time.
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \frac{d }{d t} {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(derivative of cumulative hazard)}
> \\
> &= \frac{d }{d t} {{{\mathbb{H}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(AFT cumulative hazard)}
> \\
> &= \frac{d {{{\mathbb{H}}_0}\mathopen{}\left(u\right)\mathclose{}}}{d u} \cdot\frac{d u}{d t}
> && \text{(chain rule)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(u\right)\mathclose{}} \cdot\frac{d u}{d t}
> && \text{(derivative of cumulative hazard)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(u\right)\mathclose{}} \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(slope of } u \text{ in } t \text{)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}} \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(substitute } u \text{)}
> \\
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(reorder factors)}
> \end{aligned}
> \tag{1.63}$$
>
> The first and fourth steps use the [hazard written as a derivative](../chapters/intro-to-survival-analysis.llms.md#thm-h-logS). Minus the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz).

> **NOTE:**
>
> **Example 1.19 (An acceleration factor of 4 can give a hazard ratio of 16)** Continue [Example 1.18](#exm-aft-cuhaz). The [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\mathopen{}\left(t/40\right)\mathclose{}}^{2}$:
>
> $$\begin{aligned}
> {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> &= \frac{d }{d t} {\mathopen{}\left(\frac{t}{40}\right)\mathclose{}}^{2}
> && \text{(derivative of cumulative hazard)}
> \\
> &= 2 \cdot\frac{t}{40} \cdot\frac{1}{40}
> && \text{(power and chain rules)}
> \\
> &= \frac{t}{800}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.64}$$
>
> [Theorem 1.15](#thm-aft-hazard) gives the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= 4 \cdot{{{\mathbb{h}}_0}\mathopen{}\left(4t\right)\mathclose{}}
> && \text{(AFT hazard)}
> \\
> &= 4 \cdot\frac{4t}{800}
> && \text{(substitute)}
> \\
> &= \frac{16t}{800}
> && \text{(multiply)}
> \\
> &= 16 \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> && \text{(baseline hazard)}
> \end{aligned}
> \tag{1.65}$$
>
> The [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) is 16, not 4. The rescaled time contributes one factor of 4, and the size of the hazard contributes the other. [Figure 1.20](#fig-aft-hazard) shows the two hazards.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > baseline_hazard <- function(t) t / 800
> > aft_hazard <- function(t) 4 * baseline_hazard(4 * t)
> >
> > ggplot() +
> >   geom_function(fun = baseline_hazard, aes(col = "1 (baseline)")) +
> >   geom_function(fun = aft_hazard, aes(col = "4")) +
> >   xlim(0, 20) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Hazard (per week)",
> >     col = "Acceleration factor"
> >   )
> > ```
> >
> > [![Two straight lines from 0, hazard per week against weeks from 0 to 20. The line for acceleration factor 4 is 16 times as steep. It reaches 0.4 at week 20, while the baseline line reaches 0.025.](parametric-survival-models_files/figure-revealjs/aft-hazards-1.png)](parametric-survival-models_files/figure-revealjs/aft-hazards-1.png "Figure 1.20: Hazard functions with acceleration factors 1 and 4, for a Weibull baseline with shape 2.")
> >
> > Figure 1.20: [Hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) with [acceleration factors](#def-acceleration-factor) 1 and 4, for a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) with shape 2.

### 1.4.1 Relationship between PH and AFT models

Two kinds of [AFT model](#def-aft) are also [proportional hazards models](../chapters/proportional-hazards-models.llms.md#def-ph-model). The first kind has an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard).

> **NOTE:**
>
> **Theorem 1.16 (An exponential AFT model raises the baseline survival function to a power)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Suppose also that its [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-\lambda t\right\}\mathclose{}}$. Then the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the baseline survival function raised to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$:
>
> $${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \tag{1.66}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(AFT survival function)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\lambda \cdot t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(substitute the exponential baseline)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-\lambda t\right\}\mathclose{}}\right]\mathclose{}^{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(power of an exponential)}
> \\
> &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(baseline survival function)}
> \end{aligned}
> \tag{1.67}$$

> **NOTE:**
>
> **Example 1.20 (Survival at 10 weeks from the baseline curve)**
>
> In [Example 1.15](#exm-aft), the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-t/40\right\}\mathclose{}}$, and [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. [Theorem 1.16](#thm-exp-aft-surv) gives the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at 10 weeks:
>
> $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(10 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(10\right)\mathclose{}}\right]\mathclose{}^{{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(exponential AFT survival function)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-10/40\right\}\mathclose{}}\right]\mathclose{}^4
> && \text{(substitute)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-4 \cdot 10/40\right\}\mathclose{}}
> && \text{(power of an exponential)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(multiply)}
> \end{aligned}
> \tag{1.68}$$
>
> [Equation 1.49](#eq-aft-surv-at-10) has the same answer.

> **NOTE:**
>
> **Corollary 1.1 (An exponential AFT model is a proportional hazards model)** In the setting of [Theorem 1.16](#thm-exp-aft-surv), the model is a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model), and the [acceleration factor](#def-acceleration-factor) is also the [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> \tag{1.69}$$

> **NOTE:**
>
> *Proof*. The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is the constant ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} = \lambda$. Put it into [Theorem 1.15](#thm-aft-hazard):
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}
> && \text{(AFT hazard)}
> \\
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot\lambda
> && \text{(constant baseline hazard)}
> \\
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> && \text{(constant baseline hazard)}
> \end{aligned}
> \tag{1.70}$$
>
> The [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) is therefore ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. It is the same at every time $t$, which is what a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) assumes.

> **NOTE:**
>
> **Example 1.21 (An acceleration factor of 4 is a hazard ratio of 4 here)** In [Example 1.15](#exm-aft), the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 40 weeks, so its [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} = 1/40$ per week. [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. [Corollary 1.1](#cor-exp-aft-ph) gives the hazard for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}
> && \text{(exponential AFT hazard)}
> \\
> &= 4 \cdot\frac{1}{40}
> && \text{(substitute)}
> \\
> &= 0.1
> && \text{(multiply)}
> \end{aligned}
> \tag{1.71}$$
>
> The [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) is 4, the same as the acceleration factor. In [Example 1.19](#exm-aft-hazard) the baseline is [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2, and the same acceleration factor gives a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of 16. [Figure 1.21](#fig-exp-aft-hazard) shows the two hazards.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > exp_hazards <-
> >   tibble::tribble(
> >     ~accel, ~hazard,
> >     "1 (baseline)", 0.025,
> >     "4", 4 * 0.025
> >   )
> >
> > ggplot(exp_hazards) +
> >   geom_hline(aes(yintercept = hazard, col = accel)) +
> >   xlim(0, 20) +
> >   ylim(0, 0.12) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Hazard (per week)",
> >     col = "Acceleration factor"
> >   )
> > ```
> >
> > [![Two flat lines of hazard per week against weeks from 0 to 20. The line for acceleration factor 4 is at 0.1, and the baseline line is at 0.025.](parametric-survival-models_files/figure-revealjs/exp-aft-hazards-1.png)](parametric-survival-models_files/figure-revealjs/exp-aft-hazards-1.png "Figure 1.21: Hazard functions with acceleration factors 1 and 4, for an exponential baseline with mean 40 weeks.")
> >
> > Figure 1.21: [Hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) with [acceleration factors](#def-acceleration-factor) 1 and 4, for an [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 40 weeks.

The second kind has a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) baseline.

> **NOTE:**
>
> **Theorem 1.17 (A Weibull proportional hazards model rescales the time in the baseline survival function)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Suppose also that its [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape $p > 0$, ${{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-(\lambda t)^p\right\}\mathclose{}}$. Then the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the baseline survival function at a multiple of the time:
>
> $${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}\right)\mathclose{}}
> \tag{1.72}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(PH survival function)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-(\lambda t)^p\right\}\mathclose{}}\right]\mathclose{}^{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> && \text{(Weibull baseline)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot(\lambda t)^p\right\}\mathclose{}}
> && \text{(power of an exponential)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left({\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}\right)\mathclose{}^p \cdot(\lambda t)^p\right\}\mathclose{}}
> && \text{(} p \text{-th power of the } p \text{-th root)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\lambda \cdot t \cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}\right)\mathclose{}^p\right\}\mathclose{}}
> && \text{(power of a product)}
> \\
> &= {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}\right)\mathclose{}}
> && \text{(Weibull baseline)}
> \end{aligned}
> \tag{1.73}$$

> **NOTE:**
>
> **Example 1.22 (Survival at 10 weeks, computed in two ways)** Suppose that time is in weeks, and the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 0.05$ and $p = 2$. [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 4$. The [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-ph-model) form gives the [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at 10 weeks as a [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) of the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) survival:
>
> $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(10 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= \mathopen{}\left[{{\mathbb{S}_0}\mathopen{}\left(10\right)\mathclose{}}\right]\mathclose{}^{4}
> && \text{(PH survival function)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-(0.05 \cdot 10)^2\right\}\mathclose{}}\right]\mathclose{}^{4}
> && \text{(Weibull baseline)}
> \\
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-0.25\right\}\mathclose{}}\right]\mathclose{}^{4}
> && \text{(square)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(power of an exponential)}
> \end{aligned}
> \tag{1.74}$$
>
> [Theorem 1.17](#thm-weibull-ph-aft) gives it as the baseline survival at a later time:
>
> $$\begin{aligned}
> {{\mathbb{S}\mathopen{}\left(10 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= {{\mathbb{S}_0}\mathopen{}\left(10 \cdot 4^{1/2}\right)\mathclose{}}
> && \text{(rescaled time)}
> \\
> &= {{\mathbb{S}_0}\mathopen{}\left(20\right)\mathclose{}}
> && \text{(square root)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-(0.05 \cdot 20)^2\right\}\mathclose{}}
> && \text{(Weibull baseline)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(multiply, then square)}
> \end{aligned}
> \tag{1.75}$$
>
> Both forms give ${\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}} \approx 0.368$. [Figure 1.22](#fig-weibull-ph-aft) marks this height on both curves.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > weibull_base_surv <- function(t) exp(-(0.05 * t)^2)
> > weibull_x_surv <- function(t) weibull_base_surv(t)^4
> > same_height <- exp(-1)
> > same_height_points <-
> >   tibble::tribble(
> >     ~score, ~week,
> >     "1 (baseline)", 20,
> >     "4", 10
> >   )
> >
> > ggplot() +
> >   geom_function(fun = weibull_base_surv, aes(col = "1 (baseline)")) +
> >   geom_function(fun = weibull_x_surv, aes(col = "4")) +
> >   geom_hline(yintercept = same_height, linetype = "dotted") +
> >   geom_point(
> >     data = same_height_points,
> >     aes(x = week, y = same_height, col = score),
> >     size = 3
> >   ) +
> >   xlim(0, 50) +
> >   ylim(0, 1) +
> >   labs(
> >     x = "Time (weeks)",
> >     y = "Probability of survival",
> >     col = "Risk score"
> >   )
> > ```
> >
> > [![Two decreasing survival curves against weeks from 0 to 50. A horizontal dotted line at 0.368 meets the curve for risk score 4 at 10 weeks and the baseline curve at 20 weeks, both marked with dots.](parametric-survival-models_files/figure-revealjs/weibull-ph-aft-curves-1.png)](parametric-survival-models_files/figure-revealjs/weibull-ph-aft-curves-1.png "Figure 1.22: Weibull survival functions with risk scores 1 and 4. The dots mark where each curve reaches {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}. The baseline curve takes twice as long to reach it.")
> >
> > Figure 1.22: [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) 1 and 4. The dots mark where each curve reaches ${\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}$. The [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) curve takes twice as long to reach it.

> **NOTE:**
>
> **Corollary 1.2 (A Weibull proportional hazards model is an AFT model)** In the setting of [Theorem 1.17](#thm-weibull-ph-aft), the model is also an [AFT model](#def-aft). Its [acceleration factor](#def-acceleration-factor) is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) raised to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) $1/p$:
>
> $${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}
> \tag{1.76}$$

> **NOTE:**
>
> *Proof*. An [AFT model](#def-aft) has ${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}$. [Theorem 1.17](#thm-weibull-ph-aft) gives this form, with ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}$ in the place of ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$.

> **NOTE:**
>
> **Example 1.23 (A risk score of 4 is an acceleration factor of 2 when the shape is 2)** In [Example 1.22](#exm-weibull-ph-aft), [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) 4, and the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) shape is $p = 2$. [Corollary 1.2](#cor-weibull-accel-factor) gives the [acceleration factor](#def-acceleration-factor):
>
> $$\begin{aligned}
> {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{1/p}
> && \text{(Weibull acceleration factor)}
> \\
> &= 4^{1/2}
> && \text{(substitute)}
> \\
> &= 2
> && \text{(square root)}
> \end{aligned}
> \tag{1.77}$$
>
> A subject whose [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is four times the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) reaches each level of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in half the time. [Figure 1.23](#fig-weibull-accel-factor) shows the acceleration factor at other risk scores.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > accel_shape_1 <- function(score) score
> > accel_shape_2 <- function(score) sqrt(score)
> >
> > ggplot() +
> >   geom_function(fun = accel_shape_1, aes(col = "1 (exponential)")) +
> >   geom_function(fun = accel_shape_2, aes(col = "2")) +
> >   annotate("point", x = 4, y = 2, size = 3) +
> >   xlim(0, 6) +
> >   labs(
> >     x = "Risk score",
> >     y = "Acceleration factor",
> >     col = "Weibull shape p"
> >   )
> > ```
> >
> > [![Acceleration factor against risk score from 0 to 6. For shape 1 it is a straight line of slope 1. For shape 2 it is a square root curve, with a dot at risk score 4 and acceleration factor 2. The two cross at risk score 1.](parametric-survival-models_files/figure-revealjs/weibull-accel-factor-curves-1.png)](parametric-survival-models_files/figure-revealjs/weibull-accel-factor-curves-1.png "Figure 1.23: Acceleration factor of a Weibull model against its risk score. With shape 1, the two are equal. The dot marks a risk score of 4 with shape 2.")
> >
> > Figure 1.23: [Acceleration factor](#def-acceleration-factor) of a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) model against its [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score). With shape 1, the two are equal. The dot marks a risk score of 4 with shape 2.

> **NOTE:**
>
> **Definition 1.4 (Standard extreme value distribution)** The **standard extreme value distribution** is the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) $W$ that exceeds each [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) $w$ with this [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) [\[3, p. 396\]](#ref-klein2003survival), [\[5\]](#ref-wikipedia_gumbel):
>
> $${\Pr\mathopen{}\left(W > w\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-\text{e}^{w}\right\}\mathclose{}}
> \tag{1.78}$$

> **NOTE:**
>
> **Example 1.24 (The median of the standard extreme value distribution)** Let $W$ have the [standard extreme value distribution](#def-std-extreme-value). Its [median](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) is the number $w$ for which ${\Pr\mathopen{}\left(W > w\right)\mathclose{}} = 0.5$:
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{-\text{e}^{w}\right\}\mathclose{}}
> &= 0.5
> && \text{(definition of the median)}
> \\
> -\text{e}^{w}
> &= {\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}
> && \text{(take logarithms)}
> \\
> \text{e}^{w}
> &= {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(multiply by } -1 \text{)}
> \\
> w
> &= {\operatorname{log}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(take logarithms)}
> \\
> &\approx -0.3665
> && \text{(evaluate)}
> \end{aligned}
> \tag{1.79}$$
>
> [Figure 1.24](#fig-std-extreme-value) marks this median.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > extreme_tail <- function(w) exp(-exp(w))
> > log_two <- log(2)
> > extreme_median <- log(log_two)
> >
> > ggplot() +
> >   geom_function(fun = extreme_tail) +
> >   annotate("point", x = extreme_median, y = 0.5, size = 3) +
> >   xlim(-6, 2) +
> >   ylim(0, 1) +
> >   labs(x = "Value w", y = "Probability that W exceeds w")
> > ```
> >
> > [![A curve that falls from near 1 at w = -6 to near 0 at w = 2. It passes through height 0.5 at w = -0.37, marked with a dot.](parametric-survival-models_files/figure-revealjs/std-extreme-value-curve-1.png)](parametric-survival-models_files/figure-revealjs/std-extreme-value-curve-1.png "Figure 1.24: Probability that a standard extreme value variable W exceeds w. The dot marks the median.")
> >
> > Figure 1.24: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that a [standard extreme value](#def-std-extreme-value) variable $W$ exceeds $w$. The dot marks the [median](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function).

> **NOTE:**
>
> *Remark 1.1* (Extreme values can be minima or maxima). The [standard extreme value distribution](#def-std-extreme-value) of Klein and Moeschberger [\[3\]](#ref-klein2003survival) is a model for [minima](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum). Its other name is the standard minimum Gumbel [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). The standard Gumbel distribution on Wikipedia is a model for [maxima](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum). It is the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $-W$ [\[5\]](#ref-wikipedia_gumbel).

> **NOTE:**
>
> **Theorem 1.18 (The log of a Weibull event time is a linear predictor plus a scaled extreme value variable)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) of [Theorem 1.17](#thm-weibull-ph-aft), with [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ for a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. Let $\alpha \stackrel{\text{def}}{=}-{\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}$ and $\sigma \stackrel{\text{def}}{=}1/p$. Let $W$ have the [standard extreme value distribution](#def-std-extreme-value). Then for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the event time has the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) as [\[3, p. 398\]](#ref-klein2003survival):
>
> $$\alpha - \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) + \sigma W
> \tag{1.80}$$

> **NOTE:**
>
> *Proof*. For any [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) $y$:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left({\operatorname{log}\mathopen{}\left\{T\right\}\mathclose{}} > y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= {{\Pr\mathopen{}\left(T > \text{e}^{y} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \\ &\quad \text{(exponentiate)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \cdot(\lambda \text{e}^{y})^p\right\}\mathclose{}}
> \\ &\quad \text{(Weibull PH survival)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} \cdot(\lambda \text{e}^{y})^p\right\}\mathclose{}}
> \\ &\quad \text{(risk score)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} \cdot\lambda^p \cdot\text{e}^{p y}\right\}\mathclose{}}
> \\ &\quad \text{(power of a product)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} \cdot\text{e}^{p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}} \cdot\text{e}^{p y}\right\}\mathclose{}}
> \\ &\quad \text{(} \lambda = \text{e}^{{\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}} \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) + p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p y}\right\}\mathclose{}}
> \\ &\quad \text{(add exponents)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \alpha/\sigma + y/\sigma}\right\}\mathclose{}}
> \\ &\quad \text{(substitute } \alpha \text{ and } \sigma \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{(y- \alpha + \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}))/\sigma}\right\}\mathclose{}}
> \\ &\quad \text{(common denominator)}
> \\
> &= {\Pr\mathopen{}\left(W > \frac{y- \alpha + \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\sigma}\right)\mathclose{}}
> \\ &\quad \text{(extreme value tail)}
> \\
> &= {\Pr\mathopen{}\left(\sigma W > y- \alpha + \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}
> \\ &\quad \text{(multiply by } \sigma > 0 \text{)}
> \\
> &= {\Pr\mathopen{}\left(\alpha - \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) + \sigma W > y\right)\mathclose{}}
> \\ &\quad \text{(add } \alpha - \sigma \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \text{)}
> \end{aligned}
> \tag{1.81}$$
>
> The two variables exceed every number $y$ with the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). They therefore have the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution).

> **NOTE:**
>
> **Example 1.25 (Median event times from the log-linear form)** In [Example 1.22](#exm-weibull-ph-aft), $\lambda = 0.05$ and $p = 2$. In [Theorem 1.18](#thm-weibull-log-linear), these values give $\alpha = -{\operatorname{log}\mathopen{}\left\{0.05\right\}\mathclose{}} \approx 2.9957$ and $\sigma = 1/2$. The [median](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of $W$ is $-0.3665$, from [Equation 1.79](#eq-exm-std-extreme-value).
>
> The [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) has [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) 0. The [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of its [median](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) is:
>
> $$\begin{aligned}
> \alpha + \sigma \cdot(-0.3665)
> &\approx 2.9957 - 0.1833
> && \text{(substitute)}
> \\
> &= 2.8124
> && \text{(subtract)}
> \end{aligned}
> \tag{1.82}$$
>
> The baseline median is $\text{e}^{2.8124}$, about 16.65 weeks.
>
> [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) 4, so its linear predictor is $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}} \approx 1.3863$. The log of its median is the log of the baseline median minus:
>
> $$\begin{aligned}
> \sigma \cdot\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \frac{1}{2} \cdot{\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}
> && \text{(substitute)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{4^{1/2}\right\}\mathclose{}}
> && \text{(logarithm of a power)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(square root)}
> \end{aligned}
> \tag{1.83}$$
>
> The median for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the baseline median divided by 2, about 8.33 weeks. The divisor is the [acceleration factor](#def-acceleration-factor) in [Equation 1.77](#eq-exm-weibull-accel-factor). [Figure 1.25](#fig-weibull-log-linear) marks both medians on a log time axis.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > log_axis_base_surv <- function(t) exp(-(0.05 * t)^2)
> > log_axis_x_surv <- function(t) exp(-4 * (0.05 * t)^2)
> > weibull_medians <-
> >   tibble::tribble(
> >     ~score, ~week,
> >     "1 (baseline)", weibull_base_median,
> >     "4", weibull_base_median / 2
> >   )
> > week_limits <- c(1, 64)
> > week_ticks <- 2^(0:6)
> >
> > ggplot() +
> >   geom_function(fun = log_axis_base_surv, aes(col = "1 (baseline)")) +
> >   geom_function(fun = log_axis_x_surv, aes(col = "4")) +
> >   geom_hline(yintercept = 0.5, linetype = "dotted") +
> >   geom_point(
> >     data = weibull_medians,
> >     aes(x = week, y = 0.5, col = score),
> >     size = 3
> >   ) +
> >   scale_x_log10(limits = week_limits, breaks = week_ticks) + # check-unexplained-choices: allow
> >   ylim(0, 1) +
> >   labs(
> >     x = "Time (weeks, log scale)",
> >     y = "Probability of survival",
> >     col = "Risk score"
> >   )
> > ```
> >
> > [![Two survival curves of the same shape against weeks from 1 to 64, on a log axis. They cross height 0.5 at 8.3 weeks for risk score 4 and at 16.7 weeks for the baseline, both marked with dots.](parametric-survival-models_files/figure-revealjs/weibull-log-linear-curves-1.png)](parametric-survival-models_files/figure-revealjs/weibull-log-linear-curves-1.png "Figure 1.25: Weibull survival functions with risk scores 1 and 4, on a log time axis. Each tick is twice the one before it. The two curves have the same shape, one tick apart. The dots mark the medians.")
> >
> > Figure 1.25: [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) 1 and 4, on a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) time axis. Each tick is twice the one before it. The two curves have the same shape, one tick apart. The dots mark the [medians](../chapters/intro-to-survival-analysis.llms.md#def-median-survival).

Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. By [Equation 1.80](#eq-weibull-log-linear), the coefficients in the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) time are:

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} = -\sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}
\tag{1.84}$$

R’s [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) function [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}}$ and $\sigma$. Both sides of [Equation 1.84](#eq-weibull-aft-ph-coef) belong to the same [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) model. The [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) function fits a different model, which does not assume a Weibull [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard), so its estimates do not satisfy [Equation 1.84](#eq-weibull-aft-ph-coef) exactly. [Example 1.28](#exm-aft-ph-hr) compares the estimates in the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

The [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) is the only [continuous distribution](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) that is both a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) and an [accelerated failure time model](#def-aft) [\[3, p. 49\]](#ref-klein2003survival). The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) is the Weibull distribution with $p = 1$.

Three other [families](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-indexed-family) of [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) are used in AFT models for [survival data](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event). An AFT model from a family with no Weibull member is not a proportional hazards model. This fact covers the first two families in the list, but not the third:

- **The [log-logistic](../chapters/intro-to-survival-analysis.llms.md#def-loglogistic) family**: no member is a Weibull distribution. [Theorem 1.19](#thm-loglogistic-aft-odds) shows that an AFT model from this family has an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) that is constant over time.
- **The [log-normal](../chapters/intro-to-survival-analysis.llms.md#def-lognormal) family**: no member is a Weibull distribution.
- **The generalized gamma family**: this family includes the Weibull, exponential, and log-normal families [\[3, p. 406\]](#ref-klein2003survival). Its Weibull and exponential AFT models are also proportional hazards models.

> **NOTE:**
>
> **Theorem 1.19 (In a log-logistic AFT model, the odds ratio for the event does not depend on time)** Suppose that an [event time](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) $T$ follows an [accelerated failure time model](#def-aft) whose [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [log-logistic](../chapters/intro-to-survival-analysis.llms.md#def-loglogistic) with shape $\alpha> 0$ and [median](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) $m > 0$. Then at every time $t > 0$, the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ that the event has occurred, divided by the odds for the [baseline](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) pattern, equal the [acceleration factor](#def-acceleration-factor) raised to the [power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) $\alpha$ [\[3, p. 404\]](#ref-klein2003survival):
>
> $$\frac{{\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}}{{\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}} = {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\alpha}
> \tag{1.85}$$

> **NOTE:**
>
> *Proof*. The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) under the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) are:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> &= \frac{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}}{1 - \mathopen{}\left(1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right)\mathclose{}}
> && \text{(definition of the odds function)}
> \\
> &= \frac{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}}{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}}
> && \text{(subtract)}
> \\
> &= \frac{1}{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}} - \frac{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}}{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}}
> && \text{(split the fraction)}
> \\
> &= \frac{1}{{{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}} - 1
> && \text{(divide } {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}} \text{ by itself)}
> \\
> &= \mathopen{}\left[1 + (t/m)^{\alpha}\right]\mathclose{} - 1
> && \text{(log-logistic survival function)}
> \\
> &= (t/m)^{\alpha}
> && \text{(subtract the equal terms)}
> \end{aligned}
> \tag{1.86}$$
>
> In an [AFT model](#def-aft), the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at time $t$ is the baseline survival function at time $t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$. Therefore, the odds for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at time $t$ are the [baseline](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) odds at time $t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}
> &= {\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}_0}\mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(AFT model)}
> \\
> &= \mathopen{}\left(t \cdot{\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} / m\right)\mathclose{}^{\alpha}
> \\ &\quad \text{(baseline odds at the rescaled time)}
> \\
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\alpha} \cdot(t/m)^{\alpha}
> \\ &\quad \text{(power of a product)}
> \\
> &= {\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\alpha} \cdot{\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(baseline odds)}
> \end{aligned}
> \tag{1.87}$$
>
> The baseline odds are positive, because $t > 0$. Dividing both sides by them gives [Equation 1.85](#eq-loglogistic-aft-odds).

> **NOTE:**
>
> **Example 1.26 (A constant odds ratio of 4, and a hazard ratio that falls from 4 toward 1)** Suppose that time is in years, and the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [log-logistic](../chapters/intro-to-survival-analysis.llms.md#def-loglogistic) with shape 2 and [median](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) 5, as in [Example: A log-logistic distribution can have its highest hazard at the median](../chapters/intro-to-survival-analysis.llms.md#exm-surv-dist-loglogistic). [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) ${\theta_{T}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = 2$. [Theorem 1.19](#thm-loglogistic-aft-odds) gives the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) at every time:
>
> $$\begin{aligned}
> \frac{{\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}\right\}\mathclose{}}}{{\operatorname{odds}\mathopen{}\left\{1 - {{\mathbb{S}_0}\mathopen{}\left(t\right)\mathclose{}}\right\}\mathclose{}}}
> &= 2^2
> && \text{(acceleration factor to the power of the shape)}
> \\
> &= 4
> && \text{(square)}
> \end{aligned}
> \tag{1.88}$$
>
> The [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} = 2t / (25 + t^2)$. [Theorem 1.15](#thm-aft-hazard) gives the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= 2 \cdot{{{\mathbb{h}}_0}\mathopen{}\left(2t\right)\mathclose{}}
> && \text{(AFT hazard)}
> \\
> &= 2 \cdot\frac{2 \cdot 2t}{25 + (2t)^2}
> && \text{(baseline hazard at the rescaled time)}
> \\
> &= \frac{8t}{25 + (2t)^2}
> && \text{(multiply)}
> \\
> &= \frac{8t}{25 + 4t^2}
> && \text{(square)}
> \end{aligned}
> \tag{1.89}$$
>
> The [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two hazards:
>
> $$\begin{aligned}
> {\theta_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \frac{8t}{25 + 4t^2} \div \frac{2t}{25 + t^2}
> && \text{(ratio of the hazards)}
> \\
> &= \frac{8t}{25 + 4t^2} \cdot\frac{25 + t^2}{2t}
> && \text{(divide by a fraction)}
> \\
> &= \frac{8t (25 + t^2)}{2t (25 + 4t^2)}
> && \text{(multiply the fractions)}
> \\
> &= \frac{4 (25 + t^2)}{25 + 4t^2}
> && \text{(divide the top and bottom by } 2t \text{)}
> \end{aligned}
> \tag{1.90}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is close to 4 at the start, equals $4 \cdot 50 / 125 = 1.6$ at 5 years, and keeps falling toward 1, as [Figure 1.26](#fig-loglogistic-aft-odds) shows. So the model is not a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > loglogistic_surv <- function(t) 25 / (25 + t^2)
> > loglogistic_haz <- function(t) 2 * t / (25 + t^2)
> > event_odds <- function(surv) (1 - surv) / surv
> > years <- seq(0.1, 20, by = 0.1)
> >
> > tibble::tibble(year = years) |>
> >   dplyr::mutate(
> >     rescaled = 2 * year,
> >     surv_base = loglogistic_surv(year),
> >     surv_x = loglogistic_surv(rescaled),
> >     odds_base = event_odds(surv_base),
> >     odds_x = event_odds(surv_x),
> >     haz_base = loglogistic_haz(year),
> >     haz_x = 2 * loglogistic_haz(rescaled),
> >     `Odds ratio` = odds_x / odds_base,
> >     `Hazard ratio` = haz_x / haz_base
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = tidyselect::ends_with(" ratio"),
> >     names_to = "measure",
> >     values_to = "ratio"
> >   ) |>
> >   ggplot() +
> >   aes(x = year, y = ratio, col = measure, linetype = measure) +
> >   geom_line() +
> >   ylim(0, 5) +
> >   labs(
> >     x = "Time (years)",
> >     y = "Ratio versus baseline",
> >     col = NULL,
> >     linetype = NULL
> >   )
> > ```
> >
> > [![Two lines against years from 0 to 20. The odds ratio is a flat line at 4. The hazard ratio starts at 4, is 1.6 at year 5, and is about 1.05 at year 20.](parametric-survival-models_files/figure-revealjs/loglogistic-aft-ratios-1.png)](parametric-survival-models_files/figure-revealjs/loglogistic-aft-ratios-1.png "Figure 1.26: Odds ratio and hazard ratio versus baseline for acceleration factor 2 in Example 1.26.")
> >
> > Figure 1.26: [Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) and [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) for [acceleration factor](#def-acceleration-factor) 2 in [Example 1.26](#exm-loglogistic-aft-odds).

## 1.5 Dataset: Leukemia treatments

To illustrate semi-parametric and parametric survival models, we analyze remission survival times from a clinical trial of 42 pediatric leukemia patients [\[2\]](#ref-kalbfleisch2011statistical). Half of the patients received a new therapy (6-mercaptopurine, 6-MP) and half received a standard control treatment.

The variables in this dataset include:

- `survt`: Remission duration in weeks ($T$).
- `status`: Relapse status (`relapse` = 1 or `censored` = 0).
- `rx`: Treatment assignment (`new` vs `standard`).
- `sex`: Patient sex (`female` vs `male`).
- `surv`: Survival outcome object created with `Surv(time = survt, event = (status == "relapse"))`.

The code reads the copy of the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) that comes with the [`rme` package](https://github.com/Morrison-Lab/rme).

Show R code

``` downlit
library(haven)
library(survival)
anderson <-
  fs::path_package(
    "rme", "extdata/anderson.dta"
  ) |>
  read_dta() |>
  mutate(
    status = status |>
      case_match(
        1 ~ "relapse",
        0 ~ "censored"
      ),
    sex = sex |>
      case_match(
        0 ~ "female",
        1 ~ "male"
      ),

    rx = rx |>
      case_match(
        0 ~ "new",
        1 ~ "standard"
      ),

    surv = Surv(time = survt, event = (status == "relapse"))
  )

print(anderson)
#> # A tibble: 42 × 7
#>    survt status   sex    logwbc rx    lwbc3   surv
#>    <dbl> <chr>    <chr>   <dbl> <chr> <dbl> <Surv>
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

### 1.5.1 Cox semi-parametric model

We fit a [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) comparing standard therapy to new therapy:

Show R code

``` downlit
anderson_cox0 <- coxph(
  formula = surv ~ rx,
  data = anderson
)
summary(anderson_cox0)
#> Call:
#> coxph(formula = surv ~ rx, data = anderson)
#> 
#>   n= 42, number of events= 30 
#> 
#>             coef exp(coef) se(coef)    z Pr(>|z|)    
#> rxstandard 1.572     4.817    0.412 3.81  0.00014 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>            exp(coef) exp(-coef) lower .95 upper .95
#> rxstandard      4.82      0.208      2.15      10.8
#> 
#> Concordance= 0.69  (se = 0.041 )
#> Likelihood ratio test= 16.4  on 1 df,   p=5e-05
#> Wald test            = 14.5  on 1 df,   p=1e-04
#> Score (logrank) test = 17.2  on 1 df,   p=3e-05
```

The estimated log [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) $\hat{\beta}_{\text{PH}}$ for standard treatment relative to new treatment is positive, indicating that standard therapy is associated with a higher hazard of relapse (shorter remission duration).

### 1.5.2 Weibull parametric model

We next fit a parametric Weibull accelerated failure time model using [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html):

Show R code

``` downlit
anderson_weib <- survreg(
  formula = surv ~ rx,
  data = anderson,
  dist = "weibull"
)
summary(anderson_weib)
#> 
#> Call:
#> survreg(formula = surv ~ rx, data = anderson, dist = "weibull")
#>              Value Std. Error     z       p
#> (Intercept)  3.516      0.252 13.96 < 2e-16
#> rxstandard  -1.267      0.311 -4.08 4.5e-05
#> Log(scale)  -0.312      0.147 -2.12   0.034
#> 
#> Scale= 0.732 
#> 
#> Weibull distribution
#> Loglik(model)= -106.6   Loglik(intercept only)= -116.4
#>  Chisq= 19.65 on 1 degrees of freedom, p= 9.3e-06 
#> Number of Newton-Raphson Iterations: 5 
#> n= 42
```

In [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html), regression parameters are reported on the log-time scale ($Y = \log T = \alpha + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}+ \sigma W$). The estimated coefficient $\hat{\beta}_{\text{AFT}}$ for standard treatment is negative, indicating a reduction in log survival time (faster progression to relapse). The scale [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}$ corresponds to $1 / p$. By [Equation 1.84](#eq-weibull-aft-ph-coef), this Weibull model’s estimated [log hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is $\hat{\beta}_{\text{PH}} = -\hat{\beta}_{\text{AFT}} / \hat{\sigma}$.

### 1.5.3 Exponential parametric model

Setting the scale parameter to $\sigma = 1$ ($p = 1$) yields the exponential parametric model:

Show R code

``` downlit
anderson_exp <- survreg(
  formula = surv ~ rx,
  data = anderson,
  dist = "exp"
)
summary(anderson_exp)
#> 
#> Call:
#> survreg(formula = surv ~ rx, data = anderson, dist = "exp")
#>              Value Std. Error     z       p
#> (Intercept)  3.686      0.333 11.06 < 2e-16
#> rxstandard  -1.527      0.398 -3.83 0.00013
#> 
#> Scale fixed at 1 
#> 
#> Exponential distribution
#> Loglik(model)= -108.5   Loglik(intercept only)= -116.8
#>  Chisq= 16.49 on 1 degrees of freedom, p= 4.9e-05 
#> Number of Newton-Raphson Iterations: 4 
#> n= 42
```

In the [exponential model](#def-exp-reg), $\sigma = 1$, so [Equation 1.84](#eq-weibull-aft-ph-coef) becomes:

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} = -\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}
\tag{1.91}$$

The [AFT](#def-aft) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is the negative of the same exponential model’s [log hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).

> **NOTE:**
>
> **Example 1.27 (Exponential rate estimates for the leukemia trial)** By the [MLE of the exponential rate parameter](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp), each group’s estimated hazard rate is its number of relapses divided by its total follow-up time:
>
> Show R code
>
> ``` downlit
> anderson |>
>   summarize(
>     .by = rx,
>     relapses = sum(status == "relapse"),
>     follow_up = sum(survt),
>     rate = relapses / follow_up
>   )
> ```
>
> For the new treatment, 9 relapses over 359 weeks of follow-up give $\hat{{\mathbb{h}}}_{\text{new}} = 9/359 \approx 0.0251$ relapses per week; for the standard treatment, 21 relapses over 182 weeks give $\hat{{\mathbb{h}}}_{\text{standard}} = 21/182 \approx 0.1154$. The estimated log hazard ratio is then:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{\frac{\hat{{\mathbb{h}}}_{\text{standard}}}{\hat{{\mathbb{h}}}_{\text{new}}}\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\frac{21/182}{9/359}\right\}\mathclose{}}
> && \text{(substitute the rate estimates)} \\
> &= {\operatorname{log}\mathopen{}\left\{\frac{21 \cdot 359}{182 \cdot 9}\right\}\mathclose{}}
> && \text{(divide fractions)} \\
> &= {\operatorname{log}\mathopen{}\left\{\frac{7539}{1638}\right\}\mathclose{}}
> && \text{(multiply)} \\
> &\approx 1.527
> && \text{(evaluate)}
> \end{aligned}$$
>
> The [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) fit’s `rxstandard` coefficient, $-1.527$, is the negative of this log hazard ratio, as the exponential AFT model predicts, and its intercept, $3.686$, is ${\operatorname{log}\mathopen{}\left\{359/9\right\}\mathclose{}}$, the log of the estimated mean remission time on the new treatment.

> **NOTE:**
>
> **Example 1.28 (Three estimates of the treatment hazard ratio)** We have [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) three models to the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Each one gives an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), standard treatment divided by new treatment. For the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) and [exponential models](#def-exp-reg), we compute it from the [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [Equation 1.84](#eq-weibull-aft-ph-coef).
>
> Show R code
>
> ``` downlit
> aft_to_ph <- function(fit) {
>   -coef(fit)[["rxstandard"]] / fit$scale
> }
> log_hr <- c(
>   Cox = coef(anderson_cox0)[["rxstandard"]],
>   Weibull = aft_to_ph(anderson_weib),
>   Exponential = aft_to_ph(anderson_exp)
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble::tibble(
> >   Model = names(log_hr),
> >   `Log hazard ratio` = log_hr,
> >   `Hazard ratio` = exp(log_hr)
> > ) |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > | Model       | Log hazard ratio | Hazard ratio |
> > |:------------|-----------------:|-------------:|
> > | Cox         |             1.57 |         4.82 |
> > | Weibull     |             1.73 |         5.65 |
> > | Exponential |             1.53 |         4.60 |
> >
> > Table 1.3: The three models give different [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).
>
> In [Table 1.3](#tbl-aft-ph-hr), the Weibull estimate is not equal to the [Cox](../chapters/proportional-hazards-models.llms.md#def-ph-model) estimate. If we put the Cox estimate into [Equation 1.84](#eq-weibull-aft-ph-coef), we get $-0.732 \times 1.572 \approx -1.151$. The [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) coefficient is $-1.267$.
>
> The models differ in what they assume about the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard). The exponential model assumes that it is constant. The Weibull model lets it increase or decrease. The [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) makes no assumption about its shape. [Figure 1.27](#fig-aft-ph-hr) compares the two parametric models with the [Kaplan-Meier curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > fitted_curves <- expand.grid(
> >   time = seq(0, 35, by = 0.25),
> >   rx = c("new", "standard")
> > ) |>
> >   dplyr::mutate(
> >     Weibull = 1 - psurvreg(
> >       time,
> >       mean = predict(anderson_weib, data.frame(rx = rx), type = "lp"),
> >       scale = anderson_weib$scale
> >     ),
> >     Exponential = 1 - psurvreg(
> >       time,
> >       mean = predict(anderson_exp, data.frame(rx = rx), type = "lp"),
> >       distribution = "exponential"
> >     )
> >   ) |>
> >   tidyr::pivot_longer(
> >     c(Weibull, Exponential),
> >     names_to = "Model",
> >     values_to = "survival"
> >   )
> > km_curves <- survfit(surv ~ rx, data = anderson) |>
> >   survfit0() |>
> >   broom::tidy() |>
> >   dplyr::mutate(rx = sub("rx=", "", strata))
> > ggplot2::ggplot() +
> >   ggplot2::geom_step(
> >     data = km_curves,
> >     ggplot2::aes(x = time, y = estimate, group = rx),
> >     color = "gray50"
> >   ) +
> >   ggplot2::geom_line(
> >     data = fitted_curves,
> >     ggplot2::aes(x = time, y = survival, color = Model, linetype = Model)
> >   ) +
> >   ggplot2::facet_wrap(
> >     ggplot2::vars(rx),
> >     labeller = ggplot2::as_labeller(
> >       c(new = "New treatment", standard = "Standard treatment")
> >     )
> >   ) +
> >   ggplot2::scale_color_manual(
> >     values = c(Weibull = "#0072B2", Exponential = "#D55E00")
> >   ) +
> >   ggplot2::labs(x = "Time (weeks)", y = "Probability of remission") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Kaplan-Meier curves for remission in the two treatment groups, with smooth curves from the Weibull and exponential models. In the new treatment group, the exponential curve starts below the Weibull curve and crosses it near week 20, at about 0.6. In the standard treatment group, the curves cross near week 12, at about 0.25. Both curves stay close to the Kaplan-Meier steps.](parametric-survival-models_files/figure-revealjs/aft-ph-hr-curves-1.png)](parametric-survival-models_files/figure-revealjs/aft-ph-hr-curves-1.png "Figure 1.27: The Weibull and exponential models give different survival curves for the same data. The gray steps are the Kaplan-Meier estimates.")
> >
> > Figure 1.27: The [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) and [exponential models](#def-exp-reg) give different [survival curves](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) for the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The gray steps are the [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator).

### 1.5.4 Diagnostic: complementary log-log survival plot

To check whether a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) is reasonable, we inspect the complementary log-log transformation of the [Kaplan-Meier survival curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), $\log(-\log \mathop{\hat{\mathbb{S}}}\nolimits(t)) = p \log \lambda + p \log t$, in [Figure 1.28](#fig-weibull-cloglog-check):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # plot the cumulative hazard H(t) = -log(S(t)) against time on log-spaced axes,
> # so that the ticks are in weeks and in units of cumulative hazard,
> # rather than in the logs of those quantities;
> # log10 is not finite at 0, so leave out the points where H(t) = 0
> # (before the first event) and where S(t) = 0 (so that H(t) is infinite):
> survfit(
>   formula = surv ~ rx,
>   data = anderson
> ) |>
>   broom::tidy() |>
>   dplyr::mutate(cumhaz = -log(estimate)) |>
>   dplyr::filter(time > 0, cumhaz > 0, is.finite(cumhaz)) |>
>   ggplot() +
>   aes(x = time, y = cumhaz, col = strata) +
>   geom_step() +
>   theme_bw() +
>   scale_x_continuous(
>     trans = "log10",
>     labels = scales::label_number(drop0trailing = TRUE, big.mark = ","),
>     name = "Time (weeks, log scale)"
>   ) +
>   scale_y_continuous(
>     trans = "log10",
>     labels = scales::label_number(drop0trailing = TRUE, big.mark = ","),
>     name = "Cumulative hazard H(t) (log scale)"
>   ) +
>   theme(legend.position = "bottom", legend.title = element_blank())
> ```
>
> [![Two step curves of cumulative hazard against weeks, both on log scales. The standard treatment curve rises from 0.1 at week 1 to about 3 at week 22. The new treatment curve stays lower, from about 0.15 at week 6 to 0.8 after week 23. The two curves are roughly parallel.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-12-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-12-1.png "Figure 1.28: Estimated cumulative hazard curves in the two arms of the leukemia trial, on log-spaced axes (complementary log-log survival curves).")
>
> Figure 1.28: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves in the two arms of the leukemia trial, on log-spaced axes (complementary log-log [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn)).

If the complementary log-log curves are approximately linear and parallel across treatment groups, then a Weibull proportional hazards model is appropriate.

## 1.6 Changing the Unit of Time

The leukemia trial recorded time in weeks, but another study might report the same [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) per year.

Show R code

``` downlit
weeks_per_year <- 365.25 / 7
haz_week <- anderson |>
  summarize(
    .by = rx,
    rate = sum(status == "relapse") / sum(survt)
  ) |>
  pull(rate, name = rx)
```

> **NOTE:**
>
> **Exercise 1.5 (A hazard per week and per year)** In the leukemia trial, the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential)’s [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for the standard treatment is 0.1154 relapses per week ([Example 1.27](#exm-anderson-exp-mle)). A year has about 52.18 weeks.
>
> Find this estimated hazard in relapses per year.

> **NOTE:**
>
> *Solution 1.3* (A hazard per week and per year). A year holds 52.18 times as much [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time as a week does, so the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) per year is that many times as large:
>
> $$\begin{aligned}
> 0.1154 \ \frac{\text{relapses}}{\text{week}}
> \times 52.18 \ \frac{\text{weeks}}{\text{year}}
> &\approx 6.02 \ \frac{\text{relapses}}{\text{year}}
> && \text{(weeks} / \text{weeks} = 1 \text{)}
> \end{aligned}
> \tag{1.92}$$

> **NOTE:**
>
> **Theorem 1.20 (Changing the unit of time multiplies the hazard by the size of the new unit)** Let $T$ be a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) with [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}_T$. Let one new unit of time equal $c > 0$ old units, so that the same time in new units is $U \stackrel{\text{def}}{=}T / c$. Then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $U$ is $c$ times the hazard of $T$ at the same moment:
>
> $${\mathbb{h}}_U(u) = c \, {\mathbb{h}}_T(cu)
> \tag{1.93}$$

> **NOTE:**
>
> *Proof*. First find the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of $U$:
>
> $$\begin{aligned}
> \mathbb{S}_U(u)
> &= {\Pr\mathopen{}\left(U > u\right)\mathclose{}}
> && \text{(survival function)} \\
> &= {\Pr\mathopen{}\left(T / c > u\right)\mathclose{}}
> && \text{(definition of } U \text{)} \\
> &= {\Pr\mathopen{}\left(T > cu\right)\mathclose{}}
> && \text{(multiply by } c > 0 \text{)} \\
> &= \mathbb{S}_T(cu)
> && \text{(survival function)}
> \end{aligned}
> \tag{1.94}$$
>
> Next find the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz):
>
> $$\begin{aligned}
> {\mathbb{H}}_U(u)
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}_U(u)\right\}\mathclose{}}
> && \text{(cumulative hazard)} \\
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}_T(cu)\right\}\mathclose{}}
> && \text{(substitute)} \\
> &= {\mathbb{H}}_T(cu)
> && \text{(cumulative hazard)}
> \end{aligned}
> \tag{1.95}$$
>
> Then [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) to find the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard):
>
> $$\begin{aligned}
> {\mathbb{h}}_U(u)
> &= \frac{d }{d u} {\mathbb{H}}_U(u)
> && \text{(hazard)} \\
> &= \frac{d }{d u} {\mathbb{H}}_T(cu)
> && \text{(substitute)} \\
> &= {\mathbb{h}}_T(cu) \cdot \frac{d }{d u} (cu)
> && \text{(chain rule)} \\
> &= {\mathbb{h}}_T(cu) \cdot c
> && \text{(differentiate)} \\
> &= c \, {\mathbb{h}}_T(cu)
> && \text{(reorder)}
> \end{aligned}
> \tag{1.96}$$

> **NOTE:**
>
> **Example 1.29 (The leukemia relapse hazard in weeks and in years)** [Figure 1.29](#fig-time-unit-hazard) shows the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) model’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) relapse [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for the standard treatment, with time in weeks and with time in years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > stopifnot(anderson_weib$iter[1] < survreg.control()$iter.max)
> > weib_shape <- 1 / anderson_weib$scale
> > weib_rate <- exp(-sum(coef(anderson_weib)))
> > weeks <- seq(0, 26, by = 0.1)
> > haz_weib_week <-
> >   weib_shape * weib_rate * (weib_rate * weeks)^(weib_shape - 1)
> >
> > units <- c("Weeks", "Years")
> > time_unit_curves <- tibble(
> >   unit = rep(units, each = length(weeks)),
> >   time = c(weeks, weeks / weeks_per_year),
> >   hazard = c(haz_weib_week, haz_weib_week * weeks_per_year)
> > )
> > ggplot(time_unit_curves) +
> >   aes(x = time, y = hazard) +
> >   geom_line(linewidth = 0.9, color = "#0072B2") +
> >   facet_wrap(vars(unit), scales = "free") +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Time since the start of follow-up (weeks or years)",
> >     y = "Estimated hazard\n(relapses per week or per year)"
> >   )
> > ```
> >
> > [![Two panels, each with one rising curve of the same shape. In the panel for weeks, the hazard rises from 0 to about 0.21 over 26 weeks. In the panel for years, it rises from 0 to about 11 over half a year.](parametric-survival-models_files/figure-revealjs/time-unit-hazard-plot-1.png)](parametric-survival-models_files/figure-revealjs/time-unit-hazard-plot-1.png "Figure 1.29: The estimated hazard has the same shape in both units of time. Each value per year is 52.18 times the value per week.")
> >
> > Figure 1.29: The [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) has the same shape in both units of time. Each value per year is 52.18 times the value per week.
>
> At 10 weeks, the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 0.147 relapses per week. By [Theorem 1.20](#thm-time-unit-hazard), with $c = 52.18$ weeks per year, the same hazard is 7.67 relapses per year.

> **NOTE:**
>
> **Exercise 1.6 (A hazard ratio with time in years)** In the leukemia trial, an [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) gives [estimated hazards](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of 0.1154 relapses per week for the standard treatment and 0.0251 for the new treatment. Their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is 4.6.
>
> Find the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) when time is in years.

> **NOTE:**
>
> *Solution 1.4* (A hazard ratio with time in years). Changing from weeks to years multiplies both [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) by $c = 52.18$, as [Theorem 1.20](#thm-time-unit-hazard) shows. That factor cancels:
>
> $$\begin{aligned}
> \frac{c \cdot 0.1154}{c \cdot 0.0251}
> &= \frac{0.1154}{0.0251}
> && \text{(divide top and bottom by } c \text{)} \\
> &\approx 4.6
> && \text{(divide)}
> \end{aligned}
> \tag{1.97}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is the same as it was with time in weeks.

> **NOTE:**
>
> **Corollary 1.3 (The hazard ratio does not depend on the unit of time)** Let $T_1$ and $T_0$ be [continuous random variables](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) for two groups, with [hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}_{T_1}$ and ${\mathbb{h}}_{T_0}$. Let $U_1 \stackrel{\text{def}}{=}T_1 / c$ and $U_0 \stackrel{\text{def}}{=}T_0 / c$ be the same times in a new unit equal to $c > 0$ old units. By [Theorem 1.20](#thm-time-unit-hazard), at every moment when group 0’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is positive, the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two hazards is the same in both units:
>
> $$\frac{{\mathbb{h}}_{U_1}(u)}{{\mathbb{h}}_{U_0}(u)} = \frac{{\mathbb{h}}_{T_1}(cu)}{{\mathbb{h}}_{T_0}(cu)}
> \tag{1.98}$$

> **NOTE:**
>
> *Proof*. Apply [Theorem 1.20](#thm-time-unit-hazard) to each group:
>
> $$\begin{aligned}
> \frac{{\mathbb{h}}_{U_1}(u)}{{\mathbb{h}}_{U_0}(u)}
> &= \frac{c \, {\mathbb{h}}_{T_1}(cu)}{c \, {\mathbb{h}}_{T_0}(cu)}
> && \text{(new unit)} \\
> &= \frac{{\mathbb{h}}_{T_1}(cu)}{{\mathbb{h}}_{T_0}(cu)}
> && \text{(divide top and bottom by } c \text{)}
> \end{aligned}
> \tag{1.99}$$

> **NOTE:**
>
> **Example 1.30 (The leukemia hazard ratio with time in weeks and in years)**
>
> We fit the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) for treatment twice, first with time in weeks and then with time in years:
>
> Show R code
>
> ``` downlit
> anderson_cox_years <- coxph(
>   Surv(survt / weeks_per_year, status == "relapse") ~ rx,
>   data = anderson
> )
> stopifnot(
>   anderson_cox0$iter < coxph.control()$iter.max,
>   anderson_cox_years$iter < coxph.control()$iter.max
> )
> c(
>   weeks = exp(coef(anderson_cox0)[["rxstandard"]]),
>   years = exp(coef(anderson_cox_years)[["rxstandard"]])
> )
> #>   weeks   years 
> #> 4.81687 4.81687
> ```
>
> Both fits [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that the relapse [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) on the standard treatment is 4.82 times the hazard on the new treatment.

> **NOTE:**
>
> *Remark 1.2* (A hazard can be any number from 0 upward).
>
> [A hazard is never negative](https://morrison-lab.github.io/pds/survival-hazard.html#thm-hazard-nonnegative), but it can be arbitrarily large. By [Theorem 1.20](#thm-time-unit-hazard), any positive hazard is larger than 1 when the unit of time is long enough.
>
> For the standard treatment in the leukemia trial, the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential)’s [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 0.1154 relapses per week. This hazard is larger than 1 in every unit of time longer than $1 / 0.1154 \approx 8.7$ weeks.
>
> So a hazard has no meaning without its unit of time.
>
> [Densities](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) can also be arbitrarily large: [the maximum of a Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#thm-normal-density-max) increases toward infinity as the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) decreases toward 0.

# 2 Combining left-truncation and interval-censoring

In observational studies and clinical trials, complex observation schemes can introduce both **[left-truncation](../chapters/nonparametric-survival-analysis.llms.md#def-left-truncation)** (delayed entry) and **[interval-censoring](../chapters/nonparametric-survival-analysis.llms.md#def-interval-censoring)**. Left-truncation occurs when subjects enter the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) only after surviving past an entry time $L_{\text{entry}} > 0$. Interval-censoring occurs when the exact event time $T_i$ is unknown, but is known to fall within an interval $(L_i, R_i]$.

Standard software tools in R make distinct trade-offs between these two observation mechanisms:

> `coxph` does left truncation but not left (or interval) censoring; `survreg` does interval censoring but not left truncation (or time dependent covariates).
>
> — Terry Therneau, [R-help, August 31, 2015](https://stat.ethz.ch/pipermail/r-help/2015-August/431733.html)

In particular, [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) constructs risk sets dynamically at each observed failure time $t_j$ using counting process format (`time1 = entry`, `time2 = exit`), enabling seamless handling of left-truncation. However, because [partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) relies on ordered exact failure times, standard Cox models cannot easily accommodate interval-censored data.

Conversely, [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) accommodates interval-censored outcomes via `Surv(time1 = L, time2 = R, type = "interval")` by maximizing the interval parametric [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) $\mathbb{P}(L_i < T_i \le R_i) = \mathbb{F}_0(R_i) - \mathbb{F}_0(L_i)$. However, standard [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) assumes all subjects enter observation at time 0, and does not condition likelihood terms on surviving past a delayed entry time $L_{\text{entry}}$.

When a study contains both delayed entry and interval-censored event times, specialized tooling is needed. Among the following R packages, only `flexsurv` handles both features together; the other two are listed because they cover interval censoring well and are the usual starting points, not because they solve the truncation half:

- `flexsurv`: Fits flexible parametric survival models and allows custom likelihood specifications that incorporate both left-truncation conditioning and interval-censored bounds.
- `icenReg`: Fits regression models for interval-censored data: Cox proportional-hazards, proportional-odds, and accelerated failure time. Semi-parametric and fully parametric forms are both available, but the fully parametric option covers the AFT models only. It does not itself provide left-truncation conditioning.
- `interval`: Fits nonparametric survival curves (NPMLE) for interval-censored data and provides weighted logrank and Wilcoxon-type tests [\[6\]](#ref-fay2010exact). It is nonparametric throughout, so it supports neither regression nor truncation.

# 3 Gamma Regression

The other models on this page describe times, which may be [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). Other positive [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are fully observed, such as medical costs and laboratory measurements. [Gamma regression](#def-gamma-regression) is a model for those outcomes.

> **NOTE:**
>
> **Definition 3.1 (Gamma regression model)**
>
> Let $Y$ be a positive [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The **gamma regression model** is the [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) in which $Y$ has a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with shape $\alpha$ and mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ [\[7, Sec. 8.2, pp. 314–316\]](#ref-vittinghoff2e):
>
> $$Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\sim {\operatorname{Gam}\mathopen{}\left(\alpha, \frac{\alpha}{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}\right)\mathclose{}} \tag{3.1}$$
>
> The shape $\alpha$ is the same for every covariate pattern. The model can use any [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) for the mean. A common choice is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log): the model then sets ${\operatorname{log}\mathopen{}\left\{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> **Example 3.1 (Urinary copper by stage of liver disease)** A clinical trial in primary biliary cholangitis, a liver disease, measured each patient’s urinary copper in micrograms per day. The `survival` package has these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in `pbc`. We fit a [gamma regression model](#def-gamma-regression) with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is urinary copper, and the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is the stage of the disease, from 1 to 4:
>
> Show R code
>
> ``` downlit
> copper_data <- survival::pbc |>
>   dplyr::filter(!is.na(copper), !is.na(stage)) |>
>   dplyr::mutate(stage = factor(stage))
> copper_gamma <- glm(
>   copper ~ stage,
>   family = Gamma(link = "log"),
>   data = copper_data
> )
> stopifnot(copper_gamma$converged)
> ```
>
> The model describes the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the mean, and stage 1 is the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). So if $\hat{\beta}_j$ is the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for stage $j$, then ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_j\right\}\mathclose{}}$ is an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), stage $j$ divided by stage 1 [\[7, Sec. 8.2.3, p. 316\]](#ref-vittinghoff2e).
>
> In [Figure 3.1](#fig-gamma-copper-fit), the estimated mean increases with stage. The estimated mean in stage 4 is 2.02 times the mean in stage 1 (95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval): 1.32, 3.10).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > copper_means <- data.frame(stage = levels(copper_data$stage))
> > copper_means$copper <- predict(
> >   copper_gamma,
> >   newdata = copper_means,
> >   type = "response"
> > )
> > ggplot2::ggplot(copper_data) +
> >   ggplot2::aes(x = stage, y = copper) +
> >   ggplot2::geom_jitter(width = 0.15, height = 0, alpha = 0.3) +
> >   ggplot2::geom_point(data = copper_means, color = "#D55E00", size = 4) +
> >   ggplot2::labs(x = "Disease stage", y = "Urinary copper (micrograms/day)")
> > ```
> >
> > [![Urinary copper of each patient, plotted by disease stage from 1 to 4. Most patients in every stage are below 200 micrograms per day, with a long upper tail that reaches about 590. Orange points mark the fitted means, which rise from about 63 in stage 1 to about 127 in stage 4.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-14-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 3.1: Urinary copper is positive and skewed to the right in every disease stage. Orange dots are the means fitted by the gamma regression model.")
> >
> > Figure 3.1: Urinary copper is positive and skewed to the right in every disease stage. Orange dots are the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by the [gamma regression model](#def-gamma-regression).

> **NOTE:**
>
> **Exercise 3.1 (Standard deviation of a gamma outcome)** Suppose that $Y$ follows the [gamma regression model](#def-gamma-regression) with shape $\alpha = 4$, and that the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 10$.
>
> Find the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $Y$ given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

> **NOTE:**
>
> *Solution 3.1* (Standard deviation of a gamma outcome). By [Equation 3.1](#eq-gamma-regression), the [rate parameter](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is $4/10 = 0.4$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is [its shape divided by the square of its rate](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance):
>
> $$\begin{aligned}
> {\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \sqrt{{{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}} && \text{(definition of SD)} \\
> &= \sqrt{\frac{4}{0.4^2}} && \text{(gamma variance)} \\
> &= \frac{\sqrt{4}}{0.4} && \text{(root of a quotient)} \\
> &= \frac{2}{0.4} && \text{(square root)} \\
> &= 5 && \text{(division)}
> \end{aligned}
> \tag{3.2}$$
>
> The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is half of the mean.

> **NOTE:**
>
> **Theorem 3.1 (The standard deviation is proportional to the mean in gamma regression)** If $Y$ follows the [gamma regression model](#def-gamma-regression) with shape $\alpha$, then the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $Y$ is the mean divided by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the shape:
>
> $${\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\sqrt{\alpha}} \tag{3.3}$$
>
> It is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the mean: ${\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \propto \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.

> **NOTE:**
>
> *Proof*. Let $\lambda \stackrel{\text{def}}{=}\alpha / \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [rate parameter](https://morrison-lab.github.io/pds/distributions.html#def-gamma) in [Equation 3.1](#eq-gamma-regression). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is [its shape divided by the square of its rate](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance):
>
> $$\begin{aligned}
> {\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \sqrt{{{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}} && \text{(definition of SD)} \\
> &= \sqrt{\frac{\alpha}{\lambda^2}} && \text{(gamma variance)} \\
> &= \frac{\sqrt{\alpha}}{\lambda} && \text{(root of a quotient)} \\
> &= \sqrt{\alpha} \cdot \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\alpha} && \text{(substitute } \lambda \text{)} \\
> &= \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\sqrt{\alpha}} && \text{(} \sqrt{\alpha} / \alpha = 1 / \sqrt{\alpha} \text{)}
> \end{aligned}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.2 (Spread of urinary copper by stage)** By [Theorem 3.1](#thm-gamma-regression-sd), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) to the mean should be about the same in every disease stage. [Figure 3.2](#fig-gamma-copper-sd) compares the two quantities by stage.
>
> Show R code
>
> ``` downlit
> copper_spread <- copper_data |>
>   dplyr::summarize(
>     mean = mean(copper),
>     sd = sd(copper),
>     .by = stage
>   ) |>
>   dplyr::arrange(stage) |>
>   dplyr::mutate(ratio = sd / mean)
> # the dispersion that glm() reports estimates 1 / shape
> copper_slope <- sqrt(summary(copper_gamma)$dispersion)
> ```
>
> The four ratios are 0.75, 0.79, 0.81, 0.83. The model’s single [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the ratio, $1/\sqrt{\hat{\alpha}}$, is 0.81.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(copper_spread) +
> >   ggplot2::aes(x = mean, y = sd) +
> >   ggplot2::geom_abline(
> >     intercept = 0,
> >     slope = copper_slope,
> >     color = "#D55E00"
> >   ) +
> >   ggplot2::geom_point(size = 2) +
> >   ggplot2::geom_text(
> >     ggplot2::aes(label = paste("Stage", stage)),
> >     hjust = -0.1,
> >     vjust = 1.6
> >   ) +
> >   ggplot2::expand_limits(x = c(0, 150), y = 0) +
> >   ggplot2::labs(
> >     x = "Mean urinary copper (micrograms/day)",
> >     y = "Standard deviation (micrograms/day)"
> >   )
> > ```
> >
> > [![Standard deviation of urinary copper plotted against its mean, with one labeled point for each of the four disease stages. The points rise from a mean of 63 and standard deviation of 47 to a mean of 127 and standard deviation of 106. They lie close to a straight line through the origin.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-15-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-15-1.png "Figure 3.2: The standard deviation of urinary copper is nearly proportional to its mean. The line shows the standard deviation that the gamma regression model implies.")
> >
> > Figure 3.2: The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of urinary copper is nearly [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to its mean. The line shows the standard deviation that the [gamma regression model](#def-gamma-regression) implies.

> **NOTE:**
>
> **Example 3.3 (Gamma regression compared with a model for log copper)** Another way to analyze a skewed positive [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is to fit a linear model to its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log). Exponentiating that model’s [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) does not [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean outcome. If the logarithm of the outcome has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), then the result estimates the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) [\[7, Sec. 8.2, p. 314\]](#ref-vittinghoff2e).
>
> Show R code
>
> ``` downlit
> copper_log <- lm(log(copper) ~ stage, data = copper_data)
> copper_compare <- copper_data |>
>   dplyr::summarize(
>     mean = mean(copper),
>     median = median(copper),
>     .by = stage
>   ) |>
>   dplyr::arrange(stage)
> copper_compare$gamma <- predict(
>   copper_gamma,
>   newdata = copper_compare,
>   type = "response"
> )
> copper_compare$log <- exp(
>   predict(copper_log, newdata = copper_compare)
> )
> copper_4 <- round(copper_compare[4, -1], 1)
> ```
>
> In stage 4, the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is 127.1 and the [sample median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) is 98.5. [Gamma regression](#def-gamma-regression) fits 127.1, and the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) copper gives 94.6. [Figure 3.3](#fig-gamma-vs-log-outcome) shows all four stages.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > copper_long <- copper_compare |>
> >   tidyr::pivot_longer(-stage, names_to = "quantity") |>
> >   dplyr::mutate(
> >     quantity = factor(
> >       quantity,
> >       levels = c("mean", "gamma", "median", "log"),
> >       labels = c(
> >         "Sample mean", "Gamma regression",
> >         "Sample median", "Model for log copper"
> >       )
> >     )
> >   )
> > ggplot2::ggplot(copper_long) +
> >   ggplot2::aes(x = stage, y = value, color = quantity, shape = quantity) +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::scale_shape_manual(values = c(1, 4, 2, 3)) +
> >   ggplot2::scale_color_manual(
> >     values = c("black", "#D55E00", "black", "#0072B2")
> >   ) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Disease stage",
> >     y = "Urinary copper (micrograms/day)",
> >     color = NULL, shape = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::guides(
> >     color = ggplot2::guide_legend(nrow = 2),
> >     shape = ggplot2::guide_legend(nrow = 2)
> >   )
> > ```
> >
> > [![Urinary copper by disease stage, with four symbols for each stage. The gamma regression fit lies exactly on the sample mean in every stage. The exponentiated fit from the model for log copper lies well under the mean in every stage. It is close to the sample median in stages 2, 3 and 4, and under the median in stage 1.](parametric-survival-models_files/figure-revealjs/unnamed-chunk-16-1.png)](parametric-survival-models_files/figure-revealjs/unnamed-chunk-16-1.png "Figure 3.3: Gamma regression describes the mean of urinary copper, and the model for log copper does not.")
> >
> > Figure 3.3: [Gamma regression](#def-gamma-regression) describes the mean of urinary copper, and the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) copper does not.

Back to top

## References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

J. D. Kalbfleisch and R. L. Prentice, *The statistical analysis of failure time data*. John Wiley & Sons, 2011.

\[3\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[4\]

Wikipedia contributors, “Accelerated failure time model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Accelerated_failure_time_model>

\[5\]

Wikipedia contributors, “Gumbel distribution — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Gumbel_distribution>

\[6\]

M. P. Fay and P. A. Shaw, “Exact and asymptotic weighted logrank tests for interval censored data: The interval R package,” *Journal of Statistical Software*, vol. 36, no. 2, pp. 1–34, 2010, doi: [10.18637/jss.v036.i02](https://doi.org/10.18637/jss.v036.i02).

\[7\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>
