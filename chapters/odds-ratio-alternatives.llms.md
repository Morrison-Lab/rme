# Alternatives to Reporting Odds Ratios

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-28: 16:05:24 (UTC)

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
options(digits = 6)
```

A [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) can give [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), not only [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR).

> **NOTE:**
>
> From the [Models for Binary Outcomes](../chapters/logistic-regression.llms.md) chapter:
>
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and how to interpret its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

# 1 Objections to odds ratios

Sackett et al. [\[1\]](#ref-sackett1996down) and Norton et al. [\[2\]](#ref-norton2024requiem) object to the use of [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) as an effect measurement.

As we saw in [the figure comparing risk differences, risk ratios, and odds ratios](../chapters/binary-outcome-associations.llms.md#fig-rd-rr-or), the odds ratio is not very closely correlated with the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD), and the risk difference is typically the metric that ultimately matters for policy decisions.

Another objection is that odds ratios (and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and risk differences) depend on the set of covariates in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), even when those covariates are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the exposure of interest and do not interact with that exposure. For example, consider the following model:

$${{\Pr\mathopen{}\left(Y=y \mid X=x, C=c\right)\mathclose{}}} = {{\color{red}{\pi(x,c)}}}^y(1-{{\color{red}{\pi(x,c)}}})^{1-y} \tag{1}$$

$${{\color{red}{\pi(x,c)}}} = {\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_Xx+ \beta_Cc\right\}\mathclose{}} \tag{2}$$

Then:

$$\begin{aligned}
{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} &= {{\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X, C\right]\mathclose{}}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(law of total expectation)}
\\ &= {{\mathbb{E}\mathopen{}\left[{{\color{red}{\pi(X,C)}}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(Bernoulli conditional mean: } {{\mathbb{E}\mathopen{}\left[Y \mid X,C\right]\mathclose{}}} = \pi(X,C) \text{)}
\\ &= {{\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_XX+ \beta_C C\right\}\mathclose{}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(model definition of } \pi\text{)}
\\ &= {{\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_Xx+ \beta_C C\right\}\mathclose{}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(conditioning on } X= x\text{ fixes } X\text{ at } x\text{)}
\\ &= \int_{c \in \mathcal{R}(C)} {\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_Xx+ \beta_C c\right\}\mathclose{}}\, {{\mathbb{p}\mathopen{}\left(C=c \mid X=x\right)\mathclose{}}}\, dc
\\ &\quad \text{(average over the conditional distribution of } C \text{)}
\\ &= \int_{c \in \mathcal{R}(C)} {{\color{red}{\pi(x,c)}}}\, {{\mathbb{p}\mathopen{}\left(C=c \mid X=x\right)\mathclose{}}}\, dc
\\ &\quad \text{(model definition of } \pi\text{, in reverse)}
\end{aligned}
\tag{3}$$

Since the ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ function is nonlinear, we can’t change the order of the [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ operators:

$${{\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_XX+ \beta_CC\right\}\mathclose{}} \mid X\right]\mathclose{}}} \neq {\operatorname{expit}\mathopen{}\left\{{{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_XX+ \beta_CC \mid X\right]\mathclose{}}}\right\}\mathclose{}} \tag{4}$$

In contrast, consider a model with an identity [link function](../chapters/Intro-to-GLMs.llms.md#sec-why-link):

$${{\Pr\mathopen{}\left(Y=y \mid X=x, C=c\right)\mathclose{}}} = {{\color{red}{\pi(x,c)}}}^y(1-{{\color{red}{\pi(x,c)}}})^{1-y} \tag{5}$$

$${{\color{red}{\pi(x,c)}}} = \eta_0 + \beta_Xx+ \beta_Cc \tag{6}$$

Then:

$$\begin{aligned}
{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} &= {{\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X, C\right]\mathclose{}}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(law of total expectation)}
\\ &= {{\mathbb{E}\mathopen{}\left[{{\color{red}{\pi(X,C)}}} \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(Bernoulli conditional mean: } {{\mathbb{E}\mathopen{}\left[Y \mid X,C\right]\mathclose{}}} = \pi(X,C) \text{)}
\\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_XX+ \beta_C C \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(identity-link model definition of } \pi\text{)}
\\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_XX \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_C C \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(linearity of expectation)}
\\ &= \eta_0 + {{\mathbb{E}\mathopen{}\left[\beta_XX \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_C C \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(expectation of a constant)}
\\ &= \eta_0 + \beta_X{{\mathbb{E}\mathopen{}\left[X \mid X=x\right]\mathclose{}}} + \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(constant factors move outside expectations)}
\\ &= \eta_0 + \beta_Xx+ \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
\\ &\quad \text{(} {{\mathbb{E}\mathopen{}\left[X \mid X=x\right]\mathclose{}}} = x\text{)}
\\ &= {{\color{red}{(\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}})}}} + {{\color{teal}{\beta_Xx}}}
\\ &\quad \text{(commute and regroup the terms)}
\end{aligned}
\tag{7}$$

If the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $X$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ no longer depends on $x$, and we can simplify further. Let $\eta_0^* \stackrel{\text{def}}{=}\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}}$ be the new [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). Then:

$$\begin{aligned}
{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} &= {{\color{red}{(\eta_0 + \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}})}}} + {{\color{teal}{\beta_Xx}}}
\\ &\quad \text{(marginal mean under the identity link)}
\\
&= {{\color{red}{(\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}})}}} + {{\color{teal}{\beta_Xx}}}
\\ &\quad \text{(} C \perp\!\!\!\perp X\text{, so } {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} \text{)}
\\&= {{\color{red}{\eta_0^*}}}  + {{\color{teal}{\beta_Xx}}}
\\ &\quad \text{(definition of } \eta_0^* \text{)}
\end{aligned}
\tag{8}$$

Then:

$$\begin{aligned}
\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
&= \frac{\partial}{\partial x} \mathopen{}\left({{\color{red}{\eta_0^*}}} + {{\color{teal}{\beta_Xx}}}\right)\mathclose{}
\\ &\quad \text{(marginal mean when } C \perp\!\!\!\perp X\text{)}
\\ &= \frac{\partial}{\partial x}\eta_0^* + \frac{\partial}{\partial x}\mathopen{}\left(\beta_Xx\right)\mathclose{}
\\ &\quad \text{(linearity of differentiation)}
\\ &= 0 + \frac{\partial}{\partial x}\mathopen{}\left(\beta_Xx\right)\mathclose{}
\\ &\quad \text{(} \eta_0^* \text{ does not depend on } x\text{)}
\\ &= 0 + \beta_X
\\ &\quad \text{(derivative of a linear term)}
\\ &= {{\color{teal}{\beta_X}}}
\\ &\quad \text{(additive identity)}
\end{aligned}
\tag{9}$$

The conditional slope is the same:

$$\begin{aligned}
\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x,C=c\right]\mathclose{}}}
&= \frac{\partial}{\partial x} \mathopen{}\left(\eta_0 + \beta_Xx+ \beta_Cc\right)\mathclose{}
\\ &\quad \text{(identity-link model definition of } \pi\text{)}
\\ &= 0 + \beta_X+ 0
\\ &\quad \text{(term-by-term: only } \beta_Xx\text{ depends on } x\text{)}
\\ &= {{\color{teal}{\beta_X}}}
\\ &\quad \text{(additive identity)}
\end{aligned}
\tag{10}$$

Therefore:

$$\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} = {{\color{teal}{\beta_X}}} = \frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x,C=c\right]\mathclose{}}}
\tag{11}$$

In other words, for a model with an identity link function, if covariates $X$ and $C$ are independent, then the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) with respect to $X$ doesn’t depend on whether $C$ is included in the model (and an analogous result holds if $X$ is [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var) or [categorical](https://morrison-lab.github.io/sds/data.html#def-categorical-var)).

> **NOTE:**
>
> **Exercise 1** Derive ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ and $\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ for the identity-link model in [Equation 6](#eq-or-objections-identity-model), if ${{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx$.

> **NOTE:**
>
> *Solution 1*. $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[\pi(x, C) \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(law of total expectation, conditional on } X= x\text{)}
> \\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_Xx+ \beta_C C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(identity-link model)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(linearity of expectation)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C (\gamma_0 + \gamma_xx)
> \\ &\quad \text{(substitute } {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx\text{)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C \gamma_0 + \beta_C \gamma_xx
> \\ &\quad \text{(distribute)}
> \\ &= (\eta_0 + \beta_C \gamma_0) + (\beta_X+ \beta_C \gamma_x) x
> \\ &\quad \text{(commute and regroup the terms)}
> \end{aligned}
> \tag{12}$$
>
> $$\begin{aligned}
> \frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= \frac{\partial}{\partial x}\mathopen{}\left\{(\eta_0 + \beta_C \gamma_0) + (\beta_X+ \beta_C \gamma_x) x\right\}\mathclose{}
> \\ &\quad \text{(marginal mean from the derivation of } {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} \text{)}
> \\ &= \frac{\partial}{\partial x}(\eta_0 + \beta_C \gamma_0) + \frac{\partial}{\partial x}\mathopen{}\left\{(\beta_X+ \beta_C \gamma_x) x\right\}\mathclose{}
> \\ &\quad \text{(linearity of differentiation)}
> \\ &= \beta_X+ \beta_C \gamma_x
> \\ &\quad \text{(constants have derivative 0; derivative of a linear term)}
> \end{aligned}
> \tag{13}$$
>
> The [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean is still linear in $x$, but its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_X+ \beta_C \gamma_x$ differs from the slope $\beta_X$ at a given value of $C$, unless $\beta_C = 0$ or $\gamma_x= 0$.

> **NOTE:**
>
> **Theorem 1 (Marginal mean under an identity link when the covariates are associated)** In the identity-link model of [Equation 6](#eq-or-objections-identity-model), suppose ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x$. Then:
>
> $${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} = (\eta_0 + \beta_C \gamma_0) + (\beta_X + \beta_C \gamma_x) x$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1](#exr-marginal-model-non-indep), worked in [Solution 1](#sol-marginal-model-non-indep).

> **NOTE:**
>
> **Example 1 (A marginal mean under an identity link)** Suppose $\eta_0 = 0.1$, $\beta_X = 0.05$ and $\beta_C = 0.1$ in the identity-link model of [Equation 6](#eq-or-objections-identity-model), and ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = 1 + 0.5 x$, so that $\gamma_0 = 1$ and $\gamma_x = 0.5$. The code below computes ${\mathbb{E}\mathopen{}\left[Y|X=2\right]\mathclose{}}$ by substituting ${\mathbb{E}\mathopen{}\left[C|X=2\right]\mathclose{}}$ into the model, and from the formula of [Theorem 1](#thm-marginal-mean-nonindep):
>
> Show R code
>
> ``` downlit
> ex_eta0 <- 0.1
> ex_bX <- 0.05
> ex_bC <- 0.1
> ex_g0 <- 1
> ex_gx <- 0.5
> ex_x <- 2
> ex_direct <- ex_eta0 + ex_bX * ex_x + ex_bC * (ex_g0 + ex_gx * ex_x)
> ex_formula <- (ex_eta0 + ex_bC * ex_g0) + (ex_bX + ex_bC * ex_gx) * ex_x
> ```
>
> The direct calculation gives 0.4 and the formula gives 0.4, so the two agree.

> **NOTE:**
>
> **Corollary 1 (Marginal slope under an identity link when the covariates are associated)** Under the assumptions of [Theorem 1](#thm-marginal-mean-nonindep):
>
> $$\frac{\partial}{\partial x}{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} = \beta_X + \beta_C \gamma_x$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1](#exr-marginal-model-non-indep), worked in [Solution 1](#sol-marginal-model-non-indep).

> **NOTE:**
>
> **Example 2 (A marginal slope under an identity link)** Take the parameter values of [Example 1](#exm-marginal-mean-nonindep). Because the marginal mean is linear in $x$, the change in ${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$ from $x = 2$ to $x = 3$ equals its slope. The code below computes that change, and the slope from [Corollary 1](#cor-marginal-slope-nonindep):
>
> Show R code
>
> ``` downlit
> ex_marginal_mean <- function(x) {
>   (0.1 + 0.1 * 1) + (0.05 + 0.1 * 0.5) * x
> }
> ex_change <- ex_marginal_mean(3) - ex_marginal_mean(2)
> ex_slope <- 0.05 + 0.1 * 0.5
> ```
>
> The change is 0.1 and the slope formula gives 0.1, so the two agree. The slope exceeds the conditional slope $\beta_X = 0.05$, because $\beta_C \gamma_x = 0.05$ is positive.

> **NOTE:**
>
> **Exercise 2** Derive ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ and $\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$, if instead of the identity-link model in [Equation 6](#eq-or-objections-identity-model), the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is
>
> $$\pi(x,c) = \eta_0 + \beta_Xx+ \beta_Cc +\beta_{XC}xc \tag{14}$$
>
> and ${{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx$.

> **NOTE:**
>
> *Solution 2*. $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[\pi(x, C) \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(law of total expectation, conditional on } X= x\text{)}
> \\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_Xx+ \beta_C C + \beta_{XC}xC \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(interaction model)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} + \beta_{XC}x{{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(linearity of expectation)}
> \\ &= \eta_0 + \beta_Xx+ (\beta_C + \beta_{XC}x){{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(factor out } {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} \text{)}
> \\ &= \eta_0 + \beta_Xx+ (\beta_C + \beta_{XC}x)(\gamma_0 + \gamma_xx)
> \\ &\quad \text{(substitute } {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx\text{)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C\gamma_0 + \beta_C\gamma_xx+ \beta_{XC}\gamma_0 x+ \beta_{XC}\gamma_xx^2
> \\ &\quad \text{(distribute)}
> \\ &= (\eta_0 + \beta_C\gamma_0) + (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) x+ \beta_{XC}\gamma_xx^2
> \\ &\quad \text{(commute and regroup the terms)}
> \end{aligned}
> \tag{15}$$
>
> $$\begin{aligned}
> \frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= \frac{\partial}{\partial x}\mathopen{}\left\{(\eta_0 + \beta_C\gamma_0) + (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) x+ \beta_{XC}\gamma_xx^2\right\}\mathclose{}
> \\ &\quad \text{(marginal mean from the derivation of } {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} \text{)}
> \\ &= \frac{\partial}{\partial x}(\eta_0 + \beta_C\gamma_0) + \frac{\partial}{\partial x}\mathopen{}\left\{(\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) x\right\}\mathclose{}
> \\ &\quad + \frac{\partial}{\partial x}\mathopen{}\left(\beta_{XC}\gamma_xx^2\right)\mathclose{}
> \\ &\quad \text{(linearity of differentiation)}
> \\ &= \frac{\partial}{\partial x}\mathopen{}\left\{(\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) x\right\}\mathclose{} + \frac{\partial}{\partial x}\mathopen{}\left(\beta_{XC}\gamma_xx^2\right)\mathclose{}
> \\ &\quad \text{(derivative of a constant)}
> \\ &= (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) + \frac{\partial}{\partial x}\mathopen{}\left(\beta_{XC}\gamma_xx^2\right)\mathclose{}
> \\ &\quad \text{(derivative of a linear term)}
> \\ &= (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) + 2\beta_{XC}\gamma_xx
> \\ &\quad \text{(power rule)}
> \end{aligned}
> \tag{16}$$
>
> Adding the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) changes the functional form of ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$. The [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean is now [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) in $x$ (whenever $\beta_{XC} \neq 0$ and $\gamma_x\neq 0$), even though the model is linear in $x$ at each value of $c$, and the marginal [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) now varies with $x$.

> **NOTE:**
>
> **Theorem 2 (Marginal mean under an identity link with an interaction)** Suppose $\pi(x,c) = \eta_0 + \beta_Xx + \beta_Cc +\beta_{XC}xc$ and ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x$. Then:
>
> $${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} =
> (\eta_0 + \beta_C\gamma_0)
> + (\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) x
> + \beta_{XC}\gamma_x x^2$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2](#exr-marginal-model-non-indep-interaction), worked in [Solution 2](#sol-marginal-model-non-indep-interaction).

> **NOTE:**
>
> **Example 3 (A marginal mean under an identity link with an interaction)** Suppose $\eta_0 = 0.1$, $\beta_X = 0.05$, $\beta_C = 0.1$ and $\beta_{XC} = 0.02$, and ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = 1 + 0.5 x$, so that $\gamma_0 = 1$ and $\gamma_x = 0.5$. The code below computes ${\mathbb{E}\mathopen{}\left[Y|X=2\right]\mathclose{}}$ by substituting ${\mathbb{E}\mathopen{}\left[C|X=2\right]\mathclose{}}$ into the model, and from the formula of [Theorem 2](#thm-marginal-mean-nonindep-interaction):
>
> Show R code
>
> ``` downlit
> ex_eta0 <- 0.1
> ex_bX <- 0.05
> ex_bC <- 0.1
> ex_bXC <- 0.02
> ex_g0 <- 1
> ex_gx <- 0.5
> ex_x <- 2
> ex_ec <- ex_g0 + ex_gx * ex_x
> ex_direct <- ex_eta0 + ex_bX * ex_x + ex_bC * ex_ec + ex_bXC * ex_x * ex_ec
> ex_formula <- (ex_eta0 + ex_bC * ex_g0) +
>   (ex_bX + ex_bC * ex_gx + ex_bXC * ex_g0) * ex_x +
>   ex_bXC * ex_gx * ex_x^2
> ```
>
> The direct calculation gives 0.48 and the formula gives 0.48, so the two agree.

> **NOTE:**
>
> **Corollary 2 (Marginal slope under an identity link with an interaction)** Under the assumptions of [Theorem 2](#thm-marginal-mean-nonindep-interaction):
>
> $$\frac{\partial}{\partial x}{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
> = (\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) + 2\beta_{XC}\gamma_x x$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 2](#exr-marginal-model-non-indep-interaction), worked in [Solution 2](#sol-marginal-model-non-indep-interaction).

> **NOTE:**
>
> **Example 4 (A marginal slope under an identity link with an interaction)** Take the parameter values of [Example 3](#exm-marginal-mean-nonindep-interaction). Because the marginal mean is now quadratic in $x$, its slope varies with $x$. The code below approximates the slope at $x = 2$ and $x = 4$ with a central difference, and compares it with the formula of [Corollary 2](#cor-marginal-slope-nonindep-interaction):
>
> Show R code
>
> ``` downlit
> ex_marginal_mean <- function(x) {
>   (0.1 + 0.1 * 1) + (0.05 + 0.1 * 0.5 + 0.02 * 1) * x + 0.02 * 0.5 * x^2
> }
> ex_h <- 1e-4
> ex_slope_numeric <- sapply(
>   c(2, 4),
>   function(x) (ex_marginal_mean(x + ex_h) - ex_marginal_mean(x - ex_h)) / (2 * ex_h)
> )
> ex_slope_formula <- (0.05 + 0.1 * 0.5 + 0.02 * 1) + 2 * 0.02 * 0.5 * c(2, 4)
> ```
>
> At $x = 2$ and $x = 4$, the central differences are 0.16, 0.2 and the formula gives 0.16, 0.2, so the two agree, and the slope increases with $x$.

> **NOTE:**
>
> *Remark 1* (A logistic model estimates each coefficient relative to its error scale). One way to read a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) is that the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) happens when an unseen score $\beta_0 + \beta_1 x+ \sigma \varepsilon$ is above 0, where $\varepsilon$ has a [standard logistic distribution](https://en.wikipedia.org/wiki/Logistic_distribution). The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) show only whether the score is above 0, so doubling $\beta_0$, $\beta_1$, and $\sigma$ together changes nothing that we can observe. The model [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) $\beta_1 / \sigma$, not $\beta_1$ [\[3\]](#ref-norton2018logodds), “Derivation of Odds Ratio”.

> **NOTE:**
>
> *Remark 2* (Adding an independent covariate can move the odds ratio away from 1).
>
> Suppose that a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the exposure and helps to [predict](../chapters/Linear-models-overview.llms.md#def-predicted-value) the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Adding it to a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) moves some of the unexplained variation into the model. The scale $\sigma$ in [Remark 1](#rem-logistic-scale) falls, and the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of the exposure moves away from 1, even though the covariate does not confound the exposure [\[3\]](#ref-norton2018logodds), “Sigma”.
>
> So odds ratios from models with different covariates, or from different studies, are not directly comparable. Norton and Dowd recommend average marginal effects, such as a [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) averaged over the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), unless the study is a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) [\[3\]](#ref-norton2018logodds), “Conclusions”.
>
> For shorter articles on the same topic, see Norton et al. [\[4\]](#ref-norton2018odds) and Norton et al. [\[5\]](#ref-norton2019marginal).

# 2 Estimating risk ratios and risk differences

## 2.1 Deriving risk ratios and risk differences from logistic regression models

If you want to report [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) or [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) instead of [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR), you can obtain estimates from [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression), as long as you didn’t stratify sampling by the outcome; in other words, not in case-control studies (see [Odds Ratios in Case-Control Studies](../chapters/binary-outcome-associations.llms.md#sec-CC-studies)).

### 2.1.1 Computing marginal risk differences

> **NOTE:**
>
> This section is **optional for 2026** and will not be tested on exams.

#### Conceptual approach

To compute [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) or [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) from [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression):

- Apply the expit function ([definition](../chapters/binary-outcome-associations.llms.md#def-expit)) to the linear predictor for each covariate pattern to compute the (estimated) risks,
- Then take the differences or ratios of the risks, as needed.

> **NOTE:**
>
> **Definition 1 (Conditional predicted risk, conditional risk)**
>
> The **conditional predicted risk** or **conditional risk** of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ and value $z$ of a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $Z$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) that $Y= 1$, given that the exposure is $a$ and the covariate is $z$. It is denoted ${\pi\mathopen{}\left(a, z\right)\mathclose{}}$:
>
> $${\pi\mathopen{}\left(a, z\right)\mathclose{}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y= 1 \mid A= a, Z = z\right)\mathclose{}}}
> \tag{17}$$

> **NOTE:**
>
> **Example 5 (Conditional risks of coronary heart disease at age 50)** This example uses the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Let $A= 1$ for men with Type A behavior and $A= 0$ for men with Type B behavior (variable `dibpat`). Let $Z$ be a man’s age in years (variable `age`). Let $Y= 1$ for men who developed coronary heart disease (CHD) by 1969 (variable `chd69`).
>
> Show R code
>
> ``` downlit
> library(dplyr)
> library(haven)
>
> wcgs_clean <- rmb::wcgs |>
>   haven::as_factor() |>
>   mutate(
>     dibpat = dibpat |> relevel(ref = "Type B"),
>     chd69_binary = as.numeric(chd69 == "Yes")
>   ) |>
>   filter(!is.na(chd69_binary), !is.na(dibpat), !is.na(age))
>
> risk_by_age <- wcgs_clean |>
>   summarize(
>     men = n(),
>     cases = sum(chd69_binary),
>     risk = cases / men,
>     .by = c(dibpat, age)
>   )
> risks_at_50 <- risk_by_age |>
>   filter(age == 50) |>
>   arrange(desc(dibpat))
> risks_at_50
> ```
>
> The [conditional risk](#def-cond-predicted-risk) for Type A men aged 50 is ${\pi\mathopen{}\left(1, 50\right)\mathclose{}}$. One [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of it is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of those men who developed CHD:
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(1, 50\right)\mathclose{}}
> &= \frac{8}{76}
> && \text{(CHD cases divided by men)}
> \\
> &\approx 0.105
> && \text{(divide)}
> \end{aligned}
> \tag{18}$$
>
> [Figure 1](#fig-cond-risk-by-age) shows the same proportion at every age. Each one comes from a small group of men, so the [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) scatter widely.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > risk_by_age_plot <- ggplot2::ggplot(risk_by_age) +
> >   ggplot2::aes(x = age, y = risk, color = dibpat) +
> >   ggplot2::geom_point(ggplot2::aes(size = men, shape = dibpat), alpha = 0.7) +
> >   ggplot2::labs(
> >     x = "Age (years)",
> >     y = "Risk of CHD by 1969",
> >     color = "Behavior",
> >     shape = "Behavior",
> >     linetype = "Behavior",
> >     size = "Number of men"
> >   ) +
> >   ggplot2::theme_bw()
> > risk_by_age_plot
> > ```
> >
> > [![Scatter plot of the proportion of men with coronary heart disease against age, from 39 to 59 years, for Type A and Type B men. Both sets of points scatter widely and tend to rise with age. At most ages the Type A point is above the Type B point. Points at younger ages are larger, since they stand for more men.](odds-ratio-alternatives_files/figure-revealjs/cond-risk-by-age-1.png)](odds-ratio-alternatives_files/figure-revealjs/cond-risk-by-age-1.png "Figure 1: Proportion of men in the WCGS who developed CHD by 1969, by age and behavior pattern.")
> >
> > Figure 1: [Proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of men in the WCGS who developed CHD by 1969, by age and behavior pattern.

> **NOTE:**
>
> **Theorem 3 (Under logistic regression, the conditional risk is the expit of the linear predictor)** If a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) has a [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ and a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $Z$,
>
> $${\operatorname{logit}\mathopen{}\left\{{\pi\mathopen{}\left(a, z\right)\mathclose{}}\right\}\mathclose{}} = \beta_0 + \beta_{A} a+ \beta_Z z
> \tag{19}$$
>
> then the [conditional risk](#def-cond-predicted-risk) ${\pi\mathopen{}\left(a, z\right)\mathclose{}}$ is the [expit](../chapters/binary-outcome-associations.llms.md#def-expit) of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $${\pi\mathopen{}\left(a, z\right)\mathclose{}} = {\operatorname{expit}\mathopen{}\left\{\beta_0 + \beta_{A} a+ \beta_Z z\right\}\mathclose{}}
> \tag{20}$$

> **NOTE:**
>
> *Proof*. The [expit function](../chapters/binary-outcome-associations.llms.md#def-expit) is the [inverse](../chapters/binary-outcome-associations.llms.md#thm-logit-expit) of the [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn), so:
>
> $$\begin{aligned}
> {\pi\mathopen{}\left(a, z\right)\mathclose{}}
> &= {\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{{\pi\mathopen{}\left(a, z\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(expit undoes logit)}
> \\
> &= {\operatorname{expit}\mathopen{}\left\{\beta_0 + \beta_{A} a+ \beta_Z z\right\}\mathclose{}}
> && \text{(substitute the model)}
> \end{aligned}
> \tag{21}$$
>
> The last line of [Equation 21](#eq-logistic-cond-risk-proof) is the right side of [Equation 20](#eq-logistic-cond-risk).

> **NOTE:**
>
> **Example 6 (Conditional risks at age 50 from a logistic regression model)** In [Example 5](#exm-cond-predicted-risk), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk](#def-cond-predicted-risk) at each age comes from the men of that age only. A [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for CHD with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) behavior pattern and age uses all the men at once:
>
> Show R code
>
> ``` downlit
> fit <- glm(
>   chd69_binary ~ dibpat + age,
>   data = wcgs_clean,
>   family = "binomial"
> )
> b <- coef(fit)
> b
> #>  (Intercept) dibpatType A          age 
> #>   -6.1417051    0.7994295    0.0686824
> ```
>
> By [Theorem 3](#thm-logistic-cond-risk), the estimated conditional risk for Type A men aged 50 is:
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(1, 50\right)\mathclose{}}
> &= {\operatorname{expit}\mathopen{}\left\{\hat{\beta}_0 + \hat{\beta}_{A} \cdot 1 + \hat{\beta}_Z \cdot 50\right\}\mathclose{}}
> && \text{(theorem)}
> \\
> &\approx {\operatorname{expit}\mathopen{}\left\{-6.1417 + 0.7994 \cdot 1 + 0.0687 \cdot 50\right\}\mathclose{}}
> && \text{(substitute)}
> \\
> &\approx 0.1292
> && \text{(evaluate)}
> \end{aligned}
> \tag{22}$$
>
> The value for Type B men aged 50 leaves out $\hat{\beta}_{A}$:
>
> $${\hat{\pi}\mathopen{}\left(0, 50\right)\mathclose{}} \approx 0.0625
> \tag{23}$$
>
> [Figure 2](#fig-logistic-cond-risk) draws the estimated conditional risks at every age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_ages <- 39:59
> > fitted_risks <- risk_by_age |>
> >   distinct(dibpat) |>
> >   tidyr::expand_grid(age = wcgs_ages)
> > fitted_risks$risk <- predict(fit, newdata = fitted_risks, type = "response")
> >
> > risk_by_age_plot +
> >   ggplot2::geom_line(ggplot2::aes(linetype = dibpat), data = fitted_risks)
> > ```
> >
> > [![The scatter plot of the proportion of men with coronary heart disease against age, with one rising curve for each behavior pattern. The Type A curve rises from about 0.06 at age 39 to 0.22 at age 59. The Type B curve stays below it, rising from about 0.03 to 0.11. The points scatter around the curves.](odds-ratio-alternatives_files/figure-revealjs/logistic-cond-risk-1.png)](odds-ratio-alternatives_files/figure-revealjs/logistic-cond-risk-1.png "Figure 2: Conditional risks of CHD, estimated with the logistic regression model (curves). Each symbol shows the proportion of men at one age who developed CHD.")
> >
> > Figure 2: [Conditional risks](#def-cond-predicted-risk) of CHD, [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) (curves). Each symbol shows the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of men at one age who developed CHD.

> **NOTE:**
>
> **Definition 2 (Conditional risk difference)**
>
> The **conditional risk difference** at value $z$ of a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) levels 1 and 0, computed from the two [conditional risks](#def-cond-predicted-risk) at $z$. It is denoted $\operatorname{RD}\mathopen{}\left(z\right)\mathclose{}$:
>
> $$\operatorname{RD}\mathopen{}\left(z\right)\mathclose{} \stackrel{\text{def}}{=}{\pi\mathopen{}\left(1, z\right)\mathclose{}} - {\pi\mathopen{}\left(0, z\right)\mathclose{}}
> \tag{24}$$

> **NOTE:**
>
> **Example 7 (Conditional risk difference at age 50)** [Example 6](#exm-logistic-cond-risk) computes the two [conditional risks](#def-cond-predicted-risk) of CHD at age 50. They give the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk difference](#def-cond-rd) between Type A and Type B men of that age:
>
> Show R code
>
> ``` downlit
> cond_contrasts <- fitted_risks |>
>   tidyr::pivot_wider(names_from = dibpat, values_from = risk) |>
>   mutate(rd = `Type A` - `Type B`, rr = `Type A` / `Type B`)
> contrasts_at_50 <- cond_contrasts |>
>   filter(age == 50)
> contrasts_at_50
> ```
>
> $$\begin{aligned}
> \widehat{\operatorname{RD}}\mathopen{}\left(50\right)\mathclose{}
> &= {\hat{\pi}\mathopen{}\left(1, 50\right)\mathclose{}} - {\hat{\pi}\mathopen{}\left(0, 50\right)\mathclose{}}
> && \text{(definition)}
> \\
> &\approx 0.1292 - 0.0625
> && \text{(substitute the estimates)}
> \\
> &\approx 0.0667
> && \text{(subtract)}
> \end{aligned}
> \tag{25}$$
>
> [Figure 3](#fig-cond-rd) shows that the estimated conditional risk difference depends on age.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(cond_contrasts) +
> >   ggplot2::aes(x = age, y = rd) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = contrasts_at_50, size = 3) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(x = "Age (years)", y = "Risk difference, Type A minus Type B") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Curve of the estimated conditional risk difference against age. It rises from about 0.03 at age 39 to about 0.11 at age 59. A dot marks the value at age 50, about 0.07.](odds-ratio-alternatives_files/figure-revealjs/cond-rd-by-age-1.png)](odds-ratio-alternatives_files/figure-revealjs/cond-rd-by-age-1.png "Figure 3: Estimated conditional risk difference between Type A and Type B men, by age. The dot marks age 50.")
> >
> > Figure 3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk difference](#def-cond-rd) between Type A and Type B men, by age. The dot marks age 50.

> **NOTE:**
>
> **Definition 3 (Conditional risk ratio)**
>
> The **conditional risk ratio** at value $z$ of a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) that compares [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level 1 with level 0, computed from the two [conditional risks](#def-cond-predicted-risk) at $z$. It is denoted $\operatorname{RR}\mathopen{}\left(z\right)\mathclose{}$:
>
> $$\operatorname{RR}\mathopen{}\left(z\right)\mathclose{} \stackrel{\text{def}}{=}\frac{{\pi\mathopen{}\left(1, z\right)\mathclose{}}}{{\pi\mathopen{}\left(0, z\right)\mathclose{}}}
> \tag{26}$$

> **NOTE:**
>
> **Example 8 (Conditional risk ratio at age 50, beside the risk difference)** The two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risks](#def-cond-predicted-risk) in [Example 7](#exm-cond-rd) also give the estimated [conditional risk ratio](#def-cond-rrr) at age 50:
>
> $$\begin{aligned}
> \widehat{\operatorname{RR}}\mathopen{}\left(50\right)\mathclose{}
> &= \frac{{\hat{\pi}\mathopen{}\left(1, 50\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(0, 50\right)\mathclose{}}}
> && \text{(definition)}
> \\
> &\approx \frac{0.1292}{0.0625}
> && \text{(substitute the estimates)}
> \\
> &\approx 2.07
> && \text{(divide)}
> \end{aligned}
> \tag{27}$$
>
> [Table 1](#tbl-cond-rd-rr) lists the two conditional risks and the two comparisons. All four values are conditional on age, since they compare men of the same age, 50 years.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cond_values <- tibble::tribble(
> >   ~Quantity, ~Estimate,
> >   "$\\eprobf{1, 50}$", contrasts_at_50[["Type A"]],
> >   "$\\eprobf{0, 50}$", contrasts_at_50[["Type B"]],
> >   "$\\eRD\\paren{50}$", contrasts_at_50$rd,
> >   "$\\eRR\\paren{50}$", contrasts_at_50$rr
> > )
> > knitr::kable(cond_values, digits = 3)
> > ```
> >
> > | Quantity | Estimate |
> > |:---|---:|
> > | ${\hat{\pi}\mathopen{}\left(1, 50\right)\mathclose{}}$ | 0.129 |
> > | ${\hat{\pi}\mathopen{}\left(0, 50\right)\mathclose{}}$ | 0.063 |
> > | $\widehat{\operatorname{RD}}\mathopen{}\left(50\right)\mathclose{}$ | 0.067 |
> > | $\widehat{\operatorname{RR}}\mathopen{}\left(50\right)\mathclose{}$ | 2.066 |
> >
> > Table 1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risks](#def-cond-predicted-risk), [conditional risk difference](#def-cond-rd), and [conditional risk ratio](#def-cond-rrr) of CHD at age 50.
>
> [Figure 4](#fig-cond-rr) shows that the estimated conditional risk ratio falls with age, while the [conditional risk difference](#def-cond-rd) in [Figure 3](#fig-cond-rd) rises.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(cond_contrasts) +
> >   ggplot2::aes(x = age, y = rr) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = contrasts_at_50, size = 3) +
> >   ggplot2::labs(x = "Age (years)", y = "Risk ratio, Type A over Type B") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Curve of the estimated conditional risk ratio against age. It falls slowly from about 2.14 at age 39 to about 1.96 at age 59. A dot marks the value at age 50, about 2.07.](odds-ratio-alternatives_files/figure-revealjs/cond-rr-by-age-1.png)](odds-ratio-alternatives_files/figure-revealjs/cond-rr-by-age-1.png "Figure 4: Estimated conditional risk ratio of Type A to Type B men, by age. The dot marks age 50.")
> >
> > Figure 4: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk ratio](#def-cond-rrr) of Type A to Type B men, by age. The dot marks age 50.

#### Marginal vs. conditional effects

Note that these [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) are **conditional** on the covariate value $z$. In many applications, we want to summarize the effect across the population, which requires computing a **marginal** risk difference or risk ratio.

> **NOTE:**
>
> **Definition 4 (Observed marginal risk)**
>
> The **observed marginal risk** at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ among the people whose exposure is $a$ [\[6, Sec. 1.5\]](#ref-hernan2020causal). It is denoted ${\pi\mathopen{}\left(a\right)\mathclose{}}$:
>
> $${\pi\mathopen{}\left(a\right)\mathclose{}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y= 1 \mid A= a\right)\mathclose{}}}
> \tag{28}$$

> **NOTE:**
>
> **Example 9 (Observed marginal risks of coronary heart disease)** [Example 8](#exm-cond-rd-rr) uses the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Let $A= 1$ for men with Type A behavior and $A= 0$ for men with Type B behavior. Let $Y= 1$ for men who developed coronary heart disease (CHD) by 1969.
>
> Show R code
>
> ``` downlit
> pi1_direct <- mean(wcgs_clean$chd69_binary[wcgs_clean$dibpat == "Type A"])
> pi0_direct <- mean(wcgs_clean$chd69_binary[wcgs_clean$dibpat == "Type B"])
> round(pi1_direct, 3)
> #> [1] 0.112
> ```
>
> The [observed marginal risk](#def-observed-marginal-risk) for Type A men is ${\pi\mathopen{}\left(1\right)\mathclose{}} = {{\Pr\mathopen{}\left(Y= 1 \mid A= 1\right)\mathclose{}}}$. Its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the Type A men who developed CHD:
>
> $${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} = 0.112
> \tag{29}$$
>
> [Figure 5](#fig-observed-marginal-risk-direct) compares it with the estimate for the Type B men.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > direct_risks <- tibble::tribble(
> >   ~behavior, ~risk,
> >   "Type A", pi1_direct,
> >   "Type B", pi0_direct
> > )
> >
> > ggplot2::ggplot(direct_risks) +
> >   ggplot2::aes(x = behavior, y = risk) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::labs(x = "Behavior pattern", y = "Estimated risk of CHD") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two bars of the estimated risk of coronary heart disease by 1969. The bar for Type A men is at about 0.11. The bar for Type B men is about half as high, at about 0.05.](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-risk-direct-1.png)](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-risk-direct-1.png "Figure 5: Estimated observed marginal risks of CHD by 1969 for the two behavior patterns in the WCGS.")
> >
> > Figure 5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risks](#def-observed-marginal-risk) of CHD by 1969 for the two behavior patterns in the WCGS.

> **NOTE:**
>
> *Remark 3* (An average over the covariates). [Definition 4](#def-observed-marginal-risk) [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) over every [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) in one step. When a model also conditions on covariates $Z$, the [observed marginal risk](#def-observed-marginal-risk) ${\pi\mathopen{}\left(a\right)\mathclose{}}$ is an average of the [conditional risks](#def-cond-predicted-risk) ${\pi\mathopen{}\left(a, z\right)\mathclose{}}$. That average uses the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $Z$ among the people with $A= a$.

> **NOTE:**
>
> **Theorem 4 (The observed marginal risk is a conditional expectation)** Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). The [observed marginal risk](#def-observed-marginal-risk) at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is the [conditional expectation](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [conditional risk](#def-cond-predicted-risk) ${{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}$ among the people whose exposure is $a$:
>
> $${\pi\mathopen{}\left(a\right)\mathclose{}} = {{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid{{\color{red}{A= a}}}\right]\mathclose{}}}
> \tag{30}$$

> **NOTE:**
>
> *Proof*. Suppose that $Z$ is a [continuous random variable](https://morrison-lab.github.io/pds/#def-crv). (For a [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) $Z$, a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) replaces each [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral).)
>
> $$\begin{aligned}
> {\pi\mathopen{}\left(a\right)\mathclose{}}
> &= {{\Pr\mathopen{}\left(Y= 1 \mid A= a\right)\mathclose{}}}
> && \text{(definition of observed marginal risk)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\Pr\mathopen{}\left(Y= 1 \mid A= a, Z = z\right)\mathclose{}}}\, {{\color{red}{{{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}}}}\, dz
> && \text{(law of total probability)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\color{teal}{{\pi\mathopen{}\left(a, z\right)\mathclose{}}}}}\, {{\color{red}{{{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}}}}\, dz
> && \text{(definition of conditional risk)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid{{\color{red}{A= a}}}\right]\mathclose{}}}
> && \text{(expectation of a function of } Z \text{)}
> \end{aligned}
> \tag{31}$$

> **NOTE:**
>
> **Example 10 (Observed marginal risk as an average over age groups)** [Example 9](#exm-observed-marginal-risk-direct) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [observed marginal risk](#def-observed-marginal-risk) for Type A men directly. Let $Z$ be the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of an age of 50 years or older.
>
> Show R code
>
> ``` downlit
> wcgs_clean$age_ge50 <- as.numeric(wcgs_clean$age >= 50)
> wcgs_exposed <- wcgs_clean[wcgs_clean$dibpat == "Type A", ]
> pi1_z0 <- mean(wcgs_exposed$chd69_binary[wcgs_exposed$age_ge50 == 0])
> pi1_z1 <- mean(wcgs_exposed$chd69_binary[wcgs_exposed$age_ge50 == 1])
> p_z1_a1 <- mean(wcgs_exposed$age_ge50)
> round(p_z1_a1, 3)
> #> [1] 0.329
> ```
>
> Among the Type A men, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risks](#def-cond-predicted-risk) are ${\hat{\pi}\mathopen{}\left(1, 0\right)\mathclose{}} = 0.089$ under age 50 and ${\hat{\pi}\mathopen{}\left(1, 1\right)\mathclose{}} = 0.159$ at age 50 or older. The estimated [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(Z = 1 \mid A= 1\right)\mathclose{}}}$ of being 50 or older is 0.329. By [Theorem 4](#thm-observed-marginal-risk):
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}
> &= (1 - 0.329)(0.089)
> + (0.329)(0.159)
> && \text{(average over the age groups)}
> \\ &= 0.112
> && \text{(arithmetic)}
> \end{aligned}
> \tag{32}$$
>
> This average equals the direct estimate in [Equation 29](#eq-exm-observed-marginal-risk-direct). [Figure 6](#fig-observed-marginal-risk) shows the two conditional risks and their average.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_group_risks <- tibble::tribble(
> >   ~age_group, ~risk, ~share,
> >   "Under 50", pi1_z0, 1 - p_z1_a1,
> >   "50 or older", pi1_z1, p_z1_a1
> > ) |>
> >   dplyr::mutate(age_group = forcats::fct_inorder(age_group))
> >
> > ggplot2::ggplot(age_group_risks) +
> >   ggplot2::aes(x = age_group, y = risk, size = share) +
> >   ggplot2::geom_point() +
> >   ggplot2::geom_hline(yintercept = pi1_direct, linetype = "dashed") +
> >   ggplot2::scale_size_area(max_size = 10) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Age (years)",
> >     y = "Estimated risk of CHD",
> >     size = "Share of the Type A men"
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two points for the estimated risk of coronary heart disease among Type A men: about 0.09 under age 50 and about 0.16 at age 50 or older. A dashed horizontal line at about 0.11 marks the average. The larger point, for men under 50, is closer to the line.](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-risk-average-1.png)](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-risk-average-1.png "Figure 6: Estimated conditional risks of CHD among Type A men, by age group. The dashed line marks the observed marginal risk. It is closer to the risk of the larger group.")
> >
> > Figure 6: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risks](#def-cond-predicted-risk) of CHD among Type A men, by age group. The dashed line marks the [observed marginal risk](#def-observed-marginal-risk). It is closer to the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of the larger group.

> **NOTE:**
>
> The rest of this section previews causal-inference concepts — [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes), [consistency](../chapters/causal-inference.llms.md#def-consistency), [exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [positivity](../chapters/causal-inference.llms.md#def-positivity) — that are formally defined and developed fully in [the causal inference chapter](../chapters/causal-inference.llms.md).

In causal inference, [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^a$ represent the outcome each unit would have under exposure level $a$. Population-level causal [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) summarize these potential outcomes:

> **NOTE:**
>
> **Definition 5 (Potential mean, mean potential outcome)**
>
> The **potential mean** or **mean potential outcome** at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) the [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^{a}$ [\[6, Sec. 1.2\]](#ref-hernan2020causal). It is denoted $\mu_{a}$:
>
> $$\mu_{a} \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y^{a}\right]\mathclose{}}
> \tag{33}$$

> **NOTE:**
>
> *Remark 4* (Interpretation of the potential mean). The [potential mean](#def-potential-mean) $\mu_{a}$ is what the average [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) would be if the entire [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) had [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level $a$.

> **NOTE:**
>
> **Example 11 (Potential mean for Type A behavior)**
>
> [Example 9](#exm-observed-marginal-risk-direct) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of CHD among the men in the WCGS who had Type A behavior:
>
> $${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} = 0.112
> \tag{34}$$
>
> Suppose, hypothetically, that the same [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the whole cohort would have developed CHD by 1969 if every man in it had shown Type A behavior ($a= 1$). Under that supposition, the [potential mean](#def-potential-mean) for the cohort is:
>
> $$\mu_1 = 0.112
> \tag{35}$$

For a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), the potential mean is a probability, which we give its own name:

> **NOTE:**
>
> **Definition 6 (Causal marginal risk, counterfactual risk, potential probability, potential marginal risk)**
>
> The **causal marginal risk**, also called the **counterfactual risk**, **potential probability**, or **potential marginal risk**, at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\Pr(Y^{a} = 1)$ that the [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^{a}$ of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) equals 1 [\[6, Sec. 1.2\]](#ref-hernan2020causal). It is denoted $\pi_{a}$:
>
> $$\pi_{a} \stackrel{\text{def}}{=}\Pr(Y^{a} = 1)
> \tag{36}$$

> **NOTE:**
>
> *Remark 5* (Name used in these notes). These notes use the name [causal marginal risk](#def-causal-marginal-risk) throughout, since it matches the name [observed marginal risk](#def-observed-marginal-risk).

> **NOTE:**
>
> **Example 12 (Causal marginal risk for Type A behavior)**
>
> [Example 11](#exm-potential-mean) supposes a [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the WCGS cohort who would have developed CHD if every man in it had shown Type A behavior. That proportion is the [causal marginal risk](#def-causal-marginal-risk) for Type A behavior:
>
> $$\pi_{1} = 0.112
> \tag{37}$$

> **NOTE:**
>
> **Theorem 5 (The causal marginal risk equals the potential mean)** If the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is a [binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var) with the values 0 and 1, then the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$ is equal to the [potential mean](#def-potential-mean) $\mu_{a}$:
>
> $$\pi_{a} = \mu_{a}
> \tag{38}$$

> **NOTE:**
>
> *Proof*. The [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^{a}$ takes only the values 0 and 1:
>
> $$\begin{aligned}
> \mu_{a}
> &= {\mathbb{E}\mathopen{}\left[Y^{a}\right]\mathclose{}}
> && \text{(definition of the potential mean)}
> \\
> &= 1 \cdot \Pr(Y^{a} = 1) + 0 \cdot \Pr(Y^{a} = 0)
> && \text{(expectation of a binary variable)}
> \\
> &= \Pr(Y^{a} = 1)
> && \text{(simplify)}
> \\
> &= \pi_{a}
> && \text{(definition of the causal marginal risk)}
> \end{aligned}
> \tag{39}$$
>
> The two ends of [Equation 39](#eq-causal-marginal-risk-equals-mean-proof) are the two sides of [Equation 38](#eq-causal-marginal-risk-equals-mean).

> **NOTE:**
>
> **Example 13 (The two values for Type A behavior agree)**
>
> [Example 12](#exm-causal-marginal-risk-illustration) supposes a [causal marginal risk](#def-causal-marginal-risk) of $\pi_{1} = 0.112$. The [potential mean](#def-potential-mean) computed from it is:
>
> $$\begin{aligned}
> \mu_1
> &= 1 \cdot 0.112 + 0 \cdot 0.888
> && \text{(expectation of a binary variable)}
> \\
> &= 0.112
> && \text{(simplify)}
> \end{aligned}
> \tag{40}$$
>
> The result is equal to $\pi_{1}$, as [Theorem 5](#thm-causal-marginal-risk-equals-mean) says.

Under three assumptions ([consistency](../chapters/causal-inference.llms.md#def-consistency), [conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [positivity](../chapters/causal-inference.llms.md#def-positivity)), the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$ can be expressed in terms of observed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):

> **NOTE:**
>
> **Theorem 6 (The causal marginal risk is an expectation over the whole population)** Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). Assume [consistency](../chapters/causal-inference.llms.md#def-consistency), [conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability) given $Z$, and [positivity](../chapters/causal-inference.llms.md#def-positivity). Then the [causal marginal risk](#def-causal-marginal-risk) at level $a$ of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) the [conditional risk](#def-cond-predicted-risk) ${{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}$:
>
> $$\pi_{a} = {\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}}
> \tag{41}$$
>
> This [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is over the [marginal distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) of $Z$, not its [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) ${{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}$.

> **NOTE:**
>
> *Proof*. Suppose that $Z$ is a [continuous random variable](https://morrison-lab.github.io/pds/#def-crv). (For a [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) $Z$, a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) replaces each [integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral).)
>
> $$\begin{aligned}
> \pi_{a}
> &= {\Pr\mathopen{}\left(Y^{a} = 1\right)\mathclose{}}
> && \text{(definition of causal marginal risk)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\Pr\mathopen{}\left(Y^{a} = 1 \mid Z = z\right)\mathclose{}}}\, {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}\, dz
> && \text{(law of total probability)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\Pr\mathopen{}\left(Y^{a} = 1 \mid A= a, Z = z\right)\mathclose{}}}\, {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}\, dz
> && \text{(conditional exchangeability)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\Pr\mathopen{}\left(Y= 1 \mid A= a, Z = z\right)\mathclose{}}}\, {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}\, dz
> && \text{(consistency)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\color{teal}{{\pi\mathopen{}\left(a, z\right)\mathclose{}}}}}\, {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}\, dz
> && \text{(definition of conditional risk)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}}
> && \text{(expectation of a function of } Z \text{)}
> \end{aligned}
> \tag{42}$$
>
> - [Conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability) allows the added condition $A= a$.
> - [Consistency](../chapters/causal-inference.llms.md#def-consistency) replaces the [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^{a}$ with the observed $Y$.
> - [Positivity](../chapters/causal-inference.llms.md#def-positivity) says that ${{\Pr\mathopen{}\left(A= a \mid Z = z\right)\mathclose{}}} > 0$ wherever ${\mathbb{p}\mathopen{}\left(z\right)\mathclose{}} > 0$. It guarantees that the [conditional risk](#def-cond-predicted-risk) is defined in every [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum).

> **NOTE:**
>
> **Example 14 (Causal marginal risk by standardization)** [Example 10](#exm-observed-marginal-risk) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [conditional risks](#def-cond-predicted-risk) for Type A men as ${\hat{\pi}\mathopen{}\left(1, 0\right)\mathclose{}} = 0.089$ under age 50 and ${\hat{\pi}\mathopen{}\left(1, 1\right)\mathclose{}} = 0.159$ at age 50 or older. Assume [consistency](../chapters/causal-inference.llms.md#def-consistency), [conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability) given $Z$, and [positivity](../chapters/causal-inference.llms.md#def-positivity). Weight the two conditional risks by the ages of the whole WCGS cohort, not only the Type A men:
>
> Show R code
>
> ``` downlit
> p_z1_pop <- mean(wcgs_clean$age_ge50)
> round(p_z1_pop, 3)
> #> [1] 0.287
> ```
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(Z = 1\right)\mathclose{}}$ of being 50 or older is 0.287 in the whole cohort. Among the Type A men, ${{\Pr\mathopen{}\left(Z = 1 \mid A= 1\right)\mathclose{}}}$ is larger (0.329), because behavior pattern and age are associated in this cohort. [Theorem 6](#thm-causal-marginal-risk) gives the estimate:
>
> $$\begin{aligned}
> \hat{\pi}_1
> &= (1 - 0.287)(0.089)
> + (0.287)(0.159)
> && \text{(average over the age groups)}
> \\
> &= 0.109
> && \text{(arithmetic)}
> \end{aligned}
> \tag{43}$$
>
> This estimated [causal marginal risk](#def-causal-marginal-risk) is slightly less than the estimated [observed marginal risk](#def-observed-marginal-risk), ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} = 0.112$, because the Type A men are somewhat older than the whole cohort. [Figure 7](#fig-causal-marginal-risk-weights) compares the weights behind the two [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_group_shares <- tibble::tribble(
> >   ~age_group, ~men, ~share,
> >   "Under 50", "Type A men", 1 - p_z1_a1,
> >   "50 or older", "Type A men", p_z1_a1,
> >   "Under 50", "Whole cohort", 1 - p_z1_pop,
> >   "50 or older", "Whole cohort", p_z1_pop
> > ) |>
> >   dplyr::mutate(age_group = forcats::fct_inorder(age_group))
> >
> > ggplot2::ggplot(age_group_shares) +
> >   ggplot2::aes(x = age_group, y = share, fill = men) +
> >   ggplot2::geom_col(position = "dodge", width = 0.6) +
> >   ggplot2::labs(x = "Age (years)", y = "Share of the men", fill = NULL) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Pairs of bars for the share of men in each age group. Under age 50, the bar for the whole cohort is slightly taller than the bar for the Type A men. At age 50 or older, the bar for the Type A men is slightly taller.](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-risk-weights-1.png)](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-risk-weights-1.png "Figure 7: Weights of the two age groups in the estimated observed marginal risk (Type A men) and causal marginal risk (whole cohort) of Type A behavior.")
> >
> > Figure 7: Weights of the two age groups in the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk](#def-observed-marginal-risk) (Type A men) and [causal marginal risk](#def-causal-marginal-risk) (whole cohort) of Type A behavior.

We can now place the observed and causal marginal risks side by side:

> **NOTE:**
>
> *Remark 6* (Observed vs. causal marginal risk).
>
> The [observed marginal risk](#def-observed-marginal-risk) conditions on the observed [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A= a$. The [causal marginal risk](#def-causal-marginal-risk) is about a [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^{a}$ instead. Both are [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [conditional risk](#def-cond-predicted-risk) ${{\color{teal}{{\pi\mathopen{}\left(a, z\right)\mathclose{}}}}}$, over two [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $Z$:
>
> $$\begin{aligned}
> \text{observed: } \quad {\pi\mathopen{}\left(a\right)\mathclose{}}
> &= {{\Pr\mathopen{}\left(Y= 1 \mid{{\color{red}{A= a}}}\right)\mathclose{}}}
> && \text{(definition)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid{{\color{red}{A= a}}}\right]\mathclose{}}}
> && \text{(observed marginal risk theorem)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\color{teal}{{\pi\mathopen{}\left(a, z\right)\mathclose{}}}}}\, {{\color{red}{{{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}}}}\, dz
> && \text{(expectation of a function of } Z \text{)}
> \\
> \text{causal: } \quad \pi_{a}
> &= {\Pr\mathopen{}\left({{\color{red}{Y^{a}}}} = 1\right)\mathclose{}}
> && \text{(definition)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}}
> && \text{(causal marginal risk theorem)}
> \\
> &= \int_{z \in \mathcal{R}(Z)} {{\color{teal}{{\pi\mathopen{}\left(a, z\right)\mathclose{}}}}}\, {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}\, dz
> && \text{(expectation of a function of } Z \text{)}
> \end{aligned}
> \tag{44}$$
>
> - The observed marginal risk weights the conditional risks by the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) distribution ${{\color{red}{{{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}}}}$ among the people whose exposure is $a$. It therefore includes any [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) by $Z$.
> - The causal marginal risk weights them by the covariate distribution ${{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}$ of the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). These weights are the same at every exposure level, so the [causal marginal risk difference](#def-causal-marginal-rd) $\pi_{1} - \pi_{0}$ compares two exposures in the same people.
>
> [Theorem 4](#thm-observed-marginal-risk) and [Theorem 6](#thm-causal-marginal-risk) give the second step of each part. The two averages can differ if $A$ and $Z$ are associated. They agree if $A$ and $Z$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).

> **NOTE:**
>
> **Corollary 3 (Observed and causal marginal risks are equal without confounding)** Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$. Assume [consistency](../chapters/causal-inference.llms.md#def-consistency), [conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability) given $Z$, and [positivity](../chapters/causal-inference.llms.md#def-positivity). Then the [observed marginal risk](#def-observed-marginal-risk) ${\pi\mathopen{}\left(a\right)\mathclose{}}$ and the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$ are equal:
>
> $${\pi\mathopen{}\left(a\right)\mathclose{}} = \pi_{a}
> \tag{45}$$

> **NOTE:**
>
> *Proof*. The [independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) $Z \perp\!\!\!\perp A$ makes the [conditional](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) and [marginal distributions](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) of $Z$ equal:
>
> $${{\color{red}{{{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}}}} = {{\color{red}{{\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}}}}
> \tag{46}$$
>
> Start from [Theorem 4](#thm-observed-marginal-risk), use [Equation 46](#eq-covariate-distribution-independent) in the second step, and finish with [Theorem 6](#thm-causal-marginal-risk):
>
> $$\begin{aligned}
> {\pi\mathopen{}\left(a\right)\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid A= a\right]\mathclose{}}}
> && \text{(observed marginal risk theorem)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}}
> && \text{(independence of } Z \text{ and } A\text{)}
> \\
> &= \pi_{a}
> && \text{(causal marginal risk theorem)}
> \end{aligned}
> \tag{47}$$

> **NOTE:**
>
> *Remark 7* (Randomization makes the observed and causal marginal risks equal).
>
> Complete randomization of the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ gives three of the assumptions of [Corollary 3](#cor-observed-equals-causal):
>
> - $Z \perp\!\!\!\perp A$, because $A$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of everything that was determined before it.
> - [Conditional exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), because $A$ is also independent of the [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes) [\[6, Sec. 2.1\]](#ref-hernan2020causal), within each level of $Z$ too.
> - [Positivity](../chapters/causal-inference.llms.md#def-positivity), because every exposure level has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in each [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum).
>
> So [consistency](../chapters/causal-inference.llms.md#def-consistency) and randomization together are enough. But $Z \perp\!\!\!\perp A$ alone does not imply conditional exchangeability.

> **NOTE:**
>
> **Example 15 (Randomization would remove the gap between the two risks)** [Example 10](#exm-observed-marginal-risk) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [conditional risks](#def-cond-predicted-risk) for Type A men as ${\hat{\pi}\mathopen{}\left(1, 0\right)\mathclose{}} = 0.089$ and ${\hat{\pi}\mathopen{}\left(1, 1\right)\mathclose{}} = 0.159$. Suppose that behavior pattern had been randomized. Then the Type A men would have the age [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the whole cohort, not their older one:
>
> $${{\Pr\mathopen{}\left(Z = 1 \mid A= 1\right)\mathclose{}}} = {\Pr\mathopen{}\left(Z = 1\right)\mathclose{}}
> \tag{48}$$
>
> The estimate of this [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in [Example 14](#exm-causal-marginal-risk) is 0.287. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk](#def-observed-marginal-risk) would then be:
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}
> &= (1 - 0.287)(0.089)
> + (0.287)(0.159)
> && \text{(average over the age groups)}
> \\
> &= 0.109
> && \text{(arithmetic)}
> \end{aligned}
> \tag{49}$$
>
> This value is the estimated [causal marginal risk](#def-causal-marginal-risk) in [Equation 43](#eq-exm-causal-marginal-risk), as [Corollary 3](#cor-observed-equals-causal) says. [Figure 8](#fig-observed-equals-causal) shows how the average depends on the share of older men.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > average_risk <- function(older_share) {
> >   (1 - older_share) * pi1_z0 + older_share * pi1_z1
> > }
> > older_shares <- tibble::tribble(
> >   ~men, ~older_share,
> >   "Type A men", p_z1_a1,
> >   "Whole cohort (randomized)", p_z1_pop
> > ) |>
> >   dplyr::mutate(risk = average_risk(older_share))
> >
> > ggplot2::ggplot(older_shares) +
> >   ggplot2::aes(x = older_share, y = risk) +
> >   ggplot2::geom_function(fun = average_risk, colour = "gray50") +
> >   ggplot2::geom_point(ggplot2::aes(colour = men, shape = men), size = 3) +
> >   ggplot2::expand_limits(x = 0:1, y = 0) +
> >   ggplot2::labs(
> >     x = "Share of men who are 50 or older",
> >     y = "Average risk of CHD",
> >     colour = "Age distribution of",
> >     shape = "Age distribution of"
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![A rising straight line for the average risk of CHD against the share of men who are 50 or older, from 0 to 1. The line goes from about 0.09 to about 0.16. Two points lie close together on the line, below a share of 0.4. The point for the whole cohort is slightly lower and to the left of the point for the Type A men.](odds-ratio-alternatives_files/figure-revealjs/observed-equals-causal-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/observed-equals-causal-plot-1.png "Figure 8: Estimated average risk of CHD with Type A behavior, by the share of older men. The two marks show the observed marginal risk with the actual ages of the Type A men, and with the ages that they would have under randomization.")
> >
> > Figure 8: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) average [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of CHD with Type A behavior, by the share of older men. The two marks show the [observed marginal risk](#def-observed-marginal-risk) with the actual ages of the Type A men, and with the ages that they would have under randomization.

Two related procedures estimate these marginal risks from a fitted [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model):

> **NOTE:**
>
> **Definition 7 (G-computation, g-formula)**
>
> **G-computation**, also called the **g-formula**, is a [procedure](https://morrison-lab.github.io/win/chapters/13-standardization-parametric-g-formula.html#def-g-formula-algorithm) that [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$ from observed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by [standardization](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) [\[6, Ch. 13\]](#ref-hernan2020causal), [\[7\]](#ref-robins1986new):
>
> 1.  Fit a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the [conditional risk](#def-cond-predicted-risk) ${\pi\mathopen{}\left(a, z\right)\mathclose{}}$. The [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) gives a [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) ${\hat{\pi}\mathopen{}\left(a, z\right)\mathclose{}}$ at every $a$ and $z$.
> 2.  For each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, compute the fitted value at [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level $a$ and at the observation’s own [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) value $z_i$. This fitted value is denoted $\hat{\pi}_{a, i}$, as a short form of ${\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}$.
> 3.  Average these fitted values over all $n$ observations:
>
> $$\hat{\pi}_{a} \stackrel{\text{def}}{=}\frac{1}{n} \sum_{i=1}^n\hat{\pi}_{a, i}
> \tag{50}$$

> **NOTE:**
>
> **Example 16 (Estimated causal marginal risks of coronary heart disease)** This example uses the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from [Example 5](#exm-cond-predicted-risk) and the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) from [Example 6](#exm-logistic-cond-risk). The [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is behavior pattern (`dibpat`), and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is coronary heart disease (CHD) by 1969 (`chd69`). The model adjusts for `age`.
>
> [G-computation](#def-g-computation) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each [causal marginal risk](#def-causal-marginal-risk) by averaging the [conditional risks](#def-cond-predicted-risk) ${\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}$ over the ages $z_i$ of all $n$ men:
>
> $$\hat{\pi}_{a} = \frac{1}{n} \sum_{i=1}^n{\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
> \tag{51}$$
>
> Show R code
>
> ``` downlit
> dibpat_levels <- levels(wcgs_clean$dibpat)
> wcgs_counterfactual_a <- wcgs_clean |>
>   mutate(
>     dibpat = factor("Type A", levels = dibpat_levels)
>   )
> wcgs_counterfactual_b <- wcgs_clean |>
>   mutate(
>     dibpat = factor("Type B", levels = dibpat_levels)
>   )
>
> pi1_hat <- mean(
>   predict(fit, newdata = wcgs_counterfactual_a, type = "response")
> )
> pi0_hat <- mean(
>   predict(fit, newdata = wcgs_counterfactual_b, type = "response")
> )
> causal_risks <- tibble::tribble(
>   ~behavior, ~risk,
>   "Type A", pi1_hat,
>   "Type B", pi0_hat
> )
> causal_risks
> ```
>
> The estimate for Type A behavior is:
>
> $$\hat{\pi}_1 = 0.109
> \tag{52}$$
>
> The estimate for Type B behavior is:
>
> $$\hat{\pi}_0 = 0.052
> \tag{53}$$
>
> [Figure 9](#fig-wcgs-causal-marginal-risks) compares them.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(causal_risks) +
> >   ggplot2::aes(x = behavior, y = risk) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::labs(x = "Behavior pattern", y = "Estimated risk of CHD") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two bars of the estimated causal marginal risk of coronary heart disease. The bar for Type A behavior is at about 0.11. The bar for Type B behavior is about half as high, at about 0.05.](odds-ratio-alternatives_files/figure-revealjs/wcgs-causal-marginal-risks-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/wcgs-causal-marginal-risks-plot-1.png "Figure 9: Estimated causal marginal risks of CHD by 1969 for the two behavior patterns in the WCGS.")
> >
> > Figure 9: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [causal marginal risks](#def-causal-marginal-risk) of CHD by 1969 for the two behavior patterns in the WCGS.

> **NOTE:**
>
> **Theorem 7 (G-computation is consistent for the causal marginal risk)** Suppose:
>
> - the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $(Y_i, A_i, Z_i)$, $i = 1, \dots, n$, are drawn [i.i.d.](https://morrison-lab.github.io/pds/independence.html#def-iid) from the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population);
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for the [conditional risk](#def-cond-predicted-risk) ${\pi\mathopen{}\left(a, z\right)\mathclose{}}$ is correctly specified, with true [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*$;
> - the identification assumptions of [Theorem 6](#thm-causal-marginal-risk) hold;
> - the [norm](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#def-norm) of every [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) vector is at most some constant $B$: $\mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}\right\rVert\mathclose{} \le B$ for every $i$, where $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}$ is the predictor vector of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ with its [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) set to $a$.
>
> Then the [g-computation](#def-g-computation) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\pi}_{a}$ is [consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$:
>
> $$\hat{\pi}_{a} \overset{\scriptstyle p}{\longrightarrow}\pi_{a}
> \tag{54}$$

> **NOTE:**
>
> *Proof*. Let ${{\bar{\pi}}_{a}}$ denote the average of the true [conditional risks](#def-cond-predicted-risk) in the sample:
>
> $${{\bar{\pi}}_{a}} = \frac{1}{n} \sum_{i=1}^n{{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}
> \tag{55}$$
>
> The proof shows that the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\pi}_{a}$ approaches this average, and that the average approaches the [causal marginal risk](#def-causal-marginal-risk).
>
> First, consider one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). The [maximum likelihood estimator](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ of a correctly specified [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) is [consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) [\[8, Ch. 4\]](#ref-agresti2015foundations):
>
> $$\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\overset{\scriptstyle p}{\longrightarrow}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*
> \tag{56}$$
>
> [Theorem 3](#thm-logistic-cond-risk) gives each conditional risk as the [expit](../chapters/binary-outcome-associations.llms.md#def-expit) of a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). [Corollary: Derivative of expit](../chapters/logistic-regression.llms.md#cor-deriv-expit) gives the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [expit function](../chapters/binary-outcome-associations.llms.md#def-expit), which is at most $\tfrac{1}{4}$. By the [mean value theorem](https://en.wikipedia.org/wiki/Mean_value_theorem), the expits of two numbers differ by at most a quarter of the [difference](https://morrison-lab.github.io/mds/#def-difference) between the numbers:
>
> $$\begin{aligned}
> \mathopen{}\left|{\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right|\mathclose{}
> &= \mathopen{}\left|{\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}} - {\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right\}\mathclose{}}\right|\mathclose{}
> && \text{(both as expits)}
> \\
> &\le \tfrac{1}{4} \mathopen{}\left|{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right|\mathclose{}
> && \text{(mean value theorem)}
> \\
> &= \tfrac{1}{4} \mathopen{}\left|{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}}^{\top} {\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right)\mathclose{}}\right|\mathclose{}
> && \text{(factor out)}
> \\
> &\le \tfrac{1}{4} \mathopen{}\left\lVert\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{a, i}\right\rVert\mathclose{} \mathopen{}\left\lVert\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right\rVert\mathclose{}
> && \text{(Cauchy-Schwarz)}
> \\
> &\le \tfrac{B}{4} \mathopen{}\left\lVert\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right\rVert\mathclose{}
> && \text{(bounded predictors)}
> \end{aligned}
> \tag{57}$$
>
> The fourth line uses the [Cauchy-Schwarz inequality](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#thm-cauchy-schwarz).
>
> Next, average over all $n$ observations. The last line of [Equation 57](#eq-g-computation-bound) is the same for every $i$. The average is therefore no larger than that line:
>
> $$\begin{aligned}
> \mathopen{}\left|\hat{\pi}_{a} - {{\bar{\pi}}_{a}}\right|\mathclose{}
> &= \mathopen{}\left|\frac{1}{n} \sum_{i=1}^n{\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - \frac{1}{n} \sum_{i=1}^n{{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right|\mathclose{}
> && \text{(definitions)}
> \\
> &= \mathopen{}\left|\frac{1}{n} \sum_{i=1}^n{\mathopen{}\left({\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right)\mathclose{}}\right|\mathclose{}
> && \text{(combine the sums)}
> \\
> &\le \frac{1}{n} \sum_{i=1}^n\mathopen{}\left|{\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right|\mathclose{}
> && \text{(triangle inequality)}
> \\
> &\le \tfrac{B}{4} \mathopen{}\left\lVert\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}^*\right\rVert\mathclose{}
> && \text{(same for every } i \text{)}
> \\
> &\overset{\scriptstyle p}{\longrightarrow}0
> && \text{(consistency of } \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\text{)}
> \end{aligned}
> \tag{58}$$
>
> It would not be enough for the terms to [converge](https://morrison-lab.github.io/pds/limit-theorems.html#def-convergence-in-probability) one at a time, because the number of terms grows with $n$.
>
> Then consider the average of the true risks. The values $z_1, \dots, z_{n}$ are [i.i.d.](https://morrison-lab.github.io/pds/independence.html#def-iid), and each ${\pi\mathopen{}\left(a, z_i\right)\mathclose{}}$ lies between 0 and 1. So the [weak law of large numbers](https://morrison-lab.github.io/pds/limit-theorems.html#thm-wlln) applies:
>
> $${{\bar{\pi}}_{a}} \overset{\scriptstyle p}{\longrightarrow}{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}}
> \tag{59}$$
>
> The [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is over the [marginal distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) of $Z$, and [Theorem 6](#thm-causal-marginal-risk) says that it is equal to the causal marginal risk:
>
> $${\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}}\right]\mathclose{}} = \pi_{a}
> \tag{60}$$
>
> Finally, $\hat{\pi}_{a}$ and ${{\bar{\pi}}_{a}}$ get arbitrarily close by [Equation 58](#eq-g-computation-error), and ${{\bar{\pi}}_{a}}$ [converges in probability](https://morrison-lab.github.io/pds/limit-theorems.html#def-convergence-in-probability) to $\pi_{a}$ by [Equation 59](#eq-g-computation-wlln) and [Equation 60](#eq-g-computation-identify). By [Slutsky’s theorem](https://en.wikipedia.org/wiki/Slutsky%27s_theorem), $\hat{\pi}_{a}$ converges in probability to $\pi_{a}$ too, which is [Equation 54](#eq-g-computation-consistent).

> **NOTE:**
>
> **Example 17 (G-computation estimates settle down as the sample grows)** Treat the men in the WCGS as a whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and draw [random samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) from it with replacement. From each of them, compute the [g-computation](#def-g-computation) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\pi}_1$ for Type A behavior. As the number of men drawn grows, the estimates approach the value that all the men in the WCGS give ([Example 16](#exm-wcgs-causal-marginal-risks)):
>
> $$\hat{\pi}_1 = 0.109
> \tag{61}$$
>
> [Figure 10](#fig-g-computation-consistency) shows 20 [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of each size. The sizes start at 400 and double each time, because halving the spread takes about four times as many men. The [points](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) close in on the dashed line, as [Theorem 7](#thm-g-computation-consistency) says. The figure illustrates only this narrowing. It cannot show whether the identification assumptions hold for the WCGS.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > estimate_type_a_risk <- function(n_men) {
> >   men <- slice_sample(wcgs_clean, n = n_men, replace = TRUE)
> >   sample_fit <- glm(
> >     chd69_binary ~ dibpat + age,
> >     data = men,
> >     family = "binomial"
> >   )
> >   stopifnot(sample_fit$converged)
> >   all_type_a <- mutate(men, dibpat = "Type A")
> >   risks <- predict(sample_fit, newdata = all_type_a, type = "response")
> >   mean(risks)
> > }
> >
> > set.seed(20261228)
> > sample_sizes <- 400 * 2^(0:5)
> > sampled_estimates <- tidyr::expand_grid(n_men = sample_sizes, draw = 1:20)
> > sampled_estimates$estimate <- purrr::map_dbl(
> >   sampled_estimates$n_men,
> >   estimate_type_a_risk
> > )
> >
> > ggplot2::ggplot(sampled_estimates) +
> >   ggplot2::aes(x = n_men, y = estimate) +
> >   ggplot2::geom_hline(yintercept = pi1_hat, linetype = "dashed") +
> >   ggplot2::geom_point(alpha = 0.5) +
> >   ggplot2::scale_x_log10(breaks = sample_sizes) + # because sizes double
> >   ggplot2::labs(x = "Number of men in the sample", y = "Estimate for Type A") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Scatter plot of g-computation estimates against sample size, from 400 to 12,800 men on a log scale, with 20 dots at each size. A dashed line marks the value from the whole WCGS, about 0.11. At 400 men the dots spread from about 0.07 to 0.15. At 12,800 men they all lie within about 0.01 of the line.](odds-ratio-alternatives_files/figure-revealjs/g-computation-consistency-1.png)](odds-ratio-alternatives_files/figure-revealjs/g-computation-consistency-1.png "Figure 10: G-computation estimates of the causal marginal risk of CHD for Type A behavior, from random samples of the men in the WCGS. The dashed line marks the estimate from all of them.")
> >
> > Figure 10: [G-computation](#def-g-computation) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [causal marginal risk](#def-causal-marginal-risk) of CHD for Type A behavior, from [random samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the men in the WCGS. The dashed line marks the estimate from all of them.

> **NOTE:**
>
> **Definition 8 (Predictive margins)** A **predictive margin** is the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [fitted risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) that a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) at one [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level $a$ for a chosen set $S$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [\[9\]](#ref-graubard1999predictive):
>
> $$\widehat{\text{PM}}(a \mid S) \stackrel{\text{def}}{=}\frac{1}{\mathopen{}\left|S\right|\mathclose{}}\sum_{i\in S} \hat{\pi}_{a,i}
> \tag{62}$$
>
> Here $\hat{\pi}_{a,i}$ is ${\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}$, as in [g-computation](#def-g-computation), and $\mathopen{}\left|S\right|\mathclose{}$ is the number of observations in $S$. The choice of the set $S$ determines the [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) of the margin.
>
> The term “predictive margin” is due to Graubard and Korn [\[9\]](#ref-graubard1999predictive). The underlying framework, which treats [standardization](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) as [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction), is due to Lane and Nelder [\[10\]](#ref-lane1982analysis).

> **NOTE:**
>
> *Remark 8* (Where the term “predictive margins” is used). The term “predictive margins” is commonly used in social science and in Stata’s `margins` command [\[11\]](#ref-williams2012margins).

> **NOTE:**
>
> *Remark 9* (Two standard sets to average over). Two standard choices of the set $S$ in [Equation 62](#eq-predictive-margin) have names of their own, defined next with one example each:
>
> - the [full-sample predictive margin](#def-full-sample-predictive-margin) [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) over the whole [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample)
> - the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) averages over the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level $a$

> **NOTE:**
>
> **Definition 9 (Full-sample predictive margin)** The **full-sample predictive margin** is the [predictive margin](#def-predictive-margins) over the whole [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), $S = {\mathopen{}\left\{1, \dots, n\right\}\mathclose{}}$:
>
> $$\widehat{\text{PM}}(a) \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat{\pi}_{a,i}
> \tag{63}$$
>
> This average is also the [g-computation](#def-g-computation) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\pi}_a$.

> **NOTE:**
>
> **Example 18 (Illustration: full-sample predictive margin)** In the WCGS example ([Example 16](#exm-wcgs-causal-marginal-risks)), the [g-computation](#def-g-computation) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\pi}_1$ is simultaneously the [full-sample predictive margin](#def-full-sample-predictive-margin) $\widehat{\text{PM}}(1)$: both are the same average $\frac{1}{n}\sum_{i=1}^n\hat{\pi}_{1,i}$ of the [fitted risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) under Type A over the whole [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). [Figure 11](#fig-full-sample-pm) shows those fitted risks and their average. The [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram) has one [bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) per [percentage point](https://en.wikipedia.org/wiki/Percentage_point), because its values lie between 6% and 22%.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > type_a_risks <- wcgs_counterfactual_a |>
> >   mutate(risk = predict(fit, newdata = wcgs_counterfactual_a, type = "response"))
> >
> > ggplot(type_a_risks) +
> >   aes(x = risk) +
> >   geom_histogram(binwidth = 0.01, boundary = 0, fill = "gray75", color = "gray30") +
> >   geom_vline(xintercept = pi1_hat, color = "firebrick", linewidth = 1) +
> >   labs(x = "Fitted risk of CHD under Type A", y = "Number of men") +
> >   theme_bw()
> > ```
> >
> > [![Histogram of the fitted risks of CHD for all men if each were Type A. The bars run from about 0.06 to 0.22. They are tallest at the lowest risks and shrink toward the highest ones. A red vertical line marks the average, about 0.11.](odds-ratio-alternatives_files/figure-revealjs/full-sample-pm-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/full-sample-pm-plot-1.png "Figure 11: Fitted risks of coronary heart disease if every man in the Western Collaborative Group Study were Type A. The red line marks their average, the full-sample predictive margin.")
> >
> > Figure 11: [Fitted risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of coronary heart disease if every man in the Western Collaborative Group Study were Type A. The red line marks their average, the [full-sample predictive margin](#def-full-sample-predictive-margin).

Because the [full-sample predictive margin](#def-full-sample-predictive-margin) is defined identically to the g-computation [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) ([Example 18](#exm-full-sample-pm)), it inherits the same consistency guarantee:

> **NOTE:**
>
> **Corollary 4 (Full-sample predictive margin estimates the causal marginal risk)** The [full-sample predictive margin](#def-full-sample-predictive-margin) is [consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for the [causal marginal risk](#def-causal-marginal-risk) $\pi_{a}$, under the conditions of [Theorem 7](#thm-g-computation-consistency):
>
> $$\widehat{\text{PM}}(a) \overset{\scriptstyle p}{\longrightarrow}\pi_{a}
> \tag{64}$$
>
> > **NOTE:**
> >
> > *Proof*. The [full-sample predictive margin](#def-full-sample-predictive-margin) $\frac{1}{n}\sum_{i=1}^n\hat{\pi}_{a,i}$ is, term for term, the [g-computation](#def-g-computation) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\pi}_a$. So its [consistency](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for $\pi_{a}$ is exactly [Theorem 7](#thm-g-computation-consistency).

The WCGS [predictive margin](#def-predictive-margins) computed in [Example 18](#exm-full-sample-pm) is therefore consistent for the [causal marginal risk](#def-causal-marginal-risk) $\pi_1$ by [Corollary 4](#cor-full-sample-pm).

> **NOTE:**
>
> **Definition 10 (Exposed-subgroup predictive margin)**
>
> The **exposed-subgroup predictive margin** is the [predictive margin](#def-predictive-margins) over only the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) whose observed [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is $A= a$, $S = {{\mathopen{}\left\{i : A_i = a\right\}\mathclose{}}}$. It is denoted $\hat{\pi}_a(a)$:
>
> $$\hat{\pi}_a(a) \stackrel{\text{def}}{=}\frac{1}{{n_{a}}} \sum_{i : A_i = a} \hat{\pi}_{a,i}
> \tag{65}$$
>
> Here ${n_{a}}$ is the number of observations with $A_i = a$. The subscript records the exposure level at which the model [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value) the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), and the [argument](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument) records the subgroup over which the margin [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) them. The [full-sample predictive margin](#def-full-sample-predictive-margin) $\hat{\pi}_a$ averages over every observation instead.

> **NOTE:**
>
> **Example 19 (The predictive margin of the Type A men)** In [Example 10](#exm-observed-marginal-risk), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(Z = 1 \mid A= 1\right)\mathclose{}}}$ that a Type A man is 50 or older is 0.329. The [fitted risks](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the Type A men are:
>
> - ${\hat{\pi}\mathopen{}\left(1, 0\right)\mathclose{}} = 0.089$ under age 50
> - ${\hat{\pi}\mathopen{}\left(1, 1\right)\mathclose{}} = 0.159$ at age 50 or older
>
> The [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) [averages](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) these [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) over the Type A men:
>
> $$\begin{aligned}
> \hat{\pi}_1(1)
> &= (1 - 0.329)(0.089)
> + (0.329)(0.159)
> && \text{(weighted average)}
> \\
> &= 0.112
> && \text{(arithmetic)}
> \end{aligned}
> \tag{66}$$
>
> This margin equals the estimated [observed marginal risk](#def-observed-marginal-risk) ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} = 0.112$. It does not equal the estimated [causal marginal risk](#def-causal-marginal-risk) in [Example 14](#exm-causal-marginal-risk), $\hat{\pi_{1}} = 0.109$.
>
> [Figure 12](#fig-subgroup-pm) draws this margin as the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) area of two bars.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_strata <- tibble::tribble(
> >   ~age_group, ~risk, ~start, ~end,
> >   "Under 50", pi1_z0, 0, 1 - p_z1_a1,
> >   "50 or older", pi1_z1, 1 - p_z1_a1, 1
> > )
> > exposed_margin <- (1 - p_z1_a1) * pi1_z0 + p_z1_a1 * pi1_z1
> >
> > ggplot(age_strata) +
> >   aes(xmin = start, xmax = end, ymin = 0, ymax = risk, fill = age_group) +
> >   geom_rect(color = "gray30") +
> >   geom_hline(yintercept = exposed_margin, color = "firebrick", linewidth = 1) +
> >   labs(x = "Share of the Type A men", y = "Risk of CHD", fill = "Age") +
> >   theme_bw() +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two bars side by side whose widths add up to 1. Men under 50 are about two thirds of the width, with risk about 0.09. Men 50 or older are the other third, with risk about 0.16. A red horizontal line marks the average risk, about 0.11.](odds-ratio-alternatives_files/figure-revealjs/subgroup-pm-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/subgroup-pm-plot-1.png "Figure 12: Risk of coronary heart disease among the Type A men, by age group. Each bar’s width is the group’s share of the Type A men. The red line marks the average risk, the exposed-subgroup predictive margin.")
> >
> > Figure 12: [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of coronary heart disease among the Type A men, by age group. Each bar’s width is the group’s share of the Type A men. The red line marks the average risk, the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin).

> **NOTE:**
>
> **Theorem 8 (Exposed-subgroup predictive margin estimates the observed marginal risk)** Suppose:
>
> - the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $(Y_i, A_i, Z_i)$, $i = 1, \dots, n$, are drawn [i.i.d.](https://morrison-lab.github.io/pds/independence.html#def-iid) from the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population),
> - the outcome regression is correctly specified,
> - and, as in [Theorem 7](#thm-g-computation-consistency), the [norm](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#def-norm) of every [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) is at most some constant $B$: $\mathopen{}\left\lVert x_{a,i}\right\rVert\mathclose{} \le B$ for every $i$.
>
> Then the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) is [consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for the [observed marginal risk](#def-observed-marginal-risk) ${\pi\mathopen{}\left(a\right)\mathclose{}}$:
>
> $$\hat{\pi}_a(a) \overset{\scriptstyle p}{\longrightarrow}{\pi\mathopen{}\left(a\right)\mathclose{}}
> \tag{67}$$
>
> > **NOTE:**
> >
> > *Proof*. Split the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) into the average of the **true** conditional risks over the exposed subgroup plus an estimation-error term:
> >
> > $$\begin{aligned}
> > \hat{\pi}_a(a)
> > &= \frac{1}{{n_{a}}} \sum_{i : A_i = a} {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
> > && \text{[definition]}
> > \\
> > &= \frac{1}{{n_{a}}} \sum_{i : A_i = a} {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}
> > + \frac{1}{{n_{a}}} \sum_{i : A_i = a} {\mathopen{}\left({\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right)\mathclose{}}
> > && \text{[split each fitted risk]}
> > \end{aligned}
> > \tag{68}$$
> >
> > The estimation-error term converges to zero in probability by the same bounded-predictor Lipschitz bound as in [Theorem 7](#thm-g-computation-consistency):
> >
> > $$\begin{aligned}
> > \frac{1}{{n_{a}}}\sum_{i : A_i = a}\mathopen{}\left|{\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}} - {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}\right|\mathclose{}
> > &\le \tfrac{B}{4}\,\mathopen{}\left\lVert\hat{\beta}- \beta^*\right\rVert\mathclose{}
> > && \text{[Lipschitz bound]}
> > \\
> > &\overset{\scriptstyle p}{\longrightarrow}0
> > && \text{[consistency of } \hat{\beta}\text{]}
> > \end{aligned}
> > \tag{69}$$
> >
> > The [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with $A_i = a$ are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) from the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) of $Z$ in the exposed subgroup. So the weak law of large numbers gives:
> >
> > $$\frac{1}{{n_{a}}} \sum_{i : A_i = a} {{\color{teal}{{\pi\mathopen{}\left(a, z_i\right)\mathclose{}}}}}
> > \overset{\scriptstyle p}{\longrightarrow}{{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid A= a\right]\mathclose{}}}
> > \tag{70}$$
> >
> > Finally, [Theorem 4](#thm-observed-marginal-risk) identifies this [conditional expectation](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) with the observed marginal risk:
> >
> > $${{\mathbb{E}\mathopen{}\left[{{\color{teal}{{\pi\mathopen{}\left(a, Z\right)\mathclose{}}}}} \mid A= a\right]\mathclose{}}} = {\pi\mathopen{}\left(a\right)\mathclose{}}
> > \tag{71}$$
> >
> > Combining the three steps gives [Equation 67](#eq-subgroup-pm-consistent).

> **NOTE:**
>
> *Remark 10* (The agreement in the example is not a coincidence). In [Example 19](#exm-subgroup-pm), the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) equals the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk](#def-observed-marginal-risk) ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}$. [Theorem 8](#thm-subgroup-pm) says that the margin is [consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for ${\pi\mathopen{}\left(1\right)\mathclose{}}$.

> **NOTE:**
>
> **Lemma 1 (The exposed-subgroup predictive margin is the observed proportion of events)** Fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), with an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and with the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ as a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var). Let ${{\bar{Y}}_{a}}$ be the [sample proportion](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) of [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) with $Y_i = 1$ among the ${n_{a}}$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with $A_i = a$:
>
> $${{\bar{Y}}_{a}} \stackrel{\text{def}}{=}\frac{1}{{n_{a}}} \sum_{i : A_i = a} Y_i
> \tag{72}$$
>
> Then the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) equals ${{\bar{Y}}_{a}}$ in every [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample):
>
> $$\hat{\pi}_{a}(a) = {{\bar{Y}}_{a}}
> \tag{73}$$

> **NOTE:**
>
> *Proof*. Let $\hat{\mu}_i \stackrel{\text{def}}{=}{\hat{\pi}\mathopen{}\left(A_i, z_i\right)\mathclose{}}$ be the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. The [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) is the [canonical link](../chapters/canonical-links.llms.md#def-canonical-link) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var). So the [canonical link result](../chapters/canonical-links.llms.md#cor-canonical-resid-sum) gives one equation for each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ in the model:
>
> $$\sum_{i=1}^{n} x_{ij} (Y_i - \hat{\mu}_i) = 0
> \tag{74}$$
>
> Suppose first that level $a$ is not the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level). Then one of the covariates is the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) ${\mathbb{1}\mathopen{}\left(A_i = a\right)\mathclose{}}$:
>
> $$\begin{aligned}
> 0
> &= \sum_{i=1}^{n} {\mathbb{1}\mathopen{}\left(A_i = a\right)\mathclose{}} (Y_i - \hat{\mu}_i)
> && \text{(the equation for this indicator)}
> \\
> &= \sum_{i : A_i = a} (Y_i - \hat{\mu}_i)
> && \text{(the other terms are 0)}
> \end{aligned}
> \tag{75}$$
>
> The reference level $a_0$ has no indicator of its own. Its equation comes from the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), by subtracting [Equation 75](#eq-subgroup-score-equation) for every other level:
>
> $$\begin{aligned}
> \sum_{i : A_i = a_0} (Y_i - \hat{\mu}_i)
> &= \sum_{i=1}^{n} (Y_i - \hat{\mu}_i)
> - \sum_{a\neq a_0} \sum_{i : A_i = a} (Y_i - \hat{\mu}_i)
> && \text{(split by level)}
> \\
> &= 0 - \sum_{a\neq a_0} 0
> && \text{(every sum is 0)}
> \\
> &= 0
> && \text{(arithmetic)}
> \end{aligned}
> \tag{76}$$
>
> So the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $Y_i - \hat{\mu}_i$ add up to zero within every [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level. Then:
>
> $$\begin{aligned}
> \hat{\pi}_{a}(a)
> &= \frac{1}{{n_{a}}} \sum_{i : A_i = a} {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
> && \text{(definition of the margin)}
> \\
> &= \frac{1}{{n_{a}}} \sum_{i : A_i = a} \hat{\mu}_i
> && (A_i = a\text{ in this sum})
> \\
> &= \frac{1}{{n_{a}}} \sum_{i : A_i = a} Y_i
> && \text{(the residuals add up to zero)}
> \\
> &= {{\bar{Y}}_{a}}
> && \text{(definition of } {{\bar{Y}}_{a}} \text{)}
> \end{aligned}
> \tag{77}$$

> **NOTE:**
>
> **Example 20 (Estimated observed marginal risks of coronary heart disease)** [Example 16](#exm-wcgs-causal-marginal-risks) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two [causal marginal risks](#def-causal-marginal-risk) in the WCGS. The [observed marginal risks](#def-observed-marginal-risk) ${\pi\mathopen{}\left(a\right)\mathclose{}} = {{\Pr\mathopen{}\left(Y= 1 \mid A= a\right)\mathclose{}}}$ can be [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in two ways.
>
> The first way is the [sample proportion](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) of men with CHD in each [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) group:
>
> Show R code
>
> ``` downlit
> risks_direct <- wcgs_clean |>
>   dplyr::summarize(risk = mean(chd69_binary), .by = dibpat) |>
>   tibble::deframe()
> pi1_obs <- risks_direct[["Type A"]]
> pi0_obs <- risks_direct[["Type B"]]
> risks_direct
> #>    Type A    Type B 
> #> 0.1120201 0.0504792
> ```
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} &= 0.112
> \\
> {\hat{\pi}\mathopen{}\left(0\right)\mathclose{}} &= 0.05
> \end{aligned}
> \tag{78}$$
>
> The second way is the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin): the average of the model’s [fitted risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) over the men who have $A= a$. Each man keeps his own age and his own observed exposure:
>
> Show R code
>
> ``` downlit
> fitted_risk <- predict(fit, type = "response")
> risks_margin <- wcgs_clean |>
>   dplyr::mutate(fitted_risk = fitted_risk) |>
>   dplyr::summarize(risk = mean(fitted_risk), .by = dibpat) |>
>   tibble::deframe()
> pi1_obs_pm <- risks_margin[["Type A"]]
> pi0_obs_pm <- risks_margin[["Type B"]]
> risks_margin
> #>    Type A    Type B 
> #> 0.1120201 0.0504792
> ```
>
> $$\begin{aligned}
> \hat{\pi}_1(1) &= 0.112
> \\
> \hat{\pi}_0(0) &= 0.05
> \end{aligned}
> \tag{79}$$
>
> The two ways agree, as [Lemma 1](#lem-subgroup-pm-proportion) says, because the model includes `dibpat` as a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors).
>
> The observed marginal risks are not equal to the causal marginal risks, because Type A and Type B men have different age [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). [G-computation](#def-g-computation) adjusts for age. [Figure 13](#fig-wcgs-observed-causal-marginal-risks) compares the four [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > observed_causal <- tibble::tribble(
> >   ~behavior, ~kind, ~risk,
> >   "Type A", "Observed", pi1_obs,
> >   "Type A", "Causal", pi1_hat,
> >   "Type B", "Observed", pi0_obs,
> >   "Type B", "Causal", pi0_hat
> > )
> > side_by_side <- ggplot2::position_dodge(width = 0.4)
> >
> > ggplot2::ggplot(observed_causal) +
> >   ggplot2::aes(x = behavior, y = risk, colour = kind, shape = kind) +
> >   ggplot2::geom_point(position = side_by_side, size = 3) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Behavior pattern",
> >     y = "Estimated risk of CHD",
> >     colour = "Marginal risk",
> >     shape = "Marginal risk"
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two pairs of points for the estimated risk of CHD. For Type A behavior, both risks are close to 0.11, and the observed risk is slightly higher than the causal one. For Type B behavior, both risks are close to 0.05, and the observed risk is slightly lower than the causal one.](odds-ratio-alternatives_files/figure-revealjs/wcgs-observed-causal-marginal-risks-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/wcgs-observed-causal-marginal-risks-plot-1.png "Figure 13: Estimated observed marginal risks and causal marginal risks of CHD by 1969 for the two behavior patterns in the WCGS.")
> >
> > Figure 13: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risks](#def-observed-marginal-risk) and [causal marginal risks](#def-causal-marginal-risk) of CHD by 1969 for the two behavior patterns in the WCGS.

Contrasting marginal risks across exposure levels gives the corresponding marginal risk differences:

> **NOTE:**
>
> **Definition 11 (Observed marginal risk difference, OMRD, associational risk difference)**
>
> The **observed marginal risk difference**, also called the **OMRD** or the **associational risk difference**, is the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) levels 1 and 0, computed from the two [observed marginal risks](#def-observed-marginal-risk) [\[6, Sec. 1.5\]](#ref-hernan2020causal). It is denoted $\operatorname{OMRD}$:
>
> $$\operatorname{OMRD}\stackrel{\text{def}}{=}{\pi\mathopen{}\left(1\right)\mathclose{}} - {\pi\mathopen{}\left(0\right)\mathclose{}}
> \tag{80}$$

> **NOTE:**
>
> **Example 21 (Estimated observed marginal risk difference in the WCGS)** [Example 20](#exm-wcgs-observed-marginal-risks) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two [observed marginal risks](#def-observed-marginal-risk) of CHD, ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}$ for Type A men and ${\hat{\pi}\mathopen{}\left(0\right)\mathclose{}}$ for Type B men. The [observed marginal risk difference](#def-observed-marginal-rd) is estimated by their difference:
>
> Show R code
>
> ``` downlit
> rd_obs <- pi1_obs - pi0_obs
> rd_obs
> #> [1] 0.0615409
> ```
>
> $$\begin{aligned}
> \widehat{\operatorname{OMRD}}
> &= {\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} - {\hat{\pi}\mathopen{}\left(0\right)\mathclose{}}
> && \text{(definition)}
> \\
> &\approx 0.112 - 0.0505
> && \text{(substitute)}
> \\
> &\approx 0.0615
> && \text{(subtract)}
> \end{aligned}
> \tag{81}$$
>
> [Figure 14](#fig-observed-marginal-rd) draws the estimate as the length of the line between the two observed marginal risks.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > observed_risks <- tibble::tribble(
> >   ~behavior, ~risk,
> >   "Type A", pi1_obs,
> >   "Type B", pi0_obs
> > )
> > ggplot2::ggplot(observed_risks) +
> >   ggplot2::aes(x = risk, y = "") +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(size = 4) +
> >   ggplot2::geom_text(ggplot2::aes(label = behavior), vjust = -1.5) +
> >   ggplot2::xlim(0, 0.13) +
> >   ggplot2::labs(x = "Estimated risk of CHD by 1969", y = NULL) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two dots on a horizontal axis for the estimated risk of CHD, joined by a line. The dot for Type B men is at about 0.05. The dot for Type A men is at about 0.11. The line between them is about 0.06 long.](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-rd-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-rd-plot-1.png "Figure 14: Estimated observed marginal risks of CHD in the WCGS. The line between them shows the observed marginal risk difference.")
> >
> > Figure 14: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risks](#def-observed-marginal-risk) of CHD in the WCGS. The line between them shows the [observed marginal risk difference](#def-observed-marginal-rd).

> **NOTE:**
>
> **Definition 12 (Causal marginal risk difference, CMRD, causal risk difference)**
>
> The **causal marginal risk difference**, also called the **CMRD** or the **causal risk difference**, is the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) levels 1 and 0, computed from the two [causal marginal risks](#def-causal-marginal-risk) [\[6, Sec. 1.3\]](#ref-hernan2020causal). It is denoted $\operatorname{CMRD}$:
>
> $$\operatorname{CMRD}\stackrel{\text{def}}{=}\pi_{1} - \pi_{0}
> \tag{82}$$

> **NOTE:**
>
> **Example 22 (Estimated causal marginal risk difference in the WCGS)** [Example 16](#exm-wcgs-causal-marginal-risks) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two [causal marginal risks](#def-causal-marginal-risk) of CHD, $\hat{\pi}_1$ for Type A behavior and $\hat{\pi}_0$ for Type B behavior. The [causal marginal risk difference](#def-causal-marginal-rd) is estimated by their difference:
>
> Show R code
>
> ``` downlit
> rd_hat <- pi1_hat - pi0_hat
> rd_hat
> #> [1] 0.0561584
> ```
>
> $$\begin{aligned}
> \widehat{\operatorname{CMRD}}
> &= \hat{\pi}_1 - \hat{\pi}_0
> && \text{(definition)}
> \\
> &\approx 0.1085 - 0.0523
> && \text{(substitute)}
> \\
> &\approx 0.0562
> && \text{(subtract)}
> \end{aligned}
> \tag{83}$$
>
> [Figure 15](#fig-causal-marginal-rd) compares this estimate with the [observed marginal risk difference](#def-observed-marginal-rd) from [Example 21](#exm-observed-marginal-rd). The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) causal marginal risk difference is smaller, since [g-computation](#def-g-computation) adjusts for age, and Type A men are older on average:
>
> Show R code
>
> ``` downlit
> mean_ages <- wcgs_clean |>
>   summarize(mean_age = mean(age), .by = dibpat)
> mean_ages
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > marginal_differences <- tibble::tribble(
> >   ~type, ~difference,
> >   "Causal", rd_hat,
> >   "Observed", rd_obs
> > )
> > ggplot2::ggplot(marginal_differences) +
> >   ggplot2::aes(x = type, y = difference) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::scale_x_discrete(limits = rev) +
> >   ggplot2::labs(x = "Marginal risk difference", y = "Estimate") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two bars of estimated risk differences between Type A and Type B behavior. The bar for the observed marginal risk difference is at about 0.062. The bar for the causal marginal risk difference is lower, at about 0.056.](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-rd-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-rd-plot-1.png "Figure 15: Estimated observed marginal risk difference and causal marginal risk difference of CHD, Type A minus Type B.")
> >
> > Figure 15: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk difference](#def-observed-marginal-rd) and [causal marginal risk difference](#def-causal-marginal-rd) of CHD, Type A minus Type B.

#### Standard errors and confidence intervals

To quantify uncertainty for [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) or [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) estimates derived from [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) (e.g., to calculate SEs, CIs, and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value)), you will need to use the bootstrap, the multivariate delta method, or some other special technique.

The **bootstrap** is generally the most straightforward approach and does not require deriving complex formulas.

### 2.1.2 Bootstrap inference

Adapted from [\[12, Sec. 3.6\]](#ref-vittinghoff2e), p. 62, [\[13, Sec. 7.11\]](#ref-hastie2009esl2e), and [\[14, Ch. 5\]](#ref-james2021islr2e), Section 5.2.

The bootstrap is a resampling method that allows us to estimate the sampling distribution of a statistic without making strong parametric assumptions. The method was introduced by Efron [\[15\]](#ref-efron1979bootstrap); Efron and Tibshirani [\[16\]](#ref-efron1993introduction) give a book-length treatment. For an introduction to the bootstrap, see [Bootstrap Confidence Intervals](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-ci).

> **NOTE:**
>
> **Definition 13 (Bootstrap algorithm for a marginal risk difference)** To construct a bootstrap [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for a marginal risk difference:
>
> 1.  For $b = 1, \ldots, B$ (see [Section 2.1.4.1](#sec-marginal-effect-considerations) for guidance on choosing $B$):
>     1.  Draw a bootstrap sample of size $n$ with replacement from the original data
>     2.  Fit the logistic regression model to the bootstrap sample
>     3.  Compute the marginal risk difference from the fitted model
> 2.  The bootstrap distribution of the $B$ risk difference estimates approximates the sampling distribution
> 3.  Construct a confidence interval using the percentile method (e.g., the 2.5th and 97.5th percentiles for a 95% CI)

> **NOTE:**
>
> **Example 23 (Example: CHD risk and behavioral pattern)** We’ll use the Western Collaborative Group Study (WCGS) data to illustrate computing marginal risk differences from a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression).
>
> The research question is: what is the marginal effect of Type A behavioral pattern on CHD risk, adjusting for age?
>
> ##### Fit the model
>
> We reuse `wcgs_clean` and `fit` from [Example 16](#exm-wcgs-causal-marginal-risks):
>
> Show R code
>
> ``` downlit
> broom::tidy(fit, conf.int = TRUE) |>
>   pander::pander()
> ```
>
> |     term     | estimate | std.error | statistic |  p.value  | conf.low | conf.high |
> |:------------:|:--------:|:---------:|:---------:|:---------:|:--------:|:---------:|
> | (Intercept)  |  -6.142  |   0.554   |  -11.09   | 1.461e-28 |  -7.236  |  -5.063   |
> | dibpatType A |  0.7994  |  0.1413   |   5.658   | 1.533e-08 |  0.5262  |   1.081   |
> |     age      | 0.06868  |  0.01137  |   6.04    | 1.539e-09 |  0.0464  |  0.09101  |
>
> ##### Compute the point estimate
>
> We define helper functions for [g-computation](#def-g-computation) — these helper functions are reused in the bootstrap loop of [Section 2.1.2.0.3](#sec-wcgs-rd-bootstrap-ci) — and extract the point estimate already computed in [Example 22](#exm-causal-marginal-rd) for the contrast comparing Type A to Type B behavioral patterns:
>
> Show R code
>
> ``` downlit
> make_counterfactual_datasets <- function(data,
>                                          exposure_var,
>                                          exposed_level,
>                                          unexposed_level) {
>   if (!is.factor(data[[exposure_var]])) {
>     stop("The exposure variable must be a factor.")
>   }
>   exposure_levels <- levels(data[[exposure_var]])
>   if (!all(c(exposed_level, unexposed_level) %in% exposure_levels)) {
>     stop(
>       sprintf(
>         paste0(
>           "Specified exposure levels '%s' and '%s' ",
>           "are not in factor levels: %s"
>         ),
>         exposed_level,
>         unexposed_level,
>         paste(exposure_levels, collapse = ", ")
>       )
>     )
>   }
>
>   data_exposed <- data
>   data_exposed[[exposure_var]] <- factor(
>     rep(exposed_level, nrow(data_exposed)),
>     levels = exposure_levels
>   )
>
>   data_unexposed <- data
>   data_unexposed[[exposure_var]] <- factor(
>     rep(unexposed_level, nrow(data_unexposed)),
>     levels = exposure_levels
>   )
>
>   list(
>     data_exposed = data_exposed,
>     data_unexposed = data_unexposed
>   )
> }
>
> compute_marginal_rd <- function(model,
>                                 data,
>                                 exposure_var,
>                                 exposed_level,
>                                 unexposed_level) {
>   counterfactual_data <- make_counterfactual_datasets(
>     data = data,
>     exposure_var = exposure_var,
>     exposed_level = exposed_level,
>     unexposed_level = unexposed_level
>   )
>   data_exposed <- counterfactual_data$data_exposed
>   data_unexposed <- counterfactual_data$data_unexposed
>
>   risk_exposed <- predict(
>     model,
>     newdata = data_exposed,
>     type = "response"
>   )
>
>   risk_unexposed <- predict(
>     model,
>     newdata = data_unexposed,
>     type = "response"
>   )
>
>   mean(risk_exposed) - mean(risk_unexposed)
> }
>
> # rd_hat is defined in _exm-causal-marginal-rd.qmd (chunk wcgs-causal-marginal-rd);
> # alias it here so both computation paths stay in sync
> marginal_rd_est <- rd_hat
> marginal_rd_est
> #> [1] 0.0561584
> ```
>
> ##### Bootstrap confidence interval
>
> Now we use the bootstrap to estimate the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) and construct a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). In the non-parametric bootstrap, each iteration applies both the model-fitting step and the covariate standardization to the same bootstrap resample. This joint refit-and-restandardize approach mirrors the original world in the bootstrap world and is standard practice for this type of [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) [\[16, Ch. 6\]](#ref-efron1993introduction). (An alternative would hold the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) at the observed values, but is less common for [g-computation](#def-g-computation) estimators.)
>
> Show R code
>
> ``` downlit
> # Set seed for reproducibility
> set.seed(20260512)
>
> # Number of bootstrap iterations in this rendered example
> # (illustrative only; use >= 2000 for final CIs)
> B <- 300
>
> boot_estimates <- numeric(B)
>
> for (b in 1:B) {
>
>   boot_indices <- sample(
>     seq_len(nrow(wcgs_clean)),
>     size = nrow(wcgs_clean),
>     replace = TRUE
>   )
>
>   boot_data <- wcgs_clean[boot_indices, ]
>
>   boot_fit <- glm(
>     chd69_binary ~ dibpat + age,
>     data = boot_data,
>     family = binomial(link = "logit")
>   )
>
>   boot_estimates[b] <- compute_marginal_rd(
>     model = boot_fit,
>     data = boot_data,
>     exposure_var = "dibpat",
>     exposed_level = "Type A",
>     unexposed_level = "Type B"
>   )
> }
>
> boot_se <- sd(boot_estimates)
>
> # percentile method: quantiles of the bootstrap distribution
> ci_lower <- as.numeric(quantile(boot_estimates, 0.025))
> ci_upper <- as.numeric(quantile(boot_estimates, 0.975))
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble(
> >   Estimate = marginal_rd_est,
> >   `Std. Error` = boot_se,
> >   `95% CI Lower` = ci_lower,
> >   `95% CI Upper` = ci_upper
> > ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Estimate | Std. Error | 95% CI Lower | 95% CI Upper |
> > |---------:|-----------:|-------------:|-------------:|
> > |   0.0562 |     0.0096 |        0.037 |       0.0732 |
> >
> > Table 2: [Causal marginal risk difference](#def-causal-marginal-rd) (CMRD) for Type A vs Type B behavioral pattern (adjusted for age) via g-computation, with [bootstrap standard error](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-se) and 95% confidence interval
>
> ##### Visualize the bootstrap distribution
>
> We can visualize the [bootstrap distribution](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-distribution) to assess the [sampling distribution](https://morrison-lab.github.io/sds/estimation.html#def-sampling-distribution) of our [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ([Figure 16](#fig-bootstrap-dist)):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble(boot_rd = boot_estimates) |>
> >   ggplot() +
> >   aes(x = boot_rd) +
> >   geom_histogram(
> >     bins = 50,
> >     fill = "steelblue",
> >     alpha = 0.7,
> >     color = "black"
> >   ) +
> >   geom_vline(
> >     xintercept = marginal_rd_est,
> >     color = "red",
> >     linetype = "dashed",
> >     linewidth = 1
> >   ) +
> >   geom_vline(
> >     xintercept = ci_lower,
> >     color = "darkgreen",
> >     linetype = "dotted",
> >     linewidth = 1
> >   ) +
> >   geom_vline(
> >     xintercept = ci_upper,
> >     color = "darkgreen",
> >     linetype = "dotted",
> >     linewidth = 1
> >   ) +
> >   labs(
> >     x = "Bootstrap Marginal Risk Difference",
> >     y = "Frequency",
> >     title = "Bootstrap Distribution of Causal Marginal Risk Difference"
> >   ) +
> >   theme_minimal()
> > ```
> >
> > [![Histogram of 300 bootstrap estimates of the marginal risk difference, from about 0.03 to 0.08, with most between 0.045 and 0.07. A dashed red line marks the point estimate, about 0.056. Dotted green lines mark the 95% confidence limits, about 0.037 and 0.073.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-5-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 16: Bootstrap distribution of the marginal risk difference (Type A vs Type B behavioral pattern, adjusted for age). Red dashed line: point estimate. Green dotted lines: 95% CI bounds.")
> >
> > Figure 16: Bootstrap distribution of the marginal risk difference (Type A vs Type B behavioral pattern, adjusted for age). Red dashed line: point estimate. Green dotted lines: 95% CI bounds.
>
> ##### Interpretation
>
> Under the identification assumptions ([Consistency](../chapters/causal-inference.llms.md#def-consistency), [Conditional Exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [Positivity](../chapters/causal-inference.llms.md#def-positivity)), we estimate that Type A behavioral pattern causally increases CHD risk by 5.62 percentage points compared to Type B behavioral pattern, after standardizing over the observed age distribution (95% CI: 3.7 to 7.32 percentage points).
>
> Because this rendered example uses 300 [bootstrap samples](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-sample), the displayed [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) and [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are illustrative. For final inferential reporting, rerun with at least 2000 bootstrap samples.
>
> A 95% CI that excludes zero does not by itself imply practical or clinical importance; also interpret the estimated [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) magnitude.

#### Alternative: Using the boot package

The [`boot`](https://cran.r-project.org/package=boot) package provides a more streamlined interface for bootstrap inference. Here’s how to compute the same [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) using [`boot::boot()`](https://rdrr.io/pkg/boot/man/boot.html):

Show R code

``` downlit
library(boot)

statistic_fn <- function(data, indices) {
  boot_data <- data[indices, ]

  boot_fit <- glm(
    chd69_binary ~ dibpat + age,
    data = boot_data,
    family = binomial(link = "logit")
  )

  compute_marginal_rd(
    model = boot_fit,
    data = boot_data,
    exposure_var = "dibpat",
    exposed_level = "Type A",
    unexposed_level = "Type B"
  )
}

set.seed(20260512)
boot_results <- boot(
  data = wcgs_clean,
  statistic = statistic_fn,
  # Keep the rendered example fast; increase to 2000+ for final analyses.
  R = 300
)

boot_results

boot.ci(boot_results, type = c("perc", "bca"))
```

The [`boot`](https://cran.r-project.org/package=boot) package provides several types of confidence intervals, including the percentile method (`perc`) and the bias-corrected and accelerated (BCa) method (`bca`), which can provide better coverage in some situations. The BCa method is more demanding than the percentile method: its bias-correction and acceleration estimates are unstable at the illustrative `R = 300` used here (and can warn or fail outright), so use a substantially larger `R` (at least 2000) before relying on `bca` intervals.

### 2.1.3 Computing marginal risk ratios

Contrasting marginal risks by ratio rather than by difference gives the corresponding marginal risk ratios:

> **NOTE:**
>
> **Definition 14 (Observed marginal risk ratio, OMRR, associational risk ratio)**
>
> The **observed marginal risk ratio**, also called the **OMRR** or the **associational risk ratio**, is the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) that compares [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level 1 with level 0, computed from the two [observed marginal risks](#def-observed-marginal-risk) [\[6, Sec. 1.5\]](#ref-hernan2020causal). It is denoted $\operatorname{OMRR}$:
>
> $$\operatorname{OMRR}\stackrel{\text{def}}{=}\frac{{\pi\mathopen{}\left(1\right)\mathclose{}}}{{\pi\mathopen{}\left(0\right)\mathclose{}}}
> \tag{84}$$

> **NOTE:**
>
> **Example 24 (Estimated observed marginal risk ratio in the WCGS)** [Example 20](#exm-wcgs-observed-marginal-risks) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two [observed marginal risks](#def-observed-marginal-risk) of CHD, ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}$ for Type A men and ${\hat{\pi}\mathopen{}\left(0\right)\mathclose{}}$ for Type B men. The [observed marginal risk ratio](#def-observed-marginal-rr) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by dividing them:
>
> Show R code
>
> ``` downlit
> rr_obs <- pi1_obs / pi0_obs
> rr_obs
> #> [1] 2.21913
> ```
>
> $$\begin{aligned}
> \widehat{\operatorname{OMRR}}
> &= \frac{{\hat{\pi}\mathopen{}\left(1\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(0\right)\mathclose{}}}
> && \text{(definition)}
> \\
> &\approx \frac{0.112}{0.0505}
> && \text{(substitute)}
> \\
> &\approx 2.22
> && \text{(divide)}
> \end{aligned}
> \tag{85}$$
>
> [Figure 17](#fig-observed-marginal-rr) draws each observed marginal risk as a multiple of the one for Type B men, so the height of the Type A bar is the estimated ratio.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > relative_risks <- tibble::tribble(
> >   ~behavior, ~relative_risk,
> >   "Type A", rr_obs,
> >   "Type B", 1
> > )
> > ggplot2::ggplot(relative_risks) +
> >   ggplot2::aes(x = behavior, y = relative_risk) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::geom_hline(yintercept = 1, linetype = "dashed") +
> >   ggplot2::labs(x = "Behavior pattern", y = "Risk of CHD relative to Type B") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two bars of estimated risk of CHD, relative to Type B men. The bar for Type A men is at about 2.2. The bar for Type B men is at 1, where a dashed line crosses the plot.](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-rr-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/observed-marginal-rr-plot-1.png "Figure 17: Estimated observed marginal risks of CHD in the WCGS, each divided by the one for Type B men.")
> >
> > Figure 17: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risks](#def-observed-marginal-risk) of CHD in the WCGS, each divided by the one for Type B men.

> **NOTE:**
>
> **Definition 15 (Causal marginal risk ratio, CMRR, causal risk ratio)**
>
> The **causal marginal risk ratio**, also called the **CMRR** or the **causal risk ratio**, is the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) that compares [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) level 1 with level 0, computed from the two [causal marginal risks](#def-causal-marginal-risk) [\[6, Sec. 1.3\]](#ref-hernan2020causal). It is denoted $\operatorname{CMRR}$:
>
> $$\operatorname{CMRR}\stackrel{\text{def}}{=}\frac{\pi_{1}}{\pi_{0}}
> \tag{86}$$

> **NOTE:**
>
> **Example 25 (Estimated causal marginal risk ratio in the WCGS)** [Example 16](#exm-wcgs-causal-marginal-risks) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two [causal marginal risks](#def-causal-marginal-risk) of CHD, $\hat{\pi}_1$ for Type A behavior and $\hat{\pi}_0$ for Type B behavior. The [causal marginal risk ratio](#def-causal-marginal-rr) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by dividing them:
>
> Show R code
>
> ``` downlit
> rr_hat <- pi1_hat / pi0_hat
> rr_hat
> #> [1] 2.07292
> ```
>
> $$\begin{aligned}
> \widehat{\operatorname{CMRR}}
> &= \frac{\hat{\pi}_1}{\hat{\pi}_0}
> && \text{(definition)}
> \\
> &\approx \frac{0.1085}{0.0523}
> && \text{(substitute)}
> \\
> &\approx 2.07
> && \text{(divide)}
> \end{aligned}
> \tag{87}$$
>
> [Figure 18](#fig-causal-marginal-rr) compares this estimate with the [observed marginal risk ratio](#def-observed-marginal-rr) from [Example 24](#exm-observed-marginal-rr). Adjusting for age by [g-computation](#def-g-computation) moves the estimate closer to 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > marginal_ratios <- tibble::tribble(
> >   ~type, ~ratio,
> >   "Causal", rr_hat,
> >   "Observed", rr_obs
> > )
> > ggplot2::ggplot(marginal_ratios) +
> >   ggplot2::aes(x = type, y = ratio) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::geom_hline(yintercept = 1, linetype = "dashed") +
> >   ggplot2::scale_x_discrete(limits = rev) +
> >   ggplot2::labs(x = "Marginal risk ratio", y = "Estimate") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Two bars of estimated risk ratios of Type A to Type B behavior. The bar for the observed marginal risk ratio is at about 2.2. The bar for the causal marginal risk ratio is lower, at about 2.1. A dashed line marks the ratio 1.](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-rr-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/causal-marginal-rr-plot-1.png "Figure 18: Estimated observed marginal risk ratio and causal marginal risk ratio of CHD, Type A over Type B.")
> >
> > Figure 18: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk ratio](#def-observed-marginal-rr) and [causal marginal risk ratio](#def-causal-marginal-rr) of CHD, Type A over Type B.

The point estimates in [Example 24](#exm-observed-marginal-rr) and [Example 25](#exm-causal-marginal-rr) use the same fitted model as [Example 22](#exm-causal-marginal-rd). To quantify their uncertainty, we bootstrap the marginal risk ratio, modifying the statistic function to compute ratios instead of differences:

Show R code

``` downlit
library(boot)

compute_marginal_rr <- function(model,
                                data,
                                exposure_var,
                                exposed_level,
                                unexposed_level) {
  counterfactual_data <- make_counterfactual_datasets(
    data = data,
    exposure_var = exposure_var,
    exposed_level = exposed_level,
    unexposed_level = unexposed_level
  )
  data_exposed <- counterfactual_data$data_exposed
  data_unexposed <- counterfactual_data$data_unexposed

  risk_exposed <- predict(
    model,
    newdata = data_exposed,
    type = "response"
  )

  risk_unexposed <- predict(
    model,
    newdata = data_unexposed,
    type = "response"
  )

  mean(risk_exposed) / mean(risk_unexposed)
}

statistic_fn_rr <- function(data, indices) {
  boot_data <- data[indices, ]
  boot_fit <- glm(
    chd69_binary ~ dibpat + age,
    data = boot_data,
    family = binomial(link = "logit")
  )
  compute_marginal_rr(
    model = boot_fit,
    data = boot_data,
    exposure_var = "dibpat",
    exposed_level = "Type A",
    unexposed_level = "Type B"
  )
}

set.seed(20260512)
boot_results_rr <- boot(
  data = wcgs_clean,
  statistic = statistic_fn_rr,
  # Keep the rendered example fast; increase to 2000+ for final analyses.
  R = 300
)

# BCa intervals can be unstable at this small R;
# increase to R = 2000+ before relying on bca results.
boot_ci_rr <- boot.ci(boot_results_rr, type = c("perc", "bca"))

cat("Marginal Risk Ratio (Type A vs Type B):",
    round(boot_results_rr$t0, 3), "\n")
cat("95% Percentile CI: (",
    round(boot_ci_rr$percent[4], 3), ",",
    round(boot_ci_rr$percent[5], 3), ")\n")
```

### 2.1.4 Notes and caveats

> **NOTE:**
>
> **Definition 16 (Collapsibility)**
>
> Suppose that an [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) has the value $\theta$ in a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and the value $\theta(z)$ in the [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) where a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $Z$ equals $z$. **Collapsibility** of the estimand over $Z$ is the property that its population value $\theta$ is the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) its stratum values [\[17\]](#ref-greenland1999confounding):
>
> $$\theta= {\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}
> \tag{88}$$
>
> An estimand with this property is collapsible over $Z$.

> **NOTE:**
>
> **Example 26 (The risk difference for coronary heart disease is collapsible over age)** Take behavior pattern as the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in the WCGS, and let $Z$ be the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of an age of 50 years or older. [Table 3](#tbl-wcgs-collapsibility-strata) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [conditional risks](#def-cond-predicted-risk) and the [conditional risk difference](#def-cond-rd) $\operatorname{RD}\mathopen{}\left(z\right)\mathclose{}$ in each age [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_nonexposed <- wcgs_clean[wcgs_clean$dibpat == "Type B", ]
> > pi0_z0 <- mean(wcgs_nonexposed$chd69_binary[wcgs_nonexposed$age_ge50 == 0])
> > pi0_z1 <- mean(wcgs_nonexposed$chd69_binary[wcgs_nonexposed$age_ge50 == 1])
> >
> > strata <- tibble::tribble(
> >   ~stratum, ~weight, ~pi_0, ~pi_1,
> >   "Under 50 (z = 0)", 1 - p_z1_pop, pi0_z0, pi1_z0,
> >   "50 or older (z = 1)", p_z1_pop, pi0_z1, pi1_z1
> > ) |>
> >   dplyr::mutate(
> >     RD = pi_1 - pi_0,
> >     RR = pi_1 / pi_0,
> >     OR = (pi_1 / (1 - pi_1)) / (pi_0 / (1 - pi_0))
> >   )
> >
> > pi1_marg <- sum(strata$weight * strata$pi_1)
> > pi0_marg <- sum(strata$weight * strata$pi_0)
> > rd_average <- sum(strata$weight * strata$RD)
> >
> > strata |>
> >   dplyr::select(
> >     Age = stratum,
> >     `Share of the cohort` = weight,
> >     `Risk, Type B` = pi_0,
> >     `Risk, Type A` = pi_1,
> >     `Risk difference` = RD
> >   ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Age | Share of the cohort | Risk, Type B | Risk, Type A | Risk difference |
> > |:---|---:|---:|---:|---:|
> > | Under 50 (z = 0) | 0.7131 | 0.0423 | 0.089 | 0.0467 |
> > | 50 or older (z = 1) | 0.2869 | 0.0757 | 0.159 | 0.0833 |
> >
> > Table 3: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risks](#def-cond-predicted-risk) of CHD and [conditional risk differences](#def-cond-rd) in the WCGS, by age.
>
> The [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the two conditional risk differences estimates ${\mathbb{E}\mathopen{}\left[\operatorname{RD}\mathopen{}\left(Z\right)\mathclose{}\right]\mathclose{}}$. It is 0.0572.
>
> [Standardizing](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) the two [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) to the ages of the whole cohort first, and then subtracting, estimates the [causal marginal risk difference](#def-causal-marginal-rd):
>
> $$\begin{aligned}
> \widehat{\operatorname{CMRD}}
> &= 0.1091 - 0.0519
> && \text{(subtract the standardized risks)}
> \\
> &= 0.0572
> && \text{(arithmetic)}
> \end{aligned}
> \tag{89}$$
>
> The two estimates are equal, so the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) is [collapsible](#def-collapsibility) over age here. [Figure 19](#fig-collapsible-rd) draws the average.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rd_bars <- strata |>
> >   dplyr::mutate(end = cumsum(weight), start = end - weight)
> >
> > ggplot2::ggplot(rd_bars) +
> >   ggplot2::aes(xmin = start, xmax = end, ymin = 0, ymax = RD, fill = stratum) +
> >   ggplot2::geom_rect(colour = "gray30") +
> >   ggplot2::geom_hline(yintercept = rd_average, colour = "firebrick") +
> >   ggplot2::labs(x = "Share of the cohort", y = "Risk difference", fill = "Age") +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two bars side by side whose widths add up to 1. Men under 50 are about 0.7 of the width, with a risk difference of about 0.05. Men 50 or older are the rest, with a risk difference of about 0.08. A red horizontal line between the two bar heights marks the average.](odds-ratio-alternatives_files/figure-revealjs/collapsible-rd-plot-1.png)](odds-ratio-alternatives_files/figure-revealjs/collapsible-rd-plot-1.png "Figure 19: Estimated conditional risk differences for CHD, Type A minus Type B, by age. Each bar’s width is the share of the cohort in that age group. The red line marks their weighted average, which is also the estimated causal marginal risk difference.")
> >
> > Figure 19: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk differences](#def-cond-rd) for CHD, Type A minus Type B, by age. Each bar’s width is the share of the cohort in that age group. The red line marks their [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average), which is also the estimated [causal marginal risk difference](#def-causal-marginal-rd).

> **NOTE:**
>
> **Definition 17 (Collapsibility bias)**
>
> The **collapsibility bias** of an [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) over a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $Z$ is the [difference](https://morrison-lab.github.io/mds/#def-difference) between its [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) value $\theta$ and the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) its [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) values $\theta(Z)$:
>
> $$\text{collapsibility bias} \stackrel{\text{def}}{=}\theta- {\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}
> \tag{90}$$
>
> It is zero if the estimand is [collapsible](#def-collapsibility) over $Z$.

> **NOTE:**
>
> **Example 27 (Collapsibility bias of the risk ratio for coronary heart disease)**
>
> The two standardized [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in [Example 26](#exm-collapsible-rd) give this [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [causal marginal risk ratio](#def-causal-marginal-rr):
>
> $$\begin{aligned}
> \widehat{\operatorname{CMRR}}
> &= \frac{0.1091}{0.0519}
> && \text{(divide the standardized risks)}
> \\
> &= 2.1028
> && \text{(arithmetic)}
> \end{aligned}
> \tag{91}$$
>
> The [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [conditional risk ratios](#def-cond-rrr) is 2.1034. The estimated [collapsibility bias](#def-collapsibility-bias) is therefore -0.0006. It is very small, but it is not zero.

> **NOTE:**
>
> *Remark 11* (The expectation in the definition is a weighted average). [Equation 88](#eq-def-collapsibility) takes a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of $\theta(Z)$ over the [marginal distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) of $Z$. The [law of the unconscious statistician](https://morrison-lab.github.io/pds/expectation.html#thm-lotus) writes that average out for a [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) and for a [continuous](https://morrison-lab.github.io/pds/#def-crv) $Z$:
>
> $${\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}} =
> \begin{cases}
> \sum_{z \in \mathcal{R}(Z)} \theta(z)\, {\Pr\mathopen{}\left(Z = z\right)\mathclose{}}, & Z \text{ discrete}
> \\
> \int_{z \in \mathcal{R}(Z)} \theta(z)\, {\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}\, dz, & Z \text{ continuous}
> \end{cases}
> \tag{92}$$

> **NOTE:**
>
> **Theorem 9 (The causal marginal risk difference is collapsible)**
>
> Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), and make the assumptions of [Theorem 6](#thm-causal-marginal-risk). Then the [causal marginal risk difference](#def-causal-marginal-rd) $\operatorname{CMRD}$ is the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) the [conditional risk difference](#def-cond-rd) $\operatorname{RD}\mathopen{}\left(Z\right)\mathclose{}$:
>
> $$\operatorname{CMRD}= {\mathbb{E}\mathopen{}\left[\operatorname{RD}\mathopen{}\left(Z\right)\mathclose{}\right]\mathclose{}}
> \tag{93}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \operatorname{CMRD}
> &= \pi_{1} - \pi_{0}
> && \text{(definition of } \operatorname{CMRD}\text{)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(1, Z\right)\mathclose{}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}
> && \text{(causal marginal risk theorem)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(1, Z\right)\mathclose{}} - {\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\operatorname{RD}\mathopen{}\left(Z\right)\mathclose{}\right]\mathclose{}}
> && \text{(definition of } \operatorname{RD}\mathopen{}\left(Z\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{94}$$

> **NOTE:**
>
> **Theorem 10 (The observed marginal risk is collapsible over a covariate that is independent of the exposure)** Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$. Then the [observed marginal risk](#def-observed-marginal-risk) ${\pi\mathopen{}\left(a\right)\mathclose{}}$ is the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) the [conditional risk](#def-cond-predicted-risk) ${\pi\mathopen{}\left(a, Z\right)\mathclose{}}$:
>
> $${\pi\mathopen{}\left(a\right)\mathclose{}} = {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}}\right]\mathclose{}}
> \tag{95}$$

> **NOTE:**
>
> *Proof*. The [observed marginal risk](#def-observed-marginal-risk) weights the [conditional risks](#def-cond-predicted-risk) by the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) ${{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}}$. This weighting equals the [marginal distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) ${\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}$, because $Z \perp\!\!\!\perp A$:
>
> $${{\mathbb{p}\mathopen{}\left(z \mid a\right)\mathclose{}}} = {\mathbb{p}\mathopen{}\left(z\right)\mathclose{}}
> \tag{96}$$
>
> So:
>
> $$\begin{aligned}
> {\pi\mathopen{}\left(a\right)\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}} \mid A= a\right]\mathclose{}}}
> && \text{(observed marginal risk theorem)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}}\right]\mathclose{}}
> && \text{(the two distributions of } Z \text{ are equal)}
> \end{aligned}
> \tag{97}$$
>
> This proof does not need the identification assumptions of [Theorem 6](#thm-causal-marginal-risk).

> **NOTE:**
>
> **Example 28 (The observed marginal risk for Type A men is not collapsible over age)**
>
> Age and behavior pattern are associated in the WCGS, so the condition of [Theorem 10](#thm-observed-risk-collapsible) fails. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [observed marginal risk](#def-observed-marginal-risk) for Type A men is ${\hat{\pi}\mathopen{}\left(1\right)\mathclose{}} = 0.1120$. The [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of their [conditional risks](#def-cond-predicted-risk), with the shares of the two age groups in the whole cohort as weights, is 0.1091. These two values are not equal, so the observed marginal risk is not [collapsible](#def-collapsibility) over age.

> **NOTE:**
>
> **Theorem 11 (The causal marginal risk ratio is a weighted average of the conditional risk ratios)** Let $Z$ be a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), and make the assumptions of [Theorem 6](#thm-causal-marginal-risk). Suppose that the [conditional risk](#def-cond-predicted-risk) ${\pi\mathopen{}\left(0, z\right)\mathclose{}}$ is positive for every $z$. Then the [causal marginal risk ratio](#def-causal-marginal-rr) $\operatorname{CMRR}$ is a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [conditional risk ratios](#def-cond-rrr) $\operatorname{RR}\mathopen{}\left(z\right)\mathclose{}$ [\[6, Sec. 4.6\]](#ref-hernan2020causal):
>
> $$\operatorname{CMRR}= \frac{{\mathbb{E}\mathopen{}\left[\operatorname{RR}\mathopen{}\left(Z\right)\mathclose{} \cdot{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> \tag{98}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \operatorname{CMRR}
> &= \frac{\pi_{1}}{\pi_{0}}
> && \text{(definition of } \operatorname{CMRR}\text{)}
> \\
> &= \frac{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(1, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(causal marginal risk theorem)}
> \\
> &= \frac{{\mathbb{E}\mathopen{}\left[\operatorname{RR}\mathopen{}\left(Z\right)\mathclose{} \cdot{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(definition of } \operatorname{RR}\mathopen{}\left(Z\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{99}$$

> **NOTE:**
>
> **Example 29 (Weights of the two age groups in the risk ratio)**
>
> [Theorem 11](#thm-causal-rr-weighted-average) weights each age group in [Example 26](#exm-collapsible-rd) by its share of the cohort times its [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) with Type B behavior. Each weight in [Table 4](#tbl-wcgs-rr-weights) is divided by the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the weights:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rr_weights <- strata |>
> >   dplyr::mutate(
> >     rr_weight = weight * pi_0,
> >     rr_weight = rr_weight / sum(rr_weight)
> >   )
> >
> > rr_weights |>
> >   dplyr::select(
> >     Age = stratum,
> >     `Share of the cohort` = weight,
> >     `Weight in the risk ratio` = rr_weight,
> >     `Risk ratio` = RR
> >   ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Age                 | Share of the cohort | Weight in the risk ratio | Risk ratio |
> > |:--------------------|--------------------:|-------------------------:|-----------:|
> > | Under 50 (z = 0)    |              0.7131 |                   0.5813 |     2.1048 |
> > | 50 or older (z = 1) |              0.2869 |                   0.4187 |     2.0999 |
> >
> > Table 4: Weights of the two age groups in the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [causal marginal risk ratio](#def-causal-marginal-rr) for behavior pattern and CHD in the WCGS.
>
> The older men have the higher risk. Their weight in the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is therefore more than their share of the cohort. The [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the two risk ratios is 2.1028, which is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [causal marginal risk ratio](#def-causal-marginal-rr) in [Equation 91](#eq-exm-collapsibility-bias-marginal).

> **NOTE:**
>
> **Corollary 5 (A constant conditional risk ratio equals the causal marginal risk ratio)** Suppose, under the assumptions of [Theorem 11](#thm-causal-rr-weighted-average), that the [conditional risk ratio](#def-cond-rrr) has the same value $\operatorname{RR}\mathopen{}\left(z\right)\mathclose{} = r$ at every $z$. Then the [causal marginal risk ratio](#def-causal-marginal-rr) $\operatorname{CMRR}$ has that value too:
>
> $$\operatorname{CMRR}= r
> \tag{100}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \operatorname{CMRR}
> &= \frac{{\mathbb{E}\mathopen{}\left[\operatorname{RR}\mathopen{}\left(Z\right)\mathclose{} \cdot{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(weighted average of the conditional risk ratios)}
> \\
> &= \frac{{\mathbb{E}\mathopen{}\left[r \cdot{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(constant conditional risk ratio)}
> \\
> &= \frac{r \cdot{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(linearity of expectation)}
> \\
> &= r
> && \text{(cancel the common factor)}
> \end{aligned}
> \tag{101}$$

> **NOTE:**
>
> **Example 30 (Collapsing three comparisons of Type A and Type B behavior over age)**
>
> [Table 5](#tbl-wcgs-collapsibility) has three ways to compare the two behavior patterns in [Example 26](#exm-collapsible-rd). The first set of values compares the standardized [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of the whole cohort. The second set is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the comparisons within the two age groups. Its weights are the shares of the cohort in each age group.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rr_average <- sum(strata$weight * strata$RR)
> > or_average <- sum(strata$weight * strata$OR)
> >
> > tibble::tribble(
> >   ~Comparison, ~`Whole cohort`, ~`Average over age groups`,
> >   "Risk difference", pi1_marg - pi0_marg, rd_average,
> >   "Risk ratio", pi1_marg / pi0_marg, rr_average,
> >   "Odds ratio",
> >   (pi1_marg / (1 - pi1_marg)) / (pi0_marg / (1 - pi0_marg)),
> >   or_average
> > ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Comparison      | Whole cohort | Average over age groups |
> > |:----------------|-------------:|------------------------:|
> > | Risk difference |       0.0572 |                  0.0572 |
> > | Risk ratio      |       2.1028 |                  2.1034 |
> > | Odds ratio      |       2.2378 |                  2.2401 |
> >
> > Table 5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) comparisons of CHD [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) between Type A and Type B behavior in the WCGS: with the risks of the whole cohort weighted by age, and averaged over the two age groups.
>
> - The two values of the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) are equal, as [Theorem 9](#thm-collapsibility) says.
> - The two values of the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) first differ in the fourth decimal place. They are close, because the [conditional risk ratios](#def-cond-rrr) are nearly equal: 2.105 under age 50 and 2.100 at age 50 or older. Equal conditional risk ratios would make the two values equal, by [Corollary 5](#cor-constant-rr-collapsible).
> - The two values of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) differ more. The [conditional odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are 2.213 and 2.308.

> **NOTE:**
>
> *Remark 12* (The average conditional risk ratio is not the causal marginal risk ratio). A [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of [expectations](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is not, in general, the [expectation of](https://morrison-lab.github.io/pds/expectation.html#def-expectation) the ratios. So the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is not [collapsible](#def-collapsibility) in general:
>
> $$\begin{aligned}
> \frac{\pi_{1}}{\pi_{0}}
> &= \frac{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(1, Z\right)\mathclose{}}\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(0, Z\right)\mathclose{}}\right]\mathclose{}}}
> && \text{(causal marginal risk theorem)}
> \\
> &\neq {\mathbb{E}\mathopen{}\left[\frac{{\pi\mathopen{}\left(1, Z\right)\mathclose{}}}{{\pi\mathopen{}\left(0, Z\right)\mathclose{}}}\right]\mathclose{}}
> && \text{(ratio of expectations, not expectation of ratios)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\operatorname{RR}\mathopen{}\left(Z\right)\mathclose{}\right]\mathclose{}}
> && \text{(definition of } \operatorname{RR}\mathopen{}\left(Z\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{102}$$

> **NOTE:**
>
> **Example 31 (Equal odds ratios in two strata, and a smaller one in the population)**
>
> Hernán and Robins describe a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) in which the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is randomized and half of the people are women [\[6, Sec. 4.6\]](#ref-hernan2020causal). The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 6 among men and 6 among women. The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 2 among men and 3 among women. Those four values fix the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in [Table 6](#tbl-or-noncollapsible).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sex_strata <- tibble::tribble(
> >   ~Group, ~unexposed, ~exposed,
> >   "Men", 0.4, 0.8,
> >   "Women", 0.2, 0.6
> > )
> > population <- sex_strata |>
> >   dplyr::summarize(
> >     Group = "Population",
> >     dplyr::across(c(unexposed, exposed), mean)
> >   )
> > or_table <- sex_strata |>
> >   dplyr::bind_rows(population) |>
> >   dplyr::mutate(
> >     RR = exposed / unexposed,
> >     OR = (exposed / (1 - exposed)) / (unexposed / (1 - unexposed))
> >   )
> > or_table |>
> >   dplyr::rename(
> >     `Risk, unexposed` = unexposed,
> >     `Risk, exposed` = exposed,
> >     `Risk ratio` = RR,
> >     `Odds ratio` = OR
> >   ) |>
> >   knitr::kable(digits = 2)
> > ```
> >
> > | Group      | Risk, unexposed | Risk, exposed | Risk ratio | Odds ratio |
> > |:-----------|----------------:|--------------:|-----------:|-----------:|
> > | Men        |             0.4 |           0.8 |       2.00 |       6.00 |
> > | Women      |             0.2 |           0.6 |       3.00 |       6.00 |
> > | Population |             0.3 |           0.7 |       2.33 |       5.44 |
> >
> > Table 6: [Risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) in a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) with equal numbers of men and women.
>
> The odds ratio in the population is 5.44. It is closer to 1 than the odds ratio in either [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum), even though the exposure was randomized. So a constant [conditional odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) does not make the odds ratio [collapsible](#def-collapsibility), in contrast to the risk ratio in [Corollary 5](#cor-constant-rr-collapsible).

> **NOTE:**
>
> *Remark 13* (Some sources allow any weights in the definition of collapsibility). [Definition 16](#def-collapsibility) weights the [strata](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) by the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $Z$ in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). Hernán and Robins call an effect measure [collapsible](#def-collapsibility) if any [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of its stratum values equals its population value [\[6, Sec. 4.6\]](#ref-hernan2020causal). The [causal marginal risk ratio](#def-causal-marginal-rr) is collapsible in that sense, by [Theorem 11](#thm-causal-rr-weighted-average). The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is collapsible in neither sense.

#### Important considerations when computing marginal effects

1.  **Target population**: The marginal effect is specific to the covariate distribution in your sample. If your sample is not representative of your target population, you may want to use standardization or weighting.

2.  **[Collapsibility](#def-collapsibility)**:

    - The [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) is [collapsible](#def-collapsibility). [Theorem 9](#thm-collapsibility) says that the [causal marginal risk difference](#def-causal-marginal-rd) is the average of the [conditional risk differences](#def-cond-rd), so averaging over a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) causes no [collapsibility bias](#def-collapsibility-bias).
    - The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is not collapsible in general. [Corollary 5](#cor-constant-rr-collapsible) says that it has no collapsibility bias if the [conditional risk ratio](#def-cond-rrr) is the same in every [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum).
    - The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is not collapsible, even if the [conditional odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the same in every stratum. The marginal odds ratio is then usually closer to 1, as in [Example 31](#exm-or-noncollapsible).

    Non-collapsibility is not the same as [effect-measure modification](../chapters/causal-inference.llms.md#def-effect-measure-modification).

3.  **Bootstrap sample size**: A [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) needs more bootstrap resamples than a [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), because it depends on the tails of the [bootstrap distribution](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-distribution) rather than just its spread [\[16, Ch. 6\]](#ref-efron1993introduction), [\[18, Ch. 2\]](#ref-davison1997bootstrap). As a conservative rule of thumb, use at least 1000 iterations for standard errors and at least 2000 for confidence intervals. More iterations give more stable estimates but take longer to compute.

4.  **Alternative methods**: The multivariate delta method can also be used to compute standard errors analytically, but the formulas are complex. The [`margins`](https://cran.r-project.org/package=margins) package in R provides implementations of the delta method for marginal effects.

5.  **Case-control studies**: These methods are **not valid** for case-control studies, where sampling is stratified by outcome. In case-control designs, only odds ratios can be estimated consistently (see [Odds Ratios in Case-Control Studies](../chapters/binary-outcome-associations.llms.md#sec-CC-studies)).

Counterparts in the lab’s other notes:

- [Conditional risk difference](#def-cond-rd) and [conditional risk ratio](#def-cond-rrr): [conditional effect measures in win](https://morrison-lab.github.io/win/chapters/04-effect-modification.html#def-conditional-marginal-effect-measure). Those definitions compare [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes) within a stratum. The definitions here compare the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of people who had each exposure, so the two agree only under assumptions such as [consistency](../chapters/causal-inference.llms.md#def-consistency) and [exchangeability](../chapters/causal-inference.llms.md#def-exchangeability).

- [Observed marginal risk](#def-observed-marginal-risk): [risk among those who received a treatment value in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-conditional-risk). The two definitions name the same quantity. The name here says that it does not condition on the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), and the one in win says that it conditions on the treatment.

- [Causal marginal risk](#def-causal-marginal-risk): [counterfactual risk in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-counterfactual-risk).

- [Observed marginal risk difference](#def-observed-marginal-rd) and [observed marginal risk ratio](#def-observed-marginal-rr): [associational risk difference in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-associational-risk-difference) and [associational risk ratio in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-associational-risk-ratio).

- [Causal marginal risk difference](#def-causal-marginal-rd): [causal risk difference in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-causal-rd), which compares any two exposure levels, and [causal risk difference in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-causal-risk-difference).

- [Causal marginal risk ratio](#def-causal-marginal-rr): [causal risk ratio in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-causal-rr), which compares any two exposure levels, and [causal risk ratio in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-causal-risk-ratio).

- [G-computation](#def-g-computation): [standardization in cie](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) and [parametric g-formula in win](https://morrison-lab.github.io/win/chapters/13-standardization-parametric-g-formula.html#def-parametric-g-formula). Here, “[g-formula](#def-g-computation)” is another name for the method. In win, it is the quantity that the method [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), as is the [standardized mean](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-standardization).

- [Collapsibility](#def-collapsibility): [collapsible effect measure in win](https://morrison-lab.github.io/win/chapters/04-effect-modification.html#def-collapsible-effect-measure). Both definitions ask that the value in the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) be a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the values in the strata. Here, the average must follow the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of the covariate over the strata. In win, any [weights](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weight) will do if they are nonnegative and add up to 1. So the causal [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is [collapsible](#def-collapsibility) in win over a covariate that the treatment does not affect, but it is not collapsible in general here. Both pages call the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) noncollapsible in general.

## 2.2 A logistic model has no single risk ratio

> **NOTE:**
>
> **Theorem 12 (In a logistic model, the risk ratio depends on the reference risk)** Let $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be the reference pattern, and let $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ be the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) that compares them. Then the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is:
>
> $$\text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> \tag{103}$$

> **NOTE:**
>
> *Proof*. Express the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ in terms of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) and the risk at $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$:
>
> $$\begin{aligned}
> \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})
> &= \frac{\omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{1 + \omega(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}
> && \text{(inverse odds)}
> \\
> &= \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \omega(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(odds ratio)}
> \\
> &= \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \frac{\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}{1 + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \frac{\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}}
> && \text{(odds)}
> \\
> &= \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(multiply by } \tfrac{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})} \text{)}
> \end{aligned}
> \tag{104}$$
>
> Dividing by $\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ gives the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR):
>
> $$\begin{aligned}
> \text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(definition)}
> \\
> &= \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{\mathopen{}\left\{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{} \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(substitute)}
> \\
> &= \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(cancel } \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \text{)}
> \end{aligned}
> \tag{105}$$

> **NOTE:**
>
> **Example 32 (One odds ratio, many risk ratios)** Suppose that an exposure has an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of 3 at every age. In [Figure 20](#fig-logistic-rr-reference-risk), its [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 2.94 where the reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is 1%, 2.5 where it is 10%, and 1.5 where it is 50%.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > rr_grid <-
> >   expand.grid(
> >     risk_ref = seq(0, 1, by = 0.01),
> >     or = c(0.5, 1.5, 3, 5)
> >   )
> > rr_grid$rr <- rr_from_or(rr_grid$or, rr_grid$risk_ref)
> > rr_grid$or <- factor(rr_grid$or, levels = c(5, 3, 1.5, 0.5))
> >
> > ggplot(rr_grid) +
> >   aes(x = risk_ref, y = rr, color = or, linetype = or) +
> >   geom_hline(yintercept = 1, color = "gray60") +
> >   geom_line(linewidth = 1) +
> >   scale_x_continuous(labels = scales::percent) +
> >   labs(
> >     x = "Risk at the reference pattern",
> >     y = "Risk ratio",
> >     color = "Odds ratio",
> >     linetype = "Odds ratio"
> >   ) +
> >   theme_bw(base_size = 14)
> > ```
> >
> > [![Four curves of the risk ratio against the reference risk, from 0 to 1, for odds ratios 0.5, 1.5, 3, and 5. Each curve starts at its odds ratio when the reference risk is 0 and moves steadily to a risk ratio of 1 when the reference risk is 1.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-7-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-7-1.png "Figure 20: Risk ratio by the risk at the reference pattern, one curve for each odds ratio. Each curve starts at the odds ratio and ends at 1.")
> >
> > Figure 20: [Risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) by the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at the reference pattern, one curve for each [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR). Each curve starts at the odds ratio and ends at 1.

> **NOTE:**
>
> *Remark 14* (No single coefficient of a logistic model is the log risk ratio). In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with one exposure coded 0 or 1, ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ is the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), and the reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is ${\operatorname{expit}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$. By [Theorem 12](#thm-logistic-rr-reference-risk), the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) needs both $\beta_0$ and $\beta_1$. With more [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), it needs all of their values too. So two groups that share an odds ratio have different risk ratios if their reference risks differ, unless the odds ratio is 1.

> **NOTE:**
>
> *Remark 15* (The link chooses which ratio stays constant). In a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression), the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the same at every reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), and the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) changes. A model with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) reverses the two: the risk ratio ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ is the same at every reference risk, and the odds ratio changes. Neither assumption follows from the definitions, so compare the fit of both models to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

## 2.3 Other link functions for Bernoulli outcomes

### 2.3.1 Estimating risk ratios with a log link

> **NOTE:**
>
> **Definition 18 (Log-binomial model)**
>
> A **log-binomial model** is a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). Its [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) ${\operatorname{log}\mathopen{}\left\{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ at [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[19, Sec. 7.9\]](#ref-dobson4e), p. 172:
>
> $${\operatorname{log}\mathopen{}\left\{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{106}$$

> **NOTE:**
>
> **Theorem 13 (In a log-binomial model, exponentiated coefficients are risk ratios)** In a [log-binomial model](#def-log-binomial-model), the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) that compares [covariate patterns](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is:
>
> $$\text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{107}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(definition)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> && \text{(exponentiate the model equation)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(quotient of exponentials)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{108}$$
>
> If $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ differ only by one unit of [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_j$, the last line is ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$.

> **NOTE:**
>
> **Example 33 (Storage condition and embryogenic anthers)** The `anthers` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold the number of *Datura innoxia* anthers that became embryogenic under two storage conditions: an untreated [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) condition, and 48 hours at 3°C [\[19, Sec. 7.4.1\]](#ref-dobson4e), p. 159. As in Dobson and Barnett [\[19, Sec. 7.9\]](#ref-dobson4e), p. 173, we ignore the centrifuging force.
>
> Show R code
>
> ``` downlit
> data(anthers, package = "dobson")
> anthers_sum <- anthers |>
>   mutate(
>     storage = factor(storage, labels = c("Control", "Treatment"))
>   ) |>
>   summarize(.by = storage, y = sum(y), n = sum(n)) |>
>   mutate(risk = y / n)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > anthers_sum |>
> >   knitr::kable(
> >     digits = 3,
> >     col.names = c("Storage", "Embryogenic", "Total", "Proportion")
> >   )
> > ```
> >
> > | Storage   | Embryogenic | Total | Proportion |
> > |:----------|------------:|------:|-----------:|
> > | Control   |         164 |   309 |      0.531 |
> > | Treatment |         155 |   247 |      0.628 |
> >
> > Table 7: Embryogenic anthers by storage condition.
>
> We fit a [log-binomial model](#def-log-binomial-model) and a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) to the [counts](https://morrison-lab.github.io/sds/data.html#def-count) in [Table 7](#tbl-anthers-sum):
>
> Show R code
>
> ``` downlit
> anthers_glm_log <- glm(
>   formula = cbind(y, n - y) ~ storage,
>   data = anthers_sum,
>   family = binomial(link = "log")
> )
> anthers_glm_logit <- glm(
>   formula = cbind(y, n - y) ~ storage,
>   data = anthers_sum,
>   family = binomial(link = "logit")
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > anthers_row <- function(fit, model, ratio) {
> >   limits <- confint.default(fit)["storageTreatment", ]
> >   data.frame(
> >     model = model,
> >     ratio = ratio,
> >     log_estimate = coef(fit)[["storageTreatment"]],
> >     estimate = exp(coef(fit)[["storageTreatment"]]),
> >     low = exp(limits[[1]]),
> >     high = exp(limits[[2]])
> >   )
> > }
> > anthers_links <- rbind(
> >   anthers_row(anthers_glm_log, "Log-binomial", "Risk ratio"),
> >   anthers_row(anthers_glm_logit, "Logistic", "Odds ratio")
> > )
> > anthers_links |>
> >   knitr::kable(
> >     digits = 3,
> >     col.names = c(
> >       "Model", "Ratio", "Coefficient", "exp(coefficient)",
> >       "95% CI, low", "95% CI, high"
> >     )
> >   )
> > ```
> >
> > | Model        | Ratio      | Coefficient | exp(coefficient) | 95% CI, low | 95% CI, high |
> > |:-------------|:-----------|------------:|-----------------:|------------:|-------------:|
> > | Log-binomial | Risk ratio |       0.168 |            1.182 |       1.026 |        1.363 |
> > | Logistic     | Odds ratio |       0.399 |            1.490 |       1.059 |        2.095 |
> >
> > Table 8: Treatment [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) from each model, exponentiated to a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) with its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> By [Theorem 13](#thm-log-binomial-rr), the exponentiated [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [log-binomial model](#def-log-binomial-model) in [Table 8](#tbl-anthers-links) is a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR). It agrees with the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) in [Table 7](#tbl-anthers-sum):
>
> $$\hat{\text{ϙ}}_{\pi}\approx \frac{0.628}{0.531} \approx 1.182
> \tag{109}$$
>
> The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) gives the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for the same two proportions, 1.490, which is farther from 1 ([Figure 21](#fig-anthers-links)). Both models fit the two proportions exactly, because each has two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for two groups.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(anthers_links) +
> >   aes(x = estimate, y = ratio, xmin = low, xmax = high) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_pointrange() +
> >   scale_x_log10(breaks = seq(1, 2, by = 0.25)) +
> >   labs(x = "Ratio, treatment against control (log scale)", y = NULL) +
> >   theme_bw(base_size = 14)
> > ```
> >
> > [![Two points with horizontal 95% confidence intervals, to the right of a dashed line at 1. The risk ratio from the log-binomial model is about 1.2, and the odds ratio from the logistic model is about 1.5 with a wider interval.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-12-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-12-1.png "Figure 21: Risk ratio and odds ratio for treatment against control storage, with 95% confidence intervals.")
> >
> > Figure 21: [Risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) and [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for treatment against [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) storage, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> *Remark 16* (Log-binomial models often fail to converge). A [log-binomial model](#def-log-binomial-model) needs $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \leq 0$ at every [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), because a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) cannot be positive. A [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) can take any sign, so a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) needs no such condition. So software often fails to [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) on a log-binomial model [\[19, Sec. 7.9\]](#ref-dobson4e), p. 172.

> **NOTE:**
>
> *Remark 17* (A Poisson model as the fallback). If a [log-binomial model](#def-log-binomial-model) does not [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence), a common fallback keeps the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) and changes the [outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) to [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson). A Poisson [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) can be any positive number, so a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) can exceed 1 without a warning. This substitution changes the model’s *structure*, not only the way we fit the model.

### 2.3.2 Modified Poisson regression

> **NOTE:**
>
> **Definition 19 (Modified Poisson regression)**
>
> **Modified Poisson regression** fits a [Poisson regression model](https://morrison-lab.github.io/sds/poisson-regression.html#def-poisson-regression) to a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), and reports robust (“sandwich”) [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) instead of the ones that assume a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[20\]](#ref-zou2004modified), [\[21\]](#ref-wikipedia_poisson_regression).

> **NOTE:**
>
> *Remark 18* (Poisson standard errors are too large for a binary outcome).
>
> A [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with mean $\pi$ has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\pi$. A [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with the same mean has variance $\pi\cdot (1 - \pi)$, which is smaller. So the Poisson [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are too large for a binary outcome, and the gap grows with the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). [Robust standard errors](../chapters/overdispersion-excess-zeros.llms.md#def-robust-se) use the spread of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) instead of the Poisson variance.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) do not change. Each exponentiated coefficient estimates a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) if the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is right.

> **NOTE:**
>
> **Example 34 (Risk ratios for behavior pattern in the WCGS)** We fit three models of coronary heart disease on behavior pattern and age to the `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), all with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). [`geepack::geeglm()`](https://rdrr.io/pkg/geepack/man/geeglm.html) reports robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) when each person is their own cluster.
>
> Show R code
>
> ``` downlit
> wcgs_rr <- wcgs |>
>   mutate(
>     across(where(is.labelled), haven::as_factor),
>     dibpat = relevel(dibpat, ref = "Type B"),
>     chd = as.integer(chd69 == "Yes"),
>     person = row_number()
>   )
>
> rr_log_binomial <- glm(
>   chd ~ dibpat + age,
>   family = binomial(link = "log"),
>   data = wcgs_rr,
>   start = c(log(mean(wcgs_rr$chd)), 0, 0)
> )
> rr_poisson <- glm(
>   chd ~ dibpat + age,
>   family = poisson(link = "log"),
>   data = wcgs_rr
> )
> rr_modified <- geepack::geeglm(
>   chd ~ dibpat + age,
>   family = poisson(link = "log"),
>   id = person,
>   data = wcgs_rr
> )
> stopifnot(rr_log_binomial$converged, rr_poisson$converged)
>
> rr_row <- function(fit, model) {
>   est <- unname(coef(fit)["dibpatType A"])
>   se <- summary(fit)$coefficients["dibpatType A", 2]
>   data.frame(
>     model = model,
>     rr = exp(est),
>     se = se,
>     low = exp(est - qnorm(0.975) * se),
>     high = exp(est + qnorm(0.975) * se)
>   )
> }
> rr_models <- rbind(
>   rr_row(rr_log_binomial, "Log-binomial"),
>   rr_row(rr_poisson, "Poisson"),
>   rr_row(rr_modified, "Modified Poisson")
> )
> rr_models
> ```
>
> In [Figure 22](#fig-modified-poisson-wcgs), the three [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) agree to two digits. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) risk ratio is 0.136 from the [Poisson model](https://morrison-lab.github.io/sds/poisson-regression.html#def-poisson-regression), and 0.130 from the modified Poisson model. The log-binomial model gives 0.130.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > rr_models |>
> >   mutate(model = factor(model, levels = rev(model))) |>
> >   ggplot() +
> >   aes(x = rr, y = model, xmin = low, xmax = high) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_pointrange() +
> >   scale_x_log10(breaks = seq(1, 3, by = 0.5)) +
> >   labs(x = "Risk ratio, Type A against Type B (log scale)", y = NULL) +
> >   theme_bw(base_size = 14)
> > ```
> >
> > [![Three points with horizontal 95% confidence intervals, one for each model. All three points sit at a risk ratio of about 2.1. The Poisson interval is slightly wider than the log-binomial and modified Poisson intervals, which look the same.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-14-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 22: Age-adjusted risk ratios of coronary heart disease for Type A against Type B behavior, with 95% confidence intervals. The horizontal axis is logarithmic, so that each estimate sits in the middle of its interval,  and its tick marks are half a unit apart, which keeps the numbers from crowding.")
> >
> > Figure 22: Age-adjusted [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) of coronary heart disease for Type A against Type B behavior, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The horizontal axis is [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), so that each estimate sits in the middle of its interval, and its tick marks are half a unit apart, which keeps the numbers from crowding.

### 2.3.3 Estimating risk differences with an identity link

> **NOTE:**
>
> **Definition 20 (Additive risk model)**
>
> An **additive risk model** is a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with an [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function). Its [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ at [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[12, Sec. 5.5.3\]](#ref-vittinghoff2e), p. 186:
>
> $$\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{110}$$

> **NOTE:**
>
> **Theorem 14 (In an additive risk model, coefficients are risk differences)** In an [additive risk model](#def-additive-risk-model), the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between [covariate patterns](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is:
>
> $$\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{111}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(model equation)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{112}$$
>
> If $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ differ only by one unit of [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_j$, the last line is $\beta_j$.

> **NOTE:**
>
> **Example 35 (Risk differences for behavior pattern in the WCGS)** We fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and an [additive risk model](#def-additive-risk-model) to the grouped `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), each with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between behavior pattern and age:
>
> Show R code
>
> ``` downlit
> wcgs_glm_logit_link <- glm(
>   formula = cbind(x, `n - x`) ~ dibpat * age,
>   data = chd_grouped_data,
>   family = binomial(link = "logit")
> )
> wcgs_glm_identity_link <- glm(
>   formula = cbind(x, `n - x`) ~ dibpat * age,
>   data = chd_grouped_data,
>   family = binomial(link = "identity")
> )
> stopifnot(wcgs_glm_logit_link$converged, wcgs_glm_identity_link$converged)
> wcgs_rd <- coef(wcgs_glm_identity_link)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_glm_identity_link |>
> >   summary() |>
> >   coef() |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > |                  | Estimate | Std. Error | z value | Pr(\>\|z\|) |
> > |:-----------------|---------:|-----------:|--------:|------------:|
> > | (Intercept)      |  -0.0826 |     0.0489 | -1.6872 |      0.0916 |
> > | dibpatType A     |  -0.1374 |     0.0800 | -1.7163 |      0.0861 |
> > | age              |   0.0029 |     0.0011 |  2.6528 |      0.0080 |
> > | dibpatType A:age |   0.0042 |     0.0018 |  2.3618 |      0.0182 |
> >
> > Table 9: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [additive risk model](#def-additive-risk-model) for coronary heart disease in the WCGS.
>
> By [Theorem 14](#thm-additive-risk-rd) and [Table 9](#tbl-wcgs-identity), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between Type A and Type B behavior at age $a$ is:
>
> $$\hat{\pi}(\text{Type A}, a) - \hat{\pi}(\text{Type B}, a) = -0.1374 + 0.0042 \cdot a
> \tag{113}$$
>
> This [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) is 3.0 [percentage points](https://en.wikipedia.org/wiki/Percentage_point) at age 40, and 9.3 at age 55. [Figure 23](#fig-wcgs-links) shows that the two models give nearly the same [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) over the ages in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > chd_grouped_data |>
> >   mutate(
> >     Logistic = fitted(wcgs_glm_logit_link),
> >     `Additive risk` = fitted(wcgs_glm_identity_link)
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = c("Logistic", "Additive risk"),
> >     names_to = "Model",
> >     values_to = "risk"
> >   ) |>
> >   ggplot() +
> >   aes(x = age, y = risk) +
> >   geom_point(aes(y = x / n), color = "gray50") +
> >   geom_line(aes(color = Model, linetype = Model), linewidth = 1) +
> >   facet_wrap(~dibpat) +
> >   scale_y_continuous(labels = scales::percent) +
> >   labs(x = "Age (years)", y = "Risk of coronary heart disease") +
> >   theme_bw(base_size = 14) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Risk of coronary heart disease by age, 39 to 59, in two panels. Type B risk rises from about 3 to 9 percent and Type A risk from about 5 to 20 percent. In each panel the straight line of the additive risk model and the slight curve of the logistic model nearly overlap, and the observed proportions scatter around both.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-18-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-18-1.png "Figure 23: Fitted risk of coronary heart disease by age and behavior pattern from the two models, with the observed proportions as points.")
> >
> > Figure 23: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of coronary heart disease by age and behavior pattern from the two models, with the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as points.
>
> The [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the two models also look alike in [Figure 24](#fig-diagnostics-glm1): compare [Figure 24 (a)](#fig-diagnostics-glm1-logit) with [Figure 24 (b)](#fig-diagnostics-glm1-identity).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggfortify)
> > wcgs_glm_logit_link |>
> >   autoplot(which = 1, ncol = 1) +
> >   facet_wrap(~dibpat)
> > ```
> >
> > [![Residuals against predicted log odds, one panel for each behavior pattern. The points scatter around zero, mostly between -2 and 2, with no clear trend.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-19-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-19-1.png "Figure 24 (a): Logit link")
> >
> > \(a\) [Logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) [link](../chapters/Intro-to-GLMs.llms.md#def-link-function)
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_glm_identity_link |>
> >   autoplot(which = 1, ncol = 1) +
> >   facet_wrap(~dibpat)
> > ```
> >
> > [![Residuals against predicted risk, one panel for each behavior pattern. The points scatter around zero in nearly the same arrangement as in the logit panel.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-20-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-20-1.png "Figure 24 (b): Identity link")
> >
> > \(b\) [Identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function)
> >
> > Figure 24: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) against [predicted values](../chapters/Linear-models-overview.llms.md#def-predicted-value) for the two `wcgs` models.

> **NOTE:**
>
> **Example 36 (A straight line that passes 100% (counterexample))** The [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in the flour beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) run from 10% to 100%, so a straight line fits them badly. [`glm()`](https://rdrr.io/r/stats/glm.html) finds no valid starting values for the [additive risk model](#def-additive-risk-model) here, so we fit the line with [`lm()`](https://rdrr.io/r/stats/lm.html) instead. Each dose is weighted by its number of beetles:
>
> Show R code
>
> ``` downlit
> beetles_glm_grouped <- glm(
>   formula = cbind(died, survived) ~ dose,
>   data = beetles,
>   family = binomial(link = "logit")
> )
> beetles_line <- lm(pct ~ dose, data = beetles, weights = n)
> ```
>
> At the highest dose, the line gives a [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of 109%, which is impossible. The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) stays below 100%. It is closer to the observed [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) at 5 of the 8 doses ([Figure 25](#fig-diagnostics-beetles)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > beetles |>
> >   mutate(
> >     `Logistic model` = pct - fitted(beetles_glm_grouped),
> >     `Straight line` = pct - fitted(beetles_line)
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = c("Logistic model", "Straight line"),
> >     names_to = "model",
> >     values_to = "residual"
> >   ) |>
> >   ggplot() +
> >   aes(x = dose, y = residual) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_segment(aes(xend = dose, yend = 0)) +
> >   geom_point(size = 2) +
> >   facet_wrap(~model) +
> >   scale_y_continuous(labels = scales::percent) +
> >   labs(
> >     x = "Log10 dose of carbon disulphide (mg/L)",
> >     y = "Observed minus fitted mortality"
> >   ) +
> >   theme_bw(base_size = 14)
> > ```
> >
> > [![Observed minus fitted mortality at eight doses, for the logistic model and the straight line. The straight line's residuals are negative at the second to fourth doses, positive at the next three, up to 13 percentage points, and about -9 percentage points at the highest dose.](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-23-1.png)](odds-ratio-alternatives_files/figure-revealjs/unnamed-chunk-23-1.png "Figure 25: Residuals of the two models for the flour beetle mortality proportions.")
> >
> > Figure 25: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the two models for the flour beetle mortality [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion).

# 3 Quasibinomial

See [Hua Zhou](https://hua-zhou.github.io/)’s [lecture notes](https://ucla-biostat-200c-2020spring.github.io/slides/04-binomial/binomial.html#:~:text=0.05%20%27.%27%200.1%20%27%20%27%201-,Quasi%2Dbinomial,-Another%20way%20to)

# Summary of definitions and results

## Comparing probabilities

**Risk difference** ([def](../chapters/binary-outcome-associations.llms.md#def-RD)) $$\delta(\pi_1,\pi_2) \stackrel{\text{def}}{=}\pi_1 - \pi_2$$

**Risk ratio** ([def](../chapters/binary-outcome-associations.llms.md#def-RR)) $$\rho(\pi_1,\pi_2) \stackrel{\text{def}}{=}\frac{\pi_1}{\pi_2}$$

**Relative risk difference** ([def](../chapters/binary-outcome-associations.llms.md#def-RRD); equals RR minus 1 by [thm](../chapters/binary-outcome-associations.llms.md#thm-rrd-vs-rr)) $$\xi(\pi_1,\pi_2) \stackrel{\text{def}}{=}\frac{\delta(\pi_1,\pi_2)}{\pi_2} = \rho(\pi_1,\pi_2) - 1$$

## Marginal risks from logistic regression

**[Conditional risk](#def-cond-predicted-risk)**

$$\begin{aligned}
&{\pi\mathopen{}\left(a, z\right)\mathclose{}}
\\
&\quad = {{\Pr\mathopen{}\left(Y= 1 \mid A= a, Z = z\right)\mathclose{}}}
\end{aligned}
\tag{114}$$

**[Conditional risk difference](#def-cond-rd)** and **[conditional risk ratio](#def-cond-rrr)**

$$\begin{aligned}
\operatorname{RD}\mathopen{}\left(z\right)\mathclose{} &= {\pi\mathopen{}\left(1, z\right)\mathclose{}} - {\pi\mathopen{}\left(0, z\right)\mathclose{}}
\\
\operatorname{RR}\mathopen{}\left(z\right)\mathclose{} &= \frac{{\pi\mathopen{}\left(1, z\right)\mathclose{}}}{{\pi\mathopen{}\left(0, z\right)\mathclose{}}}
\end{aligned}
\tag{115}$$

**[Observed marginal risk](#def-observed-marginal-risk)** (the second form is [Theorem 4](#thm-observed-marginal-risk))

$$\begin{aligned}
{\pi\mathopen{}\left(a\right)\mathclose{}}
&= {{\Pr\mathopen{}\left(Y= 1 \mid A= a\right)\mathclose{}}}
\\
&= {{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}} \mid A= a\right]\mathclose{}}}
\end{aligned}
\tag{116}$$

**[Potential mean](#def-potential-mean)**

$$\mu_{a} = {\mathbb{E}\mathopen{}\left[Y^{a}\right]\mathclose{}}
\tag{117}$$

**[Causal marginal risk](#def-causal-marginal-risk)** (the second form is [Theorem 6](#thm-causal-marginal-risk))

$$\begin{aligned}
\pi_{a}
&= \Pr(Y^{a} = 1)
\\
&= {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}}\right]\mathclose{}}
\end{aligned}
\tag{118}$$

**No confounding: observed = causal** ([cor](#cor-observed-equals-causal); the two [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) are contrasted in [rem](#rem-observed-vs-causal-marginal-risk))

$$\mathopen{}\left(Z \perp\!\!\!\perp A\right)\mathclose{} \implies \mathopen{}\left({\pi\mathopen{}\left(a\right)\mathclose{}} = \pi_{a}\right)\mathclose{}
\tag{119}$$

**[G-computation](#def-g-computation)** [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) ([consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for $\pi_{a}$ by [Theorem 7](#thm-g-computation-consistency))

$$\begin{aligned}
\hat{\pi}_{a} &= \frac{1}{n} \sum_{i=1}^n\hat{\pi}_{a, i}
\\
\hat{\pi}_{a, i} &= {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
\end{aligned}
\tag{120}$$

**[Predictive margin](#def-predictive-margins)** over a set $S$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

$$\widehat{\text{PM}}(a\mid S) = \frac{1}{\mathopen{}\left|S\right|\mathclose{}}\sum_{i\in S} \hat{\pi}_{a, i}
\tag{121}$$

**[Full-sample predictive margin](#def-full-sample-predictive-margin)** (consistent for $\pi_{a}$ by [Corollary 4](#cor-full-sample-pm))

$$\begin{aligned}
\widehat{\text{PM}}(a)
&= \frac{1}{n} \sum_{i=1}^n\hat{\pi}_{a, i}
\\
&= \hat{\pi}_{a}
\end{aligned}
\tag{122}$$

**[Exposed-subgroup predictive margin](#def-subgroup-predictive-margin)** (consistent for ${\pi\mathopen{}\left(a\right)\mathclose{}}$ by [Theorem 8](#thm-subgroup-pm); exactly $\bar{Y}_{a}$ by [Lemma 1](#lem-subgroup-pm-proportion))

$$\begin{aligned}
\hat{\pi}_{a}(a)
&= \frac{1}{{n_{a}}} \sum_{i : A_i = a} \hat{\pi}_{a, i}
\\
&= \bar{Y}_{a}
\end{aligned}
\tag{123}$$

**[Observed marginal risk difference](#def-observed-marginal-rd)** and **[observed marginal risk ratio](#def-observed-marginal-rr)**

$$\begin{aligned}
\operatorname{OMRD}&= {\pi\mathopen{}\left(1\right)\mathclose{}} - {\pi\mathopen{}\left(0\right)\mathclose{}}
\\
\operatorname{OMRR}&= \frac{{\pi\mathopen{}\left(1\right)\mathclose{}}}{{\pi\mathopen{}\left(0\right)\mathclose{}}}
\end{aligned}
\tag{124}$$

**[Causal marginal risk difference](#def-causal-marginal-rd)** and **[causal marginal risk ratio](#def-causal-marginal-rr)**

$$\begin{aligned}
\operatorname{CMRD}&= \pi_{1} - \pi_{0}
\\
\operatorname{CMRR}&= \frac{\pi_{1}}{\pi_{0}}
\end{aligned}
\tag{125}$$

**Bootstrap SE and CI for marginal contrasts** ([def](#def-bootstrap-marginal-rd); see [Bootstrap Confidence Intervals](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-ci) and [exm](#exm-wcgs-marginal-rd)): resample the data with replacement $B$ times; refit the logistic model and recompute the marginal contrast on each resample; the bootstrap SE is the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the $B$ estimates, and a 95% percentile CI uses their 2.5th and 97.5th percentiles.

**Collapsibility** ([def](#def-collapsibility)): an [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\theta$ is [collapsible](#def-collapsibility) over $Z$ if $$\theta= {\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}
\tag{126}$$

[Risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) are collapsible; [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are not collapsible in general ([thm](#thm-collapsibility); counterexample in [exm](#exm-collapsibility)).

# References

\[1\]

D. L. Sackett, J. J. Deeks, and D. G. Altman, “Down with odds ratios!” *BMJ Evidence-Based Medicine*, vol. 1, no. 6, p. 164, 1996.

\[2\]

E. C. Norton, B. E. Dowd, M. M. Garrido, and M. L. Maciejewski, “Requiem for odds ratios,” *Health Services Research*, vol. 59, no. 4, p. e14337, 2024, doi: <https://doi.org/10.1111/1475-6773.14337>.

\[3\]

E. C. Norton and B. E. Dowd, “Log odds and the interpretation of logit models,” *Health Services Research*, vol. 53, no. 2, pp. 859–878, 2018, doi: [10.1111/1475-6773.12712](https://doi.org/10.1111/1475-6773.12712).

\[4\]

E. C. Norton, B. E. Dowd, and M. L. Maciejewski, “Odds ratios—current best practice and use,” *JAMA*, vol. 320, no. 1, p. 84, 2018, doi: [10.1001/jama.2018.6971](https://doi.org/10.1001/jama.2018.6971).

\[5\]

E. C. Norton, B. E. Dowd, and M. L. Maciejewski, “Marginal effects—quantifying the effect of changes in risk factors in logistic regression models,” *JAMA*, vol. 321, no. 13, p. 1304, 2019, doi: [10.1001/jama.2019.1954](https://doi.org/10.1001/jama.2019.1954).

\[6\]

M. A. Hernán and J. M. Robins, *Causal inference: What if*. Chapman & Hall/CRC, 2020. Available: <https://www.hsph.harvard.edu/miguel-hernan/causal-inference-book/>

\[7\]

J. Robins, “A new approach to causal inference in mortality studies with a sustained exposure period—application to control of the healthy worker survivor effect,” *Mathematical Modelling*, vol. 7, no. 9–12, pp. 1393–1512, 1986, doi: [10.1016/0270-0255(86)90088-6](https://doi.org/10.1016/0270-0255(86)90088-6).

\[8\]

A. Agresti, *Foundations of linear and generalized linear models*. John Wiley & Sons, 2015. Available: <https://www.wiley.com/en-us/Foundations+of+Linear+and+Generalized+Linear+Models-p-9781118730034>

\[9\]

B. I. Graubard and E. L. Korn, “Predictive margins with survey data,” *Biometrics*, vol. 55, no. 2, pp. 652–659, 1999, doi: [10.1111/j.0006-341X.1999.00652.x](https://doi.org/10.1111/j.0006-341X.1999.00652.x).

\[10\]

P. W. Lane and J. A. Nelder, “Analysis of covariance and standardization as instances of prediction,” *Biometrics*, vol. 38, no. 3, pp. 613–621, 1982, doi: [10.2307/2530043](https://doi.org/10.2307/2530043).

\[11\]

R. Williams, “Using the margins command to estimate and interpret adjusted predictions and marginal effects,” *The Stata Journal*, vol. 12, no. 2, pp. 308–331, 2012, doi: [10.1177/1536867X1201200209](https://doi.org/10.1177/1536867X1201200209).

\[12\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[13\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[14\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[15\]

B. Efron, “Bootstrap methods: Another look at the jackknife,” *The Annals of Statistics*, vol. 7, no. 1, pp. 1–26, 1979, Available: <https://doi.org/10.1214/aos/1176344552>

\[16\]

B. Efron and R. J. Tibshirani, *An introduction to the bootstrap*. in Monographs on statistics and applied probability, no. 57. New York: Chapman & Hall/CRC, 1993. Available: <https://doi.org/10.1201/9780429246593>

\[17\]

S. Greenland, J. M. Robins, and J. Pearl, “Confounding and collapsibility in causal inference,” *Statistical Science*, vol. 14, no. 1, pp. 29–46, 1999, Available: <https://doi.org/10.1214/ss/1009211805>

\[18\]

A. C. Davison and D. V. Hinkley, *Bootstrap methods and their application*. in Cambridge series in statistical and probabilistic mathematics, no. 1. Cambridge: Cambridge University Press, 1997. Available: <https://doi.org/10.1017/CBO9780511802843>

\[19\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[20\]

G. Zou, “A modified Poisson regression approach to prospective studies with binary data,” *American Journal of Epidemiology*, vol. 159, no. 7, pp. 702–706, 2004, doi: [10.1093/aje/kwh090](https://doi.org/10.1093/aje/kwh090).

\[21\]

Wikipedia contributors, “Poisson regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Poisson_regression>

Back to top
