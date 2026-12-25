# Alternatives to Reporting Odds Ratios

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-25: 9:42:10 (UTC)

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

Some scholars have raised objections to the use of [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) as an effect measurement [\[1\]](#ref-sackett1996down), [\[2\]](#ref-norton2024requiem).

As we saw in [the figure comparing risk differences, risk ratios, and odds ratios](../chapters/binary-outcome-associations.llms.md#fig-rd-rr-or), the odds ratio is not very closely correlated with the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD), and the risk difference is typically the metric that ultimately matters for policy decisions.

Another objection is that odds ratios (and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and risk differences) depend on the set of covariates in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), even when those covariates are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the exposure of interest and do not interact with that exposure. For example, consider the following model:

$$\mathbb{P}(Y=y|X=x,C=c) = {{\color{red}{\pi(x,c)}}}^y (1-{{\color{red}{\pi(x,c)}}})^{1-y}$$

$${{\color{red}{\pi(x,c)}}} = {\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_Xx + \beta_Cc\right\}\mathclose{}} \tag{1}$$

Then:

$$\begin{aligned}
{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} &= {\mathbb{E}\mathopen{}\left[{\mathbb{E}\mathopen{}\left[Y | X, C\right]\mathclose{}} | X=x\right]\mathclose{}}
&& \text{(law of total expectation)}
\\ &= {\mathbb{E}\mathopen{}\left[{{\color{red}{\pi(X,C)}}} | X=x\right]\mathclose{}}
&& \text{(Bernoulli conditional mean: } {\mathbb{E}\mathopen{}\left[Y|X,C\right]\mathclose{}} = \pi(X,C) \text{)}
\\ &= {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_X X + \beta_C C\right\}\mathclose{}} | X=x\right]\mathclose{}}
&& \text{(model definition of } \pi \text{)}
\\ &= {\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_X x + \beta_C C\right\}\mathclose{}} | X=x\right]\mathclose{}}
&& \text{(conditioning on } X = x \text{ fixes } X \text{ at } x \text{)}
\\ &= \int_c{{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_X x + \beta_C c\right\}\mathclose{}} ~\mathbb{p}(C=c|X=x)~ \partial c}
&& \text{(conditional expectation as an integral over } C \text{'s conditional distribution)}
\\ &= \int_c{{{\color{red}{\pi(x,c)}}}~ \mathbb{p}(C=c|X=x)~ \partial c}
&& \text{(model definition of } \pi \text{, in reverse)}
\end{aligned}$$

Since the ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ function is nonlinear, we can’t change the order of the [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ operators:

$${\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_XX + \beta_CC\right\}\mathclose{}} | X\right]\mathclose{}} \neq {\operatorname{expit}\mathopen{}\left\{{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_XX + \beta_CC\right]\mathclose{}} | X\right\}\mathclose{}}$$

In contrast, consider a model with an identity [link function](../chapters/Intro-to-GLMs.llms.md#sec-why-link):

$$\mathbb{P}(Y=y|X=x,C=c) = {{\color{red}{\pi(x,c)}}}^y (1-{{\color{red}{\pi(x,c)}}})^{1-y}$$

$${{\color{red}{\pi(x,c)}}} = \eta_0 + \beta_Xx + \beta_Cc \tag{2}$$

Then:

$$\begin{aligned}
{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} &= {\mathbb{E}\mathopen{}\left[{\mathbb{E}\mathopen{}\left[Y | X, C\right]\mathclose{}} | X=x\right]\mathclose{}}
&& \text{(law of total expectation)}
\\ &= {\mathbb{E}\mathopen{}\left[{{\color{red}{\pi(X,C)}}} | X=x\right]\mathclose{}}
&& \text{(Bernoulli conditional mean: } {\mathbb{E}\mathopen{}\left[Y|X,C\right]\mathclose{}} = \pi(X,C) \text{)}
\\ &= {\mathbb{E}\mathopen{}\left[\eta_0 + \beta_X X + \beta_C C | X=x\right]\mathclose{}}
&& \text{(identity-link model definition of } \pi \text{)}
\\ &= {\mathbb{E}\mathopen{}\left[\eta_0 | X=x\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\beta_X X | X=x\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\beta_C C | X=x\right]\mathclose{}}
&& \text{(linearity of expectation)}
\\ &= \eta_0 + {\mathbb{E}\mathopen{}\left[\beta_X X | X=x\right]\mathclose{}} + {\mathbb{E}\mathopen{}\left[\beta_C C | X=x\right]\mathclose{}}
&& \text{(expectation of a constant)}
\\ &= \eta_0 + \beta_X {\mathbb{E}\mathopen{}\left[X | X=x\right]\mathclose{}} + \beta_C {\mathbb{E}\mathopen{}\left[C | X=x\right]\mathclose{}}
&& \text{(constant factors move outside expectations)}
\\ &= \eta_0 + \beta_X x + \beta_C {\mathbb{E}\mathopen{}\left[C | X=x\right]\mathclose{}}
&& \text{(} {\mathbb{E}\mathopen{}\left[X | X=x\right]\mathclose{}} = x \text{)}
\\ &= {{\color{red}{(\eta_0 + \beta_C{\mathbb{E}\mathopen{}\left[C | X=x\right]\mathclose{}})}}} + {{\color{teal}{\beta_Xx}}}
&& \text{(commute and regroup the terms)}
\end{aligned}$$

If $C \perp\!\!\!\perp X$, then ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}}$, and we can simplify further:

$$\begin{aligned}
{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} &= {{\color{red}{(\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}})}}} + {{\color{teal}{\beta_Xx}}}
&& \text{(marginal mean under the identity link)}
\\
&= {{\color{red}{(\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}})}}} + {{\color{teal}{\beta_Xx}}}
&& \text{(} C \perp\!\!\!\perp X \text{, so } {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} \text{)}
\\&= {{\color{red}{\eta_0^*}}}  + {{\color{teal}{\beta_Xx}}}
&& \text{(definition: } \eta_0^* \stackrel{\text{def}}{=}\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} \text{)}
\end{aligned}$$

Then:

$$\begin{aligned}
\frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
&= \frac{\partial}{\partial x} \mathopen{}\left({{\color{red}{\eta_0^*}}} + {{\color{teal}{\beta_Xx}}}\right)\mathclose{}
&& \text{(marginal mean when } C \perp\!\!\!\perp X \text{)}
\\ &= \frac{\partial}{\partial x}\eta_0^* + \frac{\partial}{\partial x}\mathopen{}\left(\beta_X x\right)\mathclose{}
&& \text{(linearity of differentiation)}
\\ &= 0 + \frac{\partial}{\partial x}\mathopen{}\left(\beta_X x\right)\mathclose{}
&& \text{(} \eta_0^* \text{ does not depend on } x \text{)}
\\ &= 0 + \beta_X
&& \text{(derivative of a linear term)}
\\ &= {{\color{teal}{\beta_X}}}
&& \text{(additive identity)}
\end{aligned}$$

The conditional slope is the same:

$$\begin{aligned}
\frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x,C=c\right]\mathclose{}}
&= \frac{\partial}{\partial x} \mathopen{}\left(\eta_0 + \beta_Xx + \beta_Cc\right)\mathclose{}
&& \text{(identity-link model definition of } \pi \text{)}
\\ &= 0 + \beta_X + 0
&& \text{(term-by-term: only } \beta_X x \text{ depends on } x \text{)}
\\ &= {{\color{teal}{\beta_X}}}
&& \text{(additive identity)}
\end{aligned}$$

Therefore:

$$\frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} = {{\color{teal}{\beta_X}}} = \frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x,C=c\right]\mathclose{}}$$

In other words, for a model with an identity link function, if covariates $X$ and $C$ are independent, then the slope with respect to $X$ doesn’t depend on whether $C$ is included in the model (and an analogous result holds if $X$ is discrete or categorical).

> **NOTE:**
>
> **Exercise 1** What are the expressions for ${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$ and $\frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$ for the identity-link model in [Equation 2](#eq-or-objections-identity-model), if ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x$?

> **NOTE:**
>
> *Solution 1*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\pi(x, C)|X=x\right]\mathclose{}}
> && \text{(law of total expectation, conditional on } X = x \text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[\eta_0 + \beta_Xx + \beta_C C|X=x\right]\mathclose{}}
> && \text{(identity-link model)}
> \\ &= \eta_0 + \beta_Xx + \beta_C {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\ &= \eta_0 + \beta_Xx + \beta_C (\gamma_0 + \gamma_x x)
> && \text{(substitute } {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x \text{)}
> \\ &= \eta_0 + \beta_Xx + \beta_C \gamma_0 + \beta_C \gamma_x x
> && \text{(distribute)}
> \\ &= (\eta_0 + \beta_C \gamma_0) + (\beta_X + \beta_C \gamma_x) x
> && \text{(commute and regroup the terms)}
> \end{aligned}$$
>
> $$\begin{aligned}
> \frac{\partial}{\partial x}{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
> &= \frac{\partial}{\partial x}\mathopen{}\left\{(\eta_0 + \beta_C \gamma_0) + (\beta_X + \beta_C \gamma_x) x\right\}\mathclose{}
> && \text{(marginal mean from the derivation of } {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} \text{)}
> \\ &= \frac{\partial}{\partial x}(\eta_0 + \beta_C \gamma_0) + \frac{\partial}{\partial x}\mathopen{}\left\{(\beta_X + \beta_C \gamma_x) x\right\}\mathclose{}
> && \text{(linearity of differentiation)}
> \\ &= \beta_X + \beta_C \gamma_x
> && \text{(constants have derivative 0; derivative of a linear term)}
> \end{aligned}$$
>
> The marginal mean is still linear in $x$, but its slope $\beta_X + \beta_C \gamma_x$ differs from the conditional slope $\beta_X$ unless $\beta_C = 0$ or $\gamma_x = 0$.

> **NOTE:**
>
> **Theorem 1 (Marginal mean under an identity link when the covariates are associated)** In the identity-link model of [Equation 2](#eq-or-objections-identity-model), suppose ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x$. Then:
>
> $${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} = (\eta_0 + \beta_C \gamma_0) + (\beta_X + \beta_C \gamma_x) x$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1](#exr-marginal-model-non-indep), worked in [Solution 1](#sol-marginal-model-non-indep).

> **NOTE:**
>
> **Example 1 (A marginal mean under an identity link)** Suppose $\eta_0 = 0.1$, $\beta_X = 0.05$ and $\beta_C = 0.1$ in the identity-link model of [Equation 2](#eq-or-objections-identity-model), and ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = 1 + 0.5 x$, so that $\gamma_0 = 1$ and $\gamma_x = 0.5$. The code below computes ${\mathbb{E}\mathopen{}\left[Y|X=2\right]\mathclose{}}$ by substituting ${\mathbb{E}\mathopen{}\left[C|X=2\right]\mathclose{}}$ into the model, and from the formula of [Theorem 1](#thm-marginal-mean-nonindep):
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
> **Exercise 2** What are the expressions for ${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$ and $\frac{\partial}{\partial x} {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$, if instead of the identity-link model in [Equation 2](#eq-or-objections-identity-model), $$\pi(x,c) = \eta_0 + \beta_Xx + \beta_Cc +\beta_{XC}xc$$ and ${\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x$?

> **NOTE:**
>
> *Solution 2*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\pi(x, C)|X=x\right]\mathclose{}}
> && \text{(law of total expectation, conditional on } X = x \text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[\eta_0 + \beta_Xx + \beta_C C + \beta_{XC}xC|X=x\right]\mathclose{}}
> && \text{(interaction model)}
> \\ &= \eta_0 + \beta_Xx + \beta_C {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} + \beta_{XC}x {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}}
> && \text{(linearity of expectation)}
> \\ &= \eta_0 + \beta_Xx + (\beta_C + \beta_{XC}x){\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}}
> && \text{(factor out } {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} \text{)}
> \\ &= \eta_0 + \beta_Xx + (\beta_C + \beta_{XC}x)(\gamma_0 + \gamma_x x)
> && \text{(substitute } {\mathbb{E}\mathopen{}\left[C|X=x\right]\mathclose{}} = \gamma_0 + \gamma_x x \text{)}
> \\ &= \eta_0 + \beta_Xx + \beta_C\gamma_0 + \beta_C\gamma_x x + \beta_{XC}\gamma_0 x + \beta_{XC}\gamma_x x^2
> && \text{(distribute)}
> \\ &= (\eta_0 + \beta_C\gamma_0) + (\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) x + \beta_{XC}\gamma_x x^2
> && \text{(commute and regroup the terms)}
> \end{aligned}$$
>
> $$\begin{aligned}
> \frac{\partial}{\partial x}{\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}
> &= \frac{\partial}{\partial x}\mathopen{}\left\{(\eta_0 + \beta_C\gamma_0) + (\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) x + \beta_{XC}\gamma_x x^2\right\}\mathclose{}
> && \text{(marginal mean from the derivation of } {\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}} \text{)}
> \\ &= \frac{\partial}{\partial x}(\eta_0 + \beta_C\gamma_0) + \frac{\partial}{\partial x}\mathopen{}\left\{(\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) x\right\}\mathclose{} + \frac{\partial}{\partial x}\mathopen{}\left(\beta_{XC}\gamma_x x^2\right)\mathclose{}
> && \text{(linearity of differentiation)}
> \\ &= (\beta_X + \beta_C\gamma_x + \beta_{XC}\gamma_0) + 2\beta_{XC}\gamma_x x
> && \text{(constants have derivative 0; derivative of a linear term; power rule)}
> \end{aligned}$$
>
> So, answering the hint: yes — adding the interaction term changes the functional form of ${\mathbb{E}\mathopen{}\left[Y|X=x\right]\mathclose{}}$. The marginal mean is now quadratic in $x$ (whenever $\beta_{XC} \neq 0$ and $\gamma_x \neq 0$), even though the conditional model is linear in $x$ for each fixed $c$, and the marginal slope now varies with $x$.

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

For example, suppose we have a logistic regression model with a binary exposure $A$ and a covariate $Z$:

$${\operatorname{logit}\mathopen{}\left\{\Pr(Y = 1 | A, Z)\right\}\mathclose{}} = \beta_0 + \beta_A A + \beta_Z Z
\tag{3}$$

> **NOTE:**
>
> **Definition 1 (Conditional predicted risk (conditional risk))** The **conditional predicted risk** (or **conditional risk**) for an individual with exposure $A = a$ and covariate $Z = z$ is the population probability
>
> $$\pi(a, z) \stackrel{\text{def}}{=}\Pr(Y = 1 \mid A = a, Z = z).$$

Under the logistic model in [Equation 3](#eq-logistic-rr-rd-model), this population risk equals

$$\pi(a, z) = {\operatorname{expit}\mathopen{}\left\{\beta_0 + \beta_A a + \beta_Z z\right\}\mathclose{}}.$$

> **NOTE:**
>
> **Definition 2 (Conditional risk difference)** The **conditional risk difference** comparing exposure levels $a = 1$ vs. $a = 0$ at a fixed covariate value $z$ is, using the [conditional predicted risk](#def-cond-predicted-risk) ([Definition 1](#def-cond-predicted-risk)):
>
> $$\text{RD}(z) \stackrel{\text{def}}{=}\pi(1, z) - \pi(0, z)$$

> **NOTE:**
>
> **Definition 3 (Conditional risk ratio)** The **conditional risk ratio** comparing exposure levels $a = 1$ vs. $a = 0$ at a fixed covariate value $z$ is, using the [conditional predicted risk](#def-cond-predicted-risk) ([Definition 1](#def-cond-predicted-risk)):
>
> $$\text{RR}(z) \stackrel{\text{def}}{=}\frac{\pi(1, z)}{\pi(0, z)}$$

> **NOTE:**
>
> **Example 5 (Numerical example: conditional RD and RR at a fixed covariate value)** Using the WCGS data with `dibpat` (behavior pattern) as the exposure and `chd69` (coronary heart disease by 1969) as the outcome, adjusted for `age`:
>
> Show R code
>
> ``` downlit
> library(dplyr)
> library(haven)
>
> wcgs_clean <- rmb::wcgs |>
>   mutate(
>     across(where(is.labelled), haven::as_factor),
>     dibpat = dibpat |> relevel(ref = "Type B"),
>     chd69_binary = as.numeric(chd69 == "Yes")
>   ) |>
>   filter(!is.na(chd69_binary), !is.na(dibpat), !is.na(age))
>
> fit <- glm(
>   chd69_binary ~ dibpat + age,
>   data = wcgs_clean,
>   family = binomial(link = "logit")
> )
> ```
>
> At age $z = 50$ (within the WCGS sample’s observed age range):
>
> Show R code
>
> ``` downlit
> z <- 50
> dibpat_levels <- levels(wcgs_clean$dibpat)
> wcgs_cf_a <- data.frame(dibpat = factor("Type A", levels = dibpat_levels), age = z)
> wcgs_cf_b <- data.frame(dibpat = factor("Type B", levels = dibpat_levels), age = z)
>
> pi_hat_1 <- predict(fit, newdata = wcgs_cf_a, type = "response")
> pi_hat_0 <- predict(fit, newdata = wcgs_cf_b, type = "response")
>
> rd_hat_z <- pi_hat_1 - pi_hat_0
> rr_hat_z <- pi_hat_1 / pi_hat_0
>
> tibble::tibble(
>   quantity = c(
>     "$\\hat\\pi(1, 50)$", "$\\hat\\pi(0, 50)$",
>     "$\\widehat{\\text{RD}}(50)$", "$\\widehat{\\text{RR}}(50)$"
>   ),
>   value = c(pi_hat_1, pi_hat_0, rd_hat_z, rr_hat_z)
> ) |>
>   knitr::kable(digits = 3)
> ```
>
> | quantity                  | value |
> |:--------------------------|------:|
> | $\hat\pi(1, 50)$          | 0.129 |
> | $\hat\pi(0, 50)$          | 0.063 |
> | $\widehat{\text{RD}}(50)$ | 0.067 |
> | $\widehat{\text{RR}}(50)$ | 2.066 |
>
> These values are *conditional* estimates: both hold age fixed at 50 and compare only the two exposure levels at that one age.

#### Marginal vs. conditional effects

Note that these [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) are **conditional** on the covariate value $z$. In many applications, we want to summarize the effect across the population, which requires computing a **marginal** risk difference or risk ratio.

> **NOTE:**
>
> **Definition 4 (Observed marginal risk)** The **observed marginal risk** under exposure level $A = a$ is:
>
> $$\pi(a) \stackrel{\text{def}}{=}\Pr(Y = 1 \mid A = a)$$

> **NOTE:**
>
> **Example 6 (Illustration: observed marginal risk)** Continuing the WCGS example ([Example 5](#exm-cond-rd-rr)):
>
> Show R code
>
> ``` downlit
> pi1_direct <- mean(wcgs_clean$chd69_binary[wcgs_clean$dibpat == "Type A"])
> ```
>
> The [observed marginal risk](#def-observed-marginal-risk) among the Type A men ($A = 1$) is $\pi(1) = \Pr(Y = 1 \mid A = 1)$. The proportion of the Type A men who developed CHD by 1969 estimates it:
>
> $$\hat{\pi}(1) = 0.112$$

[Definition 4](#def-observed-marginal-risk) collapses the outcome over everything else in one step. When the model also conditions on covariates $Z$, we can unpack $\pi(a)$ as the covariate-specific risk $\pi(a, z)$ averaged over the distribution of $Z$ among those with $A = a$:

> **NOTE:**
>
> **Theorem 3 (Marginal risk as a conditional expectation)** $$\pi(a) = {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid {{\color{red}{A = a}}}\right]\mathclose{}}$$
>
> where ${{\color{teal}{\pi(a, z)}}}$ is the conditional predicted risk ([Definition 1](#def-cond-predicted-risk)).
>
> > **NOTE:**
> >
> > *Proof*. $$\begin{aligned}
> > \pi(a)
> > &= \Pr(Y = 1 \mid A = a)
> > && \text{[definition of observed marginal risk]}
> > \\
> > &= \int \Pr(Y = 1 \mid Z=z, A = a)\, {{\color{red}{f_{Z \mid A}(z \mid a)}}}\, dz
> > && \text{[law of total probability]}
> > \\
> > &= \int {{\color{teal}{\pi(a, z)}}}\, {{\color{red}{f_{Z \mid A}(z \mid a)}}}\, dz
> > && \text{[definition of conditional risk]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid {{\color{red}{A = a}}}\right]\mathclose{}}
> > && \text{[definition of conditional expectation]}
> > \end{aligned}$$

> **NOTE:**
>
> **Example 7 (Observed marginal risk by standardization)** Take $Z$ to be an indicator for age 50 or older. Among the WCGS men with $A = 1$ (Type A):
>
> Show R code
>
> ``` downlit
> wcgs_clean$age_ge50 <- as.numeric(wcgs_clean$age >= 50)
> wcgs_exposed <- wcgs_clean[wcgs_clean$dibpat == "Type A", ]
> pi1_z0 <- mean(wcgs_exposed$chd69_binary[wcgs_exposed$age_ge50 == 0])
> pi1_z1 <- mean(wcgs_exposed$chd69_binary[wcgs_exposed$age_ge50 == 1])
> p_z1_a1 <- mean(wcgs_exposed$age_ge50)
> ```
>
> the age-specific risks are $\pi(1, 0) = 0.089$ (under 50) and $\pi(1, 1) = 0.159$ (50 or older), and $\Pr(Z = 1 \mid A = 1) = 0.329$ of the Type A men are 50 or older. Then [Theorem 3](#thm-observed-marginal-risk) gives:
>
> $$\begin{aligned}
> \pi(1)
> &= {\mathbb{E}\mathopen{}\left[\pi(1, Z) \mid A = 1\right]\mathclose{}}
> && \text{[observed marginal risk theorem]}
> \\
> &= (1 - 0.329)(0.089)
> + (0.329)(0.159)
> && \text{[substitute stratum risks and weights]}
> \\
> &= 0.112
> && \text{[arithmetic]}
> \end{aligned}$$
>
> matching the direct estimate $\hat{\pi}(1) = 0.112$ from [Example 6](#exm-observed-marginal-risk-direct) (up to rounding).

> **NOTE:**
>
> The rest of this section previews causal-inference concepts — [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes), [consistency](../chapters/causal-inference.llms.md#def-consistency), [exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [positivity](../chapters/causal-inference.llms.md#def-positivity) — that are formally defined and developed fully in [the causal inference chapter](../chapters/causal-inference.llms.md).

In causal inference, [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^a$ represent the outcome each unit would have under exposure level $a$. Population-level causal [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) summarize these potential outcomes:

> **NOTE:**
>
> **Definition 5 (Potential mean (mean potential outcome))** The **potential mean** (or **mean potential outcome**) under treatment $A = a$ is the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^a$:
>
> $$\mu_a \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y^a\right]\mathclose{}}$$

> **NOTE:**
>
> *Remark 3* (Interpretation of the potential mean). The potential mean is what the average outcome would be if the entire population were assigned treatment $a$.

> **NOTE:**
>
> **Example 8 (Illustration: potential mean)** Suppose, hypothetically, that if every man in the WCGS cohort had exhibited Type A behavior pattern ($a = 1$), the fraction who would go on to develop CHD by 1969 were close to the fraction actually observed among the men who really did have that behavior pattern, $\hat{\pi}(1) = 0.112$ ([Example 6](#exm-observed-marginal-risk-direct)). Under that supposition, the [potential mean](#def-potential-mean) is $\mu_1 = {\mathbb{E}\mathopen{}\left[Y^1\right]\mathclose{}} = 0.112$.

For a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), the potential mean is a probability, which we give its own name:

> **NOTE:**
>
> **Definition 6 (Causal marginal risk (potential probability, potential marginal risk))** For a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y \in \{0, 1\}$, the potential mean ([Definition 5](#def-potential-mean)) is a probability, which we call the **causal marginal risk** (also: **potential probability**, **potential marginal risk**) under exposure level $a$:
>
> $$\pi_a \stackrel{\text{def}}{=}\Pr(Y^a = 1)$$

We use the term **causal marginal risk** throughout.

> **NOTE:**
>
> **Example 9 (Illustration: causal marginal risk)** Continuing [Example 8](#exm-potential-mean), under that same supposition the [causal marginal risk](#def-causal-marginal-risk) is $\pi_1 = \Pr(Y^1 = 1) = 0.112$ — the fraction who would develop CHD if every man in the cohort had Type A behavior pattern.

> **NOTE:**
>
> **Theorem 4 (Causal marginal risk equals potential mean)** The matching values in [Example 8](#exm-potential-mean) and [Example 9](#exm-causal-marginal-risk-illustration) are no coincidence: the causal marginal risk ([Definition 6](#def-causal-marginal-risk)) is a special case of the potential mean ([Definition 5](#def-potential-mean)):
>
> $$\pi_a = {\mathbb{E}\mathopen{}\left[Y^a\right]\mathclose{}}$$
>
> > **NOTE:**
> >
> > *Proof*. Since $Y^a$ is binary ($Y^a \in \{0, 1\}$):
> >
> > $$\begin{aligned}
> > {\mathbb{E}\mathopen{}\left[Y^a\right]\mathclose{}}
> > &= 1 \cdot \Pr(Y^a = 1) + 0 \cdot \Pr(Y^a = 0)
> > && \text{[expectation of a binary variable]}
> > \\
> > &= \Pr(Y^a = 1)
> > && \text{[arithmetic]}
> > \\
> > &= \pi_a
> > && \text{[definition of causal marginal risk]}
> > \end{aligned}$$

> **NOTE:**
>
> **Example 10 (Illustration: causal marginal risk equals potential mean)** With $\pi_1 = 0.112$ as in [Example 9](#exm-causal-marginal-risk-illustration), reading the [potential mean](#def-potential-mean) as an [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) gives the same value:
>
> $${\mathbb{E}\mathopen{}\left[Y^1\right]\mathclose{}} = 1 \cdot 0.112 + 0 \cdot 0.888
> = 0.112 = \pi_1.$$

Under causal identification assumptions (see [Consistency](../chapters/causal-inference.llms.md#def-consistency), [Conditional Exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [Positivity](../chapters/causal-inference.llms.md#def-positivity)), the causal marginal risk $\pi_a$ ([Definition 6](#def-causal-marginal-risk)) can be expressed in terms of observed data:

> **NOTE:**
>
> **Theorem 5 (Causal marginal risk under identification assumptions)** Under [Consistency](../chapters/causal-inference.llms.md#def-consistency), [Conditional Exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), and [Positivity](../chapters/causal-inference.llms.md#def-positivity):
>
> $$\pi_a = {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}$$
>
> where the [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is over the **marginal** distribution of $Z$ (not the conditional distribution $f_{Z \mid A}(z \mid a)$).
>
> > **NOTE:**
> >
> > *Proof*. $$\begin{aligned}
> > \pi_a
> > &= \Pr(Y^a = 1)
> > && \text{[definition of causal marginal risk]}
> > \\
> > &= \int \Pr(Y^a = 1 \mid Z=z)\, {{\color{red}{f_Z(z)}}}\, dz
> > && \text{[law of total probability]}
> > \\
> > &= \int \Pr(Y^a = 1 \mid A=a, Z=z)\, {{\color{red}{f_Z(z)}}}\, dz
> > && \text{[by conditional exchangeability]}
> > \\
> > &= \int \Pr(Y=1 \mid A=a, Z=z)\, {{\color{red}{f_Z(z)}}}\, dz
> > && \text{[by consistency]}
> > \\
> > &= \int {{\color{teal}{\pi(a, z)}}}\, {{\color{red}{f_Z(z)}}}\, dz
> > && \text{[definition of conditional risk]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}
> > && \text{[definition of expectation]}
> > \end{aligned}$$
> >
> > Conditional exchangeability licenses adding the conditioning on $A = a$; positivity ($\Pr(A = a \mid Z = z) > 0$ wherever $f_Z(z) > 0$) guarantees that conditional risk is defined in every stratum; and consistency replaces the [potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes) $Y^a$ with the observed $Y$.

> **NOTE:**
>
> **Example 11 (Causal marginal risk by standardization)** Continuing [Example 7](#exm-observed-marginal-risk) with the same age-specific risks $\pi(1, 0) = 0.089$ and $\pi(1, 1) = 0.159$, now weight by the age distribution of the **whole** WCGS population rather than just the Type A men:
>
> Show R code
>
> ``` downlit
> p_z1_pop <- mean(wcgs_clean$age_ge50)
> ```
>
> $\Pr(Z = 1) = 0.287$ of the whole population is 50 or older — a smaller share than among the Type A men ($\Pr(Z = 1 \mid A = 1) = 0.329$), since behavior pattern and age are associated in this cohort. Then [Theorem 5](#thm-causal-marginal-risk) gives:
>
> $$\begin{aligned}
> \pi_1
> &= {\mathbb{E}\mathopen{}\left[\pi(1, Z)\right]\mathclose{}}
> && \text{[causal marginal risk theorem]}
> \\
> &= (1 - 0.287)(0.089)
> + (0.287)(0.159)
> && \text{[substitute stratum risks and weights]}
> \\
> &= 0.109
> && \text{[arithmetic]}
> \end{aligned}$$
>
> This [causal marginal risk](#def-causal-marginal-risk) differs (slightly) from the [observed marginal risk](#def-observed-marginal-risk) $\hat{\pi}(1) = 0.112$ because the Type A men skew somewhat older than the WCGS population as a whole.

We can now place the observed and causal marginal risks side by side:

> **NOTE:**
>
> *Remark 4* (Observed vs. causal marginal risk). The two risks differ in what they define — one conditions on the **observed** exposure $A = a$, the other on a **[potential outcome](../chapters/causal-inference.llms.md#def-potential-outcomes)** $Y^a$ — and, once unpacked through ${{\color{teal}{\pi(a, z)}}} = \Pr(Y = 1 \mid A = a, Z = z)$, in the distribution of $Z$ they average over:
>
> $$\begin{aligned}
> \text{observed: } \quad \pi(a)
> &= \Pr(Y=1 \mid {{\color{red}{A=a}}})
> &&= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid {{\color{red}{A = a}}}\right]\mathclose{}}
> &&= \int {{\color{teal}{\pi(a, z)}}}\, {{\color{red}{f_{Z \mid A}(z \mid a)}}}\, dz
> \\
> \text{causal: } \quad \pi_a
> &= \Pr({{\color{red}{Y^a}}}=1)
> &&= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}
> &&= \int {{\color{teal}{\pi(a, z)}}}\, {{\color{red}{f_{Z}(z)}}}\, dz
> \end{aligned}$$
>
> The [observed marginal risk](#def-observed-marginal-risk) $\pi(a)$ ([Theorem 3](#thm-observed-marginal-risk)) weights ${{\color{teal}{\pi(a, z)}}}$ by the covariate distribution ${{\color{red}{f_{Z \mid A}(z \mid a)}}}$ **among those actually exposed to** $A = a$, so it inherits any association between $A$ and $Z$ (that is, any [confounding](../chapters/causal-inference.llms.md#def-confounding-obs)).
>
> The [causal marginal risk](#def-causal-marginal-risk) $\pi_a$ ([Theorem 5](#thm-causal-marginal-risk)) weights ${{\color{teal}{\pi(a, z)}}}$ by the **whole population’s** covariate distribution ${{\color{red}{f_{Z}(z)}}}$, which is the *same* for every exposure level $a$; that common weighting is what makes the causal contrast $\pi_1 - \pi_0$ an apples-to-apples comparison.
>
> When $A$ and $Z$ are associated, the two risks diverge; they coincide in the absence of such association.

> **NOTE:**
>
> **Corollary 3 (Observed and causal marginal risks coincide without confounding)** Assume [Consistency](../chapters/causal-inference.llms.md#def-consistency), [Conditional Exchangeability](../chapters/causal-inference.llms.md#def-exchangeability), [Positivity](../chapters/causal-inference.llms.md#def-positivity), and $Z \perp\!\!\!\perp A$. Then the observed and [causal marginal risks](#def-causal-marginal-risk) are equal:
>
> $$\pi(a) = \pi_a$$
>
> > **NOTE:**
> >
> > *Proof*. When $Z \perp\!\!\!\perp A$ the conditional and [marginal distributions](https://morrison-lab.github.io/pds/random-variables.html#def-marginal) of $Z$ coincide, ${{\color{red}{f_{Z \mid A}(z \mid a)}}} = {{\color{red}{f_Z(z)}}}$, so [Theorem 3](#thm-observed-marginal-risk) and [Theorem 5](#thm-causal-marginal-risk) give:
> >
> > $$\begin{aligned}
> > \pi(a)
> > &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid A = a\right]\mathclose{}}
> > && \text{[observed marginal risk theorem]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}
> > && \text{[no confounding]}
> > \\
> > &= \pi_a
> > && \text{[causal marginal risk theorem]}
> > \end{aligned}$$

Under complete randomization of $A$, the design delivers $Z \perp\!\!\!\perp A$ together with the other two identification assumptions as parallel consequences — conditional exchangeability (randomized $A$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the potential outcomes, hence also independent given $Z$) and positivity (every level has positive probability in each stratum) — so consistency and randomization alone suffice [\[6, Ch. 2–3\]](#ref-hernan2020causal). (Marginal independence $Z \perp\!\!\!\perp A$ on its own does not imply exchangeability; randomization is the stronger design assumption that yields all three.)

> **NOTE:**
>
> **Example 12 (Illustration: coincidence under randomization)** Take the same age-specific risks $\pi(1, 0) = 0.089$ and $\pi(1, 1) = 0.159$ of [Example 7](#exm-observed-marginal-risk), but now suppose $A$ had been randomized, so the exposed would carry the population’s age distribution instead of the actual, older-skewing one: $\Pr(Z = 1 \mid A = 1) = \Pr(Z = 1) = 0.287$. Then the [observed marginal risk](#def-observed-marginal-risk) would be
>
> $$\begin{aligned}
> \pi(1)
> &= {\mathbb{E}\mathopen{}\left[\pi(1, Z) \mid A = 1\right]\mathclose{}}
> && \text{[observed marginal risk theorem]}
> \\
> &= (1 - 0.287)(0.089)
> + (0.287)(0.159)
> && \text{[substitute randomized weights]}
> \\
> &= 0.109
> && \text{[arithmetic]}
> \end{aligned}$$
>
> equal to the [causal marginal risk](#def-causal-marginal-risk) $\pi_1 = 0.109$ of [Example 11](#exm-causal-marginal-risk), exactly as [Corollary 3](#cor-observed-equals-causal) predicts.

Two related procedures estimate these marginal risks from a fitted [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model):

> **NOTE:**
>
> **Definition 7 (G-computation (g-formula, standardization))** **G-computation** (also called the **g-formula** or **[standardization](https://morrison-lab.github.io/cie/competing-events.html#def-standardization)**) is a [procedure](https://morrison-lab.github.io/win/chapters/13-standardization-parametric-g-formula.html#def-g-formula-algorithm) for estimating the [causal marginal risk](#def-causal-marginal-risk) $\pi_a$ ([Definition 6](#def-causal-marginal-risk)) from observed data [\[7\]](#ref-robins1986new), see also [\[6, Ch. 13\]](#ref-hernan2020causal):
>
> 1.  Fit a regression model for $\hat\pi(a, z) = \widehat{\Pr}(Y = 1 \mid A = a, Z = z)$
> 2.  For each observation $i$, predict the risk under exposure level $a$, writing $\hat\pi_{a,i} \stackrel{\text{def}}{=}\hat\pi(a, z_i)$ for short
> 3.  Average these predicted risks over the observed covariate distribution:
>
> $$\hat\pi_a \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i}$$

The following example carries out this procedure on the WCGS data.

> **NOTE:**
>
> **Example 13 (Estimated causal marginal risks (WCGS))** Continuing with the same WCGS data and fitted model (`wcgs_clean` and `fit`) introduced in [Example 5](#exm-cond-rd-rr) — `dibpat` (behavior pattern) as the exposure and `chd69` (coronary heart disease by 1969) as the outcome, adjusted for `age`:
>
> The **[causal marginal risks](#def-causal-marginal-risk)** $\hat\pi_a = \frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i}$ standardize the fitted risks $\hat\pi_{a,i} = \hat\pi(a, z_i)$ over the full covariate distribution ([Definition 7](#def-g-computation)):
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
> ```
>
> $$\hat\pi_1 = 0.109, \quad
> \hat\pi_0 = 0.052$$

Under the identification assumptions of [Theorem 5](#thm-causal-marginal-risk), this procedure consistently estimates the causal marginal risk:

> **NOTE:**
>
> **Theorem 6 (Consistency of g-computation)** Suppose:
>
> - the data $(Y_i, A_i, Z_i)$, $i = 1, \dots, n$, are [i.i.d.](https://morrison-lab.github.io/pds/independence.html#def-iid) draws from the population;
> - the outcome regression is correctly specified, so the fitted coefficients are consistent, $\hat\beta \overset{p}{\to} \beta^*$ (standard [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) consistency for a correctly specified GLM; see Agresti [\[8\]](#ref-agresti2015foundations), Chapter 4);
> - the identification assumptions of [Theorem 5](#thm-causal-marginal-risk) hold;
> - the predictor vectors are uniformly bounded, $\|x_{a,i}\| \le B < \infty$ (as holds when covariates are bounded).
>
> Then the g-computation [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) ([Definition 7](#def-g-computation)) is consistent for the causal marginal risk $\pi_a$ ([Definition 6](#def-causal-marginal-risk)):
>
> $$\hat\pi_a \overset{p}{\to} \pi_a$$
>
> > **NOTE:**
> >
> > *Proof*. Split the estimator into the average of the **true** conditional risks plus an estimation-error term:
> >
> > $$\begin{aligned}
> > \hat\pi_a
> > &= \frac{1}{n}\sum_{i=1}^n\hat\pi(a, z_i)
> > && \text{[definition of the estimator]}
> > \\
> > &= \frac{1}{n}\sum_{i=1}^n{{\color{teal}{\pi(a, z_i)}}}
> > + \frac{1}{n}\sum_{i=1}^n\mathopen{}\left(\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right)\mathclose{}
> > && \text{[add and subtract the true risks]}
> > \end{aligned}$$
> >
> > The estimation-error term converges to zero in probability. By assumption, the fitted coefficients are consistent, $\hat\beta \overset{p}{\to} \beta^*$. Express the fitted and true [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) as the [logistic](../chapters/binary-outcome-associations.llms.md#def-expit) link of the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $\hat\pi(a, z_i) \stackrel{\text{def}}{=}{\operatorname{expit}\mathopen{}\left\{x_{a,i}'\hat\beta\right\}\mathclose{}}$ and ${{\color{teal}{\pi(a, z_i)}}} \stackrel{\text{def}}{=}{\operatorname{expit}\mathopen{}\left\{x_{a,i}'\beta^*\right\}\mathclose{}}$, and recall that $\operatorname{expit}$ is Lipschitz with constant $\tfrac{1}{4}$ (its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) ${\operatorname{expit}\mathopen{}\left\{u\right\}\mathclose{}}\,(1 - {\operatorname{expit}\mathopen{}\left\{u\right\}\mathclose{}})$ is at most $\tfrac{1}{4}$). Then
> >
> > $$\begin{aligned}
> > \mathopen{}\left|\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right|\mathclose{}
> > &= \mathopen{}\left|{\operatorname{expit}\mathopen{}\left\{x_{a,i}'\hat\beta\right\}\mathclose{}} - {\operatorname{expit}\mathopen{}\left\{x_{a,i}'\beta^*\right\}\mathclose{}}\right|\mathclose{}
> > && \text{[risk as logistic link of the linear predictor]}
> > \\
> > &\le \tfrac{1}{4}\mathopen{}\left|x_{a,i}'\hat\beta - x_{a,i}'\beta^*\right|\mathclose{}
> > && \text{[$\operatorname{expit}$ is $\tfrac{1}{4}$-Lipschitz, by the mean value theorem]}
> > \\
> > &= \tfrac{1}{4}\mathopen{}\left|x_{a,i}'(\hat\beta - \beta^*)\right|\mathclose{}
> > && \text{[factor out $x_{a,i}'$]}
> > \\
> > &\le \tfrac{1}{4}\,\|x_{a,i}\|\,\|\hat\beta - \beta^*\|
> > && \text{[Cauchy-Schwarz]}
> > \\
> > &\le \tfrac{B}{4}\,\|\hat\beta - \beta^*\|
> > && \text{[boundedness condition $\|x_{a,i}\| \le B$]}
> > \end{aligned}$$
> >
> > uniformly in $i$, giving
> >
> > $$\frac{1}{n}\sum_{i=1}^n\mathopen{}\left|\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right|\mathclose{}
> > \le \tfrac{B}{4}\,\|\hat\beta - \beta^*\| \overset{p}{\to} 0$$
> >
> > (a uniform bound that pointwise convergence of the individual terms, correlated through the shared $\hat\beta$, would not provide on its own). The remaining term averages the true risks over an i.i.d. sample $z_1, \dots, z_n$ from the [marginal distribution](https://morrison-lab.github.io/pds/random-variables.html#def-marginal) $f_Z$, so the weak law of large numbers gives
> >
> > $$\frac{1}{n}\sum_{i=1}^n{{\color{teal}{\pi(a, z_i)}}}
> > \overset{p}{\to} {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}.
> > \qquad \text{[weak law of large numbers]}$$
> >
> > Finally, [Theorem 5](#thm-causal-marginal-risk) identifies this [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) with the [causal marginal risk](#def-causal-marginal-risk):
> >
> > $${\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}} = \pi_a.
> > \qquad \text{[causal marginal risk identification]}$$
> >
> > Combining the three steps:
> >
> > $$\begin{aligned}
> > \hat\pi_a
> > &= \frac{1}{n}\sum_{i=1}^n{{\color{teal}{\pi(a, z_i)}}}
> > + \frac{1}{n}\sum_{i=1}^n\mathopen{}\left(\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right)\mathclose{}
> > && \text{[add-and-subtract decomposition]}
> > \\
> > &\overset{p}{\to} {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}} + 0
> > && \text{[Slutsky's theorem]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}}\right]\mathclose{}}
> > && \text{[additive identity]}
> > \\
> > &= \pi_a.
> > && \text{[causal marginal risk identification]}
> > \end{aligned}$$

The WCGS estimate $\hat\pi_1$ computed in [Example 13](#exm-wcgs-causal-marginal-risks) is a realization of the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) that [Theorem 6](#thm-g-computation-consistency) covers: as the sample grows, that estimate is guaranteed to converge to the causal marginal risk $\pi_1$.

> **NOTE:**
>
> **Definition 8 (Predictive margins)** A **predictive margin** is the fitted risk $\hat\pi(a, z)$ averaged over a chosen set of observations $S$ the term is due to [\[9\]](#ref-graubard1999predictive), [\[10\]](#ref-lane1982analysis) develop the underlying standardization-as-prediction framework:
>
> $$\widehat{\text{PM}}(a \mid S) \stackrel{\text{def}}{=}\frac{1}{|S|} \sum_{i \in S} \hat\pi_{a,i}$$
>
> using the shorthand $\hat\pi_{a,i} = \hat\pi(a, z_i)$ from [Definition 7](#def-g-computation), where $|S|$ is the number of observations in $S$. The choice of the averaging set $S$ determines which [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) the margin targets; the two standard choices each have their own name.

> **NOTE:**
>
> *Remark 5* (Where the term “predictive margins” is used). The term “predictive margins” is commonly used in social science and in Stata’s `margins` command.

> **NOTE:**
>
> **Definition 9 (Full-sample predictive margin)** The **full-sample predictive margin** averages the fitted risks over the **whole sample** $S = \{1, \dots, n\}$:
>
> $$\widehat{\text{PM}}(a) \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i} = \hat\pi_a$$

> **NOTE:**
>
> **Example 14 (Illustration: full-sample predictive margin)** In the WCGS example ([Example 13](#exm-wcgs-causal-marginal-risks)), the [g-computation](#def-g-computation) estimate $\hat\pi_1$ is simultaneously the full-sample predictive margin $\widehat{\text{PM}}(1)$: both are the same average $\frac{1}{n}\sum_{i=1}^n\hat\pi_{1,i}$ of the fitted Type A risks over the whole sample.

Because the [full-sample predictive margin](#def-full-sample-predictive-margin) is defined identically to the g-computation [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) ([Example 14](#exm-full-sample-pm)), it inherits the same consistency guarantee:

> **NOTE:**
>
> **Corollary 4 (Full-sample predictive margin estimates the causal marginal risk)** The [full-sample predictive margin](#def-full-sample-predictive-margin) is consistent for the causal marginal risk $\pi_a$ ([Definition 6](#def-causal-marginal-risk)):
>
> $$\widehat{\text{PM}}(a) = \hat\pi_a \overset{p}{\to} \pi_a$$
>
> > **NOTE:**
> >
> > *Proof*. The full-sample predictive margin $\frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i}$ is, term for term, the g-computation [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat\pi_a$ of [Definition 7](#def-g-computation), so its consistency for $\pi_a$ is exactly [Theorem 6](#thm-g-computation-consistency).

The WCGS [predictive margin](#def-predictive-margins) computed in [Example 14](#exm-full-sample-pm) is therefore consistent for the [causal marginal risk](#def-causal-marginal-risk) $\pi_1$ by [Corollary 4](#cor-full-sample-pm).

> **NOTE:**
>
> **Definition 10 (Exposed-subgroup predictive margin)** The **exposed-subgroup predictive margin** averages the fitted risks only over the observations actually exposed to $A = a$, $S = \{i : A_i = a\}$, and we give it its own symbol $\hat\pi_a(a)$:
>
> $$\hat\pi_a(a) \stackrel{\text{def}}{=}\frac{1}{n_a} \sum_{i : A_i = a} \hat\pi_{a,i}$$
>
> where $n_a$ is the number of observations with $A_i = a$. The subscript records the treatment level the risks are predicted under, and the argument records the subgroup averaged over; the full-sample margin $\hat\pi_a$ averages over everyone instead.

> **NOTE:**
>
> **Example 15 (Illustration: exposed-subgroup predictive margin)** Continuing [Example 7](#exm-observed-marginal-risk), where the exposed ($A = 1$) have $\Pr(Z = 1 \mid A = 1) = 0.329$ and age-specific risks $\pi(1, 0) = 0.089$ and $\pi(1, 1) = 0.159$, averaging the fitted risks over the exposed subgroup gives
>
> $$\hat\pi_1(1) = (1 - 0.329)(0.089)
> + (0.329)(0.159)
> = 0.112,$$
>
> which coincides with the [observed marginal risk](#def-observed-marginal-risk) $\pi(1) = 0.112$ ([Example 7](#exm-observed-marginal-risk)), not the [causal marginal risk](#def-causal-marginal-risk) $\pi_1 = 0.109$ ([Example 11](#exm-causal-marginal-risk)); [Theorem 7](#thm-subgroup-pm) shows this agreement is no coincidence.

> **NOTE:**
>
> **Theorem 7 (Exposed-subgroup predictive margin estimates the observed marginal risk)** With the data $(Y_i, A_i, Z_i)$, $i = 1, \dots, n$, drawn [i.i.d.](https://morrison-lab.github.io/pds/independence.html#def-iid) from the population, under correct model specification, and with the predictor vectors uniformly bounded ($\|x_{a,i}\| \le B < \infty$, as in [Theorem 6](#thm-g-computation-consistency)), the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) is consistent for the observed marginal risk $\pi(a)$ ([Definition 4](#def-observed-marginal-risk)):
>
> $$\hat\pi_a(a) \overset{p}{\to} \pi(a)$$
>
> > **NOTE:**
> >
> > *Proof*. Split the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) into the average of the **true** conditional risks over the exposed subgroup plus an estimation-error term:
> >
> > $$\begin{aligned}
> > \hat\pi_a(a)
> > &= \frac{1}{n_a} \sum_{i : A_i = a} \hat\pi(a, z_i)
> > && \text{[definition of the estimator]}
> > \\
> > &= \frac{1}{n_a} \sum_{i : A_i = a} {{\color{teal}{\pi(a, z_i)}}}
> > + \frac{1}{n_a} \sum_{i : A_i = a} \mathopen{}\left(\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right)\mathclose{}
> > && \text{[add and subtract the true risks]}
> > \end{aligned}$$
> >
> > The estimation-error term converges to zero in probability by the same bounded-predictor Lipschitz bound as in [Theorem 6](#thm-g-computation-consistency): $\frac{1}{n_a}\sum_{i : A_i = a}\mathopen{}\left|\hat\pi(a, z_i) - {{\color{teal}{\pi(a, z_i)}}}\right|\mathclose{}
> > \le \tfrac{B}{4}\,\|\hat\beta - \beta^*\| \overset{p}{\to} 0$. The observations with $A_i = a$ are an i.i.d. sample from the conditional distribution $f_{Z \mid A}(z \mid a)$, so the weak law of large numbers gives
> >
> > $$\frac{1}{n_a} \sum_{i : A_i = a} {{\color{teal}{\pi(a, z_i)}}}
> > \overset{p}{\to} {\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid A = a\right]\mathclose{}}.
> > \qquad \text{[weak law of large numbers]}$$
> >
> > Finally, [Theorem 3](#thm-observed-marginal-risk) identifies this [conditional expectation](https://morrison-lab.github.io/pds/expectation.html#def-cond-expectation) with the [observed marginal risk](#def-observed-marginal-risk):
> >
> > $${\mathbb{E}\mathopen{}\left[{{\color{teal}{\pi(a, Z)}}} \mid A = a\right]\mathclose{}} = \pi(a).
> > \qquad \text{[observed marginal risk theorem]}$$
> >
> > Combining the three steps, $\hat\pi_a(a) \overset{p}{\to} \pi(a)$.

The WCGS exposed-subgroup predictive margin from [Example 15](#exm-subgroup-pm) is therefore consistent for the observed marginal risk $\pi(1)$ by [Theorem 7](#thm-subgroup-pm).

> **NOTE:**
>
> **Lemma 1 (Exposed-subgroup predictive margin reproduces the observed proportion)** If the fitted model includes the exposure $A$ as a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var), the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) equals the observed event proportion in that subgroup **exactly**, in any finite sample:
>
> $$\hat\pi_a(a) = \bar Y_a
> \stackrel{\text{def}}{=}\frac{1}{n_a} \sum_{i : A_i = a} Y_i$$
>
> > **NOTE:**
> >
> > *Proof*. Let $\hat{\mu}_i \stackrel{\text{def}}{=}{\hat{\pi}\mathopen{}\left(A_i, z_i\right)\mathclose{}}$ be the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$. The maximum-likelihood [score equations](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) for a logistic GLM set $\sum_{i=1}^{n} x_{ij} (Y_i - \hat{\mu}_i) = 0$ for the [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) $x_{\cdot j}$ that holds each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). Because $A$ enters as a categorical covariate, the indicator column for level $a$ contributes the score equation
> >
> > $$\sum_{i : A_i = a} (Y_i - \hat{\mu}_i) = 0,
> > \quad\text{i.e.}\quad
> > \sum_{i : A_i = a} \hat{\mu}_i = \sum_{i : A_i = a} Y_i.
> > \tag{4}$$
> >
> > (For the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level), which has no indicator column of its own, the same identity follows by subtracting the non-reference indicator score equations from the intercept score equation $\sum_{i=1}^{n} (Y_i - \hat{\mu}_i) = 0$.)
> >
> > For an observation with $A_i = a$ we have $\hat{\mu}_i = {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}$, so dividing by $n_a$ gives $\hat{\pi}_a(a) = \frac{1}{n_a}\sum_{i : A_i = a} {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
> > = \frac{1}{n_a}\sum_{i : A_i = a} Y_i = \bar{Y}_a$.

The following example applies these [predictive margins](#def-predictive-margins) to the same WCGS data.

> **NOTE:**
>
> **Example 16 (Estimated observed marginal risks (WCGS))** Continuing the WCGS example ([Example 13](#exm-wcgs-causal-marginal-risks)), the **[observed marginal risks](#def-observed-marginal-risk)** $\pi(a) = \Pr(Y=1 \mid A=a)$ can be estimated in two equivalent ways.
>
> Directly, as the [sample proportion](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) of events within each exposure group:
>
> Show R code
>
> ``` downlit
> pi1_obs <- mean(wcgs_clean$chd69_binary[wcgs_clean$dibpat == "Type A"])
> pi0_obs <- mean(wcgs_clean$chd69_binary[wcgs_clean$dibpat == "Type B"])
> ```
>
> $$\hat\pi(1) = 0.112, \quad
> \hat\pi(0) = 0.05$$
>
> Or via **predictive margins** ([Definition 8](#def-predictive-margins)): average the model’s fitted risks over the **subgroup** actually exposed to $A = a$, keeping each man’s own covariates and observed exposure:
>
> Show R code
>
> ``` downlit
> fitted_risk <- predict(fit, type = "response")
> pi1_obs_pm <- mean(fitted_risk[wcgs_clean$dibpat == "Type A"])
> pi0_obs_pm <- mean(fitted_risk[wcgs_clean$dibpat == "Type B"])
> ```
>
> $$\hat\pi_1(1) = 0.112, \quad
> \hat\pi_0(0) = 0.05$$
>
> The two estimates agree exactly (to displayed precision), as [Lemma 1](#lem-subgroup-pm-proportion) guarantees: because the model includes `dibpat` as a covariate, the [exposed-subgroup predictive margin](#def-subgroup-predictive-margin) reproduces the raw event proportion in each `dibpat` group.
>
> Note that $\hat\pi(1) \neq \hat\pi_1$ and $\hat\pi(0) \neq \hat\pi_0$ ([Example 13](#exm-wcgs-causal-marginal-risks)): because age is associated with behavioral pattern (Type A and Type B men have different age distributions), the observed marginal and causal marginal risks differ. Standardization via [g-computation](#def-g-computation) adjusts for this difference.

Contrasting marginal risks across exposure levels gives the corresponding marginal risk differences:

> **NOTE:**
>
> **Definition 11 (Observed marginal risk difference (OMRD))** The **observed marginal risk difference** (**OMRD**) is:
>
> $$\text{OMRD} \stackrel{\text{def}}{=}\pi(1) - \pi(0)$$

> **NOTE:**
>
> **Example 17 (Estimated observed marginal risk difference)** Continuing from [Example 16](#exm-wcgs-observed-marginal-risks), the [observed marginal risk difference](#def-observed-marginal-rd) estimate is:
>
> Show R code
>
> ``` downlit
> rd_obs <- pi1_obs - pi0_obs
> ```
>
> $$\begin{aligned}
> \widehat{\text{OMRD}}
> &= \hat\pi(1) - \hat\pi(0)
> && \text{[definition of OMRD]}
> \\
> &= 0.112 - 0.05
> && \text{[substitute estimates]}
> \\
> &= 0.062
> && \text{[arithmetic, computed from full-precision } \hat\pi(1) - \hat\pi(0) \text{]}
> \end{aligned}$$

> **NOTE:**
>
> **Definition 12 (Causal marginal risk difference (CMRD))** The **causal marginal risk difference** (**CMRD**) is:
>
> $$\text{CMRD} \stackrel{\text{def}}{=}\pi_1 - \pi_0$$

> **NOTE:**
>
> **Example 18 (Estimated causal marginal risk difference)** Continuing from [Example 13](#exm-wcgs-causal-marginal-risks), the [causal marginal risk difference](#def-causal-marginal-rd) estimate is:
>
> Show R code
>
> ``` downlit
> rd_hat <- pi1_hat - pi0_hat
> ```
>
> $$\begin{aligned}
> \widehat{\text{CMRD}}
> &= \hat\pi_1 - \hat\pi_0
> && \text{[definition of CMRD]}
> \\
> &= 0.109 - 0.052
> && \text{[substitute estimates]}
> \\
> &= 0.056
> && \text{[arithmetic, computed from full-precision } \hat\pi_1 - \hat\pi_0 \text{]}
> \end{aligned}$$

#### Standard errors and confidence intervals

To quantify uncertainty for [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) or [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) estimates derived from [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) (e.g., to calculate SEs, CIs, and [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value)), you will need to use the bootstrap, the multivariate delta method, or some other special technique.

The **bootstrap** is generally the most straightforward approach and does not require deriving complex formulas.

### 2.1.2 Bootstrap inference

Adapted from [\[11, Sec. 3.6\]](#ref-vittinghoff2e), p. 62, [\[12, Sec. 7.11\]](#ref-hastie2009esl2e), and [\[13, Ch. 5\]](#ref-james2021islr2e), Section 5.2.

The bootstrap is a resampling method that allows us to estimate the sampling distribution of a statistic without making strong parametric assumptions. The method was introduced by Efron [\[14\]](#ref-efron1979bootstrap); Efron and Tibshirani [\[15\]](#ref-efron1993introduction) give a book-length treatment. For an introduction to the bootstrap, see [Bootstrap Confidence Intervals](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-ci).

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
> **Example 19 (Example: CHD risk and behavioral pattern)** We’ll use the Western Collaborative Group Study (WCGS) data to illustrate computing marginal risk differences from a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression).
>
> The research question is: what is the marginal effect of Type A behavioral pattern on CHD risk, adjusting for age?
>
> ##### Fit the model
>
> We reuse `wcgs_clean` and `fit` from [Example 13](#exm-wcgs-causal-marginal-risks):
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
> We define helper functions for [g-computation](#def-g-computation) — these helper functions are reused in the bootstrap loop of [Section 2.1.2.0.3](#sec-wcgs-rd-bootstrap-ci) — and extract the point estimate already computed in [Example 18](#exm-causal-marginal-rd) for the contrast comparing Type A to Type B behavioral patterns:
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
> # rd_hat is defined in _sec-marginal-risk-differences.qmd (chunk wcgs-causal-marginal-rd);
> # alias it here so both computation paths stay in sync
> marginal_rd_est <- rd_hat
> ```
>
> ##### Bootstrap confidence interval
>
> Now we use the bootstrap to estimate the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) and construct a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). In the non-parametric bootstrap, each iteration applies both the model-fitting step and the covariate standardization to the same bootstrap resample. This joint refit-and-restandardize approach mirrors the original world in the bootstrap world and is standard practice for this type of [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) [\[15, Ch. 6\]](#ref-efron1993introduction). (An alternative would hold the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) at the observed values, but is less common for [g-computation](#def-g-computation) estimators.)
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
> > Table 1: [Causal marginal risk difference](#def-causal-marginal-rd) (CMRD) for Type A vs Type B behavioral pattern (adjusted for age) via g-computation, with [bootstrap standard error](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-se) and 95% confidence interval
>
> ##### Visualize the bootstrap distribution
>
> We can visualize the [bootstrap distribution](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-distribution) to assess the sampling distribution of our estimate:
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
> > [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-5-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-5-1.png "Figure 1: Bootstrap distribution of the marginal risk difference (Type A vs Type B behavioral pattern, adjusted for age). Red dashed line: point estimate. Green dotted lines: 95% CI bounds.")
> >
> > Figure 1: Bootstrap distribution of the marginal risk difference (Type A vs Type B behavioral pattern, adjusted for age). Red dashed line: point estimate. Green dotted lines: 95% CI bounds.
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
> **Definition 14 (Observed marginal risk ratio (OMRR))** The **observed marginal risk ratio** (**OMRR**) is:
>
> $$\text{OMRR} \stackrel{\text{def}}{=}\frac{\pi(1)}{\pi(0)}$$

> **NOTE:**
>
> **Example 20 (Estimated observed marginal risk ratio)** Continuing from [Example 16](#exm-wcgs-observed-marginal-risks), the [observed marginal risk ratio](#def-observed-marginal-rr) estimate is:
>
> Show R code
>
> ``` downlit
> rr_obs <- pi1_obs / pi0_obs
> ```
>
> $$\begin{aligned}
> \widehat{\text{OMRR}}
> &= \frac{\hat\pi(1)}{\hat\pi(0)}
> && \text{[definition of OMRR]}
> \\
> &= \frac{0.112}{0.05}
> && \text{[substitute estimates]}
> \\
> &= 2.22
> && \text{[arithmetic, computed from full-precision } \hat\pi(1) / \hat\pi(0) \text{]}
> \end{aligned}$$

> **NOTE:**
>
> **Definition 15 (Causal marginal risk ratio (CMRR))** The **causal marginal risk ratio** (**CMRR**) is:
>
> $$\text{CMRR} \stackrel{\text{def}}{=}\frac{\pi_1}{\pi_0}$$

> **NOTE:**
>
> **Example 21 (Estimated causal marginal risk ratio)** Continuing from [Example 13](#exm-wcgs-causal-marginal-risks), the [causal marginal risk ratio](#def-causal-marginal-rr) estimate is:
>
> Show R code
>
> ``` downlit
> rr_hat <- pi1_hat / pi0_hat
> ```
>
> $$\begin{aligned}
> \widehat{\text{CMRR}}
> &= \frac{\hat\pi_1}{\hat\pi_0}
> && \text{[definition of CMRR]}
> \\
> &= \frac{0.109}{0.052}
> && \text{[substitute estimates]}
> \\
> &= 2.07
> && \text{[arithmetic, computed from full-precision } \hat\pi_1 / \hat\pi_0 \text{]}
> \end{aligned}$$

The point estimates in [Example 20](#exm-observed-marginal-rr) and [Example 21](#exm-causal-marginal-rr) use the same fitted model as [Example 18](#exm-causal-marginal-rd). To quantify their uncertainty, we bootstrap the marginal risk ratio, modifying the statistic function to compute ratios instead of differences:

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
> **Definition 16 (Collapsibility)** An [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\theta$ is **collapsible** with respect to a covariate $Z$ if the population-level estimand equals the marginal-distribution-weighted average of stratum-specific estimands:
>
> $$\theta \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}.
> \tag{5}$$

> **NOTE:**
>
> **Definition 17 (Collapsibility bias)** In the setting of [Definition 16](#def-collapsibility), **collapsibility bias** is the discrepancy that arises when $\theta \neq {\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}$.

By LOTUS (the [Law of the Unconscious Statistician](https://morrison-lab.github.io/pds/expectation.html#thm-lotus)), [Equation 5](#eq-def-collapsibility) expands into a weighted sum or integral over $Z$’s distribution, depending on whether $Z$ is discrete or continuous:

$${\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}} =
\begin{cases}
\sum_{z \in \mathcal{R}(Z)} \theta(z)\, \mathbb{P}(Z=z), & Z \text{ discrete},
\\
\int_{z \in \mathcal{R}(Z)} \theta(z)\, f_Z(z)\, dz, & Z \text{ continuous}.
\end{cases}
\tag{6}$$

> **NOTE:**
>
> **Theorem 8 (Which estimands are collapsible?)** For **causal** [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) ([Definition 6](#def-causal-marginal-risk)), and under the identification assumptions of [Theorem 5](#thm-causal-marginal-risk), the collapsibility criterion ([Definition 16](#def-collapsibility)) is evaluated with respect to the **marginal** distribution $f_Z(z)$. Additive (difference) measures are [collapsible](#def-collapsibility); ratio and [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) measures are not collapsible in general.
>
> For **observational** estimands ([Definition 4](#def-observed-marginal-risk)), the marginal measure uses the conditional distribution $f_{Z \mid A}(z \mid a)$ as weights rather than the marginal $f_Z(z)$. Collapsibility with respect to $f_Z$ therefore holds in particular when $Z \perp\!\!\!\perp A$ (no [confounding](../chapters/causal-inference.llms.md#def-confounding-obs)).
>
> > **NOTE:**
> >
> > *Proof*. Additive measures are collapsible by linearity of [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation), applying the causal-marginal-risk identity ([Theorem 5](#thm-causal-marginal-risk)) to each potential probability:
> >
> > $$\begin{aligned}
> > \pi_1 - \pi_0
> > &= {\mathbb{E}\mathopen{}\left[\pi(1,Z)\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\pi(0,Z)\right]\mathclose{}}
> > && \text{[causal marginal risk theorem]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[\pi(1,Z) - \pi(0,Z)\right]\mathclose{}}.
> > && \text{[linearity of expectation]}
> > \end{aligned}$$
> >
> > Ratio and log-odds measures are not collapsible in general: [Example 22](#exm-collapsibility) gives a counterexample in which the marginal risk ratio and [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) differ from the marginal-distribution-weighted average of their stratum-specific values, and [Equation 8](#eq-rr-not-collapsible) derives the discrepancy algebraically for the risk-ratio case.
> >
> > For the **observational** case, when $Z \perp\!\!\!\perp A$ the conditional weights coincide with the marginal ones, $f_{Z \mid A}(z \mid a) = f_Z(z)$, so by [Theorem 3](#thm-observed-marginal-risk):
> >
> > $$\begin{aligned}
> > \pi(a)
> > &= {\mathbb{E}\mathopen{}\left[\pi(a,Z) \mid A = a\right]\mathclose{}}
> > && \text{[observed marginal risk theorem: law of total expectation, given $A = a$]}
> > \\
> > &= {\mathbb{E}\mathopen{}\left[\pi(a,Z)\right]\mathclose{}},
> > && \text{[$Z \perp\!\!\!\perp A$: conditioning on $A = a$ does not change $Z$'s distribution]}
> > \end{aligned}$$
> >
> > establishing that $\pi(a)$ equals the $f_Z$-weighted stratum average, which is collapsibility with respect to $f_Z$, requiring only $Z \perp\!\!\!\perp A$, not the full identification assumptions.

> **NOTE:**
>
> **Example 22 (Collapsibility: numerical illustration)**  
>
> Continuing the WCGS example with `dibpat` as the exposure, `chd69` as the outcome, and age 50 or older as $Z$ ([Example 7](#exm-observed-marginal-risk)): the causal marginal risk ([Definition 6](#def-causal-marginal-risk)) standardizes **both** exposure groups’ stratum-specific risks to the same population age distribution $f_Z(z)$ ([Remark 4](#rem-observed-vs-causal-marginal-risk)), so this standardization is exactly the common weighting [Definition 16](#def-collapsibility) requires – no simplifying assumptions needed:
>
> Show R code
>
> ``` downlit
> wcgs_nonexposed <- wcgs_clean[wcgs_clean$dibpat == "Type B", ]
> pi0_z0 <- mean(wcgs_nonexposed$chd69_binary[wcgs_nonexposed$age_ge50 == 0])
> pi0_z1 <- mean(wcgs_nonexposed$chd69_binary[wcgs_nonexposed$age_ge50 == 1])
>
> strata <- tibble::tibble(
>   stratum = c("Z = 0 (under 50)", "Z = 1 (50 or older)"),
>   weight  = c(1 - p_z1_pop, p_z1_pop),
>   pi_0    = c(pi0_z0, pi0_z1),
>   pi_1    = c(pi1_z0, pi1_z1)
> ) |>
>   dplyr::mutate(
>     RD = pi_1 - pi_0,
>     RR = pi_1 / pi_0,
>     OR = (pi_1 / (1 - pi_1)) / (pi_0 / (1 - pi_0))
>   )
>
> pi1_marg <- sum(strata$weight * strata$pi_1)
> pi0_marg <- sum(strata$weight * strata$pi_0)
>
> tibble::tibble(
>   Measure = c("Risk difference", "Risk ratio", "Odds ratio"),
>   Marginal = c(
>     pi1_marg - pi0_marg,
>     pi1_marg / pi0_marg,
>     (pi1_marg / (1 - pi1_marg)) / (pi0_marg / (1 - pi0_marg))
>   ),
>   `Weighted avg. conditional` = c(
>     sum(strata$weight * strata$RD),
>     sum(strata$weight * strata$RR),
>     sum(strata$weight * strata$OR)
>   ),
>   `Marginal = weighted avg. conditional?` = c("Yes", "No", "No")
> ) |>
>   knitr::kable(digits = 4)
> ```
>
> | Measure | Marginal | Weighted avg. conditional | Marginal = weighted avg. conditional? |
> |:---|---:|---:|:---|
> | Risk difference | 0.0572 | 0.0572 | Yes |
> | Risk ratio | 2.1028 | 2.1034 | No |
> | Odds ratio | 2.2378 | 2.2401 | No |
>
> The marginal risk difference equals the weighted average of the [conditional risk differences](#def-cond-rd) exactly, as [Theorem 8](#thm-collapsibility) guarantees. The marginal risk ratio and marginal odds ratio both differ from the weighted average of their conditional counterparts – though the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR)’s discrepancy only shows up in the fourth decimal place here, because the [conditional risk ratios](#def-cond-rrr) happen to be nearly homogeneous across the two age strata ($2.105$ vs. $2.100$).
>
> Non-collapsibility is distinct from [effect-measure modification](../chapters/causal-inference.llms.md#def-effect-measure-modification). The [conditional odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) vary more across strata ($2.213$ vs. $2.308$), and for the risk ratio, that near-homogeneity is exactly what keeps its discrepancy small here: if the conditional risk ratio were instead **constant** across strata, the marginal risk ratio would reproduce it exactly, just like the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD). The odds ratio’s discrepancy is different in kind: even if the conditional odds ratio were held *constant* across strata, the marginal odds ratio would generally still differ from it (and lie closer to the null) [\[6, Ch. 4\]](#ref-hernan2020causal), [\[16\]](#ref-greenland1999confounding), [\[17\]](#ref-greenland1986identifiability), whereas a constant conditional risk difference or risk ratio always reproduces the corresponding marginal measure exactly.

#### Important considerations when computing marginal effects

1.  **Target population**: The marginal effect is specific to the covariate distribution in your sample. If your sample is not representative of your target population, you may want to use standardization or weighting.

2.  **Collapsibility** (see [Definition 16](#def-collapsibility)): [Equation 7](#eq-rd-collapsible) and [Equation 8](#eq-rr-not-collapsible) re-derive [Theorem 8](#thm-collapsibility) concretely for the risk-difference and risk-ratio/odds-ratio cases. [Risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) are **[collapsible](#def-collapsibility)**: the causal marginal RD ($\pi_1 - \pi_0$) equals the average of stratum-specific causal RDs ($\pi(1,z) - \pi(0,z)$) weighted by the [marginal distribution](https://morrison-lab.github.io/pds/random-variables.html#def-marginal) $f_Z$,

    $$\begin{aligned}
    \pi_1 - \pi_0
    &= {\mathbb{E}\mathopen{}\left[\pi(1, Z)\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\pi(0, Z)\right]\mathclose{}}
    && \text{[causal marginal risk theorem]}
    \\
    &= {\mathbb{E}\mathopen{}\left[\pi(1, Z) - \pi(0, Z)\right]\mathclose{}}
    && \text{[linearity of expectation]}
    \\
    &= {\mathbb{E}\mathopen{}\left[\text{RD}(Z)\right]\mathclose{}},
    && \text{[definition of conditional risk difference]}
    \end{aligned}
    \tag{7}$$

    so there is no collapsibility bias from averaging over a covariate $Z$. [Risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) are **not** collapsible in general: when the conditional RR varies across strata, the marginal RR does not equal the marginal-distribution-weighted average of conditional RRs, ${\mathbb{E}\mathopen{}\left[\text{RR}(Z)\right]\mathclose{}}$, because a ratio of [expectations](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is not the same as an expectation of ratios:

    $$\begin{aligned}
    \frac{\pi_1}{\pi_0}
    &= \frac{{\mathbb{E}\mathopen{}\left[\pi(1, Z)\right]\mathclose{}}}{{\mathbb{E}\mathopen{}\left[\pi(0, Z)\right]\mathclose{}}}
    && \text{[causal marginal risk theorem]}
    \\
    &\neq {\mathbb{E}\mathopen{}\left[\frac{\pi(1, Z)}{\pi(0, Z)}\right]\mathclose{}}
    && \text{[ratio of expectations, not expectation of ratios]}
    \\
    &= {\mathbb{E}\mathopen{}\left[\text{RR}(Z)\right]\mathclose{}}.
    && \text{[definition of conditional risk ratio]}
    \end{aligned}
    \tag{8}$$

    Unlike the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), though, this discrepancy is entirely a consequence of the conditional RR *varying* across strata: when the [conditional risk ratio](#def-cond-rrr) is instead **constant**, $\text{RR}(z) = r$ for every $z$, the marginal RR reproduces it exactly:

    $$\begin{aligned}
    \pi_1
    &= {\mathbb{E}\mathopen{}\left[\pi(1, Z)\right]\mathclose{}}
    && \text{[causal marginal risk theorem]}
    \\
    &= {\mathbb{E}\mathopen{}\left[\text{RR}(Z) \cdot \pi(0, Z)\right]\mathclose{}}
    && \text{[definition of conditional risk ratio]}
    \\
    &= {\mathbb{E}\mathopen{}\left[r \cdot \pi(0, Z)\right]\mathclose{}}
    && \text{[constant conditional risk ratio]}
    \\
    &= r \cdot {\mathbb{E}\mathopen{}\left[\pi(0, Z)\right]\mathclose{}}
    && \text{[linearity of expectation]}
    \\
    &= r \cdot \pi_0
    && \text{[causal marginal risk theorem]}
    \end{aligned}$$

    so $\pi_1 / \pi_0 = r$: like the risk difference, the risk ratio is collapsible under a homogeneous conditional effect.

    Odds ratios are non-collapsible in a **stronger** sense than risk ratios: even when the conditional OR is the same in every stratum, the marginal OR is generally different from it (closer to the null) [\[6, Ch. 4\]](#ref-hernan2020causal), [\[16\]](#ref-greenland1999confounding), [\[17\]](#ref-greenland1986identifiability), whereas a constant conditional RD or RR always reproduces the corresponding marginal RD or RR exactly (the marginal RD is the average ${\mathbb{E}\mathopen{}\left[\text{RD}(Z)\right]\mathclose{}}$ of the stratum-specific RDs by [Theorem 8](#thm-collapsibility), and the average of a constant is that constant).

3.  **Bootstrap sample size**: A [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) needs more bootstrap resamples than a [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE), because it depends on the tails of the [bootstrap distribution](https://morrison-lab.github.io/sds/bootstrap.html#def-bootstrap-distribution) rather than just its spread [\[15, Ch. 6\]](#ref-efron1993introduction), [\[18, Ch. 2\]](#ref-davison1997bootstrap). As a conservative rule of thumb, use at least 1000 iterations for standard errors and at least 2000 for confidence intervals. More iterations give more stable estimates but take longer to compute.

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
> **Theorem 9 (In a logistic model, the risk ratio depends on the reference risk)** Let $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), let $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be the reference pattern, and let $\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})$ be the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) that compares them. Then the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is:
>
> $$\text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = \frac{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}{1 - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) + \text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> \tag{9}$$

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
> \tag{10}$$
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
> \tag{11}$$

> **NOTE:**
>
> **Example 23 (One odds ratio, many risk ratios)** Suppose that an exposure has an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of 3 at every age. In [Figure 2](#fig-logistic-rr-reference-risk), its [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 2.94 where the reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is 1%, 2.5 where it is 10%, and 1.5 where it is 50%.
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
> > [![Four curves of the risk ratio against the reference risk, from 0 to 1, for odds ratios 0.5, 1.5, 3, and 5. Each curve starts at its odds ratio when the reference risk is 0 and moves steadily to a risk ratio of 1 when the reference risk is 1.](odds-ratio-alternatives_files/figure-html/unnamed-chunk-7-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-7-1.png "Figure 2: Risk ratio by the risk at the reference pattern, one curve for each odds ratio. Each curve starts at the odds ratio and ends at 1.")
> >
> > Figure 2: [Risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) by the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at the reference pattern, one curve for each [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR). Each curve starts at the odds ratio and ends at 1.

> **NOTE:**
>
> *Remark 6* (No single coefficient of a logistic model is the log risk ratio). In a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with one exposure coded 0 or 1, ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ is the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), and the reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is ${\operatorname{expit}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$. By [Theorem 9](#thm-logistic-rr-reference-risk), the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) needs both $\beta_0$ and $\beta_1$. With more [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), it needs all of their values too. So two groups that share an odds ratio have different risk ratios if their reference risks differ, unless the odds ratio is 1.

> **NOTE:**
>
> *Remark 7* (The link chooses which ratio stays constant). In a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression), the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the same at every reference [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), and the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) changes. A model with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) reverses the two: the risk ratio ${\operatorname{exp}\mathopen{}\left\{\beta_1\right\}\mathclose{}}$ is the same at every reference risk, and the odds ratio changes. Neither assumption follows from the definitions, so compare the fit of both models to the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

## 2.3 Other link functions for Bernoulli outcomes

### 2.3.1 Estimating risk ratios with a log link

Alternatively, if you want to estimate [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) more directly from the model, you can sometimes change the [link function](../chapters/Intro-to-GLMs.llms.md#sec-why-link) from ${\operatorname{logit}\mathopen{}\left\{\right\}\mathclose{}}$ to ${\operatorname{log}\mathopen{}\left\{\right\}\mathclose{}}$; then you can obtain risk ratios by exponentiating coefficients [^1], just like we did for [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) with the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) link:

Show R code

``` downlit
data(anthers, package = "dobson")
anthers_sum <- aggregate(
  anthers[c("n", "y")],
  by = anthers[c("storage")], FUN = sum
)

anthers_glm_log <- glm(
  formula = cbind(y, n - y) ~ storage,
  data = anthers_sum,
  family = binomial(link = "log")
)

anthers_glm_log |>
  parameters() |>
  print_md()
```

| Parameter   | Log-Risk |  SE  |     95% CI     |   z   |    p    |
|:------------|:--------:|:----:|:--------------:|:-----:|:-------:|
| (Intercept) |  -0.80   | 0.12 | (-1.04, -0.58) | -6.81 | \< .001 |
| storage     |   0.17   | 0.07 |  (0.02, 0.31)  | 2.31  |  0.021  |

Now ${\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}}$ gives us risk ratios instead of odds ratios:

Show R code

``` downlit
anthers_glm_log |>
  parameters(exponentiate = TRUE) |>
  print_md()
```

| Parameter   | Risk Ratio |  SE  |    95% CI    |   z   |    p    |
|:------------|:----------:|:----:|:------------:|:-----:|:-------:|
| (Intercept) |    0.45    | 0.05 | (0.35, 0.56) | -6.81 | \< .001 |
| storage     |    1.18    | 0.09 | (1.03, 1.36) | 2.31  |  0.021  |

Let’s compare this model with a logistic model:

Show R code

``` downlit
anthers_glm_logit <- glm(
  formula = cbind(y, n - y) ~ storage,
  data = anthers_sum,
  family = binomial(link = "logit")
)

anthers_glm_logit |>
  parameters(exponentiate = TRUE) |>
  print_md()
```

| Parameter   | Odds Ratio |  SE  |    95% CI    |   z   |   p   |
|:------------|:----------:|:----:|:------------:|:-----:|:-----:|
| (Intercept) |    0.76    | 0.20 | (0.45, 1.27) | -1.05 | 0.296 |
| storage     |    1.49    | 0.26 | (1.06, 2.10) | 2.29  | 0.022 |

We can compare the two link functions by plotting their fitted germination probabilities across the range of the storage covariate, alongside the observed proportions:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(tidyr)
>
> anthers_fitted_grid <-
>   data.frame(
>     storage = seq(
>       min(anthers_sum$storage),
>       max(anthers_sum$storage),
>       length.out = 100
>     )
>   ) |>
>   mutate(
>     `Log link` = predict(anthers_glm_log, pick(storage), type = "response"),
>     `Logit link` = predict(anthers_glm_logit, pick(storage), type = "response")
>   ) |>
>   pivot_longer(
>     cols = c(`Log link`, `Logit link`),
>     names_to = "Link function",
>     values_to = "fitted"
>   )
>
> anthers_observed <-
>   anthers_sum |>
>   mutate(proportion = y / n)
>
> ggplot() +
>   geom_line(
>     data = anthers_fitted_grid,
>     mapping = aes(x = storage, y = fitted, color = `Link function`)
>   ) +
>   geom_point(
>     data = anthers_observed,
>     mapping = aes(x = storage, y = proportion),
>     size = 3
>   ) +
>   labs(
>     x = "Storage condition",
>     y = "Fitted probability of germination"
>   ) +
>   theme_bw()
> ```
>
> [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-11-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-11-1.png "Figure 3: Fitted germination probabilities from the log-link and logit-link models for the anthers data, with the observed proportions as points. The two link functions nearly coincide here because the model is saturated (two parameters fit to two storage conditions), so both reproduce the observed proportions at the data points and differ only slightly in between.")
>
> Figure 3: Fitted germination probabilities from the log-link and logit-link models for the `anthers` data, with the observed proportions as points. The two link functions nearly coincide here because the model is saturated (two parameters fit to two storage conditions), so both reproduce the observed proportions at the data points and differ only slightly in between.

In practice, fitting a binomial model with `link = "log"` often fails to converge, producing errors about not finding good starting values for the estimation procedure. This convergence failure is likely because the model is producing fitted probabilities greater than 1.

When this happens, you can instead switch the outcome distribution from binomial to Poisson and fit a Poisson [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) (we will see those soon!). Note that this substitution is a change in model *structure* — a different outcome distribution — not just a different way of fitting the same model. With a Poisson outcome distribution, you won’t get warnings about fitted probabilities greater than 1, but that distribution isn’t quite right for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var). Despite this mismatch, Poisson regression is the usual fallback when the log-binomial model fails to converge.

### 2.3.2 WCGS: link functions

Show R code

``` downlit
wcgs_glm_logit_link <- chd_grouped_data |>
  mutate(type = relevel(dibpat, ref = "Type B")) |>
  glm(
    "formula" = cbind(x, `n - x`) ~ dibpat * age,
    "data" = _,
    "family" = binomial(link = "logit")
  )

wcgs_glm_identity_link <-
  chd_grouped_data |>
  mutate(type = relevel(dibpat, ref = "Type B")) |>
  glm(
    "formula" = cbind(x, `n - x`) ~ dibpat * age,
    "data" = _,
    "family" = binomial(link = "identity")
  )
wcgs_glm_identity_link |>
  coef() |>
  pander()
```

| (Intercept) | dibpatType A |   age    | dibpatType A:age |
|:-----------:|:------------:|:--------:|:----------------:|
|  -0.08257   |   -0.1374    | 0.002906 |     0.004194     |

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggfortify)
> wcgs_glm_logit_link |> autoplot(which = c(1), ncol = 1) + facet_wrap(~dibpat)
> ```
>
> [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-13-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-13-1.png "Figure 4 (a): Logistic link")
>
> \(a\) Logistic link
>
> Show R code
>
> ``` downlit
> wcgs_glm_identity_link |> autoplot(which = c(1), ncol = 1) + facet_wrap(~dibpat)
> ```
>
> [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-14-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-14-1.png "Figure 4 (b): Identity link")
>
> \(b\) Identity link
>
> Figure 4: Residuals vs Fitted plot for `wcgs` models

> **NOTE:**
>
> Show R code
>
> ``` downlit
> beetles_lm <-
>   beetles_long |>
>   lm(formula = died ~ dose)
>
> beetles_glm_grouped <- beetles |>
>   glm(formula = cbind(died, survived) ~ dose, family = "binomial")
>
>
> beetles <-
>   beetles |> mutate(
>     resid_logit = beetles_glm_grouped |> resid(type = "response")
>   )
> beetles_glm_grouped |> autoplot(which = c(1), ncol = 1)
> ```
>
> [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-15-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-15-1.png "Figure 5 (a): Logistic link")
>
> \(a\) Logistic link
>
> Show R code
>
> ``` downlit
> beetles_lm |> autoplot(which = c(1), ncol = 1)
> ```
>
> [![](odds-ratio-alternatives_files/figure-html/unnamed-chunk-16-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-16-1.png "Figure 5 (b): Identity link")
>
> \(b\) Identity link
>
> Figure 5: Residuals vs Fitted plot for `BeetleMortality` models

### 2.3.3 Modified Poisson regression

> **NOTE:**
>
> **Definition 18 (Modified Poisson regression)**  
>
> **Modified Poisson regression** fits a [Poisson regression model](https://morrison-lab.github.io/sds/poisson-regression.html#def-poisson-regression) to a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), and reports robust (“sandwich”) [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) instead of the ones that assume a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[19\]](#ref-zou2004modified), [\[20\]](#ref-wikipedia_poisson_regression).

> **NOTE:**
>
> *Remark 8* (Poisson standard errors are too large for a binary outcome).
>
> A [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with mean $\pi$ has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\pi$. A [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with the same mean has variance $\pi\cdot (1 - \pi)$, which is smaller. So the Poisson [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are too large for a binary outcome, and the gap grows with the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). Robust standard errors use the spread of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) instead of the Poisson variance.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) do not change. Each exponentiated coefficient estimates a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) if the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is right.

> **NOTE:**
>
> **Example 24 (Risk ratios for behavior pattern in the WCGS)** We fit three models of coronary heart disease on behavior pattern and age to the `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), all with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). [`geepack::geeglm()`](https://rdrr.io/pkg/geepack/man/geeglm.html) reports robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) when each person is their own cluster.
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
> In [Figure 6](#fig-modified-poisson-wcgs), the three [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) agree to two digits. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) risk ratio is 0.136 from the [Poisson model](https://morrison-lab.github.io/sds/poisson-regression.html#def-poisson-regression), and 0.130 from the modified Poisson model. The log-binomial model gives 0.130.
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
> > [![Three points with horizontal 95% confidence intervals, one for each model. All three points sit at a risk ratio of about 2.1. The Poisson interval is slightly wider than the log-binomial and modified Poisson intervals, which look the same.](odds-ratio-alternatives_files/figure-html/unnamed-chunk-18-1.png)](odds-ratio-alternatives_files/figure-html/unnamed-chunk-18-1.png "Figure 6: Age-adjusted risk ratios of coronary heart disease for Type A against Type B behavior, with 95% confidence intervals. The horizontal axis is logarithmic, so that each estimate sits in the middle of its interval,  and its tick marks are half a unit apart, which keeps the numbers from crowding.")
> >
> > Figure 6: Age-adjusted [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) of coronary heart disease for Type A against Type B behavior, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The horizontal axis is [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), so that each estimate sits in the middle of its interval, and its tick marks are half a unit apart, which keeps the numbers from crowding.

# 3 Quasibinomial

See [Hua Zhou](https://hua-zhou.github.io/)’s [lecture notes](https://ucla-biostat-200c-2020spring.github.io/slides/04-binomial/binomial.html#:~:text=0.05%20%27.%27%200.1%20%27%20%27%201-,Quasi%2Dbinomial,-Another%20way%20to)

# Summary of definitions and results

## Comparing probabilities

**Risk difference** ([def](../chapters/binary-outcome-associations.llms.md#def-RD)) $$\delta(\pi_1,\pi_2) \stackrel{\text{def}}{=}\pi_1 - \pi_2$$

**Risk ratio** ([def](../chapters/binary-outcome-associations.llms.md#def-RR)) $$\rho(\pi_1,\pi_2) \stackrel{\text{def}}{=}\frac{\pi_1}{\pi_2}$$

**Relative risk difference** ([def](../chapters/binary-outcome-associations.llms.md#def-RRD); equals RR minus 1 by [thm](../chapters/binary-outcome-associations.llms.md#thm-rrd-vs-rr)) $$\xi(\pi_1,\pi_2) \stackrel{\text{def}}{=}\frac{\delta(\pi_1,\pi_2)}{\pi_2} = \rho(\pi_1,\pi_2) - 1$$

## Marginal risks from logistic regression

**Conditional predicted risk** ([def](../chapters/odds-ratio-alternatives.llms.md#def-cond-predicted-risk)) $$\pi(a, z) \stackrel{\text{def}}{=}\Pr(Y = 1 \mid A = a, Z = z)$$

**Conditional RD and RR** ([def](../chapters/odds-ratio-alternatives.llms.md#def-cond-rd), [def](../chapters/odds-ratio-alternatives.llms.md#def-cond-rrr)) $$\text{RD}(z) \stackrel{\text{def}}{=}\pi(1, z) - \pi(0, z),
\qquad \text{RR}(z) \stackrel{\text{def}}{=}\frac{\pi(1, z)}{\pi(0, z)}$$

**Observed marginal risk** ([def](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-risk); standardization form by [thm](../chapters/odds-ratio-alternatives.llms.md#thm-observed-marginal-risk)) $$\pi(a) \stackrel{\text{def}}{=}\Pr(Y = 1 \mid A = a) = {\mathbb{E}\mathopen{}\left[\pi(a, Z) \mid A = a\right]\mathclose{}}$$

**[Potential mean](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) and [causal marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-risk)** (identification form by [thm](../chapters/odds-ratio-alternatives.llms.md#thm-causal-marginal-risk)) $$\mu_a \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y^a\right]\mathclose{}},
\qquad \pi_a \stackrel{\text{def}}{=}\Pr(Y^a = 1) = {\mathbb{E}\mathopen{}\left[\pi(a, Z)\right]\mathclose{}}$$

**No confounding: observed = causal** ([cor](../chapters/odds-ratio-alternatives.llms.md#cor-observed-equals-causal); the two [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) are contrasted in [rem](../chapters/odds-ratio-alternatives.llms.md#rem-observed-vs-causal-marginal-risk)) $$Z \perp\!\!\!\perp A \implies \pi(a) = \pi_a$$

**G-computation estimator** ([def](../chapters/odds-ratio-alternatives.llms.md#def-g-computation); consistent for $\pi_a$ by [thm](../chapters/odds-ratio-alternatives.llms.md#thm-g-computation-consistency)) $$\hat\pi_a \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i},
\qquad \hat\pi_{a,i} \stackrel{\text{def}}{=}\hat\pi(a, z_i)$$

**[Predictive margins](../chapters/odds-ratio-alternatives.llms.md#def-predictive-margins)** (full-sample form [def](../chapters/odds-ratio-alternatives.llms.md#def-full-sample-predictive-margin) is consistent for $\pi_a$ by [cor](../chapters/odds-ratio-alternatives.llms.md#cor-full-sample-pm)) $$\widehat{\text{PM}}(a \mid S) \stackrel{\text{def}}{=}\frac{1}{|S|} \sum_{i \in S} \hat\pi_{a,i},
\qquad \widehat{\text{PM}}(a) \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^n\hat\pi_{a,i} = \hat\pi_a$$

**[Exposed-subgroup predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-subgroup-predictive-margin)** (consistent for $\pi(a)$ by [thm](../chapters/odds-ratio-alternatives.llms.md#thm-subgroup-pm); exactly $\bar Y_a$ by [lem](../chapters/odds-ratio-alternatives.llms.md#lem-subgroup-pm-proportion)) $$\hat\pi_a(a) \stackrel{\text{def}}{=}\frac{1}{n_a} \sum_{i : A_i = a} \hat\pi_{a,i} = \bar Y_a$$

**Observed marginal RD and RR** ([def](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-rd), [def](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-rr)) $$\text{OMRD} \stackrel{\text{def}}{=}\pi(1) - \pi(0),
\qquad \text{OMRR} \stackrel{\text{def}}{=}\frac{\pi(1)}{\pi(0)}$$

**Causal marginal RD and RR** ([def](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rd), [def](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rr)) $$\text{CMRD} \stackrel{\text{def}}{=}\pi_1 - \pi_0,
\qquad \text{CMRR} \stackrel{\text{def}}{=}\frac{\pi_1}{\pi_0}$$

**Bootstrap SE and CI for marginal contrasts** ([def](../chapters/odds-ratio-alternatives.llms.md#def-bootstrap-marginal-rd); see [Bootstrap Confidence Intervals](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-ci) and [exm](../chapters/odds-ratio-alternatives.llms.md#exm-wcgs-marginal-rd)): resample the data with replacement $B$ times; refit the logistic model and recompute the marginal contrast on each resample; the bootstrap SE is the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the $B$ estimates, and a 95% percentile CI uses their 2.5th and 97.5th percentiles.

**Collapsibility** ([def](../chapters/odds-ratio-alternatives.llms.md#def-collapsibility)): an estimand $\theta$ is collapsible with respect to $Z$ if $$\theta \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}$$ [Risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) are collapsible; [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are not collapsible in general ([thm](../chapters/odds-ratio-alternatives.llms.md#thm-collapsibility); counterexample in [exm](../chapters/odds-ratio-alternatives.llms.md#exm-collapsibility)).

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

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[12\]

T. Hastie, R. Tibshirani, and J. Friedman, *The elements of statistical learning: Data mining, inference, and prediction*, 2nd ed. Springer, 2009. doi: [10.1007/978-0-387-84858-7](https://doi.org/10.1007/978-0-387-84858-7).

\[13\]

G. James, D. Witten, T. Hastie, and R. Tibshirani, *An introduction to statistical learning: With applications in R*, 2nd ed. Springer, 2021. doi: [10.1007/978-1-0716-1418-1](https://doi.org/10.1007/978-1-0716-1418-1).

\[14\]

B. Efron, “Bootstrap methods: Another look at the jackknife,” *The Annals of Statistics*, vol. 7, no. 1, pp. 1–26, 1979, Available: <https://doi.org/10.1214/aos/1176344552>

\[15\]

B. Efron and R. J. Tibshirani, *An introduction to the bootstrap*. in Monographs on statistics and applied probability, no. 57. New York: Chapman & Hall/CRC, 1993. Available: <https://doi.org/10.1201/9780429246593>

\[16\]

S. Greenland, J. M. Robins, and J. Pearl, “Confounding and collapsibility in causal inference,” *Statistical Science*, vol. 14, no. 1, pp. 29–46, 1999, Available: <https://doi.org/10.1214/ss/1009211805>

\[17\]

S. Greenland and J. M. Robins, “Identifiability, exchangeability, and epidemiological confounding,” *International Journal of Epidemiology*, vol. 15, no. 3, pp. 413–419, 1986, Available: <https://doi.org/10.1093/ije/15.3.413>

\[18\]

A. C. Davison and D. V. Hinkley, *Bootstrap methods and their application*. in Cambridge series in statistical and probabilistic mathematics, no. 1. Cambridge: Cambridge University Press, 1997. Available: <https://doi.org/10.1017/CBO9780511802843>

\[19\]

G. Zou, “A modified Poisson regression approach to prospective studies with binary data,” *American Journal of Epidemiology*, vol. 159, no. 7, pp. 702–706, 2004, doi: [10.1093/aje/kwh090](https://doi.org/10.1093/aje/kwh090).

\[20\]

Wikipedia contributors, “Poisson regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Poisson_regression>

Back to top

## Footnotes

[^1]: or [linear combinations](https://morrison-lab.github.io/mds/linear-algebra-vectors.html#def-linear-combination) of coefficients, depending on what covariate patterns you are contrasting
