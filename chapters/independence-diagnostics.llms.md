# Diagnostics for Independent Errors

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Autocorrelated residuals in ordered data

Published

Last modified: 2026-12-29: 13:27:45 (UTC)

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

The [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) assumption means that the model errors are independent, or at least [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated), across observations after conditioning on the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the model. Because those errors are unobserved, we usually assess this assumption using residual-based plots and formal tests.

For data with a natural ordering (for example, time, spatial location, or clinic visit sequence), we usually assess independence with both plots and formal tests [\[1, Ch. 12\]](#ref-kutner2005applied), [\[2, Ch. 8\]](#ref-chatterjee2015regression).

> **NOTE:**
>
> From the [Diagnostics for Linear Models](../chapters/linear-model-diagnostics.llms.md) chapter:
>
> - the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form)

# 1 Correlated errors

> **NOTE:**
>
> **Definition 1.1 (Autoregressive errors)**
>
> Let $\varepsilon_t$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) of the [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) at position $t$ of the ordered [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form).
>
> The errors are **autoregressive of order** $p$, also called **AR(**$p$), if each error is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the $p$ errors before it, plus new [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise):
>
> $$\varepsilon_t = \rho_1 \varepsilon_{t-1} + \cdots + \rho_p \varepsilon_{t-p} + u_t
> \tag{1.1}$$
>
> Here $\rho_1, \ldots, \rho_p$ are constants, and the noise terms $u_t$ are [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) with mean zero.

> **NOTE:**
>
> **Definition 1.2 (Lag-1 residual autocorrelation)**
>
> Let $\hat{\varepsilon}_t$ be the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $t$ in a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept). The **lag-1 residual autocorrelation** describes how strongly each residual resembles the one before it [\[3\]](#ref-wiktionary_residual), [\[4\]](#ref-wiktionary_autocorrelation):
>
> $$r_1 \stackrel{\text{def}}{=}\frac{\sum_{t=2}^n\hat{\varepsilon}_t \hat{\varepsilon}_{t-1}}{\sum_{t=1}^n \hat{\varepsilon}_t^2}
> \tag{1.2}$$

# 2 The Durbin-Watson test

> **NOTE:**
>
> **Definition 2.1 (Durbin-Watson statistic)** The **Durbin-Watson statistic** is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of squared changes between successive [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted), divided by the sum of squared residuals [\[1, Ch. 12\]](#ref-kutner2005applied), [\[2, Ch. 8\]](#ref-chatterjee2015regression), [\[5\]](#ref-wikipedia_durbin-watson_statistic):
>
> $$d \stackrel{\text{def}}{=}\frac{\sum_{t=2}^{n} {\mathopen{}\left(\hat{\varepsilon}_t - \hat{\varepsilon}_{t-1}\right)\mathclose{}}^2}{\sum_{t=1}^n \hat{\varepsilon}_t^2}
> \tag{2.1}$$

> **NOTE:**
>
> **Exercise 2.1 (Durbin-Watson statistic and residual autocorrelation)** Let $d$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [Durbin-Watson statistic](#def-durbin-watson-diagnostic), and let $r_1$ denote the [lag-1 residual autocorrelation](#def-resid-autocorrelation).
>
> Find an [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) for $d$ in terms of $r_1$ and the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted).

> **NOTE:**
>
> **Theorem 2.1 (The Durbin-Watson statistic is about twice one minus the lag-1 autocorrelation)**
>
> The [Durbin-Watson statistic](#def-durbin-watson-diagnostic) equals twice one minus the [lag-1 residual autocorrelation](#def-resid-autocorrelation), less the share of the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) that comes from the first and last [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> $$d = 2(1 - r_1) - \frac{\hat{\varepsilon}_1^2 + \hat{\varepsilon}_n^2}{\sum_{t=1}^n \hat{\varepsilon}_t^2}
> \tag{2.2}$$
>
> With many observations that share is usually small.

> **NOTE:**
>
> *Proof*. Let $S \stackrel{\text{def}}{=}\sum_{t=1}^n \hat{\varepsilon}_t^2$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss). The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) of $d$ is:
>
> $$\begin{aligned}
> \sum_{t=2}^{n} {\mathopen{}\left(\hat{\varepsilon}_t - \hat{\varepsilon}_{t-1}\right)\mathclose{}}^2
> &= \sum_{t=2}^{n} \mathopen{}\left(\hat{\varepsilon}_t^2 - 2 \hat{\varepsilon}_t \hat{\varepsilon}_{t-1} + \hat{\varepsilon}_{t-1}^2\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> && \text{(expand)}
> \\
> &= \sum_{t=2}^{n} \hat{\varepsilon}_t^2 - 2 \sum_{t=2}^{n} \hat{\varepsilon}_t \hat{\varepsilon}_{t-1} + \sum_{t=2}^{n} \hat{\varepsilon}_{t-1}^2
> && \text{(split the sum)}
> \\
> &= \sum_{t=2}^{n} \hat{\varepsilon}_t^2 - 2 \sum_{t=2}^{n} \hat{\varepsilon}_t \hat{\varepsilon}_{t-1} + \sum_{t=1}^{n-1} \hat{\varepsilon}_t^2
> && \text{(reindex)}
> \\
> &= \mathopen{}\left(S - \hat{\varepsilon}_1^2\right)\mathclose{} - 2 \sum_{t=2}^{n} \hat{\varepsilon}_t \hat{\varepsilon}_{t-1} + \mathopen{}\left(S - \hat{\varepsilon}_n^2\right)\mathclose{} % <!-- check-macro-expansions: allow: a partial sum, not a deviation -->
> && \text{(use } S\text{)}
> \\
> &= \mathopen{}\left(S - \hat{\varepsilon}_1^2\right)\mathclose{} - 2 r_1 S + \mathopen{}\left(S - \hat{\varepsilon}_n^2\right)\mathclose{} % <!-- check-macro-expansions: allow: a partial sum, not a deviation -->
> && \text{(use } r_1\text{)}
> \\
> &= 2(1 - r_1) S - \mathopen{}\left(\hat{\varepsilon}_1^2 + \hat{\varepsilon}_n^2\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> && \text{(collect terms)}
> \end{aligned}
> \tag{2.3}$$
>
> Dividing by $S$ gives [Equation 2.2](#eq-durbin-watson-autocorrelation).

A [Durbin-Watson statistic](#def-durbin-watson-diagnostic) near 2 suggests little first-order autocorrelation. Values well under 2 suggest positive autocorrelation, and values well over 2 suggest negative autocorrelation.

The [Durbin-Watson test](#def-durbin-watson-diagnostic) assumes [AR(1) errors](#def-autoregressive-errors), with [coefficient](#def-autoregressive-errors) $\rho_1$. Its [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) is that $\rho_1$ is zero, and the alternative can be one-sided or two-sided, depending on whether we suspect positive, negative, or any serial correlation [\[1, Ch. 12\]](#ref-kutner2005applied). It is less straightforward in models with lagged [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[1, Ch. 12\]](#ref-kutner2005applied).

> **NOTE:**
>
> **Example 2.1 (Durbin-Watson statistic for the Nile river flow)** R’s [`datasets::Nile`](https://rdrr.io/r/datasets/Nile.html) holds the annual flow of the Nile river at Aswan from 1871 to 1970. We regress flow on year, and pair each [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) with the residual of the year before:
>
> Show R code
>
> ``` downlit
> nile_trend <- lm(
>   as.numeric(Nile) ~ as.numeric(time(Nile))
> )
> nile_resid <- unname(resid(nile_trend))
> nile_pairs <- tibble::tibble(
>   previous = head(nile_resid, -1),
>   current = tail(nile_resid, -1)
> )
> nile_ss <- sum(nile_resid^2)
> nile_r1 <- with(nile_pairs, sum(current * previous)) / nile_ss
> nile_dw <- with(nile_pairs, sum((current - previous)^2)) / nile_ss
> nile_ends <- sum(nile_resid[c(1, 100)]^2) / nile_ss
> nile_same_sign <- with(nile_pairs, sum(current * previous > 0))
> ```
>
> [Figure 2.1](#fig-durbin-watson-nile) plots the [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair). In 68 of the 99 pairs, the two residuals have the same sign.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(nile_pairs, aes(x = previous, y = current)) +
> >   geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
> >   geom_vline(xintercept = 0, linetype = "dashed", color = "gray50") +
> >   geom_point() +
> >   geom_abline(slope = nile_r1, color = "steelblue") +
> >   theme_classic() +
> >   labs(
> >     x = "Residual, previous year",
> >     y = "Residual, current year"
> >   )
> > ```
> >
> > [![Scatter plot of each year's residual against the residual of the year before. The points spread widely around an upward-sloping line through the origin.](independence-diagnostics_files/figure-revealjs/durbin-watson-nile-plot-1.png)](independence-diagnostics_files/figure-revealjs/durbin-watson-nile-plot-1.png "Figure 2.1: Residuals from consecutive years of Nile flow tend to have the same sign. The solid line passes through the origin, and its slope is the lag-1 residual autocorrelation.")
> >
> > Figure 2.1: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) from consecutive years of Nile flow tend to have the same sign. The solid line passes through the origin, and its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is the [lag-1 residual autocorrelation](#def-resid-autocorrelation).
>
> By [Theorem 2.1](#thm-durbin-watson-autocorrelation), the [Durbin-Watson statistic](#def-durbin-watson-diagnostic) is:
>
> $$\begin{aligned}
> d
> &= 2(1 - r_1) - \frac{\hat{\varepsilon}_1^2 + \hat{\varepsilon}_n^2}{\sum_{t=1}^n \hat{\varepsilon}_t^2}
> && \text{(theorem)}
> \\
> &\approx 2(1 - 0.3749) - 0.0029
> && \text{(substitute)}
> \\
> &\approx 1.247
> && \text{(arithmetic)}
> \end{aligned}
> \tag{2.4}$$
>
> This value is well under 2, the value for [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) residuals, because consecutive residuals are positively [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation).

# 3 The Breusch-Godfrey test

> **NOTE:**
>
> **Definition 3.1 (Breusch-Godfrey regression)**
>
> The **Breusch-Godfrey regression** of order $p$ is the [ordinary least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) regression of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $\hat{\varepsilon}_t$ on the model’s original [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) and the $p$ previous residuals $\hat{\varepsilon}_{t-1}, \ldots, \hat{\varepsilon}_{t-p}$ [\[6\]](#ref-wikipedia_breusch-godfrey), [\[7\]](#ref-wiktionary_regression). Residuals from before the first [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are set to zero.
>
> $$\hat{\varepsilon}_t = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_t \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}} + \sum_{j=1}^{p} \rho_j \hat{\varepsilon}_{t-j} + v_t
> \tag{3.1}$$
>
> Here $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\gamma}}\vphantom{\gamma}}$ and $\rho_1, \ldots, \rho_p$ are the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of this regression, and $v_t$ is its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean).

> **NOTE:**
>
> **Definition 3.2 (Breusch-Godfrey statistic)**
>
> Let $R^2_{\text{BG}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [coefficient of determination](https://morrison-lab.github.io/sds/correlation-regression.html#def-r-squared) of the [Breusch-Godfrey regression](#def-breusch-godfrey-regression) of order $p$. The **Breusch-Godfrey statistic** is the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) size times this [coefficient](https://morrison-lab.github.io/sds/correlation-regression.html#def-r-squared) [\[6\]](#ref-wikipedia_breusch-godfrey), [\[8\]](#ref-breusch1978testing), [\[9\]](#ref-godfrey1978testing), [\[10\]](#ref-wiktionary_statistic):
>
> $$\text{BG} \stackrel{\text{def}}{=}nR^2_{\text{BG}}
> \tag{3.2}$$

> **NOTE:**
>
> **Theorem 3.1 (The Breusch-Godfrey statistic is approximately chi-squared when the errors are independent)**
>
> Suppose the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are [autoregressive of order](#def-autoregressive-errors) $p$. Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that $\rho_1, \ldots, \rho_p$ are all zero, the [Breusch-Godfrey statistic](#def-breusch-godfrey-diagnostic) has approximately a [chi-squared](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with $p$ degrees of freedom in large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) [\[8\]](#ref-breusch1978testing), [\[9\]](#ref-godfrey1978testing):
>
> $$\text{BG} \ \dot{\sim} \ \chi^2_p
> \tag{3.3}$$

The proof uses large-sample theory that is beyond the scope of these notes.

> **NOTE:**
>
> **Example 3.1 (Breusch-Godfrey test for the Nile river flow)**
>
> We fit the [Breusch-Godfrey regression](#def-breusch-godfrey-regression) of order 4 to the Nile [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) from [Example 2.1](#exm-durbin-watson-nile), and compare the result with [`lmtest::bgtest()`](https://rdrr.io/pkg/lmtest/man/bgtest.html):
>
> Show R code
>
> ``` downlit
> nile_lags <- sapply(1:4, function(lag) {
>   c(rep(0, lag), head(nile_resid, -lag))
> })
> nile_bg_fit <- lm(
>   nile_resid ~ as.numeric(time(Nile)) + nile_lags
> )
> nile_bg_r2 <- summary(nile_bg_fit)$r.squared
> nile_bg <- nobs(nile_bg_fit) * nile_bg_r2
> nile_bg_p <- pchisq(nile_bg, df = 4, lower.tail = FALSE)
>
> lmtest::bgtest(nile_trend, order = 4)
> #> 
> #>  Breusch-Godfrey test for serial correlation of order up to 4
> #> 
> #> data:  nile_trend
> #> LM test = 15.94, df = 4, p-value = 0.0031
> ```
>
> $$\begin{aligned}
> \text{BG}
> &\stackrel{\text{def}}{=}nR^2_{\text{BG}}
> && \text{(definition)}
> \\
> &= 100 \times 0.15943
> && \text{(substitute)}
> \\
> &\approx 15.943
> && \text{(arithmetic)}
> \end{aligned}
> \tag{3.4}$$
>
> By [Theorem 3.1](#thm-breusch-godfrey-null), we compare this value with a [chi-squared](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) with 4 degrees of freedom. The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is 0.0031, which matches the output of `bgtest()`. This small value suggests that the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are not [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

# 4 Choosing diagnostics

> **NOTE:**
>
> **Definition 4.1 (Common diagnostics for independence)**
>
> 1.  [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) versus observation order (or time) plots: patterns, runs, or drifts can indicate dependence [\[1, Ch. 12\]](#ref-kutner2005applied).
>
> 2.  Correlograms: plot the sample autocorrelation function (ACF), and often the partial autocorrelation function (PACF), to look for serial structure [\[11\]](#ref-venables2002modern).
>
> 3.  [Durbin-Watson test](#def-durbin-watson-diagnostic): tests for first-order serial [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) in regression residuals [\[1, Ch. 12\]](#ref-kutner2005applied), [\[2, Ch. 8\]](#ref-chatterjee2015regression).
>
> 4.  [Breusch-Godfrey test](#def-breusch-godfrey-diagnostic): tests for higher-order serial correlation, and is more flexible than Durbin-Watson in many regression settings [\[8\]](#ref-breusch1978testing), [\[9\]](#ref-godfrey1978testing).

> **NOTE:**
>
> **Example 4.1 (Simulated example for independence diagnostics)** The following simulation generates ordered data with positively autocorrelated errors. This serial [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) creates a setting where [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) should fail. We generate [AR(1) errors](#def-autoregressive-errors) with [coefficient](#def-autoregressive-errors) 0.7.
>
> ``` downlit
> set.seed(204)
>
> n_obs <- 120
> x <- seq(-1, 1, length.out = n_obs)
> ar_errors <- as.numeric(arima.sim(model = list(ar = 0.7), n = n_obs, sd = 1))
> y <- 2 + 1.5 * x + ar_errors
>
> serial_dep_exm <- tibble::tibble(
>   time_index = seq_len(n_obs),
>   x = x,
>   y = y
> )
>
> serial_dep_exm_lm <- lm(y ~ x, data = serial_dep_exm)
>
> summary(serial_dep_exm_lm)
> #> 
> #> Call:
> #> lm(formula = y ~ x, data = serial_dep_exm)
> #> 
> #> Residuals:
> #>     Min      1Q  Median      3Q     Max 
> #> -2.6747 -0.9128 -0.0552  1.0087  2.5022 
> #> 
> #> Coefficients:
> #>             Estimate Std. Error t value Pr(>|t|)    
> #> (Intercept)    1.998      0.110   18.13  < 2e-16 ***
> #> x              1.773      0.189    9.37  6.4e-16 ***
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #> Residual standard error: 1.21 on 118 degrees of freedom
> #> Multiple R-squared:  0.426,  Adjusted R-squared:  0.422 
> #> F-statistic: 87.7 on 1 and 118 DF,  p-value: 6.36e-16
> ```
>
> [Figure 4.1](#fig-independence-resid-order) plots the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) in [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) order. They tend to stay on one side of zero for several observations in succession instead of switching sides often:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > serial_dep_exm |>
> >   dplyr::mutate(resid = resid(serial_dep_exm_lm)) |>
> >   ggplot() +
> >   aes(x = time_index, y = resid) +
> >   geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
> >   geom_line(color = "steelblue") +
> >   theme_classic() +
> >   labs(
> >     x = "Observation order",
> >     y = "Residual"
> >   )
> > ```
> >
> > [![Line plot of 120 residuals in observation order, with a dashed line at 0. The line stays on one side of 0 for long runs, such as mostly above 0 from about observation 7 to 34 and mostly below 0 from about 36 to 68.](independence-diagnostics_files/figure-revealjs/independence-resid-order-plot-1.png)](independence-diagnostics_files/figure-revealjs/independence-resid-order-plot-1.png "Figure 4.1: Residuals versus observation order for simulated data with AR(1) errors")
> >
> > Figure 4.1: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) versus [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) order for simulated [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with [AR(1) errors](#def-autoregressive-errors)
>
> [Figure 4.2](#fig-independence-correlogram) shows the correlogram diagnostics. The autocorrelations are positive at short lags and shrink gradually, while the partial autocorrelation is large at lag 1 and small at later lags, the pattern of an AR(1) process:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sim_resid <- resid(serial_dep_exm_lm)
> > two_panels <- c(1, 2)
> > old_par <- par(mfrow = two_panels)
> > acf(sim_resid, main = "Residual ACF")
> > pacf(sim_resid, main = "Residual PACF")
> > ```
> >
> > Show R code
> >
> > ``` downlit
> > par(old_par)
> > ```
> >
> > [![Two bar plots by lag. The autocorrelations fall gradually from about 0.6 at lag 1 and are inside the dashed limits from lag 5 on. The partial autocorrelation is about 0.6 at lag 1, and at later lags the values stay near or inside the limits.](independence-diagnostics_files/figure-revealjs/independence-correlogram-plot-1.png)](independence-diagnostics_files/figure-revealjs/independence-correlogram-plot-1.png "Figure 4.2: Autocorrelation function (left) and partial autocorrelation function (right) of the residuals for the simulated data")
> >
> > Figure 4.2: Autocorrelation function (left) and partial autocorrelation function (right) of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) for the simulated [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)
>
> [Durbin-Watson](#def-durbin-watson-diagnostic) and [Breusch-Godfrey](#def-breusch-godfrey-diagnostic) tests:
>
> ``` downlit
> lmtest::dwtest(serial_dep_exm_lm, alternative = "two.sided")
> #> 
> #>  Durbin-Watson test
> #> 
> #> data:  serial_dep_exm_lm
> #> DW = 0.7623, p-value = 4.16e-12
> #> alternative hypothesis: true autocorrelation is not 0
> lmtest::bgtest(serial_dep_exm_lm, order = 4)
> #> 
> #>  Breusch-Godfrey test for serial correlation of order up to 4
> #> 
> #> data:  serial_dep_exm_lm
> #> LM test = 45.94, df = 4, p-value = 2.53e-09
> ```
>
> In this example, the residual-order plot and correlogram suggest serial dependence, and both formal tests reject independence.

> **NOTE:**
>
> **Example 4.2 (Real-data examples for independence diagnostics)** We can also run the same diagnostics on real ordered data sets.
>
> ##### Nile annual river flow
>
> ``` downlit
> nile_df <- tibble::tibble(
>   year = as.numeric(time(datasets::Nile)),
>   flow = as.numeric(datasets::Nile)
> )
>
> nile_lm <- lm(flow ~ year, data = nile_df)
>
> summary(nile_lm)
> #> 
> #> Call:
> #> lm(formula = flow ~ year, data = nile_df)
> #> 
> #> Residuals:
> #>    Min     1Q Median     3Q    Max 
> #> -483.7  -98.2  -23.2  111.4  368.7 
> #> 
> #> Coefficients:
> #>             Estimate Std. Error t value Pr(>|t|)    
> #> (Intercept) 6132.174   1001.758    6.12  1.9e-08 ***
> #> year          -2.714      0.522   -5.20  1.1e-06 ***
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #> Residual standard error: 151 on 98 degrees of freedom
> #> Multiple R-squared:  0.217,  Adjusted R-squared:  0.209 
> #> F-statistic: 27.1 on 1 and 98 DF,  p-value: 1.07e-06
> lmtest::dwtest(nile_lm, alternative = "two.sided")
> #> 
> #>  Durbin-Watson test
> #> 
> #> data:  nile_lm
> #> DW = 1.247, p-value = 9.37e-05
> #> alternative hypothesis: true autocorrelation is not 0
> lmtest::bgtest(nile_lm, order = 4)
> #> 
> #>  Breusch-Godfrey test for serial correlation of order up to 4
> #> 
> #> data:  nile_lm
> #> LM test = 15.94, df = 4, p-value = 0.0031
> ```
>
> In [Figure 4.3](#fig-independence-real-nile-resid-order), the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) are mostly positive in the late 1800s, mostly negative in the early 1900s, and mostly positive again in the most recent years:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > nile_df |>
> >   dplyr::mutate(resid = resid(nile_lm)) |>
> >   ggplot() +
> >   aes(x = year, y = resid) +
> >   geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
> >   geom_line(color = "steelblue") +
> >   theme_classic() +
> >   labs(
> >     x = "Year",
> >     y = "Residual (100 million cubic meters)"
> >   )
> > ```
> >
> > [![Line plot of residuals against year from 1871 to 1970, with a dashed line at 0. The residuals are mostly positive before 1899, mostly negative until about 1945, and mostly positive until the mid-1960s. The lowest residual, near -480, is in 1913.](independence-diagnostics_files/figure-revealjs/independence-real-nile-resid-order-plot-1.png)](independence-diagnostics_files/figure-revealjs/independence-real-nile-resid-order-plot-1.png "Figure 4.3: Residuals versus year for the linear model of annual Nile flow")
> >
> > Figure 4.3: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) versus year for the linear model of annual Nile flow
>
> ##### Mauna Loa atmospheric carbon dioxide (`co2`)
>
> ``` downlit
> co2_df <- tibble::tibble(
>   decimal_year = as.numeric(time(datasets::co2)),
>   co2_ppm = as.numeric(datasets::co2)
> )
>
> co2_lm <- lm(co2_ppm ~ decimal_year, data = co2_df)
>
> summary(co2_lm)
> #> 
> #> Call:
> #> lm(formula = co2_ppm ~ decimal_year, data = co2_df)
> #> 
> #> Residuals:
> #>    Min     1Q Median     3Q    Max 
> #> -6.040 -1.948 -0.002  1.911  6.515 
> #> 
> #> Coefficients:
> #>               Estimate Std. Error t value Pr(>|t|)    
> #> (Intercept)  -2.25e+03   2.13e+01    -106   <2e-16 ***
> #> decimal_year  1.31e+00   1.07e-02     122   <2e-16 ***
> #> ---
> #> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
> #> 
> #> Residual standard error: 2.62 on 466 degrees of freedom
> #> Multiple R-squared:  0.969,  Adjusted R-squared:  0.969 
> #> F-statistic: 1.48e+04 on 1 and 466 DF,  p-value: <2e-16
> lmtest::dwtest(co2_lm, alternative = "two.sided")
> #> 
> #>  Durbin-Watson test
> #> 
> #> data:  co2_lm
> #> DW = 0.2124, p-value <2e-16
> #> alternative hypothesis: true autocorrelation is not 0
> lmtest::bgtest(co2_lm, order = 12)
> #> 
> #>  Breusch-Godfrey test for serial correlation of order up to 12
> #> 
> #> data:  co2_lm
> #> LM test = 453.9, df = 12, p-value <2e-16
> ```
>
> For both real-data examples, the diagnostics indicate residual dependence, consistent with their time-ordered structure.

No single diagnostic is definitive. In practice, we combine visual and formal diagnostics, and interpret them in the context of study design [\[1, Ch. 12\]](#ref-kutner2005applied), [\[12, Ch. 7\]](#ref-draper2014applied).

# References

\[1\]

M. H. Kutner, C. J. Nachtsheim, J. Neter, and W. Li, *Applied linear statistical models*. McGraw-Hill, 2005.

\[2\]

S. Chatterjee and A. S. Hadi, *Regression analysis by example*. John Wiley & Sons, 2015. Available: <https://www.wiley.com/en-us/Regression+Analysis+by+Example%2C+4th+Edition-p-9780470055458>

\[3\]

Wiktionary contributors, “Residual — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/residual>

\[4\]

Wiktionary contributors, “Autocorrelation — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/autocorrelation>

\[5\]

Wikipedia contributors, “Durbin-watson statistic — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Durbin-Watson_statistic>

\[6\]

Wikipedia contributors, “Breusch-godfrey — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Breusch-Godfrey>

\[7\]

Wiktionary contributors, “Regression — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/regression>

\[8\]

T. S. Breusch, “Testing for autocorrelation in dynamic linear models,” *Australian Economic Papers*, vol. 17, no. 31, pp. 334–355, 1978, doi: [10.1111/j.1467-8454.1978.tb00635.x](https://doi.org/10.1111/j.1467-8454.1978.tb00635.x).

\[9\]

L. G. Godfrey, “Testing against general autoregressive and moving average error models when the regressors include lagged dependent variables,” *Econometrica*, vol. 46, no. 6, pp. 1293–1301, 1978, doi: [10.2307/1913829](https://doi.org/10.2307/1913829).

\[10\]

Wiktionary contributors, “Statistic — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/statistic>

\[11\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[12\]

N. R. Draper and H. Smith, *Applied regression analysis*, 3rd ed. John Wiley & Sons, 2014. Available: <https://www.wiley.com/en-us/Applied+Regression+Analysis%2C+3rd+Edition-p-9781118625682>

Back to top
