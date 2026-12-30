# Introduction to Multi-level Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-30: 22:39:05 (UTC)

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

This chapter adapts [David Rocke](https://dmrocke.ucdavis.edu/)’s May 25 – June 1 lectures from the [2021 edition of this course](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html) [\[1\]](#ref-rocke2021epi204).

# 1 Correlated data

The models in earlier chapters assumed that the outcomes $Y_1, \ldots, Y_n$ were mutually independent given the covariates. Many epidemiologic studies collect data in **clusters**: repeated measurements on the same person, patients treated at the same hospital, or houses in the same county [\[2, Ch. 11\]](#ref-dobson4e). Observations in the same cluster tend to resemble one another more than observations in different clusters, so the independence assumption fails. Ignoring that [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) makes some [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) too small [\[2, p. 245\]](#ref-dobson4e), and it makes others too large. The direction depends on what we compare.

> **NOTE:**
>
> **Theorem 1.1 (Correlation raises the variance of a mean and lowers the variance of a difference)** Suppose two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $Y_1$ and $Y_2$ in one cluster have the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ and [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $\rho$. Then their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) $\mathopen{}\left(Y_1 + Y_2\right)\mathclose{} / 2$ and their [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $Y_2 - Y_1$ have these variances:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\frac{Y_1 + Y_2}{2}\right)\mathclose{}} &= \frac{\sigma^2}{2} \cdot \mathopen{}\left(1 + \rho\right)\mathclose{}
> \\
> {\operatorname{Var}\mathopen{}\left(Y_2 - Y_1\right)\mathclose{}} &= 2 \sigma^2\cdot {\mathopen{}\left(1 - \rho\right)\mathclose{}}
> \end{aligned}
> \tag{1.1}$$

> **NOTE:**
>
> *Proof*. The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) is the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) divided by both [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd). Those standard deviations are both $\sigma$, which gives the covariance:
>
> $${\operatorname{Cov}\mathopen{}\left(Y_1, Y_2\right)\mathclose{}} = \rho \cdot \sigma^2
> \tag{1.2}$$
>
> For the mean:
>
> $$\begin{aligned}
> &{\operatorname{Var}\mathopen{}\left(\frac{Y_1 + Y_2}{2}\right)\mathclose{}}
> \\
> &= {\mathopen{}\left(\frac{1}{2}\right)\mathclose{}}^{2} {\operatorname{Var}\mathopen{}\left(Y_1\right)\mathclose{}} + {\mathopen{}\left(\frac{1}{2}\right)\mathclose{}}^{2} {\operatorname{Var}\mathopen{}\left(Y_2\right)\mathclose{}} + 2 \cdot \frac{1}{2} \cdot \frac{1}{2} \cdot {\operatorname{Cov}\mathopen{}\left(Y_1, Y_2\right)\mathclose{}}
> && \text{(variance rule)}
> \\
> &= \frac{1}{4} {\operatorname{Var}\mathopen{}\left(Y_1\right)\mathclose{}} + \frac{1}{4} {\operatorname{Var}\mathopen{}\left(Y_2\right)\mathclose{}} + \frac{1}{2} {\operatorname{Cov}\mathopen{}\left(Y_1, Y_2\right)\mathclose{}}
> && \text{(multiply)}
> \\
> &= \frac{1}{4} \sigma^2+ \frac{1}{4} \sigma^2+ \frac{1}{2} \cdot \rho \cdot \sigma^2
> && \text{(substitute)}
> \\
> &= \frac{\sigma^2}{2} + \frac{\sigma^2}{2} \cdot \rho
> && \text{(add)}
> \\
> &= \frac{\sigma^2}{2} \cdot \mathopen{}\left(1 + \rho\right)\mathclose{}
> && \text{(factor)}
> \end{aligned}
> \tag{1.3}$$
>
> For the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y_2 - Y_1\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(Y_2\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(Y_1\right)\mathclose{}} - 2 {\operatorname{Cov}\mathopen{}\left(Y_1, Y_2\right)\mathclose{}}
> && \text{(variance rule)}
> \\
> &= \sigma^2+ \sigma^2- 2 \cdot \rho \cdot \sigma^2
> && \text{(substitute)}
> \\
> &= 2 \sigma^2- 2 \sigma^2\cdot \rho
> && \text{(add)}
> \\
> &= 2 \sigma^2\cdot {\mathopen{}\left(1 - \rho\right)\mathclose{}}
> && \text{(factor)}
> \end{aligned}
> \tag{1.4}$$
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) rule is [the variance of a sum of two random variables](https://morrison-lab.github.io/pds/covariance-matrix.html#cor-var-lincom2). The mean multiplies each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by $1/2$, and the difference multiplies $Y_2$ by 1 and $Y_1$ by $-1$.

> **NOTE:**
>
> **Example 1.1 (Two drugs in the same ten patients)** R’s `sleep` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) give the extra hours of sleep of 10 patients on each of two drugs [\[3\]](#ref-cushny1905action). Each patient is a cluster of two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).
>
> Show R code
>
> ``` downlit
> sleep_wide <- sleep |>
>   tidyr::pivot_wider(
>     names_from = group,
>     values_from = extra,
>     names_prefix = "drug"
>   ) |>
>   dplyr::mutate(average = (drug1 + drug2) / 2, difference = drug2 - drug1)
> sleep_cor <- cor(sleep_wide$drug1, sleep_wide$drug2)
> sleep_cor
> #> [1] 0.79517
> ```
>
> The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between a patient’s two values is 0.80. We [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) two quantities, each with a [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) that uses the correlation and one that assumes [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt). [Theorem 1.1](#thm-cluster-pair-variance) says which one is larger:
>
> - **Average of the two drugs:** the standard error is 0.57 hours, and assuming independence gives 0.42, which is too small.
> - **[Difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the drugs:** the standard error is 0.39 hours, and assuming independence gives 0.85, which is too large.
>
> [Figure 1.1](#fig-cluster-pair-variance) shows the two [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for each quantity. The one for the difference contains 0 only if we assume independence.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > mean_average <- mean(sleep_wide$average)
> > mean_difference <- mean(sleep_wide$difference)
> > pair_labels <- c("Average of the drugs", "Difference between the drugs")
> > pair_dodge <- ggplot2::position_dodge(width = 0.5)
> > t_paired <- qt(0.975, df = n_patients - 1)
> > t_independent <- qt(0.975, df = 2 * n_patients - 2)
> > tibble::tribble(
> >   ~quantity, ~method, ~estimate, ~half_width,
> >   pair_labels[1], "Uses the correlation", mean_average, t_paired * se_mean,
> >   pair_labels[1], "Assumes independence", mean_average, t_independent * naive_mean,
> >   pair_labels[2], "Uses the correlation", mean_difference, t_paired * se_diff,
> >   pair_labels[2], "Assumes independence", mean_difference, t_independent * naive_diff
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = estimate, y = quantity, colour = method, shape = method) +
> >   ggplot2::geom_vline(xintercept = 0, linetype = "dashed") +
> >   ggplot2::geom_pointrange(
> >     ggplot2::aes(xmin = estimate - half_width, xmax = estimate + half_width),
> >     position = pair_dodge
> >   ) +
> >   ggplot2::labs(x = "Extra sleep (hours)", y = "", colour = "", shape = "") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two estimates in hours, each with two 95% confidence intervals. For the average of the drugs, assuming independence narrows the interval. For the difference, assuming independence widens it until it includes zero.](intro-multilevel-models_files/figure-html/unnamed-chunk-3-1.png)](intro-multilevel-models_files/figure-html/unnamed-chunk-3-1.png "Figure 1.1: Estimates from the sleep data with 95% confidence intervals, with and without the correlation between the two values of each patient.")
> >
> > Figure 1.1: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from the sleep [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), with and without the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the two values of each patient.

The same two directions hold in clusters of any size, if $\rho$ is positive. The next four [theorems](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) and [lemmas](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-lemma) prove them for one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate)’s [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope).

> **NOTE:**
>
> **Lemma 1.1 (The variance of a weighted sum in a cluster is set by the weights’ sum of squares and squared sum)** Suppose that $Y_1, \ldots, Y_{m}$ are the $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of one cluster. Suppose that each has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, and that any two of them have [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $\rho$. Let $a_1, \ldots, a_{m}$ be [real numbers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers). Then the variance of the [weighted sum](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-sum) is:
>
> $${\operatorname{Var}\mathopen{}\left(\sum_{j=1}^{m} a_j Y_j\right)\mathclose{}}
> = \sigma^2\cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} \sum_{j=1}^{m} a_j^2 + \rho {\mathopen{}\left(\sum_{j=1}^{m} a_j\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{1.5}$$

> **NOTE:**
>
> *Proof*. Two different [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) have the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) $\rho \cdot \sigma^2$, as in [Equation 1.2](#eq-cluster-pair-covariance). Start from [the variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom), and separate the terms with $k = j$ from the terms with $k \ne j$:
>
> $$\begin{aligned}
> &{\operatorname{Var}\mathopen{}\left(\sum_{j=1}^{m} a_j Y_j\right)\mathclose{}}
> \\
> &= \sum_{j=1}^{m} a_j^2 \cdot \sigma^2+ \sum_{j=1}^{m} \sum_{k \ne j} a_j a_k \cdot \rho \cdot \sigma^2
> && \text{(variance rule)}
> \\
> &= \sigma^2\cdot \mathopen{}\left(\sum_{j=1}^{m} a_j^2 + \rho \sum_{j=1}^{m} \sum_{k \ne j} a_j a_k\right)\mathclose{}
> && \text{(factor)}
> \\
> &= \sigma^2\cdot \mathopen{}\left(\sum_{j=1}^{m} a_j^2 + \rho \cdot \mathopen{}\left({\mathopen{}\left(\sum_{j=1}^{m} a_j\right)\mathclose{}}^{2} - \sum_{j=1}^{m} a_j^2\right)\mathclose{}\right)\mathclose{} % <!-- check-macro-expansions: allow: a difference of two sums, neither a fixed reference -->
> && \text{(expand the square)}
> \\
> &= \sigma^2\cdot \mathopen{}\left(\sum_{j=1}^{m} a_j^2 + \rho {\mathopen{}\left(\sum_{j=1}^{m} a_j\right)\mathclose{}}^{2} - \rho \sum_{j=1}^{m} a_j^2\right)\mathclose{}
> && \text{(distribute)}
> \\
> &= \sigma^2\cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} \sum_{j=1}^{m} a_j^2 + \rho {\mathopen{}\left(\sum_{j=1}^{m} a_j\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(collect terms)}
> \end{aligned}
> \tag{1.6}$$

> **NOTE:**
>
> **Lemma 1.2 (The variance of a slope from clustered data is set by the covariate’s sums within clusters)** Suppose that each of $G$ clusters has the same [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), $m$, and that the [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) has one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Let $x_{ij}$ be the covariate’s value for [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ of cluster $i$, and let $Y_{ij}$ be its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) all the covariate values, and suppose that they are not all equal. Suppose that, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> - outcomes in different clusters are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt);
> - each outcome has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$;
> - any two outcomes in the same cluster have [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $\rho$.
>
> Let $\hat{\beta}_{x}$ be the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) for the covariate, and let $S_{xx}$ be the covariate’s [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) over all $Gm$ observations. Then the variance of the slope is:
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> = \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} S_{xx}+ \rho \sum_{i=1}^{G} {\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{1.7}$$

> **NOTE:**
>
> *Proof*. Start from [the least squares slope](https://morrison-lab.github.io/sds/correlation-regression.html#thm-ols-slr), and write it as a [weighted sum](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-sum) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome):
>
> $$\begin{aligned}
> \hat{\beta}_{x}
> &= \frac{1}{S_{xx}} \sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} {\mathopen{}\left(Y_{ij} - \bar{Y}\right)\mathclose{}}
> && \text{(least squares)}
> \\
> &= \frac{1}{S_{xx}} \mathopen{}\left(\sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} Y_{ij} - \bar{Y} \sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}
> && \text{(distribute)}
> \\
> &= \frac{1}{S_{xx}} \mathopen{}\left(\sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} Y_{ij} - \bar{Y} \cdot 0\right)\mathclose{}
> && \text{(add to 0)}
> \\
> &= \frac{1}{S_{xx}} \sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} Y_{ij}
> && \text{(subtract 0)}
> \end{aligned}
> \tag{1.8}$$
>
> The third [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) uses [the sum of deviations from a sample mean](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sum-deviations-zero). Now take the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of this weighted sum:
>
> $$\begin{aligned}
> &{{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \\
> &= \frac{1}{S_{xx}^2} {{\operatorname{Var}\mathopen{}\left(\sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} Y_{ij} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \\
> &\quad \text{(variance of a multiple)}
> \\
> &= \frac{1}{S_{xx}^2} \sum_{i=1}^{G} {{\operatorname{Var}\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} Y_{ij} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> \\
> &\quad \text{(independent clusters)}
> \\
> &= \frac{1}{S_{xx}^2} \sum_{i=1}^{G} \sigma^2\cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}^{2} + \rho {\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\
> &\quad \text{(variance of a weighted sum in a cluster)}
> \\
> &= \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} \sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}^{2} + \rho \sum_{i=1}^{G} {\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\
> &\quad \text{(add the clusters)}
> \\
> &= \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} S_{xx}+ \rho \sum_{i=1}^{G} {\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\
> &\quad \text{(definition of the centered sum of squares)}
> \end{aligned}
> \tag{1.9}$$
>
> The fourth row is [Lemma 1.1](#lem-clustered-sum-variance) with the weights $a_j = x_{ij} - {\bar{x}}$.

> **NOTE:**
>
> **Theorem 1.2 (Correlation multiplies the variance of the slope of a cluster-level covariate by** $1 + \mathopen{}\left(m- 1\right)\mathclose{} \rho$ ) Suppose that the assumptions of [Lemma 1.2](#lem-clustered-slope-variance) hold, and that the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has one value $x_i$ for the whole of cluster $i$. Then the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\hat{\beta}_{x}$ has the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$, which is:
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \frac{\sigma^2}{S_{xx}} \cdot \mathopen{}\left(1 + \mathopen{}\left(m- 1\right)\mathclose{} \rho\right)\mathclose{} % <!-- check-macro-expansions: allow: a count minus one, not a deviation -->
> \tag{1.10}$$

> **NOTE:**
>
> *Proof*. All $m$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) of cluster $i$ have the same [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) ${\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}$. The [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) is therefore:
>
> $$\begin{aligned}
> S_{xx}
> &= \sum_{i=1}^{G} \sum_{j=1}^{m} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}
> && \text{(definition)}
> \\
> &= m\sum_{i=1}^{G} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}
> && \text{(add } m\text{ equal terms)}
> \end{aligned}
> \tag{1.11}$$
>
> The last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in [Lemma 1.2](#lem-clustered-slope-variance) is:
>
> $$\begin{aligned}
> \sum_{i=1}^{G} {\mathopen{}\left(\sum_{j=1}^{m} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> &= \sum_{i=1}^{G} {\mathopen{}\left(m{\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> && \text{(add } m\text{ equal terms)}
> \\
> &= m^2 \sum_{i=1}^{G} {\mathopen{}\left(x_i - {\bar{x}}\right)\mathclose{}}^{2}
> && \text{(factor)}
> \\
> &= m\cdot S_{xx}
> && \text{(substitute the centered sum)}
> \end{aligned}
> \tag{1.12}$$
>
> Put this value into [Lemma 1.2](#lem-clustered-slope-variance):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} S_{xx}+ \rho \cdot m\cdot S_{xx}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(substitute)}
> \\
> &= \frac{\sigma^2}{S_{xx}} \cdot \mathopen{}\left(1 - \rho + \rho \cdot m\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(cancel } S_{xx}\text{)}
> \\
> &= \frac{\sigma^2}{S_{xx}} \cdot \mathopen{}\left(1 + \mathopen{}\left(m- 1\right)\mathclose{} \rho\right)\mathclose{} % <!-- check-macro-expansions: allow: a count minus one, not a deviation -->
> && \text{(collect terms)}
> \end{aligned}
> \tag{1.13}$$

> **NOTE:**
>
> **Theorem 1.3 (Correlation multiplies the variance of the slope of a balanced within-cluster covariate by** $1 - \rho$) Suppose that the assumptions of [Lemma 1.2](#lem-clustered-slope-variance) hold, and that the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has the same [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) in every cluster. Then the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) $\hat{\beta}_{x}$ has the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$, which is:
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \frac{\sigma^2}{S_{xx}} \cdot \mathopen{}\left(1 - \rho\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \tag{1.14}$$

> **NOTE:**
>
> *Proof*. Every cluster has the same [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and the same [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), so that average is ${\bar{x}}$. [Deviations from a sample mean sum to 0](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sum-deviations-zero), which gives for every cluster $i$:
>
> $$\sum_{j=1}^{m} {\mathopen{}\left(x_{ij} - {\bar{x}}\right)\mathclose{}} = 0
> \tag{1.15}$$
>
> Put this value into [Lemma 1.2](#lem-clustered-slope-variance):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(\hat{\beta}_{x} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}
> &= \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(\mathopen{}\left(1 - \rho\right)\mathclose{} S_{xx}+ \rho \sum_{i=1}^{G} 0^2\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(substitute)}
> \\
> &= \frac{\sigma^2}{S_{xx}^2} \cdot \mathopen{}\left(1 - \rho\right)\mathclose{} S_{xx}% <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(add 0)}
> \\
> &= \frac{\sigma^2}{S_{xx}} \cdot \mathopen{}\left(1 - \rho\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(cancel } S_{xx}\text{)}
> \end{aligned}
> \tag{1.16}$$

If the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) were [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), $\rho$ would be 0, and both [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) would be $\sigma^2/ S_{xx}$. When $\rho$ is positive, one kind of covariate has a larger variance than that, and the other kind has a smaller one:

- **A [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) that is the same for a whole cluster**, such as the hospital’s size: the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is too small if we ignore the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation), because the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) carry less information than the same number of independent observations would.
- **A covariate that varies within clusters and has the same average in each one**, such as the drug in [Example 1.1](#exm-cluster-pair-variance): its standard error is too large if we ignore the correlation, because each cluster is compared with itself.

Vittinghoff et al. [\[4, pp. 301–304\]](#ref-vittinghoff2e) uses the same two factors to choose the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in a study.

> **NOTE:**
>
> **Example 1.2 (Age and sex in repeated measurements of children’s skulls)** Potthoff and Roy [\[5\]](#ref-potthoff1964generalized) reported a length in the skull, in millimeters, for 27 children. It runs from the pituitary gland to the pterygomaxillary fissure. Each child was measured at the ages of 8, 10, 12, and 14 years, so a child is a cluster of four [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). The nlme package has these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as `Orthodont`, and [Figure 1.2](#fig-orthodont) shows them.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > orthodont <- tibble::as_tibble(nlme::Orthodont)
> > ggplot2::ggplot(orthodont) +
> >   ggplot2::aes(x = age, y = distance, group = Subject, colour = Sex) +
> >   ggplot2::geom_line(alpha = 0.6) +
> >   ggplot2::labs(x = "Age (years)", y = "Length in the skull (mm)", colour = "Sex")
> > ```
> >
> > [![Length in the skull in millimeters against age, with one line per child. Most lines rise with age. Lines that start high mostly stay high, and the boys' lines are mostly above the girls' lines.](intro-multilevel-models_files/figure-html/unnamed-chunk-4-1.png)](intro-multilevel-models_files/figure-html/unnamed-chunk-4-1.png "Figure 1.2: Length in the skull of 27 children at four ages, with one line per child.")
> >
> > Figure 1.2: Length in the skull of 27 children at four ages, with one line per child.
>
> Sex is the same at all four measurements of a child, and age has the same [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of 11 years for every child. [Theorem 1.2](#thm-cluster-constant-slope) therefore applies to sex, and [Theorem 1.3](#thm-within-cluster-slope) applies to age.
>
> We fit both [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) in one [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression). Age and sex are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) in these data, so each [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) is the same as in a model with that covariate alone. We then [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\rho$ by the average [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between a child’s [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) at two ages:
>
> Show R code
>
> ``` downlit
> orthodont_fit <- lm(distance ~ age + Sex, data = orthodont)
> orthodont_cors <- orthodont |>
>   dplyr::mutate(residual = resid(orthodont_fit)) |>
>   dplyr::select(Subject, age, residual) |>
>   tidyr::pivot_wider(names_from = age, values_from = residual) |>
>   dplyr::select(-Subject) |>
>   cor()
> two_ages <- upper.tri(orthodont_cors)
> orthodont_rho <- mean(orthodont_cors[two_ages])
> orthodont_rho
> #> [1] 0.601801
> ```
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is 0.60, and each cluster has $m= 4$ observations. [Table 1.1](#tbl-orthodont-se) lists the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the two slopes. If we ignore the correlation, the standard error for sex is too small, and the standard error for age is too large.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # orthodont_se_naive, orthodont_factors, and orthodont_se_cluster
> > # come from _exm-orthodont-slopes.qmd
> > orthodont_se_columns <- c(
> >   "Covariate",
> >   "Assumes independence",
> >   "Factor for the variance",
> >   "Uses the correlation"
> > )
> > orthodont_covariates <- c("Age (per year)", "Sex (girls minus boys)")
> > tibble::tibble(
> >   covariate = orthodont_covariates,
> >   naive = orthodont_se_naive,
> >   factor = orthodont_factors,
> >   cluster = orthodont_se_cluster
> > ) |>
> >   knitr::kable(digits = 3, col.names = orthodont_se_columns)
> > ```
> >
> > | Covariate | Assumes independence | Factor for the variance | Uses the correlation |
> > |:---|---:|---:|---:|
> > | Age (per year) | 0.098 | 0.398 | 0.062 |
> > | Sex (girls minus boys) | 0.445 | 2.805 | 0.745 |
> >
> > Table 1.1: [Standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) of two [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) for the length in the skull in millimeters, with and without the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between a child’s four measurements.

Two kinds of model term describe clusters.

> **NOTE:**
>
> **Definition 1.1 (Fixed effect)**
>
> A **fixed effect** is a term of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) whose [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) the model treats as an unknown constant, such as the effect of a specific [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) or the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a specific group [\[1\]](#ref-rocke2021epi204), [\[6\]](#ref-wikipedia_fixed_effect). The goal is to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that particular value.

> **NOTE:**
>
> **Example 1.3 (A treatment fixed effect)**
>
> In a trial comparing a new blood-pressure drug with a placebo, let $X= 1$ for the drug group and $X= 0$ for the placebo group, and suppose that the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) systolic blood pressure (in mmHg) is
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X= x\right]\mathclose{}}} = \beta_0 + \beta_1 x
> \tag{1.17}$$
>
> with $\beta_0 = 120$ and $\beta_1 = -8$. Both [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are [fixed effects](#def-fixed-effect): each is a single constant that applies to every participant. The mean in the drug group is
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X= 1\right]\mathclose{}}}
> &= \beta_0 + \beta_1 \cdot 1
> && \text{(substitute } x= 1 \text{)}
> \\ &= 120 + (-8) \cdot 1
> && \text{(substitute the coefficients)}
> \\ &= 120 - 8
> && \text{(multiply)}
> \\ &= 112
> && \text{(subtract)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Definition 1.2 (Random effect)** A **random effect** is a model term that treats the groups in the data as a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from a larger [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of groups [\[7\]](#ref-wikipedia_random_effect): each group’s effect is a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), and the groups’ effects are drawn from a common distribution, such as
>
> $$\alpha_1, \ldots, \alpha_a \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}
> \tag{1.19}$$
>
> For these groups, the model’s parameters are the parameters of that distribution, especially its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_\alpha^2$ [\[1\]](#ref-rocke2021epi204). The effects of the particular groups in the data are not parameters, but we can still [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) them from the data.

> **NOTE:**
>
> **Example 1.4 (Patient random effects)**
>
> Suppose each of 20 patients has their systolic blood pressure measured several times, and patient $i$’s [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) blood pressure is $\mu+ \alpha_i$, with $\mu= 120$ mmHg and patient [random effects](#def-random-effect) $\alpha_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}$, with $\sigma_\alpha = 10$ mmHg. About 95% of a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) lies within 1.96 [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of its mean, so about 95% of patients in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) have mean blood pressures between
>
> $$\begin{aligned}
> \mu\pm 1.96\,\sigma_\alpha
> &= 120 \pm 1.96 \cdot 10
> && \text{(substitute } \mu\text{ and } \sigma_\alpha \text{)}
> \\ &= 120 \pm 19.6
> && \text{(multiply)}
> \\ &= \mathopen{}\left[100.4, 139.6\right]\mathclose{}
> && \text{(add and subtract)}
> \end{aligned}
> \tag{1.20}$$
>
> The quantity this model is built to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is $\sigma_\alpha$, which describes all patients in the population, not only the 20 patients who happen to be in the study.

> **NOTE:**
>
> **Example 1.5 (Fixed versus random effects)**
>
> - In a trial comparing a new drug with a placebo, the treatment groups are the only two groups of interest, so treatment is a fixed effect.
> - In a study that measures each of 20 patients several times, the 20 patients are a sample from the population of all patients, and we want conclusions that apply to patients beyond these 20, so patient is a random effect.

Two [random effects](#def-random-effect) in one model can be related in different ways.

> **NOTE:**
>
> **Definition 1.3 (Nested random effects)**
>
> Two [random effects](#def-random-effect) are **nested** when each group of one belongs to exactly one group of the other [\[1\]](#ref-rocke2021epi204).

> **NOTE:**
>
> **Example 1.6 (Casks of paste within deliveries)** The `Pastes` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `lme4` package [\[8\]](#ref-bates2015lme4) record the strength of a chemical paste that arrived in 10 deliveries. Three casks from each delivery were tested, twice each. Each cask came in exactly one delivery, so casks are [nested](#def-nested-effects) within deliveries, as [Figure 1.3](#fig-nested-effects) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > pastes_cells <- subset(Pastes, batch %in% c("A", "B", "C"))
> > pastes_cells <- unique(pastes_cells[c("batch", "sample")])
> > ggplot2::ggplot(pastes_cells) +
> >   ggplot2::aes(x = sample, y = batch) +
> >   ggplot2::geom_tile(fill = "#0072B2", color = "white") +
> >   ggplot2::labs(x = "Cask", y = "Delivery")
> > ```
> >
> > [![Grid with three deliveries as rows and nine casks as columns. Each column has one filled cell. The filled cells form three blocks of three, one block per delivery.](intro-multilevel-models_files/figure-html/nested-effects-plot-1.png)](intro-multilevel-models_files/figure-html/nested-effects-plot-1.png "Figure 1.3: Each cask belongs to one delivery. Filled cells mark the casks that came in each delivery. The first three deliveries are shown.")
> >
> > Figure 1.3: Each cask belongs to one delivery. Filled cells mark the casks that came in each delivery. The first three deliveries are shown.

> **NOTE:**
>
> **Definition 1.4 (Crossed random effects)**
>
> Two [random effects](#def-random-effect) are **crossed** when every group of one appears together with every group of the other [\[1\]](#ref-rocke2021epi204).

> **NOTE:**
>
> **Example 1.7 (Penicillin solutions on assay plates)** The `Penicillin` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `lme4` package [\[8\]](#ref-bates2015lme4) come from a study that tested 6 penicillin solutions on each of 24 plates of bacteria. The variable `sample` is the letter of the solution. Every solution was tested on every plate, so solutions and plates are crossed, as [Figure 1.4](#fig-crossed-effects) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > penicillin_cells <- subset(Penicillin, plate %in% letters[1:6])
> > ggplot2::ggplot(penicillin_cells) +
> >   ggplot2::aes(x = plate, y = sample) +
> >   ggplot2::geom_tile(fill = "#0072B2", color = "white") +
> >   ggplot2::labs(x = "Plate", y = "Penicillin solution")
> > ```
> >
> > [![Grid with six penicillin solutions as rows and six plates as columns. Every cell is filled.](intro-multilevel-models_files/figure-html/crossed-effects-plot-1.png)](intro-multilevel-models_files/figure-html/crossed-effects-plot-1.png "Figure 1.4: Every penicillin solution was tested on every plate. Filled cells mark the plates on which each solution was tested. The first six plates are shown.")
> >
> > Figure 1.4: Every penicillin solution was tested on every plate. Filled cells mark the plates on which each solution was tested. The first six plates are shown.

> **NOTE:**
>
> *Remark 1.1* (Two random effects can be neither nested nor crossed). Suppose that each patient sees several doctors, but no patient sees all of them. Patients are not [nested](#def-nested-effects) within doctors, because one patient has several doctors. If each doctor also sees several patients, doctors are not nested within patients either. Patients and doctors are not crossed, because some patients never meet some of the doctors.

> **NOTE:**
>
> **Definition 1.5 (Mixed-effects model (mixed model))**
>
> A **mixed-effects model** (or **mixed model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) that contains both [fixed effects](#def-fixed-effect) and [random effects](#def-random-effect) [\[1\]](#ref-rocke2021epi204), [\[2, Ch. 11\]](#ref-dobson4e).

> **NOTE:**
>
> **Example 1.8 (Linear mixed model with a random intercept term)**
>
> A linear [mixed model](#def-mixed-model) with a [random intercept term](#def-random-effect) for each group is
>
> $$Y_{ij} \stackrel{\text{def}}{=}{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} + \alpha_i + \epsilon_{ij}
> \tag{1.21}$$
>
> where:
>
> - $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is a [column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of [fixed effects](#def-fixed-effect);
> - $\alpha_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}$ is the [random effect](#def-random-effect) of group $i$;
> - $\epsilon_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the $\alpha_i$s.

> **NOTE:**
>
> **Example 1.9 (Drug trial with repeated measurements)**
>
> Combine the drug trial of [Example 1.3](#exm-fixed-effect) with the patients of [Example 1.4](#exm-random-effect): take several blood pressure readings from each patient in the trial, and suppose that reading $j$ from patient $i$ is
>
> $$Y_{ij} = \beta_0 + \beta_1 x_{ij} + \alpha_i + \epsilon_{ij}
> \tag{1.22}$$
>
> The [fixed effects](#def-fixed-effect) are $\beta_0 = 120$ and $\beta_1 = -8$ mmHg, and the patients’ [random effects](#def-random-effect) are $\alpha_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, 10^2\right)\mathclose{}}$. The [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\epsilon_{ij}$ have mean zero. Suppose that patient 3 takes the drug, so that $x_{3j} = 1$, and that this patient’s random effect is $\alpha_3 = 7$ mmHg. Then the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) blood pressure of patient 3 is
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y_{3j} \mid x_{3j} = 1, \alpha_3 = 7\right]\mathclose{}}}
> &= \beta_0 + \beta_1 \cdot 1 + 7 + {\mathbb{E}\mathopen{}\left[\epsilon_{3j}\right]\mathclose{}}
> && \text{(substitute } x_{3j} \text{ and } \alpha_3 \text{)}
> \\ &= \beta_0 + \beta_1 \cdot 1 + 7
> && \text{(the errors have mean zero)}
> \\ &= 120 + (-8) \cdot 1 + 7
> && \text{(substitute numbers)}
> \\ &= 120 - 8 + 7
> && \text{(multiply)}
> \\ &= 119
> && \text{(add)}
> \end{aligned}
> \tag{1.23}$$

> **NOTE:**
>
> **Example 1.10 (A model with only fixed effects)**
>
> The model in [Example 1.3](#exm-fixed-effect) is not a [mixed-effects model](#def-mixed-model): both of its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are [fixed effects](#def-fixed-effect), and it has no [random effects](#def-random-effect).

> **NOTE:**
>
> *Remark 1.2* (Fixed and random terms do not decide how we fit the model). Whether a term is fixed or random is part of the *model structure*. It does not determine the *inference method*: the same [mixed-effects model](#def-mixed-model) can be fit by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), by [restricted maximum likelihood](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml) (REML), or by Bayesian inference.

The same ideas extend from linear models to logistic and Poisson regression [\[1\]](#ref-rocke2021epi204).

# 2 Random-effects models

## 2.1 One-way random-effects models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Introduction to Random Effects and Mixed Models*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-25.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture15RandomEffectsMixedModels.pdf)) covers [fixed](#def-fixed-effect) versus [random effects](#def-random-effect), [one-way random-effects ANOVA](#def-one-way-re), variance components and their [method-of-moments estimates](#cor-mom-vc), and [nested random effects](#def-nested-re) [\[1\]](#ref-rocke2021epi204).

The simplest model with a [random effect](#def-random-effect) has one grouping factor and no covariates [\[1\]](#ref-rocke2021epi204), [\[2, Ch. 11\]](#ref-dobson4e).

> **NOTE:**
>
> **Definition 2.1 (One-way random-effects model)**
>
> Suppose that each of $a$ groups has $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). Let $Y_{ij}$ be outcome $j$ of group $i$. The **one-way [random-effects](#def-random-effect) model** is
>
> $$Y_{ij} \stackrel{\text{def}}{=}\mu+ \alpha_i + \epsilon_{ij}
> \tag{2.1}$$
>
> where:
>
> - $\mu$ is the overall [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation);
> - $\alpha_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}$ is the [random effect](#def-random-effect) of group $i$;
> - $\epsilon_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is the within-group [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean);
> - the $\alpha_i$s and the $\epsilon_{ij}$s are [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

> **NOTE:**
>
> **Example 2.1 (Batches of dyestuff)**
>
> The `Dyestuff` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `lme4` package [\[8\]](#ref-bates2015lme4) record the yield of dyestuff (in grams of standard color) from $m = 5$ preparations in each of $a = 6$ batches of an intermediate product. The batches are a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of all the batches the process could produce. So a [one-way random-effects model](#def-one-way-re) treats $\alpha_i$ as the [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) of batch $i$’s [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) yield from the overall mean $\mu$.
>
> Show R code
>
> ``` downlit
> with(Dyestuff, tapply(Yield, Batch, mean))
> #>    A    B    C    D    E    F 
> #> 1505 1528 1564 1498 1600 1470
> ```

> **NOTE:**
>
> **Definition 2.2 (Variance components)**
>
> The **variance components** of the [one-way random-effects model](#def-one-way-re) are its two [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance): the variance $\sigma_\alpha^2$ of the [random effects](#def-random-effect) $\alpha_i$ and the variance $\sigma^2$ of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\epsilon_{ij}$ [\[9\]](#ref-wikipedia_random_effects_model).

> **NOTE:**
>
> **Example 2.2 (Variance components of the dyestuff batches)**
>
> In [Example 2.1](#exm-dyestuff), $\sigma_\alpha^2$ is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the batch [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) around the overall mean $\mu$, and $\sigma^2$ is the variance of the yields within a batch.

The shared [random effect](#def-random-effect) $\alpha_i$ is what makes observations in the same group [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation).

> **NOTE:**
>
> **Proposition 2.1 (Every observation has the same mean in the one-way random-effects model)** In the [one-way random-effects model](#def-one-way-re), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is the overall mean $\mu$:
>
> $${\mathbb{E}\mathopen{}\left[Y_{ij}\right]\mathclose{}} = \mu
> \tag{2.2}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y_{ij}\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\mu+ \alpha_i + \epsilon_{ij}\right]\mathclose{}}
> && \text{(definition of the model)}
> \\
> &= \mu+ {\mathbb{E}\mathopen{}\left[\alpha_i\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\epsilon_{ij}\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\
> &= \mu+ 0 + 0
> && \text{(both have mean zero)}
> \\
> &= \mu
> && \text{(simplify)}
> \end{aligned}
> \tag{2.3}$$
>
> The second step uses [linearity of expectation](https://morrison-lab.github.io/pds/expectation.html#thm-linearity-expectation).

> **NOTE:**
>
> **Example 2.3 (The overall mean of the dyestuff yields)**
>
> According to [Proposition 2.1](#prp-re-mean), each of the 30 yields in [Example 2.1](#exm-dyestuff) has the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$. The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the yields [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mu$:
>
> Show R code
>
> ``` downlit
> mean(Dyestuff$Yield)
> #> [1] 1527.5
> ```

> **NOTE:**
>
> **Theorem 2.1 (The covariance in the one-way model depends on whether two observations share a group)** In the [one-way random-effects model](#def-one-way-re), the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the terms that they share:
>
> $${\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{i'j'}\right)\mathclose{}} =
> \begin{cases}
> \sigma_\alpha^2 + \sigma^2 & \text{if } i' = i,\ j' = j
> \\
> \sigma_\alpha^2 & \text{if } i' = i,\ j' \ne j
> \\
> 0 & \text{if } i' \ne i
> \end{cases}
> \tag{2.4}$$
>
> The first case is the variance of one observation.

> **NOTE:**
>
> *Proof*. Any two different [random effects](#def-random-effect) or [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), and each has [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{i'j'}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y_{ij} - \mu\right)\mathclose{}}{\mathopen{}\left(Y_{i'j'} - \mu\right)\mathclose{}}\right]\mathclose{}}
> \\ &\quad \text{(definition of covariance)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\mathopen{}\left(\alpha_i + \epsilon_{ij}\right)\mathclose{}\mathopen{}\left(\alpha_{i'} + \epsilon_{i'j'}\right)\mathclose{}\right]\mathclose{}}
> \\ &\quad \text{(substitute the model)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\alpha_i\alpha_{i'} + \alpha_i\epsilon_{i'j'} + \epsilon_{ij}\alpha_{i'} + \epsilon_{ij}\epsilon_{i'j'}\right]\mathclose{}}
> \\ &\quad \text{(distribute)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\alpha_i\alpha_{i'}\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\alpha_i\epsilon_{i'j'}\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\epsilon_{ij}\alpha_{i'}\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\epsilon_{ij}\epsilon_{i'j'}\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\alpha_i\alpha_{i'}\right]\mathclose{}} + 0 + 0 + {\mathbb{E}\mathopen{}\left[\epsilon_{ij}\epsilon_{i'j'}\right]\mathclose{}}
> \\ &\quad \text{(independent factors with mean 0)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\alpha_i\alpha_{i'}\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\epsilon_{ij}\epsilon_{i'j'}\right]\mathclose{}}
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.5}$$
>
> The two remaining [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) are:
>
> - ${\mathbb{E}\mathopen{}\left[\alpha_i\alpha_{i'}\right]\mathclose{}}$ is ${\operatorname{Var}\mathopen{}\left(\alpha_i\right)\mathclose{}} = \sigma_\alpha^2$ if $i' = i$, and 0 otherwise;
> - ${\mathbb{E}\mathopen{}\left[\epsilon_{ij}\epsilon_{i'j'}\right]\mathclose{}}$ is ${\operatorname{Var}\mathopen{}\left(\epsilon_{ij}\right)\mathclose{}} = \sigma^2$ if the two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) are the same one, and 0 otherwise.
>
> Each [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is the mean of a [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) because the mean of the term itself is 0.
>
> Adding the two means in each case of [Equation 2.4](#eq-re-cov):
>
> - **Same observation:** both are variances, which gives $\sigma_\alpha^2 + \sigma^2$.
> - **Same group, different observations:** the second mean is 0, which leaves $\sigma_\alpha^2$.
> - **Different groups:** both are 0.

> **NOTE:**
>
> **Example 2.4 (Covariance between two dyestuff preparations)**
>
> Suppose, for illustration, that the true [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) between batches in [Example 2.1](#exm-dyestuff) is $\sigma_\alpha^2 = 1764$ and that the true variance within a batch is $\sigma^2 = 2451$. These numbers are the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that [Example 2.10](#exm-dyestuff-vc) derives from the same yields, rounded to [integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers). With these values, [Theorem 2.1](#thm-re-cov) gives:
>
> - the variance of one preparation’s yield is $1764 + 2451 = 4215$;
> - the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of two preparations from the same batch is $1764$;
> - the covariance of two preparations from different batches is $0$.

> **NOTE:**
>
> **Proposition 2.2 (Observations in different groups are independent in the one-way random-effects model)** In the [one-way random-effects model](#def-one-way-re), two [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) from different groups $i$ and $i'$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt):
>
> $$Y_{ij} \perp\!\!\!\perp Y_{i'k} \quad \text{if } i' \ne i
> \tag{2.6}$$

> **NOTE:**
>
> *Proof*. The first [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), $Y_{ij} = \mu+ \alpha_i + \epsilon_{ij}$, depends only on the [pair](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $\mathopen{}\left(\alpha_i, \epsilon_{ij}\right)\mathclose{}$. The second observation, $Y_{i'k} = \mu+ \alpha_{i'} + \epsilon_{i'k}$, depends only on the pair $\mathopen{}\left(\alpha_{i'}, \epsilon_{i'k}\right)\mathclose{}$. Group $i$ is not group $i'$, so the two pairs have no [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) in common. All the [random effects](#def-random-effect) and [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) in the model are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the two pairs are independent too. Each observation is a function of its own pair, so the two observations are independent.

> **NOTE:**
>
> **Example 2.5 (Dyestuff preparations from different batches)**
>
> Take one preparation from batch A and one from batch B in [Example 2.1](#exm-dyestuff). According to [Proposition 2.2](#prp-re-indpt), their yields are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). If the [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\mu$, $\sigma_\alpha^2$, and $\sigma^2$ were known, the yield from batch A would tell us nothing about the yield from batch B.
>
> Two preparations from batch A are not independent. They share the [random effect](#def-random-effect) of batch A, so their yields are positively [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation).

> **NOTE:**
>
> **Definition 2.3 (Intraclass correlation)** In the [one-way random-effects model](#def-one-way-re), the **intraclass correlation** is the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $j \neq k$ in the same group [\[10\]](#ref-wikipedia_intraclass_correlation):
>
> $$\rho \stackrel{\text{def}}{=}\frac{{\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{ik}\right)\mathclose{}}}{\sqrt{{\operatorname{Var}\mathopen{}\left(Y_{ij}\right)\mathclose{}}{\operatorname{Var}\mathopen{}\left(Y_{ik}\right)\mathclose{}}}}
> \tag{2.7}$$

> **NOTE:**
>
> **Corollary 2.1 (The intraclass correlation is the random effect’s share of an observation’s variance)** In the [one-way random-effects model](#def-one-way-re), [Theorem 2.1](#thm-re-cov) implies that the [intraclass correlation](#def-icc) $\rho$ is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [random effect](#def-random-effect) divided by the variance of an [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation):
>
> $$\rho = \frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2}
> \tag{2.8}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \rho
> &\stackrel{\text{def}}{=}\frac{{\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{ik}\right)\mathclose{}}}{\sqrt{{\operatorname{Var}\mathopen{}\left(Y_{ij}\right)\mathclose{}}{\operatorname{Var}\mathopen{}\left(Y_{ik}\right)\mathclose{}}}}
> && \text{(definition of intraclass correlation)}
> \\
> &= \frac{\sigma_\alpha^2}{\sqrt{{\operatorname{Var}\mathopen{}\left(Y_{ij}\right)\mathclose{}}{\operatorname{Var}\mathopen{}\left(Y_{ik}\right)\mathclose{}}}}
> && \text{(covariance within a group)}
> \\
> &= \frac{\sigma_\alpha^2}{\sqrt{(\sigma_\alpha^2 + \sigma^2)(\sigma_\alpha^2 + \sigma^2)}}
> && \text{(variance of each observation)}
> \\
> &= \frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2}
> && \text{(square root of a square)}
> \end{aligned}
> \tag{2.9}$$
>
> The second and third steps use [Theorem 2.1](#thm-re-cov).

> **NOTE:**
>
> **Example 2.6 (Intraclass correlation for the dyestuff batches)**
>
> [Example 2.4](#exm-dyestuff-cov) supposes that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) between batches is $\sigma_\alpha^2 = 1764$ and that the variance within a batch is $\sigma^2 = 2451$. With these values, [Corollary 2.1](#cor-icc) gives the [intraclass correlation](#def-icc):
>
> $$\begin{aligned}
> \rho
> &= \frac{1764}{1764 + 2451}
> && \text{(substitute the variance components)}
> \\
> &= \frac{1764}{4215}
> && \text{(add)}
> \\
> &\approx 0.4185
> && \text{(divide)}
> \\
> &\approx 0.42
> && \text{(round to two decimal places)}
> \end{aligned}
> \tag{2.10}$$
>
> So about 42% of the variance in yield is between batches.

## 2.2 Variance components

One way to estimate the [variance components](#def-variance-components) uses the [mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares) from a [one-way analysis of variance](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) (ANOVA) table [\[1\]](#ref-rocke2021epi204).

> **NOTE:**
>
> **Definition 2.4 (Mean squares of a one-way random-effects model)**
>
> In the [one-way random-effects model](#def-one-way-re), let ${{\bar{Y}}_{i\cdot}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of group $i$, and let ${{\bar{Y}}_{\cdot\cdot}}$ denote the sample mean of all $am$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). The **[mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares) of the one-way random-effects model** are the between-group mean square $\text{MSA}$ and the within-group mean square $\operatorname{MSE}$ [\[1\]](#ref-rocke2021epi204):
>
> $$\begin{aligned}
> \text{MSA} &\stackrel{\text{def}}{=}\frac{m}{a-1}\sum_{i=1}^{a} {\mathopen{}\left({{\bar{Y}}_{i\cdot}} - {{\bar{Y}}_{\cdot\cdot}}\right)\mathclose{}}^{2}
> \\
> \operatorname{MSE}&\stackrel{\text{def}}{=}\frac{1}{a(m-1)}\sum_{i=1}^{a}\sum_{j=1}^{m} {\mathopen{}\left(Y_{ij} - {{\bar{Y}}_{i\cdot}}\right)\mathclose{}}^{2}
> \end{aligned}
> \tag{2.11}$$

> **NOTE:**
>
> **Example 2.7 (The between-batch mean square of the dyestuff yields)**
>
> In [Example 2.1](#exm-dyestuff), $\text{MSA}$ is $m = 5$ times the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the six batch [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean):
>
> Show R code
>
> ``` downlit
> dyestuff_batch_means <- with(Dyestuff, tapply(Yield, Batch, mean))
> 5 * var(dyestuff_batch_means)
> #> [1] 11271.5
> ```

> **NOTE:**
>
> **Theorem 2.2 (The expected within-group mean square is the within-group variance)** In the [one-way random-effects model](#def-one-way-re), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [within-group mean square](#def-one-way-mean-squares) is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ within a group:
>
> $${\mathbb{E}\mathopen{}\left[\operatorname{MSE}\right]\mathclose{}} = \sigma^2
> \tag{2.12}$$

> **NOTE:**
>
> *Proof*. Let $s_i^2$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in group $i$. The [within-group mean square](#def-one-way-mean-squares) is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the $a$ sample variances:
>
> $$\begin{aligned}
> \operatorname{MSE}
> &= \frac{1}{a(m-1)}\sum_{i=1}^{a}\sum_{j=1}^{m} {\mathopen{}\left(Y_{ij} - {{\bar{Y}}_{i\cdot}}\right)\mathclose{}}^{2}
> && \text{(definition)}
> \\
> &= \frac{1}{a}\sum_{i=1}^{a} \frac{1}{m-1}\sum_{j=1}^{m} {\mathopen{}\left(Y_{ij} - {{\bar{Y}}_{i\cdot}}\right)\mathclose{}}^{2}
> && \text{(move } 1/(m-1) \text{ inside)}
> \\
> &= \frac{1}{a}\sum_{i=1}^{a} s_i^2
> && \text{(sample variance)}
> \end{aligned}
> \tag{2.13}$$
>
> Within group $i$, each outcome is its [error](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\epsilon_{ij}$ plus $\mu+ \alpha_i$, which is the same for the whole group. Adding the same number to every outcome does not change their sample variance. So $s_i^2$ is also the sample variance of the $m$ errors. The errors are [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, so $s_i^2$ is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) of $\sigma^2$. Then:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\operatorname{MSE}\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\frac{1}{a}\sum_{i=1}^{a} s_i^2\right]\mathclose{}}
> && \text{(mean of the sample variances)}
> \\
> &= \frac{1}{a}\sum_{i=1}^{a} {\mathbb{E}\mathopen{}\left[s_i^2\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\
> &= \frac{1}{a}\sum_{i=1}^{a} \sigma^2
> && \text{(each } s_i^2 \text{ is unbiased)}
> \\
> &= \sigma^2
> && \text{(add } a \text{ equal terms)}
> \end{aligned}
> \tag{2.14}$$

> **NOTE:**
>
> **Example 2.8 (The within-batch mean square of the dyestuff yields)**
>
> For the dyestuff batches in [Example 2.1](#exm-dyestuff), the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the yields in each batch is:
>
> Show R code
>
> ``` downlit
> batch_variances <- with(Dyestuff, tapply(Yield, Batch, var))
> batch_variances
> #>      A      B      C      D      E      F 
> #> 3975.0 1107.5 1442.5 4720.0 2500.0  962.5
> ```
>
> Their [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is the [within-group mean square](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares):
>
> Show R code
>
> ``` downlit
> dyestuff_mse <- mean(batch_variances)
> dyestuff_mse
> #> [1] 2451.25
> ```
>
> This number [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\sigma^2$, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of yield within a batch. According to [Theorem 2.2](#thm-ems-within), the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) is [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased).

> **NOTE:**
>
> **Theorem 2.3 (The expected between-group mean square adds the group size times the between-group variance)** In the [one-way random-effects model](#def-one-way-re) with $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in each group, the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [between-group mean square](#def-one-way-mean-squares) is $m$ times the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_\alpha^2$ between groups, plus the variance $\sigma^2$ within a group:
>
> $${\mathbb{E}\mathopen{}\left[\text{MSA}\right]\mathclose{}} = m\sigma_\alpha^2 + \sigma^2
> \tag{2.15}$$

> **NOTE:**
>
> *Proof*. Averaging the model over the $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in group $i$ gives ${{\bar{Y}}_{i\cdot}} = \mu+ \alpha_i + {{\bar{\epsilon}}_{i\cdot}}$, where ${{\bar{\epsilon}}_{i\cdot}}$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the group’s [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise). The group sample means are [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid), with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left({{\bar{Y}}_{i\cdot}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\alpha_i\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\bar{\epsilon}}_{i\cdot}}\right)\mathclose{}}
> && \text{(sum of independent terms)}
> \\
> &= \sigma_\alpha^2 + {\operatorname{Var}\mathopen{}\left({{\bar{\epsilon}}_{i\cdot}}\right)\mathclose{}}
> && \text{(variance of a random effect)}
> \\
> &= \sigma_\alpha^2 + \frac{1}{m^2}\sum_{j=1}^{m} {\operatorname{Var}\mathopen{}\left(\epsilon_{ij}\right)\mathclose{}}
> && \text{(variance of a linear combination)}
> \\
> &= \sigma_\alpha^2 + \frac{1}{m^2} \cdot m \sigma^2
> && \text{(add } m \text{ equal variances)}
> \\
> &= \sigma_\alpha^2 + \frac{\sigma^2}{m}
> && \text{(cancel } m \text{)}
> \end{aligned}
> \tag{2.16}$$
>
> The [between-group mean square](#def-one-way-mean-squares) is $m$ times the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the $a$ group sample means, and a sample variance is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased), so:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MSA}\right]\mathclose{}}
> &= m \cdot {\operatorname{Var}\mathopen{}\left({{\bar{Y}}_{i\cdot}}\right)\mathclose{}}
> && \text{(sample variance is unbiased)}
> \\
> &= m\mathopen{}\left(\sigma_\alpha^2 + \frac{\sigma^2}{m}\right)\mathclose{}
> && \text{(variance of a group mean)}
> \\
> &= m\sigma_\alpha^2 + \sigma^2
> && \text{(distribute)}
> \end{aligned}
> \tag{2.17}$$

> **NOTE:**
>
> **Example 2.9 (The expected between-batch mean square of the dyestuff yields)**
>
> [Example 2.4](#exm-dyestuff-cov) supposes that the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) between batches is $\sigma_\alpha^2 = 1764$ and that the variance within a batch is $\sigma^2 = 2451$. Each batch has $m = 5$ preparations. With these values, [Theorem 2.3](#thm-ems-one-way) gives the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [between-group mean square](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MSA}\right]\mathclose{}}
> &= 5 \cdot 1764 + 2451
> && \text{(substitute)}
> \\
> &= 8820 + 2451
> && \text{(multiply)}
> \\
> &= 11271
> && \text{(add)}
> \end{aligned}
> \tag{2.18}$$

> **NOTE:**
>
> **Definition 2.5 (Method-of-moments estimators of the variance components)**
>
> In the [one-way random-effects model](#def-one-way-re) with $m$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in each group, the **method-of-moments estimators** of the [variance components](#def-variance-components) are computed from the [mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares):
>
> $$\begin{aligned}
> \hat{\sigma}^2&\stackrel{\text{def}}{=}\operatorname{MSE}
> \\
> \hat{\sigma}_\alpha^2 &\stackrel{\text{def}}{=}\frac{\text{MSA} - \operatorname{MSE}}{m}
> \end{aligned}
> \tag{2.19}$$

> **NOTE:**
>
> **Corollary 2.2 (The method-of-moments estimators of the variance components are unbiased)** In the [one-way random-effects model](#def-one-way-re), [Theorem 2.2](#thm-ems-within) and [Theorem 2.3](#thm-ems-one-way) imply that both [method-of-moments estimators](#def-mom-vc) are [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\hat{\sigma}^2\right]\mathclose{}} &= \sigma^2
> \\
> {\mathbb{E}\mathopen{}\left[\hat{\sigma}_\alpha^2\right]\mathclose{}} &= \sigma_\alpha^2
> \end{aligned}
> \tag{2.20}$$

> **NOTE:**
>
> *Proof*. For the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) within a group, the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) is $\operatorname{MSE}$, and [Theorem 2.2](#thm-ems-within) says that its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is $\sigma^2$.
>
> For the variance between groups:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\hat{\sigma}_\alpha^2\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\frac{\text{MSA} - \operatorname{MSE}}{m}\right]\mathclose{}}
> && \text{(definition of the estimator)}
> \\
> &= \frac{{\mathbb{E}\mathopen{}\left[\text{MSA}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\operatorname{MSE}\right]\mathclose{}}}{m}
> && \text{(linearity of expectation)}
> \\
> &= \frac{m\sigma_\alpha^2 + \sigma^2 - \sigma^2}{m}
> && \text{(expected mean squares)}
> \\
> &= \frac{m\sigma_\alpha^2}{m}
> && \text{(cancel } \sigma^2\text{)}
> \\
> &= \sigma_\alpha^2
> && \text{(cancel } m\text{)}
> \end{aligned}
> \tag{2.21}$$
>
> The third step uses [Theorem 2.2](#thm-ems-within) and [Theorem 2.3](#thm-ems-one-way).

> **NOTE:**
>
> **Example 2.10 (Variance components for the dyestuff batches)** [Figure 2.1](#fig-dyestuff-vc) shows the yields in [Example 2.1](#exm-dyestuff).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(Dyestuff) +
> >   ggplot2::aes(x = Batch, y = Yield) +
> >   ggplot2::geom_point(alpha = 0.6) +
> >   ggplot2::stat_summary(
> >     fun = mean, geom = "point", shape = 95, size = 12, color = "red"
> >   ) +
> >   ggplot2::labs(x = "Batch", y = "Yield (grams of standard color)")
> > ```
> >
> > [![Dot plot of dyestuff yield for six batches, with a dash at each batch's mean yield. The batch means range from about 1470 to 1600 grams. The yields within most batches are spread about as widely as the batch means.](intro-multilevel-models_files/figure-html/dyestuff-vc-plot-1.png)](intro-multilevel-models_files/figure-html/dyestuff-vc-plot-1.png "Figure 2.1: Dyestuff yields vary both between batches and within each batch. Each dot is one preparation, and each red dash is the mean yield of a batch.")
> >
> > Figure 2.1: Dyestuff yields vary both between batches and within each batch. Each dot is one preparation, and each red dash is the mean yield of a batch.
>
> The [analysis of variance](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) table gives the two [mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares):
>
> Show R code
>
> ``` downlit
> dyestuff_lm <- lm(Yield ~ Batch, data = Dyestuff)
> dyestuff_anova <- anova(dyestuff_lm)
> dyestuff_anova
> ```
>
> The [method-of-moments](#def-mom-vc) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) within a batch is the one labeled `Residuals`: $\hat{\sigma}^2= 2451.25$. The estimate of the variance between batches is:
>
> $$\begin{aligned}
> \hat{\sigma}_\alpha^2
> &= \frac{11271.5 - 2451.25}{5}
> && \text{(substitute the mean squares and } m = 5\text{)}
> \\
> &= \frac{8820.25}{5}
> && \text{(subtract)}
> \\
> &= 1764.05
> && \text{(divide)}
> \end{aligned}
> \tag{2.22}$$
>
> The `lmer()` function in the `lme4` package [\[8\]](#ref-bates2015lme4) fits the same model by [restricted maximum likelihood (REML)](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml). The term `(1 | Batch)` requests a [random effect](#def-random-effect) for each batch:
>
> Show R code
>
> ``` downlit
> dyestuff_lmer <- lmer(Yield ~ 1 + (1 | Batch), data = Dyestuff)
> converged <- is.null(dyestuff_lmer@optinfo$conv$lme4$code)
> stopifnot(converged)
> VarCorr(dyestuff_lmer) |> as.data.frame()
> ```
>
> In this balanced design with a positive moment estimate, the REML estimates match the method-of-moments estimates.

> **NOTE:**
>
> *Remark 2.1* (A method-of-moments variance estimate can be negative). The [method-of-moments](#def-mom-vc) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}_\alpha^2$ is negative whenever $\text{MSA} < \operatorname{MSE}$, but a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) cannot be negative. Likelihood-based methods such as [REML](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-reml) constrain the estimate to be nonnegative, and they also handle unbalanced designs [\[1\]](#ref-rocke2021epi204), [\[8\]](#ref-bates2015lme4).

## 2.3 Nested random effects

A model can have more than one level of [random effects](#def-random-effect). When each lower-level group belongs to exactly one higher-level group, the random effects are **nested** [\[1\]](#ref-rocke2021epi204).

> **NOTE:**
>
> **Definition 2.6 (Two-level nested random-effects model)**
>
> Suppose $a$ laboratories each analyze $b$ batches, with $r$ replicate measurements per batch. The **two-level nested random-effects model** is
>
> $$Y_{ijk} \stackrel{\text{def}}{=}\mu+ L_i + B_{ij} + \varepsilon_{ijk},
> \tag{2.23}$$
>
> where $L_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_L^2\right)\mathclose{}}$ is the effect of laboratory $i$, $B_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_B^2\right)\mathclose{}}$ is the effect of batch $j$ within laboratory $i$, $\varepsilon_{ijk} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is the [error](https://morrison-lab.github.io/sds/model-validation.html#def-noise) of measurement $k$ of that batch, and all three sets of [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) are [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

> **NOTE:**
>
> **Example 2.11 (A cooperative trial)**
>
> The `coop` data in the `MASS` package [\[11\]](#ref-venables2002modern) come from a cooperative trial in which $a = 6$ laboratories each analyzed $b = 3$ batches, a month apart, with $r = 2$ replicates per batch. We use the measurements of specimen `S1`:
>
> Show R code
>
> ``` downlit
> coop2 <- subset(MASS::coop, Spc == "S1")
> head(coop2)
> ```
>
> The [mixed model](#def-mixed-model) for these data has a [random effect](#def-random-effect) for each laboratory and for each batch within each laboratory:
>
> Show R code
>
> ``` downlit
> coop_lmer <- lmer(Conc ~ 1 + (1 | Lab) + (1 | Lab:Bat), data = coop2)
> VarCorr(coop_lmer) |> as.data.frame()
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance components](#def-variance-components) are:
>
> - $\hat{\sigma}^2\approx 0.0063$ for same-day replicates
> - $\hat{\sigma}_B^2 \approx 0.0054$ for batches a month apart
> - $\hat{\sigma}_L^2 \approx 0.0602$ for laboratories
>
> Most of the variation in the measurements comes from differences between laboratories.

> **NOTE:**
>
> **Definition 2.7 (Mean squares of a nested analysis of variance)**
>
> Take an [analysis of variance](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) with [nested effects](#def-nested-effects), in the notation of the [two-level nested random-effects model](#def-nested-re). Let ${{\bar{Y}}_{ij\cdot}}$, ${{\bar{Y}}_{i\cdot\cdot}}$, and ${{\bar{Y}}_{\cdot\cdot\cdot}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of one batch, of one laboratory, and of all the measurements. The **mean squares of the nested analysis of variance** are the [mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares) between laboratories, between the batches of a laboratory, and between the measurements of a batch [\[1\]](#ref-rocke2021epi204):
>
> $$\begin{aligned}
> \text{MS}_L &\stackrel{\text{def}}{=}\frac{br}{a-1}\sum_{i=1}^{a} {\mathopen{}\left({{\bar{Y}}_{i\cdot\cdot}} - {{\bar{Y}}_{\cdot\cdot\cdot}}\right)\mathclose{}}^{2}
> \\
> \text{MS}_B &\stackrel{\text{def}}{=}\frac{r}{a(b-1)}\sum_{i=1}^{a}\sum_{j=1}^{b} {\mathopen{}\left({{\bar{Y}}_{ij\cdot}} - {{\bar{Y}}_{i\cdot\cdot}}\right)\mathclose{}}^{2}
> \\
> \text{MS}_E &\stackrel{\text{def}}{=}\frac{1}{ab(r-1)}\sum_{i=1}^{a}\sum_{j=1}^{b}\sum_{k=1}^{r} {\mathopen{}\left(Y_{ijk} - {{\bar{Y}}_{ij\cdot}}\right)\mathclose{}}^{2}
> \end{aligned}
> \tag{2.24}$$

> **NOTE:**
>
> **Example 2.12 (Mean squares of the cooperative trial)**
>
> The [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the 18 batches and the 6 laboratories in [Example 2.11](#exm-coop) give the first two [mean squares](#def-nested-mean-squares), and the [sample variances](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) within the batches give the third:
>
> Show R code
>
> ``` downlit
> coop_batches <- coop2 |>
>   dplyr::summarize(
>     .by = c("Lab", "Bat"),
>     batch_mean = mean(Conc),
>     batch_var = var(Conc)
>   )
> coop_labs <- coop_batches |>
>   dplyr::summarize(
>     .by = "Lab",
>     lab_mean = mean(batch_mean),
>     lab_var = var(batch_mean)
>   )
> coop_ms_lab <- 3 * 2 * var(coop_labs$lab_mean)
> coop_ms_batch <- 2 * mean(coop_labs$lab_var)
> coop_ms_error <- mean(coop_batches$batch_var)
> c(laboratories = coop_ms_lab, batches = coop_ms_batch, error = coop_ms_error)
> #> laboratories      batches        error 
> #>   0.37804278   0.01703333   0.00629722
> ```
>
> The [analysis of variance](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) that R prints has the same three numbers under `Mean Sq`, where the `Lab:Bat` term is the batch-within-laboratory effect:
>
> Show R code
>
> ``` downlit
> lm(Conc ~ Lab + Lab:Bat, data = coop2) |> anova()
> ```

> **NOTE:**
>
> **Theorem 2.4 (The expected mean square between the measurements of a batch is their variance)** In the [two-level nested random-effects model](#def-nested-re), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [mean square](#def-nested-mean-squares) between the measurements of a batch is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ of the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise):
>
> $${\mathbb{E}\mathopen{}\left[\text{MS}_E\right]\mathclose{}} = \sigma^2
> \tag{2.25}$$

> **NOTE:**
>
> *Proof*. The $ab$ batches are the groups of a [one-way random-effects model](#def-one-way-re) with $r$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in each group: the part $L_i + B_{ij}$ is the same for every outcome in a batch. The proof of [Theorem 2.2](#thm-ems-within) uses only that property of the groups and the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$ of the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise), so it applies with $ab$ groups in place of $a$ and $r$ outcomes in place of $m$.

> **NOTE:**
>
> **Example 2.13 (Replicates of a batch in the cooperative trial)**
>
> In [Example 2.12](#exm-nested-mean-squares), the [mean square](#def-nested-mean-squares) between the measurements of a batch is about 0.0063. [Theorem 2.4](#thm-ems-nested-error) says that this number [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\sigma^2$ without [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias). It agrees with the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) 0.0063 in [Example 2.11](#exm-coop).

> **NOTE:**
>
> **Theorem 2.5 (The expected batch mean square adds the batch variance times the batch size)** In the [two-level nested random-effects model](#def-nested-re), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [mean square](#def-nested-mean-squares) between the batches of a laboratory is $r$ times the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_B^2$ between batches, plus the variance $\sigma^2$ of the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon_{ijk}$:
>
> $${\mathbb{E}\mathopen{}\left[\text{MS}_B\right]\mathclose{}} = r\sigma_B^2 + \sigma^2
> \tag{2.26}$$

> **NOTE:**
>
> *Proof*. Averaging the model over the $r$ measurements of a batch gives ${{\bar{Y}}_{ij\cdot}} = \mu+ L_i + B_{ij} + {{\bar{\varepsilon}}_{ij\cdot}}$. The part $\mu+ L_i$ is the same for each of the $b$ batches of laboratory $i$, so it does not change the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) $s_i^2$ of its batch [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). The other part, $B_{ij} + {{\bar{\varepsilon}}_{ij\cdot}}$, is [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) across batches, with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(B_{ij} + {{\bar{\varepsilon}}_{ij\cdot}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(B_{ij}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\bar{\varepsilon}}_{ij\cdot}}\right)\mathclose{}}
> && \text{(sum of independent terms)}
> \\
> &= \sigma_B^2 + \frac{\sigma^2}{r}
> && \text{(variance of a sample mean)}
> \end{aligned}
> \tag{2.27}$$
>
> A sample variance is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased), so ${\mathbb{E}\mathopen{}\left[s_i^2\right]\mathclose{}}$ is this variance. Then:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MS}_B\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[r \cdot\frac{1}{a}\sum_{i=1}^{a} s_i^2\right]\mathclose{}}
> && \text{(definition)}
> \\
> &= r \cdot\frac{1}{a}\sum_{i=1}^{a} {\mathbb{E}\mathopen{}\left[s_i^2\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\
> &= r \cdot{\frac{1}{a}\sum_{i=1}^{a} \mathopen{}\left(\sigma_B^2 + \frac{\sigma^2}{r}\right)\mathclose{}}
> && \text{(each } s_i^2 \text{ is unbiased)}
> \\
> &= r \mathopen{}\left(\sigma_B^2 + \frac{\sigma^2}{r}\right)\mathclose{}
> && \text{(average of equal terms)}
> \\
> &= r\sigma_B^2 + \sigma^2
> && \text{(distribute)}
> \end{aligned}
> \tag{2.28}$$

> **NOTE:**
>
> **Example 2.14 (Batches of a laboratory in the cooperative trial)**
>
> If the [variance components](#def-variance-components) equal their [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in [Example 2.11](#exm-coop), then [Theorem 2.5](#thm-ems-nested-batch) gives:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MS}_B\right]\mathclose{}}
> &= 2 \cdot 0.0054 + 0.0063
> && \text{(substitute)}
> \\
> &= 0.0108 + 0.0063
> && \text{(multiply)}
> \\
> &= 0.0171
> && \text{(add)}
> \end{aligned}
> \tag{2.29}$$
>
> The batch [mean square](#def-nested-mean-squares) in [Example 2.12](#exm-nested-mean-squares) is about 0.017, next to 0.0171 here.

> **NOTE:**
>
> **Theorem 2.6 (The expected laboratory mean square adds the measurements per laboratory times the laboratory variance)** In the [two-level nested random-effects model](#def-nested-re), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [mean square](#def-nested-mean-squares) between laboratories is $br$ times the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_L^2$ between laboratories, plus the mean of the mean square between batches:
>
> $${\mathbb{E}\mathopen{}\left[\text{MS}_L\right]\mathclose{}} = br\sigma_L^2 + r\sigma_B^2 + \sigma^2
> \tag{2.30}$$

> **NOTE:**
>
> *Proof*. Averaging the model over the $br$ measurements of laboratory $i$ gives ${{\bar{Y}}_{i\cdot\cdot}} = \mu+ L_i + {{\bar{B}}_{i\cdot}} + {{\bar{\varepsilon}}_{i\cdot\cdot}}$. These [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) are [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) across laboratories, with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left({{\bar{Y}}_{i\cdot\cdot}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(L_i\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\bar{B}}_{i\cdot}}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\bar{\varepsilon}}_{i\cdot\cdot}}\right)\mathclose{}}
> \\ &\quad \text{(sum of independent terms)}
> \\
> &= \sigma_L^2 + \frac{\sigma_B^2}{b} + \frac{\sigma^2}{br}
> \\ &\quad \text{(variances of sample means of } b \text{ and } br \text{ terms)}
> \end{aligned}
> \tag{2.31}$$
>
> The laboratory [mean square](#def-nested-mean-squares) is $br$ times the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the $a$ laboratory [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and a sample variance is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased), so:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MS}_L\right]\mathclose{}}
> &= br \cdot{\operatorname{Var}\mathopen{}\left({{\bar{Y}}_{i\cdot\cdot}}\right)\mathclose{}}
> && \text{(sample variance is unbiased)}
> \\
> &= br \mathopen{}\left(\sigma_L^2 + \frac{\sigma_B^2}{b} + \frac{\sigma^2}{br}\right)\mathclose{}
> && \text{(variance of a laboratory mean)}
> \\
> &= br\sigma_L^2 + r\sigma_B^2 + \sigma^2
> && \text{(distribute)}
> \end{aligned}
> \tag{2.32}$$

> **NOTE:**
>
> **Example 2.15 (Laboratories in the cooperative trial)**
>
> Each laboratory in [Example 2.11](#exm-coop) has $br = 6$ measurements. If the [variance components](#def-variance-components) equal their [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), then [Theorem 2.6](#thm-ems-nested-top) gives:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MS}_L\right]\mathclose{}}
> &= 6 \cdot 0.0602 + 0.0171
> && \text{(substitute)}
> \\
> &= 0.3612 + 0.0171
> && \text{(multiply)}
> \\
> &= 0.3783
> && \text{(add)}
> \end{aligned}
> \tag{2.33}$$
>
> The laboratory [mean square](#def-nested-mean-squares) in [Example 2.12](#exm-nested-mean-squares) is about 0.378, next to 0.3783 here.

> **NOTE:**
>
> **Corollary 2.3 (The laboratory and batch mean squares have equal means exactly when laboratories do not vary)** In the [two-level nested random-effects model](#def-nested-re), [Theorem 2.6](#thm-ems-nested-top) and [Theorem 2.5](#thm-ems-nested-batch) imply that the [mean squares](#def-nested-mean-squares) between laboratories and between batches have the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) exactly when the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_L^2$ between laboratories is zero:
>
> $$\mathopen{}\left({\mathbb{E}\mathopen{}\left[\text{MS}_L\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[\text{MS}_B\right]\mathclose{}}\right)\mathclose{} \iff \mathopen{}\left(\sigma_L^2 = 0\right)\mathclose{}
> \tag{2.34}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\text{MS}_L\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\text{MS}_B\right]\mathclose{}}
> &= \mathopen{}\left(br\sigma_L^2 + r\sigma_B^2 + \sigma^2\right)\mathclose{} - \mathopen{}\left(r\sigma_B^2 + \sigma^2\right)\mathclose{}
> \\ &\quad \text{(expected mean squares)}
> \\
> &= br\sigma_L^2
> \\ &\quad \text{(cancel } r\sigma_B^2 + \sigma^2 \text{)}
> \end{aligned}
> \tag{2.35}$$
>
> Both $b$ and $r$ are positive, so this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is zero exactly when $\sigma_L^2 = 0$.

> **NOTE:**
>
> **Example 2.16 (The** $F$ statistic for laboratories in the cooperative trial)
>
> In [Example 2.12](#exm-nested-mean-squares), the $F$ [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) that [`anova()`](https://rdrr.io/r/stats/anova.html) prints for `Lab` is 60. It has $\text{MS}_E$ as its [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator), which is wrong here. According to [Corollary 2.3](#cor-nested-f-denominator), the denominator is $\text{MS}_B$ [\[1\]](#ref-rocke2021epi204), so the $F$ statistic is $0.378 / 0.017 \approx 22.2$ on 5 and 12 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-f-dist).

> **NOTE:**
>
> **Theorem 2.7 (The covariance in the nested model depends on whether two measurements share a laboratory and a batch)** In the [two-level nested random-effects model](#def-nested-re), the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of two measurements is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the terms that they share:
>
> $${\operatorname{Cov}\mathopen{}\left(Y_{ijk}, Y_{i'j'k'}\right)\mathclose{}} =
> \begin{cases}
> \sigma_L^2 + \sigma_B^2 + \sigma^2 & \text{if } i' = i,\ j' = j,\ k' = k
> \\
> \sigma_L^2 + \sigma_B^2 & \text{if } i' = i,\ j' = j,\ k' \ne k
> \\
> \sigma_L^2 & \text{if } i' = i,\ j' \ne j
> \\
> 0 & \text{if } i' \ne i
> \end{cases}
> \tag{2.36}$$

> **NOTE:**
>
> *Proof*. Any two different [random effects](#def-random-effect) or [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so their [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is 0:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(Y_{ijk}, Y_{i'j'k'}\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(\mu+ L_i + B_{ij} + \varepsilon_{ijk},\ \mu+ L_{i'} + B_{i'j'} + \varepsilon_{i'j'k'}\right)\mathclose{}}
> \\ &\quad \text{(model)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(L_i + B_{ij} + \varepsilon_{ijk},\ L_{i'} + B_{i'j'} + \varepsilon_{i'j'k'}\right)\mathclose{}}
> \\ &\quad \text{(drop } \mu\text{)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(L_i, L_{i'}\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(B_{ij}, B_{i'j'}\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(\varepsilon_{ijk}, \varepsilon_{i'j'k'}\right)\mathclose{}}
> \\ &\quad \text{(cross terms are 0)}
> \end{aligned}
> \tag{2.37}$$
>
> Each of these three covariances is a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) if its two terms are the same [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), and 0 otherwise:
>
> - ${\operatorname{Cov}\mathopen{}\left(L_i, L_{i'}\right)\mathclose{}}$ is $\sigma_L^2$ if $i' = i$, and 0 otherwise;
> - ${\operatorname{Cov}\mathopen{}\left(B_{ij}, B_{i'j'}\right)\mathclose{}}$ is $\sigma_B^2$ if $i' = i$ and $j' = j$, and 0 otherwise;
> - ${\operatorname{Cov}\mathopen{}\left(\varepsilon_{ijk}, \varepsilon_{i'j'k'}\right)\mathclose{}}$ is $\sigma^2$ if the two measurements are the same one, and 0 otherwise.
>
> Adding the three covariances in each case of [Equation 2.36](#eq-nested-re-cov):
>
> - **Same measurement:** all three are variances, which gives $\sigma_L^2 + \sigma_B^2 + \sigma^2$.
> - **Same batch, different measurements:** the error covariance is 0, which leaves $\sigma_L^2 + \sigma_B^2$.
> - **Same laboratory, different batches:** only the laboratory covariance is a variance, which leaves $\sigma_L^2$.
> - **Different laboratories:** all three are 0.

> **NOTE:**
>
> **Example 2.17 (Correlations in the cooperative trial)**
>
> The first case of [Theorem 2.7](#thm-nested-re-cov) is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of one measurement, which is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the three [variance components](#def-variance-components). With the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from [Example 2.11](#exm-coop), this sum is:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y_{ijk}\right)\mathclose{}}
> &= \sigma_L^2 + \sigma_B^2 + \sigma^2
> && \text{(first case)}
> \\
> &\approx 0.0602 + 0.0054 + 0.0063
> && \text{(substitute)}
> \\
> &= 0.0719
> && \text{(add)}
> \end{aligned}
> \tag{2.38}$$
>
> Dividing each [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) by this variance gives the [correlations](https://morrison-lab.github.io/pds/covariance.html#def-correlation):
>
> - two replicates of the same batch: $0.0656 / 0.0719 \approx 0.912$;
> - two batches from the same laboratory: $0.0602 / 0.0719 \approx 0.837$;
> - measurements from different laboratories: $0$.
>
> Measurements from the same laboratory are highly correlated even when they come from batches analyzed a month apart.

Testing whether a variance component is zero is harder than testing a [fixed effect](#def-fixed-effect), because a value such as $\sigma_L^2 = 0$ lies on the boundary of the [parameter space](https://morrison-lab.github.io/sds/bayesian-inference.html#def-parameter-space): a variance cannot be negative, so the usual large-sample distribution of the [likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) does not apply [\[1\]](#ref-rocke2021epi204).

## 2.4 Crossed random effects

> **NOTE:**
>
> **Definition 2.8 (Two-way crossed random-effects model)**
>
> Suppose that each of $b$ penicillin solutions is measured once on each of $a$ plates. Let $Y_{ij}$ be the measurement of solution $j$ on plate $i$. The **two-way [crossed random-effects](#def-crossed-effects) model** is [\[12\]](#ref-wiktionary_two-way), [\[13\]](#ref-wiktionary_crossed), [\[14\]](#ref-wiktionary_model):
>
> $$Y_{ij} \stackrel{\text{def}}{=}\mu+ P_i + S_j + \epsilon_{ij}
> \tag{2.39}$$
>
> where:
>
> - $P_i \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_P^2\right)\mathclose{}}$ is the [random effect](#def-random-effect) of plate $i$;
> - $S_j \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_S^2\right)\mathclose{}}$ is the random effect of solution $j$;
> - $\epsilon_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is the measurement [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean);
> - all three sets of [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) are [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

> **NOTE:**
>
> **Example 2.18 (Variance components of the penicillin assay)** We fit the [crossed model](#def-crossed-re) to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [Example 1.7](#exm-crossed-effects). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the diameter, in millimeters, of the zone around the penicillin where the bacteria did not grow:
>
> Show R code
>
> ``` downlit
> penicillin_lmer <- lmer(
>   diameter ~ 1 + (1 | plate) + (1 | sample),
>   data = Penicillin
> )
> stopifnot(is.null(penicillin_lmer@optinfo$conv$lme4$code))
> penicillin_vc <- as.data.frame(VarCorr(penicillin_lmer))
> penicillin_var <- setNames(penicillin_vc$vcov, penicillin_vc$grp)
> round(penicillin_var, 3)
> #>    plate   sample Residual 
> #>    0.717    3.731    0.302
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) between solutions, 3.731, is 5.2 times the estimated variance between plates, 0.717. [Figure 2.2](#fig-crossed-re) shows both kinds of variation.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(Penicillin) +
> >   ggplot2::aes(
> >     x = plate, y = diameter,
> >     color = sample, linetype = sample, group = sample
> >   ) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(
> >     x = "Plate", y = "Zone diameter (mm)",
> >     color = "Solution", linetype = "Solution"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Line graph of zone diameter against plate, with one line for each of six penicillin solutions. The lines rise and fall together from plate to plate. They stay in nearly the same order, with the highest about 5 millimeters above the lowest.](intro-multilevel-models_files/figure-html/crossed-re-plot-1.png)](intro-multilevel-models_files/figure-html/crossed-re-plot-1.png "Figure 2.2: The diameters differ between solutions more than between plates.  Each line is one penicillin solution.")
> >
> > Figure 2.2: The diameters differ between solutions more than between plates. Each line is one penicillin solution.

> **NOTE:**
>
> **Exercise 2.1 (Two solutions on the same plate)** In the [crossed model](#def-crossed-re) for the penicillin assay, let $Y_{11}$ and $Y_{12}$ be the measurements of solutions 1 and 2 on plate 1.
>
> Find the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of $Y_{11}$ and $Y_{12}$.

> **NOTE:**
>
> *Solution 2.1* (Two solutions on the same plate). $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(Y_{11}, Y_{12}\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(\mu+ P_1 + S_1 + \epsilon_{11},\ \mu+ P_1 + S_2 + \epsilon_{12}\right)\mathclose{}}
> && \text{(model)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(P_1 + S_1 + \epsilon_{11},\ P_1 + S_2 + \epsilon_{12}\right)\mathclose{}}
> && \text{(drop } \mu\text{)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(P_1, P_1\right)\mathclose{}}
> && \text{(other pairs independent)}
> \\
> &= \sigma_P^2
> && \text{(variance of } P_1 \text{)}
> \end{aligned}
> \tag{2.40}$$
>
> The two measurements share only the plate effect, so their [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the plate effect.

> **NOTE:**
>
> **Theorem 2.8 (The covariance in the crossed model depends on which effects two measurements share)** In the [two-way crossed random-effects model](#def-crossed-re), the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of two measurements is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the terms that they share:
>
> $${\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{i'j'}\right)\mathclose{}} =
> \begin{cases}
> \sigma_P^2 + \sigma_S^2 + \sigma^2 & \text{if } i' = i,\ j' = j
> \\
> \sigma_P^2 & \text{if } i' = i,\ j' \ne j
> \\
> \sigma_S^2 & \text{if } i' \ne i,\ j' = j
> \\
> 0 & \text{if } i' \ne i,\ j' \ne j
> \end{cases}
> \tag{2.41}$$

> **NOTE:**
>
> *Proof*. Any two different [random effects](#def-random-effect) or [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so their [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is 0:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(Y_{ij}, Y_{i'j'}\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(\mu+ P_i + S_j + \epsilon_{ij},\ \mu+ P_{i'} + S_{j'} + \epsilon_{i'j'}\right)\mathclose{}}
> && \text{(model)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(P_i + S_j + \epsilon_{ij},\ P_{i'} + S_{j'} + \epsilon_{i'j'}\right)\mathclose{}}
> && \text{(drop } \mu\text{)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(P_i, P_{i'}\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(S_j, S_{j'}\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(\epsilon_{ij}, \epsilon_{i'j'}\right)\mathclose{}}
> && \text{(cross terms are 0)}
> \end{aligned}
> \tag{2.42}$$
>
> Each of these three covariances is a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) if its two terms are the same [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), and 0 otherwise:
>
> - ${\operatorname{Cov}\mathopen{}\left(P_i, P_{i'}\right)\mathclose{}}$ is $\sigma_P^2$ if $i' = i$, and 0 otherwise;
> - ${\operatorname{Cov}\mathopen{}\left(S_j, S_{j'}\right)\mathclose{}}$ is $\sigma_S^2$ if $j' = j$, and 0 otherwise;
> - ${\operatorname{Cov}\mathopen{}\left(\epsilon_{ij}, \epsilon_{i'j'}\right)\mathclose{}}$ is $\sigma^2$ if $i' = i$ and $j' = j$, and 0 otherwise.
>
> Adding the three covariances in each case gives [Equation 2.41](#eq-crossed-re-cov).

> **NOTE:**
>
> **Example 2.19 (Correlations in the penicillin assay)**
>
> By [Theorem 2.8](#thm-crossed-re-cov), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of one measurement is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the three [variance components](#def-variance-components). With the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from [Example 2.18](#exm-crossed-re), this sum is:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y_{ij}\right)\mathclose{}}
> &= \sigma_P^2 + \sigma_S^2 + \sigma^2
> && \text{(first case)}
> \\
> &\approx 0.717 + 3.731 + 0.302
> && \text{(substitute)}
> \\
> &= 4.75
> && \text{(add)}
> \end{aligned}
> \tag{2.43}$$
>
> Dividing each covariance by this variance gives the correlations:
>
> - two solutions on the same plate: $0.717 / 4.75 \approx 0.15$;
> - the same solution on two plates: $3.731 / 4.75 \approx 0.79$;
> - different solutions on different plates: $0$.

# 3 Multilevel models: complete, no, and partial pooling

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Multilevel Models*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-27.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture16MultilevelModels.pdf)) covers complete, no, and [partial pooling](#thm-partial-pooling) of the Minnesota radon data, random intercepts and slopes with `lmer()`, and shrinkage [\[1\]](#ref-rocke2021epi204).

> **TIP:**
>
> Richard McElreath’s [*Multilevel Models*](https://www.youtube.com/watch?v=jh3RltVrQ-Q) (Statistical Rethinking 2026, Lecture B01) introduces multilevel models and [partial pooling](#def-partial-pooling). The lecture fits these models using [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm). The same model structures can also be fit by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), as this chapter does with `lmer()` [\[15\]](#ref-mcelreath2026rethinking).

A [multilevel model](https://morrison-lab.github.io/sds/bayesian-inference.html#def-hierarchical-model) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) whose coefficients are allowed to vary by group, with the group-level coefficients themselves given a model [\[16, Ch. 12\]](#ref-gelman2006data). The [random-effects](#def-random-effect) models in [Definition 2.1](#def-one-way-re) and [Definition 2.6](#def-nested-re) are the simplest multilevel models.

> **NOTE:**
>
> **Example 3.1 (Radon in Minnesota homes)** Gelman and Hill [\[16, Ch. 12\]](#ref-gelman2006data) analyze measurements of indoor radon, a radioactive gas that can cause lung cancer, from 919 houses in 85 Minnesota counties. We use the copy of these data distributed with the `rstanarm` R package [\[17\]](#ref-goodrich2024rstanarm):
>
> - `log_radon`: [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the radon measurement in the house;
> - `floor`: `0` if the measurement was taken in the basement, `1` if on the first floor;
> - `county`: the county the house is in;
> - `log_uranium`: natural log of the county-level soil uranium measurement.
>
> Show R code
>
> ``` downlit
> load(here::here("inst/extdata/radon.rda"))
> radon_n <- table(radon$county)
> summary(as.vector(radon_n))
> #>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
> #>     1.0     3.0     5.0    10.8    10.0   116.0
> ```
>
> The number of houses per county varies from 1 to 116.

> **NOTE:**
>
> **Example 3.2 (A multilevel model for county radon levels)**
>
> Let $Y_{ij}$ be the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level in house $i$ of county $j$, in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [Example 3.1](#exm-radon-data). A [multilevel model](https://morrison-lab.github.io/sds/bayesian-inference.html#def-hierarchical-model) has one equation for each level of the data:
>
> $$\begin{aligned}
> Y_{ij} &= \mu_j + \epsilon_{ij}, & \epsilon_{ij} &\ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}} && \text{(houses)}
> \\
> \mu_j &= \mu+ \alpha_j, & \alpha_j &\ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}} && \text{(counties)}
> \end{aligned}
> \tag{3.1}$$
>
> The second equation gives the county [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu_j$ a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), which is what makes this model multilevel. Without the second equation, the 85 county means would be 85 unrelated parameters.

Substituting the second line of [Equation 3.1](#eq-multilevel-radon) into the first gives the [one-way random-effects model](#def-one-way-re), with the indices swapped and with group sizes that can differ. Here $j$ is the group (the county) and $i$ is the [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) (the house), in the opposite order from [Definition 2.1](#def-one-way-re). County $j$ has ${n_{j}}$ houses, instead of the same number $m$ in every group.

Let $\mu_j \stackrel{\text{def}}{=}\mu+ \alpha_j$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the true mean [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level in county $j$. There are three ways to estimate it [\[16, Ch. 12\]](#ref-gelman2006data): [complete pooling](#def-complete-pooling), [no pooling](#def-no-pooling), and [partial pooling](#def-partial-pooling).

> **NOTE:**
>
> **Definition 3.1 (Complete pooling)** Suppose that there are $G$ groups, that group $j$ has $n_j$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_{1j}, \ldots, y_{n_j j}$, and that all the groups together have $n$. **Complete pooling** [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) every group’s mean by the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of all $n$ outcomes [\[18\]](#ref-wiktionary_complete), [\[19\]](#ref-wiktionary_pooling):
>
> $$\hat{\mu}_j^{\text{complete}} \stackrel{\text{def}}{=}\frac{1}{n} \sum_{j=1}^{G} \sum_{i=1}^{n_j} y_{ij}
> \tag{3.2}$$

> **NOTE:**
>
> **Example 3.3 (Complete pooling of the county radon levels)** [Complete pooling](#def-complete-pooling) [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) all 919 houses in [Example 3.1](#exm-radon-data):
>
> Show R code
>
> ``` downlit
> radon_complete <- mean(radon$log_radon)
> radon_complete
> #> [1] 1.26478
> ```
>
> Every county gets this [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), 1.265. Hennepin County gets it with 105 houses, and so does Aitkin County with 4.
>
> [Figure 3.1](#fig-complete-pooling) shows this estimate with the measurements.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(radon) +
> >   ggplot2::aes(x = log_radon) +
> >   ggplot2::geom_density(fill = "gray80") +
> >   ggplot2::geom_vline(xintercept = radon_complete, linewidth = 0.9) +
> >   ggplot2::labs(x = "Log radon level", y = "Density")
> > ```
> >
> > [![Density curve of log radon for all houses, with one peak near 1.3. A vertical line marks the average, close to the peak.](intro-multilevel-models_files/figure-html/radon-complete-pooling-plot-1.png)](intro-multilevel-models_files/figure-html/radon-complete-pooling-plot-1.png "Figure 3.1: Complete pooling treats all the houses as one group. The vertical line is the average of all the measurements, which is the estimate for every county.")
> >
> > Figure 3.1: [Complete pooling](#def-complete-pooling) treats all the houses as one group. The vertical line is the average of all the measurements, which is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for every county.

> **NOTE:**
>
> **Definition 3.2 (No pooling)** Suppose that group $j$ has $n_j$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_{1j}, \ldots, y_{n_j j}$. **No pooling** [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each group’s mean by the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) $\bar{y}_j$ of that group’s own outcomes [\[19\]](#ref-wiktionary_pooling), [\[20\]](#ref-wiktionary_no):
>
> $$\hat{\mu}_j^{\text{none}} \stackrel{\text{def}}{=}\bar{y}_j
> \tag{3.3}$$

> **NOTE:**
>
> **Example 3.4 (No pooling of the county radon levels)** [No pooling](#def-no-pooling) [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) the houses of each county in [Example 3.1](#exm-radon-data) separately. The three counties with the largest [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are:
>
> Show R code
>
> ``` downlit
> radon_ybar <- c(tapply(radon$log_radon, radon$county, mean))
> radon_top <- order(radon_ybar, decreasing = TRUE)[1:3]
> data.frame(
>   county = names(radon_ybar)[radon_top],
>   houses = as.vector(radon_n)[radon_top],
>   no_pooling = round(unname(radon_ybar[radon_top]), 3)
> )
> ```
>
> All three have very few houses. An average of so few [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) varies a lot from [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) to sample, so these large estimates may be due to chance. [Figure 3.2](#fig-no-pooling) shows the estimates of all the counties.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > radon_counties <- data.frame(
> >   houses = as.vector(radon_n),
> >   no_pooling = radon_ybar
> > )
> > ggplot2::ggplot(radon_counties) +
> >   ggplot2::aes(x = houses, y = no_pooling) +
> >   ggplot2::geom_point(color = "#D55E00") +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = "Houses sampled in the county (log scale)",
> >     y = "No-pooling estimate\n(average log radon level)"
> >   )
> > ```
> >
> > [![Scatterplot of each county's average log radon against its number of houses. The averages of counties with few houses range widely, from about 0.4 to 2.6. The averages of the counties with the most houses are close together.](intro-multilevel-models_files/figure-html/radon-no-pooling-plot-1.png)](intro-multilevel-models_files/figure-html/radon-no-pooling-plot-1.png "Figure 3.2: No-pooling estimates vary the most among counties with few houses. Each dot is one county.")
> >
> > Figure 3.2: [No-pooling](#def-no-pooling) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) vary the most among counties with few houses. Each dot is one county.

> **NOTE:**
>
> **Definition 3.3 (Partial pooling)** Suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of all the groups follow a [random-intercept model](#def-one-way-re), in which group $j$ has mean $\mu_j \stackrel{\text{def}}{=}\mu+ \alpha_j$ ([Definition 2.1](#def-one-way-re)). **Partial pooling** [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each group’s mean by its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), given all the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[19\]](#ref-wiktionary_pooling), [\[21\]](#ref-wiktionary_partial):
>
> $$\hat{\mu}_j^{\text{partial}} \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[\mu+ \alpha_j \mid\text{data}\right]\mathclose{}}}
> \tag{3.4}$$

> **NOTE:**
>
> **Example 3.5 (Three estimates for three counties)** We fit the [random-intercept model](#def-one-way-re) to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [Example 3.1](#exm-radon-data), then compare its county [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with [complete pooling](#def-complete-pooling) and [no pooling](#def-no-pooling):
>
> Show R code
>
> ``` downlit
> radon_lmer0 <- lmer(log_radon ~ 1 + (1 | county), data = radon)
> stopifnot(is.null(radon_lmer0@optinfo$conv$lme4$code))
> radon_partial <- coef(radon_lmer0)$county[, 1]
> names(radon_partial) <- levels(radon$county)
>
> radon_three <- c("LACQUIPARLE", "AITKIN", "HENNEPIN")
> data.frame(
>   county = radon_three,
>   houses = as.vector(radon_n[radon_three]),
>   complete = round(radon_complete, 3),
>   none = round(unname(radon_ybar[radon_three]), 3),
>   partial = round(unname(radon_partial[radon_three]), 3)
> )
> ```
>
> In each county, the [partial-pooling](#def-partial-pooling) estimate is between the no-pooling estimate and the model’s estimate of the overall mean $\mu$, which is 1.35. In Hennepin County, which has the most houses of the three, partial pooling barely changes the no-pooling estimate. In Lac Qui Parle County, which has the fewest, it changes the estimate the most. [Figure 3.3](#fig-partial-pooling) shows the three estimates, each with a 95% [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) of 1.96 [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) on each side. For complete pooling and no pooling, that standard deviation is the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the estimate. For partial pooling, it is the standard deviation of $\mu_j$ given the data, the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of its [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance). With $s$ the [standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) of all $n$ measurements, and $\hat{\sigma}^2$ and $\hat{\sigma}_\alpha^2$ the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) within and between counties in the [random-intercept model](#def-one-way-re), these standard deviations are:
>
> - complete pooling: $s / \sqrt{n}$;
> - no pooling: $\hat{\sigma}/ \sqrt{n_j}$, with the same $\hat{\sigma}$ for every county;
> - partial pooling: $1 / \sqrt{n_j / \hat{\sigma}^2+ 1 / \hat{\sigma}_\alpha^2}$, the value that `lme4` reports. We derive it later in this section.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > radon_sigma <- sigma(radon_lmer0)
> > radon_sigma_county <- attr(VarCorr(radon_lmer0)$county, "stddev")[[1]]
> > radon_n_three <- as.vector(radon_n[radon_three])
> > radon_three_long <- data.frame(
> >   county = rep(radon_three, times = 3),
> >   method = rep(
> >     c("Complete pooling", "No pooling", "Partial pooling"),
> >     each = 3
> >   ),
> >   log_radon = c(
> >     rep(radon_complete, 3),
> >     radon_ybar[radon_three],
> >     radon_partial[radon_three]
> >   ),
> >   se = c(
> >     rep(sd(radon$log_radon) / sqrt(nrow(radon)), 3),
> >     radon_sigma / sqrt(radon_n_three),
> >     1 / sqrt(radon_n_three / radon_sigma^2 + 1 / radon_sigma_county^2)
> >   )
> > )
> > # lme4 reports the same conditional standard deviations:
> > radon_cond_sd <- as.data.frame(ranef(radon_lmer0, condVar = TRUE))
> > stopifnot(all.equal(
> >   radon_three_long$se[7:9],
> >   radon_cond_sd$condsd[match(radon_three, radon_cond_sd$grp)],
> >   tolerance = 1e-6
> > ))
> > ggplot2::ggplot(radon_three_long) +
> >   ggplot2::aes(x = log_radon, y = county, color = method, shape = method) +
> >   ggplot2::geom_pointrange(
> >     ggplot2::aes(
> >       xmin = log_radon - 1.96 * se, xmax = log_radon + 1.96 * se
> >     ),
> >     position = ggplot2::position_dodge(width = 0.5)
> >   ) +
> >   ggplot2::scale_color_manual(
> >     name = NULL,
> >     values = c("black", "#D55E00", "#0072B2")
> >   ) +
> >   ggplot2::scale_shape_manual(name = NULL, values = c(4, 1, 19)) +
> >   ggplot2::labs(x = "Estimated mean log radon level", y = NULL) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Estimated mean log radon, with interval lines, for each of three counties. In Lac Qui Parle, the no-pooling estimate is far to the right with the longest line, and the partial-pooling estimate lies between it and the complete-pooling estimate, with a line half as long. In Aitkin, the no-pooling estimate is to the left with a long line, and the partial-pooling estimate is again in between. In Hennepin, the no-pooling and partial-pooling estimates and lines nearly coincide, and the lines are short. The complete-pooling line is short and the same in every county.](intro-multilevel-models_files/figure-html/radon-three-estimates-plot-1.png)](intro-multilevel-models_files/figure-html/radon-three-estimates-plot-1.png "Figure 3.3: Partial pooling moves the estimate of a county with few houses much more than the estimate of a county with many houses. Each symbol is an estimate, and the line through it is its 95% interval.")
> >
> > Figure 3.3: [Partial pooling](#def-partial-pooling) moves the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of a county with few houses much more than the estimate of a county with many houses. Each symbol is an estimate, and the line through it is its 95% [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).
>
> The no-pooling interval is the widest in every county, because its estimate uses only that county’s houses. The complete-pooling interval is the narrowest, but it treats all the houses as [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and assumes that every county has the same mean. If the counties differ, it is too narrow even for the overall mean, and it does not describe any one county’s mean. The partial-pooling interval treats $\hat{\mu}$, $\hat{\sigma}^2$, and $\hat{\sigma}_\alpha^2$ as known, so it leaves out the uncertainty from [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) them.

> **NOTE:**
>
> **Theorem 3.1 (The partial-pooling estimate of a group mean is a weighted average)** In the [random-intercept model](#def-one-way-re) with known overall [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ and known [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_\alpha^2 > 0$ and $\sigma^2> 0$, let ${{\bar{y}}_{j}}$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the ${n_{j}}$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in group $j$. Let $w_j$ be the [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) of that sample mean around the group’s mean, divided by the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of that precision and the precision of the group [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) around $\mu$:
>
> $$w_j \stackrel{\text{def}}{=}\frac{{n_{j}} / \sigma^2}{{n_{j}} / \sigma^2+ 1 / \sigma_\alpha^2}
> \tag{3.5}$$
>
> Then the [partial-pooling](#def-partial-pooling) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mu}_j$ of the mean of group $j$ is a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the group’s sample mean and the overall mean, with weights $w_j$ and $1 - w_j$ [\[16, Ch. 12\]](#ref-gelman2006data):
>
> $$\begin{aligned}
> \hat{\mu}_j
> &\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[\mu+ \alpha_j \mid\text{data}\right]\mathclose{}}}
> \\
> &= w_j {{\bar{y}}_{j}} + (1 - w_j)\mu
> \end{aligned}
> \tag{3.6}$$

> **NOTE:**
>
> *Proof*. In the [random-intercept model](#def-one-way-re), different groups are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), and the parameters are known. Only the ${n_{j}}$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of group $j$, $y_{1j}, \ldots, y_{{n_{j}} j}$, depend on its mean $\mu_j$. Given $\mu_j$, those outcomes are independent with [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) ${\operatorname{N}\mathopen{}\left(\mu_j, \sigma^2\right)\mathclose{}}$, and $\mu_j$ itself has distribution ${\operatorname{N}\mathopen{}\left(\mu, \sigma_\alpha^2\right)\mathclose{}}$.
>
> Let $a \stackrel{\text{def}}{=}{n_{j}} / \sigma^2$ and $b \stackrel{\text{def}}{=}1 / \sigma_\alpha^2$ be the two [precisions](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision), and let $k_1, k_2, k_3$ be terms that do not depend on $\mu_j$. By [Bayes’ theorem](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes), the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [conditional density](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of $\mu_j$ is:
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{{{\mathbb{p}\mathopen{}\left(\mu_j \mid\text{data}\right)\mathclose{}}}\right\}\mathclose{}}
> \\
> &= k_1 - \frac{1}{2\sigma^2}\sum_{i=1}^{{n_{j}}}{\mathopen{}\left(y_{ij} - \mu_j\right)\mathclose{}}^2
> - \frac{b}{2}{\mathopen{}\left(\mu_j - \mu\right)\mathclose{}}^2
> \\
> &\quad \text{(logarithms of the Gaussian densities)}
> \\
> &= k_1 - \frac{1}{2\sigma^2}{\sum_{i=1}^{{n_{j}}} \mathopen{}\left(y_{ij}^2 - 2 y_{ij}\mu_j + \mu_j^2\right)\mathclose{}}
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu+ \mu^2\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(expand each square)}
> \\
> &= k_1 - \frac{1}{2\sigma^2}\mathopen{}\left(\sum_{i=1}^{{n_{j}}}y_{ij}^2 - 2\mu_j\sum_{i=1}^{{n_{j}}}y_{ij} + {n_{j}}\mu_j^2\right)\mathclose{}
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu+ \mu^2\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(sum each term)}
> \\
> &= k_2 - \frac{1}{2\sigma^2}\mathopen{}\left({n_{j}}\mu_j^2 - 2\mu_j\sum_{i=1}^{{n_{j}}}y_{ij}\right)\mathclose{}
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(move the terms without $\mu_j$ into $k_2$)}
> \\
> &= k_2 - \frac{1}{2\sigma^2}\mathopen{}\left({n_{j}}\mu_j^2 - 2\mu_j{n_{j}}{{\bar{y}}_{j}}\right)\mathclose{}
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(definition of the sample mean)}
> \\
> &= k_2 - \frac{{n_{j}}}{2\sigma^2}\mathopen{}\left(\mu_j^2 - 2{{\bar{y}}_{j}}\mu_j\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(factor out ${n_{j}}$)}
> \\
> &= k_2 - \frac{a}{2}\mathopen{}\left(\mu_j^2 - 2{{\bar{y}}_{j}}\mu_j\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> - \frac{b}{2}\mathopen{}\left(\mu_j^2 - 2\mu_j\mu\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> \\
> &\quad \text{(definition of $a$)}
> \\
> &= k_2 - \frac{1}{2}\mathopen{}\left(a\mu_j^2 - 2a{{\bar{y}}_{j}}\mu_j\right)\mathclose{}
> - \frac{1}{2}\mathopen{}\left(b\mu_j^2 - 2b\mu\mu_j\right)\mathclose{}
> \\
> &\quad \text{(distribute $a$ and $b$)}
> \\
> &= k_2 - \frac{1}{2}\mathopen{}\left((a + b)\mu_j^2 - 2(a{{\bar{y}}_{j}} + b\mu)\mu_j\right)\mathclose{}
> \\
> &\quad \text{(collect the powers of $\mu_j$)}
> \end{aligned}
> \tag{3.7}$$
>
> Let $m \stackrel{\text{def}}{=}\frac{a{{\bar{y}}_{j}} + b\mu}{a + b}$. [Completing the square](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-completing-the-square) in $\mu_j$:
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{{{\mathbb{p}\mathopen{}\left(\mu_j \mid\text{data}\right)\mathclose{}}}\right\}\mathclose{}}
> \\
> &= k_2 - \frac{a + b}{2}\mathopen{}\left(\mu_j^2 - 2 m \mu_j\right)\mathclose{} % <!-- check-macro-expansions: allow: the square is inside the parentheses -->
> && \text{(factor out $a + b$)}
> \\
> &= k_2 - \frac{a + b}{2}\mathopen{}\left({\mathopen{}\left(\mu_j - m\right)\mathclose{}}^2 - m^2\right)\mathclose{}
> && \text{(complete the square)}
> \\
> &= k_3 - \frac{a + b}{2}{\mathopen{}\left(\mu_j - m\right)\mathclose{}}^2
> && \text{(move the $m^2$ term into $k_3$)}
> \end{aligned}
> \tag{3.8}$$
>
> This function of $\mu_j$ is the logarithm of a [normal density](https://morrison-lab.github.io/pds/random-variables.html#thm-normal-density) with mean $m$, so $m$ is the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $\mu_j$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[\mu_j \mid\text{data}\right]\mathclose{}}}
> &= \frac{a{{\bar{y}}_{j}} + b\mu}{a + b}
> && \text{(definition of $m$)}
> \\
> &= \frac{a}{a + b}{{\bar{y}}_{j}} + \frac{b}{a + b}\mu
> && \text{(split the fraction)}
> \\
> &= w_j{{\bar{y}}_{j}} + \frac{b}{a + b}\mu
> && \text{(definition of $w_j$)}
> \\
> &= w_j{{\bar{y}}_{j}} + (1 - w_j)\mu
> && \text{($w_j + \tfrac{b}{a + b} = 1$)}
> \end{aligned}
> \tag{3.9}$$
>
> In [Equation 3.8](#eq-prf-partial-pooling-square), ${\mathopen{}\left(\mu_j - m\right)\mathclose{}}^2$ is multiplied by $-(a + b) / 2$, so this normal density has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $1 / (a + b)$. The [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) of $\mu_j$ is:
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(\mu_j \mid\text{data}\right)\mathclose{}}}
> &= \frac{1}{a + b}
> && \text{(normal density)}
> \\
> &= \frac{1}{{n_{j}} / \sigma^2+ 1 / \sigma_\alpha^2}
> && \text{(definitions of $a$ and $b$)}
> \end{aligned}
> \tag{3.10}$$

> **NOTE:**
>
> **Proposition 3.1 (The partial-pooling weight is larger for a larger group)** In the setting of [Theorem 3.1](#thm-partial-pooling), let group $j$ have ${n_{j}}$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) and group $k$ have ${n_{k}}$ outcomes, where the number of outcomes ${n_{j}}$ is larger than the number of outcomes ${n_{k}}$. Then the weight $w_j$ on the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${{\bar{y}}_{j}}$ of group $j$ is larger than the weight $w_k$ on the sample mean ${{\bar{y}}_{k}}$ of group $k$:
>
> $$w_j > w_k
> \tag{3.11}$$

> **NOTE:**
>
> *Proof*. Rewrite the weight in [Equation 3.5](#eq-partial-pooling-precision-weight) so that the group size appears once:
>
> $$\begin{aligned}
> w_j
> &= \frac{{n_{j}} / \sigma^2}{{n_{j}} / \sigma^2+ 1 / \sigma_\alpha^2}
> && \text{(definition of $w_j$)}
> \\
> &= \frac{1}{1 + \frac{1 / \sigma_\alpha^2}{{n_{j}} / \sigma^2}}
> && \text{(divide top and bottom by ${n_{j}} / \sigma^2$)}
> \\
> &= \frac{1}{1 + \frac{\sigma^2}{{n_{j}}\sigma_\alpha^2}}
> && \text{(simplify the inner fraction)}
> \end{aligned}
> \tag{3.12}$$
>
> Both [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) are positive, and group $j$ is larger than group $k$. The rewritten weight in [Equation 3.12](#eq-prf-pooling-weight-size-form) therefore gives:
>
> $$\begin{aligned}
> \frac{\sigma^2}{{n_{j}}\sigma_\alpha^2}
> &< \frac{\sigma^2}{{n_{k}}\sigma_\alpha^2}
> && \text{(the larger denominator)}
> \\
> 1 + \frac{\sigma^2}{{n_{j}}\sigma_\alpha^2}
> &< 1 + \frac{\sigma^2}{{n_{k}}\sigma_\alpha^2}
> && \text{(add 1 to both sides)}
> \\
> \frac{1}{1 + \frac{\sigma^2}{{n_{j}}\sigma_\alpha^2}}
> &> \frac{1}{1 + \frac{\sigma^2}{{n_{k}}\sigma_\alpha^2}}
> && \text{(reciprocals of positive numbers)}
> \\
> w_j
> &> w_k
> && \text{(the rewritten weight of each group)}
> \end{aligned}
> \tag{3.13}$$

> **NOTE:**
>
> **Example 3.6 (Weights of three counties)**
>
> [Table 3.1](#tbl-pooling-weight-size) gives the weight in [Theorem 3.1](#thm-partial-pooling) for the three counties of [Example 3.5](#exm-partial-pooling), with the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in place of the true ones.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > radon_own <- radon_n_three / radon_sigma^2
> > radon_overall <- 1 / radon_sigma_county^2
> > radon_weights <- radon_own / (radon_own + radon_overall)
> > stopifnot(order(radon_weights) == order(radon_n_three))
> > stopifnot(radon_weights[1] < 0.5, radon_weights[3] > 0.9)
> > tibble::tibble(
> >   County = radon_three,
> >   Houses = radon_n_three,
> >   Weight = radon_weights
> > ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | County      | Houses | Weight |
> > |:------------|-------:|-------:|
> > | LACQUIPARLE |      2 |  0.232 |
> > | AITKIN      |      4 |  0.377 |
> > | HENNEPIN    |    105 |  0.941 |
> >
> > Table 3.1: [Partial-pooling](#def-partial-pooling) weight on the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of each of three counties, with the number of houses in the county.
>
> The weight is larger for a county with more houses. In Hennepin County, the [partial-pooling](#def-partial-pooling) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is close to the county’s own [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). In Lac Qui Parle County, it is closer to the overall mean.

Large groups keep estimates close to their own [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), and small groups are pulled toward the overall mean.

> **NOTE:**
>
> **Definition 3.4 (Shrinkage, shrunk estimate)**
>
> A group’s [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is **shrunk** when a method moves it from the group’s own [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) toward a value shared by all the groups. This movement is called **shrinkage** [\[1\]](#ref-rocke2021epi204), [\[22\]](#ref-wiktionary_shrinkage).

> **NOTE:**
>
> **Example 3.7 (Shrinkage of county mean radon levels)** [Example 3.5](#exm-partial-pooling) fits the [random-intercept model](#def-one-way-re) to the radon [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The weight in [Theorem 3.1](#thm-partial-pooling) needs its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) and the sizes and [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the counties:
>
> Show R code
>
> ``` downlit
> radon_variances <- VarCorr(radon_lmer0) |> as.data.frame()
> radon_vc <- radon_variances$vcov
> radon_mean <- fixef(radon_lmer0)[[1]]
> aitkin_n <- radon_n[["AITKIN"]]
> aitkin_mean <- radon_ybar[["AITKIN"]]
> aitkin_own <- aitkin_n / radon_vc[2]
> aitkin_overall <- 1 / radon_vc[1]
> aitkin_w <- aitkin_own / (aitkin_own + aitkin_overall)
> aitkin_pp <- aitkin_w * aitkin_mean + (1 - aitkin_w) * radon_mean
> c(weight = aitkin_w, estimate = aitkin_pp)
> #>   weight estimate 
> #> 0.376531 1.110773
> ```
>
> The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are $\hat{\mu}\approx 1.35$, $\hat{\sigma}_\alpha^2 \approx 0.0886$, and $\hat{\sigma}^2\approx 0.587$. Aitkin County has ${n_{j}} = 4$ houses with [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) $\bar{y}_j \approx 0.715$. Its weight is
>
> $$\begin{aligned}
> w_j
> &= \frac{{n_{j}} / \hat{\sigma}^2}{{n_{j}} / \hat{\sigma}^2+ 1 / \hat{\sigma}_\alpha^2}
> && \text{(use the estimates in the theorem)}
> \\
> &\approx \frac{4 / 0.587}{4 / 0.587 + 1 / 0.0886}
> && \text{(substitute the numbers)}
> \\
> &\approx \frac{6.82}{6.82 + 11.29}
> && \text{(divide)}
> \\
> &\approx 0.377
> && \text{(divide)}
> \end{aligned}
> \tag{3.14}$$
>
> and its [partial-pooling](#def-partial-pooling) estimate is
>
> $$\begin{aligned}
> \hat{\mu}_j
> &= w_j \bar{y}_j + (1 - w_j) \hat{\mu}
> && \text{(the weighted average)}
> \\
> &\approx 0.377 \times 0.715 + 0.623 \times 1.35
> && \text{(substitute the numbers)}
> \\
> &\approx 1.111
> && \text{(multiply and add)}
> \end{aligned}
> \tag{3.15}$$
>
> Aitkin County’s estimate moves most of the way from its own mean toward the overall mean. The same calculation for every county reproduces the estimates that `lme4` reports, apart from rounding in the computer:
>
> Show R code
>
> ``` downlit
> radon_w <- (radon_n / radon_vc[2]) /
>   (radon_n / radon_vc[2] + 1 / radon_vc[1])
> radon_pp <- radon_w * radon_ybar + (1 - radon_w) * radon_mean
> radon_gaps <- abs(radon_pp - radon_partial)
> max(radon_gaps)
> #> [1] 2.22045e-15
> ```
>
> In contrast to Aitkin County, Hennepin County has ${n_{j}} = 105$ houses, so its weight is about 0.94 and its estimate barely moves.
>
> [Figure 3.4](#fig-radon-shrinkage) shows the estimates of every county.
>
> Show R code
>
> ``` downlit
> radon_methods <- c("No pooling", "Partial pooling")
> radon_estimates <- data.frame(
>   houses = rep(as.vector(radon_n), times = 2),
>   log_radon = c(radon_ybar, radon_partial),
>   method = rep(radon_methods, each = length(radon_ybar))
> )
> radon_lines <- data.frame(
>   log_radon = c(radon_complete, fixef(radon_lmer0)[[1]]),
>   line = c("Complete pooling", "Overall mean in the mixed model")
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(radon_estimates) +
> >   ggplot2::aes(x = houses, y = exp(log_radon)) +
> >   ggplot2::geom_hline(
> >     data = radon_lines,
> >     ggplot2::aes(yintercept = exp(log_radon), linetype = line)
> >   ) +
> >   ggplot2::geom_point(ggplot2::aes(color = method, shape = method), size = 2) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::scale_y_log10() +
> >   ggplot2::scale_color_manual(
> >     name = NULL,
> >     values = c("#D55E00", "#0072B2")
> >   ) +
> >   ggplot2::scale_shape_manual(
> >     name = NULL,
> >     values = c(1, 19)
> >   ) +
> >   ggplot2::scale_linetype_manual(name = NULL, values = c("dashed", "dotted")) +
> >   ggplot2::labs(
> >     x = "Houses sampled in the county (log scale)",
> >     y = "Geometric mean radon\n(pCi/L, log scale)"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom", legend.box = "vertical")
> > ```
> >
> > [![Scatterplot of estimated county radon level against the number of houses sampled. The no-pooling estimates of counties with few houses are widely spread. Their partial-pooling estimates lie close to the overall mean. For counties with many houses, the two estimates nearly coincide. The complete-pooling line is a little lower than the overall-mean line.](intro-multilevel-models_files/figure-html/radon-shrinkage-plot-1.png)](intro-multilevel-models_files/figure-html/radon-shrinkage-plot-1.png "Figure 3.4: Partial pooling moves the estimates of counties with few houses toward the overall mean. Each dot is one county’s estimated geometric-mean radon level, which is the exponential of its estimated mean log radon level.")
> >
> > Figure 3.4: [Partial pooling](#def-partial-pooling) moves the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of counties with few houses toward the overall mean. Each dot is one county’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) geometric-mean radon level, which is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of its estimated mean [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level.

The weight $w_j$ is not arbitrary: even without the normality assumptions, it is the best choice among [predictors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) that move ${{\bar{y}}_{j}}$ toward $\mu$ by a constant [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) of the way.

> **NOTE:**
>
> **Lemma 3.1 (The partial-pooling weight minimizes the mean squared error)** In the [random-intercept model](#def-one-way-re) with known overall [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ and known [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma_\alpha^2 > 0$ and $\sigma^2> 0$, whose [random effects](#def-random-effect) and [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) need not be [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), let ${{\bar{y}}_{j}}$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the ${n_{j}}$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in group $j$. For each constant $c$, consider the [predictor](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) of the group’s mean $\mu_j = \mu+ \alpha_j$ that moves from $\mu$ toward ${{\bar{y}}_{j}}$ by the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) $c$ of the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between them:
>
> $$\hat{\mu}_j\mathopen{}\left(c\right)\mathclose{} \stackrel{\text{def}}{=}\mu+ c {\mathopen{}\left({{\bar{y}}_{j}} - \mu\right)\mathclose{}}
> \tag{3.16}$$
>
> The [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) ${\operatorname{pMSE}\mathopen{}\left(c\right)\mathclose{}} \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[{\mathopen{}\left({\mathopen{}\left(\hat{\mu}_j\mathopen{}\left(c\right)\mathclose{} - \mu_j\right)\mathclose{}}\right)\mathclose{}}^{2}\right]\mathclose{}}$ of this predictor is smallest when $c$ is the [partial-pooling](#def-partial-pooling) weight $w_j$ in [Equation 3.5](#eq-partial-pooling-precision-weight), which also equals the variance $\sigma_\alpha^2$ of the random effects divided by its [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) with the variance $\sigma^2/ {n_{j}}$ of the group’s average error:
>
> $$w_j = \frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2/ {n_{j}}}
> \tag{3.17}$$

> **NOTE:**
>
> *Proof*. Let ${{\bar{\epsilon}}_{j}}$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [errors](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\epsilon_{1j}, \ldots, \epsilon_{{n_{j}} j}$ in group $j$. It has [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2/ {n_{j}}$, and it is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $\alpha_j$. The [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) is ${{\bar{y}}_{j}} = \mu+ \alpha_j + {{\bar{\epsilon}}_{j}}$, so the error of the [predictor](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) is:
>
> $$\begin{aligned}
> {\mathopen{}\left(\hat{\mu}_j\mathopen{}\left(c\right)\mathclose{} - \mu_j\right)\mathclose{}}
> &= {\mathopen{}\left(\mu+ c {\mathopen{}\left({{\bar{y}}_{j}} - \mu\right)\mathclose{}} - \mu_j\right)\mathclose{}}
> \\ &\quad \text{(definition of the predictor)}
> \\ &= {\mathopen{}\left(\mu+ c \mathopen{}\left(\alpha_j + {{\bar{\epsilon}}_{j}}\right)\mathclose{} - \mathopen{}\left(\mu+ \alpha_j\right)\mathclose{}\right)\mathclose{}}
> \\ &\quad \text{(substitute the sample mean and the group mean)}
> \\ &= c \mathopen{}\left(\alpha_j + {{\bar{\epsilon}}_{j}}\right)\mathclose{} - \alpha_j
> \\ &\quad \text{(cancel } \mu\text{)}
> \\ &= c \alpha_j + c {{\bar{\epsilon}}_{j}} - \alpha_j
> \\ &\quad \text{(distribute } c \text{)}
> \\ &= \mathopen{}\left(c - 1\right)\mathclose{} \alpha_j + c {{\bar{\epsilon}}_{j}} % <!-- check-macro-expansions: allow: a weight minus one, not a deviation -->
> \\ &\quad \text{(collect the } \alpha_j \text{ terms)}
> \end{aligned}
> \tag{3.18}$$
>
> Both terms have mean 0, so the [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) is the variance of this error:
>
> $$\begin{aligned}
> {\operatorname{pMSE}\mathopen{}\left(c\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\mathopen{}\left(c - 1\right)\mathclose{} \alpha_j + c {{\bar{\epsilon}}_{j}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: a weight minus one, not a deviation -->
> \\ &\quad \text{(the error has mean 0)}
> \\ &= {\operatorname{Var}\mathopen{}\left(\mathopen{}\left(c - 1\right)\mathclose{} \alpha_j\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(c {{\bar{\epsilon}}_{j}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: a weight minus one, not a deviation -->
> \\ &\quad \text{(variance of a sum of independent terms)}
> \\ &= {\mathopen{}\left(c - 1\right)\mathclose{}}^{2} {\operatorname{Var}\mathopen{}\left(\alpha_j\right)\mathclose{}} + c^2 {\operatorname{Var}\mathopen{}\left({{\bar{\epsilon}}_{j}}\right)\mathclose{}}
> \\ &\quad \text{(variance of a constant times a variable)}
> \\ &= {\mathopen{}\left(c - 1\right)\mathclose{}}^{2} \sigma_\alpha^2 + c^2 \frac{\sigma^2}{{n_{j}}}
> \\ &\quad \text{(variances of } \alpha_j \text{ and } {{\bar{\epsilon}}_{j}} \text{)}
> \end{aligned}
> \tag{3.19}$$
>
> To minimize it, we set its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) with respect to $c$ to 0:
>
> $$\begin{aligned}
> 0 &= 2 \mathopen{}\left(c - 1\right)\mathclose{} \sigma_\alpha^2 + 2 c \frac{\sigma^2}{{n_{j}}} % <!-- check-macro-expansions: allow: a weight minus one, not a deviation -->
> && \text{(differentiate)}
> \\
> 0 &= \mathopen{}\left(c - 1\right)\mathclose{} \sigma_\alpha^2 + c \frac{\sigma^2}{{n_{j}}} % <!-- check-macro-expansions: allow: a weight minus one, not a deviation -->
> && \text{(divide by 2)}
> \\
> 0 &= c \sigma_\alpha^2 - \sigma_\alpha^2 + c \frac{\sigma^2}{{n_{j}}}
> && \text{(distribute)}
> \\
> \sigma_\alpha^2 &= c \sigma_\alpha^2 + c \frac{\sigma^2}{{n_{j}}}
> && \text{(add } \sigma_\alpha^2 \text{)}
> \\
> \sigma_\alpha^2 &= c \mathopen{}\left(\sigma_\alpha^2 + \frac{\sigma^2}{{n_{j}}}\right)\mathclose{}
> && \text{(factor out } c \text{)}
> \\
> c &= \frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2/ {n_{j}}}
> && \text{(divide)}
> \end{aligned}
> \tag{3.20}$$
>
> The [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative), $2\sigma_\alpha^2 + 2\sigma^2/ {n_{j}}$, is positive for every $c$, so this value of $c$ is the only [minimizer](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum).
>
> It equals the weight $w_j$ in [Equation 3.5](#eq-partial-pooling-precision-weight):
>
> $$\begin{aligned}
> \frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2/ {n_{j}}}
> &= \frac{1}{1 + \sigma^2/ \mathopen{}\left({n_{j}} \sigma_\alpha^2\right)\mathclose{}}
> && \text{(divide top and bottom by } \sigma_\alpha^2 \text{)}
> \\
> &= \frac{{n_{j}} / \sigma^2}{{n_{j}} / \sigma^2+ 1 / \sigma_\alpha^2}
> && \text{(multiply top and bottom by } {n_{j}} / \sigma^2\text{)}
> \\
> &\stackrel{\text{def}}{=}w_j
> && \text{(definition of } w_j \text{)}
> \end{aligned}
> \tag{3.21}$$

> **NOTE:**
>
> **Example 3.8 (Mean squared errors for Aitkin County)** Use the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from [Example 3.7](#exm-radon-shrinkage) as if they were the true values. The proof of [Lemma 3.1](#lem-partial-pooling-blp) then gives the [mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) of each [predictor](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction):
>
> $$\begin{aligned}
> {\operatorname{pMSE}\mathopen{}\left(c\right)\mathclose{}}
> &= (c - 1)^2 \sigma_\alpha^2 + c^2 \frac{\sigma^2}{{n_{j}}}
> && \text{(proof of the lemma)}
> \\ &= (c - 1)^2 \cdot 0.0886 + c^2 \cdot \frac{0.587}{4}
> && \text{(substitute)}
> \end{aligned}
> \tag{3.22}$$
>
> Show R code
>
> ``` downlit
> between_var <- radon_vc[1]
> within_var <- radon_vc[2] / aitkin_n
> pooling_mse <- function(weight) {
>   (weight - 1)^2 * between_var + weight^2 * within_var
> }
> blp_weight <- between_var / (between_var + within_var)
> blp_choices <- c(complete = 0, none = 1, partial = blp_weight)
> pooling_mse(blp_choices)
> #>  complete      none   partial 
> #> 0.0886057 0.1467157 0.0552429
> ```
>
> [Table 3.2](#tbl-partial-pooling-blp) has its value for three choices of $c$, and [Figure 3.5](#fig-partial-pooling-blp) draws it for every $c$ from 0 to 1.
>
> > **NOTE:**
> >
> > | Predictor | $c$ | ${\operatorname{pMSE}\mathopen{}\left(c\right)\mathclose{}}$ |
> > |:---|:--:|:--:|
> > | [Complete pooling](#def-complete-pooling) | 0 | $0.0886$ |
> > | [No pooling](#def-no-pooling) | 1 | $0.1467$ |
> > | [Partial pooling](#def-partial-pooling) | $\frac{\sigma_\alpha^2}{\sigma_\alpha^2 + \sigma^2/ {n_{j}}} \approx 0.377$ | $0.0552$ |
> >
> > Table 3.2: [Mean squared errors](https://morrison-lab.github.io/sds/estimation.html#def-mse) of three [predictors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) of the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level in Aitkin County.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > pooling_choices <- tibble::tribble(
> >   ~method, ~weight,
> >   "Complete pooling", 0,
> >   "Partial pooling", blp_weight,
> >   "No pooling", 1
> > )
> > ggplot2::ggplot(pooling_choices) +
> >   ggplot2::aes(x = weight, y = pooling_mse(weight)) +
> >   ggplot2::geom_function(fun = pooling_mse) +
> >   ggplot2::geom_point(
> >     ggplot2::aes(color = method, shape = method), size = 3
> >   ) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Weight c", y = "Mean squared error", color = NULL, shape = NULL
> >   )
> > ```
> >
> > [![A U-shaped curve of mean squared error against the weight c. Complete pooling is the dot at c = 0, and no pooling is the dot at c = 1. Partial pooling is the dot at the bottom of the curve, near c = 0.38.](intro-multilevel-models_files/figure-html/partial-pooling-blp-plot-1.png)](intro-multilevel-models_files/figure-html/partial-pooling-blp-plot-1.png "Figure 3.5: Mean squared error of a predictor of Aitkin County’s mean log radon level, by the weight c that it gives to the county’s own sample mean.")
> >
> > Figure 3.5: [Mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) of a [predictor](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) of Aitkin County’s [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level, by the weight $c$ that it gives to the county’s own [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> The [partial-pooling](#def-partial-pooling) weight matches the $w_j \approx 0.377$ of [Example 3.7](#exm-radon-shrinkage), and its mean squared error is smaller than that of either extreme.

# 4 Adding predictors to a multilevel model

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Multilevel Models II*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-06-01.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture17MultilevelModelsII.pdf)) covers adding county-level uranium as a [group-level predictor](#def-group-level-predictor) for the radon [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), and multilevel [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with `glmer()` [\[1\]](#ref-rocke2021epi204).

> **TIP:**
>
> Richard McElreath’s [*Multilevel Model Expansion*](https://www.youtube.com/watch?v=Nv2rm1s9q6I) (Statistical Rethinking 2026, Lecture B02) continues Lecture B01’s treatment of multilevel models, again using [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm) [\[15\]](#ref-mcelreath2026rethinking).

[Covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) enter a multilevel model as [fixed effects](#def-fixed-effect), and their coefficients can also vary by group [\[16, Ch. 12\]](#ref-gelman2006data).

> **NOTE:**
>
> **Definition 4.1 (Varying-intercept model)**
>
> Let $Y_{ij}$ be the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in group $j$, and let $x_{ij}$ be the value of its [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). A **varying-intercept model** gives each group its own [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), $\beta_{0} + \alpha_j$, and gives all groups the same [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), $\beta_{1}$ [\[16, Ch. 12\]](#ref-gelman2006data):
>
> $$Y_{ij} \stackrel{\text{def}}{=}\beta_{0} + \alpha_j + \beta_{1} x_{ij} + \epsilon_{ij}
> \tag{4.1}$$
>
> where:
>
> - $\alpha_j \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}$ is the [random effect](#def-random-effect) of group $j$;
> - $\epsilon_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the random effects.

> **NOTE:**
>
> **Example 4.1 (Radon by floor, with a varying intercept term for each county)** In the radon [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [Example 3.1](#exm-radon-data), let $x_{ij}$ be 0 if house $i$ in county $j$ was measured in the basement, and 1 if it was measured on the first floor. The [varying-intercept model](#def-varying-intercept) gives:
>
> Show R code
>
> ``` downlit
> radon_lmer1 <- lmer(log_radon ~ floor + (1 | county), data = radon)
> fixef(radon_lmer1)
> #> (Intercept)       floor 
> #>    1.492393   -0.662889
> ```
>
> Show R code
>
> ``` downlit
> check_converged <- function(model) {
>   problem_code <- model@optinfo$conv$lme4$code
>   converged <- is.null(problem_code)
>   stopifnot(converged)
> }
> check_converged(radon_lmer1)
> radon_floor_slope <- fixef(radon_lmer1)[["floor"]]
> radon_floor_ratio <- exp(radon_floor_slope)
> c(slope = radon_floor_slope, ratio = radon_floor_ratio)
> #>     slope     ratio 
> #> -0.662889  0.515360
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) is $\hat{\beta}_{1} \approx -0.66$. So within a county, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) first-floor mean of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level equals the basement [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) minus 0.66. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the first-floor geometric mean to the basement geometric mean is:
>
> $${\operatorname{exp}\mathopen{}\left\{-0.66\right\}\mathclose{}} \approx 0.52
> \tag{4.2}$$
>
> [Figure 4.1](#fig-varying-intercept) shows the [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of three counties.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > floor_labels <- c("Basement", "First floor")
> > county_lines <- function(model) {
> >   county_coefs <- coef(model)$county[radon_three, ]
> >   tidyr::expand_grid(county = radon_three, floor = 0:1) |>
> >     dplyr::mutate(
> >       log_radon = county_coefs[county, "(Intercept)"] +
> >         county_coefs[county, "floor"] * floor
> >     )
> > }
> > plot_county_lines <- function(model) {
> >   county_lines(model) |>
> >     ggplot2::ggplot() +
> >     ggplot2::aes(
> >       x = floor, y = log_radon, color = county, shape = county
> >     ) +
> >     ggplot2::geom_line() +
> >     ggplot2::geom_point(size = 2.5) +
> >     ggplot2::scale_x_continuous(breaks = 0:1, labels = floor_labels) +
> >     ggplot2::labs(
> >       x = "Floor of the measurement",
> >       y = "Estimated mean log radon level",
> >       color = "County", shape = "County"
> >     )
> > }
> > plot_county_lines(radon_lmer1)
> > ```
> >
> > [![Three parallel falling lines, one for each county, from the basement to the first floor. Lac Qui Parle is highest, Hennepin is in the middle, and Aitkin is lowest.](intro-multilevel-models_files/figure-html/varying-intercept-plot-1.png)](intro-multilevel-models_files/figure-html/varying-intercept-plot-1.png "Figure 4.1: Estimated mean log radon level by floor in three counties, from the varying-intercept model. The lines start at different heights and are parallel, because every county has the same slope.")
> >
> > Figure 4.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level by floor in three counties, from the [varying-intercept model](#def-varying-intercept). The lines start at different heights and are parallel, because every county has the same [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).

> **NOTE:**
>
> **Definition 4.2 (Varying-intercept, varying-slope model)**
>
> Let $Y_{ij}$ be the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in group $j$, and let $x_{ij}$ be the value of its [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). A **varying-intercept, varying-slope model** gives each group its own [intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), $\beta_{0} + \alpha_j$, and its own [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), $\beta_{1} + \gamma_j$ [\[16, Ch. 13\]](#ref-gelman2006data):
>
> $$Y_{ij} \stackrel{\text{def}}{=}\beta_{0} + \alpha_j + \mathopen{}\left(\beta_{1} + \gamma_j\right)\mathclose{} x_{ij} + \epsilon_{ij}
> \tag{4.3}$$
>
> where:
>
> - $\mathopen{}\left(\alpha_j, \gamma_j\right)\mathclose{}$ are the [random effects](#def-random-effect) of group $j$, which have a [bivariate Gaussian distribution](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn) with [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of zero, and are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the other groups’ random effects;
> - $\epsilon_{ij} \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is the [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), independent of the random effects.

> **NOTE:**
>
> **Example 4.2 (Radon by floor, with a varying slope for each county)** The [varying-intercept, varying-slope model](#def-varying-slope) lets the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between floors in [Example 4.1](#exm-radon-floor) vary by county:
>
> Show R code
>
> ``` downlit
> radon_lmer2 <- lmer(log_radon ~ floor + (1 + floor | county), data = radon)
> VarCorr(radon_lmer2)
> #>  Groups   Name        Std.Dev. Corr  
> #>  county   (Intercept) 0.3371         
> #>           floor       0.3285   -0.37 
> #>  Residual             0.7168
> ```
>
> [Figure 4.2](#fig-varying-slope) shows the [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of the same three counties.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > check_converged(radon_lmer2)
> > plot_county_lines(radon_lmer2)
> > ```
> >
> > [![Three falling lines, one for each county, from the basement to the first floor. The lines have different slopes.](intro-multilevel-models_files/figure-html/varying-slope-plot-1.png)](intro-multilevel-models_files/figure-html/varying-slope-plot-1.png "Figure 4.2: Estimated mean log radon level by floor in three counties, from the varying-intercept, varying-slope model. The lines are not parallel, because each county has its own slope.")
> >
> > Figure 4.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) radon level by floor in three counties, from the [varying-intercept, varying-slope model](#def-varying-slope). The lines are not parallel, because each county has its own [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope).

> **NOTE:**
>
> **Example 4.3 (The radon data do not show that the floor slopes vary by county)**
>
> To compare the models in [Example 4.1](#exm-radon-floor) and [Example 4.2](#exm-varying-slope), [`anova()`](https://rdrr.io/r/stats/anova.html) refits both by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) and computes a [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt):
>
> Show R code
>
> ``` downlit
> radon_slope_lrt <- anova(radon_lmer1, radon_lmer2)
> radon_slope_lrt
> ```
>
> Show R code
>
> ``` downlit
> radon_slope_p <- radon_slope_lrt[["Pr(>Chisq)"]][[2]]
> radon_slope_df <- radon_slope_lrt[["Df"]][[2]]
> aic_rise <- diff(radon_slope_lrt$AIC)
> bic_rise <- diff(radon_slope_lrt$BIC)
> stopifnot(radon_slope_df == 2, aic_rise > 0, bic_rise > 0)
> c(p = radon_slope_p, aic_rise = aic_rise, bic_rise = bic_rise)
> #>         p  aic_rise  bic_rise 
> #>  0.263933  1.335881 10.982453
> ```
>
> The [varying-intercept, varying-slope model](#def-varying-slope) adds two [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter): the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) and their [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) with the [intercept terms](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept). The likelihood ratio test gives $p \approx 0.26$. The null value of the slope variance, zero, is on the boundary of the [parameter space](https://morrison-lab.github.io/sds/bayesian-inference.html#def-parameter-space), so this $p$-value is conservative [\[1\]](#ref-rocke2021epi204). [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) are also smaller for the [varying-intercept model](#def-varying-intercept).

> **NOTE:**
>
> **Definition 4.3 (Group-level predictor)**
>
> A **group-level predictor** is a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that has the same value, $u_j$, for every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ in group $j$ [\[16, Ch. 12\]](#ref-gelman2006data):
>
> $$x_{ij} = u_j \quad \text{for every observation } i \text{ in group } j
> \tag{4.4}$$

> **NOTE:**
>
> **Example 4.4 (A county-level predictor)** Soil uranium is measured once per county, so it is a [group-level predictor](#def-group-level-predictor). The floor of the measurement is not: it differs between houses in the same county. We add uranium to the [varying-intercept model](#def-varying-intercept) of [Example 4.1](#exm-radon-floor):
>
> Show R code
>
> ``` downlit
> radon_lmer3 <- lmer(
>   log_radon ~ floor + log_uranium + (1 | county),
>   data = radon
> )
> fixef(radon_lmer3)
> #> (Intercept)       floor log_uranium 
> #>    1.496157   -0.638778    0.697499
> ```
>
> Show R code
>
> ``` downlit
> check_converged(radon_lmer3)
> county_variance <- function(model) {
>   VarCorr(model)$county[[1]]
> }
> between_before <- county_variance(radon_lmer1)
> between_after <- county_variance(radon_lmer3)
> within_before <- sigma(radon_lmer1)^2
> within_after <- sigma(radon_lmer3)^2
> between_share <- 1 - between_after / between_before
> stopifnot(between_share > 0.5)
> c(
>   between_before = between_before, between_after = between_after,
>   within_before = within_before, within_after = within_after
> )
> #> between_before  between_after  within_before   within_after 
> #>      0.0994823      0.0218053      0.5267563      0.5306507
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) between counties, $\hat{\sigma}_\alpha^2$, falls from 0.099 without uranium to 0.022 with it. The estimated variance within counties, $\hat{\sigma}^2$, barely changes: it is 0.527 without uranium and 0.531 with it. So county uranium accounts for 78% of the variance between counties that the varying-intercept model estimated. [Figure 4.3](#fig-radon-uranium) shows why.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > county_coefs <- coef(radon_lmer1)$county
> > county_uranium <- radon |>
> >   dplyr::distinct(county, log_uranium) |>
> >   dplyr::mutate(
> >     county_name = as.character(county),
> >     intercept = county_coefs[county_name, "(Intercept)"]
> >   )
> > uranium_fit <- fixef(radon_lmer3)
> > county_uranium |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = log_uranium, y = intercept) +
> >   ggplot2::geom_point() +
> >   ggplot2::geom_abline(
> >     intercept = uranium_fit[["(Intercept)"]],
> >     slope = uranium_fit[["log_uranium"]]
> >   ) +
> >   ggplot2::labs(
> >     x = "Log soil uranium in the county",
> >     y = "Estimated county intercept"
> >   )
> > ```
> >
> > [![Scatterplot of the estimated county intercepts against log uranium, one dot per county. The dots tend to rise from left to right, scattered around a rising straight line.](intro-multilevel-models_files/figure-html/radon-uranium-plot-1.png)](intro-multilevel-models_files/figure-html/radon-uranium-plot-1.png "Figure 4.3: Estimated intercepts of the 85 counties in the varying-intercept model without uranium, against each county’s log soil uranium. The line is the estimated mean log radon level in the basement at each value of log uranium, from the model that includes uranium.")
> >
> > Figure 4.3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [intercepts](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) of the 85 counties in the [varying-intercept model](#def-varying-intercept) without uranium, against each county’s [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) soil uranium. The line is the estimated mean log radon level in the basement at each value of log uranium, from the model that includes uranium.

# 5 Multilevel logistic regression

[Random effects](#def-random-effect) can be added to any generalized linear model.

> **NOTE:**
>
> **Definition 5.1 (Generalized linear mixed model, GLMM)**
>
> A **generalized linear mixed model** (**GLMM**) is a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) with [random effects](#def-random-effect) added to its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[2, Ch. 11\]](#ref-dobson4e), [\[16, Ch. 14\]](#ref-gelman2006data), [\[23\]](#ref-wikipedia_generalized_linear_mixed_model), [\[24\]](#ref-wikipedia_glmm).

For a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary) with [random intercept terms](#def-one-way-re), the [GLMM](#def-glmm) is

$${\operatorname{log}\mathopen{}\left\{\frac{\pi_{ij}}{1 - \pi_{ij}}\right\}\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \alpha_j,
\qquad
\alpha_j \ \sim_{\operatorname{iid}}\ {\operatorname{N}\mathopen{}\left(0, \sigma_\alpha^2\right)\mathclose{}}
\tag{5.1}$$

[\[2, Ch. 11\]](#ref-dobson4e), [\[16, Ch. 14\]](#ref-gelman2006data). Each group’s [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are multiplied by ${\operatorname{exp}\mathopen{}\left\{\alpha_j\right\}\mathclose{}}$, so about 95% of groups have odds within a factor of ${\operatorname{exp}\mathopen{}\left\{\pm 2\sigma_\alpha\right\}\mathclose{}}$ of the odds for a typical group [\[1\]](#ref-rocke2021epi204).

> **NOTE:**
>
> **Example 5.1 (Contagious bovine pleuropneumonia)** The `cbpp` data in the `lme4` package [\[8\]](#ref-bates2015lme4) record the number of new cases of contagious bovine pleuropneumonia in 15 herds of zebu cattle in Ethiopia, each observed in up to four periods. The herds are a sample of all herds, so we model herd as a random effect and period as a [fixed effect](#def-fixed-effect):
>
> Show R code
>
> ``` downlit
> cbpp_glmer <- glmer(
>   cbind(incidence, size - incidence) ~ period + (1 | herd),
>   family = binomial,
>   data = cbpp
> )
> summary(cbpp_glmer)$coefficients
> #>              Estimate Std. Error  z value    Pr(>|z|)
> #> (Intercept) -1.398343   0.231214 -6.04783 1.46810e-09
> #> period2     -0.991925   0.303151 -3.27205 1.06769e-03
> #> period3     -1.128216   0.322830 -3.49477 4.74475e-04
> #> period4     -1.579745   0.422049 -3.74304 1.81808e-04
> VarCorr(cbpp_glmer)
> #>  Groups Name        Std.Dev.
> #>  herd   (Intercept) 0.6421
> ```
>
> The estimated herd [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is $\hat{\sigma}_\alpha \approx 0.642$, so about 95% of herds have odds of a new case between ${\operatorname{exp}\mathopen{}\left\{-2 \times 0.642\right\}\mathclose{}} \approx 0.28$ and ${\operatorname{exp}\mathopen{}\left\{2 \times 0.642\right\}\mathclose{}} \approx 3.6$ times those of a typical herd. Holding herd fixed, the odds of a new case in period 4 are ${\operatorname{exp}\mathopen{}\left\{-1.58\right\}\mathclose{}} \approx 0.21$ times the odds in period 1.

The fixed-effect coefficients in a GLMM are **conditional** on the random effect: they compare odds within the same group. Because the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) link is nonlinear, these coefficients are not the same as population-averaged [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) [\[2, Ch. 11\]](#ref-dobson4e).

# 6 Marginal models and generalized estimating equations

The [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a [mixed-effects](#def-mixed-model) [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) compare [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) within one group. Some questions are about the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) instead, such as how much an intervention would reduce the average [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) across all herds.

> **NOTE:**
>
> **Definition 6.1 (Marginal model, population-averaged model)** Let $Y_{ij}$ be the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ in cluster $i$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}$ be its [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), and let $g$ be a [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function). A **marginal model** (or **[population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population)-averaged model**) is a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the mean outcome averaged over the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of clusters, with no [random effects](#def-random-effect):
>
> $$g\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y_{ij} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}\right]\mathclose{}}}\right)\mathclose{} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{ij}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{6.1}$$
>
> [\[25\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 6.1 (A typical herd and the average herd)** The [mixed model](#def-mixed-model) in [Example 5.1](#exm-cbpp) has a separate [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new case for each herd. A typical herd has $\alpha_j = 0$.
>
> Show R code
>
> ``` downlit
> cbpp_eta <- fixef(cbpp_glmer)[1] + c(0, fixef(cbpp_glmer)[-1])
> cbpp_sd <- attr(VarCorr(cbpp_glmer)$herd, "stddev")
> average_prob <- function(eta, herd_sd) {
>   integrand <- function(a) plogis(eta + a) * dnorm(a, sd = herd_sd)
>   integrate(integrand, -Inf, Inf)$value
> }
> cbpp_typical <- plogis(cbpp_eta)
> cbpp_average <- vapply(cbpp_eta, average_prob, numeric(1), herd_sd = cbpp_sd)
> odds_ratio <- function(prob, reference) {
>   exp(qlogis(prob) - qlogis(reference))
> }
> cbpp_average_or <- odds_ratio(cbpp_average[4], cbpp_average[1])
> ```
>
> In period 1, its [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) probability is ${\operatorname{expit}\mathopen{}\left\{-1.398\right\}\mathclose{}} = 0.198$. Averaging the probability over the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the herd effects, ${\operatorname{N}\mathopen{}\left(0, 0.642^2\right)\mathclose{}}$, gives 0.216. The average is larger because the [inverse logit function](../chapters/binary-outcome-associations.llms.md#def-expit) is not linear: a herd with a large positive effect gains more probability than a herd with an equally negative effect loses.
>
> In period 4, the two probabilities are 0.048 and 0.057. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for period 4 versus period 1 is therefore 0.206 for a typical herd, and 0.221 for the population-averaged probabilities. [Figure 6.1](#fig-marginal-model) shows both sets of probabilities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cbpp_probs <- tibble::tibble(
> >   period = rep(1:4, times = 2),
> >   version = rep(c("Typical herd", "Population average"), each = 4),
> >   prob = c(cbpp_typical, cbpp_average)
> > )
> > cbpp_herds <- tidyr::expand_grid(herd = 1:15, period = 1:4) |>
> >   dplyr::mutate(
> >     prob = plogis(cbpp_eta[period] + ranef(cbpp_glmer)$herd[herd, 1])
> >   )
> > ggplot2::ggplot(cbpp_probs) +
> >   ggplot2::aes(x = period, y = prob) +
> >   ggplot2::geom_line(
> >     data = cbpp_herds,
> >     ggplot2::aes(group = herd),
> >     colour = "grey75"
> >   ) +
> >   ggplot2::geom_line(ggplot2::aes(linetype = version), linewidth = 1) +
> >   ggplot2::scale_linetype_manual(
> >     values = c("Typical herd" = "solid", "Population average" = "dashed")
> >   ) +
> >   ggplot2::labs(x = "Period", y = "Probability of a new case", linetype = "") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Probability of a new case against period, 1 to 4. Fifteen thin gray lines, one per herd, start between 0.11 and 0.39 in period 1 and fall to between 0.02 and 0.12 in period 4. A solid line for a typical herd falls from 0.20 to 0.05, and a dashed line for the population average lies just above it, from 0.22 to 0.06.](intro-multilevel-models_files/figure-html/marginal-model-plot-1.png)](intro-multilevel-models_files/figure-html/marginal-model-plot-1.png "Figure 6.1: Estimated probability of a new case by period. Each thin line is one herd.")
> >
> > Figure 6.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a new case by period. Each thin line is one herd.

> **NOTE:**
>
> **Definition 6.2 (Working correlation)** A **working [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)** is an assumed [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) for the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in one cluster. The analyst chooses its form before fitting the model, and the form may be wrong [\[25\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 6.2 (Two working correlations for four repeated measurements)** Suppose that each person is measured four times. An [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation) assumes that the four measurements are [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated). A first-order autoregressive working correlation assumes that measurements closer in time are more alike. In [Figure 6.2](#fig-working-correlation), neighboring measurements have a [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of 0.5, and each further step in time multiplies the correlation by 0.5 again.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > correlation_layers <- list(
> >   ggplot2::aes(x = column, y = row, fill = correlation),
> >   ggplot2::geom_tile(colour = "white"),
> >   ggplot2::geom_text(
> >     ggplot2::aes(label = correlation, colour = correlation > 0.6)
> >   ),
> >   ggplot2::scale_fill_gradient(low = "grey90", high = "steelblue4"),
> >   ggplot2::scale_colour_manual(values = c("FALSE" = "black", "TRUE" = "white")),
> >   ggplot2::scale_y_reverse(),
> >   ggplot2::coord_equal(),
> >   ggplot2::theme_minimal(),
> >   ggplot2::theme(legend.position = "none")
> > )
> > tidyr::expand_grid(
> >   version = c("Independence", "Autoregressive"),
> >   row = 1:4,
> >   column = 1:4
> > ) |>
> >   dplyr::mutate(
> >     base = ifelse(version == "Independence", 0, 0.5),
> >     correlation = base^abs(row - column),
> >     version = factor(version, levels = c("Independence", "Autoregressive"))
> >   ) |>
> >   ggplot2::ggplot() +
> >   correlation_layers +
> >   ggplot2::facet_wrap(~version) +
> >   ggplot2::labs(x = "Measurement", y = "Measurement")
> > ```
> >
> > [![Two four by four grids of correlations between measurements 1 to 4. In the independence grid the diagonal cells hold 1 and all others hold 0. In the autoregressive grid the diagonal cells hold 1 and the others hold 0.5 one step from the diagonal, 0.25 two steps away, and 0.125 three steps away.](intro-multilevel-models_files/figure-html/working-correlation-plot-1.png)](intro-multilevel-models_files/figure-html/working-correlation-plot-1.png "Figure 6.2: Independence and first-order autoregressive working correlations for four measurements of one person.")
> >
> > Figure 6.2: [Independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) and first-order autoregressive [working correlations](#def-working-correlation) for four measurements of one person.

> **NOTE:**
>
> **Definition 6.3 (Exchangeable working correlation)** An **[exchangeable](https://morrison-lab.github.io/sds/permutation-tests.html#def-exchangeable) working [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)** is a [working correlation](#def-working-correlation) that gives every pair of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in a cluster the same [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) $\rho$. For [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $j$ and $k$ of cluster $i$, with $j \ne k$:
>
> $${\operatorname{Cor}\mathopen{}\left(Y_{ij}, Y_{ik}\right)\mathclose{}} \stackrel{\text{def}}{=}\rho \tag{6.2}$$
>
> [\[25\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 6.3 (Animals in the same herd)** The cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) give [counts](https://morrison-lab.github.io/sds/data.html#def-count) of animals, so they do not say which animals were seen in more than one period. We therefore assume the same [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) for every pair of animals in a herd, whether or not the two were observed in the same period. [Figure 6.3](#fig-exchangeable-correlation) shows the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) for four animals with a [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of 0.03.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # correlation_layers comes from the figure in @exm-working-correlation
> > tidyr::expand_grid(row = 1:4, column = 1:4) |>
> >   dplyr::mutate(correlation = ifelse(row == column, 1, 0.03)) |>
> >   ggplot2::ggplot() +
> >   correlation_layers +
> >   ggplot2::labs(x = "Animal", y = "Animal")
> > ```
> >
> > [![Four by four grid of correlations between animals 1 to 4. The diagonal cells are dark and hold 1. All other cells are light and hold 0.03.](intro-multilevel-models_files/figure-html/exchangeable-correlation-plot-1.png)](intro-multilevel-models_files/figure-html/exchangeable-correlation-plot-1.png "Figure 6.3: Exchangeable working correlation for four animals in one herd.")
> >
> > Figure 6.3: [Exchangeable working correlation](#def-exchangeable-correlation) for four animals in one herd.

> **NOTE:**
>
> **Definition 6.4 (Generalized estimating equations)** Let cluster $i$ have $n_i$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i$ and mean [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i$ from a [marginal model](#def-marginal-model) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\mathbf{V}_i$ be the working [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i$, which combines the [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) from the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome)’s [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) family with a [working correlation](#def-working-correlation). The **generalized estimating equations** (GEE) for $n$ clusters are the equations for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\sum_{i=1}^n
> \underbrace{{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top}}_{p \times n_i}
> \underbrace{{\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1}}_{n_i \times n_i}
> \underbrace{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{y}}\vphantom{y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i)}_{n_i \times 1}
> = \mathbf{0}_{p \times 1}
> \tag{6.3}$$
>
> [\[25\]](#ref-gallis2020xtgeebcv).

> **NOTE:**
>
> **Example 6.4 (Period effects averaged over herds)** We fit a [marginal model](#def-marginal-model) to the `cbpp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) with `geeglm()` from the `geepack` package [\[26\]](#ref-halekoh2006geepack). The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) is between animals, so the data need one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per animal. We therefore first expand the herd [counts](https://morrison-lab.github.io/sds/data.html#def-count) into 842 rows. Each row is one animal in one period.
>
> Show R code
>
> ``` downlit
> cbpp_animals <-
>   cbpp |>
>   dplyr::mutate(healthy = size - incidence) |>
>   tidyr::pivot_longer(
>     c(incidence, healthy),
>     names_to = "status",
>     values_to = "animals"
>   ) |>
>   tidyr::uncount(animals) |>
>   dplyr::mutate(case = as.numeric(status == "incidence")) |>
>   dplyr::arrange(herd, period)
>
> cbpp_gee <- geepack::geeglm(
>   case ~ period,
>   id = herd,
>   data = cbpp_animals,
>   family = binomial,
>   corstr = "exchangeable"
> )
> summary(cbpp_gee)$coefficients
> ```
>
> Show R code
>
> ``` downlit
> cbpp_gee$geese$alpha
> #>     alpha 
> #> 0.0298793
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two animals in the same herd is 0.030, the value that we used in [Figure 6.3](#fig-exchangeable-correlation). Averaged over herds, the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of a new case in period 4 are ${\operatorname{exp}\mathopen{}\left\{-1.489\right\}\mathclose{}} = 0.23$ times the odds in period 1. Averaging the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) from the [mixed model](#def-mixed-model) in [Example 6.1](#exm-marginal-model) gave nearly the same [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), 0.22. For a given herd, the mixed model [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) an odds ratio of 0.21. [Figure 6.4](#fig-gee) compares the two models for every period.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wald_or <- function(estimate, se, model) {
> >   tibble::tibble(
> >     period = 2:4,
> >     model = model,
> >     or = exp(estimate),
> >     lower = exp(estimate - qnorm(0.975) * se),
> >     upper = exp(estimate + qnorm(0.975) * se)
> >   )
> > }
> > cbpp_glmer_coef <- summary(cbpp_glmer)$coefficients[-1, ]
> > cbpp_gee_coef <- summary(cbpp_gee)$coefficients[-1, ]
> > dplyr::bind_rows(
> >   wald_or(cbpp_glmer_coef[, 1], cbpp_glmer_coef[, 2], "Mixed model"),
> >   wald_or(cbpp_gee_coef[, 1], cbpp_gee_coef[, 2], "Marginal model (GEE)")
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = or, y = factor(period), colour = model, shape = model) +
> >   ggplot2::geom_pointrange(
> >     ggplot2::aes(xmin = lower, xmax = upper),
> >     position = ggplot2::position_dodge(width = 0.5)
> >   ) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = "Odds ratio versus period 1 (log scale)",
> >     y = "Period",
> >     colour = "",
> >     shape = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Odds ratios with 95% confidence intervals for periods 2, 3 and 4 versus period 1, on a log scale from about 0.09 to 0.81. In each period the marginal estimate, 0.38, 0.34 and 0.23, is slightly larger than the mixed model estimate, 0.37, 0.32 and 0.21.](intro-multilevel-models_files/figure-html/cbpp-gee-plot-1.png)](intro-multilevel-models_files/figure-html/cbpp-gee-plot-1.png "Figure 6.4: Odds ratios for a new case versus period 1, from the mixed model and the marginal model, with 95% confidence intervals.")
> >
> > Figure 6.4: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a new case versus period 1, from the [mixed model](#def-mixed-model) and the [marginal model](#def-marginal-model), with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> **Theorem 6.1 (The generalized estimating equations have mean zero under any working correlation)** Let the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{X}_i$ hold the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) of every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in cluster $i$, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i$ be the cluster’s [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector). Suppose that the [marginal model](#def-marginal-model) is right at the true [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so that each cluster’s outcome vector has mean $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i$ given the covariates $\mathbf{X}$ of all the clusters:
>
> $${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i \mid\mathbf{X}\right]\mathclose{}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i \tag{6.4}$$
>
> Suppose also that each working [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\mathbf{V}_i$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix) and depends only on $\mathbf{X}_i$. It does not have to be the true covariance matrix.
>
> Then, at the true coefficients, the left side of the [generalized estimating equations](#def-gee) has mean zero given $\mathbf{X}$:
>
> $${{\mathbb{E}\mathopen{}\left[\sum_{i=1}^n{\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}} \mid\mathbf{X}\right]\mathclose{}}} % <!-- check-macro-expansions: allow: the derivative of the mean, not a product -->
> = \mathbf{0}_{p \times 1}
> \tag{6.5}$$
>
> [\[4, p. 281\]](#ref-vittinghoff2e), [\[27\]](#ref-liang1986longitudinal).

> **NOTE:**
>
> *Proof*. Let $\mathbf{A}_i$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the $p \times {n_{i}}$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}^{\top} {\mathopen{}\left(\mathbf{V}_i\right)\mathclose{}}^{-1}$. It depends only on $\mathbf{X}_i$ and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so it is a constant given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). Every [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in these steps is [conditional on](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) the covariates $\mathbf{X}$ of all the clusters.
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}\right]\mathclose{}}
> &= \sum_{i=1}^n{\mathbb{E}\mathopen{}\left[\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}\right]\mathclose{}}
> && \text{(the mean is linear)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right]\mathclose{}}
> && \text{(} \mathbf{A}_i \text{ is constant)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left({\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i\right]\mathclose{}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}
> && \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i \text{ is constant)}
> \\ &= \sum_{i=1}^n\mathbf{A}_i {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\mu}}\vphantom{\mu}}_i\right)\mathclose{}}
> && \text{(the marginal model is right)}
> \\ &= \mathbf{0}_{p \times 1}
> && \text{(every term is zero)}
> \end{aligned}
> \tag{6.6}$$
>
> No step used the true [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}_i$.

> **NOTE:**
>
> **Example 6.5 (Two working correlations for the cattle data)**
>
> We refit the [marginal model](#def-marginal-model) in [Example 6.4](#exm-gee) with an [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) [working correlation](#def-working-correlation), which ignores the herds.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cbpp_gee_indep <- update(cbpp_gee, corstr = "independence")
> > gee_fits <- list(
> >   Independence = cbpp_gee_indep,
> >   Exchangeable = cbpp_gee
> > )
> > gee_columns <- c(
> >   "Working correlation", "Period", "Odds ratio", "Log odds ratio",
> >   "Robust standard error"
> > )
> > gee_fits |>
> >   purrr::map(broom::tidy) |>
> >   dplyr::bind_rows(.id = "correlation") |>
> >   dplyr::filter(term != "(Intercept)") |>
> >   dplyr::mutate(
> >     period = readr::parse_number(term),
> >     odds_ratio = exp(estimate)
> >   ) |>
> >   dplyr::select(correlation, period, odds_ratio, estimate, std.error) |>
> >   knitr::kable(
> >     digits = 2,
> >     col.names = gee_columns
> >   )
> > ```
> >
> > | Working correlation | Period | Odds ratio | Log odds ratio | Robust standard error |
> > |:--------------------|-------:|-----------:|---------------:|----------------------:|
> > | Independence        |      2 |       0.31 |          -1.17 |                  0.44 |
> > | Independence        |      3 |       0.27 |          -1.30 |                  0.50 |
> > | Independence        |      4 |       0.17 |          -1.78 |                  0.39 |
> > | Exchangeable        |      2 |       0.38 |          -0.97 |                  0.39 |
> > | Exchangeable        |      3 |       0.34 |          -1.09 |                  0.44 |
> > | Exchangeable        |      4 |       0.23 |          -1.49 |                  0.30 |
> >
> > Table 6.1: [Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for a new case versus period 1, from two [generalized estimating equations](#def-gee) fits to the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> The [exchangeable](#def-exchangeable-correlation) fit [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a positive [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between animals in the same herd, so the [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) version is probably wrong. [Theorem 6.1](#thm-gee-mean-zero) says that its equations still have mean zero if the model for the mean is right, so the true [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the true [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are the same for both versions. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) odds ratios in [Table 6.1](#tbl-gee-working-correlations) are not equal, because the two versions weight the herds differently, and the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have only 15 herds.

> **NOTE:**
>
> *Remark 6.1* (Robust standard errors need many clusters). GEE software reports a robust (“sandwich”) [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) by default, which uses the spread of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) in each cluster instead of trusting the [working correlation](#def-working-correlation). If the clusters are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of each other, the model for the mean is correct, and there are many clusters, then the coefficient [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and the robust standard errors remain valid even if the [working correlation](#def-working-correlation) is wrong [\[25\]](#ref-gallis2020xtgeebcv). With fewer than 30 to 40 clusters, the robust [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) estimate tends to be too small, so true [null hypotheses](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) are rejected too often [\[25\]](#ref-gallis2020xtgeebcv). The `cbpp` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have only 15 herds, so the [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [marginal model](#def-marginal-model) in [Figure 6.4](#fig-gee) are probably too narrow.

> **NOTE:**
>
> *Remark 6.2* (Sort the rows by cluster first). Both packages treat each run of consecutive [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) with the same `id` as one cluster. If the rows of a cluster are not together, the software [counts](https://morrison-lab.github.io/sds/data.html#def-count) too many clusters, as [Example 6.6](#exm-gee-row-order) shows.

> **NOTE:**
>
> **Example 6.6 (The cattle data sorted by period)**
>
> Sorting the cattle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by period instead of by herd changes how many clusters `geeglm()` finds:
>
> Show R code
>
> ``` downlit
> cbpp_unsorted <- update(
>   cbpp_gee,
>   data = dplyr::arrange(cbpp_animals, period, herd)
> )
> length(cbpp_unsorted$geese$clusz)
> #> [1] 56
> length(cbpp_gee$geese$clusz)
> #> [1] 15
> ```
>
> It finds 56 clusters instead of 15, with no error or warning.

> **NOTE:**
>
> *Remark 6.3* (Choosing between `gee` and `geepack`). Two long-standing R packages fit GEE models: [`geepack`](https://cran.r-project.org/package=geepack) and [`gee`](https://cran.r-project.org/package=gee). For the model in [Example 6.4](#exm-gee), their [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) differ by less than 0.002, and their robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) by less than 0.001. We use `geepack` because its output works with more of the tools in this book ([Table 6.2](#tbl-gee-packages)).
>
> Avoid [`broom::tidy()`](https://generics.r-lib.org/reference/tidy.html) on a `gee` fit. The function warns that its `gee` method is not maintained, and the [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) named `p.value` holds the robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE).

> **NOTE:**
>
> | Comparison | `geepack` | `gee` |
> |----|----|----|
> | Function | `geeglm()` | `gee()` |
> | [P-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) in [`summary()`](https://rdrr.io/r/base/summary.html) | yes | no, only [z statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) |
> | [`anova()`](https://rdrr.io/r/stats/anova.html) | yes | no |
> | Jackknife [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) | yes | no |
> | Criterion for comparing [correlations](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) | `QIC()` | none |
> | Autoregressive correlation | order 1 | any order |
> | `tbl_regression()` | works | cannot list the variables |
>
> Table 6.2: Comparison of `geepack` 1.3.13 and `gee` 4.13-31. The `tbl_regression()` function is from the `gtsummary` package.

# 7 Further reading

For more, see:

- [David Rocke](https://dmrocke.ucdavis.edu/)’s materials from the [2021 edition of this course](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html)
  - May 25 - June 1 lectures
- Other UC Davis courses:
  - [EVE 225](https://catalog.ucdavis.edu/search/?q=EVE+225): “Linear Mixed Modeling in Ecology & Evolution”
    - usually taught every other winter or spring by [Kate Laskowski](https://eve.ucdavis.edu/people/kate-laskowski)
    - materials, including syllabus and lecture videos: <https://laskowskilab.faculty.ucdavis.edu/teaching-2/>
  - [STA/BST 224](https://catalog.ucdavis.edu/search/?P=BST%20224): “Analysis of Longitudinal Data”
    - usually taught every spring by [Shuai Chen](https://shuaichen.weebly.com/)
    - should be accessible after completing Epi 204
  - [EPI 226](https://catalog.ucdavis.edu/search/?P=EPI+226) “Methods for Longitudinal & Repeated Measurement Data”
    - usually taught by [Heejung Bang](https://biostat.ucdavis.edu/people/heejung-bang)
  - [PSC 205D](https://catalog.ucdavis.edu/search/?q=PSC+205D) “Multilevel Models”
  - [PSC 205G](https://catalog.ucdavis.edu/search/?q=PSC+205G) “Applied Longitudinal Data Analysis”
  - [STA 101](https://catalog.ucdavis.edu/search/?q=STA+101) “Advanced Applied Statistics for the Biological Sciences”
  - [STA 207](https://catalog.ucdavis.edu/search/?q=STA+207) “Statistical Methods for Research II”
  - [STA 232B](https://www.stat.ucdavis.edu/~jiang/sta232b.html) “Applied Statistics II”
    - usually taught every winter by [Jiming Jiang](https://www.stat.ucdavis.edu/~jiang/)
  - [PLS 207](https://catalog.ucdavis.edu/search/?q=PLS+207): “Applied Statistical Modeling for the Environmental Sciences”
  - [EDU 236](https://catalog.ucdavis.edu/search/?q=EDU+236): “Application of Hierarchical Linear Models in Education Research”
  - [HDE 205](https://catalog.ucdavis.edu/search/?q=HDE+205): “Longitudinal Data Analysis”
- Software for fitting multilevel models by [Bayesian inference](https://morrison-lab.github.io/sds/bayesian-inference.html#def-bayesian-paradigm):
  - [Stan and JAGS compared](https://morrison-lab.github.io/sds/bayesian-examples.html#sec-bayes-examples-stan-jags), on the Bayesian examples page of the statistics notes
  - [Stan](https://mc-stan.org/), the sampler behind the `rstanarm` package used in this chapter
  - [`rstanarm`](https://mc-stan.org/rstanarm/), which fits multilevel [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) with Stan using `lme4`-style formulas
  - [JAGS](https://mcmc-jags.sourceforge.io/), which the statistics notes use for their Bayesian examples
- Two crossed factors:
  - [Lecture 16](https://artowen.su.domains/courses/305a-2627/lec16_bayesandcrossed.pdf) of [Art Owen](https://artowen.su.domains/)’s [Stanford STATS 305A notes](https://artowen.su.domains/courses/305a-2627/), on which [mean square](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares) to divide by in each F statistic when one factor has [fixed effects](#def-fixed-effect) and the other has [random effects](#def-random-effect)
- Books:
  - Dobson and Barnett [\[2\]](#ref-dobson4e), Chapter 11, on clustered and longitudinal data
  - Vittinghoff et al. [\[4\]](#ref-vittinghoff2e) [Chapter 7](https://link.springer.com/chapter/10.1007/978-1-4614-1353-0_7)
  - Gelman and Hill [\[16\]](#ref-gelman2006data)
  - Jiang and Nguyen [\[28\]](#ref-jiming2021)
    - by UC Davis Statistics Professor and GGE faculty member [Jiming Jiang](https://www.stat.ucdavis.edu/~jiang/)
  - Faraway [\[29\]](#ref-faraway2016extending)
  - McCulloch et al. [\[30\]](#ref-mcculloch2008generalized)
  - Hedeker and Gibbons [\[31\]](#ref-hedeker2006)
  - Wakefield [\[32\]](#ref-wakefield2013)
  - Zuur [\[33\]](#ref-zuur2009)
  - Diggle et al. [\[34\]](#ref-DigglePeter2013AoLD)
  - Fitzmaurice et al. [\[35\]](#ref-fitzmaurice2012)
    - The [book’s website](https://content.sph.harvard.edu/fitzmaur/ala2e/) has the datasets, lecture slides, and example programs in SAS, Stata, and R.
  - Fitzmaurice et al. [\[36\]](#ref-fitzmaurice2009)
  - Gałecki and Burzykowski [\[37\]](#ref-galecki2013)
  - Congdon [\[38\]](#ref-congdon2020)
  - Molenberghs and Verbeke [\[39\]](#ref-molenberghs2005)
  - Verbeke and Molenberghs [\[40\]](#ref-VerbekeGeert2000LMMf)
  - Alday et al. [\[41\]](#ref-alday_embrace_uncertainty)
    - This free online book fits [mixed models](#def-mixed-model) in Julia, with the `MixedModels.jl` package. One of its authors, Douglas Bates, is also an author of `lme4`.
  - Jewell and Hubbard [\[42\]](#ref-jewell2016analysis)
    - by UC Berkeley professors

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[3\]

A. R. Cushny and A. R. Peebles, “The action of optical isomers: II. Hyoscines,” *The Journal of Physiology*, vol. 32, no. 5–6, pp. 501–510, 1905, doi: [10.1113/jphysiol.1905.sp001097](https://doi.org/10.1113/jphysiol.1905.sp001097).

\[4\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[5\]

R. F. Potthoff and S. N. Roy, “A generalized multivariate analysis of variance model useful especially for growth curve problems,” *Biometrika*, vol. 51, no. 3–4, pp. 313–326, 1964, doi: [10.1093/biomet/51.3-4.313](https://doi.org/10.1093/biomet/51.3-4.313).

\[6\]

Wikipedia contributors, “Fixed effects model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Fixed_effects_model>

\[7\]

Wikipedia contributors, “Random effect — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Random_effect>

\[8\]

D. Bates, M. Mächler, B. Bolker, and S. Walker, “Fitting linear mixed-effects models using lme4,” *Journal of Statistical Software*, vol. 67, no. 1, pp. 1–48, 2015, doi: [10.18637/jss.v067.i01](https://doi.org/10.18637/jss.v067.i01).

\[9\]

Wikipedia contributors, “Random effects model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Random_effects_model>

\[10\]

Wikipedia contributors, “Intraclass correlation — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Intraclass_correlation>

\[11\]

W. N. Venables and B. D. Ripley, *Modern applied statistics with S*, 4th ed. New York: Springer, 2002. doi: [10.1007/978-0-387-21706-2](https://doi.org/10.1007/978-0-387-21706-2).

\[12\]

Wiktionary contributors, “Two-way — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/two-way>

\[13\]

Wiktionary contributors, “Crossed — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/crossed>

\[14\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[15\]

R. McElreath, “Statistical rethinking 2026.” Lecture videos, YouTube, 2026. Available: <https://github.com/rmcelreath/stat_rethinking_2026>

\[16\]

A. Gelman and J. Hill, *Data analysis using regression and multilevel/hierarchical models*. in Analytical methods for social research. Cambridge, MA: Cambridge University Press, 2007.

\[17\]

B. Goodrich, J. Gabry, I. Ali, and S. Brilleman, *rstanarm: Bayesian applied regression modeling via Stan*. 2024. Available: <https://mc-stan.org/rstanarm/>

\[18\]

Wiktionary contributors, “Complete — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/complete>

\[19\]

Wiktionary contributors, “Pooling — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/pooling>

\[20\]

Wiktionary contributors, “No — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/no>

\[21\]

Wiktionary contributors, “Partial — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/partial>

\[22\]

Wiktionary contributors, “Shrinkage — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/shrinkage>

\[23\]

Wikipedia contributors, “Generalized linear mixed model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Generalized_linear_mixed_model>

\[24\]

Wikipedia contributors, “GLMM — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/GLMM>

\[25\]

J. A. Gallis, F. Li, and E. L. Turner, “Xtgeebcv: A command for bias-corrected sandwich variance estimation for GEE analyses of cluster randomized trials,” *The Stata Journal*, vol. 20, no. 2, pp. 363–381, 2020, doi: [10.1177/1536867X20931001](https://doi.org/10.1177/1536867X20931001).

\[26\]

U. Halekoh, S. Højsgaard, and J. Yan, “The R package geepack for generalized estimating equations,” *Journal of Statistical Software*, vol. 15, no. 2, pp. 1–11, 2006, doi: [10.18637/jss.v015.i02](https://doi.org/10.18637/jss.v015.i02).

\[27\]

K.-Y. Liang and S. L. Zeger, “Longitudinal data analysis using generalized linear models,” *Biometrika*, vol. 73, no. 1, pp. 13–22, 1986, doi: [10.1093/biomet/73.1.13](https://doi.org/10.1093/biomet/73.1.13).

\[28\]

J. Jiang and T. Nguyen, *Linear and generalized linear mixed models and their applications*, Second edition. in Springer series in statistics. New York, NY: Springer, 2021. doi: [10.1007/978-1-0716-1282-8](https://doi.org/10.1007/978-1-0716-1282-8).

\[29\]

J. J. Faraway, *Extending the linear model with r: Generalized linear, mixed effects and nonparametric regression models*, 2nd ed. Chapman; Hall/CRC, 2016. doi: [10.1201/9781315382722](https://doi.org/10.1201/9781315382722).

\[30\]

C. E. McCulloch, Searle Shayle R, and J. M. Neuhaus, *Generalized, linear, and mixed models*, 2nd ed., vol. 651. John Wiley & Sons, 2008.

\[31\]

D. R. Hedeker and R. D. Gibbons, *Longitudinal data analysis*. in Wiley series in probability and statistics. Hoboken, N.J: Wiley-Interscience, 2006.

\[32\]

Jon. Wakefield, *Bayesian and frequentist regression methods*, 1st ed. 2013. in Springer series in statistics. New York, NY: Springer New York, 2013.

\[33\]

A. F. Zuur, *Mixed effects models and extensions in ecology with r*. in Statistics for biology and health. New York ; Springer, 2009.

\[34\]

P. Diggle, S. Zeger, P. Heagerty, and K.-Y. Liang, *Analysis of longitudinal data*, Second edition., vol. 25. in Oxford statistical science series, vol. 25. United Kingdom: Oxford University Press, 2013, pp. xv–xv.

\[35\]

G. M. Fitzmaurice, N. M. Laird, and J. H. Ware, *Applied longitudinal analysis*, 2nd ed., vol. 998. in Wiley series in probability and statistics, vol. 998. Chicester: Wiley, 2012. doi: [10.1002/9781119513469](https://doi.org/10.1002/9781119513469).

\[36\]

G. M. Fitzmaurice, M. Davidian, G. Verbeke, and G. Molenberghs, *Longitudinal data analysis*. in Chapman & hall/CRC handbooks of modern statistical methods. Boca Raton: CRC Press, 2009. doi: [10.1201/9781420011579](https://doi.org/10.1201/9781420011579).

\[37\]

A. T. Gałecki and Tomasz. Burzykowski, *Linear mixed-effects models using R : A step-by-step approach*. in Springer texts in statistics. New York, NY: Springer, 2013. doi: [10.1007/978-1-4614-3900-4](https://doi.org/10.1007/978-1-4614-3900-4).

\[38\]

P. D. Congdon, *Bayesian hierarchical models: With applications using R, second edition*, 2nd edition. Milton: CRC Press, 2020.

\[39\]

Geert. Molenberghs and Geert. Verbeke, *Models for discrete longitudinal data*. in Springer series in statistics. New York: Springer Science+Business Media, Inc., 2005. doi: [10.1007/0-387-28980-1](https://doi.org/10.1007/0-387-28980-1).

\[40\]

G. Verbeke and G. Molenberghs, *Linear mixed models for longitudinal data*, 1st ed. in Springer series in statistics. New York, NY: SpringerLink (Online service); Springer, 2000. doi: [10.1007/978-1-4419-0300-6](https://doi.org/10.1007/978-1-4419-0300-6).

\[41\]

P. Alday, R. Kliegl, and D. Bates, “Embrace uncertainty: Mixed-effects models with Julia.” Available: <https://embraceuncertaintybook.com/>

\[42\]

N. P. Jewell and A. E. Hubbard, *Analysis of longitudinal studies in epidemiology*. in Chapman & hall/CRC texts in statistical science. Taylor & Francis, 2016. Available: <https://books.google.com/books?id=-LoLPQAACAAJ>

Back to top
