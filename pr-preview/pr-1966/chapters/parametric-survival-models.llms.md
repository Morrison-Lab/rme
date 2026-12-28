# Parametric Survival Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-28: 8:14:16 (UTC)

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

The [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) is the baseline parametric model in survival analysis. It assumes a constant [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $\lambda > 0$ over time. This constant hazard implies that the event probability in any short interval depends only on the interval duration and not on elapsed time (the memoryless property).

$$\begin{aligned}
\mathbb{f}(t) &\stackrel{\text{def}}{=}\lambda \text{e}^{-\lambda t} && \text{(probability density function definition for $t \ge 0$)} \\
{\operatorname{log}\mathopen{}\left\{\mathbb{f}(t)\right\}\mathclose{}} &= {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} - \lambda t && \text{(taking natural logarithm of density)} \\
\mathbb{F}(t) &\stackrel{\text{def}}{=}\int_{0}^{t} \mathbb{f}(u) du && \text{(cumulative distribution function definition)} \\
&= \int_{0}^{t} \lambda \text{e}^{-\lambda u} du && \text{(substituting probability density function)} \\
&= \mathopen{}\left[ -\text{e}^{-\lambda u} \right]\mathclose{}_{0}^{t} && \text{(evaluating antiderivative)} \\
&= 1 - \text{e}^{-\lambda t} && \text{(evaluating limits of integration)} \\
\mathbb{S}(t) &\stackrel{\text{def}}{=}1 - \mathbb{F}(t) && \text{(survival function definition)} \\
&= 1 - \mathopen{}\left(1 - \text{e}^{-\lambda t}\right)\mathclose{} && \text{(substituting cumulative distribution function)} \\
&= \text{e}^{-\lambda t} && \text{(simplifying terms)} \\
{\mathbb{H}}(t) &\stackrel{\text{def}}{=}-{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}} && \text{(cumulative hazard function definition)} \\
&= -{\operatorname{log}\mathopen{}\left\{\text{e}^{-\lambda t}\right\}\mathclose{}} && \text{(substituting survival function)} \\
&= \lambda t && \text{(simplifying logarithm of exponential)} \\
{\mathbb{h}}(t) &\stackrel{\text{def}}{=}\frac{\partial}{\partial t} {\mathbb{H}}(t) && \text{(hazard function definition as derivative of cumulative hazard)} \\
&= \frac{\partial}{\partial t} (\lambda t) && \text{(substituting cumulative hazard)} \\
&= \lambda && \text{(differentiating linear term)} \\
{\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} &\stackrel{\text{def}}{=}\int_{0}^{\infty} \mathbb{S}(t) dt && \text{(expectation formula for non-negative continuous random variable)} \\
&= \int_{0}^{\infty} \text{e}^{-\lambda t} dt && \text{(substituting survival function)} \\
&= \mathopen{}\left[ -\frac{1}{\lambda} \text{e}^{-\lambda t} \right]\mathclose{}_{0}^{\infty} && \text{(evaluating antiderivative)} \\
&= \lambda^{-1} && \text{(evaluating limits of integration)}
\end{aligned}$$

> **NOTE:**
>
> **Theorem 1 (The exponential distribution is memoryless)** If $T$ has an exponential distribution with rate $\lambda > 0$, then for all $s \ge 0$ and $t \ge 0$,
>
> $$\mathbb{P}(T > s + t \mid T > s) = \mathbb{P}(T > t).$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \mathbb{P}(T > s + t \mid T > s)
> &= \frac{\mathbb{P}(T > s + t,\ T > s)}{\mathbb{P}(T > s)}
> && \text{(definition of conditional probability)} \\
> &= \frac{\mathbb{P}(T > s + t)}{\mathbb{P}(T > s)}
> && \text{(the event } T > s + t \text{ implies } T > s \text{)} \\
> &= \frac{\mathbb{S}(s + t)}{\mathbb{S}(s)}
> && \text{(definition of the survival function)} \\
> &= \frac{\text{e}^{-\lambda (s + t)}}{\text{e}^{-\lambda s}}
> && \text{(exponential survival function)} \\
> &= \text{e}^{-\lambda (s + t) + \lambda s}
> && \text{(quotient rule for exponentials)} \\
> &= \text{e}^{-\lambda t}
> && \text{(cancel } \lambda s \text{)} \\
> &= \mathbb{P}(T > t)
> && \text{(exponential survival function)}
> \end{aligned}$$

> **NOTE:**
>
> **Example 1 (Remaining survival after 10 event-free weeks)** Let $T$ be exponential with rate $\lambda = 0.1$ events per week. For a subject who has been event-free for $s = 10$ weeks, the probability of lasting at least $t = 5$ more weeks is:
>
> $$\begin{aligned}
> \mathbb{P}(T > 15 \mid T > 10)
> &= \frac{\text{e}^{-0.1 \cdot 15}}{\text{e}^{-0.1 \cdot 10}}
> && \text{(ratio of survival functions)} \\
> &= \frac{\text{e}^{-1.5}}{\text{e}^{-1}}
> && \text{(multiply)} \\
> &= \text{e}^{-0.5}
> && \text{(quotient rule for exponentials)} \\
> &\approx 0.6065
> && \text{(evaluate)}
> \end{aligned}$$
>
> This value equals $\mathbb{P}(T > 5) = \text{e}^{-0.1 \cdot 5} = \text{e}^{-0.5}$, the probability that a new subject lasts 5 weeks: the 10 weeks already survived do not change the outlook.

> **NOTE:**
>
> **Example 2 (A Weibull distribution with shape 2 is not memoryless (counterexample))** Now let $T$ be Weibull with $\lambda = 0.1$ and $p = 2$, so $\mathbb{S}(t) = \text{e}^{-(0.1 t)^2}$ and the hazard increases over time. Then:
>
> $$\begin{aligned}
> \mathbb{P}(T > 15 \mid T > 10)
> &= \frac{\text{e}^{-(0.1 \cdot 15)^2}}{\text{e}^{-(0.1 \cdot 10)^2}}
> && \text{(ratio of survival functions)} \\
> &= \frac{\text{e}^{-(1.5)^2}}{\text{e}^{-(1)^2}}
> && \text{(multiply)} \\
> &= \frac{\text{e}^{-2.25}}{\text{e}^{-1}}
> && \text{(square)} \\
> &= \text{e}^{-1.25}
> && \text{(quotient rule for exponentials)} \\
> &\approx 0.2865
> && \text{(evaluate)}
> \end{aligned}$$
>
> whereas $\mathbb{P}(T > 5) = \text{e}^{-(0.5)^2} = \text{e}^{-0.25} \approx 0.7788$. A subject who has already lasted 10 weeks is less likely to last 5 more weeks than a new subject is, because the hazard has risen in the meantime.

> **NOTE:**
>
> **Theorem 2 (The standard error of the estimated hazard is the estimate divided by the square root of the number of events)** Suppose we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}(t) = {\lambda}$ of an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) by [the number of events divided by the follow-up time](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp), under the conditions given there. Let $d_i$ be 1 if we observe the event of person $i$ and 0 otherwise. Then the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{{\lambda}}$ from the [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#rem-observed-information-se) is the estimated hazard divided by the square root of the number of observed events:
>
> $${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{{\lambda}}\right)\mathclose{}} = \frac{\hat{{\lambda}}}{\sqrt{\sum_{i=1}^nd_i}}
> \tag{1}$$

> **NOTE:**
>
> *Proof*. The [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) is the negative of the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of the [log-likelihood](../chapters/intro-to-survival-analysis.llms.md#eq-exp-cens-hess), and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is its [inverse](https://morrison-lab.github.io/mds/algebra-basics.html#def-reciprocal) at ${\lambda}= \hat{{\lambda}}$:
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
> \tag{2}$$

> **NOTE:**
>
> **Example 3 (Watching longer without new events does not make the estimate relatively more precise)**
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

Using the parameterization of Kalbfleisch and Prentice [\[2\]](#ref-kalbfleisch2011statistical):

$$\begin{aligned}
\mathbb{f}(t) &\stackrel{\text{def}}{=}\lambda p (\lambda t)^{p-1} \text{e}^{-(\lambda t)^p} && \text{(probability density function for $t \ge 0$)} \\
\mathbb{F}(t) &\stackrel{\text{def}}{=}\int_{0}^{t} \mathbb{f}(u) du && \text{(cumulative distribution function definition)} \\
&= \int_{0}^{t} \lambda p (\lambda u)^{p-1} \text{e}^{-(\lambda u)^p} du && \text{(substituting density function)} \\
&= \mathopen{}\left[ -\text{e}^{-(\lambda u)^p} \right]\mathclose{}_{0}^{t} && \text{(evaluating antiderivative via substitution $w = (\lambda u)^p$)} \\
&= 1 - \text{e}^{-(\lambda t)^p} && \text{(evaluating limits of integration)} \\
\mathbb{S}(t) &\stackrel{\text{def}}{=}1 - \mathbb{F}(t) && \text{(survival function definition)} \\
&= 1 - \mathopen{}\left(1 - \text{e}^{-(\lambda t)^p}\right)\mathclose{} && \text{(substituting cumulative distribution function)} \\
&= \text{e}^{-(\lambda t)^p} && \text{(simplifying terms)} \\
{\mathbb{H}}(t) &\stackrel{\text{def}}{=}-{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t)\right\}\mathclose{}} && \text{(cumulative hazard function definition)} \\
&= -{\operatorname{log}\mathopen{}\left\{\text{e}^{-(\lambda t)^p}\right\}\mathclose{}} && \text{(substituting survival function)} \\
&= (\lambda t)^p && \text{(simplifying logarithm of exponential)} \\
{\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}} &= {\operatorname{log}\mathopen{}\left\{(\lambda t)^p\right\}\mathclose{}} && \text{(taking natural logarithm of cumulative hazard)} \\
&= p {\operatorname{log}\mathopen{}\left\{\lambda t\right\}\mathclose{}} && \text{(applying exponent rule for logarithms)} \\
&= p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} && \text{(applying product rule for logarithms)} \\
{\mathbb{h}}(t) &\stackrel{\text{def}}{=}\frac{\partial}{\partial t} {\mathbb{H}}(t) && \text{(hazard function definition)} \\
&= \frac{\partial}{\partial t} \mathopen{}\left( (\lambda t)^p \right)\mathclose{} && \text{(substituting cumulative hazard)} \\
&= p (\lambda t)^{p-1} \cdot \lambda && \text{(applying power and chain rules of differentiation)} \\
&= \lambda p (\lambda t)^{p-1} && \text{(rearranging factors)} \\
{\mathbb{E}\mathopen{}\left[T\right]\mathclose{}} &\stackrel{\text{def}}{=}\int_{0}^{\infty} \mathbb{S}(t) dt && \text{(expectation formula for non-negative random variable)} \\
&= \int_{0}^{\infty} \text{e}^{-(\lambda t)^p} dt && \text{(substituting survival function)} \\
&= \frac{1}{\lambda p} \int_{0}^{\infty} u^{\frac{1}{p}-1} \text{e}^{-u} du && \text{(substituting $u = (\lambda t)^p \implies t = \lambda^{-1} u^{1/p}$)} \\
&= \lambda^{-1} \cdot \Gamma\mathopen{}\left(1 + \frac{1}{p}\right)\mathclose{} && \text{(applying definition of Gamma function $\Gamma(z)$)}
\end{aligned}$$

> **NOTE:**
>
> Recall from calculus:
>
> - $\Gamma(t) \stackrel{\text{def}}{=}\int_{u=0}^{\infty}u^{t-1}\text{e}^{-u}du$
>
> - $\Gamma(t) = (t-1)!$ for [positive integers](https://morrison-lab.github.io/mcs/chapters/divisibility.html#def-positive-integer) $t$
>
> - It is implemented by the [`gamma()`](https://rdrr.io/r/base/Special.html) function in R.
>
> [Figure 1](#fig-gamma-factorials) plots it.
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
> >   theme_bw() +
> >   theme(axis.title.y = element_text(angle = 0))
> > ```
> >
> > [![The Gamma function for t from 1 to 5. The curve is nearly flat at about 1 between t = 1 and t = 2, and then climbs steeply to 24 at t = 5. Points mark the values 1, 1, 2, 6, and 24 at the whole numbers.](parametric-survival-models_files/figure-html/unnamed-chunk-1-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-1-1.png "Figure 1: The Gamma function, with dots at (t-1)! for each positive integer t.")
> >
> > Figure 1: The [Gamma function](https://morrison-lab.github.io/mds/calculus-ftc.html#def-gamma-function), with dots at $(t-1)!$ for each [positive integer](https://morrison-lab.github.io/mcs/chapters/divisibility.html#def-positive-integer) $t$.

[Figure 2](#fig-weibull-densities) shows how the shape $p$ changes the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf). For $p > 1$, the density rises from 0 to a peak and then falls. For $p \leq 1$, it falls from the start.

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
>   theme_bw() +
>   theme(
>     axis.title.y = element_text(angle = 0),
>     legend.position = "bottom"
>   )
> ```
>
> [![Six Weibull density curves for t from 0 to 2.5, one for each shape p. The curves for p = 0.25, 0.5, and 1 fall from the start, and the first two shoot up near t = 0. The curves for p = 1.5, 2, and 5 start at 0, rise to a peak, and fall. The curve for p = 5 has the tallest and narrowest peak, near t = 1.](parametric-survival-models_files/figure-html/unnamed-chunk-2-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-2-1.png "Figure 2: Density functions of six Weibull distributions with \lambda = 1 and different shapes p. The vertical axis stops at 3, because the density grows without bound near t = 0 if p < 1.")
>
> Figure 2: [Density functions](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of six [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$ and different shapes $p$. The vertical axis stops at 3, because the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) grows without [bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-bounded) near $t = 0$ if $p < 1$.

### 1.2.1 Properties of Weibull hazard functions

> **NOTE:**
>
> **Exercise 1 (Shape of the Weibull hazard)** Suppose $T$ has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape parameter $p$.
>
> For which values of $p$ is the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) increasing, constant, or decreasing over time? What shape does the [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) of ${\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}}$ against ${\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$ have?

> **NOTE:**
>
> *Solution 1*.
>
> - The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is increasing when $p > 1$, constant when $p = 1$, and decreasing when $p < 1$.
> - The [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) is a straight line with [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $p$.
>
> [Theorem 3](#thm-weibull-props) states these properties, and its proof derives them.

> **NOTE:**
>
> **Theorem 3 (Properties of Weibull hazard functions)** If $T$ has a Weibull distribution, then:
>
> - When $p=1$, the Weibull distribution simplifies to the exponential distribution.
> - When $p > 1$, the hazard is strictly increasing: ${\mathbb{h}}'(t) > 0$.
> - When $p < 1$, the hazard is strictly decreasing: ${\mathbb{h}}'(t) < 0$.
> - $\log{{\mathbb{H}}(t)}$ is a straight line relative to $\log{t}$: $\log{{\mathbb{H}}(t)} = p \log{\lambda} + p \log{t}$.

> **NOTE:**
>
> *Proof*. We prove each property of the Weibull hazard function ${\mathbb{h}}(t) = \lambda p (\lambda t)^{p-1}$:
>
> 1.  **Simplification to Exponential distribution when** $p=1$: Setting $p=1$ in the Weibull hazard function yields: $$\begin{aligned}
>     {\mathbb{h}}(t) &= \lambda (1) (\lambda t)^{1-1} && \text{(substituting $p=1$ into Weibull hazard formula)} \\
>     &= \lambda \cdot 1 \cdot (\lambda t)^0 && \text{(simplifying exponent $1-1 = 0$)} \\
>     &= \lambda && \text{(since $(\lambda t)^0 = 1$ for $t > 0$)}
>     \end{aligned}$$ This constant value is the [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the exponential distribution with parameter $\lambda$.
>
> 2.  **Increasing hazard when** $p > 1$: Differentiating ${\mathbb{h}}(t) = \lambda^p p t^{p-1}$ with respect to $t$ gives: $$\begin{aligned}
>     {\mathbb{h}}'(t) &\stackrel{\text{def}}{=}\frac{\partial}{\partial t} \mathopen{}\left( \lambda^p p t^{p-1} \right)\mathclose{} && \text{(definition of hazard derivative)} \\
>     &= \lambda^p p (p-1) t^{p-2} && \text{(applying power rule of differentiation)}
>     \end{aligned}$$ Since $\lambda > 0$, $p > 0$, and $t > 0$, the sign of ${\mathbb{h}}'(t)$ depends entirely on the factor $(p-1)$. When $p > 1$, $(p-1) > 0$, so ${\mathbb{h}}'(t) > 0$ for all $t > 0$, meaning the hazard function is strictly increasing over time.
>
> 3.  **Decreasing hazard when** $p < 1$: Using the derivative ${\mathbb{h}}'(t) = \lambda^p p (p-1) t^{p-2}$: When $p < 1$, $(p-1) < 0$, so ${\mathbb{h}}'(t) < 0$ for all $t > 0$, meaning the hazard function is strictly decreasing over time.
>
> 4.  **Linear relationship between** $\log {\mathbb{H}}(t)$ and $\log t$: Taking the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}(t) = (\lambda t)^p$: $$\begin{aligned}
>     {\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}} &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{(\lambda t)^p\right\}\mathclose{}} && \text{(substituting Weibull cumulative hazard)} \\
>     &= p {\operatorname{log}\mathopen{}\left\{\lambda t\right\}\mathclose{}} && \text{(applying logarithm exponent rule $\log(a^b) = b \log a$)} \\
>     &= p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p {\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} && \text{(applying logarithm product rule $\log(ab) = \log a + \log b$)}
>     \end{aligned}$$ Defining $y \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\mathbb{H}}(t)\right\}\mathclose{}}$ and $x \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}}$, this equation takes the linear form $y = a + b x$ with intercept $a = p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}$ and slope $b = p$.

> **NOTE:**
>
> **Example 4 (Evaluating Weibull hazard shapes under different shape parameters)** Consider a clinical trial evaluating time to relapse in months following cancer treatment, modeled using a Weibull distribution with scale parameter $\lambda = 0.1$. We evaluate the hazard rate ${\mathbb{h}}(t)$ at months $t = 1, 6, 12$ under three distinct shape parameters:
>
> 1.  **Decreasing hazard (**$p = 0.5$): The hazard rate formula gives: $${\mathbb{h}}(t) = (0.1)(0.5)(0.1 t)^{-0.5} = \frac{0.05}{\sqrt{0.1 t}}$$
>
>     - At $t = 1$ month: ${\mathbb{h}}(1) = \frac{0.05}{\sqrt{0.1}} \approx 0.1581$ events per month.
>     - At $t = 6$ months: ${\mathbb{h}}(6) = \frac{0.05}{\sqrt{0.6}} \approx 0.0645$ events per month.
>     - At $t = 12$ months: ${\mathbb{h}}(12) = \frac{0.05}{\sqrt{1.2}} \approx 0.0456$ events per month. The risk of relapse is highest immediately following treatment and declines over time.
>
> 2.  **Constant hazard (**$p = 1.0$): The hazard rate formula reduces to ${\mathbb{h}}(t) = \lambda = 0.1000$ events per month for all $t$. The risk of relapse remains constant regardless of time elapsed.
>
> 3.  **Increasing hazard (**$p = 2.0$): The hazard rate formula gives: $${\mathbb{h}}(t) = (0.1)(2.0)(0.1 t)^{1.0} = 0.02 t$$
>
>     - At $t = 1$ month: ${\mathbb{h}}(1) = 0.02(1) = 0.0200$ events per month.
>     - At $t = 6$ months: ${\mathbb{h}}(6) = 0.02(6) = 0.1200$ events per month.
>     - At $t = 12$ months: ${\mathbb{h}}(12) = 0.02(12) = 0.2400$ events per month. The risk of relapse increases linearly over time.

> **NOTE:**
>
> **Exercise 2** Verify the calculations in [Example 4](#exm-weibull-props).

> **NOTE:**
>
> **Exercise 3** In the setting of [Example 4](#exm-weibull-props), explain how the shape parameter $p$ affects [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves.

The Weibull distribution provides more flexibility than the exponential. [Figure 3](#fig-exm-weibull-hazards) shows some Weibull hazard functions, with $\lambda = 1$ and $p$ varying:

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
>   theme_bw() +
>   theme(legend.position = "bottom")
> ```
>
> [![Five curves of the hazard h(t) against time t from 0 to 2.5, one for each shape p. The curves for p = 0.25 and 0.5 fall, the curve for p = 1 is flat at 1, and the curves for p = 1.5 and 2 rise from 0.](parametric-survival-models_files/figure-html/unnamed-chunk-3-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-3-1.png "Figure 3: Hazard functions of five Weibull distributions with \lambda = 1. Their shapes p are 0.25, 0.5, 1, 1.5, and 2. The hazard falls over time when p < 1 and rises when p > 1.")
>
> Figure 3: [Hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of five [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$. Their shapes $p$ are 0.25, 0.5, 1, 1.5, and 2. The [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) falls over time when $p < 1$ and rises when $p > 1$.

------------------------------------------------------------------------

[Figure 4](#fig-surv-weibull) shows the [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of the same [distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull).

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
>   theme_bw() +
>   theme(legend.position = "bottom")
> ```
>
> [![Five falling curves of survival probability against time t from 0 to 2.5, one for each shape p. All start at 1 and cross at time 1, where they are about 0.37. The curve for p = 0.25 drops fastest before time 1 and is highest after it. The curve for p = 2 does the opposite.](parametric-survival-models_files/figure-html/unnamed-chunk-4-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-4-1.png "Figure 4: Survival functions of five Weibull distributions with \lambda = 1. Their shapes p are 0.25, 0.5, 1, 1.5, and 2. All five curves cross at t = 1.")
>
> Figure 4: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of five [Weibull distributions](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with $\lambda = 1$. Their shapes $p$ are 0.25, 0.5, 1, 1.5, and 2. All five curves cross at $t = 1$.

## 1.3 Exponential Regression

> **NOTE:**
>
> **Definition 1 (Exponential regression model)** An **exponential regression model** for an event time $T$ with [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ assumes that, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, $T$ has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) whose [hazard rate](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is the exponentiated [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $${\mathbb{h}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}},
> \quad \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \beta_0 + \beta_1 x_1 + \dots + \beta_p x_p
> \tag{3}$$

> **NOTE:**
>
> **Example 5 (Exponential regression with one binary covariate)** Let $x_1 = 1$ for patients on a standard treatment and $x_1 = 0$ for patients on a new treatment, and suppose $\beta_0 = {\operatorname{log}\mathopen{}\left\{0.025\right\}\mathclose{}}$ and $\beta_1 = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}}$, with time measured in weeks. By [Equation 3](#eq-exp-reg-haz):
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

Exponential regression models the hazard rate using a log [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function). At $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$, [Equation 3](#eq-exp-reg-haz) gives the baseline hazard rate:

$$\begin{aligned}
{\mathbb{h}}_0(t) &\stackrel{\text{def}}{=}{\mathbb{h}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}) && \text{(baseline hazard rate definition at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$)} \\
&= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}})\right\}\mathclose{}} && \text{(substituting $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$ into hazard function)} \\
&= {\operatorname{exp}\mathopen{}\left\{\beta_0 + (\beta_1 \cdot 0 + \dots + \beta_p \cdot 0)\right\}\mathclose{}} && \text{(evaluating linear predictor at zero vector)} \\
&= {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} && \text{(simplifying exponent)}
\end{aligned}$$

When there are no additional [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) ($\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}$), the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is constant: ${\mathbb{h}}_0(t) = {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$. This model uses a log link as in a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) or rate outcomes. Because the hazard rate does not depend on time $t$, the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing two covariate vectors $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is constant over time:

$$\begin{aligned}
\text{ϙ}_{{\mathbb{h}}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) &\stackrel{\text{def}}{=}\frac{{\mathbb{h}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\mathbb{h}}(t \mid \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})} && \text{(hazard ratio definition)} \\
&= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}}} && \text{(substituting exponential regression hazard rates)} \\
&= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} && \text{(applying quotient rule for exponentials)} \\
&= {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} && \text{(expressing difference in linear predictors)}
\end{aligned}$$

Thus, exponential regression models possess [proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) trivially.

## 1.4 Accelerated Failure Time

In a [proportional hazards (PH) model](../chapters/proportional-hazards-models.llms.md#def-ph-model), covariates act multiplicatively on the [baseline hazard function](../chapters/proportional-hazards-models.llms.md#def-base-hazard):

$$\begin{aligned}
{\mathbb{h}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &\stackrel{\text{def}}{=}{\mathbb{h}}_0(t) \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) && \text{(proportional hazards hazard rate definition)} \\
{\mathbb{H}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &\stackrel{\text{def}}{=}\int_{0}^{t} {\mathbb{h}}(u \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) du && \text{(cumulative hazard function definition)} \\
&= \int_{0}^{t} {\mathbb{h}}_0(u) \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) du && \text{(substituting proportional hazard rate)} \\
&= \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot {\mathbb{H}}_0(t) && \text{(factoring constant hazard multiplier out of integral)} \\
\mathbb{S}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} && \text{(survival function in terms of cumulative hazard)} \\
&= {\operatorname{exp}\mathopen{}\left\{-\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot {\mathbb{H}}_0(t)\right\}\mathclose{}} && \text{(substituting cumulative hazard)} \\
&= \mathopen{}\left[ {\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}_0(t)\right\}\mathclose{}} \right]\mathclose{}^{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} && \text{(applying exponent laws)} \\
&= \mathopen{}\left[ \mathbb{S}_0(t) \right]\mathclose{}^{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} && \text{(substituting baseline survival function $\mathbb{S}_0(t)$)}
\end{aligned}$$

An alternative modeling framework is the **Accelerated Failure Time (AFT)** model. Rather than multiplying the hazard rate, covariates accelerate or decelerate the progression of time itself.

> **NOTE:**
>
> **Definition 2 (Acceleration factor)**
>
> Let $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_1 x_1 + \dots + \beta_p x_p$ for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with no [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **acceleration factor** for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, denoted $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of that linear predictor [\[3, p. 394\]](#ref-klein2003survival):
>
> $$\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}
> \tag{4}$$

> **NOTE:**
>
> **Example 6 (Computing an acceleration factor)** Suppose there is one covariate, with coefficient $\beta_1 = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$, and a subject has $x_1 = 2$. Then:
>
> $$\begin{aligned}
> \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}
> && \text{(definition of the acceleration factor)} \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_1 x_1\right\}\mathclose{}}
> && \text{(one covariate, no intercept)} \\
> &= {\operatorname{exp}\mathopen{}\left\{2 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(substitute } \beta_1 = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \text{ and } x_1 = 2 \text{)} \\
> &= 4
> && \text{(} {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{a\right\}\mathclose{}}\right\}\mathclose{}} = a \text{, and } 2 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}} \text{)}
> \end{aligned}$$

> **NOTE:**
>
> **Definition 3 (Accelerated failure time model, AFT model)** An **accelerated failure time model** (also called an **AFT model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for a time $T$ in which the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) $\mathbb{S}_0$, evaluated at the time multiplied by the [acceleration factor](#def-acceleration-factor) $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ [\[3, p. 394\]](#ref-klein2003survival), [\[4\]](#ref-wikipedia_aft):
>
> $$\mathbb{S}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathbb{S}_0\mathopen{}\left( t \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \right)\mathclose{}
> \tag{5}$$

The [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is $\mathbb{S}_0(t) = {{\Pr\mathopen{}\left(T > t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right)\mathclose{}}}$.

An acceleration factor $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) > 1$ makes time pass faster for a subject with covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ than at baseline, so events happen sooner; $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) < 1$ slows time down, so events happen later.

> **NOTE:**
>
> **Example 7 (An acceleration factor of 4)** Suppose the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is exponential with mean 40 weeks, $\mathbb{S}_0(t) = {\operatorname{exp}\mathopen{}\left\{-t/40\right\}\mathclose{}}$, and a covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has acceleration factor $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 4$. By [Equation 5](#eq-aft-surv), the probability that a subject with covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is still event-free at 10 weeks is:
>
> $$\begin{aligned}
> \mathbb{S}(10 \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \mathbb{S}_0(10 \cdot 4)
> && \text{(AFT survival function with } t = 10 \text{ and } \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 4 \text{)} \\
> &= \mathbb{S}_0(40)
> && \text{(multiply)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-40/40\right\}\mathclose{}}
> && \text{(substitute the baseline survival function)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(divide)} \\
> &\approx 0.368
> && \text{(evaluate)}
> \end{aligned}
> \tag{6}$$
>
> A subject with covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has the same chance of lasting 10 weeks that a baseline subject has of lasting 40 weeks. [Figure 5](#fig-aft-curves) shows the two [survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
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
> > [![Two decreasing survival curves against weeks from 0 to 80. The curve with acceleration factor 4 falls much faster. A horizontal dotted line at 0.368 meets it at 10 weeks and meets the baseline curve at 40 weeks.](parametric-survival-models_files/figure-html/aft-curves-1.png)](parametric-survival-models_files/figure-html/aft-curves-1.png "Figure 5: Survival functions with acceleration factors 1 and 4. The dotted line is at {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}.")
> >
> > Figure 5: [Survival functions](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with [acceleration factors](#def-acceleration-factor) 1 and 4. The dotted line is at ${\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}$.

> **NOTE:**
>
> **Theorem 4 (AFT models rescale every quantile)** In an AFT model ([Definition 3](#def-aft)), suppose the baseline survival function $\mathbb{S}_0$ is continuous and strictly decreasing, and let $t_q^0$ be the baseline time by which a fraction $q$ of subjects have had the event, so that $\mathbb{S}_0(t_q^0) = 1 - q$. Then the corresponding time for covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is
>
> $$t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \frac{t_q^0}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}.$$

> **NOTE:**
>
> *Proof*. The time $t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ solves $\mathbb{S}(t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 1 - q$:
>
> $$\begin{aligned}
> 1 - q &= \mathbb{S}(t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> && \text{(definition of } t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \text{)} \\
> &= \mathbb{S}_0\mathopen{}\left(t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> && \text{(AFT survival function)}
> \end{aligned}$$
>
> Because $\mathbb{S}_0$ is strictly decreasing, $t_q^0$ is the only time at which $\mathbb{S}_0$ equals $1 - q$, so:
>
> $$\begin{aligned}
> t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &= t_q^0
> && \text{(} \mathbb{S}_0 \text{ is one-to-one)} \\
> t_q(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &= \frac{t_q^0}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> && \text{(divide by } \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) > 0 \text{)}
> \end{aligned}$$

> **NOTE:**
>
> **Example 8 (Median event times with an acceleration factor of 4)** In [Example 7](#exm-aft), the baseline survival function is $\mathbb{S}_0(t) = {\operatorname{exp}\mathopen{}\left\{-t/40\right\}\mathclose{}}$. Its median ($q = 0.5$) solves $\mathbb{S}_0(t_{0.5}^0) = 0.5$:
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{-t_{0.5}^0 / 40\right\}\mathclose{}} &= 0.5
> && \text{(definition of the median)} \\
> -t_{0.5}^0 / 40 &= {\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}
> && \text{(take logs)} \\
> t_{0.5}^0 &= -40 {\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}}
> && \text{(multiply by } -40 \text{)} \\
> &= 40 {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}
> && \text{(} -{\operatorname{log}\mathopen{}\left\{0.5\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{1/0.5\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}} \text{)} \\
> &\approx 27.73
> && \text{(evaluate)}
> \end{aligned}$$
>
> By [Theorem 4](#thm-aft-quantiles), with $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 4$, the median for covariate pattern $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is $27.73 / 4 \approx 6.93$ weeks. To check: $\mathbb{S}(6.93 \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathbb{S}_0(6.93 \cdot 4) = \mathbb{S}_0(27.73) = 0.5$.

> **NOTE:**
>
> **Theorem 5 (An AFT model divides the baseline mean by the acceleration factor)** Suppose that a nonnegative [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $T$ follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. Suppose also that its [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}$ is finite. Then the mean ${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$ for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}} = \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> \tag{7}$$

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the rescaled time. Its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) in $t$ is constant:
>
> $$\frac{d u}{d t} = \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> \tag{8}$$
>
> Substitute $u$ in the [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral). The [acceleration factor](#def-acceleration-factor) is positive, so $u$ also runs from 0 to $\infty$.
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> &= \int_{t=0}^{\infty} {\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \, dt
> && \text{(mean from survival)}
> \\
> &= \int_{t=0}^{\infty} \mathbb{S}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{} \, dt
> && \text{(AFT survival function)}
> \\
> &= \int_{u=0}^{\infty} \mathbb{S}_0(u) \, \frac{du}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> && \text{(change of variable)}
> \\
> &= \frac{1}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} \int_{u=0}^{\infty} \mathbb{S}_0(u) \, du
> && \text{(move the constant out)}
> \\
> &= \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> && \text{(mean from survival)}
> \end{aligned}
> \tag{9}$$
>
> The first and last steps use the [mean as an integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean).

> **NOTE:**
>
> **Example 9 (Mean survival with an acceleration factor of 4)** In [Example 7](#exm-aft), the [baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) is [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 40 weeks, and [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 4$. [Theorem 5](#thm-aft-mean) gives the mean for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}
> &= \frac{{{\mathbb{E}\mathopen{}\left[T \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}\right]\mathclose{}}}}{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> && \text{(AFT mean)}
> \\
> &= \frac{40}{4}
> && \text{(substitute)}
> \\
> &= 10
> && \text{(divide)}
> \end{aligned}
> \tag{10}$$
>
> Each mean is the area under a [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn). [Figure 6](#fig-aft-mean) shows the two areas.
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
> >   ) +
> >   theme_bw()
> > ```
> >
> > [![Two panels, each with a survival curve against weeks from 0 to 160 and the area under it shaded. The baseline curve falls slowly and has a large area, labelled 40 weeks. The curve with acceleration factor 4 falls to near 0 by week 40 and has a small area, labelled 10 weeks.](parametric-survival-models_files/figure-html/aft-mean-areas-1.png)](parametric-survival-models_files/figure-html/aft-mean-areas-1.png "Figure 6: The area under each survival function is the mean survival time. An acceleration factor of 4 divides the area by 4.")
> >
> > Figure 6: The area under each [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) time. An [acceleration factor](#def-acceleration-factor) of 4 divides the area by 4.

> **NOTE:**
>
> **Theorem 6 (The cumulative hazard in an AFT model is the baseline one at the rescaled time)** Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time follows an [AFT model](#def-aft) with [acceleration factor](#def-acceleration-factor) $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$, and that $\mathbb{S}_0(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})) > 0$. Let ${\mathbb{H}}_0$ be the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz). Then the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\mathbb{H}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> \tag{11}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= -{\operatorname{log}\mathopen{}\left\{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(cumulative hazard from survival)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}\right\}\mathclose{}}
> && \text{(AFT survival function)}
> \\
> &= {\mathbb{H}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> && \text{(cumulative hazard from survival)}
> \end{aligned}
> \tag{12}$$
>
> The first and last steps use the [survival function written with the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz), solved for the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz).

> **NOTE:**
>
> **Example 10 (Cumulative hazard with a Weibull baseline)** Suppose the [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time has a [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) with shape 2 and [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) ${\mathbb{H}}_0(t) = {\mathopen{}\left(t/40\right)\mathclose{}}^{2}$. [Covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ has [acceleration factor](#def-acceleration-factor) $\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 4$. [Theorem 6](#thm-aft-cuhaz) gives the cumulative hazard for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ at week $t$:
>
> $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= {\mathbb{H}}_0(4t)
> && \text{(AFT cumulative hazard)}
> \\
> &= {\mathopen{}\left(\frac{4t}{40}\right)\mathclose{}}^{2}
> && \text{(substitute)}
> \\
> &= {\mathopen{}\left(\frac{t}{10}\right)\mathclose{}}^{2}
> && \text{(cancel 4)}
> \end{aligned}
> \tag{13}$$
>
> At 10 weeks, the cumulative hazard for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is 1. The [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) takes 40 weeks to reach 1, as [Figure 7](#fig-aft-cuhaz) shows.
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
> >   ) +
> >   theme_bw()
> > ```
> >
> > [![Two rising curves of cumulative hazard against weeks from 0 to 45. A horizontal dotted line at 1 meets the curve for acceleration factor 4 at 10 weeks and the baseline curve at 40 weeks.](parametric-survival-models_files/figure-html/aft-cuhaz-curves-1.png)](parametric-survival-models_files/figure-html/aft-cuhaz-curves-1.png "Figure 7: Cumulative hazards with acceleration factors 1 and 4, for a Weibull baseline with shape 2. The dotted line is at 1.")
> >
> > Figure 7: [Cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) with [acceleration factors](#def-acceleration-factor) 1 and 4, for a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) with shape 2. The dotted line is at 1.

> **NOTE:**
>
> **Theorem 7 (An AFT model rescales both the time and the size of the baseline hazard)** Suppose that the conditions of [Theorem 6](#thm-aft-cuhaz) hold, and that the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${\mathbb{h}}_0$ is [continuous at](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) time $t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. Then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot{\mathbb{h}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> \tag{14}$$

> **NOTE:**
>
> *Proof*. Let $u \stackrel{\text{def}}{=}t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the rescaled time.
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \frac{d }{d t} {{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> && \text{(derivative of cumulative hazard)}
> \\
> &= \frac{d }{d t} {\mathbb{H}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> && \text{(AFT cumulative hazard)}
> \\
> &= \frac{d {\mathbb{H}}_0(u)}{d u} \cdot\frac{d u}{d t}
> && \text{(chain rule)}
> \\
> &= {\mathbb{h}}_0(u) \cdot\frac{d u}{d t}
> && \text{(derivative of cumulative hazard)}
> \\
> &= {\mathbb{h}}_0(u) \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> && \text{(slope of } u \text{ in } t \text{)}
> \\
> &= {\mathbb{h}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{} \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> && \text{(substitute } u \text{)}
> \\
> &= \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot{\mathbb{h}}_0\mathopen{}\left(t \cdot\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}
> && \text{(reorder factors)}
> \end{aligned}
> \tag{15}$$
>
> The first and fourth steps use the [hazard written as a derivative](../chapters/intro-to-survival-analysis.llms.md#thm-h-logS). Minus the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is the [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz).

> **NOTE:**
>
> **Example 11 (An acceleration factor of 4 can give a hazard ratio of 16)** Continue [Example 10](#exm-aft-cuhaz). The [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\mathopen{}\left(t/40\right)\mathclose{}}^{2}$:
>
> $$\begin{aligned}
> {\mathbb{h}}_0(t)
> &= \frac{d }{d t} {\mathopen{}\left(\frac{t}{40}\right)\mathclose{}}^{2}
> && \text{(derivative of cumulative hazard)}
> \\
> &= 2 \cdot\frac{t}{40} \cdot\frac{1}{40}
> && \text{(power and chain rules)}
> \\
> &= \frac{t}{800}
> && \text{(multiply)}
> \end{aligned}
> \tag{16}$$
>
> [Theorem 7](#thm-aft-hazard) gives the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= 4 \cdot{\mathbb{h}}_0(4t)
> && \text{(AFT hazard)}
> \\
> &= 4 \cdot\frac{4t}{800}
> && \text{(substitute)}
> \\
> &= \frac{16t}{800}
> && \text{(multiply)}
> \\
> &= 16 \cdot{\mathbb{h}}_0(t)
> && \text{(baseline hazard)}
> \end{aligned}
> \tag{17}$$
>
> The [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) is 16, not 4. The rescaled time contributes one factor of 4, and the size of the hazard contributes the other. [Figure 8](#fig-aft-hazard) shows the two hazards.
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
> >   ) +
> >   theme_bw()
> > ```
> >
> > [![Two straight lines from 0, hazard per week against weeks from 0 to 20. The line for acceleration factor 4 is 16 times as steep. It reaches 0.4 at week 20, while the baseline line reaches 0.025.](parametric-survival-models_files/figure-html/aft-hazards-1.png)](parametric-survival-models_files/figure-html/aft-hazards-1.png "Figure 8: Hazard functions with acceleration factors 1 and 4, for a Weibull baseline with shape 2.")
> >
> > Figure 8: [Hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) with [acceleration factors](#def-acceleration-factor) 1 and 4, for a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [baseline](../chapters/proportional-hazards-models.llms.md#def-base-hazard) with shape 2.

### 1.4.1 Relationship between PH and AFT models

If the baseline distribution is exponential with parameter $\lambda$, substituting $\mathbb{S}_0(t) = {\operatorname{exp}\mathopen{}\left\{-\lambda t\right\}\mathclose{}}$ into the AFT model yields:

$$\begin{aligned}
\mathbb{S}(t \mid \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &= {\operatorname{exp}\mathopen{}\left\{-\lambda \cdot t \cdot \theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} && \text{(substituting exponential baseline into AFT formula)} \\
&= \mathopen{}\left[ {\operatorname{exp}\mathopen{}\left\{-\lambda t\right\}\mathclose{}} \right]\mathclose{}^{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} && \text{(applying exponent laws)} \\
&= \mathopen{}\left[ \mathbb{S}_0(t) \right]\mathclose{}^{\theta_{{\mathbb{h}}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})} && \text{(substituting exponential baseline survival function)}
\end{aligned}$$

This derivation demonstrates that the exponential AFT model is mathematically identical to the exponential PH model.

The Weibull distribution has the same property.

> **NOTE:**
>
> **Theorem 8 (A Weibull proportional hazards model is an AFT model)** Let $\mathbb{S}_0(t) = {\operatorname{exp}\mathopen{}\left\{-(\lambda t)^p\right\}\mathclose{}}$ be a Weibull baseline survival function with scale $\lambda > 0$ and shape $p > 0$. If subject $i$ has hazard ${\mathbb{h}}_0(t) \cdot \theta_i$ for a constant $\theta_i > 0$, then subject $i$’s survival function is
>
> $$\mathbb{S}_i(t) = \mathbb{S}_0\mathopen{}\left( t \cdot \theta_i^{1/p} \right)\mathclose{},$$
>
> so the model is also an accelerated failure time model, with acceleration factor $\theta_i^{1/p}$.

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \mathbb{S}_i(t)
> &\stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-\int_0^t {\mathbb{h}}_0(u) \cdot \theta_i \, du\right\}\mathclose{}}
> && \text{(survival function in terms of the hazard)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\theta_i \cdot {\mathbb{H}}_0(t)\right\}\mathclose{}}
> && \text{(factor the constant $\theta_i$ out of the integral)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\theta_i (\lambda t)^p\right\}\mathclose{}}
> && \text{(Weibull cumulative hazard ${\mathbb{H}}_0(t) = (\lambda t)^p$)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\theta_i^{1/p}\right)\mathclose{}^p (\lambda t)^p\right\}\mathclose{}}
> && \text{(write $\theta_i = \mathopen{}\left(\theta_i^{1/p}\right)\mathclose{}^p$)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\mathopen{}\left(\lambda \cdot t \cdot \theta_i^{1/p}\right)\mathclose{}^p\right\}\mathclose{}}
> && \text{(combine the $p$-th powers)} \\
> &= \mathbb{S}_0\mathopen{}\left( t \cdot \theta_i^{1/p} \right)\mathclose{}
> && \text{(Weibull baseline survival function at $t \cdot \theta_i^{1/p}$)}
> \end{aligned}$$

> **NOTE:**
>
> **Example 12 (A hazard ratio of 4 with Weibull shape 2)** Take $\lambda = 0.05$, $p = 2$, and $\theta_i = 4$, with time in weeks. By [Theorem 8](#thm-weibull-ph-aft), the acceleration factor is
>
> $$\begin{aligned}
> \theta_i^{1/p}
> &= 4^{1/2}
> && \text{(substitute } \theta_i = 4,\ p = 2 \text{)} \\
> &= 2
> && \text{(square root)}
> \end{aligned}$$
>
> To check, compute subject $i$’s survival at 10 weeks both ways:
>
> $$\begin{aligned}
> \mathopen{}\left[\mathbb{S}_0(10)\right]\mathclose{}^{\theta_i}
> &= \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-(0.05 \cdot 10)^2\right\}\mathclose{}}\right]\mathclose{}^{4}
> && \text{(proportional hazards form)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-4 \cdot 0.25\right\}\mathclose{}}
> && \text{(} (0.5)^2 = 0.25 \text{; exponent laws)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(multiply)} \\
> \mathbb{S}_0(10 \cdot 2)
> &= {\operatorname{exp}\mathopen{}\left\{-(0.05 \cdot 20)^2\right\}\mathclose{}}
> && \text{(AFT form with acceleration factor 2)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}}
> && \text{(} (1)^2 = 1 \text{)}
> \end{aligned}$$
>
> Both forms give ${\operatorname{exp}\mathopen{}\left\{-1\right\}\mathclose{}} \approx 0.368$: a four-fold hazard means that subject $i$ ages twice as fast as baseline.

> **NOTE:**
>
> **Theorem 9 (The Weibull model is a log-linear model for event times)** Suppose subject $i$ has the Weibull proportional hazards survival function $\mathbb{S}_i(t) = {\operatorname{exp}\mathopen{}\left\{-\theta_i (\lambda t)^p\right\}\mathclose{}}$ of [Theorem 8](#thm-weibull-ph-aft), with $\theta_i \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\eta_i\right\}\mathclose{}}$ for a linear predictor $\eta_i$. Define $\alpha \stackrel{\text{def}}{=}-{\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}$ and $\sigma \stackrel{\text{def}}{=}1/p$, and let $W$ have the standard (minimum) Gumbel distribution, $\mathbb{P}(W > w) = {\operatorname{exp}\mathopen{}\left\{-\text{e}^{w}\right\}\mathclose{}}$. Then the log event time $Y_i \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{T_i\right\}\mathclose{}}$ has the same distribution as
>
> $$\alpha - \sigma \eta_i + \sigma W.
> \tag{18}$$

> **NOTE:**
>
> *Proof*. For any real $y$:
>
> $$\begin{aligned}
> \mathbb{P}(Y_i > y)
> &= \mathbb{P}(T_i > \text{e}^{y})
> && \text{(} \log \text{ is increasing)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\theta_i (\lambda \text{e}^{y})^p\right\}\mathclose{}}
> && \text{(Weibull PH survival function at } \text{e}^{y} \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta_i} (\lambda \text{e}^{y})^p\right\}\mathclose{}}
> && \text{(} \theta_i = \text{e}^{\eta_i} \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta_i} \lambda^p \text{e}^{p y}\right\}\mathclose{}}
> && \text{(power of a product)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta_i} \text{e}^{p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}} \text{e}^{p y}\right\}\mathclose{}}
> && \text{(} \lambda^p = \text{e}^{p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}}} \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta_i + p {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} + p y}\right\}\mathclose{}}
> && \text{(product rule for exponentials)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{\eta_i + (y - \alpha)/\sigma}\right\}\mathclose{}}
> && \text{(substitute } p = 1/\sigma,\ {\operatorname{log}\mathopen{}\left\{\lambda\right\}\mathclose{}} = -\alpha \text{)} \\
> &= {\operatorname{exp}\mathopen{}\left\{-\text{e}^{(y - \alpha + \sigma \eta_i)/\sigma}\right\}\mathclose{}}
> && \text{(common denominator } \sigma \text{)} \\
> &= {\mathbb{P}\mathopen{}\left(W > \frac{y - \alpha + \sigma \eta_i}{\sigma}\right)\mathclose{}}
> && \text{(Gumbel survival function)} \\
> &= {\mathbb{P}\mathopen{}\left(\sigma W > y - \alpha + \sigma \eta_i\right)\mathclose{}}
> && \text{(multiply both sides by } \sigma > 0 \text{)} \\
> &= {\mathbb{P}\mathopen{}\left(\alpha - \sigma \eta_i + \sigma W > y\right)\mathclose{}}
> && \text{(add } \alpha - \sigma \eta_i \text{ to both sides)}
> \end{aligned}$$
>
> The two random variables have the same survival function, so they have the same distribution.

> **NOTE:**
>
> **Example 13 (Median event times from the log-linear form)** Take $\lambda = 0.1$ and $p = 2$, so $\alpha = -{\operatorname{log}\mathopen{}\left\{0.1\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{10\right\}\mathclose{}} \approx 2.3026$ and $\sigma = 0.5$. The median of $W$ solves ${\operatorname{exp}\mathopen{}\left\{-\text{e}^{w}\right\}\mathclose{}} = 0.5$, so $\text{e}^{w} = {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$ and $w = {\operatorname{log}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}\right\}\mathclose{}} \approx -0.3665$. Because $\alpha - \sigma \eta + \sigma W$ is an increasing function of $W$, the median of $Y$ is that function evaluated at the median of $W$.
>
> For a baseline subject ($\eta = 0$):
>
> $$\begin{aligned}
> \text{median}(Y)
> &= \alpha + \sigma \cdot (-0.3665)
> && \text{(log-linear form at the median of } W \text{)} \\
> &= 2.3026 - 0.1833
> && \text{(multiply)} \\
> &= 2.1193
> && \text{(subtract)}
> \end{aligned}$$
>
> so the median event time is $\text{e}^{2.1193} \approx 8.33$. Directly, $\mathbb{S}_0(8.33) = {\operatorname{exp}\mathopen{}\left\{-(0.833)^2\right\}\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{-0.694\right\}\mathclose{}} \approx 0.5$.
>
> For a subject with hazard ratio $\theta = 4$, so $\eta = {\operatorname{log}\mathopen{}\left\{4\right\}\mathclose{}} \approx 1.3863$, the median of $Y$ shifts by $-\sigma \eta = -0.5 \cdot 1.3863 \approx -0.6931$, so the median event time is multiplied by $\text{e}^{-0.6931} = 0.5$, giving $8.33 \cdot 0.5 \approx 4.16$.

Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in $\eta_i$. By [Equation 18](#eq-weibull-log-linear), the coefficients in the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) time are:

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} = -\sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}
\tag{19}$$

R’s [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) function [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}}$ and $\sigma$. Both sides of [Equation 19](#eq-weibull-aft-ph-coef) belong to the same [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) model. The [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) function fits a different model, which does not assume a Weibull [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard), so its estimates do not satisfy [Equation 19](#eq-weibull-aft-ph-coef) exactly. [Example 15](#exm-aft-ph-hr) compares the estimates in the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

The exponential and Weibull distributions are the only continuous distributions that are simultaneously proportional hazards models and accelerated failure time models. Other parametric families commonly used for survival data (log-logistic, log-normal, and generalized gamma) are AFT families rather than PH families; the log-logistic distribution is additionally a proportional-odds model.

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

In [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html), regression parameters are reported on the log-time scale ($Y = \log T = \alpha + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}+ \sigma W$). The estimated coefficient $\hat{\beta}_{\text{AFT}}$ for standard treatment is negative, indicating a reduction in log survival time (faster progression to relapse). The scale [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}$ corresponds to $1 / p$. By [Equation 19](#eq-weibull-aft-ph-coef), this Weibull model’s estimated [log hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is $\hat{\beta}_{\text{PH}} = -\hat{\beta}_{\text{AFT}} / \hat{\sigma}$.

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

In the [exponential model](#def-exp-reg), $\sigma = 1$, so [Equation 19](#eq-weibull-aft-ph-coef) becomes:

$$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{AFT}} = -\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{\text{PH}}
\tag{20}$$

The [AFT](#def-aft) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is the negative of the same exponential model’s [log hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).

> **NOTE:**
>
> **Example 14 (Exponential rate estimates for the leukemia trial)** By the [MLE of the exponential rate parameter](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp), each group’s estimated hazard rate is its number of relapses divided by its total follow-up time:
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
> **Example 15 (Three estimates of the treatment hazard ratio)** We have [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) three models to the leukemia [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Each one gives an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio), standard treatment divided by new treatment. For the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) and [exponential models](#def-exp-reg), we compute it from the [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and [Equation 19](#eq-weibull-aft-ph-coef).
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
> > Table 1: The three models give different [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio).
>
> In [Table 1](#tbl-aft-ph-hr), the Weibull estimate is not equal to the [Cox](../chapters/proportional-hazards-models.llms.md#def-ph-model) estimate. If we put the Cox estimate into [Equation 19](#eq-weibull-aft-ph-coef), we get $-0.732 \times 1.572 \approx -1.151$. The [`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) coefficient is $-1.267$.
>
> The models differ in what they assume about the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard). The exponential model assumes that it is constant. The Weibull model lets it increase or decrease. The [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) makes no assumption about its shape. [Figure 9](#fig-aft-ph-hr) compares the two parametric models with the [Kaplan-Meier curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator).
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
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Kaplan-Meier curves for remission in the two treatment groups, with smooth curves from the Weibull and exponential models. In the new treatment group, the exponential curve starts below the Weibull curve and crosses it near week 20, at about 0.6. In the standard treatment group, the curves cross near week 12, at about 0.25. Both curves stay close to the Kaplan-Meier steps.](parametric-survival-models_files/figure-html/aft-ph-hr-curves-1.png)](parametric-survival-models_files/figure-html/aft-ph-hr-curves-1.png "Figure 9: The Weibull and exponential models give different survival curves for the same data. The gray steps are the Kaplan-Meier estimates.")
> >
> > Figure 9: The [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) and [exponential models](#def-exp-reg) give different [survival curves](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) for the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The gray steps are the [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator).

### 1.5.4 Diagnostic: complementary log-log survival plot

To check whether a [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) [proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) is reasonable, we inspect the complementary log-log transformation of the [Kaplan-Meier survival curves](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator), $\log(-\log \mathop{\hat{\mathbb{S}}}\nolimits(t)) = p \log \lambda + p \log t$, in [Figure 10](#fig-weibull-cloglog-check):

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
> [![Two step curves of cumulative hazard against weeks, both on log scales. The standard treatment curve rises from 0.1 at week 1 to about 3 at week 22. The new treatment curve stays lower, from about 0.15 at week 6 to 0.8 after week 23. The two curves are roughly parallel.](parametric-survival-models_files/figure-html/unnamed-chunk-8-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-8-1.png "Figure 10: Estimated cumulative hazard curves in the two arms of the leukemia trial, on log-spaced axes (complementary log-log survival curves).")
>
> Figure 10: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) curves in the two arms of the leukemia trial, on log-spaced axes (complementary log-log [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn)).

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
> **Exercise 4 (A hazard per week and per year)** In the leukemia trial, the [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential)’s [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for the standard treatment is 0.1154 relapses per week ([Example 14](#exm-anderson-exp-mle)). A year has about 52.18 weeks.
>
> Find this estimated hazard in relapses per year.

> **NOTE:**
>
> *Solution 2* (A hazard per week and per year). A year holds 52.18 times as much [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time as a week does, so the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) per year is that many times as large:
>
> $$\begin{aligned}
> 0.1154 \ \frac{\text{relapses}}{\text{week}}
> \times 52.18 \ \frac{\text{weeks}}{\text{year}}
> &\approx 6.02 \ \frac{\text{relapses}}{\text{year}}
> && \text{(cancel weeks)}
> \end{aligned}
> \tag{21}$$

> **NOTE:**
>
> **Theorem 10 (Changing the unit of time multiplies the hazard by the size of the new unit)** Let $T$ be a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) with [hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}_T$. Let one new unit of time equal $c > 0$ old units, so that the same time in new units is $U \stackrel{\text{def}}{=}T / c$. Then the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $U$ is $c$ times the hazard of $T$ at the same moment:
>
> $${\mathbb{h}}_U(u) = c \, {\mathbb{h}}_T(cu)
> \tag{22}$$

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
> \tag{23}$$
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
> \tag{24}$$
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
> \tag{25}$$

> **NOTE:**
>
> **Example 16 (The leukemia relapse hazard in weeks and in years)** [Figure 11](#fig-time-unit-hazard) shows the [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) model’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) relapse [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) for the standard treatment, with time in weeks and with time in years.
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
> >   ) +
> >   theme_bw()
> > ```
> >
> > [![Two panels, each with one rising curve of the same shape. In the panel for weeks, the hazard rises from 0 to about 0.21 over 26 weeks. In the panel for years, it rises from 0 to about 11 over half a year.](parametric-survival-models_files/figure-html/time-unit-hazard-plot-1.png)](parametric-survival-models_files/figure-html/time-unit-hazard-plot-1.png "Figure 11: The estimated hazard has the same shape in both units of time. Each value per year is 52.18 times the value per week.")
> >
> > Figure 11: The [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) has the same shape in both units of time. Each value per year is 52.18 times the value per week.
>
> At 10 weeks, the [estimated hazard](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 0.147 relapses per week. By [Theorem 10](#thm-time-unit-hazard), with $c = 52.18$ weeks per year, the same hazard is 7.67 relapses per year.

> **NOTE:**
>
> **Exercise 5 (A hazard ratio with time in years)** In the leukemia trial, an [exponential model](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) gives [estimated hazards](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of 0.1154 relapses per week for the standard treatment and 0.0251 for the new treatment. Their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is 4.6.
>
> Find the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) when time is in years.

> **NOTE:**
>
> *Solution 3* (A hazard ratio with time in years). Changing from weeks to years multiplies both [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) by $c = 52.18$, as [Theorem 10](#thm-time-unit-hazard) shows. That factor cancels:
>
> $$\begin{aligned}
> \frac{c \cdot 0.1154}{c \cdot 0.0251}
> &= \frac{0.1154}{0.0251}
> && \text{(cancel } c \text{)} \\
> &\approx 4.6
> && \text{(divide)}
> \end{aligned}
> \tag{26}$$
>
> The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is the same as it was with time in weeks.

> **NOTE:**
>
> **Corollary 1 (The hazard ratio does not depend on the unit of time)** Let $T_1$ and $T_0$ be [continuous random variables](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) for two groups, with [hazard functions](../chapters/intro-to-survival-analysis.llms.md#def-hazard) ${\mathbb{h}}_{T_1}$ and ${\mathbb{h}}_{T_0}$. Let $U_1 \stackrel{\text{def}}{=}T_1 / c$ and $U_0 \stackrel{\text{def}}{=}T_0 / c$ be the same times in a new unit equal to $c > 0$ old units. By [Theorem 10](#thm-time-unit-hazard), at every moment when group 0’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) is positive, the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two hazards is the same in both units:
>
> $$\frac{{\mathbb{h}}_{U_1}(u)}{{\mathbb{h}}_{U_0}(u)} = \frac{{\mathbb{h}}_{T_1}(cu)}{{\mathbb{h}}_{T_0}(cu)}
> \tag{27}$$

> **NOTE:**
>
> *Proof*. Apply [Theorem 10](#thm-time-unit-hazard) to each group:
>
> $$\begin{aligned}
> \frac{{\mathbb{h}}_{U_1}(u)}{{\mathbb{h}}_{U_0}(u)}
> &= \frac{c \, {\mathbb{h}}_{T_1}(cu)}{c \, {\mathbb{h}}_{T_0}(cu)}
> && \text{(new unit)} \\
> &= \frac{{\mathbb{h}}_{T_1}(cu)}{{\mathbb{h}}_{T_0}(cu)}
> && \text{(cancel } c \text{)}
> \end{aligned}
> \tag{28}$$

> **NOTE:**
>
> **Example 17 (The leukemia hazard ratio with time in weeks and in years)**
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
> *Remark 1* (A hazard can be any number from 0 upward).
>
> [A hazard is never negative](https://morrison-lab.github.io/pds/random-variables.html#thm-hazard-nonnegative), but it can be arbitrarily large. By [Theorem 10](#thm-time-unit-hazard), any positive hazard is larger than 1 when the unit of time is long enough.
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
- `interval`: Fits nonparametric survival curves (NPMLE) for interval-censored data and provides weighted logrank and Wilcoxon-type tests [\[5\]](#ref-fay2010exact). It is nonparametric throughout, so it supports neither regression nor truncation.

# 3 Gamma Regression

The other models on this page describe times, which may be [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor). Other positive [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are fully observed, such as medical costs and laboratory measurements. [Gamma regression](#def-gamma-regression) is a model for those outcomes.

> **NOTE:**
>
> **Definition 4 (Gamma regression model)**
>
> Let $Y$ be a positive [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be a [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern). The **gamma regression model** is the [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) in which $Y$ has a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with shape $\alpha$ and mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ [\[6, Sec. 8.2\]](#ref-vittinghoff2e), pp. 314–316:
>
> $$Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\sim {\operatorname{Gam}\mathopen{}\left(\alpha, \frac{\alpha}{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}\right)\mathclose{}} \tag{29}$$
>
> The shape $\alpha$ is the same for every covariate pattern. The model can use any [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) for the mean. A common choice is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log): the model then sets ${\operatorname{log}\mathopen{}\left\{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> **Example 18 (Urinary copper by stage of liver disease)** A clinical trial in primary biliary cholangitis, a liver disease, measured each patient’s urinary copper in micrograms per day. The `survival` package has these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in `pbc`. We fit a [gamma regression model](#def-gamma-regression) with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is urinary copper, and the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is the stage of the disease, from 1 to 4:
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
> The model describes the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the mean, and stage 1 is the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). So if $\hat{\beta}_j$ is the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for stage $j$, then ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}_j\right\}\mathclose{}}$ is an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation), stage $j$ divided by stage 1 [\[6, Sec. 8.2.3\]](#ref-vittinghoff2e), p. 316.
>
> In [Figure 12](#fig-gamma-copper-fit), the estimated mean increases with stage. The estimated mean in stage 4 is 2.02 times the mean in stage 1 (95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval): 1.32, 3.10).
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
> >   ggplot2::labs(x = "Disease stage", y = "Urinary copper (micrograms/day)") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Urinary copper of each patient, plotted by disease stage from 1 to 4. Most patients in every stage are below 200 micrograms per day, with a long upper tail that reaches about 590. Orange points mark the fitted means, which rise from about 63 in stage 1 to about 127 in stage 4.](parametric-survival-models_files/figure-html/unnamed-chunk-10-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-10-1.png "Figure 12: Urinary copper is positive and skewed to the right in every disease stage. Orange dots are the means fitted by the gamma regression model.")
> >
> > Figure 12: Urinary copper is positive and skewed to the right in every disease stage. Orange dots are the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by the [gamma regression model](#def-gamma-regression).

> **NOTE:**
>
> **Exercise 6 (Standard deviation of a gamma outcome)** Suppose that $Y$ follows the [gamma regression model](#def-gamma-regression) with shape $\alpha = 4$, and that the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) for [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = 10$.
>
> Find the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $Y$ given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.

> **NOTE:**
>
> *Solution 4* (Standard deviation of a gamma outcome). By [Equation 29](#eq-gamma-regression), the [rate parameter](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is $4/10 = 0.4$. The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is [its shape divided by the square of its rate](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance):
>
> $$\begin{aligned}
> {\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \sqrt{{{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}} && \text{(definition of SD)} \\
> &= \sqrt{\frac{4}{0.4^2}} && \text{(gamma variance)} \\
> &= \frac{\sqrt{4}}{0.4} && \text{(root of a quotient)} \\
> &= \frac{2}{0.4} && \text{(square root)} \\
> &= 5 && \text{(division)}
> \end{aligned}
> \tag{30}$$
>
> The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is half of the mean.

> **NOTE:**
>
> **Theorem 11 (The standard deviation is proportional to the mean in gamma regression)** If $Y$ follows the [gamma regression model](#def-gamma-regression) with shape $\alpha$, then the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $Y$ is the mean divided by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the shape:
>
> $${\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\sqrt{\alpha}} \tag{31}$$
>
> It is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the mean: ${\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} \propto \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$.

> **NOTE:**
>
> *Proof*. Let $\lambda \stackrel{\text{def}}{=}\alpha / \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [rate parameter](https://morrison-lab.github.io/pds/distributions.html#def-gamma) in [Equation 29](#eq-gamma-regression). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is [its shape divided by the square of its rate](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance):
>
> $$\begin{aligned}
> {\operatorname{SD}\mathopen{}\left(Y\mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
> &= \sqrt{{{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}} && \text{(definition of SD)} \\
> &= \sqrt{\frac{\alpha}{\lambda^2}} && \text{(gamma variance)} \\
> &= \frac{\sqrt{\alpha}}{\lambda} && \text{(root of a quotient)} \\
> &= \sqrt{\alpha} \cdot \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\alpha} && \text{(substitute } \lambda \text{)} \\
> &= \frac{\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\sqrt{\alpha}} && \text{(cancel } \sqrt{\alpha} \text{)}
> \end{aligned}
> \tag{32}$$

> **NOTE:**
>
> **Example 19 (Spread of urinary copper by stage)** By [Theorem 11](#thm-gamma-regression-sd), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) to the mean should be about the same in every disease stage. [Figure 13](#fig-gamma-copper-sd) compares the two quantities by stage.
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
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Standard deviation of urinary copper plotted against its mean, with one labeled point for each of the four disease stages. The points rise from a mean of 63 and standard deviation of 47 to a mean of 127 and standard deviation of 106. They lie close to a straight line through the origin.](parametric-survival-models_files/figure-html/unnamed-chunk-11-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-11-1.png "Figure 13: The standard deviation of urinary copper is nearly proportional to its mean. The line shows the standard deviation that the gamma regression model implies.")
> >
> > Figure 13: The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of urinary copper is nearly [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to its mean. The line shows the standard deviation that the [gamma regression model](#def-gamma-regression) implies.

> **NOTE:**
>
> **Example 20 (Gamma regression compared with a model for log copper)** Another way to analyze a skewed positive [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is to fit a linear model to its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log). Exponentiating that model’s [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) does not [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean outcome. If the logarithm of the outcome has a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), then the result estimates the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) [\[6, Sec. 8.2\]](#ref-vittinghoff2e), p. 314.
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
> In stage 4, the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is 127.1 and the [sample median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) is 98.5. [Gamma regression](#def-gamma-regression) fits 127.1, and the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) copper gives 94.6. [Figure 14](#fig-gamma-vs-log-outcome) shows all four stages.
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
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::guides(
> >     color = ggplot2::guide_legend(nrow = 2),
> >     shape = ggplot2::guide_legend(nrow = 2)
> >   )
> > ```
> >
> > [![Urinary copper by disease stage, with four symbols for each stage. The gamma regression fit lies exactly on the sample mean in every stage. The exponentiated fit from the model for log copper lies well under the mean in every stage. It is close to the sample median in stages 2, 3 and 4, and under the median in stage 1.](parametric-survival-models_files/figure-html/unnamed-chunk-12-1.png)](parametric-survival-models_files/figure-html/unnamed-chunk-12-1.png "Figure 14: Gamma regression describes the mean of urinary copper, and the model for log copper does not.")
> >
> > Figure 14: [Gamma regression](#def-gamma-regression) describes the mean of urinary copper, and the model for [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) copper does not.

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

M. P. Fay and P. A. Shaw, “Exact and asymptotic weighted logrank tests for interval censored data: The interval R package,” *Journal of Statistical Software*, vol. 36, no. 2, pp. 1–34, 2010, doi: [10.18637/jss.v036.i02](https://doi.org/10.18637/jss.v036.i02).

\[6\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>
