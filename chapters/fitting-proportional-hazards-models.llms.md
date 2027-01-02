# Fitting Proportional Hazards Models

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

This chapter [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) and the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) of the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model).

Like the [Proportional Hazards Models](../chapters/proportional-hazards-models.llms.md) chapter, it colors the ${{\color{teal}{\text{baseline hazard}}}}$ and the ${{\color{red}{\text{covariate hazard ratio}}}}$.

> **NOTE:**
>
> From the [Proportional Hazards Models](../chapters/proportional-hazards-models.llms.md) chapter:
>
> - the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model), its [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard), and its [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score)
> - the [cumulative hazard factorization](../chapters/proportional-hazards-models.llms.md#thm-ph-cuhaz)
>
> From the [Nonparametric Survival Analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter:
>
> - the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set)
> - the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob)
> - the [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est)
>
> From the [Introduction to Survival Analysis](../chapters/intro-to-survival-analysis.llms.md) chapter:
>
> - the [likelihood with censoring](../chapters/intro-to-survival-analysis.llms.md#sec-likelihood-with-censoring)

# 1 Estimating the coefficients and the baseline hazard

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Survival Regression with the Cox Model II*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-05-06.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture11SurvivalRegression.pdf)) covers [partial likelihood](#def-ph-partial-lik) [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator), adjustment for ties, the [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) function, inference for hazard ratios, and predicted survival curves, using the `bmt` data [\[1\]](#ref-rocke2021epi204).

Fitting a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) means estimating two pieces: the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= (\beta_1, \ldots, \beta_p)$ of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), and the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$. We estimate them in two stages:

1.  estimate $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ by maximizing a [*partial likelihood*](#def-ph-partial-lik) in which the unknown baseline hazard ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}$ cancels out, so the covariate effects can be fit without committing to a shape for the baseline;
2.  then, with $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ in hand, estimate the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ by the [Breslow estimator](#def-breslow-baseline-cuhaz-est).

Throughout, assume for simplicity that there are no tied [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event). Let $t_1 < t_2 < \cdots < t_K$ be the distinct event times for the whole [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), let ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ be the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at time $t_i$, and let $(i)$ denote the subject who fails at $t_i$ (unique under the no-ties assumption). Recall the model:

$$\begin{aligned}
\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} &\stackrel{\text{def}}{=}\beta_1 x_1 + \cdots + \beta_p x_p % <!-- check-informal-definitions: allow: recalls the definition in the previous chapter -->
&& \text{(difference in log-hazard)}
\\
{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right\}\mathclose{}}
&& \text{(risk score)}
\\
{{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}}}
&& \text{(proportional hazards)}
\end{aligned}
\tag{1.1}$$

**Stage 1: estimating the coefficients** $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The key idea is to condition on *when* the failures happen and ask only *which* at-risk subject failed at each event time. Over a short interval of width $\Delta t$, the probability that an at-risk subject $j$ fails at $t_i$ is approximately its hazard times the interval width, ${{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}$. Now [condition on](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) exactly one failure at $t_i$ among the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$. The probability that the subject who failed is subject $(i)$ is then approximately that subject’s share of the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), and the factor ${{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}$ from the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) cancels:

$$\begin{aligned}
&{{\Pr\mathopen{}\left(\text{subject } (i) \text{ fails} \mid\text{1 failure at } t_i,\ {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
\\
&\quad \approx \frac{{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}}{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
\\ &\qquad \text{(share of the total)}
\\
&\quad = \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
\\ &\qquad \text{(divide by the shared factor)}
\end{aligned}
\tag{1.2}$$

Because the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) cancels, this [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) depends only on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. [Lemma 1.8](#lem-ph-which-subject) proves the approximation. The last [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) is the [contribution](#def-ph-partial-lik-contribution) of the time $t_i$ to the [partial likelihood](#def-ph-partial-lik), which multiplies these [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) across the $K$ [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times.

> **NOTE:**
>
> **Definition 1.1 (Partial likelihood contribution)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) holds, and that its [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Suppose also that no two subjects in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at the same time. Let $t_1, \dots, t_K$ be the times of the events, in increasing order. For each time $t_i$:
>
> - $(i)$ is the subject who has the event at $t_i$;
> - ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ is the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$;
> - ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of subject $k$.
>
> The **partial likelihood contribution** of time $t_i$ is the risk score of the subject who has the event then, divided by the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) risk score of the risk set [\[2, p. 257\]](#ref-klein2003survival):
>
> $$\mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \stackrel{\text{def}}{=}
> \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \tag{1.3}$$

> **NOTE:**
>
> **Example 1.1 (Contribution of the first of three events)**
>
> [Table 1.1](#tbl-cox-four) lists four subjects and one [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), which is 1 for exposed subjects and 0 for unexposed subjects.
>
> > **NOTE:**
> >
> > | Subject | Years of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) | Failed? | Exposed? |
> > |:--:|:--:|:--:|:--:|
> > | A | 2 | yes | 1 |
> > | B | 4 | yes | 0 |
> > | C | 5 | yes | 1 |
> > | D | 7 | no | 0 |
> >
> > Table 1.1: Follow-up of four subjects
>
> Exposed subjects have [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) $\text{e}^{\beta}$, and unexposed subjects have risk score 1. The first failure is subject A’s, at year 2. All four subjects are in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) then, two of them exposed and two unexposed. The [partial likelihood contribution](#def-ph-partial-lik-contribution) of year 2 is:
>
> $$\mathcal{L}^*_1(\beta) = \frac{\text{e}^{\beta}}{2 + 2\text{e}^{\beta}}
> \tag{1.4}$$

> **NOTE:**
>
> **Definition 1.2 (Partial likelihood, Cox partial likelihood)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ holds, and that $K$ subjects have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), all at different times. The **partial likelihood**, also called the **Cox partial likelihood**, is the product of the [partial likelihood contributions](#def-ph-partial-lik-contribution) $\mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$ of the $K$ times [\[2, p. 253\]](#ref-klein2003survival):
>
> $$\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \stackrel{\text{def}}{=}\prod_{i=1}^{K} \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \tag{1.5}$$

> **NOTE:**
>
> **Example 1.2 (Partial likelihood for four subjects)** In [Table 1.1](#tbl-cox-four), subject B fails at year 4, when B, C, and D are in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set). Subject C fails at year 5, when only C and D are left. Their two [contributions](#def-ph-partial-lik-contribution) multiply the one in [Equation 1.4](#eq-cox-four-contribution) to give the [partial likelihood](#def-ph-partial-lik):
>
> $$\mathcal{L}^*\mathopen{}\left(\beta\right)\mathclose{}
> = \frac{\text{e}^{\beta}}{2 + 2\text{e}^{\beta}}
>   \cdot\frac{1}{2 + \text{e}^{\beta}}
>   \cdot\frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}
> \tag{1.6}$$
>
> At a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of 1, where $\beta= 0$, the partial likelihood is 0.0417. At a hazard ratio of 2, where $\beta= {\operatorname{log}\mathopen{}\left\{2\right\}\mathclose{}}$, it is 0.0556. So a hazard ratio of 2 fits these four subjects better than a hazard ratio of 1. [Figure 1.1](#fig-cox-four-partial-lik) marks both values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(cox_four_values) +
> >   ggplot2::aes(x = beta, y = partial_lik) +
> >   ggplot2::geom_function(fun = cox_four_partial_lik) +
> >   ggplot2::geom_point(size = 2) +
> >   ggplot2::xlim(-3, 5) +
> >   ggplot2::labs(
> >     x = "Log hazard ratio (exposed vs. unexposed)",
> >     y = "Partial likelihood"
> >   )
> > ```
> >
> > [![Partial likelihood against the coefficient from -3 to 5. The curve rises from near 0 to a single peak a little below 0.06 and falls back toward 0. A dot at 0 is at about 0.042, and a dot at 0.69 is at about 0.056.](fitting-proportional-hazards-models_files/figure-revealjs/cox-four-partial-lik-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/cox-four-partial-lik-plot-1.png "Figure 1.1: Partial likelihood of the log hazard ratio for the four subjects in Table 1.1. The dots are at hazard ratios of 1 and 2.")
> >
> > Figure 1.1: [Partial likelihood](#def-ph-partial-lik) of the [log hazard ratio](../chapters/proportional-hazards-models.llms.md#def-loghaz) for the four subjects in [Table 1.1](#tbl-cox-four). The dots are at [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of 1 and 2.

> **NOTE:**
>
> **Theorem 1.1 (The partial likelihood depends on the follow-up times only through their order)** Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ holds, with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) that do not change over time. Suppose also that $K$ subjects have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), all at different times. Any two of the other subjects may have the same [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time. Let $\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$ be the [partial likelihood](#def-ph-partial-lik).
>
> Let $g$ be a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) that keeps every two times in their order, so that an earlier time $s < t$ has a smaller value $g(s) < g(t)$. Replace the follow-up time $\tilde{T}_k$ of every subject by $g(\tilde{T}_k)$, and let $\mathcal{L}^*_g\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$ be the partial likelihood of the new [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The two partial likelihoods are equal at every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$:
>
> $$\mathcal{L}^*_g\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = \mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \tag{1.7}$$

> **NOTE:**
>
> *Proof*. First, we compare the [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event). Let $t_1, \dots, t_K$ be the old [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event), in increasing order. The new event times are $g(t_1), \dots, g(t_K)$. They are also in increasing order, and the subject who has the event at $g(t_i)$ is still subject $(i)$.
>
> Next, we compare the [risk sets](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set). Let $\mathcal{R}_g\mathopen{}\left(s\right)\mathclose{}$ be the risk set of the new [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) at time $s$. Since $g$ keeps the order of the times, $g(\tilde{T}_k) \ge g(t_i)$ [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) $\tilde{T}_k \ge t_i$:
>
> $$\begin{aligned}
> \mathcal{R}_g\mathopen{}\left(g(t_i)\right)\mathclose{}
> &= \mathopen{}\left\{k: g(\tilde{T}_k) \ge g(t_i)\right\}\mathclose{}
> && \text{(definition of the risk set)}
> \\
> &= \mathopen{}\left\{k: \tilde{T}_k \ge t_i\right\}\mathclose{}
> && (g \text{ keeps the order)}
> \\
> &= {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}
> && \text{(definition of the risk set)}
> \end{aligned}
> \tag{1.8}$$
>
> Finally, we compare the [partial likelihood contributions](#def-ph-partial-lik-contribution). The [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}$ do not involve the times, so each new [contribution](#def-ph-partial-lik-contribution) equals the old one:
>
> $$\begin{aligned}
> \frac{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}{\sum_{k \in \mathcal{R}_g\mathopen{}\left(g(t_i)\right)\mathclose{}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> &= \frac{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> && \text{(the risk sets are equal)}
> \\
> &= \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> && \text{(definition of the contribution)}
> \end{aligned}
> \tag{1.9}$$
>
> The [partial likelihoods](#def-ph-partial-lik) are the products of these $K$ equal contributions, so they are equal.

> **NOTE:**
>
> **Example 1.3 (Survival with ovarian cancer, in days and in ranks)**
>
> The `ovarian` [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) in the `survival` package follows 26 women with ovarian cancer for 59 to 1,227 days. Twelve of them died, all on different days. We fit a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with age as its only [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), twice:
>
> - with the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time in days;
> - with the rank of the follow-up time, from 1 for the shortest to 26 for the longest.
>
> Show R code
>
> ``` downlit
> ovarian_ranks <- survival::ovarian |>
>   dplyr::mutate(time_rank = rank(futime))
> fit_days <- survival::coxph(
>   survival::Surv(futime, fustat) ~ age,
>   data = ovarian_ranks
> )
> fit_ranks <- survival::coxph(
>   survival::Surv(time_rank, fustat) ~ age,
>   data = ovarian_ranks
> )
> coef(fit_days)
> #>     age 
> #> 0.16162
> coef(fit_ranks)
> #>     age 
> #> 0.16162
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > order_table_names <- c(
> >   "Time", "Coefficient", "Standard error", "Log partial likelihood"
> > )
> > list(Days = fit_days, Ranks = fit_ranks) |>
> >   purrr::map(
> >     \(fit) {
> >       tibble::tibble(
> >         estimate = coef(fit)[["age"]],
> >         variance = vcov(fit)[["age", "age"]],
> >         loglik = fit$loglik[[2]]
> >       )
> >     }
> >   ) |>
> >   dplyr::bind_rows(.id = "time") |>
> >   dplyr::mutate(se = sqrt(variance), .before = loglik) |>
> >   dplyr::select(-variance) |>
> >   knitr::kable(
> >     digits = 4,
> >     col.names = order_table_names
> >   )
> > ```
> >
> > | Time  | Coefficient | Standard error | Log partial likelihood |
> > |:------|------------:|---------------:|-----------------------:|
> > | Days  |      0.1616 |         0.0497 |               -27.8381 |
> > | Ranks |      0.1616 |         0.0497 |               -27.8381 |
> >
> > Table 1.2: [Estimated coefficient](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of age, its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error), and the largest [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [partial likelihood](#def-ph-partial-lik), for two ways to record the time
>
> Both ways to record the time give the same numbers in [Table 1.2](#tbl-ph-order-only), as [Theorem 1.1](#thm-ph-order-only) says: the ranks keep the women in the order of their follow-up times. Kleinbaum and Klein make the same comparison with two small data sets [\[3, p. 130\]](#ref-kleinbaum2012survival).
>
> A [parametric survival model](../chapters/parametric-survival-models.llms.md) uses the lengths of the times too, so in general it gives two different [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

To prove that this partial likelihood is free of the baseline hazard, we first assemble a chain of general discretized-likelihood building blocks — used only by this proof, so we develop them here rather than in the [Intro to Survival Analysis](../chapters/intro-to-survival-analysis.llms.md) chapter. One piece carries over from the [Nonparametric Survival Analysis](../chapters/nonparametric-survival-analysis.llms.md) chapter: the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) $q_j(\tau)$. From it we build its [first-order approximation](#def-first-order-interval-fail-prob), the [censored-data likelihood](#lem-censored-lik), the [exact discretized survival factor](#lem-surv-discretized), the [per-interval likelihood factor](#def-interval-lik-factor), and the [likelihood regrouped by interval](#lem-lik-by-interval):

> **NOTE:**
>
> **Definition 1.3 (First-order interval failure probability)**
>
> Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j$ be the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of subject $j$. The **first-order interval failure probability** of subject $j$ at time $\tau$ is the subject’s [conditional hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) at $\tau$ times the width $\Delta t$ of the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) [\[2, p. 27\]](#ref-klein2003survival):
>
> $$q^*_j(\tau) \stackrel{\text{def}}{=}{{\mathbb{h}}\mathopen{}\left(\tau \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> \tag{1.10}$$

> **NOTE:**
>
> **Example 1.4 (First-order interval failure probability for a constant hazard)**
>
> As in the [example of an exact interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#exm-interval-fail-prob), suppose that subject $j$ has a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.1 per year, and consider the half-year [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $[4.0,\, 4.5)$. The [first-order interval failure probability](#def-first-order-interval-fail-prob) at year 4 is:
>
> $$\begin{aligned}
> q^*_j(4.0)
> &= {{\mathbb{h}}\mathopen{}\left(4.0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> && \text{(definition of } q^*_j \text{)}
> \\
> &= 0.1 \cdot 0.5
> && \text{(substitute the hazard and the width)}
> \\
> &= 0.05
> && \text{(multiply)}
> \end{aligned}
> \tag{1.11}$$

> **NOTE:**
>
> **Lemma 1.1 (The first-order probability approximates the interval failure probability)** Suppose that $T_j$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), and that [censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring). For a small [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) width $\Delta t$, the [first-order interval failure probability](#def-first-order-interval-fail-prob) $q^*_j(\tau)$ approximates the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) $q_j(\tau)$:
>
> $$q_j(\tau) \approx q^*_j(\tau)
> \tag{1.12}$$

> **NOTE:**
>
> *Proof*. The [conditional hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) is the [limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) of the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) per unit of time [\[2, p. 27\]](#ref-klein2003survival):
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(\tau \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> &= \lim_{\Delta t \to 0} \frac{{{\Pr\mathopen{}\left(T_j \in [\tau,\, \tau + \Delta t) \mid T_j \ge \tau\right)\mathclose{}}}}{\Delta t}
> \\ &\quad \text{(hazard as a limit)}
> \\
> &= \lim_{\Delta t \to 0} \frac{q_j(\tau)}{\Delta t}
> \\ &\quad \text{(non-informative censoring)}
> \end{aligned}
> \tag{1.13}$$
>
> So for a small width $\Delta t$:
>
> $$\begin{aligned}
> \frac{q_j(\tau)}{\Delta t}
> &\approx {{\mathbb{h}}\mathopen{}\left(\tau \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> && \text{(close to the limit)}
> \\
> q_j(\tau)
> &\approx {{\mathbb{h}}\mathopen{}\left(\tau \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> && \text{(multiply both sides by } \Delta t \text{)}
> \\
> &= q^*_j(\tau)
> && \text{(definition of } q^*_j \text{)}
> \end{aligned}
> \tag{1.14}$$

> **NOTE:**
>
> **Example 1.5 (First-order approximation versus the exact value)** At a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.1 per year and a width of half a year, the [exact probability](../chapters/nonparametric-survival-analysis.llms.md#exm-interval-fail-prob) is $q_j(4.0) \approx 0.0488$, and [Example 1.4](#exm-first-order-interval-fail-prob) gives the approximation $q^*_j(4.0) = 0.05$. The approximation is about 0.0012 too large, which is 2.5% of the exact value.
>
> The [Taylor series](https://morrison-lab.github.io/mds/calculus-taylor-series.html#def-taylor-series) of the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) shows where this [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) comes from. The exact value is $1 - {\operatorname{exp}\mathopen{}\left\{-q^*_j(4.0)\right\}\mathclose{}}$, whose expansion begins:
>
> $$1 - {\operatorname{exp}\mathopen{}\left\{-q^*_j(4.0)\right\}\mathclose{}} = q^*_j(4.0) - \frac{{\mathopen{}\left(q^*_j(4.0)\right)\mathclose{}}^{2}}{2} + \cdots
> \tag{1.15}$$
>
> The approximation keeps only the first term. The next term is the largest one that it drops, and it is 0.00125 here.
>
> [Figure 1.2](#fig-first-order-interval-fail) compares the two probabilities at other widths. They get closer as the width shrinks, so proofs that use this approximation become exact in the [limit](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) $\Delta t \to 0$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > yearly_hazard <- 0.1
> > widths <- seq(0, 5, by = 0.05)
> > exact_probs <- 1 - exp(-yearly_hazard * widths)
> > exact <- tibble::tibble(width = widths, prob = exact_probs, type = "Exact")
> > first_order <- tibble::tibble(
> >   width = widths,
> >   prob = yearly_hazard * widths,
> >   type = "First-order"
> > )
> >
> > exact |>
> >   dplyr::bind_rows(first_order) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = width, y = prob, colour = type, linetype = type) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::labs(
> >     x = "Interval width (years)",
> >     y = "Failure probability",
> >     colour = NULL,
> >     linetype = NULL
> >   )
> > ```
> >
> > [![Line graph of failure probability against interval width from 0 to 5 years. The first-order line is straight and reaches 0.5 at a width of 5 years. The exact curve bends below it and reaches about 0.39. The two agree closely for widths below one year. ](fitting-proportional-hazards-models_files/figure-revealjs/plot-first-order-interval-fail-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/plot-first-order-interval-fail-1.png "Figure 1.2: Interval failure probability and its first-order approximation, at a constant hazard of 0.1 per year.")
> >
> > Figure 1.2: [Interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) and its [first-order approximation](#def-first-order-interval-fail-prob), at a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.1 per year.

> **NOTE:**
>
> **Lemma 1.2 (The survival function at a grid time is a product over the grid intervals)** Suppose that $T_j$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), and that [censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring). Divide time into [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) of width $\Delta t$, starting at time 0. Let $q_j(\tau)$ be the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) of subject $j$ for the interval that starts at $\tau$. Then the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at a start time $t$ is the product of the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of surviving each earlier interval:
>
> $${{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}} = \prod_{{\mathopen{}\left\{\tau:\ \tau < t\right\}\mathclose{}}} \mathopen{}\left(1 - q_j(\tau)\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.16}$$

> **NOTE:**
>
> *Proof*. Let $m$ be the number of [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) before $t$. Their start times are $\tau_l \stackrel{\text{def}}{=}l\,\Delta t$, for $l$ from 0 to $m - 1$. Let $\tau_m \stackrel{\text{def}}{=}t$, the end of the last one. Condition every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) on the subject’s [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j$. The probability of surviving interval $l$ is:
>
> $$\begin{aligned}
> 1 - q_j(\tau_l)
> &= 1 - {{\Pr\mathopen{}\left(T_j \in [\tau_l,\, \tau_{l+1}) \mid j \in {\mathcal{R}\mathopen{}\left(\tau_l\right)\mathclose{}}\right)\mathclose{}}}
> \\ &\quad \text{(definition of } q_j \text{)}
> \\
> &= 1 - {{\Pr\mathopen{}\left(T_j \in [\tau_l,\, \tau_{l+1}) \mid T_j \ge \tau_l\right)\mathclose{}}}
> \\ &\quad \text{(non-informative censoring)}
> \\
> &= {{\Pr\mathopen{}\left(T_j \ge \tau_{l+1} \mid T_j \ge \tau_l\right)\mathclose{}}}
> \\ &\quad \text{(complement rule)}
> \\
> &= {{\Pr\mathopen{}\left(T_j > \tau_{l+1} \mid T_j > \tau_l\right)\mathclose{}}}
> \\ &\quad \text{(} T_j \text{ is continuous)}
> \\
> &= \frac{{{\mathbb{S}\mathopen{}\left(\tau_{l+1} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(\tau_l \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}
> \\ &\quad \text{(conditional survival)}
> \end{aligned}
> \tag{1.17}$$
>
> The last step uses the [ratio formula for conditional survival](../chapters/nonparametric-survival-analysis.llms.md#lem-cond-surv-ratio). Multiply these factors over all $m$ intervals:
>
> $$\begin{aligned}
> \prod_{l=0}^{m-1} \mathopen{}\left(1 - q_j(\tau_l)\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> &= \prod_{l=0}^{m-1} \frac{{{\mathbb{S}\mathopen{}\left(\tau_{l+1} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(\tau_l \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}
> \\ &\quad \text{(each factor is a ratio)}
> \\
> &= \frac{{{\mathbb{S}\mathopen{}\left(\tau_1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(\tau_0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}} \cdots \frac{{{\mathbb{S}\mathopen{}\left(\tau_m \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(\tau_{m-1} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}
> \\ &\quad \text{(write out the product)}
> \\
> &= \frac{{{\mathbb{S}\mathopen{}\left(\tau_m \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(\tau_0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}
> \\ &\quad \text{(divide by the terms in between)}
> \\
> &= \frac{{{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}{{{\mathbb{S}\mathopen{}\left(0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}
> \\ &\quad \text{(} \tau_m = t \text{ and } \tau_0 = 0 \text{)}
> \\
> &= {{\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}
> \\ &\quad \text{(survival past time 0 is certain)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Example 1.6 (Survival to 18 months in three half-year steps)** Suppose that subject $j$ has a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.1 per year. Divide time into half-year [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval). Three intervals start before year 1.5: at years 0, 0.5, and 1.0.
>
> The hazard is constant, so the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of surviving each interval is the same as in the [example of an exact interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#exm-interval-fail-prob):
>
> $$\begin{aligned}
> 1 - q_j(\tau)
> &= 1 - {\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}}\right)\mathclose{}}
> && \text{(substitute } q_j(\tau) \text{)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}}
> && \text{(simplify)}
> \\
> &\approx 0.9512
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.19}$$
>
> [Lemma 1.2](#lem-surv-discretized) multiplies the three factors:
>
> $$\begin{aligned}
> {\mathbb{S}\mathopen{}\left(1.5 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> &= {\mathopen{}\left(1 - q_j(0)\right)\mathclose{}} \cdot{\mathopen{}\left(1 - q_j(0.5)\right)\mathclose{}} \cdot{\mathopen{}\left(1 - q_j(1.0)\right)\mathclose{}}
> \\ &\quad \text{(product over the intervals)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{-0.05\right\}\mathclose{}}
> \\ &\quad \text{(substitute each factor)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-0.15\right\}\mathclose{}}
> \\ &\quad \text{(add the exponents)}
> \\
> &\approx 0.8607
> \\ &\quad \text{(arithmetic)}
> \end{aligned}
> \tag{1.20}$$
>
> The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) of a constant hazard, ${\operatorname{exp}\mathopen{}\left\{-0.1\, t\right\}\mathclose{}}$, has the same value at $t = 1.5$. In [Figure 1.3](#fig-surv-discretized), the grid product stays on the curve.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > factor_text <- sprintf("\u00d7 %.3f", grid_factor)
> > grid_marks <-
> >   tibble::tibble(step = 0:3) |>
> >   dplyr::mutate(
> >     years = step / 2,
> >     surv = grid_factor^step,
> >     text = dplyr::if_else(step == 0, "", factor_text)
> >   )
> > ggplot(grid_marks) +
> >   aes(x = years, y = surv) +
> >   geom_function(fun = \(t) exp(-0.1 * t), xlim = 0:1 * 2) +
> >   geom_point(size = 2) +
> >   geom_text(aes(label = text), hjust = -0.2, vjust = -0.6) +
> >   ylim(0.75, 1) +
> >   labs(x = "Time (years)", y = "Survival probability")
> > ```
> >
> > [![A curve that falls from 1 at year 0 to about 0.82 at year 2. Four marks lie on it, at years 0, 0.5, 1, and 1.5. Text beside each of the last three says: times 0.951.](fitting-proportional-hazards-models_files/figure-revealjs/surv-discretized-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/surv-discretized-plot-1.png "Figure 1.3: Survival function for a constant hazard of 0.1 per year, with marks at the grid times. The text is the factor that multiplies the value at the previous mark.")
> >
> > Figure 1.3: [Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.1 per year, with marks at the grid times. The text is the factor that multiplies the value at the previous mark.

> **NOTE:**
>
> *Remark 1.1* (Times between grid times). If a time $t$ falls inside an [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), the product in [Lemma 1.2](#lem-surv-discretized) gives the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) at a nearby grid time. As the width $\Delta t$ goes to 0, that grid time approaches $t$. The survival function has no jumps, because $T_j$ is a [continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv), so the product [converges](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) to ${\mathbb{S}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}$.

> **NOTE:**
>
> **Lemma 1.3 (The likelihood of censored data is a product of survival and hazard values)** For each of $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) subjects, let $Y_j \stackrel{\text{def}}{=}{\min\mathopen{}\left(T_j, C_j\right)\mathclose{}}$ be the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time, and let $D_j \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(T_j \le C_j\right)\mathclose{}}$ be the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of an observed failure. Suppose that [censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring), given the [covariate vectors](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j$. Leave out the factors that depend only on the times $C_j$. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is a product with one value of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for each subject and one value of the [conditional hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) for each observed failure [\[2, p. 77\]](#ref-klein2003survival):
>
> $$\mathcal{L}= \prod_{j=1}^{n} {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\, {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}
> \tag{1.21}$$

> **NOTE:**
>
> *Proof*. The section on [likelihood with censoring](../chapters/intro-to-survival-analysis.llms.md#sec-likelihood-with-censoring) gives the factor for subject $j$. A subject who fails contributes the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf), and a [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subject contributes the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn):
>
> $$\begin{aligned}
> \mathcal{L}_j
> &= {\mathbb{f}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{1 - D_j}
> \\ &\quad \text{(likelihood with censoring)}
> \\
> &= \mathopen{}\left[{{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right]\mathclose{}^{D_j}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{1 - D_j}
> \\ &\quad \text{(density as hazard times survival)}
> \\
> &= {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{1 - D_j}
> \\ &\quad \text{(power of a product)}
> \\
> &= {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}
> \\ &\quad \text{(add the exponents)}
> \end{aligned}
> \tag{1.22}$$
>
> The second step uses the [relationship between hazard, density, and survival](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv). The subjects are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is the product of these factors:
>
> $$\mathcal{L}= \prod_{j=1}^{n} \mathcal{L}_j
> \tag{1.23}$$
>
> Substitute [Equation 1.22](#eq-obs-lik-contribution) into [Equation 1.23](#eq-obs-lik-independent) to get [Equation 1.21](#eq-obs-lik).

> **NOTE:**
>
> **Example 1.7 (A two-subject likelihood)**
>
> Suppose that subject 1 fails at year 3 and subject 2 is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at year 5. In the notation of [Lemma 1.3](#lem-censored-lik), $(Y_1, D_1) = (3, 1)$ and $(Y_2, D_2) = (5, 0)$. The [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is:
>
> $$\begin{aligned}
> \mathcal{L}
> &= {\mathbb{S}\mathopen{}\left(3 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1\right)\mathclose{}}\, {{\mathbb{h}}\mathopen{}\left(3 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1\right)\mathclose{}}^{1} \cdot{\mathbb{S}\mathopen{}\left(5 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}\, {{\mathbb{h}}\mathopen{}\left(5 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}^{0}
> && \text{(censored-data likelihood)}
> \\
> &= \underbrace{{\mathbb{S}\mathopen{}\left(3 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1\right)\mathclose{}}\, {{\mathbb{h}}\mathopen{}\left(3 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1\right)\mathclose{}}}_{\text{subject 1 fails}}
> \cdot
> \underbrace{{\mathbb{S}\mathopen{}\left(5 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}}_{\text{subject 2 is censored}}
> && \text{(powers 1 and 0)}
> \end{aligned}
> \tag{1.24}$$
>
> The subject who fails contributes a value of the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) and a value of the [hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard). The censored subject contributes only a value of the survival function.

> **NOTE:**
>
> **Definition 1.4 (Per-interval likelihood factor)**
>
> Consider the grid [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at time $\tau$, and the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}$. Let $q_m(\tau)$ be the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) of subject $m$. The **per-interval likelihood factor** at $\tau$ is a product with one factor for each member of the risk set. The factor of subject $m$ is $q_m(\tau)$ if the subject has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) during the interval, and $1 - q_m(\tau)$ if not:
>
> $$\mathcal{L}_\tau
> \stackrel{\text{def}}{=}\prod_{m \in {\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}}
> \begin{cases}
> q_m(\tau), & T_m \in [\tau,\, \tau + \Delta t),\\[2pt]
> 1 - q_m(\tau), & \text{otherwise}
> \end{cases}
> \tag{1.25}$$

> **NOTE:**
>
> **Example 1.8 (Per-interval factor for a three-subject risk set)**
>
> Suppose that the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at time $\tau$ is ${\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}} = {\mathopen{}\left\{1, 2, 3\right\}\mathclose{}}$. Subject 2 has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) during the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at $\tau$, and subjects 1 and 3 do not. Then the [per-interval likelihood factor](#def-interval-lik-factor) is:
>
> $$\mathcal{L}_\tau = {\mathopen{}\left(1 - q_1(\tau)\right)\mathclose{}} \cdot q_2(\tau) \cdot{\mathopen{}\left(1 - q_3(\tau)\right)\mathclose{}}
> \tag{1.26}$$
>
> Subjects 1 and 3 each contribute the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of having no event, and subject 2 contributes the probability of having one.

> **NOTE:**
>
> **Lemma 1.4 (The likelihood is approximately a product of per-interval factors)** Suppose that the conditions of [Lemma 1.3](#lem-censored-lik) and [Lemma 1.2](#lem-surv-discretized) hold, that every [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time $Y_j$ is a grid time, and that the width $\Delta t$ is small. Let $t_{\max}$ be the longest follow-up time. Leave out the factors that depend only on $\Delta t$. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is approximately the product of the [per-interval likelihood factors](#def-interval-lik-factor) over the grid times up to $t_{\max}$:
>
> $$\mathcal{L}\approx \prod_{{\mathopen{}\left\{\tau:\ \tau \le t_{\max}\right\}\mathclose{}}} \mathcal{L}_\tau
> \tag{1.27}$$

> **NOTE:**
>
> *Proof*. [Lemma 1.1](#lem-first-order-interval-fail-approx) approximates the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) at $Y_j$:
>
> $$q_j(Y_j) \approx {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> \tag{1.28}$$
>
> Divide both sides by $\Delta t$:
>
> $${{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} \approx \frac{q_j(Y_j)}{\Delta t}
> \tag{1.29}$$
>
> Rewrite each subject’s factor in [Equation 1.21](#eq-obs-lik):
>
> $$\begin{aligned}
> \mathcal{L}
> &= \prod_{j=1}^{n} {{\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}\, {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}
> && \text{(censored-data likelihood)}
> \\
> &= \prod_{j=1}^{n} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ \tau < Y_j\right\}\mathclose{}}} \mathopen{}\left(1 - q_j(\tau)\right)\mathclose{}\right]\mathclose{} {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(survival over the grid)}
> \\
> &\approx \prod_{j=1}^{n} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ \tau < Y_j\right\}\mathclose{}}} \mathopen{}\left(1 - q_j(\tau)\right)\mathclose{}\right]\mathclose{} \mathopen{}\left(\frac{q_j(Y_j)}{\Delta t}\right)\mathclose{}^{D_j} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(first-order approximation)}
> \end{aligned}
> \tag{1.30}$$
>
> Leave out the factors of $\Delta t$:
>
> $$\mathcal{L}\approx \prod_{j=1}^{n} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ \tau < Y_j\right\}\mathclose{}}} \mathopen{}\left(1 - q_j(\tau)\right)\mathclose{}\right]\mathclose{} q_j(Y_j)^{D_j} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.31}$$
>
> Now match these factors to the [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval).
>
> - **Before** $Y_j$: subject $j$ contributes $1 - q_j(\tau)$ to each interval that starts before $Y_j$.
> - **At** $Y_j$, for a failure: if $D_j = 1$, the subject contributes $q_j(Y_j)$ to the interval that starts at $Y_j$.
> - **At** $Y_j$, for a [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subject: if $D_j = 0$, the subject is still in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $Y_j$ but has no factor in [Equation 1.31](#eq-lik-by-subject) for that interval. The factor $1 - q_j(Y_j)$ is close to 1, so multiply it in.
>
> Each subject now has one factor in each interval whose risk set contains the subject. No risk set after $t_{\max}$ has any members. Reorder the factors to put those from the same interval together:
>
> $$\begin{aligned}
> \mathcal{L}
> &\approx \prod_{{\mathopen{}\left\{\tau:\ \tau \le t_{\max}\right\}\mathclose{}}} \prod_{j \in {\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}}
> \begin{cases}
> q_j(\tau), & j \text{ fails in the interval}\\
> 1 - q_j(\tau), & \text{otherwise}
> \end{cases}
> \\ &\quad \text{(regroup)}
> \\
> &= \prod_{{\mathopen{}\left\{\tau:\ \tau \le t_{\max}\right\}\mathclose{}}} \mathcal{L}_\tau
> \\ &\quad \text{(definition of } \mathcal{L}_\tau \text{)}
> \end{aligned}
> \tag{1.32}$$

> **NOTE:**
>
> **Example 1.9 (Regrouping a two-subject likelihood)**
>
> Two subjects are [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at the start of two [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), at times 0 and 1. Subject 1 survives the first interval and fails in the second. Subject 2 survives both. Grouped by subject, as in [Equation 1.31](#eq-lik-by-subject), the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is:
>
> $$\mathcal{L}\approx
> \underbrace{{\mathopen{}\left(1 - q_1(0)\right)\mathclose{}}\, q_1(1)}_{\text{subject 1}}
> \cdot
> \underbrace{{\mathopen{}\left(1 - q_2(0)\right)\mathclose{}} {\mathopen{}\left(1 - q_2(1)\right)\mathclose{}}}_{\text{subject 2}}
> \tag{1.33}$$
>
> Grouped by interval, as in [Equation 1.27](#eq-lik-by-interval), it is:
>
> $$\mathcal{L}\approx
> \underbrace{{\mathopen{}\left(1 - q_1(0)\right)\mathclose{}} {\mathopen{}\left(1 - q_2(0)\right)\mathclose{}}}_{\mathcal{L}_0\text{: nobody fails}}
> \cdot
> \underbrace{q_1(1) {\mathopen{}\left(1 - q_2(1)\right)\mathclose{}}}_{\mathcal{L}_1\text{: subject 1 fails}}
> \tag{1.34}$$
>
> Both products have the same four factors in a different order.

> **NOTE:**
>
> *Remark 1.2* (Each interval has at most one failure). If no two subjects fail at the same time and the width $\Delta t$ is less than the smallest gap between two failure times, then each grid [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) contains at most one failure. Each [per-interval likelihood factor](#def-interval-lik-factor) then has at most one factor of the form $q_j(\tau)$.

Under the proportional-hazards model, the first-order interval failure probability splits into a shared baseline factor and a subject-specific [hazard ratio](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline):

> **NOTE:**
>
> **Corollary 1.1 (The first-order probability is a shared baseline factor times a hazard ratio)** Under the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model), the [first-order interval failure probability](#def-first-order-interval-fail-prob) is the product of a factor that every subject shares and the subject’s own [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline):
>
> $$q^*_j(\tau) = {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(\tau\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> \tag{1.35}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> q^*_j(\tau)
> &= {{\mathbb{h}}\mathopen{}\left(\tau \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> && \text{(definition of } q^*_j \text{)}
> \\
> &= {{{\mathbb{h}}_0}\mathopen{}\left(\tau\right)\mathclose{}}\,{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\,\Delta t
> && \text{(proportional hazards decomposition)}
> \\
> &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(\tau\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> && \text{(reorder the factors)}
> \end{aligned}
> \tag{1.36}$$
>
> The second step uses [Theorem: The hazard is the baseline hazard times the hazard factor](../chapters/proportional-hazards-models.llms.md#thm-ph-haz-decomp).

> **NOTE:**
>
> **Example 1.10 (First-order probability under the proportional hazards model)**
>
> Consider the half-year [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $[4.0,\, 4.5)$, with $\Delta t = 0.5$ years. Suppose that the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) at year 4 is 0.1 per year, and that subject $j$ has a [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) of 2. Then [Corollary 1.1](#cor-ph-first-order-interval-fail-prob) gives:
>
> $$\begin{aligned}
> q^*_j(4.0)
> &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(4.0\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> && \text{(baseline factor times hazard ratio)}
> \\
> &= {{\color{teal}{\mathopen{}\left(0.1 \cdot 0.5\right)\mathclose{}}}} \cdot{{\color{red}{2}}}
> && \text{(substitute the values)}
> \\
> &= {{\color{teal}{0.05}}} \cdot{{\color{red}{2}}}
> && \text{(multiply)}
> \\
> &= 0.10
> && \text{(multiply)}
> \end{aligned}
> \tag{1.37}$$
>
> The definition gives the same answer. The subject’s own [hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) is ${{\mathbb{h}}\mathopen{}\left(4.0 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} = 0.1 \cdot 2$, or 0.2 per year, and 0.2 per year times half a year is 0.10.

We then build up to the partial likelihood through a chain of proportional-hazards lemmas: the [single-subject failure probability](#lem-ph-single-subj-fail) and the two factors of each event ([*whether*](#lem-ph-whether-failure) a failure occurs and [*which*](#lem-ph-which-subject) subject it is), and finally the assembly that cancels the baseline hazard.

> **NOTE:**
>
> **Lemma 1.5 (The failure probability of one subject is a shared factor times a hazard ratio)** Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) holds, and that the conditions of [Lemma 1.1](#lem-first-order-interval-fail-approx) hold for subject $j$. For a small [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) width $\Delta t$, the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) of subject $j$ at time $t_i$ is approximately the product of a factor that every subject shares and the subject’s [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline):
>
> $$q_j(t_i) \approx {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> \tag{1.38}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> q_j(t_i)
> &\approx q^*_j(t_i)
> && \text{(first-order approximation)}
> \\
> &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> && \text{(shared factor times hazard ratio)}
> \end{aligned}
> \tag{1.39}$$
>
> The first step uses [Lemma 1.1](#lem-first-order-interval-fail-approx), and the second uses [Corollary 1.1](#cor-ph-first-order-interval-fail-prob).

> **NOTE:**
>
> **Example 1.11 (Failure probabilities in a three-subject risk set)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) holds. At year 4:
>
> - the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) is ${\mathcal{R}\mathopen{}\left(4\right)\mathclose{}} = {\mathopen{}\left\{1, 2, 3\right\}\mathclose{}}$;
> - subject 2 fails;
> - the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is ${{{\mathbb{h}}_0}\mathopen{}\left(4\right)\mathclose{}} = 0.1$ per year.
>
> The grid [intervals](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) are half a year wide, $\Delta t = 0.5$. The shared factor in [Equation 1.38](#eq-ph-single-subj) is then:
>
> $$\begin{aligned}
> {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(4\right)\mathclose{}}\,\Delta t}}}
> &= 0.1 \cdot 0.5
> && \text{(substitute the values)}
> \\
> &= 0.05
> && \text{(multiply)}
> \end{aligned}
> \tag{1.40}$$
>
> [Table 1.3](#tbl-ph-single-subj-fail) multiplies this factor by each subject’s [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline).
>
> > **NOTE:**
> >
> > | Subject $j$ | [Hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline), ${{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}$ | [Interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob), $q_j(4)$ |
> > |:--:|:--:|:--:|
> > | 1 | 1 | about 0.05 |
> > | 2 | 2 | about 0.10 |
> > | 3 | 3 | about 0.15 |
> >
> > Table 1.3: Approximate [interval failure probabilities](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) at year 4 for three subjects.

> **NOTE:**
>
> **Definition 1.5 (Risk-set score total)**
>
> The **risk-set score total** at [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $t_i$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) ${{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}$ over the subjects $k$ in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$:
>
> $$S_i \stackrel{\text{def}}{=}\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \tag{1.41}$$

> **NOTE:**
>
> **Example 1.12 (Risk-set score total in the three-subject risk set)**
>
> In [Example 1.11](#exm-ph-single-subj-fail), the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at year 4 is ${\mathcal{R}\mathopen{}\left(4\right)\mathclose{}} = {\mathopen{}\left\{1, 2, 3\right\}\mathclose{}}$. The [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) of subjects 1, 2, and 3 are 1, 2, and 3. The [risk-set score total](#def-ph-risk-set-score) is:
>
> $$\begin{aligned}
> {{\color{red}{S_i}}}
> &= {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1\right)\mathclose{}}}}} + {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}}}} + {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_3\right)\mathclose{}}}}}
> && \text{(definition of } S_i \text{)}
> \\
> &= 1 + 2 + 3
> && \text{(substitute the risk scores)}
> \\
> &= 6
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.42}$$

> **NOTE:**
>
> **Lemma 1.6 (The probability of one failure is a shared factor times the risk-set score total)** Suppose that the conditions of [Lemma 1.5](#lem-ph-single-subj-fail) hold for each subject in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$. Suppose also that, given the risk set, the subjects’ failures are [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind). Let $N_{t_i}$ be the number of failures in the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at $t_i$. For a small width $\Delta t$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of exactly one failure is approximately the shared factor times the [risk-set score total](#def-ph-risk-set-score):
>
> $${{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}} \approx {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}
> \tag{1.43}$$

> **NOTE:**
>
> *Proof*. Exactly one subject fails when some member $k$ of the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) fails and no other member does. The [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) for different $k$ are [disjoint](https://morrison-lab.github.io/pds/probability-basics.html#def-mutually-exclusive), so their [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) add:
>
> $${{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> = \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} q_k(t_i) \prod_{\substack{m \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\\ m \ne k}} \mathopen{}\left(1 - q_m(t_i)\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.44}$$
>
> The products use the [conditional independence](https://morrison-lab.github.io/pds/independence.html#def-cind). In [Equation 1.38](#eq-ph-single-subj), each $q_m(t_i)$ is approximately a multiple of $\Delta t$. The probability that no other member fails is therefore close to 1:
>
> $$\prod_{\substack{m \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\\ m \ne k}} \mathopen{}\left(1 - q_m(t_i)\right)\mathclose{} = 1 - {O\mathopen{}\left(\Delta t\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.45}$$
>
> Replace each of these products by 1:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> &\approx \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} q_k(t_i)
> \\ &\quad \text{(products close to 1)}
> \\
> &\approx \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \\ &\quad \text{(single-subject failure probability)}
> \\
> &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \\ &\quad \text{(factor out the shared factor)}
> \\
> &= {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}
> \\ &\quad \text{(definition of } S_i \text{)}
> \end{aligned}
> \tag{1.46}$$
>
> The first step leaves out terms of size ${O\mathopen{}\left((\Delta t)^2\right)\mathclose{}}$.

> **NOTE:**
>
> **Example 1.13 (One failure in the three-subject risk set)** Continue [Example 1.11](#exm-ph-single-subj-fail), with shared factor 0.05 and [risk-set score total](#def-ph-risk-set-score) ${{\color{red}{S_i}}} = 6$ (from [Example 1.12](#exm-ph-risk-set-score)). [Lemma 1.6](#lem-ph-whether-failure) gives:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(N_4 = 1 \mid{\mathcal{R}\mathopen{}\left(4\right)\mathclose{}}\right)\mathclose{}}}
> &\approx {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(4\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}
> && \text{(shared factor times score total)}
> \\
> &= {{\color{teal}{0.05}}} \cdot{{\color{red}{6}}}
> && \text{(substitute the values)}
> \\
> &= 0.30
> && \text{(multiply)}
> \end{aligned}
> \tag{1.47}$$
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) in [Equation 1.44](#eq-ph-one-failure-sum), with the [interval failure probabilities](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) from [Table 1.3](#tbl-ph-single-subj-fail), is 0.247. [Figure 1.4](#fig-ph-whether-failure) shows that the two numbers get closer as the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) gets shorter. For an interval of one month, the sum is 0.0485 and the approximation is 0.05.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > approximation <- "Shared factor times score total"
> > full_sum <- "Sum over the three subjects"
> > ggplot() +
> >   geom_function(
> >     aes(colour = approximation, linetype = approximation),
> >     fun = \(width) 0.6 * width
> >   ) +
> >   geom_function(
> >     aes(colour = full_sum, linetype = full_sum),
> >     fun = one_failure_prob
> >   ) +
> >   xlim(0, 0.5) +
> >   labs(
> >     x = "Interval width (years)",
> >     y = "Probability of exactly one failure",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two curves against interval width from 0 to 0.5 years. Both start at 0. The approximation is a straight line that reaches 0.30. The full sum bends below it and reaches about 0.25.](fitting-proportional-hazards-models_files/figure-revealjs/ph-whether-failure-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/ph-whether-failure-plot-1.png "Figure 1.4: Probability that exactly one of three subjects fails in an interval, by the width of the interval. The hazards are 0.1, 0.2, and 0.3 per year.")
> >
> > Figure 1.4: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that exactly one of three subjects fails in an [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), by the width of the interval. The [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) are 0.1, 0.2, and 0.3 per year.

> **NOTE:**
>
> **Lemma 1.7 (The probability of an event is a “which subject” factor times a “whether” factor)** Subject $(i)$ is the one who fails at time $t_i$. Let $A_i$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that subject $(i)$ fails in the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at $t_i$, and let $N_{t_i}$ be the number of failures in that interval. Given the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that subject $(i)$ is the only one who fails has two factors:
>
> $${{\Pr\mathopen{}\left(A_i \cap {\mathopen{}\left\{N_{t_i} = 1\right\}\mathclose{}} \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> = \underbrace{{{\Pr\mathopen{}\left(A_i \mid N_{t_i} = 1,\, {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}}_{\text{which subject fails}}
> \cdot
> \underbrace{{{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}}_{\text{whether one fails}}
> \tag{1.48}$$

> **NOTE:**
>
> *Proof*. Let $B \stackrel{\text{def}}{=}{\mathopen{}\left\{N_{t_i} = 1\right\}\mathclose{}}$. Let $C$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$ is ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$.
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A_i \cap B \mid C\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(A_i \cap B \cap C\right)\mathclose{}}}{{\Pr\mathopen{}\left(C\right)\mathclose{}}}
> && \text{(definition)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A_i \cap B \cap C\right)\mathclose{}}}{{\Pr\mathopen{}\left(B \cap C\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(B \cap C\right)\mathclose{}}}{{\Pr\mathopen{}\left(C\right)\mathclose{}}}
> && \text{(insert } {\Pr\mathopen{}\left(B \cap C\right)\mathclose{}} \text{)}
> \\
> &= {{\Pr\mathopen{}\left(A_i \mid B \cap C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(B \mid C\right)\mathclose{}}}
> && \text{(definition, twice)}
> \end{aligned}
> \tag{1.49}$$
>
> The first and last steps use the [definition of conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob).

> **NOTE:**
>
> *Remark 1.3* (The left side is simpler without ties). The left side of [Equation 1.48](#eq-ph-chain-rule) requires every other subject to survive the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval). In a model where two subjects never fail in the same interval, the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A_i$ already includes that requirement, and the left side is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of $A_i$ alone.

> **NOTE:**
>
> **Example 1.14 (Splitting the probability that subject 2 fails)**
>
> Continue [Example 1.11](#exm-ph-single-subj-fail), in which subject 2 fails at year 4. [Table 1.3](#tbl-ph-single-subj-fail) gives the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) of subject 2, about 0.10. The other two subjects probably survive the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval), so the left side of [Equation 1.48](#eq-ph-chain-rule) is also about 0.10. The “whether” factor is about 0.30 (from [Example 1.13](#exm-ph-whether-failure)). Solve [Equation 1.48](#eq-ph-chain-rule) for the “which subject” factor:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A_i \mid N_4 = 1,\, {\mathcal{R}\mathopen{}\left(4\right)\mathclose{}}\right)\mathclose{}}}
> &= \frac{{{\Pr\mathopen{}\left(A_i \cap {\mathopen{}\left\{N_4 = 1\right\}\mathclose{}} \mid{\mathcal{R}\mathopen{}\left(4\right)\mathclose{}}\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(N_4 = 1 \mid{\mathcal{R}\mathopen{}\left(4\right)\mathclose{}}\right)\mathclose{}}}}
> \\ &\quad \text{(divide by the "whether" factor)}
> \\
> &\approx \frac{0.10}{0.30}
> \\ &\quad \text{(substitute the values)}
> \\
> &= \frac{1}{3}
> \\ &\quad \text{(simplify)}
> \end{aligned}
> \tag{1.50}$$

> **NOTE:**
>
> **Lemma 1.8 (The partial likelihood contribution approximates the “which subject” factor)** Suppose that the conditions of [Lemma 1.6](#lem-ph-whether-failure) hold. Let $A_i$ and $N_{t_i}$ be as in [Lemma 1.7](#lem-ph-event-chain-rule). For a small width $\Delta t$, the “which subject” factor is approximately the [partial likelihood contribution](#def-ph-partial-lik-contribution) of time $t_i$:
>
> $${{\Pr\mathopen{}\left(A_i \mid N_{t_i} = 1,\, {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}} \approx \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \tag{1.51}$$

> **NOTE:**
>
> *Proof*. First find the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that subject $(i)$ is the only one who fails:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A_i \cap {\mathopen{}\left\{N_{t_i} = 1\right\}\mathclose{}} \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> &= q_{(i)}(t_i) \prod_{\substack{m \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\\ m \ne (i)}} \mathopen{}\left(1 - q_m(t_i)\right)\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution --> <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(independence)}
> \\
> &\approx q_{(i)}(t_i) % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(close to 1)}
> \\
> &\approx {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(single-subject failure probability)}
> \end{aligned}
> \tag{1.52}$$
>
> The second step uses [Equation 1.45](#eq-ph-survivors-product), and the third uses [Lemma 1.5](#lem-ph-single-subj-fail).
>
> Now solve [Equation 1.48](#eq-ph-chain-rule) for the “which subject” factor:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A_i \mid N_{t_i} = 1,\, {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> &= \frac{{{\Pr\mathopen{}\left(A_i \cap {\mathopen{}\left\{N_{t_i} = 1\right\}\mathclose{}} \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}}
> \\ &\quad \text{(divide by "whether")}
> \\
> &\approx \frac{{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(substitute both factors)}
> \\
> &= \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(divide by the shared factor)}
> \\
> &= \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(definition of } \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{1.53}$$
>
> The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) comes from [Equation 1.52](#eq-ph-only-failure), and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) comes from [Lemma 1.6](#lem-ph-whether-failure).

> **NOTE:**
>
> *Remark 1.4* (The baseline hazard and the interval width cancel). The [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}$ and the width $\Delta t$ appear in the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) and in the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator), and they cancel algebraically. The [partial likelihood contribution](#def-ph-partial-lik-contribution) therefore depends on neither one.

> **NOTE:**
>
> **Example 1.15 (The partial likelihood contribution of year 4)**
>
> Continue [Example 1.11](#exm-ph-single-subj-fail), in which subject 2 fails at year 4. The [risk-set score total](#def-ph-risk-set-score) is ${{\color{red}{S_i}}} = 6$ (from [Example 1.12](#exm-ph-risk-set-score)). The [partial likelihood contribution](#def-ph-partial-lik-contribution) of year 4 is:
>
> $$\begin{aligned}
> \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> &= \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_2\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}
> && \text{(subject 2 fails)}
> \\
> &= \frac{2}{6}
> && \text{(substitute the values)}
> \\
> &= \frac{1}{3}
> && \text{(simplify)}
> \end{aligned}
> \tag{1.54}$$
>
> This value matches [Equation 1.50](#eq-exm-ph-chain-rule), but the calculation uses neither the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) nor the [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) width.

[Theorem 1.2](#thm-ph-factored-lik) combines the pieces.

> **NOTE:**
>
> **Theorem 1.2 (The likelihood is approximately the partial likelihood times a factor that contains the baseline hazard)** Suppose that the conditions of [Lemma 1.4](#lem-lik-by-interval) and [Lemma 1.6](#lem-ph-whether-failure) hold, and that each grid [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) contains at most one failure. Let $t_1, \dots, t_K$ be the failure times, let $t_{\max}$ be the longest [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time, and let $N_\tau$ be the number of failures in the interval that starts at $\tau$, for each grid time $\tau$ up to $t_{\max}$. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is approximately the product of the [partial likelihood](#def-ph-partial-lik) and a factor that contains the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard):
>
> $$\mathcal{L}\approx \underbrace{\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}}_{\text{kept}}
> \cdot
> \underbrace{\mathopen{}\left[\prod_{i=1}^{K} {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}\right]\mathclose{}
> \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ N_\tau = 0\right\}\mathclose{}}} \prod_{m \in {\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}} \mathopen{}\left(1 - q_m(\tau)\right)\mathclose{}\right]\mathclose{}}_{\text{dropped}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.55}$$

> **NOTE:**
>
> *Proof*. The [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at $t_i$ has one failure, of subject $(i)$. Its [per-interval likelihood factor](#def-interval-lik-factor) is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that subject $(i)$ is the only one who fails:
>
> $$\begin{aligned}
> \mathcal{L}_{t_i}
> &= q_{(i)}(t_i) \prod_{\substack{m \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\\ m \ne (i)}} \mathopen{}\left(1 - q_m(t_i)\right)\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution --> <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(one failure)}
> \\
> &= {{\Pr\mathopen{}\left(A_i \cap {\mathopen{}\left\{N_{t_i} = 1\right\}\mathclose{}} \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> && \text{(independence)}
> \\
> &= {{\Pr\mathopen{}\left(A_i \mid N_{t_i} = 1,\, {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(N_{t_i} = 1 \mid{\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}\right)\mathclose{}}}
> && \text{(chain rule)}
> \\
> &\approx \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \cdot{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}
> && \text{(both factors)}
> \end{aligned}
> \tag{1.56}$$
>
> The third step uses [Lemma 1.7](#lem-ph-event-chain-rule). The fourth step uses [Lemma 1.8](#lem-ph-which-subject) and [Lemma 1.6](#lem-ph-whether-failure). Klein and Moeschberger form the same [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of probabilities [\[2, p. 257\]](#ref-klein2003survival).
>
> An interval with no failure has one factor for each survivor:
>
> $$\mathcal{L}_\tau = \prod_{m \in {\mathcal{R}\mathopen{}\left(\tau\right)\mathclose{}}} \mathopen{}\left(1 - q_m(\tau)\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{1.57}$$
>
> Now separate the $K$ intervals with a failure from the others:
>
> $$\begin{aligned}
> \mathcal{L}
> &\approx \prod_{{\mathopen{}\left\{\tau:\ \tau \le t_{\max}\right\}\mathclose{}}} \mathcal{L}_\tau
> \\ &\quad \text{(product over intervals)}
> \\
> &= \mathopen{}\left[\prod_{i=1}^{K} \mathcal{L}_{t_i}\right]\mathclose{} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ N_\tau = 0\right\}\mathclose{}}} \mathcal{L}_\tau\right]\mathclose{}
> \\ &\quad \text{(separate the intervals)}
> \\
> &\approx \mathopen{}\left[\prod_{i=1}^{K} \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \cdot{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}\right]\mathclose{} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ N_\tau = 0\right\}\mathclose{}}} \mathcal{L}_\tau\right]\mathclose{}
> \\ &\quad \text{(substitute } \mathcal{L}_{t_i} \text{)}
> \\
> &= \mathopen{}\left[\prod_{i=1}^{K} \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}\right]\mathclose{} \mathopen{}\left[\prod_{i=1}^{K} {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}\right]\mathclose{} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ N_\tau = 0\right\}\mathclose{}}} \mathcal{L}_\tau\right]\mathclose{}
> \\ &\quad \text{(split the product)}
> \\
> &= \mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \mathopen{}\left[\prod_{i=1}^{K} {{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}\,\Delta t}}}\;{{\color{red}{S_i}}}\right]\mathclose{} \mathopen{}\left[\prod_{{\mathopen{}\left\{\tau:\ N_\tau = 0\right\}\mathclose{}}} \mathcal{L}_\tau\right]\mathclose{}
> \\ &\quad \text{(definition of } \mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{1.58}$$
>
> The first step uses [Lemma 1.4](#lem-lik-by-interval). Substitute [Equation 1.57](#eq-ph-no-failure-interval-factor) in the last product to get [Equation 1.55](#eq-ph-factored-lik).

> **NOTE:**
>
> **Example 1.16 (The kept and dropped factors at year 4)**
>
> Continue [Example 1.11](#exm-ph-single-subj-fail). The [interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) that starts at year 4 contributes two factors to [Equation 1.55](#eq-ph-factored-lik):
>
> - The kept factor is $\mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = 1/3$ (from [Example 1.15](#exm-ph-which-subject)).
> - The dropped factor is about 0.30 (from [Example 1.13](#exm-ph-whether-failure)).
>
> Their product is about 0.10, the [interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) of subject 2. Now double the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard), from 0.1 to 0.2 per year. The approximation of the dropped factor doubles to 0.60, but the kept factor is still $1/3$.

> **NOTE:**
>
> *Remark 1.5* (The dropped factor also depends on the coefficients). The dropped factor in [Equation 1.55](#eq-ph-factored-lik) contains every appearance of the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard). It also depends on the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, through the [risk-set score totals](#def-ph-risk-set-score) and the survivors’ factors. Dropping it loses the information about $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in *when* the subjects fail. The [partial likelihood](#def-ph-partial-lik) keeps the information in *which* subject fails each time.

> **NOTE:**
>
> *Remark 1.6* (The partial likelihood is not an ordinary likelihood). The [partial likelihood](#def-ph-partial-lik) is not the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the whole [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at one failure time depends on who failed or was [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) earlier. Inference still treats the partial likelihood “as a usual [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik)” [\[2, p. 253\]](#ref-klein2003survival). With many subjects, the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that [maximize](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) it have an approximate [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [\[2, p. 254\]](#ref-klein2003survival).

We maximize this partial likelihood numerically with respect to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ (which determines $\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right\}\mathclose{}}$). When there are tied event times some adjustments are needed, but the likelihood is similar. The [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) never enters, so we obtain $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ without [estimating](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ${{\mathbb{h}}_0}$.

**Stage 2: estimating the baseline hazard.** Once we have the [coefficient estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}= \mathopen{}\left(\hat{\beta}_{1}, \ldots, \hat{\beta}_{p}\right)\mathclose{}$ — and hence $\widehat{\Delta\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}$ and ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ — the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) is [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) by the [Breslow estimator](#def-breslow-baseline-cuhaz-est) [\[4\]](#ref-breslow1975analysis):

> **NOTE:**
>
> **Definition 1.6 (Breslow estimator of the baseline cumulative hazard, Breslow’s estimator)**
>
> Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model). For each distinct [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $t_i$ in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> - $d_i$ is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at $t_i$;
> - ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ is the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$, the subjects still [under observation](../chapters/nonparametric-survival-analysis.llms.md#def-delayed-entry-risk-set) just before $t_i$;
> - ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}$ is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of subject $k$ at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$.
>
> The **Breslow estimator**, also called **Breslow’s estimator**, is the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ that adds up, over the event times up to and including $t$, the number of events divided by the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) risk score of the risk set [\[2, p. 283\]](#ref-klein2003survival):
>
> $${{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}}}} \stackrel{\text{def}}{=}
> \sum_{t_i \le t} \frac{d_i}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}}
> \tag{1.59}$$

> **NOTE:**
>
> **Example 1.17 (Breslow estimator with two event times)** At the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ of the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector), four subjects have the [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) 1, 2, 3, and 4. Subject 4 has the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in year 2, and subject 2 has it in year 4. Subjects 1 and 3 are [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) in year 5.
>
> All four subjects are in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) in year 2, and subject 4 has left it by year 4. The [Breslow estimate](#def-breslow-baseline-cuhaz-est) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) in year 4 is:
>
> $$\begin{aligned}
> {{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(4\right)\mathclose{}}}}}
> &= \frac{1}{{{\color{red}{1}}} + {{\color{red}{2}}} + {{\color{red}{3}}} + {{\color{red}{4}}}} + \frac{1}{{{\color{red}{1}}} + {{\color{red}{2}}} + {{\color{red}{3}}}}
> && \text{(one event at each time)}
> \\
> &= \frac{1}{{{\color{red}{10}}}} + \frac{1}{{{\color{red}{6}}}}
> && \text{(add the risk scores)}
> \\
> &\approx 0.267
> && \text{(add the fractions)}
> \end{aligned}
> \tag{1.60}$$
>
> [Figure 1.5](#fig-breslow-baseline-cuhaz-est) shows the estimate at every time. It jumps at the two event times and stays the same between them.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > breslow_two_events <- tibble::tribble(
> >   ~year, ~events, ~total_score,
> >   0, 0, 10,
> >   2, 1, 10,
> >   4, 1, 6,
> >   5, 0, 4
> > ) |>
> >   dplyr::mutate(
> >     jump = events / total_score,
> >     cuhaz = cumsum(jump)
> >   )
> > ggplot2::ggplot(breslow_two_events) +
> >   ggplot2::aes(x = year, y = cuhaz) +
> >   ggplot2::geom_step() +
> >   ggplot2::labs(
> >     x = "Years",
> >     y = "Estimated baseline\ncumulative hazard"
> >   )
> > ```
> >
> > [![A step function of the estimated baseline cumulative hazard against years. It is 0 until year 2, 0.100 from year 2, and 0.267 from year 4 to year 5.](fitting-proportional-hazards-models_files/figure-revealjs/breslow-two-events-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/breslow-two-events-plot-1.png "Figure 1.5: Breslow estimate of the baseline cumulative hazard from four subjects, two of whom have events, in years 2 and 4")
> >
> > Figure 1.5: [Breslow estimate](#def-breslow-baseline-cuhaz-est) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) from four subjects, two of whom have [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), in years 2 and 4

Several other [estimators](https://morrison-lab.github.io/sds/estimation.html#def-estimator) have also been proposed. The rest of this section derives the [Breslow estimator](#def-breslow-baseline-cuhaz-est) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).

> **NOTE:**
>
> **Lemma 1.9 (The censored-data likelihood is a product of baseline and covariate factors)** Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) holds, and that the conditions of [Lemma 1.3](#lem-censored-lik) hold. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ and the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) ${{\mathbb{h}}_0}$ is:
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{h}}_0}\right)\mathclose{}}
> = \prod_{j=1}^{n}
> \mathopen{}\left[{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right]\mathclose{}^{D_j}
> {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> \tag{1.61}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{h}}_0}\right)\mathclose{}}
> &= \prod_{j=1}^{n} {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {{\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}
> \\ &\quad \text{(censored-data likelihood)}
> \\
> &= \prod_{j=1}^{n} {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\, {\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(survival formula)}
> \\
> &= \prod_{j=1}^{n} \mathopen{}\left[{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right]\mathclose{}^{D_j} {\operatorname{exp}\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(split the hazard)}
> \\
> &= \prod_{j=1}^{n} \mathopen{}\left[{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right]\mathclose{}^{D_j} {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> \\ &\quad \text{(split } {\mathbb{H}}\text{)}
> \end{aligned}
> \tag{1.62}$$
>
> The second step uses the [survival function in terms of the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz). The third step uses the [proportional hazards decomposition](../chapters/proportional-hazards-models.llms.md#thm-ph-haz-decomp), and the last uses the [cumulative hazard factorization](../chapters/proportional-hazards-models.llms.md#thm-ph-cuhaz).

> **NOTE:**
>
> **Example 1.18 (Likelihood of one failure and one censored subject)**
>
> Suppose that the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) is constant, ${{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}} = 0.1$ per year, so the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) is ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}} = 0.1\,t$. Two subjects are followed:
>
> - Subject 1 has [hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) 1 and is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at year 5.
> - Subject 2 has hazard ratio versus baseline 2 and fails at year 4.
>
> [Lemma 1.9](#lem-ph-censored-lik) gives:
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{h}}_0}\right)\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{0.5}}} \cdot{{\color{red}{1}}}\right\}\mathclose{}} \cdot\mathopen{}\left({{\color{teal}{0.1}}} \cdot{{\color{red}{2}}}\right)\mathclose{} {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{0.4}}} \cdot{{\color{red}{2}}}\right\}\mathclose{}}
> && \text{(substitute the values)}
> \\
> &= 0.2\, {\operatorname{exp}\mathopen{}\left\{-1.3\right\}\mathclose{}}
> && \text{(collect the factors)}
> \\
> &\approx 0.0545
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.63}$$
>
> Only the subject who fails contributes a [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), $0.1 \cdot 2$.

> **NOTE:**
>
> **Lemma 1.10 (A jump between the event times lowers the likelihood or leaves it the same)** Let ${{\mathbb{H}}_0}$ be a [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) that starts at 0, never decreases, and can jump. Let $\Delta{{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ be the size of its jump at time $t$. In [Equation 1.61](#eq-ph-breslow-full-lik), replace the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) by the jump:
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{H}}_0}\right)\mathclose{}}
> = \prod_{j=1}^{n}
> \mathopen{}\left[{{\color{teal}{\Delta{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right]\mathclose{}^{D_j}
> {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> \tag{1.64}$$
>
> Let $t_1, \dots, t_K$ be the distinct [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times. Keep only the jumps at these times, ${\mathbb{h}}_{0i} = \Delta{{{\mathbb{H}}_0}\mathopen{}\left(t_i\right)\mathclose{}}$:
>
> $${{\color{teal}{\tilde{{\mathbb{H}}}_0(t)}}} \stackrel{\text{def}}{=}\sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} {{\color{teal}{{\mathbb{h}}_{0i}}}}
> \tag{1.65}$$
>
> Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) of the step function $\tilde{{\mathbb{H}}}_0$ is at least as large as that of ${{\mathbb{H}}_0}$:
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \tilde{{\mathbb{H}}}_0\right)\mathclose{}} \ge {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{H}}_0}\right)\mathclose{}}
> \tag{1.66}$$

> **NOTE:**
>
> *Proof*. Compare the two factors of each subject $j$ in [Equation 1.64](#eq-ph-breslow-jump-lik).
>
> - **The jump factor is the same.** If $D_j = 1$, then $Y_j$ is one of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times, and $\tilde{{\mathbb{H}}}_0$ keeps the jump of ${{\mathbb{H}}_0}$ there. If $D_j = 0$, both jump factors are 1.
> - **The [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) factor is at least as large.** A [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) that starts at 0 and never decreases is at least the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of its jumps so far:
>
> $${{\color{teal}{\tilde{{\mathbb{H}}}_0(Y_j)}}} \le {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}
> \tag{1.67}$$
>
> The [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) is positive, so [Equation 1.67](#eq-ph-breslow-step-below) gives:
>
> $${\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{\tilde{{\mathbb{H}}}_0(Y_j)}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> \ge {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> \tag{1.68}$$
>
> Multiply over the subjects to get [Equation 1.66](#eq-ph-breslow-jump-ineq).

> **NOTE:**
>
> *Remark 1.7* (The likelihood has no maximum without the jumps). Without the jumps $\Delta{{\mathbb{H}}_0}$, the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) in [Equation 1.61](#eq-ph-breslow-full-lik) has no [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum). A tall, narrow spike in ${{\mathbb{h}}_0}$ at an event time makes ${{{\mathbb{h}}_0}\mathopen{}\left(t_i\right)\mathclose{}}$ as large as we like, while the area under the spike, and so ${{\mathbb{H}}_0}$, stays small. The jump $\Delta{{{\mathbb{H}}_0}\mathopen{}\left(t_i\right)\mathclose{}}$ cannot grow without also raising ${{\mathbb{H}}_0}$.

> **NOTE:**
>
> **Example 1.19 (Removing a jump at year 3)** Subjects 1, 2, 3, and 4 have [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) 1, 2, 3, and 4. Subject 4 fails at year 2, and subject 2 fails at year 4. Subjects 1 and 3 are [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at year 5.
>
> Suppose that ${{\mathbb{H}}_0}$ jumps by 0.10 at year 2, by 0.05 at year 3, and by 0.15 at year 4. No subject fails at year 3, so the step function $\tilde{{\mathbb{H}}}_0$ leaves out that jump ([Figure 1.6](#fig-ph-breslow-point-mass)). Subjects 1, 2, and 3 are still followed after year 3. Their three [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) factors change, and the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) is:
>
> $$\begin{aligned}
> \frac{{\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \tilde{{\mathbb{H}}}_0\right)\mathclose{}}}{{\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\mathbb{H}}_0}\right)\mathclose{}}}
> &= {\operatorname{exp}\mathopen{}\left\{{{\color{teal}{0.05}}} \cdot{{\color{red}{1}}}\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{{{\color{teal}{0.05}}} \cdot{{\color{red}{2}}}\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{{{\color{teal}{0.05}}} \cdot{{\color{red}{3}}}\right\}\mathclose{}}
> \\ &\quad \text{(divide out the equal factors)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{0.30\right\}\mathclose{}}
> \\ &\quad \text{(add the exponents)}
> \\
> &\approx 1.35
> \\ &\quad \text{(arithmetic)}
> \end{aligned}
> \tag{1.69}$$
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > with_extra_jump <- "With the jump at year 3"
> > event_jumps_only <- "Jumps at the event times only"
> > jump_curves <-
> >   tibble::tribble(
> >     ~curve, ~years, ~jump,
> >     with_extra_jump, 0, 0,
> >     with_extra_jump, 2, 0.10,
> >     with_extra_jump, 3, 0.05,
> >     with_extra_jump, 4, 0.15,
> >     with_extra_jump, 5, 0,
> >     event_jumps_only, 0, 0,
> >     event_jumps_only, 2, 0.10,
> >     event_jumps_only, 4, 0.15,
> >     event_jumps_only, 5, 0
> >   ) |>
> >   dplyr::mutate(cuhaz = cumsum(jump), .by = curve)
> > ggplot(jump_curves) +
> >   aes(x = years, y = cuhaz, colour = curve, linetype = curve) +
> >   geom_step() +
> >   labs(
> >     x = "Time (years)",
> >     y = "Baseline cumulative hazard",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two step functions against years. Both jump to 0.10 at year 2. One also jumps by 0.05 at year 3, and stays 0.05 above the other after that. At year 4 they reach 0.30 and 0.25.](fitting-proportional-hazards-models_files/figure-revealjs/ph-breslow-point-mass-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/ph-breslow-point-mass-plot-1.png "Figure 1.6: Two baseline cumulative hazards with the same jumps at the two event times.  Subjects fail at years 2 and 4.")
> >
> > Figure 1.6: Two [baseline cumulative hazards](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) with the same jumps at the two event times. Subjects fail at years 2 and 4.

> **NOTE:**
>
> **Lemma 1.11 (The likelihood of a step function has one factor for each event time)** Suppose that the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) is a step function with jumps ${\mathbb{h}}_{01}, \dots, {\mathbb{h}}_{0K}$ at the distinct [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times $t_1, \dots, t_K$. Suppose also that only one subject, subject $(i)$, fails at each time $t_i$. Then the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) in [Equation 1.64](#eq-ph-breslow-jump-lik) is a product over the event times, where $S_i$ is the [risk-set score total](#def-ph-risk-set-score):
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {\mathbb{h}}_{01}, \dots, {\mathbb{h}}_{0K}\right)\mathclose{}}
> = \prod_{i=1}^{K}
> {{\color{teal}{{\mathbb{h}}_{0i}}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}\;{\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{S_i}}}\right\}\mathclose{}}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \tag{1.70}$$

> **NOTE:**
>
> *Proof*. **The jump factors.** A [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) subject contributes the factor 1. The subject who fails at $t_i$ contributes ${{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}$:
>
> $$\prod_{j=1}^{n} \mathopen{}\left[{{\color{teal}{\Delta{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right]\mathclose{}^{D_j}
> = \prod_{i=1}^{K} {{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \tag{1.71}$$
>
> **The [survival](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) factors.** Their [exponents](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) add up to minus this [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation):
>
> $$\begin{aligned}
> \sum_{j=1}^{n} {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}}\,{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> &= \sum_{j=1}^{n} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}} \sum_{{\mathopen{}\left\{i:\ t_i \le Y_j\right\}\mathclose{}}} {{\color{teal}{{\mathbb{h}}_{0i}}}}
> && \text{(add the jumps)}
> \\
> &= \sum_{i=1}^{K} {{\color{teal}{{\mathbb{h}}_{0i}}}} \sum_{{\mathopen{}\left\{j:\ Y_j \ge t_i\right\}\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> && \text{(swap the order)}
> \\
> &= \sum_{i=1}^{K} {{\color{teal}{{\mathbb{h}}_{0i}}}} \sum_{j \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> && \text{(definition of } {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}} \text{)}
> \\
> &= \sum_{i=1}^{K} {{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{S_i}}}
> && \text{(definition of } S_i \text{)}
> \end{aligned}
> \tag{1.72}$$
>
> A subject who is censored exactly at $t_i$ is in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$.
>
> The [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of a sum is a product of exponentials:
>
> $${\operatorname{exp}\mathopen{}\left\{-\sum_{i=1}^{K} {{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{S_i}}}\right\}\mathclose{}}
> = \prod_{i=1}^{K} {\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{S_i}}}\right\}\mathclose{}}
> \tag{1.73}$$
>
> Multiply [Equation 1.71](#eq-ph-breslow-hazard-product) by [Equation 1.73](#eq-ph-breslow-exp-sum) to get [Equation 1.70](#eq-ph-breslow-profile-lik).

> **NOTE:**
>
> **Example 1.20 (Likelihood of two jumps)**
>
> Continue [Example 1.19](#exm-ph-breslow-point-mass). The [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) times are $t_1 = 2$ and $t_2 = 4$.
>
> - At year 2, all four subjects are in the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), and the [risk-set score total](#def-ph-risk-set-score) is $S_1 = 1 + 2 + 3 + 4$, or 10. Subject 4, with [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) 4, fails.
> - At year 4, subjects 1, 2, and 3 are in the risk set, and the risk-set score total is $S_2 = 1 + 2 + 3$, or 6. Subject 2, with risk score 2, fails.
>
> [Lemma 1.11](#lem-ph-breslow-profile-lik) gives the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik):
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {\mathbb{h}}_{01}, {\mathbb{h}}_{02}\right)\mathclose{}}
> = \mathopen{}\left[{{\color{teal}{{\mathbb{h}}_{01}}}} \cdot{{\color{red}{4}}} \cdot{\operatorname{exp}\mathopen{}\left\{-{{\color{red}{10}}}\,{{\color{teal}{{\mathbb{h}}_{01}}}}\right\}\mathclose{}}\right]\mathclose{}
> \mathopen{}\left[{{\color{teal}{{\mathbb{h}}_{02}}}} \cdot{{\color{red}{2}}} \cdot{\operatorname{exp}\mathopen{}\left\{-{{\color{red}{6}}}\,{{\color{teal}{{\mathbb{h}}_{02}}}}\right\}\mathclose{}}\right]\mathclose{}
> \tag{1.74}$$

> **NOTE:**
>
> **Lemma 1.12 (The best jump is one divided by the risk-set score total)** Suppose that the conditions of [Lemma 1.11](#lem-ph-breslow-profile-lik) hold, and that $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is given. Then these jumps [maximize](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) in [Equation 1.70](#eq-ph-breslow-profile-lik), where $S_i$ is the [risk-set score total](#def-ph-risk-set-score):
>
> $${{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}} = \frac{1}{{{\color{red}{S_i}}}}
> \tag{1.75}$$

> **NOTE:**
>
> *Proof*. Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of [Equation 1.70](#eq-ph-breslow-profile-lik):
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {\mathbb{h}}_{01}, \dots, {\mathbb{h}}_{0K}\right)\mathclose{}}
> = \sum_{i=1}^{K} \mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{{\color{teal}{{\mathbb{h}}_{0i}}}}\right\}\mathclose{}} - {{\color{teal}{{\mathbb{h}}_{0i}}}}\,{{\color{red}{S_i}}}\right\}\mathclose{}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \tag{1.76}$$
>
> Each jump appears in only one term, so [maximize](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the terms separately. The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) with respect to ${\mathbb{h}}_{0i}$ is:
>
> $$\frac{\partial}{\partial {\mathbb{h}}_{0i}} {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {\mathbb{h}}_{01}, \dots, {\mathbb{h}}_{0K}\right)\mathclose{}} = \frac{1}{{{\color{teal}{{\mathbb{h}}_{0i}}}}} - {{\color{red}{S_i}}}
> \tag{1.77}$$
>
> Set the derivative to 0:
>
> $$\begin{aligned}
> \frac{1}{{{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}} - {{\color{red}{S_i}}}
> &= 0
> && \text{(derivative at the maximum)}
> \\
> \frac{1}{{{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}}
> &= {{\color{red}{S_i}}}
> && \text{(add } S_i \text{ to both sides)}
> \\
> {{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}
> &= \frac{1}{{{\color{red}{S_i}}}}
> && \text{(take reciprocals)}
> \end{aligned}
> \tag{1.78}$$
>
> The [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) is negative:
>
> $$\frac{\partial}{\partial {\mathbb{h}}_{0i}} \mathopen{}\left(\frac{1}{{{\color{teal}{{\mathbb{h}}_{0i}}}}} - {{\color{red}{S_i}}}\right)\mathclose{} = -\frac{1}{{{\color{teal}{{\mathbb{h}}_{0i}}}}^2}
> \tag{1.79}$$
>
> So the solution is a [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum).

> **NOTE:**
>
> **Example 1.21 (The best jumps for two event times)** Continue [Example 1.20](#exm-ph-breslow-profile-lik), with [risk-set score totals](#def-ph-risk-set-score) $S_1 = 10$ and $S_2 = 6$. [Lemma 1.12](#lem-ph-breslow-mle) gives the jump at year 2:
>
> $$\begin{aligned}
> {{\color{teal}{\hat{{\mathbb{h}}}_{01}}}}
> &= \frac{1}{{{\color{red}{10}}}}
> && \text{(substitute } S_1 \text{)}
> \\
> &= 0.1
> && \text{(divide)}
> \end{aligned}
> \tag{1.80}$$
>
> The jump at year 4 is:
>
> $$\begin{aligned}
> {{\color{teal}{\hat{{\mathbb{h}}}_{02}}}}
> &= \frac{1}{{{\color{red}{6}}}}
> && \text{(substitute } S_2 \text{)}
> \\
> &\approx 0.167
> && \text{(divide)}
> \end{aligned}
> \tag{1.81}$$
>
> [Figure 1.7](#fig-ph-breslow-mle) shows the two factors of [Equation 1.74](#eq-exm-ph-breslow-profile-lik).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > year_2 <- "Year 2"
> > year_4 <- "Year 4"
> > best_jumps <- tibble::tribble(
> >   ~event_year, ~jump,
> >   year_2, 1 / 10,
> >   year_4, 1 / 6
> > )
> > ggplot() +
> >   geom_function(
> >     aes(colour = year_2, linetype = year_2),
> >     fun = \(jump) jump * 4 * exp(-10 * jump)
> >   ) +
> >   geom_function(
> >     aes(colour = year_4, linetype = year_4),
> >     fun = \(jump) jump * 2 * exp(-6 * jump)
> >   ) +
> >   geom_vline(
> >     aes(xintercept = jump, colour = event_year, linetype = event_year),
> >     data = best_jumps
> >   ) +
> >   xlim(0, 0.6) +
> >   labs(
> >     x = "Jump of the baseline cumulative hazard",
> >     y = "Likelihood factor",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two curves against jump size from 0 to 0.6. Each rises from 0 to a single peak and falls again. The curve for year 2 peaks at 0.1. The curve for year 4 peaks at about 0.167. A vertical line marks each peak.](fitting-proportional-hazards-models_files/figure-revealjs/ph-breslow-mle-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/ph-breslow-mle-plot-1.png "Figure 1.7: Likelihood factor of each event time, by the size of the jump.  The vertical lines mark the best jumps.")
> >
> > Figure 1.7: [Likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) factor of each event time, by the size of the jump. The vertical lines mark the best jumps.

> **NOTE:**
>
> **Theorem 1.3 (The Breslow estimator maximizes the likelihood when the coefficients are given)** Suppose that the conditions of [Lemma 1.11](#lem-ph-breslow-profile-lik) hold, and that $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is given. Then the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) that [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) in [Equation 1.64](#eq-ph-breslow-jump-lik) is the step function whose jumps are one divided by the [risk-set score totals](#def-ph-risk-set-score):
>
> $${{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}}}} = \sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} \frac{1}{{{\color{red}{S_i}}}}
> \tag{1.82}$$

> **NOTE:**
>
> *Proof*. First, [Lemma 1.10](#lem-ph-breslow-point-mass) says that a step function with jumps only at the event times has the largest [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik). Second, [Lemma 1.12](#lem-ph-breslow-mle) gives the jumps that make this likelihood largest. Add them up:
>
> $$\begin{aligned}
> {{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}}}}
> &= \sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} {{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}
> && \text{(add the jumps)}
> \\
> &= \sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}} \frac{1}{{{\color{red}{S_i}}}}
> && \text{(substitute the best jumps)}
> \end{aligned}
> \tag{1.83}$$
>
> Klein and Moeschberger give this [derivation](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-derivation) and cite Johansen for it [\[2, p. 258\]](#ref-klein2003survival), [\[5\]](#ref-johansen1983extension).

> **NOTE:**
>
> **Example 1.22 (The estimate at year 4)**
>
> Continue [Example 1.21](#exm-ph-breslow-mle). Both event times are at or before year 4, so [Theorem 1.3](#thm-breslow-maximizes) adds both jumps:
>
> $$\begin{aligned}
> {{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(4\right)\mathclose{}}}}}
> &= \frac{1}{{{\color{red}{10}}}} + \frac{1}{{{\color{red}{6}}}}
> && \text{(add the jumps)}
> \\
> &\approx 0.267
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.84}$$
>
> This number is the value of the [Breslow estimate](#def-breslow-baseline-cuhaz-est) in [Example 1.17](#exm-breslow-baseline-cuhaz-est).

> **NOTE:**
>
> *Remark 1.8* (Connection to the definition). At $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$, [Equation 1.82](#eq-breslow-maximizes) is the [Breslow estimator](#def-breslow-baseline-cuhaz-est) with one [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at each time, $d_i = 1$. With tied event times, the definition has the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) $d_i$ in the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) instead of 1 [\[2, p. 283\]](#ref-klein2003survival).

> **NOTE:**
>
> **Lemma 1.13 (The likelihood at the best jumps is a constant times the partial likelihood)** Suppose that the conditions of [Lemma 1.11](#lem-ph-breslow-profile-lik) hold. Substitute the best jumps from [Lemma 1.12](#lem-ph-breslow-mle) in the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik). The result is a constant times the [partial likelihood](#def-ph-partial-lik):
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \hat{{\mathbb{h}}}_{01}, \dots, \hat{{\mathbb{h}}}_{0K}\right)\mathclose{}} = \text{e}^{-K}\,\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \tag{1.85}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \hat{{\mathbb{h}}}_{01}, \dots, \hat{{\mathbb{h}}}_{0K}\right)\mathclose{}}
> &= \prod_{i=1}^{K} {{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}\;{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}\;{\operatorname{exp}\mathopen{}\left\{-{{\color{teal}{\hat{{\mathbb{h}}}_{0i}}}}\,{{\color{red}{S_i}}}\right\}\mathclose{}}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(product over times)}
> \\
> &= \prod_{i=1}^{K} \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}\;{\operatorname{exp}\mathopen{}\left\{-\frac{{{\color{red}{S_i}}}}{{{\color{red}{S_i}}}}\right\}\mathclose{}}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(substitute } 1/S_i \text{)}
> \\
> &= \prod_{i=1}^{K} \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}\;\text{e}^{-1}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(simplify)}
> \\
> &= \text{e}^{-K} \prod_{i=1}^{K} \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}  % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \\ &\quad \text{(collect the constants)}
> \\
> &= \text{e}^{-K}\,\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \\ &\quad \text{(definition of } \mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \text{)}
> \end{aligned}
> \tag{1.86}$$

> **NOTE:**
>
> *Remark 1.9* (The partial likelihood is a profile likelihood). The constant $\text{e}^{-K}$ in [Equation 1.85](#eq-ph-breslow-closes-loop) does not depend on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The same $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ therefore [maximizes](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) both sides. In this sense the [partial likelihood](#def-ph-partial-lik) is a [profile likelihood](https://morrison-lab.github.io/sds/mle-models.html#def-profile-loglik) for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$: for each value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) takes its best value.

> **NOTE:**
>
> **Example 1.23 (Both sides for two event times)**
>
> Continue [Example 1.21](#exm-ph-breslow-mle). Substitute the best jumps in [Equation 1.74](#eq-exm-ph-breslow-profile-lik):
>
> $$\begin{aligned}
> {\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, \hat{{\mathbb{h}}}_{01}, \hat{{\mathbb{h}}}_{02}\right)\mathclose{}}
> &= \mathopen{}\left[\frac{{{\color{red}{4}}}}{{{\color{red}{10}}}}\,\text{e}^{-1}\right]\mathclose{} \mathopen{}\left[\frac{{{\color{red}{2}}}}{{{\color{red}{6}}}}\,\text{e}^{-1}\right]\mathclose{}
> && \text{(substitute the best jumps)}
> \\
> &= \text{e}^{-2} \cdot\frac{{{\color{red}{4}}}}{{{\color{red}{10}}}} \cdot\frac{{{\color{red}{2}}}}{{{\color{red}{6}}}}
> && \text{(collect the constants)}
> \end{aligned}
> \tag{1.87}$$
>
> The two [fractions](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) are the [partial likelihood contributions](#def-ph-partial-lik-contribution) of years 2 and 4, so their product is the [partial likelihood](#def-ph-partial-lik) $\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$. The constant $\text{e}^{-2}$ matches [Lemma 1.13](#lem-ph-breslow-closes-loop) with $K = 2$.

# 2 Maximizing the partial likelihood

The [partial likelihood](#def-ph-partial-lik) has no closed-form [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) in general. Software maximizes its [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) with [Newton’s method](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson), which needs the gradient (the partial score) and the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian). Both [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) are [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the event times of summaries of the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set).

## 2.1 The log partial likelihood

> **NOTE:**
>
> **Theorem 2.1 (The log partial likelihood is a sum over the event times)** Suppose there are no tied event times. Then the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [Cox partial likelihood](#def-ph-partial-lik) is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) with one term per event time: the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the subject who fails, minus the logarithm of the [risk-set score total](#def-ph-risk-set-score):
>
> $$\ell^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} = \sum_{i=1}^{K} \mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \tag{2.1}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \ell^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}\right\}\mathclose{}}
> \\ &= {\operatorname{log}\mathopen{}\left\{\prod_{i=1}^{K} \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}\right\}\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(definitions of the partial likelihood and of } S_i \text{)}
> \\ &= \sum_{i=1}^{K} {\operatorname{log}\mathopen{}\left\{\frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}\right\}\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(logarithm of a product)}
> \\ &= \sum_{i=1}^{K} \mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(logarithm of a ratio)}
> \\ &= \sum_{i=1}^{K} \mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\color{red}{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}}}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(definition of the risk score)}
> \\ &= \sum_{i=1}^{K} \mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(the logarithm undoes the exponential)}
> \end{aligned}
> \tag{2.2}$$

> **NOTE:**
>
> **Example 2.1 (Log partial likelihood for four subjects)**
>
> In [Table 1.1](#tbl-cox-four), exposed subjects have [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) $\text{e}^{\beta}$, and unexposed subjects have risk score 1. At year 2, all four subjects are [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk). At year 4, B, C, and D are still at risk. At year 5, only C and D are. So the [risk-set score totals](#def-ph-risk-set-score) are
>
> $${{\color{red}{S_1}}} = 2 + 2\text{e}^{\beta},
> \quad {{\color{red}{S_2}}} = 2 + \text{e}^{\beta},
> \quad {{\color{red}{S_3}}} = 1 + \text{e}^{\beta}
> \tag{2.3}$$
>
> A and C are exposed and B is not. By [Theorem 2.1](#thm-ph-partial-loglik):
>
> $$\begin{aligned}
> \ell^*\mathopen{}\left(\beta\right)\mathclose{}
> &= \mathopen{}\left\{\beta- {\operatorname{log}\mathopen{}\left\{2 + 2\text{e}^{\beta}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad + \mathopen{}\left\{0 - {\operatorname{log}\mathopen{}\left\{2 + \text{e}^{\beta}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad + \mathopen{}\left\{\beta- {\operatorname{log}\mathopen{}\left\{1 + \text{e}^{\beta}\right\}\mathclose{}}\right\}\mathclose{}
> \end{aligned}
> \tag{2.4}$$

## 2.2 The partial score

> **NOTE:**
>
> **Definition 2.1 (Risk-set covariate mean)**
>
> The **risk-set covariate mean** at event time $t_i$ is the average of the [covariate vectors](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of the subjects [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at $t_i$, weighted by their [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) [\[6\]](#ref-wiktionary_covariate), [\[7\]](#ref-wiktionary_mean):
>
> $$\underbrace{{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}_{p \times 1} \stackrel{\text{def}}{=}
> \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}_{p \times 1}
> \tag{2.5}$$

In [Equation 2.5](#eq-ph-risk-set-mean), each [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) is multiplied by its subject’s [which-subject-fails probability](#lem-ph-which-subject). So the [risk-set covariate mean](#def-ph-risk-set-mean) is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) covariate vector of the subject who fails, given that one of the subjects [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) fails at that time.

> **NOTE:**
>
> **Example 2.2 (Risk-set covariate means for four subjects)**
>
> In [Example 2.1](#exm-ph-partial-loglik), only the exposed subjects [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) add to the weighted [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), so the [risk-set covariate mean](#def-ph-risk-set-mean) is the exposed subjects’ share of the [risk-set score total](#def-ph-risk-set-score):
>
> $${{\bar{x}}_{1}} = \frac{2\text{e}^{\beta}}{2 + 2\text{e}^{\beta}} = \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}},
> \quad {{\bar{x}}_{2}} = \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}},
> \quad {{\bar{x}}_{3}} = \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}
> \tag{2.6}$$
>
> If exposure has no effect ($\beta= 0$), the first mean is $1/2$, the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the four subjects who are exposed. If exposure doubles the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), it is $2/3$.

> **NOTE:**
>
> **Theorem 2.2 (The partial score is a sum of observed minus expected covariates)** Suppose there are no tied event times. Then the [gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) of the [log partial likelihood](#thm-ph-partial-loglik) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), over the event times, of the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) of the subject who fails minus the [risk-set covariate mean](#def-ph-risk-set-mean):
>
> $$\underbrace{\ell'^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}_{p \times 1}
> = {\sum_{i=1}^{K} \mathopen{}\left(\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}}_{p \times 1} - \underbrace{{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}_{p \times 1}\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \tag{2.7}$$

> **NOTE:**
>
> *Proof*. First, we [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of one [risk-set score total](#def-ph-risk-set-score):
>
> $$\begin{aligned}
> \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}
> &= \frac{1}{{{\color{red}{S_i}}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {{\color{red}{S_i}}}
> \\ &\quad \text{(chain rule)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \\ &\quad \text{(definition of } S_i \text{)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \\ &\quad \text{(derivative of a sum)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {{\color{red}{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}}}
> \\ &\quad \text{(definition of the risk score)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k
> \\ &\quad \text{(chain rule)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k
> \\ &\quad \text{(definition of the risk score)}
> \\ &= {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}
> \\ &\quad \text{(definition of the risk-set covariate mean)}
> \end{aligned}
> \tag{2.8}$$
>
> Next, we differentiate [Equation 2.1](#eq-ph-partial-loglik) term by term:
>
> $$\begin{aligned}
> \ell'^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \sum_{i=1}^{K} \mathopen{}\left\{\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(derivative of a sum)}
> \\ &= \sum_{i=1}^{K} \mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\operatorname{log}\mathopen{}\left\{{{\color{red}{S_i}}}\right\}\mathclose{}}\right\}\mathclose{} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(derivative of a linear function)}
> \\ &= \sum_{i=1}^{K} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \\ &\quad \text{(derivative of the log total)}
> \end{aligned}
> \tag{2.9}$$

> **NOTE:**
>
> **Example 2.3 (Estimating a log hazard ratio from four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four_hr <- (1 + sqrt(17)) / 2
> ```
>
> For the subjects in [Table 1.1](#tbl-cox-four), we substitute the [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) of the three subjects who fail (1, 0, and 1) and the [risk-set covariate means](#def-ph-risk-set-mean) in [Equation 2.6](#eq-cox-four-means) into [Theorem 2.2](#thm-ph-partial-score):
>
> $$\begin{aligned}
> \ell'^*(\beta)
> &= {\mathopen{}\left(1 - \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}\right)\mathclose{}}
> + {\mathopen{}\left(0 - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}\right)\mathclose{}}
> + {\mathopen{}\left(1 - \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}\right)\mathclose{}}
> \\ &\quad \text{(covariate minus risk-set mean, at each event time)}
> \\ &= 2 \mathopen{}\left(1 - \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}\right)\mathclose{}
> + {\mathopen{}\left(0 - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}\right)\mathclose{}}
> \\ &\quad \text{(add the two equal terms)}
> \\ &= 2 \mathopen{}\left(1 - \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}\right)\mathclose{}
> - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}
> \\ &\quad \text{(0 minus a number is its negative)}
> \\ &= 2 \mathopen{}\left(\frac{1 + \text{e}^{\beta}}{1 + \text{e}^{\beta}} - \frac{\text{e}^{\beta}}{1 + \text{e}^{\beta}}\right)\mathclose{}
> - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}
> \\ &\quad \text{(write 1 with the shared denominator)}
> \\ &= 2 \cdot\frac{1}{1 + \text{e}^{\beta}} - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}
> \\ &\quad \text{(subtract the numerators)}
> \\ &= \frac{2}{1 + \text{e}^{\beta}} - \frac{\text{e}^{\beta}}{2 + \text{e}^{\beta}}
> \\ &\quad \text{(multiply by 2)}
> \end{aligned}
> \tag{2.10}$$
>
> Next, we set this score to 0. Multiplying both sides by $\mathopen{}\left(1 + \text{e}^{\beta}\right)\mathclose{}\mathopen{}\left(2 + \text{e}^{\beta}\right)\mathclose{}$, which is positive, gives a [quadratic equation](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-equation) in $\text{e}^{\beta}$:
>
> $$\begin{aligned}
> 0 &= 2\mathopen{}\left(2 + \text{e}^{\beta}\right)\mathclose{} - \text{e}^{\beta}\mathopen{}\left(1 + \text{e}^{\beta}\right)\mathclose{}
> \\ &\quad \text{(multiply both sides by the two denominators)}
> \\ &= 4 + 2\text{e}^{\beta} - \text{e}^{\beta} - {\mathopen{}\left(\text{e}^{\beta}\right)\mathclose{}}^{2}
> \\ &\quad \text{(distribute)}
> \\ &= 4 + \text{e}^{\beta} - {\mathopen{}\left(\text{e}^{\beta}\right)\mathclose{}}^{2}
> \\ &\quad \text{(subtract the terms in } \text{e}^{\beta} \text{)}
> \end{aligned}
> \tag{2.11}$$
>
> According to the [quadratic formula](https://morrison-lab.github.io/mds/algebra-polynomials.html#thm-quadratic-formula), this equation has two [roots](https://morrison-lab.github.io/mds/algebra-complex.html#def-polynomial-root):
>
> $$\text{e}^{\beta} = \frac{1 \pm \sqrt{17}}{2}
> \tag{2.12}$$
>
> The root with the minus sign is negative, because $\sqrt{17} > 1$. An [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) is always positive, so the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is the other root:
>
> $$\text{e}^{\hat{\beta}} = \frac{1 + \sqrt{17}}{2} \approx 2.56
> \tag{2.13}$$
>
> So the estimate of the [log hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is 0.941. [Figure 2.1](#fig-cox-four) shows that the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [partial likelihood](#def-ph-partial-lik) peaks there.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cox_four_loglik <- function(beta) {
> >   2 * beta - log(2 + 2 * exp(beta)) - log(2 + exp(beta)) - log(1 + exp(beta))
> > }
> > ggplot2::ggplot() +
> >   ggplot2::geom_function(fun = cox_four_loglik, xlim = c(-3, 5)) +
> >   ggplot2::geom_vline(
> >     xintercept = log(cox_four_hr),
> >     linetype = "dotted"
> >   ) +
> >   ggplot2::labs(
> >     x = "Log hazard ratio (exposed vs. unexposed)",
> >     y = "Log partial likelihood"
> >   )
> > ```
> >
> > [![Log partial likelihood against the log hazard ratio from -3 to 5. The curve is concave and peaks at a dotted line at 0.941.](fitting-proportional-hazards-models_files/figure-revealjs/cox-four-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/cox-four-plot-1.png "Figure 2.1: Log partial likelihood of the log hazard ratio for the four subjects in Table 1.1. The dotted line is the estimate, 0.941.")
> >
> > Figure 2.1: [Log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [partial likelihood](#def-ph-partial-lik) of the [log hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) for the four subjects in [Table 1.1](#tbl-cox-four). The dotted line is the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), 0.941.

## 2.3 The partial Hessian

> **NOTE:**
>
> **Definition 2.2 (Risk-set covariate covariance matrix)**
>
> The **risk-set covariate covariance matrix** at event time $t_i$ is the average, weighted by the [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score), of the [outer products](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) of the [deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) of the [covariate vectors](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) from their [risk-set mean](#def-ph-risk-set-mean) [\[6\]](#ref-wiktionary_covariate), [\[8\]](#ref-wikipedia_covariance_matrix):
>
> $$\underbrace{\mathbf{V}_i}_{p \times p} \stackrel{\text{def}}{=}
> \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}
> \underbrace{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}_{p \times 1}
> \underbrace{{{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}^{\top}}_{1 \times p}
> \tag{2.14}$$

> **NOTE:**
>
> **Example 2.4 (Risk-set covariance with one binary covariate)**
>
> In [Example 2.2](#exm-ph-risk-set-mean), the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) is 0 or 1, and the exposed subjects’ share of the [risk-set score total](#def-ph-risk-set-score) is ${{\bar{x}}_{i}}$. So the [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) has one element, which is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) variable with mean ${{\bar{x}}_{i}}$:
>
> $$\begin{aligned}
> V_i
> &= {{\bar{x}}_{i}} {\mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{}}^{2} + \mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} {\mathopen{}\left(0 - {{\bar{x}}_{i}}\right)\mathclose{}}^{2} % <!-- check-macro-expansions: allow: one minus a share, not a deviation -->
> \\ &\quad \text{(average of the two squared deviations)}
> \\ &= {{\bar{x}}_{i}} {\mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{}}^{2} + \mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} {\mathopen{}\left({{\bar{x}}_{i}}\right)\mathclose{}}^{2} % <!-- check-macro-expansions: allow: one minus a share, not a deviation -->
> \\ &\quad \text{(the square of a negative number)}
> \\ &= {{\bar{x}}_{i}} \mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} \mathopen{}\left\{\mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} + {{\bar{x}}_{i}}\right\}\mathclose{} % <!-- check-macro-expansions: allow: one minus a share, not a deviation -->
> \\ &\quad \text{(factor out the shared terms)}
> \\ &= {{\bar{x}}_{i}} \mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a share, not a deviation -->
> \\ &\quad \text{(the two shares add up to 1)}
> \end{aligned}
> \tag{2.15}$$

> **NOTE:**
>
> **Theorem 2.3 (The partial Hessian is minus the sum of the risk-set covariance matrices)** Suppose there are no tied event times. Then the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of the [log partial likelihood](#thm-ph-partial-loglik) is minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), over the event times, of the [risk-set covariate covariance matrices](#def-ph-risk-set-cov):
>
> $$\underbrace{\ell''^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})}_{p \times p} = -\sum_{i=1}^{K} \underbrace{\mathbf{V}_i}_{p \times p}
> \tag{2.16}$$

> **NOTE:**
>
> *Proof*. First, we [differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) the [partial score](#thm-ph-partial-score) term by term:
>
> $$\begin{aligned}
> \ell''^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \ell'^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(definition of the Hessian)}
> \\ &= {\sum_{i=1}^{K} \mathopen{}\left(\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} - \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik --> <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(derivative of a sum)}
> \\ &= -\sum_{i=1}^{K} \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)} \text{ does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik -->
> \end{aligned}
> \tag{2.17}$$
>
> Next, we show that each [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) in the last line is the [risk-set covariate covariance matrix](#def-ph-risk-set-cov) $\mathbf{V}_i$.
>
> **Derivatives of the [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score).** The [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) one subject’s risk score is:
>
> $$\begin{aligned}
> \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(definition of the risk score)}
> \\ &= {{\color{red}{{\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} % <!-- check-macro-expansions: allow: a number times a row vector, not an outer product -->
> \\ &\quad \text{(chain rule)}
> \\ &= {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} % <!-- check-macro-expansions: allow: a number times a row vector, not an outer product -->
> \\ &\quad \text{(definition of the risk score)}
> \end{aligned}
> \tag{2.18}$$
>
> The derivative of the [risk-set score total](#def-ph-risk-set-score) is therefore:
>
> $$\begin{aligned}
> \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{S_i}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> &= \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(derivative of a sum)}
> \\ &= \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} % <!-- check-macro-expansions: allow: a number times a row vector, not an outer product -->
> \\ &\quad \text{(derivative of a risk score)}
> \\ &= {{\color{red}{S_i}}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(definition of the risk-set covariate mean)}
> \end{aligned}
> \tag{2.19}$$
>
> **The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix)** $\mathbf{V}_i$. The [product](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) in the [covariance matrix](#def-ph-risk-set-cov) $\mathbf{V}_i$ multiplies out:
>
> $$\begin{aligned}
> \mathbf{V}_i
> &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} {{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}^{\top}
> \\ &\quad \text{(definition of the covariance matrix)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} + {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}\right)\mathclose{}
> \\ &\quad \text{(multiply out)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right\}\mathclose{} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top}\right\}\mathclose{} + \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}\right\}\mathclose{} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(split the sum)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top} + \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}\right\}\mathclose{} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(definition of the mean, twice)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top} + {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(the risk scores add up to } S_i \text{)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(add the last two terms)}
> \end{aligned}
> \tag{2.20}$$
>
> **Derivative of the [risk-set covariate mean](#def-ph-risk-set-mean).** Finally, we differentiate the mean:
>
> $$\begin{aligned}
> \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> &= \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right\}\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(definition of the mean)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad - \frac{1}{{\mathopen{}\left({{\color{red}{S_i}}}\right)\mathclose{}}^{2}} \mathopen{}\left\{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right\}\mathclose{} \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{S_i}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(quotient rule)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} - \frac{1}{{{\color{red}{S_i}}}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{S_i}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(definition of the mean)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - \frac{1}{{{\color{red}{S_i}}}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{S_i}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(derivative of a risk score)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - \frac{1}{{{\color{red}{S_i}}}} {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{\color{red}{S_i}}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(derivative of } S_i \text{)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}} {{{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}}^{\top}
> \\ &\quad \text{(} S_i / S_i = 1 \text{)}
> \\ &= \mathbf{V}_i
> \\ &\quad \text{(covariance matrix, multiplied out)}
> \end{aligned}
> \tag{2.21}$$

> **NOTE:**
>
> **Example 2.5 (Standard error of a log hazard ratio from four subjects)**
>
> Show R code
>
> ``` downlit
> cox_four_means <- cox_four_hr / (c(1, 2, 1) + cox_four_hr)
> cox_four_info <- sum(cox_four_means * (1 - cox_four_means))
> ```
>
> At the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [log hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) in [Example 2.3](#exm-ph-partial-score), the [risk-set covariate means](#def-ph-risk-set-mean) are 0.719, 0.562, and 0.719. According to [Theorem 2.3](#thm-ph-partial-hessian), minus the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the three [risk-set variances](#def-ph-risk-set-cov), which [Example 2.4](#exm-ph-risk-set-cov) finds:
>
> $$\begin{aligned}
> -\ell''^*(\hat{\beta})
> &= \sum_{i=1}^{3} {{\bar{x}}_{i}} \mathopen{}\left(1 - {{\bar{x}}_{i}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a share, not a deviation -->
> \\ &\quad \text{(add the risk-set variances)}
> \\ &\approx 0.719 \cdot 0.281
> + 0.562 \cdot 0.438
> + 0.719 \cdot 0.281
> \\ &\quad \text{(substitute the three means)}
> \\ &\approx 0.650
> \\ &\quad \text{(multiply and add)}
> \end{aligned}
> \tag{2.22}$$
>
> The [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the [inverse](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of this number:
>
> $${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}\right)\mathclose{}}
> = \frac{1}{\sqrt{-\ell''^*(\hat{\beta})}}
> \approx 1.24
> \tag{2.23}$$
>
> The [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) function finds the same estimate and [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE):
>
> Show R code
>
> ``` downlit
> cox_four <- data.frame(
>   years = c(2, 4, 5, 7),
>   event = c(1, 1, 1, 0),
>   exposed = c(1, 0, 1, 0)
> )
> survival::coxph(survival::Surv(years, event) ~ exposed, data = cox_four) |>
>   summary() |>
>   coef()
> #>             coef exp(coef) se(coef)        z Pr(>|z|)
> #> exposed 0.940614   2.56155  1.24026 0.758401 0.448211
> ```

> **NOTE:**
>
> **Corollary 2.1 (The log partial likelihood is concave)**
>
> Suppose there are no tied event times. Then the [Hessian of the log partial likelihood](#thm-ph-partial-hessian) is negative semidefinite at every value of the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, which makes the log partial likelihood [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave):
>
> $${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \ell''^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} \le 0 \quad \text{for every } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\in \mathbb{R}^p
> \tag{2.24}$$

> **NOTE:**
>
> *Proof*. First, we show that the [quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) of each [risk-set covariance matrix](#def-ph-risk-set-cov) is never negative:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathbf{V}_i \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathopen{}\left\{\frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} {{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}^{\top}\right\}\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> \\ &\quad \text{(definition of the covariance matrix)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}} {{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> \\ &\quad \text{(move } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\text{ inside the sum)}
> \\ &= \frac{1}{{{\color{red}{S_i}}}} \sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}} {\mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k - {{\bar{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}_{i}}\right)\mathclose{}}\right)\mathclose{}}^{2}
> \\ &\quad \text{(the two scalar factors are equal)}
> \\ &\ge 0
> \\ &\quad \text{(risk scores are positive, and squares are at least 0)}
> \end{aligned}
> \tag{2.25}$$
>
> Next, we add these quadratic forms over the event times:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \ell''^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> &= -\sum_{i=1}^{K} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathbf{V}_i \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> \\ &\quad \text{(partial Hessian)}
> \\ &\le 0
> \\ &\quad \text{(each quadratic form is at least 0)}
> \end{aligned}
> \tag{2.26}$$
>
> Each $\mathbf{V}_i$ is a [symmetric matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), so $-\ell''^*(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ [is positive semidefinite](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite) at every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. According to [Theorem 5 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian), the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [partial likelihood](#def-ph-partial-lik) is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave).
>
> The negative of a [concave function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) is a [convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function). According to [Corollary 2 in Convexity Tests in Several Variables (Vector Calculus and Optimization for Data Science)](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary), every [solution of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) the partial [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) is therefore a global [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) of the log partial likelihood.

## 2.4 The Breslow estimator without covariates

> **NOTE:**
>
> **Corollary 2.2 (Without covariates, the Breslow estimator is the Nelson-Aalen estimator)** Suppose the model has no [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). Then the [Breslow estimator](#def-breslow-baseline-cuhaz-est) is the [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est): at each event time, it adds the number of events divided by the [number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk), $r_i$:
>
> $${{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}} = \sum_{t_i \le t} \frac{d_i}{r_i}
> \tag{2.27}$$

> **NOTE:**
>
> *Proof*. Without [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), every subject has [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) 1:
>
> $$\begin{aligned}
> {{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}
> &= \sum_{t_i \le t} \frac{d_i}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}}
> \\ &\quad \text{(definition of the Breslow estimator)}
> \\ &= \sum_{t_i \le t} \frac{d_i}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} 1}
> \\ &\quad \text{(every risk score is 1)}
> \\ &= \sum_{t_i \le t} \frac{d_i}{r_i}
> \\ &\quad \text{(the sum counts the subjects at risk)}
> \end{aligned}
> \tag{2.28}$$

> **NOTE:**
>
> **Example 2.6 (Baseline cumulative hazard with and without a covariate)**
>
> Show R code
>
> ``` downlit
> cox_four_at_risk <- c(4, 3, 2)
> cox_four_total <- c(2 + 2 * cox_four_hr, 2 + cox_four_hr, 1 + cox_four_hr)
> cox_four_cuhaz <- cumsum(1 / cox_four_total)
> ```
>
> For the four subjects in [Table 1.1](#tbl-cox-four), the numbers [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at the three event times are 4, 3, and 2. Without the [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) at year 5 is the [Nelson-Aalen estimate](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est):
>
> $${{\hat{{\mathbb{H}}}_0}\mathopen{}\left(5\right)\mathclose{}} = \frac{1}{4} + \frac{1}{3} + \frac{1}{2} \approx 1.08
> \tag{2.29}$$
>
> With the covariate and the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of 2.56, [Equation 2.3](#eq-cox-four-totals) gives larger [denominators](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator):
>
> $${{\hat{{\mathbb{H}}}_0}\mathopen{}\left(5\right)\mathclose{}} = \frac{1}{7.12} + \frac{1}{4.56} + \frac{1}{3.56} \approx 0.64
> \tag{2.30}$$
>
> This second estimate is for unexposed subjects only, and exposed subjects have 2.56 times their [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard). [Figure 2.2](#fig-breslow-nelson-aalen) compares the two estimates at every time.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cox_four_totals <- cbind(
> >   "No covariate (Nelson-Aalen)" = cox_four_at_risk,
> >   "Unexposed subjects (Breslow)" = cox_four_total
> > )
> > cox_four_steps <- data.frame(
> >   years = rep(c(0, 2, 4, 5, 7), times = 2),
> >   cuhaz = c(apply(cox_four_totals, 2, \(s) cumsum(c(0, 1 / s, 0)))),
> >   model = rep(colnames(cox_four_totals), each = 5)
> > )
> > ggplot2::ggplot(cox_four_steps) +
> >   ggplot2::aes(x = years, y = cuhaz, color = model, linetype = model) +
> >   ggplot2::geom_step() +
> >   ggplot2::labs(
> >     x = "Years",
> >     y = "Estimated cumulative hazard",
> >     color = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two step functions of the estimated cumulative hazard against years, both with steps at 2, 4, and 5. The one without the covariate reaches 1.08 and the one for unexposed subjects reaches 0.64.](fitting-proportional-hazards-models_files/figure-revealjs/breslow-nelson-aalen-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/breslow-nelson-aalen-plot-1.png "Figure 2.2: Estimated cumulative hazard for the four subjects in Table 1.1, from a model without covariates and for unexposed subjects from a model with exposure as the covariate")
> >
> > Figure 2.2: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) for the four subjects in [Table 1.1](#tbl-cox-four), from a model without [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) and for unexposed subjects from a model with exposure as the covariate

## 2.5 The full log-likelihood

The [partial likelihood](#def-ph-partial-lik) leaves out the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard). The [full log-likelihood](#thm-ph-full-loglik) keeps it.

> **NOTE:**
>
> **Theorem 2.4 (The full log-likelihood is a sum over the subjects)** Suppose censoring is [noninformative](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring). Then the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) has one term per subject: the [log hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) at the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time $Y_j$, if the subject failed then ($D_j = 1$), minus the subject’s [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at $Y_j$:
>
> $${\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}} = \sum_{j=1}^n\mathopen{}\left\{
> D_j \mathopen{}\left({{\color{teal}{{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}\right\}\mathclose{}}}}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}
> \right\}\mathclose{}
> \tag{2.31}$$

> **NOTE:**
>
> *Proof*. Take the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [censored-data likelihood](#lem-censored-lik):
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\prod_{j=1}^{n} {{\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}} {{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\right\}\mathclose{}}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{D_j}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(logarithm of a product)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{{\mathbb{S}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}\right\}\mathclose{}} + D_j {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(logarithm of a power)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{-{{\mathbb{H}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}} + D_j {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(log survival is minus the cumulative hazard)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{D_j {\operatorname{log}\mathopen{}\left\{{{\mathbb{h}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}} - {{\mathbb{H}}\mathopen{}\left(Y_j \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}\right\}\mathclose{}
> \\ &\quad \text{(reorder the terms)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{
> D_j {\operatorname{log}\mathopen{}\left\{{{\color{teal}{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}
> \\ &\quad \text{(proportional hazards)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{
> D_j \mathopen{}\left({{\color{teal}{{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}\right\}\mathclose{}}}}} + {\operatorname{log}\mathopen{}\left\{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}}\right)\mathclose{}
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}
> \\ &\quad \text{(logarithm of a product)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{
> D_j \mathopen{}\left({{\color{teal}{{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}\right\}\mathclose{}}}}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}
> \\ &\quad \text{(definition of the risk score)}
> \end{aligned}
> \tag{2.32}$$

> **NOTE:**
>
> **Example 2.7 (Full log-likelihood terms for a failure and a censored subject)**
>
> In [Table 1.1](#tbl-cox-four), A is exposed and fails at year 2, and D is unexposed and is [censored](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) at year 7. By [Theorem 2.4](#thm-ph-full-loglik), their terms are
>
> $$\begin{aligned}
> \text{A:} &\quad {{\color{teal}{{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(2\right)\mathclose{}}\right\}\mathclose{}}}}} + \beta- {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(2\right)\mathclose{}}}}} {{\color{red}{\text{e}^{\beta}}}}
> \\
> \text{D:} &\quad -{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(7\right)\mathclose{}}}}}
> \end{aligned}
> \tag{2.33}$$

> **NOTE:**
>
> **Theorem 2.5 (The full score is a sum of covariate vectors times observed minus expected events)** Take the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) as given. Then the gradient of the [full log-likelihood](#thm-ph-full-loglik) with respect to the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the subjects of the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), multiplied by the observed number of events, $D_j$, minus the subject’s [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time:
>
> $$\underbrace{\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}}}_{p \times 1}
> = \sum_{j=1}^n
> \underbrace{{\mathopen{}\left(D_j - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right)\mathclose{}}}_{1 \times 1}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}_{p \times 1}
> \tag{2.34}$$

> **NOTE:**
>
> *Proof*. [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) [Equation 2.31](#eq-ph-full-loglik) term by term:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}}
> &= \sum_{j=1}^n\mathopen{}\left\{
> D_j \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \mathopen{}\left({{\color{teal}{{\operatorname{log}\mathopen{}\left\{{{{\mathbb{h}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}\right\}\mathclose{}}}}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}
> \\ &\quad \text{(derivative of a sum)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{
> D_j \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right\}\mathclose{}
> \\ &\quad \text{(the baseline hazard does not depend on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\ &= \sum_{j=1}^n\mathopen{}\left\{
> D_j \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j
> - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right\}\mathclose{}
> \\ &\quad \text{(derivative of the risk score)}
> \\ &= \sum_{j=1}^n{\mathopen{}\left(D_j - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j
> \\ &\quad \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j \text{)}
> \end{aligned}
> \tag{2.35}$$

> **NOTE:**
>
> **Example 2.8 (The full score is zero at the partial likelihood and Breslow estimates)**
>
> Show R code
>
> ``` downlit
> cox_four_expected <- data.frame(
>   exposed = c(1, 0, 1, 0),
>   event = c(1, 1, 1, 0),
>   cuhaz = cox_four_cuhaz[c(1, 2, 3, 3)]
> ) |>
>   dplyr::mutate(
>     expected = cuhaz * cox_four_hr^exposed,
>     residual = event - expected
>   )
> ```
>
> [Table 2.1](#tbl-cox-four-expected) evaluates the parts of [Equation 2.34](#eq-ph-full-score) for the subjects in [Table 1.1](#tbl-cox-four), at the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of 2.56 and the [Breslow estimate](#def-breslow-baseline-cuhaz-est) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz).
>
> > **NOTE:**
> >
> > | Subject | $x_j$ | $D_j$ | ${{\hat{{\mathbb{H}}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}$ | [Expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) | [Observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) minus expected |
> > |:--:|:--:|:--:|:--:|:--:|:--:|
> > | A | 1 | 1 | 0.140 | 0.36 | 0.64 |
> > | B | 0 | 1 | 0.360 | 0.36 | 0.64 |
> > | C | 1 | 1 | 0.640 | 1.64 | -0.64 |
> > | D | 0 | 0 | 0.640 | 0.64 | -0.64 |
> >
> > Table 2.1: Observed and expected events at the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate)
>
> Only the exposed subjects, A and C, have a nonzero [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate), so the [full score](#thm-ph-full-score) is $0.64 + (-0.64) = 0$. The [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) numbers of events add up to 3, which is the observed number of events.

> **NOTE:**
>
> **Theorem 2.6 (The full Hessian for the coefficients is minus a weighted sum of outer products)** Take the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) as given. Then the [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) of the [full log-likelihood](#thm-ph-full-loglik) with respect to the [coefficients](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is minus the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the subjects of the [outer product](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) of the [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) with itself, weighted by the subject’s [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) at the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time:
>
> $$\underbrace{\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}}}_{p \times p} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> = -\sum_{j=1}^n
> \underbrace{{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}}_{1 \times 1}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}_{p \times 1} \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top}}_{1 \times p}
> \tag{2.36}$$

> **NOTE:**
>
> *Proof*. [Differentiate](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) [Equation 2.34](#eq-ph-full-score) with respect to ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}$:
>
> $$\begin{aligned}
> \frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {\ell\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}, {{\color{teal}{{{\mathbb{h}}_0}}}}\right)\mathclose{}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> &= \sum_{j=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} \mathopen{}\left(D_j - {{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(derivative of a sum)}
> \\ &= -\sum_{j=1}^n{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j \frac{\partial}{\partial {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}^{\top}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}} % <!-- check-macro-expansions: allow: a derivative operator, not a product -->
> \\ &\quad \text{(only the risk score depends on } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \\ &= -\sum_{j=1}^n{{\color{teal}{{{{\mathbb{H}}_0}\mathopen{}\left(Y_j\right)\mathclose{}}}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top}
> \\ &\quad \text{(derivative of the risk score)}
> \end{aligned}
> \tag{2.37}$$

> **NOTE:**
>
> **Example 2.9 (Treating the baseline hazard as known understates the standard error)**
>
> In [Table 2.1](#tbl-cox-four-expected), the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) numbers of events for the exposed subjects are 0.36 and 1.64, so minus the [full Hessian](#thm-ph-full-hessian) is $0.36 + 1.64 = 2$. If the [baseline hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) were known, the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) would be $1/\sqrt{2} \approx 0.71$. The [partial likelihood](#def-ph-partial-lik) gives 1.24 ([Example 2.5](#exm-ph-partial-hessian)), which is larger because the baseline hazard is also [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from these four subjects.

# 3 Example: Proportional hazards model for the `bmt` data

## 3.1 Fit the model

Show R code

``` downlit
library(KMsurv)
library(survival)
library(dplyr)
data(bmt)

bmt =
  bmt |>
  as_tibble() |>
  mutate(
    group =
      group |>
      factor(
        labels = c("ALL","Low Risk AML","High Risk AML")))
```

Show R code

``` downlit
bmt_cox <- coxph(Surv(t2, d3) ~ group, data = bmt)
summary(bmt_cox)
#> Call:
#> coxph(formula = Surv(t2, d3) ~ group, data = bmt)
#> 
#>   n= 137, number of events= 83 
#> 
#>                      coef exp(coef) se(coef)     z Pr(>|z|)  
#> groupLow Risk AML  -0.574     0.563    0.287 -2.00    0.046 *
#> groupHigh Risk AML  0.383     1.467    0.267  1.43    0.152  
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#>                    exp(coef) exp(-coef) lower .95 upper .95
#> groupLow Risk AML      0.563      1.776     0.321     0.989
#> groupHigh Risk AML     1.467      0.682     0.869     2.478
#> 
#> Concordance= 0.625  (se = 0.03 )
#> Likelihood ratio test= 13.4  on 2 df,   p=0.001
#> Wald test            = 13  on 2 df,   p=0.001
#> Score (logrank) test = 13.8  on 2 df,   p=0.001
```

The table provides [hypothesis tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) comparing groups 2 and 3 to group 1. Group 3 has the highest [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), so the most [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) comparison is not directly shown.

The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) 0.3834 is the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of a [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio). Next to it, the table gives the hazard ratio itself, 1.4673, and then a [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test).

The (not shown) group 3 vs. group 2 log hazard ratio is 0.3834 - (-0.5742) = 0.9576. The hazard ratio is 2.605.

Inference on all coefficients and combinations can be constructed using `coef(bmt_cox)` and `vcov(bmt_cox)`, as with [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) and [Poisson regression](../chapters/count-regression.llms.md#def-poisson-reg).

The `Concordance` line gives the [C-index](../chapters/predictor-selection.llms.md#def-c-index) of the model, 0.625. Everyone in a group has the same [predicted](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score), so 2522 of the 7770 [comparable pairs](../chapters/predictor-selection.llms.md#def-comparable-pair) are ties, and each tie adds one half.

## 3.2 Tests for nested models

[`summary()`](https://rdrr.io/r/base/summary.html) prints three [tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) of the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that both [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are 0. They compare the model with the group [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) to the model without it. Under the null hypothesis, each [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) has approximately a [chi-squared distribution with 2 degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist):

- **`Likelihood ratio test`:** the [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt), computed from the [partial likelihoods](#def-ph-partial-lik) of the two models.
- **`Wald test`:** the [Wald statistic for several constraints](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-statistic-q). It is 13.03 here. It is not the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) z-scores, 6.05. Both coefficients compare a group with the ALL group, so their [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation), and the [Wald statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-statistic-q) uses their [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov).
- **`Score (logrank) test`:** the score test. If no two [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) happen at the same time, its statistic equals the [log-rank statistic](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test) [\[2, p. 257\]](#ref-klein2003survival). The `bmt` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have some tied [event times](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event), so the score statistic, 13.807, is close to the log-rank statistic from [`survdiff()`](https://rdrr.io/pkg/survival/man/survdiff.html), 13.804, but not equal to it.

In small [samples](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), we recommend the likelihood ratio test. In a [simulation study](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) of a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with one [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var), the likelihood ratio test did slightly better than the [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) in the smaller samples, and the score test rejected a true null hypothesis too often [\[2, pp. 271–272\]](#ref-klein2003survival).

## 3.3 Survival Curves from the Cox Model

We can take a look at the resulting group-specific curves. In [Figure 3.1](#fig-surv-bmt-km-cph), each group’s curve from the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) stays close to its [Kaplan-Meier curve](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> km_fit <- survfit(Surv(t2, d3) ~ group, data = bmt)
>
> group_levels <- unique(bmt$group)
> group_rows <- data.frame(group = group_levels, row.names = group_levels)
> cox_fit <- survfit(bmt_cox, newdata = group_rows)
>
> library(survminer)
> shared_theme <- theme_get()
>
> list(KM = km_fit, Cox = cox_fit) |>
>   survminer::ggsurvplot(
>     legend = "bottom",
>     legend.title = "",
>     combine = TRUE,
>     fun = "pct",
>     size = .5,
>     ggtheme = shared_theme,
>     conf.int = FALSE,
>     censor = FALSE
>   ) |>
>   # ggsurvplot() throws some warnings that aren't too worrying
>   suppressWarnings()
> ```
>
> [![Six falling step curves of survival probability against days, up to 2640: a Kaplan-Meier curve and a Cox model curve for each of three groups. In every group the two curves stay close together. The low-risk AML curves are highest, near 55% at 2000 days, the ALL curves are near 35%, and the high-risk AML curves are lowest, near 25%. The Kaplan-Meier curves for ALL and high-risk AML go flat before 700 days.](fitting-proportional-hazards-models_files/figure-revealjs/unnamed-chunk-3-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/unnamed-chunk-3-1.png "Figure 3.1: Survival curves for the three groups, from the Kaplan-Meier estimates (KM) and from the Cox model (Cox). Time is in days.")
>
> Figure 3.1: [Survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) for the three groups, from the [Kaplan-Meier estimates](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) (`KM`) and from the [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) (`Cox`). Time is in days.

When we use [`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) with a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model), we have to specify the covariate levels we are interested in; the argument `newdata` should include a `data.frame` with the same named columns as the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the Cox model and one or more levels of each.

From [`?survfit.coxph`](https://rdrr.io/pkg/survival/man/survfit.coxph.html):

> If the `newdata` argument is missing, a curve is produced for a single “pseudo” subject with covariate values equal to the means component of the fit. The resulting curve(s) almost never make sense, but the default remains due to an unwarranted attachment to the option shown by some users and by other packages. Two particularly egregious examples are factor variables and interactions. Suppose one were studying interspecies transmission of a virus, and the data set has a factor variable with levels (“pig”, “chicken”) and about equal numbers of observations for each. The “mean” covariate level will be 0.5 – is this a flying pig?

## 3.4 Examining `survfit`

Show R code

``` downlit
survfit(Surv(t2, d3) ~ group, data = bmt)
#> Call: survfit(formula = Surv(t2, d3) ~ group, data = bmt)
#> 
#>                      n events median 0.95LCL 0.95UCL
#> group=ALL           38     24    418     194      NA
#> group=Low Risk AML  54     25   2204     704      NA
#> group=High Risk AML 45     34    183     115     456
```

Show R code

``` downlit
survfit(Surv(t2, d3) ~ group, data = bmt) |> summary()
#> Call: survfit(formula = Surv(t2, d3) ~ group, data = bmt)
#> 
#>                 group=ALL 
#>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
#>     1     38       1    0.974  0.0260        0.924        1.000
#>    55     37       1    0.947  0.0362        0.879        1.000
#>    74     36       1    0.921  0.0437        0.839        1.000
#>    86     35       1    0.895  0.0498        0.802        0.998
#>   104     34       1    0.868  0.0548        0.767        0.983
#>   107     33       1    0.842  0.0592        0.734        0.966
#>   109     32       1    0.816  0.0629        0.701        0.949
#>   110     31       1    0.789  0.0661        0.670        0.930
#>   122     30       2    0.737  0.0714        0.609        0.891
#>   129     28       1    0.711  0.0736        0.580        0.870
#>   172     27       1    0.684  0.0754        0.551        0.849
#>   192     26       1    0.658  0.0770        0.523        0.827
#>   194     25       1    0.632  0.0783        0.495        0.805
#>   230     23       1    0.604  0.0795        0.467        0.782
#>   276     22       1    0.577  0.0805        0.439        0.758
#>   332     21       1    0.549  0.0812        0.411        0.734
#>   383     20       1    0.522  0.0817        0.384        0.709
#>   418     19       1    0.494  0.0819        0.357        0.684
#>   466     18       1    0.467  0.0818        0.331        0.658
#>   487     17       1    0.439  0.0815        0.305        0.632
#>   526     16       1    0.412  0.0809        0.280        0.605
#>   609     14       1    0.382  0.0803        0.254        0.577
#>   662     13       1    0.353  0.0793        0.227        0.548
#> 
#>                 group=Low Risk AML 
#>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
#>    10     54       1    0.981  0.0183        0.946        1.000
#>    35     53       1    0.963  0.0257        0.914        1.000
#>    48     52       1    0.944  0.0312        0.885        1.000
#>    53     51       1    0.926  0.0356        0.859        0.998
#>    79     50       1    0.907  0.0394        0.833        0.988
#>    80     49       1    0.889  0.0428        0.809        0.977
#>   105     48       1    0.870  0.0457        0.785        0.965
#>   211     47       1    0.852  0.0483        0.762        0.952
#>   219     46       1    0.833  0.0507        0.740        0.939
#>   248     45       1    0.815  0.0529        0.718        0.925
#>   272     44       1    0.796  0.0548        0.696        0.911
#>   288     43       1    0.778  0.0566        0.674        0.897
#>   381     42       1    0.759  0.0582        0.653        0.882
#>   390     41       1    0.741  0.0596        0.633        0.867
#>   414     40       1    0.722  0.0610        0.612        0.852
#>   421     39       1    0.704  0.0621        0.592        0.837
#>   481     38       1    0.685  0.0632        0.572        0.821
#>   486     37       1    0.667  0.0642        0.552        0.805
#>   606     36       1    0.648  0.0650        0.533        0.789
#>   641     35       1    0.630  0.0657        0.513        0.773
#>   704     34       1    0.611  0.0663        0.494        0.756
#>   748     33       1    0.593  0.0669        0.475        0.739
#>  1063     26       1    0.570  0.0681        0.451        0.720
#>  1074     25       1    0.547  0.0691        0.427        0.701
#>  2204      6       1    0.456  0.1012        0.295        0.704
#> 
#>                 group=High Risk AML 
#>  time n.risk n.event survival std.err lower 95% CI upper 95% CI
#>     2     45       1    0.978  0.0220        0.936        1.000
#>    16     44       1    0.956  0.0307        0.897        1.000
#>    32     43       1    0.933  0.0372        0.863        1.000
#>    47     42       2    0.889  0.0468        0.802        0.986
#>    48     40       1    0.867  0.0507        0.773        0.972
#>    63     39       1    0.844  0.0540        0.745        0.957
#>    64     38       1    0.822  0.0570        0.718        0.942
#>    74     37       1    0.800  0.0596        0.691        0.926
#>    76     36       1    0.778  0.0620        0.665        0.909
#>    80     35       1    0.756  0.0641        0.640        0.892
#>    84     34       1    0.733  0.0659        0.615        0.875
#>    93     33       1    0.711  0.0676        0.590        0.857
#>   100     32       1    0.689  0.0690        0.566        0.838
#>   105     31       1    0.667  0.0703        0.542        0.820
#>   113     30       1    0.644  0.0714        0.519        0.801
#>   115     29       1    0.622  0.0723        0.496        0.781
#>   120     28       1    0.600  0.0730        0.473        0.762
#>   157     27       1    0.578  0.0736        0.450        0.742
#>   162     26       1    0.556  0.0741        0.428        0.721
#>   164     25       1    0.533  0.0744        0.406        0.701
#>   168     24       1    0.511  0.0745        0.384        0.680
#>   183     23       1    0.489  0.0745        0.363        0.659
#>   242     22       1    0.467  0.0744        0.341        0.638
#>   268     21       1    0.444  0.0741        0.321        0.616
#>   273     20       1    0.422  0.0736        0.300        0.594
#>   318     19       1    0.400  0.0730        0.280        0.572
#>   363     18       1    0.378  0.0723        0.260        0.550
#>   390     17       1    0.356  0.0714        0.240        0.527
#>   422     16       1    0.333  0.0703        0.221        0.504
#>   456     15       1    0.311  0.0690        0.201        0.481
#>   467     14       1    0.289  0.0676        0.183        0.457
#>   625     13       1    0.267  0.0659        0.164        0.433
#>   677     12       1    0.244  0.0641        0.146        0.409
```

Show R code

``` downlit
survfit(bmt_cox)
#> Call: survfit(formula = bmt_cox)
#> 
#>        n events median 0.95LCL 0.95UCL
#> [1,] 137     83    422     268      NA
survfit(bmt_cox, newdata = group_rows)
#> Call: survfit(formula = bmt_cox, newdata = group_rows)
#> 
#>                 n events median 0.95LCL 0.95UCL
#> ALL           137     83    422     268      NA
#> Low Risk AML  137     83     NA     625      NA
#> High Risk AML 137     83    268     162     467
```

Show R code

``` downlit
bmt_cox |>
  survfit(newdata = group_rows) |>
  summary()
#> Call: survfit(formula = bmt_cox, newdata = group_rows)
#> 
#>  time n.risk n.event survival1 survival2 survival3
#>     1    137       1     0.993     0.996     0.989
#>     2    136       1     0.985     0.992     0.978
#>    10    135       1     0.978     0.987     0.968
#>    16    134       1     0.970     0.983     0.957
#>    32    133       1     0.963     0.979     0.946
#>    35    132       1     0.955     0.975     0.935
#>    47    131       2     0.941     0.966     0.914
#>    48    129       2     0.926     0.957     0.893
#>    53    127       1     0.918     0.953     0.882
#>    55    126       1     0.911     0.949     0.872
#>    63    125       1     0.903     0.944     0.861
#>    64    124       1     0.896     0.940     0.851
#>    74    123       2     0.881     0.931     0.830
#>    76    121       1     0.873     0.926     0.819
#>    79    120       1     0.865     0.922     0.809
#>    80    119       2     0.850     0.913     0.788
#>    84    117       1     0.843     0.908     0.778
#>    86    116       1     0.835     0.903     0.768
#>    93    115       1     0.827     0.899     0.757
#>   100    114       1     0.820     0.894     0.747
#>   104    113       1     0.812     0.889     0.737
#>   105    112       2     0.797     0.880     0.717
#>   107    110       1     0.789     0.875     0.707
#>   109    109       1     0.782     0.870     0.697
#>   110    108       1     0.774     0.866     0.687
#>   113    107       1     0.766     0.861     0.677
#>   115    106       1     0.759     0.856     0.667
#>   120    105       1     0.751     0.851     0.657
#>   122    104       2     0.735     0.841     0.637
#>   129    102       1     0.727     0.836     0.627
#>   157    101       1     0.720     0.831     0.617
#>   162    100       1     0.712     0.826     0.607
#>   164     99       1     0.704     0.821     0.598
#>   168     98       1     0.696     0.815     0.588
#>   172     97       1     0.688     0.810     0.578
#>   183     96       1     0.680     0.805     0.568
#>   192     95       1     0.672     0.800     0.558
#>   194     94       1     0.664     0.794     0.549
#>   211     93       1     0.656     0.789     0.539
#>   219     92       1     0.648     0.783     0.530
#>   230     90       1     0.640     0.778     0.520
#>   242     89       1     0.632     0.773     0.511
#>   248     88       1     0.624     0.767     0.501
#>   268     87       1     0.616     0.761     0.492
#>   272     86       1     0.608     0.756     0.482
#>   273     85       1     0.600     0.750     0.473
#>   276     84       1     0.592     0.745     0.464
#>   288     83       1     0.584     0.739     0.454
#>   318     82       1     0.576     0.733     0.445
#>   332     81       1     0.568     0.727     0.436
#>   363     80       1     0.560     0.722     0.427
#>   381     79       1     0.552     0.716     0.418
#>   383     78       1     0.544     0.710     0.409
#>   390     77       2     0.528     0.698     0.392
#>   414     75       1     0.520     0.692     0.383
#>   418     74       1     0.512     0.686     0.374
#>   421     73       1     0.504     0.680     0.366
#>   422     72       1     0.496     0.674     0.357
#>   456     71       1     0.488     0.667     0.349
#>   466     70       1     0.480     0.661     0.340
#>   467     69       1     0.472     0.655     0.332
#>   481     68       1     0.464     0.649     0.324
#>   486     67       1     0.455     0.642     0.315
#>   487     66       1     0.447     0.636     0.307
#>   526     65       1     0.439     0.629     0.299
#>   606     63       1     0.431     0.623     0.291
#>   609     62       1     0.423     0.616     0.283
#>   625     61       1     0.415     0.609     0.275
#>   641     60       1     0.407     0.603     0.267
#>   662     59       1     0.399     0.596     0.260
#>   677     58       1     0.391     0.589     0.252
#>   704     57       1     0.383     0.582     0.244
#>   748     56       1     0.374     0.575     0.237
#>  1063     47       1     0.365     0.567     0.228
#>  1074     46       1     0.356     0.559     0.220
#>  2204      9       1     0.313     0.520     0.182
```

# 4 Adjustment for Ties (optional)

The [Cox partial likelihood](#def-ph-partial-lik) assumes that no two subjects fail at the same time. Recorded times are rounded to a day, a week, or a month, so tied failure times are common. With ties, we do not know the order of the tied failures, so we do not know the set of subjects still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at each one. [Breslow’s method](#def-breslow-ties) and [Efron’s method](#def-efron-ties) are approximations, and two [exact methods](#sec-exact-ties) use no approximation.

## 4.1 Breslow’s method for ties

> **NOTE:**
>
> **Definition 4.1 (Breslow’s partial likelihood for tied failures)** At each distinct failure time $t_i$, let $D_i$ be the set of the $d_i$ subjects who fail then, and let $S_i$ be the [risk-set score total](#def-ph-risk-set-score). **Breslow’s partial likelihood** divides by $S_i$ once for every tied subject:
>
> $$\mathcal{L}^*_{\text{Breslow}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \stackrel{\text{def}}{=}
> \prod_{i=1}^{K}
> \frac{\prod_{j \in D_i} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}}{\mathopen{}\left({{\color{red}{S_i}}}\right)\mathclose{}^{d_i}}
> \tag{4.1}$$

> **NOTE:**
>
> *Remark 4.1* (Breslow’s partial likelihood gives each tied subject its own factor). [Equation 4.1](#eq-breslow-ties) can be rewritten as one factor for each tied subject, as if the failures were distinct and nobody left the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) between them:
>
> $$\mathcal{L}^*_{\text{Breslow}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) =
> \prod_{i=1}^{K} \prod_{j \in D_i}
> \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}}{{{\color{red}{S_i}}}}
> \tag{4.2}$$

> **NOTE:**
>
> *Remark 4.2* (Breslow’s partial likelihood merges tied subjects into one). The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) in [Equation 4.1](#eq-breslow-ties) is also the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of one artificial subject, whose [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) are the [sums](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{s}}\vphantom{s}}_i = \sum_{j \in D_i} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j$ over the tied subjects:
>
> $$\begin{aligned}
> \prod_{j \in D_i} {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\sum_{j \in D_i} {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(multiply the exponentials)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\mathopen{}\left(\sum_{j \in D_i} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(factor out the coefficients)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{s}}\vphantom{s}}_i}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{s}}\vphantom{s}}_i \text{)}
> \end{aligned}
> \tag{4.3}$$

> **NOTE:**
>
> **Example 4.1 (Three of 20 subjects fail in the same week)** Three of the 20 subjects [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) fail in the same week. Their [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) are:
>
> $$\begin{aligned}
> \theta_1 &= 1 \\
> \theta_2 &= 2 \\
> \theta_3 &= 6
> \end{aligned}
> \tag{4.4}$$
>
> The other 17 subjects have a risk score of 1 each, which adds up to $\theta_R = 17$.
>
> [Breslow’s partial likelihood](#def-breslow-ties) divides by all 20 scores three times:
>
> $$\mathopen{}\left(\frac{\theta_1}{\theta_R+\theta_1+\theta_2+\theta_3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_2}{\theta_R+\theta_1+\theta_2+\theta_3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_3}{\theta_R+\theta_1+\theta_2+\theta_3}\right)\mathclose{}
> \tag{4.5}$$
>
> If the subjects had failed in the order 1, 2, 3, each one would have left the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) before the next failure:
>
> $$\mathopen{}\left(\frac{\theta_1}{\theta_R+\theta_1+\theta_2+\theta_3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_2}{\theta_R+\theta_2+\theta_3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_3}{\theta_R+\theta_3}\right)\mathclose{}
> \tag{4.6}$$
>
> There are six possible orders.
>
> Show R code
>
> ``` downlit
> tied_scores <- c(1, 2, 6)
> score_total <- 17 + sum(tied_scores)
>
> tied_orders <- tidyr::expand_grid(
>   first = tied_scores,
>   second = tied_scores,
>   third = tied_scores
> ) |>
>   dplyr::filter(first != second, first != third, second != third) |>
>   dplyr::mutate(
>     order = dplyr::row_number(),
>     total_1 = score_total,
>     total_2 = total_1 - first,
>     total_3 = total_2 - second,
>     contribution = first * second * third / (total_1 * total_2 * total_3)
>   )
>
> order_average <- mean(tied_orders$contribution)
> breslow_three <- prod(tied_scores) / score_total^3
> breslow_shortfall <- 1 - breslow_three / order_average
> tied_orders
> ```
>
> Averaged over those orders, the contribution is 0.001029. The product in [Equation 4.5](#eq-breslow-ties-three) is 0.000683, which is 34% too small. [Figure 4.1](#fig-breslow-ties) shows why: its [denominators](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) do not shrink as subjects fail.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > order_totals <- tied_orders |>
> >   tidyr::pivot_longer(
> >     total_1:total_3,
> >     names_to = "failure",
> >     names_prefix = "total_",
> >     names_transform = as.integer,
> >     values_to = "total"
> >   )
> > breslow_totals <- tibble::tibble(
> >   failure = 1:3,
> >   total = score_total,
> >   method = "Breslow"
> > )
> > ties_colours <- c(
> >   "Breslow" = "#D55E00",
> >   "Efron" = "#0072B2",
> >   "Exact (R)" = "#009E73"
> > )
> >
> > ties_plot <- ggplot2::ggplot(order_totals) +
> >   ggplot2::aes(x = failure, y = total) +
> >   ggplot2::geom_line(ggplot2::aes(group = order), colour = "gray60") +
> >   ggplot2::geom_line(
> >     ggplot2::aes(colour = method),
> >     data = breslow_totals,
> >     linewidth = 1
> >   ) +
> >   ggplot2::scale_x_continuous(breaks = 1:3) +
> >   ggplot2::scale_colour_manual(values = ties_colours) +
> >   ggplot2::labs(x = "Failure", y = "Denominator", colour = "Method")
> > ties_plot
> > ```
> >
> > [![Denominator against failure number, 1 to 3. Six gray lines, one for each order of the failures, start at 26 and fall to between 18 and 23. The line for Breslow's method stays at 26.](fitting-proportional-hazards-models_files/figure-revealjs/breslow-ties-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/breslow-ties-plot-1.png "Figure 4.1: Denominators of the three factors for three tied failures in Breslow’s partial likelihood, and in each of the six possible orders of the failures (gray).")
> >
> > Figure 4.1: [Denominators](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) of the three factors for three tied failures in [Breslow’s partial likelihood](#def-breslow-ties), and in each of the six possible orders of the failures (gray).

[Breslow’s method](#def-breslow-ties) works best when few failures are tied. It is the default in some software, including PROC PHREG in SAS.

## 4.2 Efron’s method for ties

> **NOTE:**
>
> **Definition 4.2 (Efron’s partial likelihood for tied failures)** With $D_i$, $d_i$, and $S_i$ as in [Breslow’s partial likelihood](#def-breslow-ties), **Efron’s partial likelihood** removes an equal share of the tied subjects’ [risk scores](../chapters/proportional-hazards-models.llms.md#def-risk-score) from $S_i$ after each failure:
>
> $$\mathcal{L}^*_{\text{Efron}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) \stackrel{\text{def}}{=}
> \prod_{i=1}^{K}
> \frac{\prod_{j \in D_i} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_j\right)\mathclose{}}}}}}
> {\prod_{m=1}^{d_i} \mathopen{}\left({{\color{red}{S_i}}} - \frac{m-1}{d_i} \sum_{k \in D_i} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}\right)\mathclose{}}
> \tag{4.7}$$

> **NOTE:**
>
> **Example 4.2 (Efron’s method for the same three subjects)** For the three tied failures in [Example 4.1](#exm-breslow-ties), [Efron’s partial likelihood](#def-efron-ties) removes a third of $\theta_1+\theta_2+\theta_3$ after each failure:
>
> $$\mathopen{}\left(\frac{\theta_1}{\theta_R+\theta_1+\theta_2+\theta_3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_2}{\theta_R+2(\theta_1+\theta_2+\theta_3)/3}\right)\mathclose{}
> \mathopen{}\left(\frac{\theta_3}{\theta_R+(\theta_1+\theta_2+\theta_3)/3}\right)\mathclose{}
> \tag{4.8}$$
>
> Show R code
>
> ``` downlit
> # `score_total`, `tied_scores`, and `order_average` come from the example
> # of Breslow's method
> efron_totals <- tibble::tibble(
>   failure = 1:3,
>   total = score_total - (failure - 1) / 3 * sum(tied_scores),
>   method = "Efron"
> )
> efron_three <- prod(tied_scores) / prod(efron_totals$total)
> efron_shortfall <- 1 - efron_three / order_average
> efron_totals
> ```
>
> This product is 0.001003, only 2.5% below the average over the six orders. In [Figure 4.2](#fig-efron-ties), its [denominators](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) run through the middle of the six orders.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ties_plot +
> >   ggplot2::geom_line(
> >     ggplot2::aes(colour = method),
> >     data = efron_totals,
> >     linewidth = 1
> >   )
> > ```
> >
> > [![The plot of denominators against failure number, with a line added for Efron's method. It falls from 26 to 23 to 20, between the gray lines of the six orders. The line for Breslow's method stays at 26.](fitting-proportional-hazards-models_files/figure-revealjs/efron-ties-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/efron-ties-plot-1.png "Figure 4.2: Denominators of the three factors for three tied failures in Breslow’s and Efron’s partial likelihoods, and in each of the six possible orders of the failures (gray).")
> >
> > Figure 4.2: [Denominators](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) of the three factors for three tied failures in [Breslow’s](#def-breslow-ties) and [Efron’s partial likelihoods](#def-efron-ties), and in each of the six possible orders of the failures (gray).

## 4.3 Exact methods for ties

The two methods without an approximation answer two different questions [\[9\]](#ref-therneau2026survival):

- **`exact` in SAS:** the failures happened one at a time, in an order that we did not record. This method adds up the [partial likelihood](#def-ph-partial-lik) over all possible orders, which is the average in [Example 4.1](#exm-breslow-ties) times a constant. R’s [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) does not offer it.
- **`exact` in R and `discrete` in SAS:** time moves in whole steps, so the failures did happen together. This method conditions on how many subjects failed at each time, so it has the same form as [conditional logistic regression](../chapters/study-designs.llms.md#def-conditional-logistic) with one [matched set](../chapters/study-designs.llms.md#def-matched-set) for each failure time.

## 4.4 Compare the methods on the leukemia trial

> **NOTE:**
>
> **Example 4.3 (The choice of method matters when many failures are tied)**
>
> Show R code
>
> ``` downlit
> library(survival)
> data(drug6mp, package = "KMsurv")
> # every child on placebo relapsed
> placebo_data <- tibble::tibble(
>   weeks = drug6mp$t1,
>   relapse = 1,
>   on_6mp = 0
> )
> treated_data <- tibble::tibble(
>   weeks = drug6mp$t2,
>   relapse = drug6mp$relapse,
>   on_6mp = 1
> )
> ties_data <- dplyr::bind_rows(placebo_data, treated_data)
>
> ties_formula <- Surv(weeks, relapse) ~ on_6mp
> ties_options <- c(
>   "Breslow" = "breslow",
>   "Efron" = "efron",
>   "Exact (R)" = "exact"
> )
> ties_fits <- purrr::map(
>   ties_options,
>   \(option) coxph(ties_formula, ties_data, ties = option)
> )
> ties_iterations <- purrr::map_dbl(ties_fits, "iter")
> stopifnot(ties_iterations < coxph.control()$iter.max)
>
> ties_estimates <- purrr::map_dbl(ties_fits, coef)
> relapse_weeks <- ties_data$weeks[ties_data$relapse == 1]
> ```
>
> In the leukemia trial [\[10\]](#ref-freireich1963effect), 30 children relapsed, at only 17 distinct weeks. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [log hazard ratio](../chapters/proportional-hazards-models.llms.md#def-loghaz) for 6-MP against placebo is:
>
> - **[Breslow’s method](#def-breslow-ties):** -1.51
> - **[Efron’s method](#def-efron-ties):** -1.57
> - **[`exact` in R](#sec-exact-ties):** -1.63
>
> [Figure 4.3](#fig-ties-methods) shows the function that each method maximizes. R’s [`coxph()`](https://rdrr.io/pkg/survival/man/coxph.html) uses Efron’s method unless told otherwise. Its help page says that Efron’s method is more accurate than [Breslow’s](#def-breslow-ties) and takes no longer to compute [\[9\]](#ref-therneau2026survival). With few ties, the methods give nearly the same answer.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ties_methods <- names(ties_options)
> > log_hr_grid <- seq(-3, 0, by = 0.05)
> > ties_curves <- tidyr::expand_grid(
> >   method = ties_methods,
> >   log_hr = log_hr_grid
> > ) |>
> >   dplyr::mutate(
> >     loglik = purrr::map2_dbl(
> >       method,
> >       log_hr,
> >       \(method, log_hr) {
> >         # no iterations: evaluate the function at `init`
> >         no_steps <- coxph.control(iter.max = 0)
> >         fit <- coxph(
> >           ties_formula,
> >           ties_data,
> >           ties = ties_options[[method]],
> >           init = log_hr,
> >           control = no_steps
> >         )
> >         fit$loglik[[1]]
> >       }
> >     )
> >   ) |>
> >   dplyr::mutate(
> >     from_max = loglik - max(loglik),
> >     .by = method
> >   )
> > ties_maxima <- tibble::enframe(
> >   ties_estimates,
> >   name = "method",
> >   value = "log_hr"
> > )
> >
> > ggplot2::ggplot(ties_curves) +
> >   ggplot2::aes(x = log_hr, colour = method) +
> >   ggplot2::geom_line(ggplot2::aes(y = from_max)) +
> >   ggplot2::geom_vline(
> >     ggplot2::aes(xintercept = log_hr, colour = method),
> >     data = ties_maxima,
> >     linetype = "dotted"
> >   ) +
> >   ggplot2::scale_colour_manual(values = ties_colours) +
> >   ggplot2::labs(
> >     x = "Log hazard ratio (6-MP vs. placebo)",
> >     y = "Log partial likelihood\n(difference from its maximum)",
> >     colour = "Method"
> >   )
> > ```
> >
> > [![Three concave curves of log partial likelihood, each measured from its own maximum, against the log hazard ratio from minus 3 to 0. Dotted lines mark the maxima: Breslow's is closest to 0, then Efron's, then the one for R's exact option.](fitting-proportional-hazards-models_files/figure-revealjs/ties-methods-plot-1.png)](fitting-proportional-hazards-models_files/figure-revealjs/ties-methods-plot-1.png "Figure 4.3: Log partial likelihood for the leukemia trial under three methods for tied failures. Dotted lines mark the estimates.")
> >
> > Figure 4.3: [Log partial likelihood](#thm-ph-partial-loglik) for the leukemia trial under three methods for tied failures. Dotted lines mark the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

# References

\[1\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[2\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>

\[3\]

D. G. Kleinbaum and M. Klein, *Survival analysis: A self-learning text*, 3rd ed. Springer, 2012. Available: <https://link.springer.com/book/10.1007/978-1-4419-6646-9>

\[4\]

N. E. Breslow, “Analysis of survival data under the proportional hazards model,” *International Statistical Review / Revue Internationale de Statistique*, vol. 43, no. 1, pp. 45–57, 1975, doi: [10.2307/1402659](https://doi.org/10.2307/1402659).

\[5\]

S. Johansen, “An extension of cox’s regression model,” *International Statistical Review / Revue Internationale de Statistique*, vol. 51, no. 2, pp. 165–174, 1983, doi: [10.2307/1402746](https://doi.org/10.2307/1402746).

\[6\]

Wiktionary contributors, “Covariate — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/covariate>

\[7\]

Wiktionary contributors, “Mean — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/mean>

\[8\]

Wikipedia contributors, “Covariance matrix — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Covariance_matrix>

\[9\]

T. M. Therneau, *A package for survival analysis in R*. 2026. Available: <https://CRAN.R-project.org/package=survival>

\[10\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

Back to top
