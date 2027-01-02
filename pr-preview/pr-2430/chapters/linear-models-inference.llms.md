# Inference about Linear Models

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-02: 9:38:31 (UTC)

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

Show R code

``` downlit
include_reference_lines <- FALSE
```

This chapter draws inferences from a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md). The [Linear Models for the HERS Study](../chapters/hers-linear-models.llms.md) chapter applies these methods to a larger [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> From the [Linear (Gaussian) Models](../chapters/Linear-models-overview.llms.md) chapter:
>
> - the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#sec-understand-LMs) and how to [fit it](../chapters/Linear-models-overview.llms.md#sec-est-LMs)

# 1 Inference about Gaussian Linear Regression Models

## 1.1 Motivating example: `birthweight` data

Research question: is there really an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and age?

Let $\beta_{AM}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient). We compare the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $H_0$ with the [alternative hypothesis](https://morrison-lab.github.io/sds/inference.html#def-alternative-hypothesis) $H_A$:

$$\begin{aligned}
H_0 &: \beta_{AM} = 0
\\
H_A &: \beta_{AM} \ne 0
\end{aligned}
\tag{1.1}$$

The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is $\hat{\beta}_{AM} = -18.42$. If $H_0$ were true, how [probable](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) would an estimate at least this far from 0 be?

$${{\Pr\mathopen{}\left(\mathopen{}\left|\hat{\beta}_{AM}\right|\mathclose{} \ge 18.42 \mid H_0\right)\mathclose{}}} = \, ?
\tag{1.2}$$

[Example 1.6](#exm-bw-wald-p-value) answers this question.

## 1.2 Inference for individual predictor coefficients

### 1.2.1 Sampling distribution of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$

This section finds the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The first step is their [Fisher information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf).

> **NOTE:**
>
> **Theorem 1.1 (The Fisher information for** $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is proportional to ${\mathbf{X}}^{\top} \mathbf{X}$) Under the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), let $\mathbf{X}$ be the $n\times p^{*}$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), where $p^{*}$ is the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, including the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept). The [Fisher information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, [conditional on](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mathbf{X}$, is ${\mathbf{X}}^{\top} \mathbf{X}$ divided by the [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) $\sigma^2$:
>
> $${\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} = \frac{1}{\sigma^2} \underbrace{{\mathbf{X}}^{\top} \mathbf{X}}_{p^{*}\times p^{*}}
> \tag{1.3}$$
>
> [\[1, p. 85\]](#ref-dobson4e)

> **NOTE:**
>
> *Proof*. The [Hessian](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is $\ell''= -\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}$, as [derived for the Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#eq-lm-hess). So:
>
> $$\begin{aligned}
> {\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[-\ell'' \mid\mathbf{X}\right]\mathclose{}}}
> && \text{(definition of the Fisher information)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X} \mid\mathbf{X}\right]\mathclose{}}}
> && \text{(substitute the Hessian)}
> \\
> &= \frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}
> && \text{(given } \mathbf{X}\text{, nothing here is random)}
> \end{aligned}
> \tag{1.4}$$

> **NOTE:**
>
> **Example 1.1 (Fisher information for three observations)**
>
> Suppose that a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) has a [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) of 4, and that the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) equals 0, 1, and 2 in the three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). The first [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $\mathbf{X}$ belongs to the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), so every entry in it is 1:
>
> $$\begin{aligned}
> {\mathbf{X}}^{\top} \mathbf{X}
> &= \begin{pmatrix} 1 & 1 & 1 \\ 0 & 1 & 2 \end{pmatrix}
> \begin{pmatrix} 1 & 0 \\ 1 & 1 \\ 1 & 2 \end{pmatrix}
> && \text{(substitute } \mathbf{X}\text{)}
> \\
> &= \begin{pmatrix} 3 & 3 \\ 3 & 5 \end{pmatrix}
> && \text{(multiply the matrices)}
> \end{aligned}
> \tag{1.5}$$
>
> [Equation 1.3](#eq-lm-fisher-info) divides each entry by 4:
>
> $$\begin{aligned}
> {\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> &= \frac{1}{4} \begin{pmatrix} 3 & 3 \\ 3 & 5 \end{pmatrix}
> && \text{(theorem on the Fisher information)}
> \\
> &= \begin{pmatrix} 0.75 & 0.75 \\ 0.75 & 1.25 \end{pmatrix}
> && \text{(divide each entry by 4)}
> \end{aligned}
> \tag{1.6}$$

For most [parametric models](https://morrison-lab.github.io/lds/chapters/first-model.html#def-parametric-model), [a maximum likelihood estimator is approximately Gaussian in large samples](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle), and its approximate [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) is the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of the Fisher information matrix:

$$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\dot \sim \operatorname{N}_{p^{*}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {\mathopen{}\left({\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}\right)\mathclose{}}^{-1}\right)\mathclose{}
\tag{1.7}$$

For [Gaussian linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), this distribution holds exactly, for every [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Three steps show it: the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and covariance matrix of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, the relation between that covariance matrix and the Fisher information matrix, and the Gaussian shape.

> **NOTE:**
>
> **Theorem 1.2 (The estimator** $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is unbiased, with covariance matrix $\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$) Under the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), let $\mathbf{X}$ be the $n\times p^{*}$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) whose [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) are ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$, where $p^{*}$ is the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, and suppose $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Then, [conditional on](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $\mathbf{X}$, the [maximum likelihood estimator](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ is [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and has [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$:
>
> $${{\mathbb{E}\mathopen{}\left[\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right]\mathclose{}}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}},
> \qquad
> {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}} = \sigma^2\underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}}_{p^{*}\times p^{*}}
> \tag{1.8}$$
>
> These results are exact for every [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), not large-sample approximations [\[1, pp. 85–86\]](#ref-dobson4e).

> **NOTE:**
>
> *Proof*. Let $\mathbf{A} \stackrel{\text{def}}{=}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathbf{X}}^{\top}$, a $p^{*}\times n$ [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) that is fixed once we condition on $\mathbf{X}$, so that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= \mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$. Under the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), ${{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}} = \mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Because the $Y_i$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) with common [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, ${\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}} = \sigma^2\mathbb{I}_{n}$.
>
> For the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right]\mathclose{}}}
> &= \underbrace{\mathbf{A}}_{p^{*}\times n} \underbrace{{{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}}}_{n\times 1}
> \\ &\quad \text{(linearity of expectation)}
> \\
> &= \mathopen{}\left({\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{{\mathbf{X}}^{\top}}\right)\mathclose{} \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(substitute } \mathbf{A} \text{ and } {{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}} \mid\mathbf{X}\right]\mathclose{}}} \text{)}
> \\
> &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(regroup the factors)}
> \\
> &= \underbrace{\mathbb{I}_{p^{*}}}_{p^{*}\times p^{*}} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p^{*}\times 1}
> \\ &\quad \text{(a matrix inverse times the matrix is the identity)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \\ &\quad \text{(identity matrix)}
> \end{aligned}
> \tag{1.9}$$
>
> For the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov), ${\operatorname{Cov}\mathopen{}\left(\mathbf{A}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}} = \mathbf{A}{\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}}{\mathbf{A}}^{\top}$ for a constant matrix $\mathbf{A}$. Also, ${\mathbf{A}}^{\top} = \mathbf{X}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$, because ${\mathbf{X}}^{\top} \mathbf{X}$ is [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), so its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is [symmetric too](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#cor-inverse-symmetric):
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}}
> &= \underbrace{\mathbf{A}}_{p^{*}\times n}
> \underbrace{{\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}}}_{n\times n}
> \underbrace{{\mathbf{A}}^{\top}}_{n\times p^{*}}
> \\ &\quad \text{(covariance of a linear transformation)}
> \\
> &= \mathbf{A} \mathopen{}\left(\sigma^2\mathbb{I}_{n}\right)\mathclose{} {\mathbf{A}}^{\top}
> \\ &\quad \text{(substitute } {\operatorname{Cov}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\mid\mathbf{X}\right)\mathclose{}} \text{)}
> \\
> &= \sigma^2\mathbf{A} \mathbb{I}_{n} {\mathbf{A}}^{\top}
> \\ &\quad \text{(move the scalar } \sigma^2\text{ to the front)}
> \\
> &= \sigma^2\mathbf{A} {\mathbf{A}}^{\top}
> \\ &\quad \text{(multiplying by } \mathbb{I}_{n} \text{ changes nothing)}
> \\
> &= \sigma^2\mathopen{}\left({\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{{\mathbf{X}}^{\top}}\right)\mathclose{} \mathopen{}\left(\mathbf{X}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{}
> \\ &\quad \text{(substitute } \mathbf{A} \text{ and } {\mathbf{A}}^{\top} \text{)}
> \\
> &= \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(regroup the factors)}
> \\
> &= \sigma^2\mathbb{I}_{p^{*}} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(a matrix inverse times the matrix is the identity)}
> \\
> &= \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(identity matrix)}
> \end{aligned}
> \tag{1.10}$$

> **NOTE:**
>
> **Example 1.2 (Covariance matrix of** $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ for the `birthweight` model) For the `birthweight` model with an interaction term (`bw_lm2`), [Theorem 1.2](#thm-ols-mean-cov) says that ${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid \mathbf{X}\right)\mathclose{}} = \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top}\mathbf{X}\right)\mathclose{}}^{-1}$. Replacing the unknown $\sigma^2$ by its estimate $\hat{\sigma}^2$ gives the estimated covariance matrix that [`vcov()`](https://rdrr.io/r/stats/vcov.html) reports:
>
> Show R code
>
> ``` downlit
> bw_x <- model.matrix(bw_lm2)
> bw_vcov_by_hand <- sigma(bw_lm2)^2 * solve(crossprod(bw_x))
> max(abs(bw_vcov_by_hand - vcov(bw_lm2)))
> #> [1] 2.65427e-08
> ```
>
> The largest difference between the two matrices is zero, up to floating-point rounding error.
>
> To see that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is unbiased with this covariance matrix, we can treat the fitted coefficients and $\hat{\sigma}$ as the true $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and $\sigma$, simulate many new outcome vectors $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ with the same design matrix $\mathbf{X}$, and refit the model to each one:
>
> Show R code
>
> ``` downlit
> set.seed(1)
> bw_beta <- coef(bw_lm2)
> bw_mu <- drop(bw_x %*% bw_beta)
> bw_sims <- replicate(10000, {
>   bw_y <- rnorm(length(bw_mu), mean = bw_mu, sd = sigma(bw_lm2))
>   drop(solve(crossprod(bw_x), crossprod(bw_x, bw_y)))
> })
> rbind(
>   true = bw_beta,
>   mean_of_estimates = rowMeans(bw_sims),
>   formula_se = sqrt(diag(bw_vcov_by_hand)),
>   sd_of_estimates = apply(bw_sims, 1, sd)
> )
> #>                   (Intercept)  sexmale      age sexmale:age
> #> true                 -2141.67  872.994 130.4000    -18.4172
> #> mean_of_estimates    -2157.61  891.580 130.7909    -18.8625
> #> formula_se            1163.60 1611.331  29.9983     41.7558
> #> sd_of_estimates       1169.46 1613.942  30.1557     41.8243
> ```
>
> The sample mean of the 10,000 simulated estimates is close to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ for every coefficient, and the standard deviation of the simulated estimates is close to the standard error from $\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top}\mathbf{X}\right)\mathclose{}}^{-1}$, as [Equation 1.8](#eq-ols-mean-cov) predicts.

> **NOTE:**
>
> **Corollary 1.1 (The covariance matrix of** $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is the inverse of the Fisher information) Under the assumptions of [Theorem 1.2](#thm-ols-mean-cov), the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is the [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of the [Fisher information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}} = {\mathopen{}\left({\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}\right)\mathclose{}}^{-1}
> \tag{1.11}$$
>
> [\[1, p. 86\]](#ref-dobson4e)

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathopen{}\left({\mathcal{I}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}\right)\mathclose{}}^{-1}
> &= {\mathopen{}\left(\frac{1}{\sigma^2}{\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> && \text{(Fisher information of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> && \text{(inverse of a scalar times a matrix)}
> \\
> &= {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}}
> && \text{(covariance matrix of } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \end{aligned}
> \tag{1.12}$$
>
> The first step uses [Theorem 1.1](#thm-lm-fisher-info), and the last step uses [Theorem 1.2](#thm-ols-mean-cov).

> **NOTE:**
>
> **Example 1.3 (Covariance matrix for three observations)**
>
> The [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) of the [Fisher information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf) in [Example 1.1](#exm-lm-fisher-info) is:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}}
> &= {\begin{pmatrix} 0.75 & 0.75 \\ 0.75 & 1.25 \end{pmatrix}^{-1}}
> && \text{(inverse of the Fisher information)}
> \\
> &= \begin{pmatrix} 10/3 & -2 \\ -2 & 2 \end{pmatrix}
> && \text{(invert the matrix)}
> \end{aligned}
> \tag{1.13}$$
>
> The [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\beta}_{1}$ of the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 2. Its [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) with the estimator $\hat{\beta}_{0}$ of the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) is negative: in [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) where $\hat{\beta}_{1}$ is too large, $\hat{\beta}_{0}$ is usually too small.

> **NOTE:**
>
> **Corollary 1.2 (The estimator** $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is Gaussian) Under the assumptions of [Theorem 1.2](#thm-ols-mean-cov), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is [Gaussian](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn) for every [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample):
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\sim \operatorname{N}_{p^{*}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{}
> \tag{1.14}$$
>
> [\[1, p. 86\]](#ref-dobson4e)

> **NOTE:**
>
> *Proof*. Each entry of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of $Y_1, \ldots, Y_{n}$, which are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) and [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal). Every linear combination of the entries of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is therefore also a linear combination of $Y_1, \ldots, Y_{n}$, so it is Gaussian. So $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ has a [multivariate Gaussian distribution](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn). [Theorem 1.2](#thm-ols-mean-cov) gives its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x).

> **NOTE:**
>
> **Example 1.4 (Distribution of the interaction coefficient in the `birthweight` model)** [Example 1.2](#exm-ols-mean-cov) simulated 10,000 [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in each one. [Figure 1.1](#fig-ols-gaussian) compares the 10,000 simulated values of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) with the [Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#thm-normal-density) that [Equation 1.14](#eq-ols-gaussian) gives for this coefficient. The [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) has 50 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) because 10,000 values are enough to fill them: an average of 200 values per bin. Fewer bins would hide the shape of the curve.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > intxn_name <- "sexmale:age"
> > intxn_true <- bw_beta[[intxn_name]]
> > intxn_var <- diag(bw_vcov_by_hand)[[intxn_name]]
> > intxn_se <- sqrt(intxn_var)
> > intxn_args <- list(mean = intxn_true, sd = intxn_se)
> > intxn_estimates <- bw_sims[intxn_name, ]
> > tibble(estimate = intxn_estimates) |>
> >   ggplot() +
> >   aes(x = estimate) +
> >   geom_histogram(
> >     aes(y = after_stat(density)),
> >     bins = 50,
> >     fill = "gray80",
> >     color = "gray50"
> >   ) +
> >   stat_function(
> >     fun = dnorm,
> >     args = intxn_args,
> >     color = "#0072B2",
> >     linewidth = 1
> >   ) +
> >   labs(
> >     x = "Estimated interaction coefficient (grams per week)",
> >     y = "Density"
> >   )
> > ```
> >
> > [![Histogram of simulated estimates of the interaction coefficient, with a bell-shaped curve that follows the tops of its bars.](linear-models-inference_files/figure-html/ols-gaussian-plot-1.png)](linear-models-inference_files/figure-html/ols-gaussian-plot-1.png "Figure 1.1: Simulated estimates of the interaction coefficient in the birthweight model, with the Gaussian density of the estimator as a curve")
> >
> > Figure 1.1: Simulated [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) in the `birthweight` model, with the [Gaussian density](https://morrison-lab.github.io/pds/random-variables.html#thm-normal-density) of the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) as a curve
>
> The curve follows the histogram, although the data set has only 24 babies.

The [residual variance](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) $\sigma^2$ is unknown in practice, so a [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of $H_0: \beta_{j} = \beta_{j,0}$ (typically $\beta_{j,0} = 0$) uses the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\hat{\beta}_{j}$. Under $H_0$, [this statistic has a](https://morrison-lab.github.io/sds/linear-regression-inference.html#thm-coef-t-distribution) $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist):

$$\frac{\hat{\beta}_{j} - \beta_{j,0}}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}} \sim t_{n-p^{*}}
\tag{1.15}$$

### 1.2.2 Estimated covariance matrix and standard errors

#### Interpreting the layout of the covariance matrix

The [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$ of the [estimated coefficients](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is a $p^{*}\times p^{*}$ [symmetric matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), where $p^{*}$ is the number of [regression coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) (including the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), if present). Its [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) and [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) correspond to those $p^{*}$ [coefficient estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate). When an intercept term is included, the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are typically written $\hat{\beta}_{0}, \hat{\beta}_{1}, \ldots, \hat{\beta}_{p}$, where $p = p^{*}- 1$ is the number of [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors), with $\hat{\beta}_{0}$ denoting the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) intercept term. The matrix entries themselves are still indexed by position, so matrix row/column index $1$ corresponds to the intercept term when one is included.

The general layout is:

$$\begin{aligned}
&{\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
\\ &=
\begin{array}{c|cccc}
  & \hat{\beta}_{0} & \hat{\beta}_{1} & \cdots & \hat{\beta}_{p} \\
\hline
\hat{\beta}_{0}   & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_{0}\right)\mathclose{}}              & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{0}, \hat{\beta}_{1}\right)\mathclose{}}   & \cdots & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{0}, \hat{\beta}_{p}\right)\mathclose{}} \\
\hat{\beta}_{1}   & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{1}, \hat{\beta}_{0}\right)\mathclose{}}   & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_{1}\right)\mathclose{}}              & \cdots & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{1}, \hat{\beta}_{p}\right)\mathclose{}} \\
\vdots      & \vdots                       & \vdots                       & \ddots & \vdots \\
\hat{\beta}_{p} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{p}, \hat{\beta}_{0}\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{p}, \hat{\beta}_{1}\right)\mathclose{}} & \cdots & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_{p}\right)\mathclose{}}
\end{array}
\end{aligned}
\tag{1.16}$$

Specifically, the matrix entries represent:

- The **diagonal** entries are the **[variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance)** of the individual coefficient estimates: the entry in matrix position $(j+1, j+1)$ is ${\operatorname{Var}\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}$, for $j = 0, 1, \ldots, p$.
- The **off-diagonal** entries are the **[covariances](https://morrison-lab.github.io/pds/covariance.html#def-cov)** between pairs of coefficient estimates: the entry in matrix position $(i+1, j+1)$ is ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{i}, \hat{\beta}_{j}\right)\mathclose{}}$, for $i \neq j$.
- The matrix is [**symmetric**](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix): ${\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{i}, \hat{\beta}_{j}\right)\mathclose{}} = {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{j}, \hat{\beta}_{i}\right)\mathclose{}}$.

The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) give an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}$ of this matrix, which has the same layout. In R, [`vcov()`](https://rdrr.io/r/stats/vcov.html) prints it.

> **NOTE:**
>
> **Example 1.5 (Covariance matrix of the birthweight coefficients)**
>
> The [interaction model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) of birthweight has four [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), so the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of its [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= {(\hat{\beta}_0, \hat{\beta}_M, \hat{\beta}_A, \hat{\beta}_{AM})}^{\top}$ has this layout:
>
> $$\begin{aligned}
> &\operatorname{Cov}(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}) =
> \\
> &\begin{array}{c|cccc}
> & \hat{\beta}_0 & \hat{\beta}_M & \hat{\beta}_A & \hat{\beta}_{AM}
> \\
> \hline
> \hat{\beta}_0 & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_0\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_0, \hat{\beta}_M\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_0, \hat{\beta}_A\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_0, \hat{\beta}_{AM}\right)\mathclose{}}
> \\
> \hat{\beta}_M & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_M, \hat{\beta}_0\right)\mathclose{}} & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_M\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_M, \hat{\beta}_A\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_M, \hat{\beta}_{AM}\right)\mathclose{}}
> \\
> \hat{\beta}_A & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_A, \hat{\beta}_0\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_A, \hat{\beta}_M\right)\mathclose{}} & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_A\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_A, \hat{\beta}_{AM}\right)\mathclose{}}
> \\
> \hat{\beta}_{AM} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{AM}, \hat{\beta}_0\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{AM}, \hat{\beta}_M\right)\mathclose{}} & {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_{AM}, \hat{\beta}_A\right)\mathclose{}} & {\operatorname{Var}\mathopen{}\left(\hat{\beta}_{AM}\right)\mathclose{}}
> \end{array}
> \end{aligned}
> \tag{1.17}$$
>
> [Table 1.1](#tbl-vcov) shows the estimate of this [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_lm2 |>
> >   vcov() |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > |             | (Intercept) |  sexmale |      age | sexmale:age |
> > |:------------|------------:|---------:|---------:|------------:|
> > | (Intercept) |     1353968 | -1353968 | -34871.0 |    34870.97 |
> > | sexmale     |    -1353968 |  2596387 |  34871.0 |   -67210.97 |
> > | age         |      -34871 |    34871 |    899.9 |     -899.90 |
> > | sexmale:age |       34871 |   -67211 |   -899.9 |     1743.55 |
> >
> > Table 1.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)
>
> The [square roots](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [diagonal entries](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) are the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the coefficient estimates:
>
> Show R code
>
> ``` downlit
> bw_lm2 |>
>   vcov() |>
>   diag() |>
>   sqrt()
> #> (Intercept)     sexmale         age sexmale:age 
> #>   1163.6015   1611.3309     29.9983     41.7558
> ```
>
> [Table 1.2](#tbl-mod-intx) shows the same standard errors, with the [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) that they give. So we can compute confidence intervals, [hypothesis tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests), and p-values exactly as in the one-variable case.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_lm2 |>
> >   parameters() |>
> >   print_md()
> > ```
> >
> > | Parameter        | Coefficient |   SE    |       95% CI        | t(20) |    p    |
> > |:-----------------|:-----------:|:-------:|:-------------------:|:-----:|:-------:|
> > | (Intercept)      |  -2141.67   | 1163.60 | (-4568.90, 285.56)  | -1.84 |  0.081  |
> > | sex (male)       |   872.99    | 1611.33 | (-2488.18, 4234.17) | 0.54  |  0.594  |
> > | age              |   130.40    |  30.00  |   (67.82, 192.98)   | 4.35  | \< .001 |
> > | sex (male) × age |   -18.42    |  41.76  |  (-105.52, 68.68)   | -0.44 |  0.664  |
> >
> > Table 1.2: [Coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

### 1.2.3 Wald tests and confidence intervals

In [Gaussian linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form), the [ordinary least squares estimates](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\beta}_{j}$ are exactly [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) for any [sample size](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). See also the [table of Gaussian vs. MLE-based tests](https://morrison-lab.github.io/sds/intro-MLEs.html#tbl-gaussian-vs-mle-tests).

#### Wald test statistic

To [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) $H_0: \beta_{j} = \beta_{j,0}$ (typically $\beta_{j,0} = 0$), we use the $t$-statistic:

$$t_j = \frac{\hat{\beta}_{j} - \beta_{j,0}}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}}
\tag{1.18}$$

Under $H_0$, this [statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) has [exactly a](https://morrison-lab.github.io/sds/linear-regression-inference.html#thm-coef-t-distribution) $t$ distribution:

$$t_j \sim t_{n- p^{*}}
\tag{1.19}$$

Here $n$ is the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and $p^{*}$ is the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) included.

#### Confidence intervals for regression coefficients

Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of that $t$ distribution. The ends of the 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for $\beta_{j}$ are:

$$\hat{\beta}_{j} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_{j}\right)\mathclose{}}
\tag{1.20}$$

This [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) [contains](https://morrison-lab.github.io/sds/linear-regression-inference.html#thm-coef-ci-coverage) $\beta_{j}$ with probability 0.95.

#### In R

In R, [`parameters()`](https://easystats.github.io/parameters/reference/model_parameters.html) from the `parameters` package automatically computes [Wald tests](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), as in [Table 1.3](#tbl-bw-wald-tests).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm2 |>
>   parameters() |>
>   print_md(
>     include_reference = TRUE
>   )
> ```
>
> | Parameter        | Coefficient |   SE    |       95% CI        | t(20) |    p    |
> |:-----------------|:-----------:|:-------:|:-------------------:|:-----:|:-------:|
> | (Intercept)      |  -2141.67   | 1163.60 | (-4568.90, 285.56)  | -1.84 |  0.081  |
> | sex (female)     |    0.00     |         |                     |       |         |
> | sex (male)       |   872.99    | 1611.33 | (-2488.18, 4234.17) | 0.54  |  0.594  |
> | age              |   130.40    |  30.00  |   (67.82, 192.98)   | 4.35  | \< .001 |
> | sex (male) × age |   -18.42    |  41.76  |  (-105.52, 68.68)   | -0.44 |  0.664  |
>
> Table 1.3: [Wald tests](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) and 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between sex and gestational age, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

[Example 1.6](#exm-bw-wald-p-value) and [Example 1.7](#exm-bw-wald-ci) compute the numbers for the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) by hand.

> **NOTE:**
>
> **Example 1.6 (P-value of the interaction coefficient, by hand)** We [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) $H_0: \beta_{AM} = 0$ for the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{AM}$ of the `birthweight` model `bw_lm2`. The test needs the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error), and the model’s [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist):
>
> Show R code
>
> ``` downlit
> coef_table <- bw_lm2 |> summary() |> coef()
> intxn_row <- coef_table["sexmale:age", ]
> beta_hat <- intxn_row[["Estimate"]]
> se_hat <- intxn_row[["Std. Error"]]
> dfresid <- bw_lm2$df.residual
> c(estimate = beta_hat, std_error = se_hat, df = dfresid)
> #>  estimate std_error        df 
> #>  -18.4172   41.7558   20.0000
> ```
>
> The $t$-statistic divides the estimate by its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):
>
> $$\begin{aligned}
> t_{AM}
> &= \frac{\hat{\beta}_{AM} - 0}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_{AM}\right)\mathclose{}}}
> && \text{(} t \text{-statistic for } \beta_{AM} = 0 \text{)}
> \\
> &= \frac{-18.417}{41.756}
> && \text{(substitute the estimates)}
> \\
> &\approx -0.441
> && \text{(divide)}
> \end{aligned}
> \tag{1.21}$$
>
> The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is [twice a tail probability](https://morrison-lab.github.io/sds/linear-regression-inference.html#thm-coef-t-test-p-value) of the $t$ distribution:
>
> Show R code
>
> ``` downlit
> t_stat <- beta_hat / se_hat
> t_size <- abs(t_stat)
> pval_t <- 2 * pt(t_size, df = dfresid, lower.tail = FALSE)
> pval_t
> #> [1] 0.663893
> ```
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(\mathopen{}\left|T_{20}\right|\mathclose{} \ge \mathopen{}\left|t_{AM}\right|\mathclose{}\right)\mathclose{}}
> &= 2 \, {\Pr\mathopen{}\left(T_{20} \ge 0.441\right)\mathclose{}}
> \\ &\quad \text{(the density is symmetric around 0)}
> \\
> &\approx 0.664
> \\ &\quad \text{(compute with } \texttt{pt()} \text{)}
> \end{aligned}
> \tag{1.22}$$
>
> [Figure 1.2](#fig-bw-wald-p-value) shows this [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) as a shaded area.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > t_args <- list(df = dfresid)
> > lower_tail <- c(-4, -t_size)
> > upper_tail <- c(t_size, 4)
> > ggplot() +
> >   xlim(-4, 4) +
> >   stat_function(
> >     fun = dt, args = t_args, xlim = lower_tail,
> >     geom = "area", fill = "#0072B2", alpha = 0.5
> >   ) +
> >   stat_function(
> >     fun = dt, args = t_args, xlim = upper_tail,
> >     geom = "area", fill = "#0072B2", alpha = 0.5
> >   ) +
> >   stat_function(fun = dt, args = t_args) +
> >   labs(x = "Value of the t-statistic", y = "Density")
> > ```
> >
> > [![Bell-shaped curve centered at 0. The two tails beyond the observed statistic are shaded.](linear-models-inference_files/figure-html/bw-wald-p-value-plot-1.png)](linear-models-inference_files/figure-html/bw-wald-p-value-plot-1.png "Figure 1.2: Density of the t distribution with 20 degrees of freedom, with the p-value of the interaction coefficient shaded")
> >
> > Figure 1.2: [Density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) of the $t$ distribution with 20 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist), with the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) shaded
>
> The result matches the p-value in [Table 1.3](#tbl-bw-wald-tests).

> **NOTE:**
>
> **Example 1.7 (Confidence interval of the interaction coefficient, by hand)**
>
> The 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) in [Example 1.6](#exm-bw-wald-p-value) needs a [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution:
>
> Show R code
>
> ``` downlit
> q_t_upper <- qt(0.975, df = dfresid)
> ci_radius_t <- se_hat * q_t_upper
> c(
>   quantile = q_t_upper,
>   lower = beta_hat - ci_radius_t,
>   upper = beta_hat + ci_radius_t
> )
> #>   quantile      lower      upper 
> #>    2.08596 -105.51835   68.68387
> ```
>
> The two ends match the confidence interval in [Table 1.3](#tbl-bw-wald-tests).

> **NOTE:**
>
> **Example 1.8 (Gaussian approximation for the interaction coefficient)**
>
> For large [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), the $t$ distribution is close to the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal). [Table 1.4](#tbl-bw-wald-gaussian) repeats [Example 1.6](#exm-bw-wald-p-value) and [Example 1.7](#exm-bw-wald-ci) with the [standard Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) in place of the $t$ distribution.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > q_z_upper <- qnorm(0.975)
> > pval_z <- 2 * pnorm(t_size, lower.tail = FALSE)
> > column_names <- c(
> >   "Distribution", "P-value", "0.975 quantile", "Lower end", "Upper end"
> > )
> > tribble(
> >   ~distribution, ~p_value, ~quantile,
> >   "t", pval_t, q_t_upper,
> >   "Standard Gaussian", pval_z, q_z_upper
> > ) |>
> >   mutate(
> >     lower = beta_hat - se_hat * quantile,
> >     upper = beta_hat + se_hat * quantile
> >   ) |>
> >   knitr::kable(digits = 3, col.names = column_names)
> > ```
> >
> > | Distribution      | P-value | 0.975 quantile | Lower end | Upper end |
> > |:------------------|--------:|---------------:|----------:|----------:|
> > | t                 |   0.664 |          2.086 |  -105.518 |    68.684 |
> > | Standard Gaussian |   0.659 |          1.960 |  -100.257 |    63.423 |
> >
> > Table 1.4: [P-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) and 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) from two [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution)
>
> The [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is narrower, because the [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) is less than the $t$ quantile. With 20 [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist), the two [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) differ by 0.005.

### 1.2.4 Statistical significance versus practical importance

A small $p$-value says that an estimated slope is distinguishable from zero. It does not say that the slope is large enough to matter. With enough data, the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_{1}$ shrinks toward zero, so even a tiny true slope becomes [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant).

> **NOTE:**
>
> **Example 1.9 (A statistically significant but negligible slope)**
>
> We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) $n= 10^6$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) from this model:
>
> $$\begin{aligned}
> X_i &\sim {\operatorname{N}\mathopen{}\left(0, 1\right)\mathclose{}}
> \\
> Y_i \mid X_i &\sim {\operatorname{N}\mathopen{}\left(0.01 X_i, 1\right)\mathclose{}} % <!-- check-hardcoded-values: allow: the model states the slope that the code simulates -->
> \end{aligned}
> \tag{1.23}$$
>
> So the true [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) is $\beta_{1} = 0.01$. A one-unit increase in $X$ is one [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of $X$. It changes the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ by 0.01 standard deviations of the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise).
>
> Show R code
>
> ``` downlit
> set.seed(571)
> n_sim <- 1e6
> beta1_true <- 0.01
> x_sim <- rnorm(n_sim)
> y_sim <- rnorm(n_sim, mean = beta1_true * x_sim, sd = 1)
> lm_tiny <- lm(y_sim ~ x_sim)
> tiny_coef <- summary(lm_tiny)$coefficients["x_sim", ]
> tiny_ci <- confint(lm_tiny)["x_sim", ]
> tiny_r2 <- summary(lm_tiny)$r.squared
> tiny_coef
> #>    Estimate  Std. Error     t value    Pr(>|t|) 
> #> 1.10143e-02 9.98920e-04 1.10262e+01 2.86756e-28
> tiny_ci
> #>      2.5 %     97.5 % 
> #> 0.00905644 0.01297214
> tiny_r2
> #> [1] 0.000121563
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) slope is 0.0110 ([standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) 0.0010), with a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) of (0.0091, 0.0130) and $p < 0.001$. We reject the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $H_0: \beta_{1} = 0$, yet the model explains 0.012% of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$. The confidence interval tells the same story: it excludes zero, and every value in it is tiny.

> **NOTE:**
>
> **Example 1.10 (The same slope is rarely significant in a smaller sample)**
>
> Suppose that we take only $n= 10^4$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) from the model in [Example 1.9](#exm-tiny-slope). The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of $\hat{\beta}_{1}$ is then about $1 / \sqrt{n}$, because $X$ and the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) both have [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 1. This code approximates the [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) of a 5% [level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of $H_0: \beta_{1} = 0$:
>
> Show R code
>
> ``` downlit
> n_small <- 1e4
> se_small <- 1 / sqrt(n_small)
> z_small <- beta1_true / se_small
> power_upper <- pnorm(1.96 - z_small, lower.tail = FALSE)
> power_lower <- pnorm(-1.96 - z_small)
> power_small <- power_upper + power_lower
> c(se = se_small, power = power_small)
> #>       se    power 
> #> 0.010000 0.170066
> ```
>
> The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is as large as the true [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope). The slope is [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) in only about 17% of [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of this size.

> **NOTE:**
>
> *Remark 1.1* (Significance is not importance). Statistical significance depends on the sample size as well as on the size of the effect. When we report a slope, we should report the estimate and its confidence interval, and judge whether the values in the interval are large enough to matter in the scientific setting, not only whether the interval excludes zero.

### 1.2.5 Results described as “trending toward significance”

Some reports say that a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) slightly over 0.05 is “trending toward significance”. This phrase suggests that more [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) would push the p-value under 0.05.

> **NOTE:**
>
> **Example 1.11 (A p-value of 0.08 after doubling the sample size)**
>
> Show R code
>
> ``` downlit
> p_first <- 0.08
> z_first <- qnorm(1 - p_first / 2)
>
> prob_p_below <- function(cutoff, slope_z) {
>   z_cut <- qnorm(1 - cutoff / 2)
>   pnorm(z_cut, mean = (z_first + slope_z) / sqrt(2), sd = sqrt(1 / 2),
>         lower.tail = FALSE) +
>     pnorm(-z_cut, mean = (z_first + slope_z) / sqrt(2), sd = sqrt(1 / 2))
> }
> trend_probs <- tibble::tibble(
>   truth = c("True slope is\nzero", "True slope equals\nthe estimate"),
>   slope_z = c(0, z_first),
>   significant = prob_p_below(0.05, slope_z),
>   larger = 1 - prob_p_below(p_first, slope_z),
>   between = 1 - significant - larger
> )
> pct <- function(x) paste0(round(100 * x), "%")
> ```
>
> Suppose a large study [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) with a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.08. We then take a second [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the same size and design, and estimate the slope from both samples together.
>
> Call the two separate estimates $\hat{\beta}_{(1)}$ and $\hat{\beta}_{(2)}$. With large samples of the same design, they have about the same [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) $s$, so their [z-statistics](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) are $z_1 \stackrel{\text{def}}{=}\hat{\beta}_{(1)} / s$ and $z_2 \stackrel{\text{def}}{=}\hat{\beta}_{(2)} / s$. The combined estimate is the average of the two, and its standard error is $s / \sqrt{2}$. Its z-statistic is:
>
> $$\begin{aligned}
> z
> &\stackrel{\text{def}}{=}\frac{\mathopen{}\left(\hat{\beta}_{(1)} + \hat{\beta}_{(2)}\right)\mathclose{} / 2}{s / \sqrt{2}}
> \\
> &= \frac{\sqrt{2}}{2} \cdot \frac{\hat{\beta}_{(1)} + \hat{\beta}_{(2)}}{s}
> && \text{(rearrange)}
> \\
> &= \frac{1}{\sqrt{2}} \cdot \frac{\hat{\beta}_{(1)} + \hat{\beta}_{(2)}}{s}
> && \text{(} \sqrt{2} / 2 = 1 / \sqrt{2} \text{)}
> \\
> &= \frac{1}{\sqrt{2}} \cdot \mathopen{}\left(\frac{\hat{\beta}_{(1)}}{s} + \frac{\hat{\beta}_{(2)}}{s}\right)\mathclose{}
> && \text{(split the fraction)}
> \\
> &= \frac{z_1 + z_2}{\sqrt{2}}
> && \text{(definitions)}
> \end{aligned}
> \tag{1.24}$$
>
> The first p-value gives $z_1 = 1.75$. The second z-statistic is approximately [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 1, and its mean is the true slope divided by $s$.
>
> [Figure 1.3](#fig-trending-significance) shows where the new p-value can land. If the true slope is zero, the p-value gets larger 77% of the time, and it falls below 0.05 only 15% of the time. Even if the first estimate was exactly right, the new p-value is still at least 0.05 in 23% of samples.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > trend_probs |>
> >   tidyr::pivot_longer(
> >     cols = c(significant, between, larger),
> >     names_to = "result",
> >     values_to = "chance"
> >   ) |>
> >   dplyr::mutate(
> >     result = factor(
> >       result,
> >       levels = c("larger", "between", "significant"),
> >       labels = c("Above 0.08", "0.05 to 0.08", "Below 0.05")
> >     )
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = chance, y = truth, fill = result) +
> >   ggplot2::geom_col() +
> >   ggplot2::scale_x_continuous(labels = scales::label_percent()) +
> >   ggplot2::scale_fill_viridis_d(
> >     guide = ggplot2::guide_legend(reverse = TRUE)
> >   ) +
> >   ggplot2::labs(x = "Chance", y = NULL, fill = "New p-value") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two stacked horizontal bars that show the chance of each result for the new p-value. If the true slope is zero, about three quarters of the bar is a larger p-value than 0.08, and about one sixth is a p-value below 0.05. If the true slope equals the estimate, about three quarters of the bar is a p-value below 0.05, and about one sixth is a larger p-value than 0.08. A thin segment between them is a p-value from 0.05 to 0.08.](linear-models-inference_files/figure-html/trending-significance-plot-1.png)](linear-models-inference_files/figure-html/trending-significance-plot-1.png "Figure 1.3: More data can move a p-value of 0.08 in either direction. Each bar shows the chances for the p-value after doubling the sample size.")
> >
> > Figure 1.3: More [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can move a [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) of 0.08 in either direction. Each bar shows the chances for the p-value after doubling the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) size.

> **NOTE:**
>
> *Remark 1.2* (Better ways to report a p-value slightly over 0.05).
>
> One [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) has no direction, so it cannot be “trending” anywhere. With more [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) tends to get closer to the true slope. If the true slope is negligible, then the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is really trending toward a negligible effect.
>
> We can report the estimate and its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) instead, and say which slopes in it would matter in the scientific setting.

## 1.3 Inference for predicted means

> **NOTE:**
>
> **Exercise 1.1** In a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}$.
>
> Derive a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$.

> **NOTE:**
>
> *Solution 1.1*. According to [Theorem 1.2](#thm-ols-mean-cov), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so $\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is centered at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} = \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$. It is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), which are jointly [Gaussian](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn), so it is also [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal).
>
> Dividing its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) by its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) gives a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with a $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist) [\[2, p. 56\]](#ref-dunn2018generalized):
>
> $$\frac{{\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}} \sim t_{n- p^{*}}
> \tag{1.25}$$
>
> Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of that distribution. Then:
>
> $$\begin{aligned}
> 0.95
> &= {\Pr\mathopen{}\left(\frac{{\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(the } t \text{ distribution is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by the estimated standard error)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by } -1 \text{; the interval is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \in \hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(add the estimated mean)}
> \end{aligned}
> \tag{1.26}$$
>
> A 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is therefore:
>
> $$\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \tag{1.27}$$
>
> This [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) needs no transformation, because the mean is itself a linear combination of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> **Theorem 1.3 (A 95% interval for a mean is the estimate plus or minus a** $t$ quantile times its standard error) In a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}$. Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist).
>
> The [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) from the estimated mean minus ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ estimated standard errors to the estimated mean plus the same amount is a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = {{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$:
>
> $${\Pr\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \in \hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}\right)\mathclose{}} = 0.95 \tag{1.28}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.1](#exr-ci-mean), worked in [Solution 1.1](#sol-ci-mean).

> **NOTE:**
>
> **Example 1.12 (Confidence interval for the mean birthweight of 40-week males)**
>
> For the `birthweight` model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) (`bw_lm2`), this code applies [Theorem 1.3](#thm-ci-mean) at sex male and gestational age 40 weeks, and compares the result with the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from [`predict()`](https://rdrr.io/r/stats/predict.html):
>
> Show R code
>
> ``` downlit
> ex_new <- data.frame(sex = "male", age = 40)
> ex_pred <- predict(bw_lm2, newdata = ex_new, se.fit = TRUE)
> ex_tcrit <- qt(0.975, df = bw_lm2$df.residual)
> ex_ci <- round(ex_pred$fit + c(-1, 1) * ex_tcrit * ex_pred$se.fit, 1)
> ex_mean <- round(ex_pred$fit[[1]], 1)
> ex_ci_predict <- bw_lm2 |>
>   predict(newdata = ex_new, interval = "confidence") |>
>   round(1)
> c(estimate = ex_mean, lower = ex_ci[1], upper = ex_ci[2])
> #> estimate    lower    upper 
> #>   3210.6   3062.2   3359.0
> ex_ci_predict
> #>      fit    lwr  upr
> #> 1 3210.6 3062.2 3359
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is 3210.6 g, with 95% confidence interval $\mathopen{}\left[3062.2, 3359.0\right]\mathclose{}$. [`predict()`](https://rdrr.io/r/stats/predict.html) gives the same [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).

> **NOTE:**
>
> **Exercise 1.2** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated coefficient vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$, and let $\hat{\Sigma}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\Sigma$. Let ${\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.
>
> Express the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}$ in terms of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\hat{\Sigma}$.

> **NOTE:**
>
> *Solution 1.2*. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $${{\color{green}{{\operatorname{SE}\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}} =
> \sqrt{{{\color{red}{{\operatorname{Var}\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}}}
> \tag{1.29}$$
>
> Since ${\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), the [variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) result gives:
>
> $$\begin{aligned}
> {{\color{red}{{\operatorname{Var}\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}}
> &= {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> && \text{(estimated mean)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> && \text{(variance of a linear combination)}
> \\
> &= {{\color{red}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> && \text{(notation } \Sigma= {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{1.30}$$
>
> Next, we write [Equation 1.30](#eq-var-mean) without matrix-vector notation. The [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) start at 0, where $x_0 = 1$ belongs to the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). [Row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) and [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) 1 of $\Sigma$ belong to the intercept term too, so the entry for $\hat{\beta}_j$ and $\hat{\beta}_k$ is $\Sigma_{j+1,k+1}$.
>
> $$\begin{aligned}
> {{\color{red}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> &= \sum_{j=0}^{p}\sum_{k=0}^{p} x_j \Sigma_{j+1,k+1} x_k
> && \text{(matrix multiplication)}
> \\
> &= {{\color{red}{\sum_{j=0}^{p}\sum_{k=0}^{p} x_j {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_j,\hat{\beta}_k\right)\mathclose{}} x_k}}}
> && \text{(entries of } \Sigma\text{)}
> \end{aligned}
> \tag{1.31}$$
>
> We do not know $\Sigma$, so we replace it in [Equation 1.30](#eq-var-mean) with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\Sigma}$:
>
> $${{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}}
> = {{\color{orange}{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}
> \tag{1.32}$$
>
> Then [Equation 1.29](#eq-se-sqrt-var-mean) gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):
>
> $$\begin{aligned}
> {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}}
> &= \sqrt{{{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}}}
> && \text{(take the square root)}
> \\
> &= {{\color{teal}{\sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}
> && \text{(substitute the estimated variance)}
> \end{aligned}
> \tag{1.33}$$

> **NOTE:**
>
> **Theorem 1.4 (The estimated standard error of a predicted mean is the square root of a quadratic form)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), let $\hat{\Sigma}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [estimated coefficient vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Let ${\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}$ is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left({\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right)\mathclose{}}}}} =
> {{\color{teal}{\sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}}}
> \tag{1.34}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.2](#exr-se-mean), worked in [Solution 1.2](#sol-se-mean).

> **NOTE:**
>
> **Example 1.13 (Standard error of the mean birthweight of 40-week boys)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), a boy born at 40 weeks has the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1, 40, 40)}^{\top}$: the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept), male, age, and their product.
>
> Show R code
>
> ``` downlit
> se_mean_x <- c(1, 1, 40, 40)
> se_mean_var <- drop(t(se_mean_x) %*% vcov(bw_lm2) %*% se_mean_x)
> se_mean_predict <- predict(
>   bw_lm2,
>   newdata = data.frame(sex = "male", age = 40),
>   se.fit = TRUE
> )$se.fit
> se_mean <- sqrt(se_mean_var)
> c(by_hand = se_mean[[1]], predict = se_mean_predict[[1]])
> #> by_hand predict 
> #> 71.1471 71.1471
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is 5062 g$^2$, so the [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) is $\sqrt{5062} = 71.1$ g. [`predict()`](https://rdrr.io/r/stats/predict.html) reports the same value, 71.1 g.

### 1.3.1 Estimated means in R

In R, [`predict()`](https://rdrr.io/r/stats/predict.html) with `se.fit = TRUE` computes the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:

$${\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
\tag{1.35}$$

It also computes the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of each mean. [Table 1.5](#tbl-bw-pred-mean) uses both to compute [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(dplyr)
> ages <- c(36, 38, 40)
> new_data <- tibble(
>   age = ages,
>   sex = "male"
> )
>
> pred_mean <-
>   bw_lm2 |>
>   predict(
>     newdata = new_data,
>     se.fit = TRUE
>   )
>
> t_crit_mean <- qt(0.975, df = bw_lm2$df.residual)
>
> new_data |>
>   mutate(
>     mu_hat = pred_mean$fit,
>     se = pred_mean$se.fit,
>     ci_lower = mu_hat - t_crit_mean * se,
>     ci_upper = mu_hat + t_crit_mean * se
>   ) |>
>   knitr::kable(digits = 3)
> ```
>
> | age | sex  |  mu_hat |     se | ci_lower | ci_upper |
> |----:|:-----|--------:|-------:|---------:|---------:|
> |  36 | male | 2762.71 | 85.508 |  2584.34 |  2941.07 |
> |  38 | male | 2986.67 | 53.030 |  2876.05 |  3097.29 |
> |  40 | male | 3210.64 | 71.147 |  3062.23 |  3359.05 |
>
> Table 1.5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweights of males born at 36, 38, and 40 weeks, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), from the [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) that [`predict()`](https://rdrr.io/r/stats/predict.html) reports

Alternatively, [`predict()`](https://rdrr.io/r/stats/predict.html) with `interval = "confidence"` gives the same result, as [Table 1.6](#tbl-bw-pred-ci) shows.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> bw_lm2 |>
>   predict(
>     newdata = new_data,
>     interval = "confidence"
>   ) |>
>   cbind(new_data) |>
>   knitr::kable(digits = 3)
> ```
>
> |     fit |     lwr |     upr | age | sex  |
> |--------:|--------:|--------:|----:|:-----|
> | 2762.71 | 2584.34 | 2941.07 |  36 | male |
> | 2986.67 | 2876.05 | 3097.29 |  38 | male |
> | 3210.64 | 3062.23 | 3359.05 |  40 | male |
>
> Table 1.6: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean birthweights of males born at 36, 38, and 40 weeks, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), from [`predict()`](https://rdrr.io/r/stats/predict.html) with `interval = "confidence"`

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(sjPlot)
> bw_lm2 |>
>   plot_model(type = "pred", terms = c("age", "sex"), show.data = TRUE) +
>   theme_sjplot() +
>   theme(legend.position = "bottom")
> ```
>
> [![Scatter plot of birthweight against gestational age with one rising fitted line for each sex, each inside a shaded confidence band. The line for males is higher at every age, and the gap between the lines narrows with age. The two bands overlap, and they are widest at the youngest and oldest ages.](linear-models-inference_files/figure-html/unnamed-chunk-10-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-10-1.png "Figure 1.4: Predicted values and confidence bands for the birthweight model with interaction term")
>
> Figure 1.4: [Predicted values](../chapters/Linear-models-overview.llms.md#def-predicted-value) and confidence bands for the `birthweight` model with [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term)

### 1.3.2 Why are confidence bands narrower near the center of the data?

The confidence bands in [Figure 1.4](#fig-pred-int) are visibly narrower near the center of the gestational age range. To understand why, we first look at a model with gestational age $a$ as its only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

> **NOTE:**
>
> **Theorem 1.5 (In simple linear regression, the variance of the estimated mean grows with the squared distance from the average covariate value)** Suppose that a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$ holds for $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $a_1, \ldots, a_{n}$ that are not all equal. Let ${\bar{a}} \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^na_i$ be the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of these values, and let $S_{AA} \stackrel{\text{def}}{=}\sum_{i=1}^n{\mathopen{}\left(a_i - {\bar{a}}\right)\mathclose{}}^{2}$ be their [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums). Let $\hat{\mu}(a) = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, a)}^{\top}$. Then, given the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(\hat{\mu}(a) \mid\mathbf{X}\right)\mathclose{}}}$ of this estimated mean is:
>
> $${{\operatorname{Var}\mathopen{}\left(\hat{\mu}(a) \mid\mathbf{X}\right)\mathclose{}}}
> = {{\color{red}{\sigma^2\mathopen{}\left(\frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}\right)\mathclose{}}}}
> \tag{1.36}$$

> **NOTE:**
>
> *Proof*. First we write the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) as a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, using the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ from [Theorem 1.2](#thm-ols-mean-cov):
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(\hat{\mu}(a) \mid\mathbf{X}\right)\mathclose{}}}
> &= {{\operatorname{Var}\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(definition of } \hat{\mu}(a) \text{)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(variance of a linear combination)}
> \\
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathopen{}\left(\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> \\ &\quad \text{(covariance matrix of } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \\
> &= \sigma^2\,\underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}}_{1 \times 2}\underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}}_{2 \times 2}\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{2 \times 1}
> \\ &\quad \text{(move the scalar } \sigma^2\text{ to the front)}
> \end{aligned}
> \tag{1.37}$$
>
> *The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix).* The [rows](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) of $\mathbf{X}$ are $(1, a_i)$, so:
>
> $$\begin{aligned}
> {\mathbf{X}}^{\top} \mathbf{X}
> &= \sum_{i=1}^n\begin{pmatrix}1 \\ a_i\end{pmatrix}\begin{pmatrix}1 & a_i\end{pmatrix} % <!-- check-macro-expansions: allow: a column times a row, with age values as entries -->
> && \text{(sum over the rows of } \mathbf{X}\text{)}
> \\
> &= \sum_{i=1}^n\begin{pmatrix}1 & a_i \\ a_i & a_i^2\end{pmatrix}
> && \text{(multiply)}
> \\
> &= \begin{pmatrix}\sum_{i=1}^n1 & \sum_{i=1}^na_i \\ \sum_{i=1}^na_i & \sum_{i=1}^na_i^2\end{pmatrix}
> && \text{(sum each entry)}
> \\
> &= \begin{pmatrix}n& \sum_{i=1}^na_i \\ \sum_{i=1}^na_i & \sum_{i=1}^na_i^2\end{pmatrix}
> && \text{(} \textstyle\sum_{i=1}^n1 = n\text{)}
> \\
> &= \begin{pmatrix}n& n{\bar{a}} \\ n{\bar{a}} & \sum_{i=1}^na_i^2\end{pmatrix}
> && \text{(} \textstyle\sum_{i=1}^na_i = n{\bar{a}} \text{)}
> \end{aligned}
> \tag{1.38}$$
>
> *Its [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant).*
>
> $$\begin{aligned}
> {\det\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}
> &= n\sum_{i=1}^na_i^2 - {\mathopen{}\left(n{\bar{a}}\right)\mathclose{}}^{2}
> && \text{(determinant of a } 2 \times 2 \text{ matrix)}
> \\
> &= n\sum_{i=1}^na_i^2 - n^2{\bar{a}}^2
> && \text{(square the product)}
> \\
> &= n\mathopen{}\left(\sum_{i=1}^na_i^2 - n{\bar{a}}^2\right)\mathclose{}
> && \text{(factor out } n\text{)}
> \\
> &= n\, S_{AA}
> && \text{(expanded centered sum of squares)}
> \end{aligned}
> \tag{1.39}$$
>
> The last step is the [expansion of the centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sxx-expand). Since the $a_i$ are not all equal, $S_{AA} > 0$, so the determinant is not zero and ${\mathbf{X}}^{\top} \mathbf{X}$ is [invertible](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix). Its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is:
>
> $${\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}
> = \frac{1}{n\, S_{AA}}
> \begin{pmatrix}\sum_{i=1}^na_i^2 & -n{\bar{a}} \\ -n{\bar{a}} & n\end{pmatrix}
> \tag{1.40}$$
>
> *The [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form).* In the sixth step we substitute $\sum_{i=1}^na_i^2 = S_{AA} + n{\bar{a}}^2$, which is the same [expansion](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sxx-expand) rearranged:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
> &= \frac{1}{n\, S_{AA}}
> \begin{pmatrix}1 & a\end{pmatrix}
> \begin{pmatrix}\sum_{i=1}^na_i^2 & -n{\bar{a}} \\ -n{\bar{a}} & n\end{pmatrix}
> \begin{pmatrix}1 \\ a\end{pmatrix}
> \\ &\quad \text{(substitute)}
> \\
> &= \frac{1}{n\, S_{AA}}
> \begin{pmatrix}1 & a\end{pmatrix}
> \begin{pmatrix}\sum_{i=1}^na_i^2 - n{\bar{a}}a \\ -n{\bar{a}} + na\end{pmatrix}
> \\ &\quad \text{(multiply the matrix by } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \\
> &= \frac{\sum_{i=1}^na_i^2 - n{\bar{a}}a + a\mathopen{}\left(-n{\bar{a}} + na\right)\mathclose{}}{n\, S_{AA}}
> \\ &\quad \text{(multiply by } {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \text{)}
> \\
> &= \frac{\sum_{i=1}^na_i^2 - n{\bar{a}}a - n{\bar{a}}a + na^2}{n\, S_{AA}}
> \\ &\quad \text{(distribute } a \text{)}
> \\
> &= \frac{\sum_{i=1}^na_i^2 - 2n{\bar{a}}a + na^2}{n\, S_{AA}}
> \\ &\quad \text{(combine like terms)}
> \\
> &= \frac{S_{AA} + n{\bar{a}}^2 - 2n{\bar{a}}a + na^2}{n\, S_{AA}}
> \\ &\quad \text{(substitute } \textstyle\sum_{i=1}^na_i^2 \text{)}
> \\
> &= \frac{S_{AA} + n\mathopen{}\left(a^2 - 2{\bar{a}}a + {\bar{a}}^2\right)\mathclose{}}{n\, S_{AA}}
> \\ &\quad \text{(factor out } n\text{)}
> \\
> &= \frac{S_{AA} + n{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{n\, S_{AA}}
> \\ &\quad \text{(square of a difference)}
> \\
> &= \frac{S_{AA}}{n\, S_{AA}} + \frac{n{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{n\, S_{AA}}
> \\ &\quad \text{(split the fraction)}
> \\
> &= \frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}
> \\ &\quad \text{(simplify each fraction)}
> \end{aligned}
> \tag{1.41}$$
>
> Substituting [Equation 1.41](#eq-slr-qform) into [Equation 1.37](#eq-var-fitted-slr-qform) gives [Equation 1.36](#eq-var-fitted-slr).

> **NOTE:**
>
> **Example 1.14 (Variance of the estimated mean birthweight at three gestational ages)**
>
> We regress birthweight on gestational age alone. We then compute the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Equation 1.36](#eq-var-fitted-slr) at the average age, 1.5 weeks before it, and three weeks before it, with $\sigma^2$ replaced by its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$:
>
> Show R code
>
> ``` downlit
> bw_slr <- lm(weight ~ age, data = bw)
> age_mean <- mean(bw$age)
> s_aa <- sum((bw$age - age_mean)^2)
> slr_ages <- tibble(age = age_mean - c(0, 1.5, 3))
> slr_variances <- slr_ages |>
>   dplyr::mutate(
>     by_formula =
>       sigma(bw_slr)^2 * (1 / nrow(bw) + (age - age_mean)^2 / s_aa),
>     by_predict =
>       predict(bw_slr, newdata = slr_ages, se.fit = TRUE)$se.fit^2
>   )
> slr_variances
> ```
>
> [Equation 1.36](#eq-var-fitted-slr) agrees with [`predict()`](https://rdrr.io/r/stats/predict.html). Three weeks from the average age, the variance is 3.8 times as large as at the average age.

> **NOTE:**
>
> **Proposition 1.1 (In simple linear regression, the estimated standard error of the estimated mean grows with the distance from the average covariate value)**
>
> Suppose that the conditions of [Theorem 1.5](#thm-var-fitted-slr) hold, and that there are at least three [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Let $\hat{\sigma}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [residual](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) $\sigma$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\hat{\mu}(a)$ is $\hat{\sigma}$ times the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two terms, and only the second term depends on $a$:
>
> $${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(a)\right)\mathclose{}}
> = \hat{\sigma}\sqrt{\frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}}
> \tag{1.42}$$

> **NOTE:**
>
> *Proof*. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Equation 1.36](#eq-var-fitted-slr), with the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$ in place of $\sigma^2$:
>
> $$\begin{aligned}
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(a)\right)\mathclose{}}
> &= \sqrt{\hat{\sigma}^2 \mathopen{}\left(\frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}\right)\mathclose{}}
> && \text{(substitute } \hat{\sigma}^2 \text{ for } \sigma^2\text{)}
> \\
> &= \sqrt{\hat{\sigma}^2} \sqrt{\frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}}
> && \text{(square root of a product)}
> \\
> &= \hat{\sigma}\sqrt{\frac{1}{n} + \frac{{\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}}{S_{AA}}}
> && \text{(} \hat{\sigma}\ge 0 \text{)}
> \end{aligned}
> \tag{1.43}$$

> **NOTE:**
>
> **Corollary 1.3 (The confidence band of a simple linear regression is narrowest at the average covariate value)** Suppose that the conditions of [Proposition 1.1](#prp-se-fitted-slr) hold in a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form). Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution with $n- 2$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist). Then the 95% [confidence interval](#thm-ci-mean) for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu(a)$ is narrowest at the average [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) value. In symbols, its [half-width](https://morrison-lab.github.io/sds/inference.html#def-margin-error) at every value $a$ is at least its half-width at ${\bar{a}}$:
>
> $${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}(a)\right)\mathclose{}}
> \ge
> {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}({\bar{a}})\right)\mathclose{}}
> \tag{1.44}$$

> **NOTE:**
>
> *Proof*. The [half-width](https://morrison-lab.github.io/sds/inference.html#def-margin-error) of the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) in [Equation 1.42](#eq-se-fitted-slr) times a [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution. The quantile does not depend on $a$, so the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is narrowest where the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is smallest.
>
> Under the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) in [Equation 1.42](#eq-se-fitted-slr), only the squared [distance](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-euclidean-distance) ${\mathopen{}\left(a - {\bar{a}}\right)\mathclose{}}^{2}$ depends on $a$. This squared distance is zero at the average [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) value and positive at every other value. A larger number has a larger square root, so the standard error is smallest at the average covariate value.

> **NOTE:**
>
> **Example 1.15 (The birthweight confidence bands are narrowest at the average gestational age)** [Figure 1.5](#fig-ci-narrowest-bw) shows the regression of birthweight on gestational age alone. Its [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is narrowest at the average age, 38.5 weeks:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(bw, ggplot2::aes(x = age, y = weight)) +
> >   ggplot2::geom_point(alpha = 0.6) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, level = 0.95) +
> >   ggplot2::geom_vline(xintercept = age_mean, linetype = "dashed") +
> >   ggplot2::labs(x = "Gestational age (weeks)", y = "Birthweight (g)")
> > ```
> >
> > [![Scatterplot of birthweight in grams against gestational age in weeks, with a rising fitted line and its 95% confidence band. The band is narrowest at a dashed vertical line at the average age, and widens toward both ends.](linear-models-inference_files/figure-html/ci-narrowest-bw-plot-1.png)](linear-models-inference_files/figure-html/ci-narrowest-bw-plot-1.png "Figure 1.5: Fitted line of birthweight on gestational age, with its 95% confidence band and a dashed line at the average age")
> >
> > Figure 1.5: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) line of birthweight on gestational age, with its 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and a dashed line at the average age
>
> The [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) in [Figure 1.4](#fig-pred-int) gives each sex its own [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope), so its [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) for one sex come only from the babies of that sex. The two sexes share only the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}$. For sex $s$, with $n_s$ babies, average age ${{\bar{a}}_{s}}$, and [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) $S_{AA}^{(s)}$, the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is therefore:
>
> $${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}_s(a)\right)\mathclose{}}
> = \hat{\sigma}\sqrt{\frac{1}{n_s} + \frac{{\mathopen{}\left(a - {{\bar{a}}_{s}}\right)\mathclose{}}^{2}}{S_{AA}^{(s)}}}
> \tag{1.45}$$
>
> For boys born at 40 weeks, [Equation 1.45](#eq-se-fitted-by-sex) and [`predict()`](https://rdrr.io/r/stats/predict.html) give the same value:
>
> Show R code
>
> ``` downlit
> boys_ages <- bw$age[bw$sex == "male"]
> boys_saa <- sum((boys_ages - mean(boys_ages))^2)
> c(
>   by_formula = sigma(bw_lm2) *
>     sqrt(1 / length(boys_ages) + (40 - mean(boys_ages))^2 / boys_saa),
>   by_predict = predict(
>     bw_lm2,
>     newdata = data.frame(sex = "male", age = 40),
>     se.fit = TRUE
>   )$se.fit
> )
> #> by_formula by_predict 
> #>    71.1471    71.1471
> ```
>
> So each of the two bands is narrowest at the average age for its own sex: 38.3 weeks for boys and 38.8 weeks for girls.

> **NOTE:**
>
> **Proposition 1.2 (The fitted line of a simple linear regression passes through the point of averages)** Suppose that a [simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) by [ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) to $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $a_1, \ldots, a_{n}$ that are not all equal. Let ${\bar{a}}$ and ${\bar{y}}$ be the [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the covariate values and of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). At the average covariate value, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\hat{\mu}({\bar{a}})$ is the average outcome:
>
> $$\hat{\mu}({\bar{a}}) = {\bar{y}}
> \tag{1.46}$$

> **NOTE:**
>
> *Proof*. Let $\hat{\beta}_0$ and $\hat{\beta}_A$ be the [estimated](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope). According to the [closed-form estimates](https://morrison-lab.github.io/sds/correlation-regression.html#thm-ols-slr), $\hat{\beta}_0 = {\bar{y}}- \hat{\beta}_A {\bar{a}}$:
>
> $$\begin{aligned}
> \hat{\mu}({\bar{a}})
> &= \hat{\beta}_0 + \hat{\beta}_A {\bar{a}}
> && \text{(estimated mean at } a = {\bar{a}} \text{)}
> \\
> &= {\bar{y}}- \hat{\beta}_A {\bar{a}} + \hat{\beta}_A {\bar{a}}
> && \text{(substitute } \hat{\beta}_0 \text{)}
> \\
> &= {\bar{y}}
> && \text{(} {-\hat{\beta}_A {\bar{a}}} + \hat{\beta}_A {\bar{a}} = 0 \text{)}
> \end{aligned}
> \tag{1.47}$$

> **NOTE:**
>
> **Example 1.16 (The birthweight line passes through the point of averages)**
>
> This code compares the average birthweight with the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) birthweight at the average gestational age, from the [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of birthweight on gestational age alone:
>
> Show R code
>
> ``` downlit
> weight_mean <- mean(bw$weight)
> mean_age_row <- data.frame(age = age_mean)
> estimate_at_mean_age <- predict(bw_slr, newdata = mean_age_row)
> estimate_value <- unname(estimate_at_mean_age)
> c(average = weight_mean, estimate = estimate_value)
> #>  average estimate 
> #>  2967.67  2967.67
> ```
>
> As [Proposition 1.2](#prp-slr-line-through-means) states, the two numbers are equal: 2968 grams.

Intuitively, the fitted line is “anchored” at the center of the data: according to [Proposition 1.2](#prp-slr-line-through-means), the line passes exactly through $({\bar{a}}, {\bar{y}})$, whose coordinates are the two [sample means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), so the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean at ${\bar{a}}$ is relatively stable across different [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Moving away from ${\bar{a}}$, small changes in the estimated slope cause the fitted line to “pivot” around that anchor, producing larger changes in the predicted mean the further $a$ is from ${\bar{a}}$.

The [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) near $a$ does not explain the shape of the band. In [Equation 1.42](#eq-se-fitted-slr), the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) enter only through their number $n$, their average ${\bar{a}}$, the [centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) $S_{AA}$, and the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}$. [Example 1.17](#exm-ci-narrowest-no-data) shows a band that is narrowest where there are no observations. The shape depends on the assumption that the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is a line, which lets observations at every age inform the estimate at $a$. A method without that assumption, such as [local regression](../chapters/generalized-additive-models.llms.md#def-local-regression), needs observations near $a$.

> **NOTE:**
>
> **Example 1.17 (A confidence band can be narrowest where there are no observations)** We remove the babies born at 38 or 39 weeks, and refit the [regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of birthweight on gestational age. [Figure 1.6](#fig-ci-narrowest-no-data) shows the new [fitted line](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) and its [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_gap <- bw |> dplyr::filter(!(age %in% 38:39))
> > gap_mean <- mean(bw_gap$age)
> > ggplot2::ggplot(bw_gap, ggplot2::aes(x = age, y = weight)) +
> >   ggplot2::geom_point(alpha = 0.6) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, level = 0.95) +
> >   ggplot2::geom_vline(xintercept = gap_mean, linetype = "dashed") +
> >   ggplot2::labs(x = "Gestational age (weeks)", y = "Birthweight (g)")
> > ```
> >
> > [![Scatterplot of birthweight in grams against gestational age in weeks, with no points between 37 and 40 weeks. The 95% confidence band of the fitted line is narrowest at a dashed vertical line inside that gap.](linear-models-inference_files/figure-html/ci-narrowest-no-data-plot-1.png)](linear-models-inference_files/figure-html/ci-narrowest-no-data-plot-1.png "Figure 1.6: Fitted line of birthweight on gestational age without the babies born at 38 or 39 weeks, with its 95% confidence band and a dashed line at the average age")
> >
> > Figure 1.6: [Fitted line](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of birthweight on gestational age without the babies born at 38 or 39 weeks, with its 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and a dashed line at the average age
>
> This code compares the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) at the average age with the one at 40 weeks:
>
> Show R code
>
> ``` downlit
> gap_fit <- lm(weight ~ age, data = bw_gap)
> two_ages <- c(gap_mean, 40)
> gap_rows <- tibble::tibble(age = two_ages)
> gap_predictions <- predict(gap_fit, newdata = gap_rows, se.fit = TRUE)
> gap_se <- unname(gap_predictions$se.fit)
> # count the babies less than one week from each age
> weeks_from_mean <- abs(bw_gap$age - gap_mean)
> weeks_from_40 <- abs(bw_gap$age - 40)
> near_mean <- sum(weeks_from_mean < 1)
> near_40 <- sum(weeks_from_40 < 1)
> babies_nearby <- c(near_mean, near_40)
> tibble::tibble(
>   age = two_ages,
>   babies_nearby = babies_nearby,
>   standard_error = gap_se
> )
> ```
>
> No baby in these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) was born less than one week from the average age, 38.6 weeks. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) there is 50 grams. It is 59 grams at 40 weeks, where there are 8 babies.

## 1.4 Inference for differences in means

> **NOTE:**
>
> **Exercise 1.3** In a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}$.
>
> Derive a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the difference in means $\Delta\mu= \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$.

> **NOTE:**
>
> *Solution 1.3*. The steps match those of [Solution 1.1](#sol-ci-mean), with $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ in place of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$.
>
> According to [Theorem 1.2](#thm-ols-mean-cov), $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, so $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is centered at $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} = \Delta\mu$. It is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), which are jointly [Gaussian](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn), so it is also [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal).
>
> Dividing its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) by its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) gives a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with a $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist):
>
> $$\frac{{\mathopen{}\left(\widehat{\Delta\mu} - \Delta\mu\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}} \sim t_{n- p^{*}}
> \tag{1.48}$$
>
> Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of that distribution. Then:
>
> $$\begin{aligned}
> 0.95
> &= {\Pr\mathopen{}\left(\frac{{\mathopen{}\left(\widehat{\Delta\mu} - \Delta\mu\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(the } t \text{ distribution is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\widehat{\Delta\mu} - \Delta\mu\right)\mathclose{}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by the estimated standard error)}
> \\ &= {\Pr\mathopen{}\left({\mathopen{}\left(\Delta\mu - \widehat{\Delta\mu}\right)\mathclose{}} \in 0 \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(multiply by } -1 \text{; the interval is symmetric around 0)}
> \\ &= {\Pr\mathopen{}\left(\Delta\mu\in \widehat{\Delta\mu} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(add the estimated difference)}
> \end{aligned}
> \tag{1.49}$$
>
> A 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is therefore:
>
> $$\widehat{\Delta\mu} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}} \tag{1.50}$$

> **NOTE:**
>
> **Theorem 1.6 (A 95% interval for a difference in means is the estimate plus or minus a** $t$ quantile times its standard error) In a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) with $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), suppose that the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [ordinary least squares estimate](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) of the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Let $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, with [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}$. Let ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ be the 0.975 [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist).
>
> The [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) from the estimated difference minus ${\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}}$ estimated standard errors to the estimated difference plus the same amount is a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the difference in means $\Delta\mu= \mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$:
>
> $${\Pr\mathopen{}\left(\Delta\mu\in \widehat{\Delta\mu} \pm {\mathbb{Q}\mathopen{}\left(0.975\right)\mathclose{}} \cdot{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}\right)\mathclose{}} = 0.95 \tag{1.51}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.3](#exr-ci-diff-means), worked in [Solution 1.3](#sol-ci-diff-means).

> **NOTE:**
>
> **Example 1.18 (Confidence interval for the male-female birthweight difference at 40 weeks)**
>
> For the `birthweight` model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) (`bw_lm2`), this code applies [Theorem 1.6](#thm-ci-diff-means) to the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between males and females at 40 weeks, using the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). As a check, it refits the model with age centered at 40 weeks, where the `sex` coefficient equals this difference:
>
> Show R code
>
> ``` downlit
> ex_sexes <- c("female", "male")
> ex_sex_levels <- levels(bw$sex)
> ex_pair <- data.frame(sex = ex_sexes, age = 40) |>
>   transform(sex = factor(sex, levels = ex_sex_levels))
> ex_design <- terms(bw_lm2) |>
>   delete.response() |>
>   model.matrix(data = ex_pair)
> ex_delta_x <- ex_design[2, ] - ex_design[1, ]
> ex_diff_exact <- sum(ex_delta_x * coef(bw_lm2))
> ex_se <- sqrt(drop(t(ex_delta_x) %*% vcov(bw_lm2) %*% ex_delta_x))
> ex_tcrit <- qt(0.975, df = bw_lm2$df.residual)
> ex_ci <- round(ex_diff_exact + c(-1, 1) * ex_tcrit * ex_se, 1)
> ex_diff <- round(ex_diff_exact, 1)
>
> ex_bw_centered <- transform(bw, age_c = age - 40)
> ex_fit_centered <- lm(weight ~ sex + age_c + sex:age_c, data = ex_bw_centered)
> ex_ci_refit <- confint(ex_fit_centered)["sexmale", ] |> round(1)
> rbind(ex_ci, ex_ci_refit)
> #>             2.5 % 97.5 %
> #> ex_ci       -63.6  336.2
> #> ex_ci_refit -63.6  336.2
> ```
>
> The estimated difference is 136.3 g, with 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) $\mathopen{}\left[-63.6, 336.2\right]\mathclose{}$. The refitted model gives the same [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).

> **NOTE:**
>
> **Exercise 1.4** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\Delta\mu\stackrel{\text{def}}{=}\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ be the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
>
> Express $\Delta\mu$ as a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the entries of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$.

> **NOTE:**
>
> *Solution 1.4*. Let $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) for a covariate pattern is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of that pattern and the [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\begin{aligned}
> \Delta\mu
> &\stackrel{\text{def}}{=}\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> && \text{(definition of } \Delta\mu\text{)}
> \\
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - (\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(each mean in terms of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\
> &= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(definition of } \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{)}
> \end{aligned}
> \tag{1.52}$$

> **NOTE:**
>
> **Theorem 1.7 (The difference in means is a linear combination of the coefficients)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and let $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be their [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference). Then the difference in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\Delta\mu\stackrel{\text{def}}{=}\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ is the [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) of $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and the coefficient vector:
>
> $$\Delta\mu= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{1.53}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.4](#exr-diff-means-as-lincom), worked in [Solution 1.4](#sol-diff-means-as-lincom).

> **NOTE:**
>
> **Example 1.19 (Difference in mean birthweight as a linear combination)**
>
> For the `birthweight` model with an interaction (`bw_lm2`), let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ be the covariate pattern for males and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ the pattern for females, both at 40 weeks. The code below computes $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$, and compares $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ with the difference in the two predicted means:
>
> Show R code
>
> ``` downlit
> ex_pair <- data.frame(
>   sex = factor(c("female", "male"), levels = levels(bw$sex)),
>   age = c(40, 40)
> )
> ex_design <- model.matrix(delete.response(terms(bw_lm2)), ex_pair)
> ex_delta_x <- ex_design[2, ] - ex_design[1, ]
> ex_lincom <- sum(ex_delta_x * coef(bw_lm2))
> ex_diff <- diff(predict(bw_lm2, newdata = ex_pair))
> c(linear_combination = ex_lincom, difference = ex_diff[[1]])
> #> linear_combination         difference 
> #>            136.305            136.305
> ```
>
> The linear combination is 136.3 grams, and the difference in predicted means is 136.3 grams, so [Theorem 1.7](#thm-diff-means-lincom) holds for the fitted coefficients.

> **NOTE:**
>
> **Exercise 1.5** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated coefficient vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), let $\Sigma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) ${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$, and let $\hat{\Sigma}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\Sigma$. Let $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.
>
> Express the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}$ in terms of $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\hat{\Sigma}$.

> **NOTE:**
>
> *Solution 1.5*. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance):
>
> $${{\color{green}{{\operatorname{SE}\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}} =
> \sqrt{{{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}}}
> \tag{1.54}$$
>
> The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ puts $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ in place of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in [Theorem 1.7](#thm-diff-means-lincom). It is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [estimated coefficients](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). Therefore, the [variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) result gives:
>
> $$\begin{aligned}
> {{\color{red}{{\operatorname{Var}\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}}
> &= {\operatorname{Var}\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> \\ &\quad \text{(difference in means as a linear combination)}
> \\
> &= {\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
> \\ &\quad \text{(variance of a linear combination)}
> \\
> &= {{\color{red}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> \\ &\quad \text{(notation } \Sigma= {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\text{)}
> \end{aligned}
> \tag{1.55}$$
>
> Next, we write [Equation 1.55](#eq-var-diff-means) without matrix-vector notation. The [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) start at 0, where $x_0 = 1$ belongs to the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). [Row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) and [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) 1 of $\Sigma$ belong to the intercept term too, so the entry for $\hat{\beta}_j$ and $\hat{\beta}_k$ is $\Sigma_{j+1,k+1}$.
>
> $$\begin{aligned}
> {{\color{red}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> &= \sum_{j=0}^{p}\sum_{k=0}^{p} \Delta x_j\, \Sigma_{j+1,k+1}\, \Delta x_k
> \\ &\quad \text{(matrix multiplication)}
> \\
> &= {{\color{red}{\sum_{j=0}^{p}\sum_{k=0}^{p} {\mathopen{}\left(x_j - x^*_j\right)\mathclose{}} {\operatorname{Cov}\mathopen{}\left(\hat{\beta}_j,\hat{\beta}_k\right)\mathclose{}} {\mathopen{}\left(x_k - x^*_k\right)\mathclose{}}}}}
> \\ &\quad \text{(entries of } \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\text{ and } \Sigma\text{)}
> \end{aligned}
> \tag{1.56}$$
>
> We do not know $\Sigma$, so we replace it in [Equation 1.55](#eq-var-diff-means) with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\Sigma}$:
>
> $${{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}}
> = {{\color{orange}{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}
> \tag{1.57}$$
>
> Then [Equation 1.54](#eq-se-sqrt-var-diff-means) gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):
>
> $$\begin{aligned}
> {{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}}
> &= \sqrt{{{\color{orange}{{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}}}
> && \text{(take the square root)}
> \\
> &= {{\color{teal}{\sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
> && \text{(substitute the estimated variance)}
> \end{aligned}
> \tag{1.58}$$

> **NOTE:**
>
> **Theorem 1.8 (The estimated standard error of a difference in means is the square root of a quadratic form)** In a [linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression), let $\hat{\Sigma}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [estimated coefficient vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Let $\widehat{\Delta\mu} = \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) between the [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}$ is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of a [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) in $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$:
>
> $${{\color{teal}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\right)\mathclose{}}}}} =
> {{\color{teal}{\sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
> \tag{1.59}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.5](#exr-se-diff-means), worked in [Solution 1.5](#sol-se-diff-means).

Compare [Equation 1.59](#eq-est-se-diff-means) with the formula for [inference for predicted means](#exr-se-mean): the only change is to replace $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ with $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.

> **NOTE:**
>
> **Example 1.20 (Standard error of the difference between boys and girls at 40 weeks)**
>
> For the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), a boy and a girl who are both born at 40 weeks differ by $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= {(1, 1, 40, 40)}^{\top} - {(1, 0, 40, 0)}^{\top} = {(0, 1, 0, 40)}^{\top}$.
>
> Show R code
>
> ``` downlit
> se_diff_x <- c(0, 1, 0, 40)
> se_diff_var <- drop(t(se_diff_x) %*% vcov(bw_lm2) %*% se_diff_x)
> se_each <- predict(
>   bw_lm2,
>   newdata = data.frame(sex = c("male", "female"), age = 40),
>   se.fit = TRUE
> )$se.fit
> se_diff <- sqrt(se_diff_var)
> c(difference = se_diff, boys = se_each[[1]], girls = se_each[[2]])
> #> difference       boys      girls 
> #>    95.8459    71.1471    64.2224
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is 9186 g$^2$, so the [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) is $\sqrt{9186} = 95.8$ g. It is larger than the standard error of either mean (71.1 g for boys and 64.2 g for girls), because this model computes the boys’ mean and the girls’ mean from different babies, so their variances add up.

In R, we can compute the CI for the difference in means by computing the predicted means for both covariate patterns and applying [Theorem 1.8](#thm-est-se-diff-means) directly. [Table 1.7](#tbl-bw-diff-means) shows the result.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(dplyr)
> new_data_pair <- tribble(
>   ~sex, ~age,
>   "female", 40,
>   "male", 40
> ) |>
>   mutate(sex = factor(sex, levels = c("female", "male")))
>
> pred_pair <-
>   bw_lm2 |>
>   predict(
>     newdata = new_data_pair,
>     se.fit = TRUE
>   )
>
> design_mat <-
>   terms(bw_lm2) |>
>   delete.response() |>
>   model.matrix(data = new_data_pair)
> delta_x <- design_mat[2, ] - design_mat[1, ]
>
> sigma_hat <- vcov(bw_lm2)
>
> diff_mean_hat <- diff(pred_pair$fit)
> var_diff <- t(delta_x) %*% sigma_hat %*% delta_x
> se_diff <- sqrt(var_diff[1, 1])
> t_crit <- qt(0.975, df = bw_lm2$df.residual)
>
> tibble(
>   diff_mean = diff_mean_hat,
>   se = se_diff,
>   ci_lower = diff_mean_hat - t_crit * se,
>   ci_upper = diff_mean_hat + t_crit * se
> ) |>
>   knitr::kable(digits = 3)
> ```
>
> | diff_mean |     se | ci_lower | ci_upper |
> |----------:|-------:|---------:|---------:|
> |   136.305 | 95.846 |  -63.626 |  336.236 |
>
> Table 1.7: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in mean birthweight between males and females born at 40 weeks, with its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) and 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

## 1.5 Prediction

### 1.5.1 The mean as the predicted value

> **NOTE:**
>
> *Remark 1.3* (Predicting with the mean minimizes squared error).
>
> A [linear regression model](../chapters/Linear-models-overview.llms.md) describes a whole [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) at each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), but a [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) is one number. We use the mean of that distribution when we judge [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) by their [squared error](https://morrison-lab.github.io/pds/loss-risk.html#def-squared-error-loss). Among all the ways to [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) an outcome from the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), [the conditional mean has the smallest expected squared error](https://morrison-lab.github.io/pds/loss-risk.html#thm-best-predictor). The predicted value is our [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of that conditional mean.
>
> A different [loss function](https://morrison-lab.github.io/pds/loss-risk.html#def-loss-function) can favor a different number, as [Example 1.21](#exm-mean-as-prediction) shows. For an outcome with a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), half of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) lies on each side of the mean, and [the density is highest there](https://morrison-lab.github.io/pds/random-variables.html#thm-normal-density-max). So the mean, the middle value, and the most likely value give the same prediction.

> **NOTE:**
>
> **Example 1.21 (Predicting triglycerides with one number)**
>
> Show R code
>
> ``` downlit
> triglycerides <- rmb::hers |>
>   haven::zap_labels() |>
>   dplyr::pull(TG) |>
>   na.omit()
>
> average_errors <- function(guess) {
>   tibble::tibble(
>     guess = guess,
>     squared = mean((triglycerides - guess)^2),
>     absolute = mean(abs(triglycerides - guess))
>   )
> }
>
> guesses <- 100:230
> guess_errors <- lapply(guesses, average_errors) |>
>   dplyr::bind_rows()
>
> best_squared <- with(guess_errors, guess[which.min(squared)])
> best_absolute <- with(guess_errors, guess[which.min(absolute)])
> stopifnot(
>   best_squared == round(mean(triglycerides)),
>   best_absolute == round(median(triglycerides))
> )
> ```
>
> The Heart and Estrogen/Progestin Replacement Study (HERS) was a clinical trial of hormone therapy in post-menopausal women with coronary heart disease [\[3\]](#ref-HulleyStephen1998RToE). Its [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) include the baseline triglycerides of 2,759 women. Their [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is skewed to the right, so the mean, 166 mg/dL, is higher than the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median), 157 mg/dL.
>
> Suppose that we use the same number to [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) every woman’s value. [Figure 1.7](#fig-mean-as-prediction) shows the average error for each number that we could choose. The average [squared error](https://morrison-lab.github.io/pds/loss-risk.html#def-squared-error-loss) is smallest at 166 mg/dL, the mean. The average absolute error is smallest at 157 mg/dL, the median.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > guess_errors |>
> >   tidyr::pivot_longer(
> >     cols = c(squared, absolute),
> >     names_to = "measure",
> >     values_to = "error"
> >   ) |>
> >   dplyr::mutate(
> >     best = ifelse(measure == "squared", best_squared, best_absolute),
> >     measure = ifelse(
> >       measure == "squared",
> >       "Average squared error (mg²/dL²)",
> >       "Average absolute error (mg/dL)"
> >     )
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = guess, y = error) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_vline(
> >     ggplot2::aes(xintercept = best),
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::facet_wrap(ggplot2::vars(measure), scales = "free_y") +
> >   ggplot2::labs(
> >     x = "Predicted number for every woman (mg/dL)",
> >     y = "Average error"
> >   )
> > ```
> >
> > [![Two U-shaped curves of average error against the predicted number, from 100 to 230 mg/dL. The average squared error is lowest at the mean, 166 mg/dL. The average absolute error is lowest at the median, 157 mg/dL. A vertical dashed line marks the lowest point of each curve.](linear-models-inference_files/figure-html/mean-as-prediction-plot-1.png)](linear-models-inference_files/figure-html/mean-as-prediction-plot-1.png "Figure 1.7: Average error from predicting every woman’s triglycerides with the same number, for two loss functions. The dashed lines mark the number with the smallest average error.")
> >
> > Figure 1.7: Average error from [predicting](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) every woman’s triglycerides with the same number, for two [loss functions](https://morrison-lab.github.io/pds/loss-risk.html#def-loss-function). The dashed lines mark the number with the smallest average error.

### 1.5.2 Prediction intervals

We can also construct [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for the value of a [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation) $Y^*$, given a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$.

A new observation $Y^*$ at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ follows the same linear model as the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set):

$$Y^* = {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \varepsilon^*
\tag{1.60}$$

where the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon^* \sim {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the training data (and therefore independent of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$).

By its definition, the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) of $Y^*$ is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:

$$\begin{aligned}
\hat{Y}^*
&\stackrel{\text{def}}{=}\hat{\mu}(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) % <!-- check-informal-definitions: allow: this recalls the linked definition of a predicted value -->
&& \text{(definition of the predicted value)}
\\
&= {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
&& \text{(mean of the linear model, at } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
\end{aligned}
\tag{1.61}$$

We base the [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) on the **[prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error)** $Y^* - \hat{Y}^*$, so we first find its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance).

See Hogg et al. [\[4\]](#ref-hoggtanis2015) §7.6 (p. 340).

> **NOTE:**
>
> **Theorem 1.9 (The prediction error has mean zero)** Suppose that the [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) holds for $n$ [training](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and an $n\times p^{*}$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ of [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank). Let $Y^* = {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \varepsilon^*$ be a [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation) at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$, where the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon^* \sim {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set). Let $\hat{Y}^* = {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be its [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value).
>
> Then, given $\mathbf{X}$, the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${{\mathbb{E}\mathopen{}\left[Y^* - \hat{Y}^* \mid\mathbf{X}\right]\mathclose{}}}$ of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $Y^* - \hat{Y}^*$ is zero:
>
> $${{\mathbb{E}\mathopen{}\left[Y^* - \hat{Y}^* \mid\mathbf{X}\right]\mathclose{}}} = 0
> \tag{1.62}$$

> **NOTE:**
>
> *Proof*. First we split the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) into two parts: the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) of the [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation), and the part that comes from the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\begin{aligned}
> Y^* - \hat{Y}^*
> &= {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}+ \varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(substitute } Y^* \text{ and } \hat{Y}^* \text{)}
> \\
> &= \varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}+ {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(reorder the terms)}
> \\
> &= \varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> && \text{(factor out } -{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \text{)}
> \end{aligned}
> \tag{1.63}$$
>
> [Theorem 1.2](#thm-ols-mean-cov) says that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y^* - \hat{Y}^* \mid\mathbf{X}\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[\varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right]\mathclose{}}}
> \\ &\quad \text{(split the prediction error)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[\varepsilon^* \mid\mathbf{X}\right]\mathclose{}}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{{\mathbb{E}\mathopen{}\left[\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \mid\mathbf{X}\right]\mathclose{}}}
> \\ &\quad \text{(linearity of expectation)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[\varepsilon^* \mid\mathbf{X}\right]\mathclose{}}} - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right]\mathclose{}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{ is a constant)}
> \\
> &= 0 - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right]\mathclose{}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> \\ &\quad \text{(} \varepsilon^* \text{ has mean 0)}
> \\
> &= 0 - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}
> \\ &\quad \text{(} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{ is unbiased)}
> \\
> &= 0
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.64}$$

> **NOTE:**
>
> **Example 1.22 (Simulated prediction errors average about zero)** To see [Theorem 1.9](#thm-prediction-error-mean) at work, we treat the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) as the truth. We [simulate](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) the whole process 10,000 times: generate new [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) with the same babies’ ages and sexes, refit the model, [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the birthweight of a new boy born at 40 weeks, and compare the [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) with a birthweight generated for that boy.
>
> Show R code
>
> ``` downlit
> n_sims <- 10000
> sim_boy <- data.frame(sex = "male", age = 40)
> true_mean <- predict(bw_lm2, newdata = sim_boy)
> sim_weights <- as.matrix(simulate(bw_lm2, nsim = n_sims, seed = 204))
> sim_coefs <- qr.coef(qr(model.matrix(bw_lm2)), sim_weights)
> # the covariate pattern: intercept, male, age, male-by-age
> sim_predicted <- drop(c(1, 1, 40, 40) %*% sim_coefs)
> set.seed(205)
> sim_new <- rnorm(n_sims, mean = true_mean, sd = sigma(bw_lm2))
> sim_errors <- sim_new - sim_predicted
> c(mean = mean(sim_errors), sd = sd(sim_errors))
> #>       mean         sd 
> #>   0.644991 195.233885
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(data.frame(error = sim_errors), ggplot2::aes(x = error)) +
> >   ggplot2::geom_histogram(
> >     binwidth = 50, boundary = 0, fill = "grey70", color = "white"
> >   ) +
> >   ggplot2::geom_vline(xintercept = 0, linetype = "dashed") +
> >   ggplot2::labs(x = "Prediction error (g)", y = "Number of simulations")
> > ```
> >
> > [![Histogram of 10,000 simulated prediction errors in grams. It is bell-shaped and centered at a dashed vertical line at zero, and nearly all errors are between -600 and 600.](linear-models-inference_files/figure-html/prediction-error-sim-plot-1.png)](linear-models-inference_files/figure-html/prediction-error-sim-plot-1.png "Figure 1.8: Simulated prediction errors for a new boy born at 40 weeks, with a dashed line at zero. We chose bars that cover 50 g, about a quarter of the standard deviation, because narrower bars rise and fall by chance and much wider ones hide the shape.")
> >
> > Figure 1.8: Simulated [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) for a new boy born at 40 weeks, with a dashed line at zero. We chose bars that cover 50 g, about a quarter of the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd), because narrower bars rise and fall by chance and much wider ones hide the shape.
>
> A single [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) is often a few hundred grams, but the [prediction errors](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) 0.6 g, close to zero ([Figure 1.8](#fig-prediction-error-sim)).

> **NOTE:**
>
> **Theorem 1.10 (The variance of the prediction error is the noise variance plus the variance of the predicted value)** Suppose that the conditions of [Theorem 1.9](#thm-prediction-error-mean) hold. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(Y^* - \hat{Y}^* \mid\mathbf{X}\right)\mathclose{}}}$ of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $Y^* - \hat{Y}^*$ is the [variance of the noise](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) plus the variance of the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) $\hat{Y}^*$:
>
> $${{\operatorname{Var}\mathopen{}\left(Y^* - \hat{Y}^* \mid\mathbf{X}\right)\mathclose{}}}
> = \sigma^2+ \sigma^2\,\underbrace{{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}}_{1 \times p^{*}}\underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}}_{p^{*}\times p^{*}}\underbrace{\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}_{p^{*}\times 1}
> \tag{1.65}$$

> **NOTE:**
>
> *Proof*. [Equation 1.63](#eq-prediction-error-split) splits the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $Y^* - \hat{Y}^*$ into two parts. The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ depends only on the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set), so it is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon^*$. [Theorem 1.2](#thm-ols-mean-cov) gives the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$:
>
> $$\begin{aligned}
> {{\operatorname{Var}\mathopen{}\left(Y^* - \hat{Y}^* \mid\mathbf{X}\right)\mathclose{}}}
> &= {{\operatorname{Var}\mathopen{}\left(\varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(split the prediction error)}
> \\
> &= {{\operatorname{Var}\mathopen{}\left(\varepsilon^* \mid\mathbf{X}\right)\mathclose{}}} + {{\operatorname{Var}\mathopen{}\left(-{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(variance of a sum of independent terms)}
> \\
> &= \sigma^2+ {{\operatorname{Var}\mathopen{}\left(-{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(variance of } \varepsilon^* \text{)}
> \\
> &= \sigma^2+ (-1)^2\,{{\operatorname{Var}\mathopen{}\left({(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(variance of a constant multiple)}
> \\
> &= \sigma^2+ {{\operatorname{Var}\mathopen{}\left({(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(} (-1)^2 = 1 \text{)}
> \\
> &= \sigma^2+ {{\operatorname{Var}\mathopen{}\left({(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(distribute } {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \text{)}
> \\
> &= \sigma^2+ {{\operatorname{Var}\mathopen{}\left({(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mid\mathbf{X}\right)\mathclose{}}}
> \\ &\quad \text{(shifting by a constant keeps the variance)}
> \\
> &= \sigma^2+ {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\mid\mathbf{X}\right)\mathclose{}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> \\ &\quad \text{(variance of a linear combination)}
> \\
> &= \sigma^2+ {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} \mathopen{}\left(\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> \\ &\quad \text{(covariance matrix of } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \\
> &= \sigma^2+ \sigma^2\,{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> \\ &\quad \text{(move the scalar } \sigma^2\text{ to the front)}
> \end{aligned}
> \tag{1.66}$$

> **NOTE:**
>
> **Example 1.23 (Variance of the prediction error for one new baby)**
>
> Suppose we use the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact) to [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) the birthweight of a new boy born at 40 weeks. We replace $\sigma^2$ in [Equation 1.65](#eq-prediction-var) with its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$:
>
> Show R code
>
> ``` downlit
> new_boy <- data.frame(sex = "male", age = 40)
> new_boy_mean <- predict(bw_lm2, newdata = new_boy, se.fit = TRUE)
> var_noise <- sigma(bw_lm2)^2
> var_mean <- new_boy_mean$se.fit^2
> c(noise = var_noise, estimated_mean = var_mean, total = var_noise + var_mean)
> #>          noise estimated_mean          total 
> #>       32621.23        5061.91       37683.14
> ```
>
> - The baby’s own [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) has an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of 32,621 g².
> - Estimating the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for boys born at 40 weeks adds 5,062 g².
>
> So 87% of the variance of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) comes from the noise. The [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the prediction error is $\sqrt{37{,}683} = 194$ g.

The two parts of the variance in [Equation 1.65](#eq-prediction-var) explain why a [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) is always wider than the corresponding [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$:

- The confidence interval only accounts for the second part, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) that comes from [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mu(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
- The prediction interval must also account for the first part, the noise $\varepsilon^*$ in the [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation). This part is [irreducible](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error): more [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) cannot make it smaller.

The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of its variance:

$$\begin{aligned}
&{\operatorname{SE}\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}
\\
&= \sqrt{{{\operatorname{Var}\mathopen{}\left(Y^* - \hat{Y}^* \mid\mathbf{X}\right)\mathclose{}}}}
&& \text{(definition of the standard error)}
\\
&= \sqrt{\sigma^2+ \sigma^2\,{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}
&& \text{(substitute the variance)}
\\
&= \sqrt{\sigma^2\mathopen{}\left(1 + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}
&& \text{(factor out } \sigma^2\text{)}
\\
&= \sqrt{\sigma^2}\,\sqrt{1 + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}
&& \text{(square root of a product)}
\\
&= \sigma\sqrt{1 + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}
&& \text{(} \sigma> 0 \text{)}
\end{aligned}
\tag{1.67}$$

Replacing $\sigma$ with the residual standard error $\hat{\sigma}$ gives the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error):

$${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}
= \hat{\sigma}\sqrt{1 + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}
\tag{1.68}$$

> **NOTE:**
>
> **Theorem 1.11 (Prediction interval: with probability** $1 - \alpha$, a new observation differs from its predicted value by at most a $t$ quantile times the estimated standard error of the prediction error) Suppose that the conditions of [Theorem 1.9](#thm-prediction-error-mean) hold, and that the [number](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $n$ of observations is larger than the number $p^{*}$ of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Choose a miss [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\alpha \in (0, 1)$. Let $\hat{\sigma}^2 \stackrel{\text{def}}{=}\frac{\operatorname{RSS}}{n- p^{*}}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) $\sigma^2$, where $\operatorname{RSS}$ is the [residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Let ${\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}$ be the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) in [Equation 1.68](#eq-prediction-se). Let $t_{n-p^{*}}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{}$ be the $1 - \frac{\alpha}{2}$ [quantile](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the $t$ distribution with $n- p^{*}$ [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist). Then the following [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) is a $100(1-\alpha)\%$ [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for the [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation) $Y^*$ [\[5, Sec. 6.7, p. 230\]](#ref-kutner2005applied):
>
> $$\mathopen{}\left(
> \hat{Y}^*
> \pm
> t_{n-p^{*}}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{} % <!-- check-macro-expansions: allow: the argument of a quantile, not a deviation -->
> \cdot
> {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}
> \right)\mathclose{}
> \tag{1.69}$$

> **NOTE:**
>
> *Proof*. Let $h^* \stackrel{\text{def}}{=}{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) in [Equation 1.65](#eq-prediction-var) is $\sigma^2(1 + h^*)$, and its [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) in [Equation 1.68](#eq-prediction-se) is $\hat{\sigma}\sqrt{1 + h^*}$.
>
> *The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator).* Since $\varepsilon^* \sim {\operatorname{N}\mathopen{}\left(0, \sigma^2\right)\mathclose{}}$ and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\sim {\operatorname{N}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}\right)\mathclose{}}$ are both [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) and are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) $Y^* - \hat{Y}^* = \varepsilon^* - {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top}{\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}$ is also Gaussian, with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) 0 and variance $\sigma^2(1 + h^*)$. Dividing by its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) gives a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable):
>
> $$Z \stackrel{\text{def}}{=}\frac{Y^* - \hat{Y}^*}{\sigma\sqrt{1 + h^*}} \sim {\operatorname{N}\mathopen{}\left(0, 1\right)\mathclose{}}
> \tag{1.70}$$
>
> *The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator).* In a [Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\sigma}^2$ of the [residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Multiplied by $(n- p^{*})/\sigma^2$, it has a [chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) [\[6, Sec. 3.2, p. 47\]](#ref-hastie2009esl2e):
>
> $$V \stackrel{\text{def}}{=}\frac{(n-p^{*})\,\hat{\sigma}^2}{\sigma^2} \sim \chi^{2}_{n-p^{*}}
> \tag{1.71}$$
>
> The [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) $\varepsilon^*$ is independent of the [training data](https://morrison-lab.github.io/sds/model-validation.html#def-training-set), so it is independent of the pair $(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}, \hat{\sigma}^2)$. Since $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ and $\hat{\sigma}^2$ are also independent of each other, $\varepsilon^*$, $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, and $\hat{\sigma}^2$ are [mutually independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). $Z$ depends only on $\varepsilon^*$ and $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, and $V$ depends only on $\hat{\sigma}^2$, so $V$ is independent of $Z$.
>
> *Putting them together.* Dividing a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variable by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of an [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [chi-square](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) variable over its [degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-t-dist) gives a variable with a $t$ distribution, so $Z / \sqrt{V/(n-p^{*})} \sim t_{n-p^{*}}$. This [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) does not depend on the unknown $\sigma$:
>
> $$\begin{aligned}
> \frac{Z}{\sqrt{V/(n-p^{*})}}
> &= \frac{Z}{\sqrt{\frac{(n-p^{*})\,\hat{\sigma}^2}{\sigma^2} \cdot \frac{1}{n-p^{*}}}}
> && \text{(substitute } V \text{)}
> \\
> &= \frac{Z}{\sqrt{\hat{\sigma}^2/\sigma^2}}
> && \text{(} (n-p^{*}) \cdot 1/(n-p^{*}) = 1 \text{)}
> \\
> &= \frac{Z}{\hat{\sigma}/\sigma}
> && \text{(take the square root)}
> \\
> &= \frac{\sigma}{\hat{\sigma}} Z
> && \text{(divide by a fraction)}
> \\
> &= \frac{\sigma}{\hat{\sigma}} \cdot \frac{Y^* - \hat{Y}^*}{\sigma\sqrt{1 + h^*}}
> && \text{(substitute } Z \text{)}
> \\
> &= \frac{Y^* - \hat{Y}^*}{\hat{\sigma}\sqrt{1 + h^*}}
> && \text{(} \sigma/\sigma= 1 \text{)}
> \\
> &= \frac{Y^* - \hat{Y}^*}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}}
> && \text{(estimated standard error)}
> \end{aligned}
> \tag{1.72}$$
>
> *Solving for the [new observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation).* [Denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $q \stackrel{\text{def}}{=}t_{n-p^{*}}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{}$ and $\hat{s} \stackrel{\text{def}}{=}{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}}$. Let $T$ be the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) in [Equation 1.72](#eq-prediction-t). It has a $t$ distribution, which is [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) and has the same [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) at $-u$ as at $u$, so its two tails have the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $${\Pr\mathopen{}\left(T \le -q\right)\mathclose{}} = {\Pr\mathopen{}\left(T \ge q\right)\mathclose{}}
> \tag{1.73}$$
>
> First we find the probability that $T$ is between $-q$ and $q$:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T \in \mathopen{}\left[-q, q\right]\mathclose{}\right)\mathclose{}}
> &= {\Pr\mathopen{}\left(T \le q\right)\mathclose{}} - {\Pr\mathopen{}\left(T \le -q\right)\mathclose{}}
> \\ &\quad \text{(} T \text{ is continuous)}
> \\
> &= {\Pr\mathopen{}\left(T \le q\right)\mathclose{}} - {\Pr\mathopen{}\left(T \ge q\right)\mathclose{}}
> \\ &\quad \text{(equal tails)}
> \\
> &= {\Pr\mathopen{}\left(T \le q\right)\mathclose{}} - \mathopen{}\left(1 - {\Pr\mathopen{}\left(T \le q\right)\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a complement, not a deviation -->
> \\ &\quad \text{(complement)}
> \\
> &= \mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{} - \mathopen{}\left(1 - \mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{}\right)\mathclose{} % <!-- check-macro-expansions: allow: probabilities, not deviations -->
> \\ &\quad \text{(} q \text{ is the } 1 - \frac{\alpha}{2} \text{ quantile)}
> \\
> &= \mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{} - \frac{\alpha}{2} % <!-- check-macro-expansions: allow: probabilities, not deviations -->
> \\ &\quad \text{(subtract inside the parentheses)}
> \\
> &= 1 - \alpha
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.74}$$
>
> Then we solve for $Y^*$ inside the probability:
>
> $$\begin{aligned}
> 1 - \alpha
> &= {\Pr\mathopen{}\left(\frac{Y^* - \hat{Y}^*}{\hat{s}} \in \mathopen{}\left[-q, q\right]\mathclose{}\right)\mathclose{}}
> && \text{(substitute } T \text{)}
> \\
> &= {\Pr\mathopen{}\left(Y^* - \hat{Y}^* \in \mathopen{}\left[-q\hat{s}, q\hat{s}\right]\mathclose{}\right)\mathclose{}}
> && \text{(multiply by } \hat{s} > 0 \text{)}
> \\
> &= {\Pr\mathopen{}\left(Y^* \in \mathopen{}\left[\hat{Y}^* - q\hat{s}, \hat{Y}^* + q\hat{s}\right]\mathclose{}\right)\mathclose{}}
> && \text{(add } \hat{Y}^* \text{)}
> \end{aligned}
> \tag{1.75}$$

> **NOTE:**
>
> **Example 1.24 (Prediction interval for one new baby)** For a new boy born at 40 weeks, we apply [Theorem 1.11](#thm-prediction-interval) to the birthweight [model with interactions](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact), and compare the result with `predict(interval = "prediction")`.
>
> Show R code
>
> ``` downlit
> x <- tibble(age = 40, sex = "male")
> x_mean <- predict(bw_lm2, newdata = x, se.fit = TRUE)
> se_pred <- sqrt(sigma(bw_lm2)^2 + x_mean$se.fit^2)
> t_crit <- qt(0.975, df = df.residual(bw_lm2))
> pi_by_hand <- x_mean$fit + c(-1, 1) * t_crit * se_pred
> pi_by_hand
> #> [1] 2805.71 3615.57
> bw_lm2 |>
>   predict(newdata = x, interval = "prediction")
> #>       fit     lwr     upr
> #> 1 3210.64 2805.71 3615.57
> ```
>
> The [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) is 3,211 g, the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of the [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) is 194 g, and $t_{20}(0.975) = 2.09$. The 95% [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) is therefore 2,806 to 3,616 g, the same as from [`predict()`](https://rdrr.io/r/stats/predict.html).
>
> This [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) is for the birthweight of one baby. The 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for the *[mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation)* birthweight of boys born at 40 weeks ([Example 1.12](#exm-ci-mean)) is much narrower. [Figure 1.9](#fig-prediction-interval-bw) compares the two.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_intervals <- rbind(
> >   predict(bw_lm2, newdata = x, interval = "prediction"),
> >   predict(bw_lm2, newdata = x, interval = "confidence")
> > ) |>
> >   as.data.frame() |>
> >   dplyr::mutate(interval = c("Prediction (one boy)", "Confidence (mean)"))
> > ggplot2::ggplot() +
> >   ggplot2::geom_point(
> >     data = dplyr::filter(bw, sex == "male"),
> >     ggplot2::aes(x = age, y = weight)
> >   ) +
> >   ggplot2::geom_linerange(
> >     data = bw_intervals,
> >     ggplot2::aes(
> >       x = 40, ymin = lwr, ymax = upr,
> >       color = interval, linewidth = interval
> >     ),
> >     alpha = 0.6
> >   ) +
> >   ggplot2::scale_linewidth_manual(values = c(5, 1.5)) +
> >   ggplot2::labs(
> >     x = "Gestational age (weeks)",
> >     y = "Birthweight (g)",
> >     color = "95% interval",
> >     linewidth = "95% interval"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Birthweights in grams of the boys in the data against gestational age in weeks, as points. At 40 weeks, a long thin vertical bar shows the 95% prediction interval, and a thick bar less than half as long, with the same center, shows the 95% confidence interval for the mean.](linear-models-inference_files/figure-html/prediction-interval-bw-plot-1.png)](linear-models-inference_files/figure-html/prediction-interval-bw-plot-1.png "Figure 1.9: Birthweights of the boys in the data, with both 95% intervals for boys born at 40 weeks")
> >
> > Figure 1.9: Birthweights of the boys in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with both 95% [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) for boys born at 40 weeks

If you don’t specify `newdata`, you get a warning:

Show R code

``` downlit
bw_lm2 |>
  predict(interval = "predict") |>
  head()
#> Warning in predict.lm(bw_lm2, interval = "predict"): predictions on current data refer to _future_ responses
#>       fit     lwr     upr
#> 1 2552.73 2124.50 2980.97
#> 2 2552.73 2124.50 2980.97
#> 3 2683.13 2275.99 3090.27
#> 4 2813.53 2418.60 3208.47
#> 5 2813.53 2418.60 3208.47
#> 6 2943.93 2551.48 3336.38
```

The warning from the last command is: “predictions on current data refer to *future* responses” (since you already know what happened to the current data, and thus don’t need to predict it).

See [`?predict.lm`](https://rdrr.io/r/stats/predict.lm.html) for more.

[Figure 1.10](#fig-pred-int-bw) shows [confidence](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for the `birthweight` model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot_PIs_and_CIs(bw, bw_lm2)
> ```
>
> [![Two panels, one for each sex, of birthweight against gestational age with a rising fitted line. A dark confidence band surrounds each line, and a lighter prediction band, at least twice as wide at most ages, contains every point.](linear-models-inference_files/figure-html/unnamed-chunk-14-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-14-1.png "Figure 1.10: Confidence and prediction intervals for birthweight model")
>
> Figure 1.10: [Confidence](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) and [prediction intervals](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for `birthweight` [model](../chapters/Linear-models-overview.llms.md#eq-BW-lm-interact)

## 1.6 Contributions of covariates to a predicted value

A [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) is an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) plus one product for each [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Each product depends on where that covariate has its zero, so it is hard to interpret when zero is far from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Measuring each covariate from its mean avoids this problem.

> **NOTE:**
>
> **Definition 1.1 (Centered term)** The **centered term** of [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $x_j$ in a [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) is the covariate minus its [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), multiplied by the covariate’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[7\]](#ref-wiktionary_centered), [\[8\]](#ref-wiktionary_term):
>
> $$c_j(x_j) \stackrel{\text{def}}{=}\hat{\beta}_j {\mathopen{}\left(x_j - {{\bar{x}}_{j}}\right)\mathclose{}}
> \tag{1.76}$$
>
> Here ${{\bar{x}}_{j}}$ is the sample mean of the covariate in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) used to fit the model.

> **NOTE:**
>
> **Example 1.25 (Centered terms for two babies)**
>
> Show R code
>
> ``` downlit
> term_babies <- tibble::tibble(
>   baby = c("Girl, 36 weeks", "Boy, 40 weeks"),
>   sex = factor(c("female", "male"), levels = levels(bw$sex)),
>   age = c(36, 40)
> )
> bw_terms <- predict(bw_lm1, newdata = term_babies, type = "terms")
>
> term_grams <- round(bw_terms)
> age_slope <- coef(bw_lm1)[["age"]]
> mean_age <- mean(bw$age)
> ```
>
> The parallel-lines model for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) uses sex and gestational age as [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). The mean age is 38.54 weeks, and the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is 120.9 grams per week. For a boy born at 40 weeks, the [centered term](#def-centered-term) for age is:
>
> $$c_A(40) = 120.9 \cdot {\mathopen{}\left(40 - 38.54\right)\mathclose{}} \approx 176 \text{ grams}
> \tag{1.77}$$
>
> The product without centering would be 4,836 grams, which compares this boy with a baby born at zero weeks.
>
> [Figure 1.11](#fig-centered-terms-bw) shows both centered terms for this boy and for a girl born at 36 weeks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > bw_terms |>
> >   tibble::as_tibble() |>
> >   dplyr::mutate(baby = term_babies$baby) |>
> >   tidyr::pivot_longer(
> >     cols = c(sex, age),
> >     names_to = "term",
> >     values_to = "grams"
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = grams, y = term) +
> >   ggplot2::geom_col(fill = "steelblue") +
> >   ggplot2::geom_vline(xintercept = 0) +
> >   ggplot2::facet_wrap(ggplot2::vars(baby)) +
> >   ggplot2::labs(x = "Centered term (grams)", y = "Covariate") +
> >   ggplot2::theme(panel.spacing = grid::unit(2, "lines"))
> > ```
> >
> > [![Bar chart in two panels, one for each baby, with grams on the horizontal axis. For the girl born at 36 weeks, both bars point left of zero, and the bar for age is about four times as long as the bar for sex. For the boy born at 40 weeks, both bars point right of zero, and the bar for age is about twice as long as the bar for sex.](linear-models-inference_files/figure-html/centered-terms-bw-plot-1.png)](linear-models-inference_files/figure-html/centered-terms-bw-plot-1.png "Figure 1.11: Each covariate moves a baby’s predicted birthweight up or down from the average. The bars are the centered terms from the parallel-lines model for the birthweight data.")
> >
> > Figure 1.11: Each [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) moves a baby’s predicted birthweight up or down from the average. The bars are the [centered terms](#def-centered-term) from the parallel-lines model for the `birthweight` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Exercise 1.6 (Remainder after subtracting the centered terms)** Fit a linear model with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols). What remains after subtracting every [centered term](#def-centered-term) from a [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value)?

[Theorem 1.12](#thm-prediction-centered-terms) answers this question.

> **NOTE:**
>
> **Theorem 1.12 (A predicted value is the mean outcome plus the centered terms)** If a linear model has an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) by [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols), then every [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) plus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [centered terms](#def-centered-term):
>
> $$\hat{y}= {\bar{y}}+ \sum_{j=1}^pc_j(x_j)
> \tag{1.78}$$
>
> Here $\hat{y}$ is the predicted value for [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) values $x_1, \ldots, x_p$.

> **NOTE:**
>
> *Proof*. The [normal equation](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) for the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) says that the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) to zero. Dividing that sum by $n$ gives:
>
> $$\begin{aligned}
> 0
> &= \frac{1}{n}\sum_{i=1}^n{\mathopen{}\left(y_i - \hat{y}_i\right)\mathclose{}}
> && \text{(normal equation)}
> \\
> &= \frac{1}{n}\sum_{i=1}^ny_i - \frac{1}{n}\sum_{i=1}^n\hat{y}_i
> && \text{(split the sum)}
> \\
> &= {\bar{y}}- \frac{1}{n}\sum_{i=1}^n\hat{y}_i
> && \text{(sample mean)}
> \end{aligned}
> \tag{1.79}$$
>
> Adding the mean [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) to both sides and then writing each fitted value as a sum of products gives:
>
> $$\begin{aligned}
> {\bar{y}}
> &= \frac{1}{n}\sum_{i=1}^n\hat{y}_i
> \\
> &= \frac{1}{n}\sum_{i=1}^n\mathopen{}\left(\hat{\beta}_0 + \sum_{j=1}^p\hat{\beta}_j x_{ij}\right)\mathclose{}
> && \text{(fitted value)}
> \\
> &= \frac{1}{n}\sum_{i=1}^n\hat{\beta}_0 + \frac{1}{n}\sum_{i=1}^n\sum_{j=1}^p\hat{\beta}_j x_{ij}
> && \text{(split the sum)}
> \\
> &= \frac{1}{n} n\hat{\beta}_0 + \frac{1}{n}\sum_{i=1}^n\sum_{j=1}^p\hat{\beta}_j x_{ij}
> && \text{(add } n\text{ equal values)}
> \\
> &= \hat{\beta}_0 + \frac{1}{n}\sum_{i=1}^n\sum_{j=1}^p\hat{\beta}_j x_{ij}
> && \text{(} n/n= 1 \text{)}
> \\
> &= \hat{\beta}_0 + \frac{1}{n} \sum_{j=1}^p\sum_{i=1}^n\hat{\beta}_j x_{ij}
> && \text{(swap the sums)}
> \\
> &= \hat{\beta}_0 + \frac{1}{n} \sum_{j=1}^p\hat{\beta}_j \sum_{i=1}^nx_{ij}
> && \text{(factor out } \hat{\beta}_j \text{)}
> \\
> &= \hat{\beta}_0 + \sum_{j=1}^p\hat{\beta}_j \frac{1}{n}\sum_{i=1}^nx_{ij}
> && \text{(move } 1/n\text{ inside)}
> \\
> &= \hat{\beta}_0 + \sum_{j=1}^p\hat{\beta}_j {{\bar{x}}_{j}}
> && \text{(sample mean)}
> \end{aligned}
> \tag{1.80}$$
>
> Subtract [Equation 1.80](#eq-mean-outcome-at-mean-covariates) from the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value):
>
> $$\begin{aligned}
> \hat{y}- {\bar{y}}
> &= \mathopen{}\left(\hat{\beta}_0 + \sum_{j=1}^p\hat{\beta}_j x_j\right)\mathclose{} - \mathopen{}\left(\hat{\beta}_0 + \sum_{j=1}^p\hat{\beta}_j {{\bar{x}}_{j}}\right)\mathclose{}
> \\
> &= \sum_{j=1}^p\hat{\beta}_j x_j - \sum_{j=1}^p\hat{\beta}_j {{\bar{x}}_{j}}
> && \text{(} \hat{\beta}_0 - \hat{\beta}_0 = 0 \text{)}
> \\
> &= \sum_{j=1}^p\mathopen{}\left(\hat{\beta}_j x_j - \hat{\beta}_j {{\bar{x}}_{j}}\right)\mathclose{}
> && \text{(combine the sums)}
> \\
> &= \sum_{j=1}^p\hat{\beta}_j {\mathopen{}\left(x_j - {{\bar{x}}_{j}}\right)\mathclose{}}
> && \text{(factor out } \hat{\beta}_j \text{)}
> \\
> &= \sum_{j=1}^pc_j(x_j)
> && \text{(centered term)}
> \end{aligned}
> \tag{1.81}$$
>
> The last line uses the definition in [Equation 1.76](#eq-centered-term). Adding the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) to both sides gives [Equation 1.78](#eq-prediction-centered-terms).

> **NOTE:**
>
> **Example 1.26 (The `terms` option of [`predict()`](https://rdrr.io/r/stats/predict.html))**
>
> In R, [`predict()`](https://rdrr.io/r/stats/predict.html) with `type = "terms"` returns the [centered terms](#def-centered-term). It stores the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in an attribute named `constant`:
>
> Show R code
>
> ``` downlit
> boy_40 <- tibble::tibble(sex = "male", age = 40)
> boy_terms <- predict(bw_lm1, newdata = boy_40, type = "terms")
> boy_terms
> #>       sex     age
> #> 1 81.5197 176.304
> #> attr(,"constant")
> #> [1] 2967.67
>
> mean(bw$weight)
> #> [1] 2967.67
> ```
>
> Adding the terms to the constant gives the [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value):
>
> Show R code
>
> ``` downlit
> attr(boy_terms, "constant") + sum(boy_terms)
> #> [1] 3225.49
> predict(bw_lm1, newdata = boy_40)
> #>       1 
> #> 3225.49
> ```

> **NOTE:**
>
> *Remark 1.4* (Terms in other models).
>
> A term in an R model can use several [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) in the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix). For example, a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var) with four levels uses three columns. R centers each column at its mean and then adds up the products for the columns that belong to the same term.
>
> For a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm), the constant and the terms add up to the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) instead of the mean. The constant is then the linear predictor at the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean), which is usually not the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

# 2 End-of-chapter exercises

Each exercise in this section is a paper-and-pencil exercise about an actual [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). No numerical computation is required.

> **NOTE:**
>
> **Exercise 2.1 (Interpret the coefficients of a main-effects model)** Adapted from the main-effects interpretation exercise in Vittinghoff et al. [\[9, Ch. 4\]](#ref-vittinghoff2e).
>
> The `ToothGrowth` [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) contains one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per guinea pig. The variables are:
>
> - $Y$: tooth length (`len`)
> - $D$: dose of vitamin C, in mg per day (`dose`)
> - $V$: [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of the supplement (`supp`), with $V = 1$ for ascorbic acid (`VC`) and $V = 0$ for orange juice (`OJ`)
>
> Consider the additive [model](../chapters/Linear-models-overview.llms.md#def-lm-general-form):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = v\right]\mathclose{}}} = \beta_0 + \beta_D d + \beta_V v
> \tag{2.1}$$
>
> State the interpretation of $\beta_0$, $\beta_D$, and $\beta_V$.

Show R code

``` downlit
eoc_tg <-
  ToothGrowth |>
  as_tibble() |>
  mutate(supp = relevel(supp, ref = "OJ"))

eoc_tg
```

Show R code

``` downlit
glimpse(eoc_tg)
#> Rows: 60
#> Columns: 3
#> $ len  <dbl> 4.2, 11.5, 7.3, 5.8, 6.4, 10.0, 11.2, 11.2, 5.2, 7.0, 16.5, 16.5,…
#> $ supp <fct> VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, VC, V…
#> $ dose <dbl> 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 1.0, 1.0, 1.0, …
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> eoc_tg_add <- lm(len ~ dose + supp, data = eoc_tg)
>
> dose_ends <- range(eoc_tg$dose)
> supp_levels <- levels(eoc_tg$supp)
> eoc_tg_grid <-
>   expand_grid(dose = dose_ends, supp = supp_levels) |>
>   mutate(len_hat = predict(eoc_tg_add, newdata = pick(dose, supp)))
>
> ggplot(eoc_tg) +
>   aes(x = dose, y = len, color = supp) +
>   geom_point(alpha = 0.7) +
>   geom_line(data = eoc_tg_grid, aes(y = len_hat)) +
>   labs(
>     x = "Dose (mg per day)",
>     y = "Tooth length",
>     color = "Supplement"
>   )
> ```
>
> [![Scatter plot of tooth length against dose, at doses of 0.5, 1, and 2, with two parallel fitted lines. The OJ line rises from about 14 to 29, and the VC line from about 10 to 25.](linear-models-inference_files/figure-html/unnamed-chunk-16-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-16-1.png "Figure 2.1: Tooth length against dose for each supplement in the ToothGrowth data, with the parallel fitted lines of the additive model")
>
> Figure 2.1: Tooth length against dose for each supplement in the `ToothGrowth` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the parallel [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of the additive model

> **NOTE:**
>
> *Solution 2.1* (Interpret the coefficients of a main-effects model).
>
> - $\beta_0$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) tooth length at dose 0 for guinea pigs given `OJ`:
>
>   $$\begin{aligned}
>   {{\mathbb{E}\mathopen{}\left[Y \mid D = 0, V = 0\right]\mathclose{}}}
>   &= \beta_0 + \beta_D \cdot 0 + \beta_V \cdot 0
>   \\ &\quad \text{(the model)}
>   \\ &= \beta_0
>   \\ &\quad \text{(drop the zeros)}
>   \end{aligned}
>   \tag{2.2}$$
>
>   The lowest dose in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is 0.5 mg per day, so this interpretation extrapolates.
>
> - $\beta_D$ is the change in mean tooth length per 1 mg per day increase in dose, with the supplement held constant:
>
>   $$\begin{aligned}
>   &{{\mathbb{E}\mathopen{}\left[Y \mid D = d + 1, V = v\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = v\right]\mathclose{}}}
>   \\ &= \mathopen{}\left(\beta_0 + \beta_D (d + 1) + \beta_V v\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_D d + \beta_V v\right)\mathclose{}
>   \\ &\quad \text{(the model)}
>   \\ &= \beta_D (d + 1) - \beta_D d
>   \\ &\quad \text{(subtract the equal terms)}
>   \\ &= \beta_D d + \beta_D - \beta_D d
>   \\ &\quad \text{(distribute)}
>   \\ &= \beta_D
>   \\ &\quad \text{(} \beta_D d - \beta_D d = 0 \text{)}
>   \end{aligned}
>   \tag{2.3}$$
>
>   This change doesn’t involve $v$: it is the same for `OJ` and `VC`. This equality makes the two [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) in [Figure 2.1](#fig-eoc-lm-main-effects) parallel.
>
> - $\beta_V$ is the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) mean tooth length between `VC` and `OJ` at the same dose:
>
>   $$\begin{aligned}
>   &{{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = 0\right]\mathclose{}}}
>   \\ &= \mathopen{}\left(\beta_0 + \beta_D d + \beta_V \cdot 1\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_D d + \beta_V \cdot 0\right)\mathclose{}
>   \\ &\quad \text{(the model)}
>   \\ &= \beta_V \cdot 1 - \beta_V \cdot 0
>   \\ &\quad \text{(subtract the equal terms)}
>   \\ &= \beta_V
>   \\ &\quad \text{(simplify)}
>   \end{aligned}
>   \tag{2.4}$$
>
>   In [Figure 2.1](#fig-eoc-lm-main-effects), the `VC` line is under the `OJ` line, so the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\beta_V$ is negative.

> **NOTE:**
>
> **Exercise 2.2 (Find the interpretations that depend on the reference level)** Consider the additive model of [Exercise 2.1](#exr-lm-eoc-main-effects), with [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) `OJ`.
>
> Which of the interpretations of $\beta_0$, $\beta_D$, and $\beta_V$ depend on that choice of reference level?

> **NOTE:**
>
> *Solution 2.2* (Find the interpretations that depend on the reference level). The interpretations of $\beta_0$ and $\beta_V$ depend on the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level).
>
> If `VC` were the reference level instead, then the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) would be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) tooth length at dose 0 for `VC`, and the supplement [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) would compare `OJ` with `VC`, with the opposite sign. The dose coefficient $\beta_D$ would not change, because it compares two doses of the same supplement.

> **NOTE:**
>
> **Exercise 2.3 (Find the slope of each line in an interaction model)** Adapted from the comparison of two [slopes](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) in Dobson and Barnett [\[1, Sec. 2.2.2\]](#ref-dobson4e).
>
> Use the `ToothGrowth` [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and the variables $Y$, $D$, and $V$ of [Exercise 2.1](#exr-lm-eoc-main-effects). Consider the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = v\right]\mathclose{}}} = \beta_0 + \beta_D d + \beta_V v + \beta_{DV} d v
> \tag{2.5}$$
>
> [Figure 2.2](#fig-eoc-lm-interaction) plots the data with the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) lines from this model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > eoc_tg_int <- lm(len ~ dose * supp, data = eoc_tg)
> >
> > dose_ends <- range(eoc_tg$dose)
> > supp_levels <- levels(eoc_tg$supp)
> > eoc_tg_grid2 <-
> >   expand_grid(dose = dose_ends, supp = supp_levels) |>
> >   mutate(len_hat = predict(eoc_tg_int, newdata = pick(dose, supp)))
> >
> > ggplot(eoc_tg) +
> >   aes(x = dose, y = len, color = supp) +
> >   geom_point(alpha = 0.7) +
> >   geom_line(data = eoc_tg_grid2, aes(y = len_hat)) +
> >   labs(
> >     x = "Dose (mg per day)",
> >     y = "Tooth length",
> >     color = "Supplement"
> >   )
> > ```
> >
> > [![Scatter plot of tooth length against dose, at doses of 0.5, 1, and 2, with two fitted lines. The OJ line rises from about 15 to 27. The VC line is steeper, from about 9 to 27, so the lines almost meet at dose 2.](linear-models-inference_files/figure-html/unnamed-chunk-17-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-17-1.png "Figure 2.2: Tooth length against dose for each supplement in the ToothGrowth data, with the fitted lines of the interaction model")
> >
> > Figure 2.2: Tooth length against dose for each supplement in the `ToothGrowth` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) of the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model
>
> Find the slope with respect to $d$ for `OJ` and for `VC`.

> **NOTE:**
>
> *Solution 2.3* (Find the slope of each line in an interaction model). For `OJ`, set $v = 0$ in [Equation 2.5](#eq-lm-eoc-interaction):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = 0\right]\mathclose{}}}
> &= \beta_0 + \beta_D d + \beta_V \cdot 0 + \beta_{DV} d \cdot 0
> \\ &\quad \text{(the model)}
> \\ &= \beta_0 + {{\color{teal}{\beta_D}}} d
> \\ &\quad \text{(drop the zeros)}
> \end{aligned}
> \tag{2.6}$$
>
> The [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) for `OJ` is $\beta_D$.
>
> For `VC`, set $v = 1$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid D = d, V = 1\right]\mathclose{}}}
> &= \beta_0 + \beta_D d + \beta_V \cdot 1 + \beta_{DV} d \cdot 1
> \\ &\quad \text{(the model)}
> \\ &= \mathopen{}\left(\beta_0 + \beta_V\right)\mathclose{} + \mathopen{}\left(\beta_D d + \beta_{DV} d\right)\mathclose{}
> \\ &\quad \text{(group the terms that contain } d \text{)}
> \\ &= \mathopen{}\left(\beta_0 + \beta_V\right)\mathclose{} + \mathopen{}\left({{\color{teal}{\beta_D}}} + {{\color{red}{\beta_{DV}}}}\right)\mathclose{} d
> \\ &\quad \text{(factor out } d \text{)}
> \end{aligned}
> \tag{2.7}$$
>
> The slope for `VC` is $\beta_D + \beta_{DV}$.

> **NOTE:**
>
> **Exercise 2.4 (Interpret the interaction coefficient)** Consider the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) model of [Exercise 2.3](#exr-lm-eoc-interaction), which [Figure 2.2](#fig-eoc-lm-interaction) displays.
>
> Interpret $\beta_{DV}$.

> **NOTE:**
>
> *Solution 2.4* (Interpret the interaction coefficient). According to [Solution 2.3](#sol-lm-eoc-interaction), the dose [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) is $\beta_D$ for `OJ` and $\beta_D + \beta_{DV}$ for `VC`. Subtract the slope for `OJ` from the slope for `VC`:
>
> $$\begin{aligned}
> \mathopen{}\left(\beta_D + \beta_{DV}\right)\mathclose{} - \beta_D
> &= \beta_{DV}
> && \text{(} \beta_D - \beta_D = 0 \text{)}
> \end{aligned}
> \tag{2.8}$$
>
> So $\beta_{DV}$ is the [difference in](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) dose slopes between `VC` and `OJ`. In [Figure 2.2](#fig-eoc-lm-interaction), the `VC` line is steeper than the `OJ` line, so the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\beta_{DV}$ is positive.

> **NOTE:**
>
> **Exercise 2.5 (Find how centering changes the coefficients)** Adapted from the discussion of centering in Kleinbaum et al. [\[10, Sec. 14.5.2\]](#ref-kleinbaum2014applied). The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are from Dobson and Barnett [\[1, Sec. 6.7.1\]](#ref-dobson4e).
>
> The `PLOS` [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) contains one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per paper. The variables are:
>
> - $Y$: title length, in characters (`nchar`)
> - $A$: number of authors (`authors`)
> - $A^* \stackrel{\text{def}}{=}A - 10$: centered number of authors (`authors_centered`)
>
> Start from this model:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A = a\right]\mathclose{}}} = \beta_0 + \beta_A a
> \tag{2.9}$$
>
> Rewrite it in terms of the centered variable:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A^* = a^*\right]\mathclose{}}} = \gamma_0 + \gamma_A a^*
> \tag{2.10}$$
>
> Express $\gamma_0$ and $\gamma_A$ in terms of $\beta_0$ and $\beta_A$.

Show R code

``` downlit
data(PLOS, package = "dobson")

eoc_plos <-
  PLOS |>
  as_tibble() |>
  mutate(authors_centered = authors - 10)

eoc_plos
```

Show R code

``` downlit
glimpse(eoc_plos)
#> Rows: 878
#> Columns: 3
#> $ nchar            <int> 150, 88, 64, 126, 87, 115, 186, 58, 75, 80, 81, 74, 7…
#> $ authors          <dbl> 6, 17, 3, 30, 9, 3, 10, 1, 1, 3, 3, 3, 1, 30, 6, 11, …
#> $ authors_centered <dbl> -4, 7, -7, 20, -1, -7, 0, -9, -9, -7, -7, -7, -9, 20,…
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> eoc_plos_orig <- lm(nchar ~ authors, data = eoc_plos)
> eoc_plos_cent <- lm(nchar ~ authors_centered, data = eoc_plos)
>
> eoc_plos_fits <-
>   eoc_plos |>
>   mutate(
>     fit_original = fitted(eoc_plos_orig),
>     fit_centered = fitted(eoc_plos_cent)
>   )
>
> line_types <- c(original = "solid", centered = "dashed")
> ggplot(eoc_plos_fits) +
>   aes(x = authors) +
>   geom_point(aes(y = nchar), alpha = 0.7) +
>   geom_line(aes(y = fit_original, color = "original", linetype = "original")) +
>   geom_line(aes(y = fit_centered, color = "centered", linetype = "centered")) +
>   scale_linetype_manual(values = line_types) +
>   labs(
>     x = "Number of authors",
>     y = "Title length (characters)",
>     color = "Covariate",
>     linetype = "Covariate"
>   )
> ```
>
> [![Scatter plot of title length against number of authors, from 1 to 30. The solid and dashed fitted lines lie on top of each other and rise from about 98 to about 162 characters.](linear-models-inference_files/figure-html/unnamed-chunk-19-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-19-1.png "Figure 2.3: Title length against number of authors in the PLOS data, with the fitted lines from the original covariate and the centered one")
>
> Figure 2.3: Title length against number of authors in the `PLOS` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the [fitted lines](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) from the original [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) and the centered one

> **NOTE:**
>
> *Solution 2.5* (Find how centering changes the coefficients).
>
> Since $A^*$ is $A - 10$, $A^*$ equals $a^*$ exactly when $A$ equals $a^* + 10$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid A^* = a^*\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[Y \mid A = a^* + 10\right]\mathclose{}}}
> \\ &\quad \text{(definition of } A^* \text{)}
> \\ &= \beta_0 + \beta_A \mathopen{}\left(a^* + 10\right)\mathclose{}
> \\ &\quad \text{(the original model)}
> \\ &= \beta_0 + \beta_A a^* + 10 \beta_A
> \\ &\quad \text{(distribute)}
> \\ &= \mathopen{}\left(\beta_0 + 10 \beta_A\right)\mathclose{} + \beta_A a^*
> \\ &\quad \text{(group the constant terms)}
> \end{aligned}
> \tag{2.11}$$
>
> Match the constant term and the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of $a^*$ with [Equation 2.10](#eq-lm-eoc-centered):
>
> $$\begin{aligned}
> \gamma_0 &= \beta_0 + 10 \beta_A
> \\
> \gamma_A &= \beta_A
> \end{aligned}
> \tag{2.12}$$
>
> Centering changes the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), which is now the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) title length for a paper with 10 authors. It doesn’t change the [slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope). The two parametrizations give the same [fitted line](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model), so their lines coincide in [Figure 2.3](#fig-eoc-lm-centering).

> **NOTE:**
>
> **Exercise 2.6 (Find questionable assumptions in diagnostic plots)** Adapted from the residual-diagnostics example in Dunn and Smyth [\[2, Ch. 3\]](#ref-dunn2018generalized).
>
> The `mtcars` [dataset](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) contains one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) per car model. The variables are:
>
> - $Y$: fuel economy, in miles per gallon (`mpg`)
> - $W$: vehicle weight, in 1000 pounds (`wt`)
> - $H$: gross horsepower (`hp`)
>
> Consider this model:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid W = w, H = h\right]\mathclose{}}} = \beta_0 + \beta_W w + \beta_H h
> \tag{2.13}$$
>
> Show R code
>
> ``` downlit
> eoc_mtcars <-
>   mtcars |>
>   as_tibble()
>
> eoc_mtcars
> ```
>
> Show R code
>
> ``` downlit
> glimpse(eoc_mtcars, width = 70)
> #> Rows: 32
> #> Columns: 11
> #> $ mpg  <dbl> 21.0, 21.0, 22.8, 21.4, 18.7, 18.1, 14.3, 24.4, 22.8, 1…
> #> $ cyl  <dbl> 6, 6, 4, 6, 8, 6, 8, 4, 4, 6, 6, 8, 8, 8, 8, 8, 8, 4, 4…
> #> $ disp <dbl> 160.0, 160.0, 108.0, 258.0, 360.0, 225.0, 360.0, 146.7,…
> #> $ hp   <dbl> 110, 110, 93, 110, 175, 105, 245, 62, 95, 123, 123, 180…
> #> $ drat <dbl> 3.90, 3.90, 3.85, 3.08, 3.15, 2.76, 3.21, 3.69, 3.92, 3…
> #> $ wt   <dbl> 2.620, 2.875, 2.320, 3.215, 3.440, 3.460, 3.570, 3.190,…
> #> $ qsec <dbl> 16.46, 17.02, 18.61, 19.44, 17.02, 20.22, 15.84, 20.00,…
> #> $ vs   <dbl> 0, 0, 1, 1, 0, 1, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 1…
> #> $ am   <dbl> 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1…
> #> $ gear <dbl> 4, 4, 4, 3, 3, 3, 3, 4, 4, 4, 4, 3, 3, 3, 3, 3, 3, 4, 4…
> #> $ carb <dbl> 4, 4, 1, 1, 2, 1, 4, 2, 2, 4, 4, 3, 3, 3, 4, 4, 4, 1, 2…
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > eoc_mtcars_fit <- lm(mpg ~ wt + hp, data = eoc_mtcars)
> > autoplot(eoc_mtcars_fit, which = 1, ncol = 1)
> > ```
> >
> > [![Scatter plot of residuals against fitted values with a U-shaped smooth curve. The curve starts near 2, falls to about -1 at a fitted value of 22, and rises back to about 2. The three largest residuals, near 6, are at the two ends.](linear-models-inference_files/figure-html/unnamed-chunk-21-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-21-1.png "Figure 2.4 (a): Residuals versus fitted values")
> >
> > \(a\) [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) versus [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value)
> >
> > Show R code
> >
> > ``` downlit
> > autoplot(eoc_mtcars_fit, which = 2, ncol = 1)
> > ```
> >
> > [![Quantile-quantile plot of the standardized residuals. Most are close to the reference line, but the three largest, near 2.3, are well over it.](linear-models-inference_files/figure-html/unnamed-chunk-22-1.png)](linear-models-inference_files/figure-html/unnamed-chunk-22-1.png "Figure 2.4 (b): QQ plot of the standardized residuals")
> >
> > \(b\) [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) of the [standardized residuals](../chapters/linear-model-diagnostics.llms.md#def-stred)
> >
> > Figure 2.4: Diagnostic plots for the linear model of fuel economy in the `mtcars` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)
>
> Based on the plot of [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) against [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) ([Figure 2.4 (a)](#fig-eoc-lm-diagnostics-resid)) and the [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) ([Figure 2.4 (b)](#fig-eoc-lm-diagnostics-qq)) in [Figure 2.4](#fig-eoc-lm-diagnostics), which assumptions look most questionable?

> **NOTE:**
>
> *Solution 2.6* (Find questionable assumptions in diagnostic plots).
>
> - The plot of [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) against [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) shows curvature and non-constant spread.
> - The [QQ plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-qq-plot) shows mild departures from a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) in the tails.
>
> The assumptions of linearity and [constant variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked) look the most questionable here.

> **NOTE:**
>
> **Exercise 2.7 (Choose a next step after the diagnostics)** Consider the model and plots of [Exercise 2.6](#exr-lm-eoc-diagnostics).
>
> State one practical next step.

> **NOTE:**
>
> *Solution 2.7* (Choose a next step after the diagnostics). A practical next step is to fit a model with a nonlinear term for weight (`wt`), such as a [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) or a [spline](../chapters/generalized-additive-models.llms.md#def-spline), and then to check the diagnostic plots of that model.

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[3\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[4\]

R. V. Hogg, E. A. Tanis, and D. L. Zimmerman, *Probability and statistical inference*, Ninth edition. Boston: Pearson, 2015.

\[5\]

M. H. Kutner, C. J. Nachtsheim, J. Neter, and W. Li, *Applied linear statistical models*. McGraw-Hill, 2005.

\[6\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[7\]

Wiktionary contributors, “Centered — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/centered>

\[8\]

Wiktionary contributors, “Term — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/term>

\[9\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[10\]

D. G. Kleinbaum, L. L. Kupper, A. Nizam, K. Muller, and E. Rosenberg, *Applied regression analysis and other multivariable methods*, 5th ed. Cengage Learning, 2014. Available: <https://www.cengage.com/c/applied-regression-analysis-and-other-multivariable-methods-5e-kleinbaum/9781285051086/>

Back to top
