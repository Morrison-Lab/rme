# Objections to Odds Ratios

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

The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the usual effect measure for a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression). The objections to reporting the odds ratio follow.

> **NOTE:**
>
> From the [Models for Binary Outcomes](../chapters/logistic-regression.llms.md) chapter:
>
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and how to interpret its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)

# 1 Objections to odds ratios

Sackett et al. [\[1\]](#ref-sackett1996down) and Norton et al. [\[2\]](#ref-norton2024requiem) object to the use of [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) as an effect measurement.

Norton et al. [\[2\]](#ref-norton2024requiem) give three reasons:

- **Interpretation**: odds ratios confuse readers who are not researchers, and researchers often misinterpret them.
- **Comparison between models**: odds ratios from models with different [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) cannot be compared, even in the same study.
- **Comparison between studies**: odds ratios from different studies cannot be compared either, so they are of limited use in a meta-analysis.

They make an exception for [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) with matched [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).

Another reason, which Norton et al. do not give, is that the odds ratio does not determine the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD). A decision about an intervention depends on the number of [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) that it would prevent, and the risk difference tells us that number.

> **NOTE:**
>
> **Example 1.1 (The same odds ratio can mean one additional case or over one hundred)** Suppose that an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) doubles the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of a disease, so its [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 2. We compute the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in the [exposed](https://morrison-lab.github.io/pds/distributions.html#def-exposure) group from the risk in the unexposed group, then the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) and the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD). [Table 1.1](#tbl-same-or-many-rds) shows them for four [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > odds_ratio_fixed <- 2
> > exposed_risk <- function(unexposed_risk) {
> >   unexposed_odds <- unexposed_risk / (1 - unexposed_risk)
> >   exposed_odds <- odds_ratio_fixed * unexposed_odds
> >   exposed_odds / (1 + exposed_odds)
> > }
> > unexposed_risks <- c(0.001, 0.01, 0.1, 0.5)
> > same_or <- tibble::tibble(unexposed = unexposed_risks) |>
> >   dplyr::mutate(
> >     exposed = exposed_risk(unexposed),
> >     risk_ratio = exposed / unexposed,
> >     risk_difference = exposed - unexposed,
> >     cases_per_1000 = 1000 * risk_difference
> >   )
> > same_or |>
> >   dplyr::rename(
> >     `Risk, unexposed` = unexposed,
> >     `Risk, exposed` = exposed,
> >     `Risk ratio` = risk_ratio,
> >     `Risk difference` = risk_difference,
> >     `Cases per 1,000` = cases_per_1000
> >   ) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Risk, unexposed | Risk, exposed | Risk ratio | Risk difference | Cases per 1,000 |
> > |----------------:|--------------:|-----------:|----------------:|----------------:|
> > |           0.001 |         0.002 |      1.998 |           0.001 |           0.998 |
> > |           0.010 |         0.020 |      1.980 |           0.010 |           9.802 |
> > |           0.100 |         0.182 |      1.818 |           0.082 |          81.818 |
> > |           0.500 |         0.667 |      1.333 |           0.167 |         166.667 |
> >
> > Table 1.1: [Risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) when the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 2.
>
> [Cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) per 1,000 is 1,000 times the risk difference. If the exposure causes the whole risk difference, this quantity is the [expected number](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) of additional cases when 1,000 unexposed people become exposed. That number is 1 when the disease is rare, and 167 when half of the unexposed people get the disease. The odds ratio is 2 in all four populations, so the odds ratio alone does not tell us how many cases an intervention would prevent. [Figure 1.1](#fig-same-or-many-rds) shows the risk difference for every risk in the unexposed group.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > risk_grid <- seq(0, 0.999, by = 0.001)
> > rd_curve <- tibble::tibble(unexposed = risk_grid) |>
> >   dplyr::mutate(risk_difference = exposed_risk(unexposed) - unexposed)
> > ggplot2::ggplot(rd_curve) +
> >   ggplot2::aes(x = unexposed, y = risk_difference) +
> >   ggplot2::geom_line() +
> >   ggplot2::geom_point(data = same_or) +
> >   ggplot2::labs(x = "Risk in the unexposed group", y = "Risk difference")
> > ```
> >
> > [![A curve of the risk difference against the risk in the unexposed group, for an odds ratio of 2. The curve starts at 0, rises to about 0.17 near an unexposed risk of 0.4, and falls back to 0 at a risk of 1.](odds-ratio-objections_files/figure-revealjs/plot-same-or-many-rds-1.png)](odds-ratio-objections_files/figure-revealjs/plot-same-or-many-rds-1.png "Figure 1.1: The risk difference of an exposure whose odds ratio is 2, against the risk in the unexposed group. The points are the four populations in Example 1.1.")
> >
> > Figure 1.1: The [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) of an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) whose [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 2, against the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in the unexposed group. The [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) are the four [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) in [Example 1.1](#exm-same-or-many-rds).

[The figure comparing risk differences, risk ratios, and odds ratios](../chapters/binary-outcome-associations.llms.md#fig-rd-rr-or) shows all three as [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the two [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi).

[Odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) from models with different [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) cannot be compared because the odds ratio depends on the set of covariates in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), even when those covariates are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the exposure of interest and do not interact with that exposure. The [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) does not have this problem if we average it over the covariates, as the [Alternatives to Reporting Odds Ratios](../chapters/odds-ratio-alternatives.llms.md) chapter shows in [Theorem: The causal marginal risk difference is collapsible](../chapters/odds-ratio-alternatives.llms.md#thm-collapsibility). To see why the odds ratio changes, consider the following model:

$${{\Pr\mathopen{}\left(Y=y \mid X=x, C=c\right)\mathclose{}}} = {{\color{red}{\pi(x,c)}}}^y(1-{{\color{red}{\pi(x,c)}}})^{1-y} \tag{1.1}$$

$${{\color{red}{\pi(x,c)}}} = {\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_Xx+ \beta_Cc\right\}\mathclose{}} \tag{1.2}$$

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
\tag{1.3}$$

Since the ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ function is nonlinear, we can’t change the order of the [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and ${\operatorname{expit}\mathopen{}\left\{\right\}\mathclose{}}$ operators:

$${{\mathbb{E}\mathopen{}\left[{\operatorname{expit}\mathopen{}\left\{\eta_0 + \beta_XX+ \beta_CC\right\}\mathclose{}} \mid X\right]\mathclose{}}} \neq {\operatorname{expit}\mathopen{}\left\{{{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_XX+ \beta_CC \mid X\right]\mathclose{}}}\right\}\mathclose{}} \tag{1.4}$$

In contrast, consider a model with an identity [link function](../chapters/Intro-to-GLMs.llms.md#sec-why-link):

$${{\Pr\mathopen{}\left(Y=y \mid X=x, C=c\right)\mathclose{}}} = {{\color{red}{\pi(x,c)}}}^y(1-{{\color{red}{\pi(x,c)}}})^{1-y} \tag{1.5}$$

$${{\color{red}{\pi(x,c)}}} = \eta_0 + \beta_Xx+ \beta_Cc \tag{1.6}$$

> **NOTE:**
>
> **Theorem 1.1 (Under an identity link, the marginal mean needs only the mean of the other covariate)** Suppose that the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ follows the [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model of [Equation 1.6](#eq-or-objections-identity-model), with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $C$. Then the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $Y$ given $X= x$ alone depends on the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $C$ only through the conditional mean of $C$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> = {{\color{red}{(\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}})}}} + {{\color{teal}{\beta_Xx}}}
> \tag{1.7}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} &= {{\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X, C\right]\mathclose{}}} \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(law of total expectation)}
> \\ &= {{\mathbb{E}\mathopen{}\left[{{\color{red}{\pi(X,C)}}} \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(Bernoulli conditional mean: } {{\mathbb{E}\mathopen{}\left[Y \mid X,C\right]\mathclose{}}} = \pi(X,C) \text{)}
> \\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 + \beta_XX+ \beta_C C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(identity-link model definition of } \pi\text{)}
> \\ &= {{\mathbb{E}\mathopen{}\left[\eta_0 \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_XX \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_C C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(linearity of expectation)}
> \\ &= \eta_0 + {{\mathbb{E}\mathopen{}\left[\beta_XX \mid X=x\right]\mathclose{}}} + {{\mathbb{E}\mathopen{}\left[\beta_C C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(expectation of a constant)}
> \\ &= \eta_0 + \beta_X{{\mathbb{E}\mathopen{}\left[X \mid X=x\right]\mathclose{}}} + \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(constant factors move outside expectations)}
> \\ &= \eta_0 + \beta_Xx+ \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}}
> \\ &\quad \text{(} {{\mathbb{E}\mathopen{}\left[X \mid X=x\right]\mathclose{}}} = x\text{)}
> \\ &= {{\color{red}{(\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}})}}} + {{\color{teal}{\beta_Xx}}}
> \\ &\quad \text{(commute and regroup the terms)}
> \end{aligned}
> \tag{1.8}$$

> **NOTE:**
>
> **Example 1.2 (Averaging over a binary covariate)**
>
> Suppose that the [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model of [Equation 1.6](#eq-or-objections-identity-model) has these [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> - the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\eta_0 = 0.1$
> - the coefficient $\beta_X= 0.05$ of $x$
> - the coefficient $\beta_C = 0.1$ of $c$
>
> Suppose also that $C$ is [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var), and that 60% of the people with $X= 1$ have $C = 1$. The [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ is then ${{\mathbb{E}\mathopen{}\left[C \mid X=1\right]\mathclose{}}} = 0.6$, and [Theorem 1.1](#thm-marginal-mean-identity) gives:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=1\right]\mathclose{}}}
> &= (\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=1\right]\mathclose{}}}) + \beta_X\cdot 1
> && \text{(marginal mean)}
> \\ &= (0.1 + 0.1 \cdot 0.6) + 0.05 \cdot 1
> && \text{(substitute the values)}
> \\ &= (0.1 + 0.06) + 0.05
> && \text{(multiply)}
> \\ &= 0.21
> && \text{(add)}
> \end{aligned}
> \tag{1.9}$$

> **NOTE:**
>
> **Corollary 1.1 (Under an identity link, leaving out an independent covariate does not change the slope)** Suppose, in the model of [Theorem 1.1](#thm-marginal-mean-identity), that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Then [Theorem 1.1](#thm-marginal-mean-identity) implies that the [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ is $\beta_X$, whether or not we [condition on](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) $C = c$:
>
> $$\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} = {{\color{teal}{\beta_X}}} = \frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x,C=c\right]\mathclose{}}}
> \tag{1.10}$$

> **NOTE:**
>
> *Proof*. Because $X$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ does not depend on $x$. Let $\eta_0^* \stackrel{\text{def}}{=}\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}}$ be the new [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). Then:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} &= {{\color{red}{(\eta_0 + \beta_C {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}})}}} + {{\color{teal}{\beta_Xx}}}
> \\ &\quad \text{(marginal mean under the identity link)}
> \\
> &= {{\color{red}{(\eta_0 + \beta_C {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}})}}} + {{\color{teal}{\beta_Xx}}}
> \\ &\quad \text{(} C \perp\!\!\!\perp X\text{, so } {{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} \text{)}
> \\&= {{\color{red}{\eta_0^*}}}  + {{\color{teal}{\beta_Xx}}}
> \\ &\quad \text{(definition of } \eta_0^* \text{)}
> \end{aligned}
> \tag{1.11}$$
>
> Now [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) this [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean:
>
> $$\begin{aligned}
> \frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= \frac{\partial}{\partial x} \mathopen{}\left({{\color{red}{\eta_0^*}}} + {{\color{teal}{\beta_Xx}}}\right)\mathclose{}
> \\ &\quad \text{(marginal mean when } C \perp\!\!\!\perp X\text{)}
> \\ &= \frac{\partial}{\partial x}\eta_0^* + \frac{\partial}{\partial x}\mathopen{}\left(\beta_Xx\right)\mathclose{}
> \\ &\quad \text{(linearity of differentiation)}
> \\ &= 0 + \frac{\partial}{\partial x}\mathopen{}\left(\beta_Xx\right)\mathclose{}
> \\ &\quad \text{(} \eta_0^* \text{ does not depend on } x\text{)}
> \\ &= 0 + \beta_X
> \\ &\quad \text{(derivative of a linear term)}
> \\ &= {{\color{teal}{\beta_X}}}
> \\ &\quad \text{(additive identity)}
> \end{aligned}
> \tag{1.12}$$
>
> The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) at a given value $c$ is the same:
>
> $$\begin{aligned}
> \frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x,C=c\right]\mathclose{}}}
> &= \frac{\partial}{\partial x} \mathopen{}\left(\eta_0 + \beta_Xx+ \beta_Cc\right)\mathclose{}
> \\ &\quad \text{(identity-link model definition of } \pi\text{)}
> \\ &= 0 + \beta_X+ 0
> \\ &\quad \text{(term-by-term: only } \beta_Xx\text{ depends on } x\text{)}
> \\ &= {{\color{teal}{\beta_X}}}
> \\ &\quad \text{(additive identity)}
> \end{aligned}
> \tag{1.13}$$

> **NOTE:**
>
> **Example 1.3 (Leaving out an independent and an associated covariate)** Take the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of [Example 1.2](#exm-marginal-mean-identity) again. Suppose that $C = 1$ for 40% of people, whatever their value of $X$. Then [Theorem 1.1](#thm-marginal-mean-identity) gives the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean, which is $0.1 + 0.1 \cdot 0.4 = 0.14$ at $x= 0$ and $0.14 + 0.05 = 0.19$ at $x= 1$. The mean rises by 0.05, which is $\beta_X$. This agrees with [Corollary 1.1](#cor-marginal-slope-independent).
>
> Now suppose instead that $C = 1$ for 20% of the people with $X= 0$ and for 60% of the people with $X= 1$. The marginal mean is then $0.1 + 0.1 \cdot 0.2 = 0.12$ at $x= 0$ and $0.1 + 0.1 \cdot 0.6 + 0.05 = 0.21$ at $x= 1$. The mean now rises by 0.09, more than $\beta_X$, because the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are no longer [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). [Figure 1.2](#fig-marginal-slope-independent) shows both situations.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > omit_case <- c("Independent covariates", "Associated covariates")
> > omit_given_c <- tidyr::expand_grid(case = omit_case, c = 0:1, x = 0:1) |>
> >   dplyr::mutate(
> >     mean = omit_eta0 + omit_bX * x + omit_bC * c,
> >     line = paste("At c =", c)
> >   )
> > omit_average <- tibble::tribble(
> >   ~case, ~x, ~mean,
> >   "Independent covariates", 0, omit_indep_x0,
> >   "Independent covariates", 1, omit_indep_x1,
> >   "Associated covariates", 0, omit_assoc_x0,
> >   "Associated covariates", 1, omit_assoc_x1
> > ) |>
> >   dplyr::mutate(line = "Averaged over C")
> > omit_linetypes <- c(
> >   "At c = 0" = "dotted",
> >   "At c = 1" = "dashed",
> >   "Averaged over C" = "solid"
> > )
> > omit_breaks <- 0:1
> > dplyr::bind_rows(omit_given_c, omit_average) |>
> >   dplyr::mutate(case = factor(case, levels = omit_case)) |>
> >   ggplot() +
> >   aes(x = x, y = mean, color = line, linetype = line) +
> >   geom_line(linewidth = 1) +
> >   geom_point(size = 2) +
> >   facet_wrap(vars(case)) +
> >   expand_limits(y = 0) +
> >   scale_x_continuous(breaks = omit_breaks) +
> >   scale_linetype_manual(values = omit_linetypes) +
> >   labs(x = "Covariate, x", y = "Mean outcome", color = NULL, linetype = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels of the mean outcome against x from 0 to 1. Both show dashed parallel lines at c = 0, from 0.10 to 0.15, and at c = 1, from 0.20 to 0.25. Left panel, independent covariates: the solid average line runs from 0.14 to 0.19, parallel to the dashed lines. Right panel, associated covariates: the solid average line is steeper, from 0.12 to 0.21.](odds-ratio-objections_files/figure-revealjs/marginal-slope-independent-plot-1.png)](odds-ratio-objections_files/figure-revealjs/marginal-slope-independent-plot-1.png "Figure 1.2: Mean of Y against x in an identity-link model, at each value of C and averaged over C. The covariates X and C are independent in the left panel, and associated in the right panel.")
> >
> > Figure 1.2: Mean of $Y$ against $x$ in an [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model, at each value of $C$ and averaged over $C$. The [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) in the left panel, and associated in the right panel.

> **NOTE:**
>
> **Corollary 1.2 (Under an identity link, leaving out an independent covariate does not change a difference in means)** Suppose, in the model of [Theorem 1.1](#thm-marginal-mean-identity), that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $C$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Let $a$ and $b$ be two possible values of $X$, which can be [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var) or [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var). Then [Theorem 1.1](#thm-marginal-mean-identity) implies that the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in the [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) between these two values is the same as in the model that includes $C$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X=a\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X=b\right]\mathclose{}}} = {{\color{teal}{\beta_X(a - b)}}} \tag{1.14}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid X=a\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid X=b\right]\mathclose{}}}
> \\ &= \mathopen{}\left(\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=a\right]\mathclose{}}} + \beta_Xa\right)\mathclose{} - \mathopen{}\left(\eta_0 + \beta_C{{\mathbb{E}\mathopen{}\left[C \mid X=b\right]\mathclose{}}} + \beta_Xb\right)\mathclose{}
> \\ &\quad \text{(marginal mean under the identity link)}
> \\ &= \mathopen{}\left(\eta_0 + \beta_C{\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} + \beta_Xa\right)\mathclose{} - \mathopen{}\left(\eta_0 + \beta_C{\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} + \beta_Xb\right)\mathclose{}
> \\ &\quad \text{(} C \perp\!\!\!\perp X\text{)}
> \\ &= \beta_Xa - \beta_Xb
> \\ &\quad \text{(subtract the equal terms } \eta_0 + \beta_C{\mathbb{E}\mathopen{}\left[C\right]\mathclose{}} \text{)}
> \\ &= {{\color{teal}{\beta_X(a - b)}}}
> \\ &\quad \text{(factor out } \beta_X\text{)}
> \end{aligned}
> \tag{1.15}$$
>
> At $C = c$, [Equation 1.6](#eq-or-objections-identity-model) has $\beta_C c$ in place of $\beta_C{\mathbb{E}\mathopen{}\left[C\right]\mathclose{}}$. That term cancels in the same way, so the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) at $C = c$ is $\beta_X(a - b)$ too.

> **NOTE:**
>
> **Example 1.4 (The difference for a binary covariate)**
>
> In the first situation of [Example 1.3](#exm-marginal-slope-independent), both [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) are [binary](https://morrison-lab.github.io/sds/data.html#def-binary-var), and they are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). Leaving out $C$, the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ is 0.19 at $X= 1$ and 0.14 at $X= 0$. According to [Corollary 1.2](#cor-marginal-difference-independent), their [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is $\beta_X(1 - 0) = 0.05$.

The same proof, up to its last step, covers a [categorical covariate](https://morrison-lab.github.io/sds/data.html#def-categorical-var): replace $\beta_Xa$ and $\beta_Xb$ by the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [indicator variables](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for the two levels (zero for the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level)), and the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is the first coefficient minus the second.

> **NOTE:**
>
> **Exercise 1.1** Derive ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ and $\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ for the identity-link model in [Equation 1.6](#eq-or-objections-identity-model), if ${{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx$.

> **NOTE:**
>
> *Solution 1.1*. $$\begin{aligned}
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
> \tag{1.16}$$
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
> \tag{1.17}$$
>
> The [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean is still linear in $x$, but its [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\beta_X+ \beta_C \gamma_x$ differs from the slope $\beta_X$ at a given value of $C$, unless $\beta_C = 0$ or $\gamma_x= 0$.

> **NOTE:**
>
> **Theorem 1.2 (An identity link keeps the marginal mean linear)** Suppose that the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ follows the [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model of [Equation 1.6](#eq-or-objections-identity-model), with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ and $C$. Suppose also that the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ is linear in $x$, with [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\gamma_0$ and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\gamma_x$:
>
> $${{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx \tag{1.18}$$
>
> Then the conditional mean of $Y$ given $X= x$ alone is also linear in $x$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> = (\eta_0 + \beta_C \gamma_0) + (\beta_X+ \beta_C \gamma_x) x
> \tag{1.19}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.1](#exr-marginal-model-non-indep), worked in [Solution 1.1](#sol-marginal-model-non-indep).

> **NOTE:**
>
> **Example 1.5 (A marginal mean under an identity link)** Suppose that the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model in [Equation 1.6](#eq-or-objections-identity-model) are $\eta_0 = 0.1$, $\beta_X= 0.05$, and $\beta_C = 0.1$. Suppose also that the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ has [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) $\gamma_0 = 1$ and [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\gamma_x= 0.5$. Then [Theorem 1.2](#thm-marginal-mean-nonindep) gives the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean at $x= 2$:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid X=2\right]\mathclose{}}}
> &= (\eta_0 + \beta_C \gamma_0) + (\beta_X+ \beta_C \gamma_x) \cdot 2
> && \text{(marginal mean)}
> \\ &= (0.1 + 0.1 \cdot 1) + (0.05 + 0.1 \cdot 0.5) \cdot 2
> && \text{(substitute the values)}
> \\ &= 0.2 + 0.1 \cdot 2
> && \text{(simplify each bracket)}
> \\ &= 0.2 + 0.2
> && \text{(multiply)}
> \\ &= 0.4
> && \text{(add)}
> \end{aligned}
> \tag{1.20}$$
>
> We can check this value in the model itself. At $x= 2$, the mean of $C$ is $1 + 0.5 \cdot 2 = 2$. The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at $c = 2$ is $0.1 + 0.05 \cdot 2 + 0.1 \cdot 2 = 0.4$, the same number.
>
> [Figure 1.3](#fig-marginal-mean-nonindep) shows why the marginal slope is larger than the slope $\beta_X$ at one value of $C$. As $x$ grows, the mean of $C$ grows too, so the marginal mean climbs from the line for $c = 1$ to the line for $c = 3$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > marg_x <- seq(0, 4, by = 0.05)
> > marg_linetypes <- c(
> >   "At c = 1" = "dashed",
> >   "At c = 2" = "dotted",
> >   "At c = 3" = "dotdash",
> >   "Averaged over C" = "solid"
> > )
> > marg_lines <- tidyr::expand_grid(c = 1:3, x = marg_x) |>
> >   dplyr::mutate(
> >     mean = ex_eta0 + ex_bX * x + ex_bC * c,
> >     line = paste("At c =", c)
> >   )
> > marg_average <- tibble::tibble(
> >   x = marg_x,
> >   mean = ex_int + ex_slope * x,
> >   line = "Averaged over C"
> > )
> > dplyr::bind_rows(marg_lines, marg_average) |>
> >   ggplot() +
> >   aes(x = x, y = mean, color = line, linetype = line) +
> >   geom_line(linewidth = 1) +
> >   expand_limits(y = 0) +
> >   scale_linetype_manual(values = marg_linetypes) +
> >   labs(x = "Covariate, x", y = "Mean outcome", color = NULL, linetype = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Four straight lines of the mean outcome against x from 0 to 4. Three are parallel: at c = 1 from 0.2 to 0.4, at c = 2 from 0.3 to 0.5, and at c = 3 from 0.4 to 0.6. The fourth, averaged over C and drawn solid, is steeper. It starts on the c = 1 line at x = 0, crosses the c = 2 line at x = 2, and ends on the c = 3 line at x = 4.](odds-ratio-objections_files/figure-revealjs/marginal-mean-nonindep-plot-1.png)](odds-ratio-objections_files/figure-revealjs/marginal-mean-nonindep-plot-1.png "Figure 1.3: Mean of Y against x in an identity-link model, at three values of C and averaged over C. The mean of C rises from 1 at x= 0 to 3 at x= 4.")
> >
> > Figure 1.3: Mean of $Y$ against $x$ in an [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model, at three values of $C$ and averaged over $C$. The mean of $C$ rises from 1 at $x= 0$ to 3 at $x= 4$.

> **NOTE:**
>
> **Corollary 1.3 (The marginal slope adds a term for the other covariate)** Under its assumptions, [Theorem 1.2](#thm-marginal-mean-nonindep) implies that the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) in $x$ is the slope $\beta_X$ at any one value of $C$, plus the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_C$ times the slope $\gamma_x$ that relates the mean of $C$ to $x$:
>
> $$\frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} = \beta_X+ \beta_C \gamma_x \tag{1.21}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.1](#exr-marginal-model-non-indep), worked in [Solution 1.1](#sol-marginal-model-non-indep).

> **NOTE:**
>
> **Example 1.6 (A marginal slope under an identity link)**
>
> Take the values of [Example 1.5](#exm-marginal-mean-nonindep), where $\beta_X= 0.05$, $\beta_C = 0.1$, and $\gamma_x= 0.5$. Then [Corollary 1.3](#cor-marginal-slope-nonindep) gives the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope):
>
> $$\begin{aligned}
> \frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> &= \beta_X+ \beta_C \gamma_x
> && \text{(marginal slope)}
> \\ &= 0.05 + 0.1 \cdot 0.5
> && \text{(substitute the values)}
> \\ &= 0.05 + 0.05
> && \text{(multiply)}
> \\ &= 0.1
> && \text{(add)}
> \end{aligned}
> \tag{1.22}$$
>
> The marginal slope is larger than the slope $\beta_X= 0.05$, because $\beta_C \gamma_x= 0.05$ is positive.

> **NOTE:**
>
> **Exercise 1.2** Derive ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ and $\frac{\partial}{\partial x} {{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$, if instead of the identity-link model in [Equation 1.6](#eq-or-objections-identity-model), the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is
>
> $$\pi(x,c) = \eta_0 + \beta_Xx+ \beta_Cc +\beta_{XC}xc \tag{1.23}$$
>
> and ${{\mathbb{E}\mathopen{}\left[C \mid X=x\right]\mathclose{}}} = \gamma_0 + \gamma_xx$.

> **NOTE:**
>
> *Solution 1.2*. $$\begin{aligned}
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
> \tag{1.24}$$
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
> \tag{1.25}$$
>
> Adding the [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) changes the functional form of ${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$. The [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean is now [quadratic](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) in $x$ (whenever $\beta_{XC} \neq 0$ and $\gamma_x\neq 0$), even though the model is linear in $x$ at each value of $c$, and the marginal [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) now varies with $x$.

> **NOTE:**
>
> **Theorem 1.3 (An interaction can make the marginal mean quadratic)** Suppose that the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ follows the model of [Equation 1.23](#eq-identity-link-interaction-model), which adds an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) to the [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model. Suppose also that the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of $C$ is linear in $x$, as in [Equation 1.18](#eq-marginal-mean-nonindep-assumption). Then the conditional mean of $Y$ given $X= x$ alone is a [polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) in $x$ whose [degree](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) is at most 2:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}} =
> (\eta_0 + \beta_C\gamma_0)
> + (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) x
> + \beta_{XC}\gamma_xx^2
> \tag{1.26}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.2](#exr-marginal-model-non-indep-interaction), worked in [Solution 1.2](#sol-marginal-model-non-indep-interaction).

> **NOTE:**
>
> **Example 1.7 (A marginal mean under an identity link with an interaction)** Take the values of [Example 1.5](#exm-marginal-mean-nonindep), and add an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) with [coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{XC} = 0.02$. Then [Theorem 1.3](#thm-marginal-mean-nonindep-interaction) gives the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean at $x= 2$:
>
> $$\begin{aligned}
> &{{\mathbb{E}\mathopen{}\left[Y \mid X=2\right]\mathclose{}}}
> \\ &= (\eta_0 + \beta_C\gamma_0)
> + (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) \cdot 2
> + \beta_{XC}\gamma_x\cdot 2^2
> \\ &\quad \text{(marginal mean)}
> \\ &= (0.1 + 0.1 \cdot 1)
> + (0.05 + 0.1 \cdot 0.5 + 0.02 \cdot 1) \cdot 2
> + 0.02 \cdot 0.5 \cdot 2^2
> \\ &\quad \text{(substitute the values)}
> \\ &= 0.2 + 0.12 \cdot 2 + 0.01 \cdot 4
> \\ &\quad \text{(simplify each coefficient and the square)}
> \\ &= 0.2 + 0.24 + 0.04
> \\ &\quad \text{(multiply)}
> \\ &= 0.48
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{1.27}$$
>
> We can check this value in the model itself. At $x= 2$, the mean of $C$ is 2. The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at $c = 2$ is $0.1 + 0.05 \cdot 2 + 0.1 \cdot 2 + 0.02 \cdot 2 \cdot 2 = 0.48$, the same number.
>
> In [Figure 1.4](#fig-marginal-mean-nonindep-interaction), the mean is a straight line at each value of $c$, but it curves upward after averaging over $C$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > marg_lines_int <- marg_lines |>
> >   dplyr::mutate(mean = mean + ex_bXC * x * c)
> > marg_average_int <- marg_average |>
> >   dplyr::mutate(mean = ex_int + ex_slope0 * x + ex_quad * x^2)
> > dplyr::bind_rows(marg_lines_int, marg_average_int) |>
> >   ggplot() +
> >   aes(x = x, y = mean, color = line, linetype = line) +
> >   geom_line(linewidth = 1) +
> >   expand_limits(y = 0) +
> >   scale_linetype_manual(values = marg_linetypes) +
> >   labs(x = "Covariate, x", y = "Mean outcome", color = NULL, linetype = NULL) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Mean outcome against x from 0 to 4. Three straight lines fan out: at c = 1 from 0.2 to 0.48, at c = 2 from 0.3 to 0.66, and at c = 3 from 0.4 to 0.84. A fourth, solid curve, averaged over C, bends upward. It starts on the c = 1 line at x = 0, crosses the c = 2 line at x = 2, and ends on the c = 3 line at x = 4.](odds-ratio-objections_files/figure-revealjs/marginal-mean-nonindep-interaction-plot-1.png)](odds-ratio-objections_files/figure-revealjs/marginal-mean-nonindep-interaction-plot-1.png "Figure 1.4: Mean of Y against x in an identity-link model with an interaction, at three values of C and averaged over C. The mean of C rises from 1 at x= 0 to 3 at x= 4.")
> >
> > Figure 1.4: Mean of $Y$ against $x$ in an [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), at three values of $C$ and averaged over $C$. The mean of $C$ rises from 1 at $x= 0$ to 3 at $x= 4$.

> **NOTE:**
>
> **Corollary 1.4 (An interaction can make the marginal slope change with the covariate)** Under its assumptions, [Theorem 1.3](#thm-marginal-mean-nonindep-interaction) implies that the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}$ is linear in $x$:
>
> $$\frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> = (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) + 2\beta_{XC}\gamma_xx
> \tag{1.28}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.2](#exr-marginal-model-non-indep-interaction), worked in [Solution 1.2](#sol-marginal-model-non-indep-interaction).

> **NOTE:**
>
> **Example 1.8 (A marginal slope under an identity link with an interaction)** Take the values of [Example 1.7](#exm-marginal-mean-nonindep-interaction). Then [Corollary 1.4](#cor-marginal-slope-nonindep-interaction) gives the [marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope):
>
> $$\begin{aligned}
> &\frac{\partial}{\partial x}{{\mathbb{E}\mathopen{}\left[Y \mid X=x\right]\mathclose{}}}
> \\ &= (\beta_X+ \beta_C\gamma_x+ \beta_{XC}\gamma_0) + 2\beta_{XC}\gamma_xx
> \\ &\quad \text{(marginal slope)}
> \\ &= (0.05 + 0.1 \cdot 0.5 + 0.02 \cdot 1) + 2 \cdot 0.02 \cdot 0.5 \cdot x
> \\ &\quad \text{(substitute the values)}
> \\ &= 0.12 + 0.02 x
> \\ &\quad \text{(simplify each coefficient)}
> \end{aligned}
> \tag{1.29}$$
>
> The slope is 0.16 at $x= 2$ and 0.2 at $x= 4$. [Figure 1.5](#fig-marginal-slope-nonindep-interaction) shows the lines with these slopes that touch the curve of the marginal mean at those two values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tangents <- tibble::tribble(
> >   ~at, ~slope,
> >   ex_x, ex_slope_small,
> >   ex_x_big, ex_slope_large
> > ) |>
> >   dplyr::mutate(
> >     mean = ex_int + ex_slope0 * at + ex_quad * at^2,
> >     intercept = mean - slope * at
> >   )
> > ggplot(marg_average_int) +
> >   aes(x = x, y = mean) +
> >   geom_abline(
> >     data = tangents,
> >     aes(slope = slope, intercept = intercept),
> >     linetype = "dashed"
> >   ) +
> >   geom_line(linewidth = 1) +
> >   geom_point(data = tangents, aes(x = at), size = 3) +
> >   expand_limits(y = 0) +
> >   labs(x = "Covariate, x", y = "Mean outcome, averaged over C")
> > ```
> >
> > [![The marginal mean outcome against x from 0 to 4, a curve that bends upward from 0.2 to 0.84. Points mark x = 2, where the mean is 0.48, and x = 4. A dashed tangent line passes through each point, and the line at x = 4 is steeper than the line at x = 2.](odds-ratio-objections_files/figure-revealjs/marginal-slope-nonindep-interaction-plot-1.png)](odds-ratio-objections_files/figure-revealjs/marginal-slope-nonindep-interaction-plot-1.png "Figure 1.5: Marginal mean of Y against x (solid curve) in an identity-link model with an interaction, with its tangent lines (dashed) at x= 2 and x= 4.")
> >
> > Figure 1.5: [Marginal](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) mean of $Y$ against $x$ (solid curve) in an [identity-link](../chapters/Intro-to-GLMs.llms.md#def-link-function) model with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), with its [tangent lines](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-tangent-line) (dashed) at $x= 2$ and $x= 4$.

# 2 The odds ratio depends on the scale and on the covariates

> **NOTE:**
>
> *Remark 2.1* (A logistic model estimates each coefficient relative to its error scale). One way to read a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) is that the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) happens when an unseen score $\beta_0 + \beta_1 x+ \sigma \varepsilon$ is above 0, where $\varepsilon$ has a [standard logistic distribution](https://en.wikipedia.org/wiki/Logistic_distribution). The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) show only whether the score is above 0, so doubling $\beta_0$, $\beta_1$, and $\sigma$ together changes nothing that we can observe. The model [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) $\beta_1 / \sigma$, not $\beta_1$ [\[3, “Derivation of Odds Ratio”\]](#ref-norton2018logodds).

> **NOTE:**
>
> *Remark 2.2* (Adding an independent covariate can move the odds ratio away from 1).
>
> Suppose that a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the exposure and helps to [predict](../chapters/Linear-models-overview.llms.md#def-predicted-value) the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Adding it to a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) moves some of the unexplained variation into the model. The scale $\sigma$ in [Remark 2.1](#rem-logistic-scale) falls, and the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of the exposure moves away from 1, even though the covariate does not confound the exposure [\[3, “Sigma”\]](#ref-norton2018logodds).
>
> So odds ratios from models with different covariates, or from different studies, are not directly comparable. Norton and Dowd recommend average marginal effects, such as a [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) averaged over the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), unless the study is a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) [\[3, “Conclusions”\]](#ref-norton2018logodds).
>
> For shorter articles on the same topic, see Norton et al. [\[4\]](#ref-norton2018odds) and Norton et al. [\[5\]](#ref-norton2019marginal).

The [Alternatives to Reporting Odds Ratios](../chapters/odds-ratio-alternatives.llms.md) chapter shows how to report [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) from a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) instead.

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

Back to top
