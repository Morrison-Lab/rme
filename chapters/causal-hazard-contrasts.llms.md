# Causal Effects and Hazards

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

When a hazard ratio describes what a treatment does

Published

Last modified: 2027-01-01: 16:36:35 (UTC)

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

A [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) after baseline compares two groups of survivors, and [those groups can differ](../chapters/proportional-hazards-models.llms.md#sec-hr-selection). So can a hazard ratio from a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct) describe the effect of treatment at all? Martinussen et al. [\[1\]](#ref-martinussen2020subtleties) give two answers:

- A constant hazard ratio does describe a causal effect, but the effect is on the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [survival probability](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn).
- A hazard ratio at one time doesn’t show the effect of treatment at that time, unless we make assumptions that the trial’s [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t check.

> **NOTE:**
>
> From the [Proportional Hazards Models](../chapters/proportional-hazards-models.llms.md) chapter:
>
> - the [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model)
> - [hazard ratios and the people still at risk](../chapters/proportional-hazards-models.llms.md#sec-hr-selection)
>
> From the [Additive Hazards Models](../chapters/additive-hazards-models.llms.md) chapter:
>
> - the [additive hazards model](../chapters/additive-hazards-models.llms.md#def-additive-haz)
>
> From the [Causal Inference](../chapters/causal-inference.llms.md) chapter:
>
> - [potential outcomes](../chapters/causal-inference.llms.md#def-potential-outcomes)
> - [consistency](../chapters/causal-inference.llms.md#def-consistency) and [unconditional exchangeability](../chapters/causal-inference.llms.md#def-unconditional-exchangeability)

# 1 A constant hazard ratio describes survival

> **NOTE:**
>
> **Theorem 1.1 (In a randomized trial, a constant hazard ratio is a ratio of log survival probabilities)** Let $T(1)$ and $T(0)$ be a person’s [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times with and without treatment, and let $A$ be the treatment that the person receives, where each of the two treatments has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${\Pr\mathopen{}\left(A = a\right)\mathclose{}} > 0$. Suppose that [consistency](../chapters/causal-inference.llms.md#def-consistency) and [unconditional exchangeability](../chapters/causal-inference.llms.md#def-unconditional-exchangeability) hold, and that the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) comparing $A = 1$ to $A = 0$ has the same value, $\theta$, at every time. Then at every time $t$ when some but not all untreated people would survive, the hazard ratio is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [survival probabilities](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) with and without treatment [\[1\]](#ref-martinussen2020subtleties):
>
> $$\theta= \frac{{\operatorname{log}\mathopen{}\left\{{\Pr\mathopen{}\left(T(1) > t\right)\mathclose{}}\right\}\mathclose{}}}{{\operatorname{log}\mathopen{}\left\{{\Pr\mathopen{}\left(T(0) > t\right)\mathclose{}}\right\}\mathclose{}}}
> \tag{1.1}$$

> **NOTE:**
>
> *Proof*. Take $A = 0$ as the baseline. Then [the survival function of a proportional hazards model](../chapters/proportional-hazards-models.llms.md#thm-ph-surv), with $\theta$ as the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of the treated group, gives
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(T(1) > t\right)\mathclose{}}
> &= {{\Pr\mathopen{}\left(T(1) > t \mid A = 1\right)\mathclose{}}}
> && \text{(exchangeability)}
> \\
> &= {{\Pr\mathopen{}\left(T > t \mid A = 1\right)\mathclose{}}}
> && \text{(consistency)}
> \\
> &= \mathopen{}\left[{{\Pr\mathopen{}\left(T > t \mid A = 0\right)\mathclose{}}}\right]\mathclose{}^{\theta}
> && \text{(constant ratio)}
> \\
> &= \mathopen{}\left[{{\Pr\mathopen{}\left(T(0) > t \mid A = 0\right)\mathclose{}}}\right]\mathclose{}^{\theta}
> && \text{(consistency)}
> \\
> &= \mathopen{}\left[{\Pr\mathopen{}\left(T(0) > t\right)\mathclose{}}\right]\mathclose{}^{\theta}
> && \text{(exchangeability)}
> \end{aligned}
> \tag{1.2}$$
>
> Take [logs](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of both sides:
>
> $$\begin{aligned}
> {\operatorname{log}\mathopen{}\left\{{\Pr\mathopen{}\left(T(1) > t\right)\mathclose{}}\right\}\mathclose{}}
> &= {\operatorname{log}\mathopen{}\left\{\mathopen{}\left[{\Pr\mathopen{}\left(T(0) > t\right)\mathclose{}}\right]\mathclose{}^{\theta}\right\}\mathclose{}}
> && \text{(take logs)}
> \\
> &= \theta\, {\operatorname{log}\mathopen{}\left\{{\Pr\mathopen{}\left(T(0) > t\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(log of a power)}
> \end{aligned}
> \tag{1.3}$$
>
> Some but not all untreated people would survive past $t$, so ${\operatorname{log}\mathopen{}\left\{{\Pr\mathopen{}\left(T(0) > t\right)\mathclose{}}\right\}\mathclose{}}$ is a negative number. Dividing both sides by it gives [Equation 1.1](#eq-ph-log-surv-ratio).

> **NOTE:**
>
> **Example 1.1 (Remission in the 6-MP leukemia trial)**
>
> Show R code
>
> ``` downlit
> data(drug6mp, package = "KMsurv")
> sixmp <- data.frame(
>   weeks = c(drug6mp$t1, drug6mp$t2),
>   relapse = c(rep(1, nrow(drug6mp)), drug6mp$relapse),
>   treated = rep(c(0, 1), each = nrow(drug6mp))
> )
> sixmp_cox <- survival::coxph(
>   survival::Surv(weeks, relapse) ~ treated,
>   data = sixmp
> )
> ```
>
> Show R code
>
> ``` downlit
> stopifnot(sixmp_cox$iter < 20)
> sixmp_hr <- exp(coef(sixmp_cox)[["treated"]])
> sixmp_fit <- survival::survfit(sixmp_cox, newdata = data.frame(treated = 0:1))
> sixmp_at_ten <- summary(sixmp_fit, times = 10)$surv[1, ]
> stopifnot(all.equal(log(sixmp_at_ten[[2]]) / log(sixmp_at_ten[[1]]), sixmp_hr))
> # show the logs of the rounded probabilities, so readers can check them:
> sixmp_logs <- sprintf("%.3f", log(round(sixmp_at_ten, 3)))
> ```
>
> Freireich et al. [\[2\]](#ref-freireich1963effect) randomized children in remission from acute leukemia to the drug 6-mercaptopurine (6-MP) or to a placebo. The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the number of weeks until relapse. Each child was matched with another child, and one of the two was [chosen at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice) to get the drug. This example ignores the matching to keep the model simple. A [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is 0.21, 6-MP versus placebo.
>
> By [Theorem 1.1](#thm-ph-log-surv-ratio), we can read this number without conditioning on who is still in remission. At 10 weeks, the model’s [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of remission are 0.803 with 6-MP and 0.347 with placebo. The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of their [logs](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) is the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio):
>
> $$\frac{{\operatorname{log}\mathopen{}\left\{0.803\right\}\mathclose{}}}{{\operatorname{log}\mathopen{}\left\{0.347\right\}\mathclose{}}}
> = \frac{-0.219}{-1.058}
> \approx 0.21
> \tag{1.4}$$
>
> In this model, the ratio of the logs is the same at every week from the first relapse on. The difference in remission probabilities is not, as [Figure 1.1](#fig-sixmp-surv) shows, so the figure tells a patient more than the hazard ratio does.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sixmp_curves <- data.frame(
> >   weeks = rep(c(0, sixmp_fit$time), times = 2),
> >   surv = c(1, sixmp_fit$surv[, 1], 1, sixmp_fit$surv[, 2]),
> >   arm = rep(c("Placebo", "6-MP"), each = length(sixmp_fit$time) + 1)
> > )
> > ggplot(sixmp_curves) +
> >   aes(x = weeks, y = surv, colour = arm, linetype = arm) +
> >   geom_step(linewidth = 0.8) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Weeks since randomization",
> >     y = "Probability of remission",
> >     colour = "",
> >     linetype = ""
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two step curves of the estimated probability of remission against weeks since randomization, from the Cox model. Both start at 1. The placebo curve falls quickly, to about 0.35 at 10 weeks and nearly 0 at 23 weeks. The 6-MP curve falls slowly, to about 0.8 at 10 weeks and about 0.45 at 23 weeks.](causal-hazard-contrasts_files/figure-revealjs/sixmp-surv-plot-1.png)](causal-hazard-contrasts_files/figure-revealjs/sixmp-surv-plot-1.png "Figure 1.1: Estimated probability of staying in remission in the 6-MP trial, from a Cox model with treatment as the only covariate.")
> >
> > Figure 1.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of staying in remission in the 6-MP trial, from a [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with treatment as the only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

# 2 The hazard ratio at one time

> **NOTE:**
>
> **Definition 2.1 (Always-survivors)**
>
> Let $T(1)$ and $T(0)$ be a person’s [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times with and without treatment. The **always-survivors** at time $t$ are the people who would still be [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at time $t$ with treatment, and also without it [\[1\]](#ref-martinussen2020subtleties):
>
> $$\mathopen{}\left\{T(0) \ge t\right\}\mathclose{} \cap \mathopen{}\left\{T(1) \ge t\right\}\mathclose{}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Five people with known potential event times)**
>
> Show R code
>
> ``` downlit
> potential <- data.frame(
>   person = c("A", "B", "C", "D", "E"),
>   t0 = c(1, 2, 4, 5, 6),
>   t1 = c(2, 5, 6, 5, 8)
> )
> cutoff <- 4
> who <- function(keep) paste(potential$person[keep], collapse = ", ")
> ```
>
> Suppose that we knew both [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times for five people. We never do, because each person gets only one of the two treatments.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > potential |>
> >   dplyr::mutate(
> >     always = ifelse(t0 >= cutoff & t1 >= cutoff, "yes", "no")
> >   ) |>
> >   knitr::kable(
> >     col.names = c(
> >       "Person", "Years without treatment", "Years with treatment",
> >       paste("Always-survivor at", cutoff, "years?")
> >     ),
> >     align = "lccc"
> >   )
> > ```
> >
> > | Person | Years without treatment | Years with treatment | Always-survivor at 4 years? |
> > |:---|:--:|:--:|:--:|
> > | A | 1 | 2 | no |
> > | B | 2 | 5 | no |
> > | C | 4 | 6 | yes |
> > | D | 5 | 5 | yes |
> > | E | 6 | 8 | yes |
> >
> > Table 2.1: Potential event times for five hypothetical people
>
> [Table 2.1](#tbl-always-survivors) gives three groups at 4 years:
>
> - With treatment, B, C, D, E would still be [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk).
> - Without treatment, C, D, E would still be at risk.
> - The [always-survivors](#def-always-survivors) are C, D, E.
>
> A [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) at 4 years compares the first group to the second. Person B is in the first group only, and is there because of the treatment.

> **NOTE:**
>
> **Definition 2.2 (Causal hazard ratio)**
>
> For $a \in \mathopen{}\left\{0, 1\right\}\mathclose{}$, let ${\mathbb{h}}_a^*(t)$ be the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of the [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event time $T(a)$ among the [always-survivors](#def-always-survivors) at time $t$. The **causal hazard ratio** at time $t$ compares these two hazards, which belong to the same people [\[1\]](#ref-martinussen2020subtleties), [\[3\]](#ref-wiktionary_causal), [\[4\]](#ref-wiktionary_hazard_ratio):
>
> $$\text{ϙ}_{{\mathbb{h}}}^*(t) \stackrel{\text{def}}{=}\frac{{\mathbb{h}}_1^*(t)}{{\mathbb{h}}_0^*(t)}
> \tag{2.2}$$

# 3 Frailty models

> **NOTE:**
>
> **Definition 3.1 (Frailty)** A person’s **frailty** is a positive number $Z$ that multiplies the person’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and that nobody has measured [\[1\]](#ref-martinussen2020subtleties), [\[5\]](#ref-wiktionary_frailty). Let $g_a(t)$ be the hazard of the [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event time $T(a)$ for a person with frailty 1. Then the hazard of $T(a)$ for a person with frailty $z$ is
>
> $${\mathbb{h}}_a(t \mid z) = z \, g_a(t)
> \tag{3.1}$$

> **NOTE:**
>
> **Example 3.1 (A frailty of 2 doubles the hazard)**
>
> Show R code
>
> ``` downlit
> base_hazard <- 0.1
> frailties <- c(low = 0.5, high = 2)
> own_hazard <- frailties * base_hazard
> ```
>
> In a hypothetical trial, suppose that treated people with [frailty](#def-frailty) 1 have [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $g_1(t) = 0.1$ deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). A treated person with frailty $z = 2$ then has hazard
>
> $${\mathbb{h}}_1(t \mid z = 2)
> = 2 \times 0.1
> = 0.2
> \tag{3.2}$$
>
> deaths per person-year, and a treated person with frailty $z = 0.5$ has hazard $0.5 \times 0.1 = 0.05$. The people with high frailty tend to die first, so as time passes, the average frailty of the survivors in each group falls.

> **NOTE:**
>
> **Theorem 3.1 (The causal hazard ratio is the hazard ratio at a fixed frailty)**
>
> Suppose that each person has a [frailty](#def-frailty) $Z$, and that the [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times $T(0)$ and $T(1)$ are [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) given $Z$. Suppose also that $g_0(t) > 0$, that some people are [always-survivors](#def-always-survivors) at time $t$, and that their [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) frailty is a number, not infinity. Then the [causal hazard ratio](#def-causal-hazard-ratio) is the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) among people who have the same frailty [\[1\]](#ref-martinussen2020subtleties):
>
> $$\text{ϙ}_{{\mathbb{h}}}^*(t) = \frac{g_1(t)}{g_0(t)}
> \tag{3.3}$$

> **NOTE:**
>
> *Proof*. Let $\mathcal{S}_t$ be the event that a person is an [always-survivor](#def-always-survivors) at time $t$. Given $Z$, the event time $T(a)$ is independent of the other [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event time, so also conditioning on the other time doesn’t change the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $T(a)$. For an always-survivor with [frailty](#def-frailty) $z$, that hazard is therefore $z \, g_a(t)$. The hazard of $T(a)$ among all the always-survivors is the mean of these hazards. [The theorem on the hazard of a mixed population](../chapters/proportional-hazards-models.llms.md#thm-population-hazard) gives the reason for $K$ groups, and the same steps work for a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) frailty, with an [integral](https://morrison-lab.github.io/mds/measures-integrals.html#def-integral) over $z$ in place of the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation):
>
> $$\begin{aligned}
> {\mathbb{h}}_a^*(t)
> &= {{\mathbb{E}\mathopen{}\left[Z \, g_a(t) \mid\mathcal{S}_t\right]\mathclose{}}}
> && \text{(mean hazard)}
> \\
> &= g_a(t) \, {{\mathbb{E}\mathopen{}\left[Z \mid\mathcal{S}_t\right]\mathclose{}}}
> && \text{(factor out)}
> \end{aligned}
> \tag{3.4}$$
>
> The mean frailty of the always-survivors is the same number for $a = 1$ and $a = 0$, so it does not affect the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio):
>
> $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}^*(t)
> &= \frac{{\mathbb{h}}_1^*(t)}{{\mathbb{h}}_0^*(t)}
> \\ &\quad \text{(definition of the causal hazard ratio)}
> \\
> &= \frac{g_1(t) \, {{\mathbb{E}\mathopen{}\left[Z \mid\mathcal{S}_t\right]\mathclose{}}}}{g_0(t) \, {{\mathbb{E}\mathopen{}\left[Z \mid\mathcal{S}_t\right]\mathclose{}}}}
> \\ &\quad \text{(substitute the two mean hazards)}
> \\
> &= \frac{g_1(t)}{g_0(t)}
> \\ &\quad \text{(divide top and bottom by } {{\mathbb{E}\mathopen{}\left[Z \mid\mathcal{S}_t\right]\mathclose{}}} \text{)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> **Theorem 3.2 (With a gamma frailty, the causal hazard ratio depends on the frailty variance)**
>
> Suppose that [consistency](../chapters/causal-inference.llms.md#def-consistency) and [unconditional exchangeability](../chapters/causal-inference.llms.md#def-unconditional-exchangeability) hold, as they do in an ideal [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct). Suppose also that each treatment has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${\Pr\mathopen{}\left(A = a\right)\mathclose{}} > 0$, that the conditions of [Theorem 3.1](#thm-causal-hr-frailty) hold, and that the [frailty](#def-frailty) $Z$ has a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with mean 1 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\phi > 0$. Let ${\mathbb{h}}(t \mid a)$ and ${\mathbb{H}}(t \mid a)$ be the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) and [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) in the group with treatment $a$. Then the [causal hazard ratio](#def-causal-hazard-ratio) is the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of the two groups, times a factor that depends on their cumulative hazards [\[1\]](#ref-martinussen2020subtleties):
>
> $$\text{ϙ}_{{\mathbb{h}}}^*(t)
> = \frac{{{\mathbb{h}}\mathopen{}\left(t \mid 1\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid 0\right)\mathclose{}}}
> \cdot {\operatorname{exp}\mathopen{}\left\{\phi \mathopen{}\left[{{\mathbb{H}}\mathopen{}\left(t \mid 1\right)\mathclose{}} - {{\mathbb{H}}\mathopen{}\left(t \mid 0\right)\mathclose{}}\right]\mathclose{}\right\}\mathclose{}}
> \tag{3.6}$$

> **NOTE:**
>
> *Proof*. Let $G_a(t) \stackrel{\text{def}}{=}\int_{u=0}^{t} g_a(u) \, du$. By [Equation 3.1](#eq-frailty), the [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event time $T(a)$ of a person with [frailty](#def-frailty) $z$ has [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) $z \, G_a(t)$. A [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with mean 1 and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\phi$ has shape and rate both equal to $r \stackrel{\text{def}}{=}1/\phi$. So the [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) in group $a$ is a mean over this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution):
>
> $$\begin{aligned}
> \mathbb{S}(t \mid a)
> &= {{\Pr\mathopen{}\left(T > t \mid A = a\right)\mathclose{}}}
> && \text{(definition)}
> \\
> &= {{\Pr\mathopen{}\left(T(a) > t \mid A = a\right)\mathclose{}}}
> && \text{(consistency)}
> \\
> &= {\Pr\mathopen{}\left(T(a) > t\right)\mathclose{}}
> && \text{(exchangeability)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\Pr\mathopen{}\left(T(a) > t \mid Z\right)\mathclose{}}}\right]\mathclose{}}
> && \text{(total prob.)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{-Z \, G_a(t)\right\}\mathclose{}}\right]\mathclose{}}
> && \text{(from hazard)}
> \\
> &= \int_{z=0}^{\infty} \text{e}^{-z G_a(t)} \, \frac{r^r}{\Gamma(r)} \, z^{r-1} \text{e}^{-rz} \, dz
> && \text{(gamma density)}
> \\
> &= \int_{z=0}^{\infty} \frac{r^r}{\Gamma(r)} \, z^{r-1} \text{e}^{-z \mathopen{}\left(r + G_a(t)\right)\mathclose{}} \, dz
> && \text{(add exponents)}
> \\
> &= \frac{r^r}{\Gamma(r)} \cdot \frac{\Gamma(r)}{\mathopen{}\left(r + G_a(t)\right)\mathclose{}^r}
> && \text{(gamma integral)}
> \\
> &= \frac{r^r}{\mathopen{}\left(r + G_a(t)\right)\mathclose{}^r}
> && \text{(divide by } \Gamma(r) \text{)}
> \\
> &= \mathopen{}\left(\frac{r}{r + G_a(t)}\right)\mathclose{}^r
> && \text{(one power)}
> \\
> &= \mathopen{}\left(\frac{1/\phi}{1/\phi + G_a(t)}\right)\mathclose{}^{1/\phi}
> && \text{(substitute } r = 1/\phi \text{)}
> \\
> &= \mathopen{}\left(\frac{1}{1 + \phi \, G_a(t)}\right)\mathclose{}^{1/\phi}
> && \text{(multiply top and bottom by } \phi \text{)}
> \\
> &= \mathopen{}\left(1 + \phi \, G_a(t)\right)\mathclose{}^{-1/\phi}
> && \text{(reciprocal)}
> \end{aligned}
> \tag{3.7}$$
>
> So the cumulative hazard in group $a$ is
>
> $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}
> &= -{\operatorname{log}\mathopen{}\left\{\mathbb{S}(t \mid a)\right\}\mathclose{}}
> && \text{(from survival)}
> \\
> &= -{\operatorname{log}\mathopen{}\left\{\mathopen{}\left(1 + \phi \, G_a(t)\right)\mathclose{}^{-1/\phi}\right\}\mathclose{}}
> && \text{(substitute)}
> \\
> &= -\mathopen{}\left(-\frac{1}{\phi}\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 + \phi \, G_a(t)\right\}\mathclose{}}
> && \text{(log of a power)}
> \\
> &= \frac{1}{\phi} {\operatorname{log}\mathopen{}\left\{1 + \phi \, G_a(t)\right\}\mathclose{}}
> && \text{(multiply the two minus signs)}
> \end{aligned}
> \tag{3.8}$$
>
> Solve [Equation 3.8](#eq-gamma-frailty-cuhaz) for $G_a(t)$:
>
> $$\begin{aligned}
> \phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}} &= {\operatorname{log}\mathopen{}\left\{1 + \phi \, G_a(t)\right\}\mathclose{}}
> && \text{(multiply by } \phi \text{)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}} &= 1 + \phi \, G_a(t)
> && \text{(exponentiate)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}} - 1 &= \phi \, G_a(t)
> && \text{(subtract 1)}
> \\
> \frac{{\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}} - 1}{\phi} &= G_a(t)
> && \text{(divide by } \phi \text{)}
> \end{aligned}
> \tag{3.9}$$
>
> Then take the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of both sides with respect to $t$:
>
> $$\begin{aligned}
> g_a(t)
> &= \frac{\partial }{\partial t} \, \frac{{\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}} - 1}{\phi}
> && \text{(derivative)}
> \\
> &= \frac{1}{\phi} \, {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}} \cdot \phi \, {{\mathbb{h}}\mathopen{}\left(t \mid a\right)\mathclose{}}
> && \text{(chain rule)}
> \\
> &= {{\mathbb{h}}\mathopen{}\left(t \mid a\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid a\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(} \phi / \phi = 1 \text{)}
> \end{aligned}
> \tag{3.10}$$
>
> Substitute [Equation 3.10](#eq-gamma-frailty-g) into [Theorem 3.1](#thm-causal-hr-frailty):
>
> $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}^*(t)
> &= \frac{g_1(t)}{g_0(t)}
> && \text{(theorem)}
> \\
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid 1\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid 1\right)\mathclose{}}\right\}\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid 0\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid 0\right)\mathclose{}}\right\}\mathclose{}}}
> && \text{(substitute)}
> \\
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid 1\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid 0\right)\mathclose{}}} \cdot {\operatorname{exp}\mathopen{}\left\{\phi \, {{\mathbb{H}}\mathopen{}\left(t \mid 1\right)\mathclose{}} - \phi \, {{\mathbb{H}}\mathopen{}\left(t \mid 0\right)\mathclose{}}\right\}\mathclose{}}
> && \text{(subtract powers)}
> \\
> &= \frac{{{\mathbb{h}}\mathopen{}\left(t \mid 1\right)\mathclose{}}}{{{\mathbb{h}}\mathopen{}\left(t \mid 0\right)\mathclose{}}} \cdot {\operatorname{exp}\mathopen{}\left\{\phi \mathopen{}\left[{{\mathbb{H}}\mathopen{}\left(t \mid 1\right)\mathclose{}} - {{\mathbb{H}}\mathopen{}\left(t \mid 0\right)\mathclose{}}\right]\mathclose{}\right\}\mathclose{}}
> && \text{(factor out } \phi \text{)}
> \end{aligned}
> \tag{3.11}$$

> **NOTE:**
>
> **Example 3.2 (A hazard ratio of 1 doesn’t show that a treatment stopped working)**
>
> Show R code
>
> ``` downlit
> hr_one <- list(control = 0.2, early = 0.5, change = 4)
> # hazard and cumulative hazard in the two arms
> hr_one$ratio <- function(t) ifelse(t <= hr_one$change, hr_one$early, 1)
> hr_one$cuhaz0 <- function(t) hr_one$control * t
> hr_one$cuhaz1 <- function(t) {
>   hr_one$control *
>     (hr_one$early * pmin(t, hr_one$change) + pmax(t - hr_one$change, 0))
> }
> hr_one$causal <- function(t, phi) {
>   hr_one$ratio(t) * exp(phi * (hr_one$cuhaz1(t) - hr_one$cuhaz0(t)))
> }
> hr_one$gap <- hr_one$cuhaz1(6) - hr_one$cuhaz0(6)
> hr_one$late <- hr_one$causal(6, phi = 1)
> stopifnot(all.equal(hr_one$late, hr_one$causal(8, phi = 1)))
> ```
>
> Martinussen et al. [\[1\]](#ref-martinussen2020subtleties) study a trial like this one. We use the [hazard ratios](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) and the time of the change in their simulation, but fewer deaths and a different kind of [frailty](#def-frailty). The untreated group has a constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of 0.2 deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) is 0.5 for the first 4 years, and 1 from then on. It is tempting to conclude that the treatment stops working after year 4.
>
> Suppose that the conditions of [Theorem 3.2](#thm-gamma-frailty-hr) hold, and that the [frailties](#def-frailty) have [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) 1. After year 4, the two hazards are equal, so the gap between the two [cumulative hazards](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) no longer changes. At any such time $t$:
>
> $$\begin{aligned}
> {{\mathbb{H}}\mathopen{}\left(t \mid 1\right)\mathclose{}} - {{\mathbb{H}}\mathopen{}\left(t \mid 0\right)\mathclose{}}
> &= \mathopen{}\left(0.5 - 1\right)\mathclose{} \cdot 0.2 \cdot 4
> \\
> &= -0.4
> \end{aligned}
> \tag{3.12}$$
>
> By [Theorem 3.2](#thm-gamma-frailty-hr), the [causal hazard ratio](#def-causal-hazard-ratio) is still less than 1:
>
> $$\begin{aligned}
> \text{ϙ}_{{\mathbb{h}}}^*(t)
> &= 1 \cdot {\operatorname{exp}\mathopen{}\left\{1 \cdot \mathopen{}\left(-0.4\right)\mathclose{}\right\}\mathclose{}}
> \\
> &\approx 0.67
> \end{aligned}
> \tag{3.13}$$
>
> So for the [always-survivors](#def-always-survivors), the treatment still cuts the hazard by 33%. The hazard ratio of the two groups hides this benefit, because the treatment has kept more frail people alive in the treated group. [Figure 3.1](#fig-hr-becomes-one) shows the causal hazard ratio for three frailty variances.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hr_one_curves <- expand.grid(
> >   t = seq(0, 8, by = 0.01),
> >   phi = c(0, 0.5, 1)
> > )
> > hr_one_curves$ratio <- with(hr_one_curves, hr_one$causal(t, phi))
> > hr_one_curves$variance <- factor(hr_one_curves$phi)
> > ggplot(hr_one_curves) +
> >   aes(
> >     x = t,
> >     y = ratio,
> >     colour = variance,
> >     linetype = variance,
> >     group = interaction(variance, t > hr_one$change)
> >   ) +
> >   geom_line(linewidth = 0.8) +
> >   expand_limits(y = 0) +
> >   labs(
> >     x = "Years since randomization",
> >     y = "Causal hazard ratio",
> >     colour = "Frailty variance",
> >     linetype = "Frailty variance"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three curves of the hazard ratio against years since randomization. With frailty variance 0, the ratio is 0.5 until year 4, then jumps to 1. With variance 0.5, it falls slowly from 0.5 to about 0.4 at year 4, then jumps to about 0.8. With variance 1, it falls to about 0.34 at year 4, then jumps to about 0.67. All three are flat after year 4.](causal-hazard-contrasts_files/figure-revealjs/hr-becomes-one-1.png)](causal-hazard-contrasts_files/figure-revealjs/hr-becomes-one-1.png "Figure 3.1: Causal hazard ratios in a hypothetical trial, for three variances of the frailty. All three give the same hazards in the two groups, so data can’t tell them apart. With variance 0, everyone has the same frailty, and the causal hazard ratio is the hazard ratio of the two groups.")
> >
> > Figure 3.1: [Causal hazard ratios](#def-causal-hazard-ratio) in a hypothetical trial, for three [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [frailty](#def-frailty). All three give the same [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) in the two groups, so [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t tell them apart. With variance 0, everyone has the same frailty, and the causal hazard ratio is the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of the two groups.

> **NOTE:**
>
> *Remark 3.1* (Limits on learning the effect at one time).
>
> - *The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t choose a curve in [Figure 3.1](#fig-hr-becomes-one).* The trial [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the two groups’ [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard), and every [frailty](#def-frailty) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in the figure gives the same two hazards. In their kidney cancer example, Martinussen et al. [\[1\]](#ref-martinussen2020subtleties) try several frailty variances, to show how the [causal hazard ratio](#def-causal-hazard-ratio) changes with the choice.
> - *The [independence](https://morrison-lab.github.io/pds/independence.html#def-cind) assumption can’t be tested.* Nobody sees both [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times for one person. The same authors call the assumption biologically implausible, and changing the frailty variance doesn’t check it.
> - *A different design can show when a treatment stops working.* The authors suggest a trial that randomly switches some treated people to the [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) treatment at planned times.
> - *Some comparisons don’t need a frailty model.* They need neither the independence assumption nor a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for the frailty. In a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct), these comparisons describe everyone who started [\[1\]](#ref-martinussen2020subtleties): [survival curves](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn), the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two groups’ [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) by time $t$, and the difference between their [restricted mean survival times](../chapters/proportional-hazards-models.llms.md#def-rmst).

# 4 Additive hazards

> **NOTE:**
>
> **Theorem 4.1 (Under additive hazards, a randomized trial’s groups stay balanced among the people still at risk)**
>
> Let $A$ be a treatment with values 0 and 1, let $Z$ be a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) with values $1, \ldots, K$, and let $T$ be a [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) event time. Suppose that $A$ and $Z$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), as in a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct), and that the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) adds the contributions of $A$ and $Z$:
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid a, z\right)\mathclose{}} = \psi(t) \, a + \omega(t, z)
> \tag{4.1}$$
>
> Then at every time $t$ when some people in both groups are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk), $Z$ has the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) among those people in the two groups [\[1, Sec. 3.5\]](#ref-martinussen2020subtleties):
>
> $${{\Pr\mathopen{}\left(Z = z \mid T \ge t, A = 1\right)\mathclose{}}} = {{\Pr\mathopen{}\left(Z = z \mid T \ge t, A = 0\right)\mathclose{}}}
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. Let $\Psi(t) \stackrel{\text{def}}{=}\int_{u=0}^t \psi(u) \, du$, and let $\Omega(t, z) \stackrel{\text{def}}{=}\int_{u=0}^t \omega(u, z) \, du$. The [survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) is a product of one factor for $a$ and one for $z$:
>
> $$\begin{aligned}
> \mathbb{S}(t \mid a, z)
> &= {\operatorname{exp}\mathopen{}\left\{-\int_{u=0}^t {{\mathbb{h}}\mathopen{}\left(u \mid a, z\right)\mathclose{}} \, du\right\}\mathclose{}}
> \\ &\quad \text{(survival from the hazard)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-\int_{u=0}^t \mathopen{}\left\{\psi(u) \, a + \omega(u, z)\right\}\mathclose{} \, du\right\}\mathclose{}}
> \\ &\quad \text{(additive hazards)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t) - \Omega(t, z)\right\}\mathclose{}}
> \\ &\quad \text{(integral of a sum)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, z)\right\}\mathclose{}}
> \\ &\quad \text{(exponential of a sum)}
> \end{aligned}
> \tag{4.3}$$
>
> The first step is [the relation between survival and hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz). Then, for $a = 0$ and for $a = 1$,
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(Z = z \mid T \ge t, A = a\right)\mathclose{}}}
> \\
> &= \frac{{{\Pr\mathopen{}\left(Z = z \mid A = a\right)\mathclose{}}} \, {{\Pr\mathopen{}\left(T \ge t \mid A = a, Z = z\right)\mathclose{}}}}
> {\sum_{k=1}^{K} {{\Pr\mathopen{}\left(Z = k \mid A = a\right)\mathclose{}}} \, {{\Pr\mathopen{}\left(T \ge t \mid A = a, Z = k\right)\mathclose{}}}}
> \\ &\quad \text{(Bayes' theorem)}
> \\
> &= \frac{{\Pr\mathopen{}\left(Z = z\right)\mathclose{}} \, {{\Pr\mathopen{}\left(T \ge t \mid A = a, Z = z\right)\mathclose{}}}}
> {\sum_{k=1}^{K} {\Pr\mathopen{}\left(Z = k\right)\mathclose{}} \, {{\Pr\mathopen{}\left(T \ge t \mid A = a, Z = k\right)\mathclose{}}}}
> \\ &\quad \text{(} A \text{ and } Z \text{ are independent)}
> \\
> &= \frac{{\Pr\mathopen{}\left(Z = z\right)\mathclose{}} \, \mathbb{S}(t \mid a, z)}
> {\sum_{k=1}^{K} {\Pr\mathopen{}\left(Z = k\right)\mathclose{}} \, \mathbb{S}(t \mid a, k)}
> \\ &\quad \text{(continuous event time)}
> \\
> &= \frac{{\Pr\mathopen{}\left(Z = z\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, z)\right\}\mathclose{}}}
> {\sum_{k=1}^{K} {\Pr\mathopen{}\left(Z = k\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, k)\right\}\mathclose{}}}
> \\ &\quad \text{(the two factors)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \, {\Pr\mathopen{}\left(Z = z\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, z)\right\}\mathclose{}}}
> {{\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \, \sum_{k=1}^{K} {\Pr\mathopen{}\left(Z = k\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, k)\right\}\mathclose{}}}
> \\ &\quad \text{(factor } {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \text{ out of the sum)}
> \\
> &= \frac{{\Pr\mathopen{}\left(Z = z\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, z)\right\}\mathclose{}}}
> {\sum_{k=1}^{K} {\Pr\mathopen{}\left(Z = k\right)\mathclose{}} \, {\operatorname{exp}\mathopen{}\left\{-\Omega(t, k)\right\}\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by } {\operatorname{exp}\mathopen{}\left\{-a \, \Psi(t)\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{4.4}$$
>
> The last line doesn’t contain $a$, so it is the same for both groups. The first step is [Bayes’ theorem](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes).

> **NOTE:**
>
> **Corollary 4.1 (Under additive hazards, the whole population has the same hazard difference as people with the same** $Z$) Under the conditions of [Theorem 4.1](#thm-additive-balance), the difference between the two groups’ [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) without conditioning on $Z$ is also $\psi(t)$ [\[1, Sec. 3.5\]](#ref-martinussen2020subtleties):
>
> $${{\mathbb{h}}\mathopen{}\left(t \mid A = 1\right)\mathclose{}} - {{\mathbb{h}}\mathopen{}\left(t \mid A = 0\right)\mathclose{}} = \psi(t)
> \tag{4.5}$$

> **NOTE:**
>
> *Proof*. Let $q_t(z)$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in [Equation 4.2](#eq-additive-balance), which is the same number in both groups. By [the theorem on the hazard of a mixed population](../chapters/proportional-hazards-models.llms.md#thm-population-hazard),
>
> $$\begin{aligned}
> {{\mathbb{h}}\mathopen{}\left(t \mid A = a\right)\mathclose{}}
> &= \sum_{z=1}^{K} q_t(z) \, {{\mathbb{h}}\mathopen{}\left(t \mid a, z\right)\mathclose{}}
> && \text{(mean over } Z)
> \\
> &= \sum_{z=1}^{K} q_t(z) \, \mathopen{}\left\{\psi(t) \, a + \omega(t, z)\right\}\mathclose{}
> && \text{(additive hazards)}
> \\
> &= \sum_{z=1}^{K} \mathopen{}\left\{q_t(z) \, \psi(t) \, a + q_t(z) \, \omega(t, z)\right\}\mathclose{}
> && \text{(distribute)}
> \\
> &= \sum_{z=1}^{K} q_t(z) \, \psi(t) \, a + \sum_{z=1}^{K} q_t(z) \, \omega(t, z)
> && \text{(split the sum)}
> \\
> &= \psi(t) \, a \sum_{z=1}^{K} q_t(z) + \sum_{z=1}^{K} q_t(z) \, \omega(t, z)
> && \text{(factor out)}
> \\
> &= \psi(t) \, a + \sum_{z=1}^{K} q_t(z) \, \omega(t, z)
> && \text{(probabilities)}
> \end{aligned}
> \tag{4.6}$$
>
> The last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the same for $a = 1$ and $a = 0$, so it cancels when we subtract:
>
> $$\begin{aligned}
> &{{\mathbb{h}}\mathopen{}\left(t \mid A = 1\right)\mathclose{}} - {{\mathbb{h}}\mathopen{}\left(t \mid A = 0\right)\mathclose{}}
> \\
> &= \mathopen{}\left\{\psi(t) \cdot 1 + \sum_{z=1}^{K} q_t(z) \, \omega(t, z)\right\}\mathclose{}
> - \mathopen{}\left\{\psi(t) \cdot 0 + \sum_{z=1}^{K} q_t(z) \, \omega(t, z)\right\}\mathclose{}
> \\ &\quad \text{(substitute)}
> \\
> &= \psi(t) \cdot 1 - \psi(t) \cdot 0
> \\ &\quad \text{(subtract the shared sum)}
> \\
> &= \psi(t)
> \\ &\quad \text{(simplify)}
> \end{aligned}
> \tag{4.7}$$

> **NOTE:**
>
> **Example 4.1 (A treatment that adds to the hazard, and one that multiplies it)**
>
> Show R code
>
> ``` downlit
> add_low <- 0.02
> add_high <- 0.40
> add_effect <- 0.10
> mult_effect <- 2
>
> # the high-risk share, and the mean hazard, among the people still at risk
> still_at_risk <- function(t, low, high) {
>   share <- exp(-high * t) / (exp(-high * t) + exp(-low * t))
>   list(share = share, haz = share * high + (1 - share) * low)
> }
> untreated <- function(t) still_at_risk(t, add_low, add_high)
> adds <- function(t) {
>   still_at_risk(t, add_low + add_effect, add_high + add_effect)
> }
> multiplies <- function(t) {
>   still_at_risk(t, add_low * mult_effect, add_high * mult_effect)
> }
> stopifnot(
>   all.equal(adds(1:10)$share, untreated(1:10)$share),
>   all.equal(adds(1:10)$haz - untreated(1:10)$haz, rep(add_effect, 10)),
>   multiplies(5)$haz < untreated(5)$haz
> )
> share_pct <- function(x) paste0(round(100 * x), "%")
> ```
>
> Take a trial like the one in [the example of a harmful treatment](../chapters/proportional-hazards-models.llms.md#exm-depletion-susceptibles). Half of the people have a low constant [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) without treatment, 0.02 deaths per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The other half have a high one, 0.40. [Figure 4.1](#fig-additive-balance) shows the high-risk share among the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) for two harmful treatments.
>
> - *The treatment adds 0.1 to everyone’s hazard.* The two groups lose their high-risk people equally fast. At 5 years, the high-risk share is 13% with treatment and 13% without it. By [Corollary 4.1](#cor-additive-collapse), the hazards of the two whole groups also differ by 0.1 at every time.
> - *The treatment multiplies everyone’s hazard by 2.* The treated group loses its high-risk people faster. At 5 years, the shares are 2% and 13%. The treated group’s hazard is then 0.057, which is less than the untreated group’s 0.069, although the treatment harms everyone.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > years <- seq(0, 10, by = 0.1)
> > panel_names <- c("Treatment adds 0.1", "Treatment multiplies by 2")
> > shares <- data.frame(
> >   years = rep(years, 4),
> >   share = c(
> >     untreated(years)$share, adds(years)$share,
> >     untreated(years)$share, multiplies(years)$share
> >   ),
> >   group = factor(
> >     rep(rep(c("Untreated", "Treated"), each = length(years)), 2),
> >     levels = c("Untreated", "Treated")
> >   ),
> >   panel = rep(panel_names, each = 2 * length(years))
> > )
> > ggplot2::ggplot(shares) +
> >   ggplot2::aes(x = years, y = share, colour = group, linetype = group) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::facet_wrap(~panel) +
> >   ggplot2::scale_y_continuous(labels = scales::percent) +
> >   ggplot2::scale_colour_manual(
> >     values = c(Untreated = "steelblue", Treated = "darkorange")
> >   ) +
> >   ggplot2::scale_linetype_manual(
> >     values = c(Untreated = "solid", Treated = "dashed")
> >   ) +
> >   ggplot2::labs(
> >     x = "Years since randomization",
> >     y = "High-risk share of those at risk",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels of the high-risk share among people still at risk over 10 years. In the first panel, where the treatment adds to the hazard, the treated and untreated curves coincide and fall from 50 percent to about 2 percent. In the second, where the treatment multiplies the hazard, the treated curve falls faster and is below the untreated curve after the start.](causal-hazard-contrasts_files/figure-revealjs/additive-balance-plot-1.png)](causal-hazard-contrasts_files/figure-revealjs/additive-balance-plot-1.png "Figure 4.1: High-risk share among the people still at risk in two hypothetical trials, one with an additive treatment effect and one with a multiplicative effect.")
> >
> > Figure 4.1: High-risk share among the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) in two hypothetical trials, one with an additive treatment effect and one with a multiplicative effect.

> **NOTE:**
>
> **Theorem 4.2 (If the potential event times are independent given** $Z$, the always-survivors have the same hazard difference as people with the same $Z$) Let $Z$ be a [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) with values $1, \ldots, K$, and let the [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times $T(0)$ and $T(1)$ be [continuous](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv). For $a \in \mathopen{}\left\{0, 1\right\}\mathclose{}$, suppose that people with $Z = z$ have the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) $\psi(t) \, a + \omega(t, z)$ for $T(a)$, and that $T(0)$ and $T(1)$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) $Z$. Suppose also that some people are [always-survivors](#def-always-survivors) at time $t$, and let ${\mathbb{h}}_a^*(t)$ be the hazard of $T(a)$ among them. Then the difference between these two hazards is $\psi(t)$ [\[1, Sec. A.5\]](#ref-martinussen2020subtleties):
>
> $${\mathbb{h}}_1^*(t) - {\mathbb{h}}_0^*(t) = \psi(t)
> \tag{4.8}$$

> **NOTE:**
>
> *Proof*. Let $q^*_t(z)$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that $Z = z$ among the [always-survivors](#def-always-survivors) at time $t$. Given $Z$, the event time $T(a)$ is independent of the other [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event time, so also conditioning on the other time doesn’t change the [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard) of $T(a)$. As in the proof of [Theorem 3.1](#thm-causal-hr-frailty), the hazard among all the always-survivors is a mean:
>
> $$\begin{aligned}
> {\mathbb{h}}_a^*(t)
> &= \sum_{z=1}^{K} q^*_t(z) \, \mathopen{}\left\{\psi(t) \, a + \omega(t, z)\right\}\mathclose{}
> && \text{(mean hazard)}
> \\
> &= \sum_{z=1}^{K} \mathopen{}\left\{q^*_t(z) \, \psi(t) \, a + q^*_t(z) \, \omega(t, z)\right\}\mathclose{}
> && \text{(distribute)}
> \\
> &= \sum_{z=1}^{K} q^*_t(z) \, \psi(t) \, a + \sum_{z=1}^{K} q^*_t(z) \, \omega(t, z)
> && \text{(split the sum)}
> \\
> &= \psi(t) \, a \sum_{z=1}^{K} q^*_t(z) + \sum_{z=1}^{K} q^*_t(z) \, \omega(t, z)
> && \text{(factor out)}
> \\
> &= \psi(t) \, a + \sum_{z=1}^{K} q^*_t(z) \, \omega(t, z)
> && \text{(probabilities)}
> \end{aligned}
> \tag{4.9}$$
>
> The always-survivors are one group of people, so $q^*_t(z)$ is the same number for $a = 1$ and $a = 0$. The last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) therefore cancels when we subtract, as in [Equation 4.7](#eq-additive-collapse-difference).

> **NOTE:**
>
> **Example 4.2 (The always-survivors of the trial with an additive effect)**
>
> Show R code
>
> ``` downlit
> # a person is still at risk in both worlds with the product of the two
> # survival probabilities, if the two times are independent given the group
> both_high <- exp(-(2 * add_high + add_effect) * 5)
> both_low <- exp(-(2 * add_low + add_effect) * 5)
> both_share <- both_high / (both_high + both_low)
> both_haz <- both_share * add_high + (1 - both_share) * add_low
> ```
>
> Take the first treatment in [Example 4.1](#exm-additive-balance), which adds 0.1 to everyone’s [hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard). Suppose that the two [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times are [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) given the high-risk or low-risk group. At 5 years, 2.2% of the [always-survivors](#def-always-survivors) are high-risk, compared with 13% of the people still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) in each group of the trial. The hazards are:
>
> - for the always-survivors, 0.128 with treatment and 0.028 without it;
> - for the trial’s two groups, 0.169 with treatment and 0.069 without it.
>
> Both comparisons give a difference of 0.1.

> **NOTE:**
>
> *Remark 4.1* (Limits on reading a hazard difference as an effect).
>
> - *The balance is between two different groups of people.* [Theorem 4.1](#thm-additive-balance) compares the treated people who are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) with the untreated people who are. They needn’t be the same kind of people in ways that $Z$ leaves out [\[1, Sec. 3.5\]](#ref-martinussen2020subtleties).
> - *The conditions of [Theorem 4.2](#thm-causal-haz-diff) are strong.* They ask for a $Z$ that explains everything that the two [potential](../chapters/causal-inference.llms.md#def-potential-outcomes) event times share, and for [hazards](../chapters/intro-to-survival-analysis.llms.md#def-hazard) that are additive given that $Z$. If both hold in a [randomized experiment](../chapters/causal-inference.llms.md#sec-causal-rct) with [consistency](../chapters/causal-inference.llms.md#def-consistency), the hazard difference in [Corollary 4.1](#cor-additive-collapse) is also the always-survivors’ difference, even when nobody measured $Z$. The authors say that additive hazards are often unlikely for such a rich $Z$ [\[1, Sec. 3.5\]](#ref-martinussen2020subtleties).
> - *A good fit doesn’t show that the hazards are additive given* $Z$. With only $A$ in the model, $\psi(t)$ can be any function, so an [additive hazards model](../chapters/additive-hazards-models.llms.md#def-additive-haz) fits every two-group trial, according to [Proposition: Any two hazard functions follow an additive hazards model](../chapters/additive-hazards-models.llms.md#prp-additive-two-group). In [Example 3.2](#exm-hr-becomes-one), the two groups’ hazards are equal after year 4, although the treatment still protects people with the same [frailty](#def-frailty). In that example, the frailty multiplies the hazards, so the treatment’s effect on the hazard depends on the frailty, and the hazards aren’t additive given it.
>
> The [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) has no balance result like [Theorem 4.1](#thm-additive-balance), as the second treatment in [Example 4.1](#exm-additive-balance) shows. Aalen et al. [\[6\]](#ref-aalen2015does) describe this problem for randomized trials that are analyzed with a Cox model: when the treatment has an effect and the Cox model leaves out causes of the event, later [risk sets](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) can lose the balance that randomization gave, even without [censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor).

# 5 Further reading

- Martinussen et al. [\[1\]](#ref-martinussen2020subtleties) is the main source of this chapter.
- Post et al. [\[7\]](#ref-post2024builtin) show how the [hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) of two randomized groups drifts over time, for several [frailty](#def-frailty) [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution). They use the name [causal hazard ratio](#def-causal-hazard-ratio) for a different quantity, which describes everyone and not only the [always-survivors](#def-always-survivors). The article is free to read.

# References

\[1\]

T. Martinussen, S. Vansteelandt, and P. K. Andersen, “Subtleties in the interpretation of hazard contrasts,” *Lifetime Data Analysis*, vol. 26, no. 4, pp. 833–855, 2020, doi: [10.1007/s10985-020-09501-5](https://doi.org/10.1007/s10985-020-09501-5).

\[2\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

\[3\]

Wiktionary contributors, “Causal — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/causal>

\[4\]

Wiktionary contributors, “Hazard ratio — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/hazard_ratio>

\[5\]

Wiktionary contributors, “Frailty — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/frailty>

\[6\]

O. O. Aalen, R. J. Cook, and K. Røysland, “Does Cox analysis of a randomized survival study yield a causal treatment effect?” *Lifetime Data Analysis*, vol. 21, no. 4, pp. 579–593, 2015, doi: [10.1007/s10985-015-9335-y](https://doi.org/10.1007/s10985-015-9335-y).

\[7\]

R. A. J. Post, E. R. van den Heuvel, and H. Putter, “The built-in selection bias of hazard ratios formalized using structural causal models,” *Lifetime Data Analysis*, vol. 30, no. 2, pp. 404–438, 2024, doi: [10.1007/s10985-024-09617-y](https://doi.org/10.1007/s10985-024-09617-y).

Back to top
