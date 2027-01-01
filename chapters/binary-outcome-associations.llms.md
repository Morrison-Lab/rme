# Measures of Association for Binary Outcomes

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Risks, odds, odds ratios, and the logit and expit functions

Published

Last modified: 2027-01-01: 14:40:58 (UTC)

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

# Acknowledgements

This content is adapted from:

- Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 7
- Vittinghoff et al. [\[2\]](#ref-vittinghoff2e), Chapter 5
- [David Rocke](https://dmrocke.ucdavis.edu/)’s materials from the [2021 edition of Epi 204](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html)
- Nahhas [\[3\]](#ref-NahhasIRMPHR) [Chapter 6](https://www.bookdown.org/rwnahhas/RMPH/blr.html)

# 1 Introduction

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Introduction to Logistic Regression*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-03-30.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-1%20Introduction%20to%20Logistic%20Regression.pdf)) opens with this chapter’s material: risk estimation, [risk ratios](#def-RR) versus [odds ratios](#def-OR), and which of them each study design can estimate [\[4\]](#ref-rocke2021epi204).

This chapter reviews measures of association for [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var): [risks](#def-risk-epi), [risk differences](#def-RD), [risk ratios](#def-RR), [odds](#def-odds), and [odds ratios](#def-OR), along with the [logit](#def-logit-fn) and [expit](#def-expit) functions that connect probabilities, odds, and [log-odds](#def-logodds). These concepts are the vocabulary for [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) of binary outcomes. The [logistic regression chapter](../chapters/logistic-regression.llms.md) builds on them.

## 1.1 Risk estimation and prediction

In Epi 203, you have already seen methods for modeling [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) using one covariate that is also binary (such as exposure/non-exposure). In this section, we review one-covariate analyses, with a special focus on [risk ratios](#def-RR) and [odds ratios](#def-OR), which are important concepts for interpreting [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression).

> **NOTE:**
>
> **Definition 1.1 (Risk (incidence proportion, cumulative incidence))**
>
> In epidemiology, the **[risk](https://morrison-lab.github.io/sds/categorical-tests.html#def-outcome-risk)** of an [outcome event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) in a population (or a subgroup of a population) over a specified time period is the probability that a member of that population experiences the event during that period [\[5, Ch. 4\]](#ref-me4):
>
> $$\pi \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(\text{the event occurs during the period}\right)\mathclose{}}$$
>
> Risk is also called **incidence proportion** or **cumulative incidence** [\[5, Ch. 4\]](#ref-me4).

A risk is a probability, so it is unitless and lies between 0 and 1. A risk is only fully specified once its population and time period are stated: “the risk of MI” means nothing until we say *whose* risk, and over *how long*.

> **NOTE:**
>
> **Example 1.1 (One-year risk of influenza)**
>
> Suppose we follow 2000 people for one year, nobody is lost to [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), and 30 of them develop influenza during that year. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) one-year [risk](#def-risk-epi) of influenza in this [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) who developed influenza:
>
> $$\begin{aligned}
> \hat{\pi}
> &= \frac{\text{number who developed influenza}}{\text{number followed}}
> \\ &\quad \text{(sample proportion estimates the probability)}
> \\
> &= \frac{30}{2000}
> \\ &\quad \text{(substitute the counts)}
> \\
> &= 0.015
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.1}$$

> **NOTE:**
>
> **Example 1.2 (A case count is not a risk)**
>
> The [count](https://morrison-lab.github.io/sds/data.html#def-count) of 30 influenza cases from [Example 1.1](#exm-risk-epi) is not a [risk](#def-risk-epi): it is not a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), and it does not account for how many people were at risk. Suppose instead that 4000 people had been followed for the same year, with the same 30 cases. Then the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) risk would be:
>
> $$\begin{aligned}
> \hat{\pi}
> &= \frac{30}{4000}
> && \text{(substitute the counts)}
> \\
> &= 0.0075
> && \text{(divide)}
> \end{aligned}
> \tag{1.2}$$
>
> This risk is half the risk from [Example 1.1](#exm-risk-epi), even though the case count is identical.

> **NOTE:**
>
> *Remark 1.1* (Cumulative incidence has a second meaning). The name [cumulative incidence](#def-risk-epi) is used for the [risk](#def-risk-epi) when the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) is closed, meaning that no one enters or leaves after the start of the time period [\[5, Ch. 4\]](#ref-me4). The same name is also used for a different quantity: when several [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) types compete, the [cumulative incidence function](../chapters/building-cox-models.llms.md#def-cumulative-incidence) of one event type at time $t$ is the probability that this type of event occurs by time $t$ [\[5, Ch. 22\]](#ref-me4). This chapter uses the name only for the risk of a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var).

> **NOTE:**
>
> **Example 1.3 (Oral Contraceptive Use and Heart Attack)**
>
> - Research question: how does oral contraceptive (OC) use affect the risk of myocardial infarction (MI; a.k.a. heart attack)?
>
> This potential risk increase was a concern when oral contraceptives were first developed, because the original formulations used much higher doses of estrogen than are used today. Cardiovascular risk from combined oral contraceptives increases with estrogen dose, and the dose has been reduced substantially since those early formulations, so modern low-dose formulations carry much lower risk [\[6\]](#ref-roach2015combined).
>
> [Table 1.1](#tbl-oc-mi) contains simulated data for an imaginary follow-up (a.k.a. *prospective*) study in which two groups are identified, one using OCs and another not using OCs, and both groups are tracked for three years to determine how many in each groups have MIs.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(dplyr)
> > oc_mi <-
> >   tribble(
> >     ~OC, ~MI, ~Total,
> >     "OC use", 13, 5000,
> >     "No OC use", 7, 10000
> >   ) |>
> >   mutate(`No MI` = Total - MI) |>
> >   relocate(`No MI`, .after = MI)
> >
> > totals <-
> >   oc_mi |>
> >   summarize(across(c(MI, `No MI`, Total), sum)) |>
> >   mutate(OC = "Total")
> >
> > tbl_oc_mi <- bind_rows(oc_mi, totals)
> >
> > tbl_oc_mi |> pander::pander()
> > ```
> >
> > |    OC     | MI  | No MI  | Total  |
> > |:---------:|:---:|:------:|:------:|
> > |  OC use   | 13  | 4,987  | 5,000  |
> > | No OC use |  7  | 9,993  | 10,000 |
> > |   Total   | 20  | 14,980 | 15,000 |
> >
> > Table 1.1: Simulated data from study of oral contraceptive use and heart attack risk

> **NOTE:**
>
> **Exercise 1.1** Let ${\pi\mathopen{}\left(OC\right)\mathclose{}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for OC users. Let ${\pi\mathopen{}\left(\neg OC\right)\mathclose{}} \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(MI \mid\neg OC\right)\mathclose{}}}$ be the probability of an MI for OC non-users.
>
> [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) both probabilities from [Example 1.3](#exm-oc-mi).

> **NOTE:**
>
> *Solution 1.1* (Estimated risks of MI with and without OC use). The [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of each [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of that group who had an MI:
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}} &= \frac{13}{5000}
> \\
> &= 0.0026
> \end{aligned}
> \tag{1.3}$$
>
> $$\begin{aligned}
> {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}} &= \frac{7}{10000}
> \\
> &= 0.0007
> \end{aligned}
> \tag{1.4}$$

> **NOTE:**
>
> **Definition 1.2 (Treatment group)**
>
> In a study that compares [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure), a **treatment group** is the set of participants who receive the treatment of interest [\[5, Ch. 6\]](#ref-me4), [\[7\]](#ref-wikipedia_treatment_control_groups).

> **NOTE:**
>
> **Definition 1.3 (Control group)**
>
> In a study that compares [treatments](https://morrison-lab.github.io/pds/distributions.html#def-exposure), a **control group** is the set of participants who receive a comparison treatment instead of the treatment of interest [\[5, Ch. 6\]](#ref-me4), [\[8\]](#ref-wiktionary_control_group). The comparison treatment can be a placebo, a standard treatment, or no treatment.

> **NOTE:**
>
> **Example 1.4 (Treatment group and control group in the OC-MI study)**
>
> The study in [Example 1.3](#exm-oc-mi) enrolled women by whether they used oral contraceptives (OCs). It then followed them for three years to see who had an MI. OC use is the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of interest:
>
> - The 5,000 OC users are the [treatment group](#def-treatment-group).
> - The 10,000 women who did not use OCs are the [control group](#def-control-group).

> **NOTE:**
>
> **Example 1.5 (Cases and controls in another design of the OC-MI study)**
>
> The study in [Example 1.3](#exm-oc-mi) could have enrolled women by their [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) instead. It would enroll the 20 women who had an MI and a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the women who did not. That study would be a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study):
>
> - The 20 women who had an MI would be the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case).
> - The sampled women who had no MI would be the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control).

> **NOTE:**
>
> **Exercise 1.2** Give the two meanings that the word “controls” can have in study design.

> **NOTE:**
>
> *Solution 1.2*. “Controls” can mean either:
>
> - the members of a [control group](#def-control-group), who do not have the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of interest
> - the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) of a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study), who do not have the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of interest

> **NOTE:**
>
> **Exercise 1.3** State which kind of study uses each meaning of “controls” in [Solution 1.2](#sol-def-controls).

> **NOTE:**
>
> *Solution 1.3*.
>
> - A *prospective* study compares participants who have an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) with participants who do not. It uses the first meaning, the [control group](#def-control-group).
> - A *retrospective* [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) compares participants who have an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with participants who do not. It uses the second meaning, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) of that design.

## 1.2 Comparing probabilities

### 1.2.1 Risk differences

One way to compare two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is to subtract one from the other. This comparison is the simplest one.

> **NOTE:**
>
> **Definition 1.4 (Risk difference)**
>
> The **[risk difference](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-difference)** of two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2$ is the [difference of](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) their values [\[9\]](#ref-wikipedia_risk_difference):
>
> $${\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \stackrel{\text{def}}{=}\pi_1 - \pi_2
> \tag{1.5}$$

> **NOTE:**
>
> **Example 1.6 (OC users have a slightly larger estimated risk of MI)**
>
> Recall from [Exercise 1.1](#exr-probs) the shorthand ${\pi\mathopen{}\left(OC\right)\mathclose{}}$ and ${\pi\mathopen{}\left(\neg OC\right)\mathclose{}}$ for the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI given OC use and given OC non-use.
>
> In [Example 1.3](#exm-oc-mi), the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [risk difference](#def-RD) between OC users and OC non-users is:
>
> $$\begin{aligned}
> \widehat{\operatorname{RD}}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}
> &= {\operatorname{RD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(invariance of MLEs)}
> \\
> &= {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}} - {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}
> \\ &\quad \text{(definition of risk difference)}
> \\
> &= 0.0026 - 0.0007
> \\ &\quad \text{(substitute the estimates)}
> \\
> &= 0.0019
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.6}$$

> **NOTE:**
>
> **Exercise 1.4 (Interpreting a risk difference)** Write one sentence that interprets the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [risk difference](#def-RD) in [Example 1.6](#exm-RD).

> **NOTE:**
>
> *Solution 1.4* (Two ways to state a risk difference). Either sentence is correct:
>
> - “The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in [risk](#def-risk-epi) of MI between OC users and non-users was 0.0019.”
> - “The difference in risk of MI between OC users and non-users was 0.19 [percentage points](https://en.wikipedia.org/wiki/Percentage_point).”

See the note about working with percentages in the [algebra page of the lab’s math notes](https://morrison-lab.github.io/mds/algebra-basics.html#sec-percent).

### 1.2.2 Risk ratios

> **NOTE:**
>
> **Exercise 1.5 (Naming the ratio of two probabilities)** Let $\pi_1$ and $\pi_2 > 0$ be two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).
>
> Name this function of them:
>
> $${\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} = \frac{\pi_1}{\pi_2}
> \tag{1.7}$$

> **NOTE:**
>
> *Solution 1.5* (The ratio of two probabilities is a risk ratio). The [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) ${\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}}$ is the [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio) of $\pi_1$ compared to $\pi_2$.

> **NOTE:**
>
> **Definition 1.5 (Risk ratio, relative risk ratio, probability ratio)**
>
> The **[risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio)** of two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), $\pi_1$ compared to $\pi_2$, is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of their values [\[10\]](#ref-wikipedia_risk_ratio), where $\pi_2$ is not 0:
>
> $${\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \stackrel{\text{def}}{=}\frac{\pi_1}{\pi_2}
> \tag{1.8}$$
>
> It is also called the **relative risk ratio** or the **probability ratio**. Some texts call it a [rate ratio](../chapters/count-regression.llms.md#def-rate-ratio-patterns), which is a different quantity in [count regression](../chapters/count-regression.llms.md).

> **NOTE:**
>
> **Exercise 1.6 (Estimating a risk ratio)** [Solution 1.1](#sol-compute-probs) [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [risk](#def-risk-epi) of MI as ${\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}} = 0.0026$ for OC users and as ${\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}} = 0.0007$ for non-users.
>
> [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [risk ratio](#def-RR) of MI for OC users compared to non-users.

> **NOTE:**
>
> *Solution 1.6* (The estimated risk of MI is about 3.7 times as high for OC users). The [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [risk ratio](#def-RR) is:
>
> $$\begin{aligned}
> {\hat{\text{ϙ}}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}
> &= {\text{ϙ}\mathopen{}\left({\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}
> && \text{(invariance of MLEs)}
> \\
> &= \frac{{\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}}
> && \text{(definition of risk ratio)}
> \\
> &= \frac{0.0026}{0.0007}
> && \text{(substitute the estimates)}
> \\
> &\approx 3.714
> && \text{(divide)}
> \end{aligned}
> \tag{1.9}$$

> **NOTE:**
>
> **Exercise 1.7 (Interpreting a risk ratio)** Write one sentence that interprets the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [risk ratio](#def-RR) in [Solution 1.6](#sol-exr-RR).

> **NOTE:**
>
> *Solution 1.7* (“Times as high as” and “times higher than” use different numbers). Either sentence is correct:
>
> - “The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of MI among OC users was about 3.71 *times as high as* the estimated probability among OC non-users.”
> - “The estimated probability of MI among OC users was about 2.71 *times higher than* the estimated probability among OC non-users.”
>
> Vittinghoff et al. [\[2, p. 313\]](#ref-vittinghoff2e) interpret a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of 1.65 in both ways: one [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) is “1.65 that of” the other, and it is “65% higher”.

### 1.2.3 Relative risk differences

The second sentence in [Solution 1.7](#sol-interpret-rr) subtracts 1 from the [risk ratio](#def-RR), so it reports a different quantity:

> **NOTE:**
>
> **Definition 1.6 (Relative risk difference)**
>
> The **relative risk difference** of two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), $\pi_1$ compared to $\pi_2$, is their [risk difference](#def-RD) divided by the comparison probability $\pi_2$, which is not 0:
>
> $${\operatorname{RRD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \stackrel{\text{def}}{=}\frac{{\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}}}{\pi_2}
> \tag{1.10}$$

> **NOTE:**
>
> **Theorem 1.1 (Relative risk difference equals risk ratio minus 1)** For [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2 > 0$, the [relative risk difference](#def-RRD) ${\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}$ is the [risk ratio](#def-RR) ${\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}$ minus 1:
>
> $${\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} = {\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} - 1
> \tag{1.11}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{\operatorname{RD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}}{\pi_2}
> \\ &\quad \text{(definition of relative risk difference)}
> \\
> &\stackrel{\text{def}}{=}\frac{\pi_1-\pi_2}{\pi_2}
> \\ &\quad \text{(definition of risk difference)}
> \\
> &= \frac{\pi_1}{\pi_2} - \frac{\pi_2}{\pi_2}
> \\ &\quad \text{(split the fraction)}
> \\
> &= \frac{\pi_1}{\pi_2} - 1
> \\ &\quad \text{(} \pi_2/\pi_2 = 1 \text{)}
> \\
> &\stackrel{\text{def}}{=}{\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} - 1
> \\ &\quad \text{(definition of risk ratio)}
> \end{aligned}
> \tag{1.12}$$

> **NOTE:**
>
> **Example 1.7 (The estimated risk of MI is about 2.7 times higher for OC users)**
>
> In [Example 1.3](#exm-oc-mi), the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [relative risk difference](#def-RRD) of MI for OC users compared to non-users is:
>
> $$\begin{aligned}
> \widehat{\operatorname{RRD}}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}
> &= {\operatorname{RRD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(invariance of MLEs)}
> \\
> &= \frac{{\operatorname{RD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}}
> \\ &\quad \text{(relative risk difference)}
> \\
> &= \frac{0.0019}{0.0007}
> \\ &\quad \text{(substitute the estimates)}
> \\
> &\approx 2.714
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.13}$$
>
> The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) 0.0019 is the [risk difference](#def-RD) that [Example 1.6](#exm-RD) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) 0.0007 is the estimate ${\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}$ from [Solution 1.1](#sol-compute-probs).
>
> [Theorem 1.1](#thm-rrd-vs-rr) gives the same number from the [risk ratio](#def-RR) that [Solution 1.6](#sol-exr-RR) estimates:
>
> $$\begin{aligned}
> \widehat{\operatorname{RRD}}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}
> &= {\hat{\text{ϙ}}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}} - 1
> \\ &\quad \text{(risk ratio minus 1)}
> \\
> &\approx 3.714 - 1
> \\ &\quad \text{(substitute the estimate)}
> \\
> &= 2.714
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.14}$$

### 1.2.4 Changing reference groups in risk comparisons

[Risk differences](#def-RD), [risk ratios](#def-RR), and [relative risk differences](#def-RRD) each compare two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). Their values depend on which of the two we choose as the reference.

> **NOTE:**
>
> **Definition 1.7 (Reference probability, baseline probability)**
>
> In a comparison of one [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), $\pi_1$, with another, $\pi_2$, the **reference probability** is $\pi_2$, the probability that the other one is compared with. It is also called the **baseline probability**.

> **NOTE:**
>
> **Example 1.8 (The risk of MI without OC use is the reference probability)**
>
> Recall from [Exercise 1.1](#exr-probs) that ${\pi\mathopen{}\left(OC\right)\mathclose{}}$ is the [risk](#def-risk-epi) of a myocardial infarction (MI) for women who use oral contraceptives (OC), and that ${\pi\mathopen{}\left(\neg OC\right)\mathclose{}}$ is the risk for women who do not. [Example 1.6](#exm-RD) and [Example 1.7](#exm-RRD) compare ${\pi\mathopen{}\left(OC\right)\mathclose{}}$ with ${\pi\mathopen{}\left(\neg OC\right)\mathclose{}}$. The [reference probability](#def-reference-prob) is ${\pi\mathopen{}\left(\neg OC\right)\mathclose{}}$, which is:
>
> - the term that is subtracted in the [risk difference](#def-RD) ${\operatorname{RD}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}$
> - the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) of the [risk ratio](#def-RR) ${\text{ϙ}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}$
> - the denominator of the [relative risk difference](#def-RRD) ${\operatorname{RRD}\mathopen{}\left({\pi\mathopen{}\left(OC\right)\mathclose{}}, {\pi\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}}$

> **NOTE:**
>
> **Exercise 1.8 (Switching the reference group of a risk difference)** Let $\pi_1$ and $\pi_2$ be two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). A comparison of $\pi_1$ with $\pi_2$ uses $\pi_2$ as the [reference probability](#def-reference-prob). Switching the [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level) swaps the two probabilities.
>
> Express the [risk difference](#def-RD) ${\operatorname{RD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}$ in terms of ${\operatorname{RD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}$.

> **NOTE:**
>
> *Solution 1.8*. For the [risk difference](#def-RD):
>
> $$\begin{aligned}
> {\operatorname{RD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\pi_2 - \pi_1
> && \text{(definition of risk difference)}
> \\ &= -(\pi_1 - \pi_2)
> && \text{(factor out } -1 \text{)}
> \\ &= -{\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}}
> && \text{(definition of risk difference)}
> \end{aligned}
> \tag{1.15}$$

> **NOTE:**
>
> **Theorem 1.2 (Switching the reference group changes the sign of a risk difference)** For [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2$, the [risk difference](#def-RD) with $\pi_1$ as the reference is the negative of the risk difference with $\pi_2$ as the reference:
>
> $${\operatorname{RD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}} = -{\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \tag{1.16}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.8](#exr-change-ref-group), worked in [Solution 1.8](#sol-change-ref-group).

> **NOTE:**
>
> **Example 1.9 (Switching the reference group in a risk difference)**
>
> In [Example 1.6](#exm-RD), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [risk difference](#def-RD) of MI between OC users and non-users was 0.0019, with the non-users as the reference. With the OC users as the reference instead, the estimate is:
>
> $$\begin{aligned}
> {\operatorname{RD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}{\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}} - {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}
> \\ &\quad \text{(definition of risk difference)}
> \\ &= 0.0007 - 0.0026
> \\ &\quad \text{(substitute the estimated risks)}
> \\ &= -0.0019
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.17}$$
>
> The two estimates have opposite signs and the same size, which agrees with [Theorem 1.2](#thm-rd-switch-ref).

> **NOTE:**
>
> **Exercise 1.9 (Switching the reference group of a risk ratio)** Let $\pi_1$ and $\pi_2$ be two nonzero [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). A comparison of $\pi_1$ with $\pi_2$ uses $\pi_2$ as the reference. Switching the [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level) swaps the two probabilities.
>
> Express the [risk ratio](#def-RR) ${\text{ϙ}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}$ in terms of ${\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}$.

> **NOTE:**
>
> *Solution 1.9*. For the [risk ratio](#def-RR):
>
> $$\begin{aligned}
> {\text{ϙ}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{\pi_2}{\pi_1}
> \\ &\quad \text{(definition of risk ratio)}
> \\ &= {\mathopen{}\left(\frac{\pi_1}{\pi_2}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(reciprocal of the inverted fraction)}
> \\ &= {\mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(definition of risk ratio)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Theorem 1.3 (Switching the reference group inverts a risk ratio)** For nonzero [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2$, the [risk ratio](#def-RR) with $\pi_1$ as the reference is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the risk ratio with $\pi_2$ as the reference:
>
> $${\text{ϙ}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}} = {\mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}\right)\mathclose{}}^{-1} \tag{1.19}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.9](#exr-change-ref-group-rr), worked in [Solution 1.9](#sol-change-ref-group-rr).

> **NOTE:**
>
> **Example 1.10 (Switching the reference group in a risk ratio)**
>
> In [Solution 1.6](#sol-exr-RR), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [risk ratio](#def-RR) of MI for OC users compared with non-users was about 3.714. With the OC users as the reference instead, the estimate is:
>
> $$\begin{aligned}
> {\text{ϙ}\mathopen{}\left({\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}}
> && \text{(definition of risk ratio)}
> \\ &= \frac{0.0007}{0.0026}
> && \text{(substitute the estimated risks)}
> \\ &\approx 0.269
> && \text{(divide)}
> \end{aligned}
> \tag{1.20}$$
>
> The [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the first estimate is $1/3.714 \approx 0.269$, which agrees with [Theorem 1.3](#thm-rr-switch-ref).

> **NOTE:**
>
> **Exercise 1.10 (Switching the reference group of a relative risk difference)** Let $\pi_1$ and $\pi_2$ be two nonzero [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). A comparison of $\pi_1$ with $\pi_2$ uses $\pi_2$ as the reference. Switching the [reference group](https://morrison-lab.github.io/sds/data.html#def-reference-level) swaps the two probabilities.
>
> Express the [relative risk difference](#def-RRD) ${\operatorname{RRD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}$ in terms of ${\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}$.

> **NOTE:**
>
> *Solution 1.10*. For the [relative risk difference](#def-RRD), first use [Theorem 1.1](#thm-rrd-vs-rr) to express the [risk ratio](#def-RR) in terms of the relative risk difference:
>
> $$\begin{aligned}
> {\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} + 1
> &= \mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} - 1\right)\mathclose{} + 1
> \\ &\quad \text{(risk ratio minus 1)}
> \\ &= {\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}
> \\ &\quad \text{(} {-1} + 1 = 0 \text{)}
> \end{aligned}
> \tag{1.21}$$
>
> Then apply [Theorem 1.1](#thm-rrd-vs-rr) to the switched pair $(\pi_2, \pi_1)$:
>
> $$\begin{aligned}
> {\operatorname{RRD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}}
> &= {\text{ϙ}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}} - 1
> \\ &\quad \text{(risk ratio minus 1)}
> \\ &= {\mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}\right)\mathclose{}}^{-1} - 1
> \\ &\quad \text{(risk ratio with the reference switched)}
> \\ &= {\mathopen{}\left({\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} + 1\right)\mathclose{}}^{-1} - 1
> \\ &\quad \text{(substitute for the risk ratio)}
> \end{aligned}
> \tag{1.22}$$

> **NOTE:**
>
> **Theorem 1.4 (Switching the reference group inverts one plus the relative risk difference)** For nonzero [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2$, take the [relative risk difference](#def-RRD) with $\pi_2$ as the reference, and add 1. The relative risk difference with $\pi_1$ as the reference is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of that number, minus 1:
>
> $${\operatorname{RRD}\mathopen{}\left(\pi_2,\pi_1\right)\mathclose{}} = {\mathopen{}\left({\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} + 1\right)\mathclose{}}^{-1} - 1 \tag{1.23}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.10](#exr-change-ref-group-rrd), worked in [Solution 1.10](#sol-change-ref-group-rrd).

> **NOTE:**
>
> **Example 1.11 (Switching the reference group in a relative risk difference)**
>
> In [Example 1.7](#exm-RRD), the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [relative risk difference](#def-RRD) of MI for OC users compared with non-users was about 2.714. With the OC users as the reference instead, the estimate is:
>
> $$\begin{aligned}
> {\operatorname{RRD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}\right)\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{\operatorname{RD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}}
> \\ &\quad \text{(definition)}
> \\ &= \frac{-0.0019}{0.0026}
> \\ &\quad \text{(substitute the estimates)}
> \\ &\approx -0.731
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.24}$$
>
> So the estimate of the [risk](#def-risk-epi) for OC non-users is about 73% less than the estimate for OC users. [Theorem 1.4](#thm-rrd-switch-ref) gives the same number from the first estimate:
>
> $$\begin{aligned}
> {\operatorname{RRD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}\right)\mathclose{}}
> &= {\mathopen{}\left({\operatorname{RRD}\mathopen{}\left({\hat{\pi}\mathopen{}\left(OC\right)\mathclose{}}, {\hat{\pi}\mathopen{}\left(\neg OC\right)\mathclose{}}\right)\mathclose{}} + 1\right)\mathclose{}}^{-1} - 1
> \\ &\quad \text{(switched reference)}
> \\ &\approx {\mathopen{}\left(2.714 + 1\right)\mathclose{}}^{-1} - 1
> \\ &\quad \text{(first estimate)}
> \\ &= {\mathopen{}\left(3.714\right)\mathclose{}}^{-1} - 1
> \\ &\quad \text{(add)}
> \\ &\approx 0.269 - 1
> \\ &\quad \text{(reciprocal)}
> \\ &= -0.731
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.25}$$

## 1.3 Odds and odds ratios

### 1.3.1 Odds and probabilities

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Odds and Log(Odds), Clearly Explained!!!*](https://www.youtube.com/watch?v=ARfXDSkQf1Y) explains how [odds](#def-odds) differ from probabilities and why the log of the odds is a useful scale [\[11\]](#ref-starmer-statquest).

In [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), we will make use of a mathematically-convenient transformation of probability, called *odds*:

> **NOTE:**
>
> **Definition 1.8 (Odds)**
>
> The **[odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds)** of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the event [occurs](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs), divided by the probability that it does not occur [\[12\]](#ref-wiktionary_odds):
>
> $$\omega\stackrel{\text{def}}{=}\frac{{\Pr\mathopen{}\left(A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}}
> \tag{1.26}$$
>
> We [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) odds with the Greek letter $\omega$ (“omega”).[^1]

This course is about [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model), which are [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) models. Accordingly, we also define [odds](#def-odds) in terms of conditional probabilities.

> **NOTE:**
>
> **Definition 1.9 (Conditional odds)** The **conditional odds** of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ given a condition $B$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) that $A$ [occurs](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) given $B$, divided by the conditional probability that $A$ does not occur given $B$:
>
> $$\omega(A \mid B) \stackrel{\text{def}}{=}\frac{{{\Pr\mathopen{}\left(A \mid B\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid B\right)\mathclose{}}}}
> \tag{1.27}$$
>
> When the event $A$ is clear from context, we abbreviate $\omega(A \mid B)$ as $\omega(B)$ or $\omega_B$ (“omega bee”).

> **NOTE:**
>
> **Example 1.12 (Computing the odds of a heart attack for OC users)**
>
> In [Exercise 1.1](#exr-probs), we [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for OC users is $\pi(OC) = 0.0026$. If this [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is correct, then the [odds](#def-odds) of an MI, given OC use, are:
>
> $$\begin{aligned}
> \omega(OC)
> &\stackrel{\text{def}}{=}\frac{{{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg MI \mid OC\right)\mathclose{}}}}
> && \text{(definition of conditional odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}}{1 - {{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}}
> && \text{(complement rule)}
> \\
> &= \frac{\pi(OC)}{1 - \pi(OC)}
> && \text{(definition of } \pi(OC) \text{)}
> \\
> &= \frac{0.0026}{1 - 0.0026}
> && \text{(substitute the estimate)}
> \\
> &\approx 0.002607
> && \text{(divide)}
> \end{aligned}
> \tag{1.28}$$

> **NOTE:**
>
> **Exercise 1.11 (Computing the odds of a heart attack for women who do not use OCs)** In [Exercise 1.1](#exr-probs), $\pi(\neg OC)$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for women who do not use OCs.
>
> [Estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [odds](#def-odds) of an MI for these women.

> **NOTE:**
>
> *Solution 1.11*. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for women who do not use OCs is $\pi(\neg OC) = 0.0007$, so their estimated [odds](#def-odds) are:
>
> $$\begin{aligned}
> \omega(\neg OC)
> &= \frac{\pi(\neg OC)}{1 - \pi(\neg OC)}
> && \text{(odds from a probability)}
> \\
> &= \frac{0.0007}{1 - 0.0007}
> && \text{(substitute the estimate)}
> \\
> &\approx 0.0007005
> && \text{(divide)}
> \end{aligned}
> \tag{1.29}$$

> **NOTE:**
>
> **Exercise 1.12** Suppose an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, which is less than 1.
>
> Express the [odds](#def-odds) $\omega$ of $A$ in terms of $\pi$.

> **NOTE:**
>
> *Solution 1.12*. Start from [Definition 1.8](#def-odds), and apply the [complement rule](https://morrison-lab.github.io/pds/probability-basics.html#cor-p-neg) to the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator):
>
> $$\begin{aligned}
> \omega
> &\stackrel{\text{def}}{=}\frac{{\Pr\mathopen{}\left(A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}}
> && \text{(definition of the odds)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A\right)\mathclose{}}}{1 - {\Pr\mathopen{}\left(A\right)\mathclose{}}}
> && \text{(complement rule)}
> \\
> &= \frac{\pi}{1 - \pi}
> && \text{(notation } \pi= {\Pr\mathopen{}\left(A\right)\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.30}$$

> **NOTE:**
>
> **Theorem 1.5 (The odds are the probability divided by 1 minus the probability)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, which is less than 1, then its [odds](#def-odds) $\omega$ are $\pi$ divided by $1 - \pi$:
>
> $$\omega= \frac{\pi}{1-\pi} \tag{1.31}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.12](#exr-prob-to-odds), worked in [Solution 1.12](#sol-prob-to-odds).

> **NOTE:**
>
> **Example 1.13 (Odds of an event with probability 3/4)**
>
> If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 3/4$, then [Theorem 1.5](#thm-prob-to-odds) gives its [odds](#def-odds):
>
> $$\begin{aligned}
> \omega
> &= \frac{\pi}{1 - \pi}
> && \text{(odds as a function of probability)}
> \\
> &= \frac{3/4}{1 - 3/4}
> && \text{(substitute } \pi= 3/4 \text{)}
> \\
> &= \frac{3/4}{1/4}
> && \text{(subtraction)}
> \\
> &= 3
> && \text{(multiply top and bottom by 4)}
> \end{aligned}
> \tag{1.32}$$
>
> The event is 3 times as probable as its [complement](https://morrison-lab.github.io/pds/probability-basics.html#def-complement).

The relationship between a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) and its [odds](#def-odds) in [Equation 1.31](#eq-odds-prob) is a central part of [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression). We give the [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) on the right side its own name and symbol, so that we can refer to it concisely.

> **NOTE:**
>
> **Definition 1.10 (Odds function)**
>
> The **odds function**, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}$, divides a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi< 1$ by 1 minus that probability:
>
> $${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} \stackrel{\text{def}}{=}\frac{\pi}{1-\pi} \tag{1.33}$$

> **NOTE:**
>
> **Corollary 1.1 (The odds are the odds function of the probability)** [Theorem 1.5](#thm-prob-to-odds) implies that if an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi< 1$, then its [odds](#def-odds) $\omega$ are the [odds function](#def-odds-fn) of that probability:
>
> $$\omega= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} \tag{1.34}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \omega
> &= \frac{\pi}{1 - \pi}
> && \text{(odds in terms of probability)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}
> && \text{(definition of the odds function)}
> \end{aligned}
> \tag{1.35}$$

> **NOTE:**
>
> **Example 1.14 (Odds of an event with probability 1/5, using the odds function)**
>
> If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 1/5$, then [Corollary 1.1](#cor-oddsf-to-odds) gives its [odds](#def-odds):
>
> $$\begin{aligned}
> \omega
> &= {\operatorname{odds}\mathopen{}\left\{1/5\right\}\mathclose{}}
> && \text{(odds function of the probability)}
> \\
> &\stackrel{\text{def}}{=}\frac{1/5}{1 - 1/5}
> && \text{(definition of the odds function)}
> \\
> &= \frac{1/5}{4/5}
> && \text{(subtraction)}
> \\
> &= \frac{1}{4}
> && \text{(multiply top and bottom by 5)}
> \end{aligned}
> \tag{1.36}$$

> **NOTE:**
>
> **Exercise 1.13** Graph the [odds function](#def-odds-fn).

> **NOTE:**
>
> *Solution 1.13*. [Figure 1.1](#fig-odds-probs) graphs the [odds function](#def-odds-fn).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > odds <- function(pi) pi / (1 - pi)
> > last_end <- arrow(ends = "last")
> > ggplot() +
> >   geom_function(
> >     fun = odds,
> >     arrow = last_end,
> >     mapping = aes(col = "odds function")
> >   ) +
> >   xlim(0, .99) +
> >   geom_abline(aes(intercept = 0, slope = 1, col = "y=x")) +
> >   labs(x = "Probability", y = "Odds", colour = "") +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![The odds function stays close to the line y = x for small probabilities and then curves away from it. It is 1 at probability 0.5, 3 at 0.75, and 99 at 0.99, where an arrow shows that it keeps rising.](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-6-1.png)](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-6-1.png "Figure 1.1: The odds function {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}, with the line where the odds would equal the probability. The two are close when \pi is small.")
> >
> > Figure 1.1: The [odds function](#def-odds-fn) ${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}$, with the line where the [odds](#def-odds) would equal the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). The two are close when $\pi$ is small.

> **NOTE:**
>
> **Theorem 1.6 (The estimated odds are the number of events divided by the number of non-events)** Let $Y_1, \dots, Y_n$ be [iid](https://morrison-lab.github.io/pds/independence.html#def-iid) [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [random variables](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) with [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$. Suppose that $s$ of the $n$ [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) are [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), with at least one event and at least one non-event.
>
> Then the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the [odds](#def-odds) $\omega= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}$ is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) divided by the number of non-events:
>
> $$\hat{\omega}= \frac{s}{n- s} \tag{1.37}$$

> **NOTE:**
>
> *Proof*. According to the [sample mean theorem for binary samples](https://morrison-lab.github.io/sds/mle-models.html#thm-bernoulli-mle), the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\pi$ is the [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [outcomes](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome). That sample mean is the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event):
>
> $$\hat{\pi}= \frac{s}{n} \tag{1.38}$$
>
> A function of a maximum likelihood estimate is the maximum likelihood estimate of that function of the parameter, by the invariance property [\[1, p. 14\]](#ref-dobson4e). Therefore:
>
> $$\begin{aligned}
> \hat{\omega}
> &= {\operatorname{odds}\mathopen{}\left\{\hat{\pi}\right\}\mathclose{}}
> && \text{(invariance property)}
> \\ &= \frac{\hat{\pi}}{1 - \hat{\pi}}
> && \text{(definition of the odds function)}
> \\ &= \frac{\frac{s}{n}}{1 - \frac{s}{n}}
> && \text{(substitute the estimated probability)}
> \\ &= \frac{\frac{s}{n}}{\frac{n- s}{n}}
> && \text{(common denominator)}
> \\ &= \frac{s}{n- s}
> && \text{(multiply top and bottom by } n\text{)}
> \end{aligned}
> \tag{1.39}$$

> **NOTE:**
>
> **Example 1.15 (Calculating the odds of a heart attack from the counts)**
>
> In [Example 1.12](#exm-odds), we first [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a heart attack among OC users, and then converted that value to [odds](#def-odds) of 0.002607.
>
> [Theorem 1.6](#thm-est-odds) needs only the [counts](https://morrison-lab.github.io/sds/data.html#def-count), without computing the estimated probability first. Of the 5,000 OC users, 13 had a heart attack and 4,987 did not:
>
> $$\begin{aligned}
> \hat{\omega}(OC)
> &= \frac{s}{n- s}
> && \text{(estimated odds from the counts)}
> \\ &= \frac{13}{4987}
> && \text{(substitute the counts)}
> \\ &\approx 0.002607
> && \text{(divide)}
> \end{aligned}
> \tag{1.40}$$
>
> Both calculations give the same estimated odds.

> **NOTE:**
>
> **Theorem 1.7 (The odds are the reciprocal of the reciprocal probability minus 1)** Let $\pi$ be a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. Then its [odds](#def-odds) ${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}$ are found from $\pi$ in three steps: take the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal), subtract 1, and take the reciprocal again:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} &= \frac{1}{{\pi^{-1}}-1}
> \\ &= {\mathopen{}\left({\pi^{-1}}-1\right)\mathclose{}}^{-1}
> \end{aligned}
> \tag{1.41}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.14](#exr-odds2), worked in [Solution 1.14](#sol-odds2).

> **NOTE:**
>
> **Exercise 1.14 (Proving the simplified odds)** Prove [Theorem 1.7](#thm-odds-simplified), which finds the [odds](#def-odds) from the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).

> **NOTE:**
>
> *Solution 1.14*. Let $\pi$ be a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that is neither 0 nor 1. Then $\pi$ has a [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal), ${\pi^{-1}}$. Starting from [Definition 1.10](#def-odds-fn):
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} &\stackrel{\text{def}}{=}\frac{\pi}{1-\pi}
> \\ &\quad \text{(definition of the odds function)}
> \\
> &= \frac{\pi}{1-\pi}\cdot\frac{{\pi^{-1}}}{{\pi^{-1}}}
> \\ &\quad \text{(multiply numerator and denominator by } {\pi^{-1}} \text{)}
> \\
> &= \frac{\pi{\pi^{-1}}}{(1-\pi){\pi^{-1}}}
> \\ &\quad \text{(multiply the fractions)}
> \\
> &= \frac{1}{(1-\pi){\pi^{-1}}}
> \\ &\quad \text{(simplify numerator: } \pi{\pi^{-1}}=1 \text{)}
> \\
> &= \frac{1}{{\pi^{-1}}-\pi{\pi^{-1}}}
> \\ &\quad \text{(distribute } {\pi^{-1}} \text{ in denominator)}
> \\
> &= \frac{1}{{\pi^{-1}}-1}
> \\ &\quad \text{(simplify } \pi{\pi^{-1}}=1 \text{ in denominator)}
> \\
> &= {\mathopen{}\left({\pi^{-1}}-1\right)\mathclose{}}^{-1}
> \\ &\quad \text{(express the reciprocal as a power)}
> \end{aligned}
> \tag{1.42}$$

> **NOTE:**
>
> **Example 1.16 (Computing odds using the simplified expression)**
>
> Suppose that an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 0.25$. Then [Theorem 1.7](#thm-odds-simplified) gives its [odds](#def-odds):
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{0.25\right\}\mathclose{}} &= {\mathopen{}\left({0.25^{-1}} - 1\right)\mathclose{}}^{-1}
> && \text{(simplified odds expression)}
> \\
> &= {\mathopen{}\left(4 - 1\right)\mathclose{}}^{-1}
> && \text{(reciprocal: } {0.25^{-1}} = 4 \text{)}
> \\
> &= {3^{-1}}
> && \text{(subtraction)}
> \\
> &= \frac{1}{3}
> && \text{(reciprocal)}
> \end{aligned}
> \tag{1.43}$$
>
> Putting 0.25 into the [odds function](#def-odds-fn) gives the same number:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{0.25\right\}\mathclose{}} &\stackrel{\text{def}}{=}\frac{0.25}{1 - 0.25}
> && \text{(definition of the odds function)}
> \\
> &= \frac{0.25}{0.75}
> && \text{(subtraction)}
> \\
> &= \frac{1}{3}
> && \text{(divide numerator and denominator by 0.25)}
> \end{aligned}
> \tag{1.44}$$

> **NOTE:**
>
> **Corollary 1.2 (The odds of a non-event are the reciprocal of the event’s probability, minus 1)** Let $A$ be an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) with nonzero [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$. Then [Definition 1.8](#def-odds) and the [complement rule](https://morrison-lab.github.io/pds/probability-basics.html#cor-p-neg) imply that the [odds](#def-odds) of $\neg A$ are the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of $\pi$, minus 1:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{\neg A\right\}\mathclose{}} &= \frac{1-\pi}{\pi}
> \\&= {\pi^{-1}}-1
> \end{aligned}
> \tag{1.45}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{\neg A\right\}\mathclose{}}
> &\stackrel{\text{def}}{=}\frac{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg \neg A\right)\mathclose{}}}
> && \text{(definition of odds, applied to } \neg A\text{)}
> \\ &= \frac{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}}{{\Pr\mathopen{}\left(A\right)\mathclose{}}}
> && \text{(double negation: } \neg \neg A = A\text{)}
> \\ &= \frac{1-\pi}{{\Pr\mathopen{}\left(A\right)\mathclose{}}}
> && \text{(complement rule: } {\Pr\mathopen{}\left(\neg A\right)\mathclose{}} = 1-\pi\text{)}
> \\ &= \frac{1-\pi}{\pi}
> && \text{(} \pi\text{ is the probability of } A\text{)}
> \\ &= \frac{1}{\pi} - \frac{\pi}{\pi}
> && \text{(split the fraction)}
> \\ &= \frac{1}{\pi} - 1
> && \text{(} \pi/\pi= 1 \text{)}
> \\ &= {\pi^{-1}} - 1
> && \text{(express the reciprocal as a power)}
> \end{aligned}
> \tag{1.46}$$

> **NOTE:**
>
> **Example 1.17 (Odds that an event does not happen)**
>
> Suppose that $A$ is an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi= 0.25$. Then [Corollary 1.2](#cor-odds-neg) gives the [odds](#def-odds) of $\neg A$:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{\neg A\right\}\mathclose{}} &= {0.25^{-1}} - 1
> && \text{(odds of a non-event)}
> \\
> &= 4 - 1
> && \text{(reciprocal)}
> \\
> &= 3
> && \text{(subtraction)}
> \end{aligned}
> \tag{1.47}$$
>
> The event is three times as likely not to happen as to happen, since $0.75 / 0.25 = 3$.

#### Odds of rare events

> **NOTE:**
>
> **Exercise 1.15** What [odds](#def-odds) correspond to a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of 0.2?

> **NOTE:**
>
> *Solution 1.15*. The [odds](#def-odds) are the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the event divided by the probability of the non-event:
>
> $$\begin{aligned}
> \omega
> &= \frac{\pi}{1-\pi}
> \\
> &= \frac{0.2}{1 - 0.2}
> \\
> &= \frac{0.2}{0.8}
> \\
> &= 0.25
> \end{aligned}
> \tag{1.48}$$

> **NOTE:**
>
> **Exercise 1.16** By how much do the [odds](#def-odds) from [Exercise 1.15](#exr-odds-of-one-fifth) exceed the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of 0.2?

> **NOTE:**
>
> *Solution 1.16*. The [odds](#def-odds) minus the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is:
>
> $$\begin{aligned}
> \omega- \pi
> &= 0.25 - 0.2
> \\
> &= 0.05
> \end{aligned}
> \tag{1.49}$$

> **NOTE:**
>
> **Exercise 1.17** Let $\omega$ be the [odds](#def-odds) that correspond to a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, which is less than 1.
>
> Express the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $\omega- \pi$ as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of $\pi$.

> **NOTE:**
>
> *Solution 1.17*. Start from [Theorem 1.5](#thm-prob-to-odds), which expresses the [odds](#def-odds) as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $$\begin{aligned}
> \omega- \pi
> &= \frac{\pi}{1-\pi} - \pi
> && \text{(odds from probability)}
> \\
> &= \frac{\pi}{1-\pi} - \frac{\pi\cdot \mathopen{}\left(1-\pi\right)\mathclose{}}{1-\pi} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(common denominator)}
> \\
> &= \frac{\pi}{1-\pi} - \frac{\pi- \pi^2}{1-\pi}
> && \text{(distribute } \pi\text{)}
> \\
> &= \frac{\pi- \mathopen{}\left(\pi- \pi^2\right)\mathclose{}}{1-\pi} % <!-- check-macro-expansions: allow: a difference of two terms, not a deviation -->
> && \text{(subtract the fractions)}
> \\
> &= \frac{\pi- \pi+ \pi^2}{1-\pi}
> && \text{(distribute the minus sign)}
> \\
> &= \frac{0 + \pi^2}{1-\pi}
> && \text{(subtract } \pi\text{ from itself)}
> \\
> &= \frac{\pi^2}{1-\pi}
> && \text{(add 0)}
> \end{aligned}
> \tag{1.50}$$
>
> This [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) is also the odds times the probability:
>
> $$\begin{aligned}
> \frac{\pi^2}{1-\pi}
> &= \frac{\pi}{1-\pi} \cdot \pi
> && \text{(factor out } \pi\text{)}
> \\
> &= \omega\cdot \pi
> && \text{(odds from probability)}
> \end{aligned}
> \tag{1.51}$$

> **NOTE:**
>
> **Theorem 1.8 (The odds minus the probability is the squared probability divided by 1 minus the probability)** Let $\omega$ be the [odds](#def-odds) that correspond to a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, which is less than 1. The odds minus the probability is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the probability divided by 1 minus the probability:
>
> $$\omega- \pi= \frac{\pi^2}{1-\pi}
> \tag{1.52}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.17](#exr-odds-minus-probs), worked in [Solution 1.17](#sol-odds-minus-probs).

> **NOTE:**
>
> **Example 1.18 (The odds of an MI for OC users barely exceed the probability)**
>
> In [Example 1.12](#exm-odds), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for OC users is 0.0026. This code computes the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $\omega- \pi$ directly and from [Theorem 1.8](#thm-odds-minus-probs):
>
> Show R code
>
> ``` downlit
> c(
>   direct = odds_OC - pi_OC,
>   theorem = pi_OC^2 / (1 - pi_OC)
> )
> #>      direct     theorem 
> #> 6.77762e-06 6.77762e-06
> ```

> **NOTE:**
>
> *Remark 1.2* (The odds and the probability of a rare event are nearly equal). When $\pi$ is close to 0, the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) in [Equation 1.52](#eq-odds-minus-prob) is close to 0 and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) is close to 1. The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) $\omega- \pi$ is then close to 0, so the [odds](#def-odds) and the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) are nearly equal ([Figure 1.1](#fig-odds-probs)).

### 1.3.2 The inverse odds function

> **NOTE:**
>
> **Exercise 1.18 (Solving for the probability)** Suppose an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ and [odds](#def-odds) $\omega$, and $\pi$ is less than 1.
>
> Solve for $\pi$ in terms of $\omega$.

> **NOTE:**
>
> *Solution 1.18* (Solving for the probability). Start from [Theorem 1.5](#thm-prob-to-odds), and solve [Equation 1.31](#eq-odds-prob) for $\pi$:
>
> $$\begin{aligned}
> \omega&= \frac{\pi}{1-\pi}
> && \text{(odds as a function of probability)}
> \\
> (1-\pi) \omega&= \pi
> && \text{(multiply both sides by } 1-\pi\text{)}
> \\
> \omega-\pi\omega&= \pi
> && \text{(distribute } \omega\text{)}
> \\
> \omega&= \pi+ \pi\omega
> && \text{(add } \pi\omega\text{ to both sides)}
> \\
> \omega&= (1 + \omega)\pi
> && \text{(factor out } \pi\text{)}
> \\
> \frac{\omega}{1 + \omega} &= \pi
> && \text{(divide both sides by } 1 + \omega\text{)}
> \end{aligned}
> \tag{1.53}$$

> **NOTE:**
>
> **Theorem 1.9 (The probability is the odds divided by 1 plus the odds)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, which is less than 1, and [odds](#def-odds) $\omega$, then its probability is the odds divided by 1 plus the odds:
>
> $$\pi= \frac{\omega}{1+\omega} \tag{1.54}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.18](#exr-odds-to-prob), worked in [Solution 1.18](#sol-odds-to-prob).

> **NOTE:**
>
> **Example 1.19 (Probability of an event with odds of 3/2)**
>
> If the [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) are $\omega= 3/2$, then [Theorem 1.9](#thm-odds-to-prob) gives its [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $$\begin{aligned}
> \pi
> &= \frac{\omega}{1 + \omega}
> && \text{(probability as a function of odds)}
> \\
> &= \frac{3/2}{1 + 3/2}
> && \text{(substitute } \omega= 3/2 \text{)}
> \\
> &= \frac{3/2}{5/2}
> && \text{(addition)}
> \\
> &= \frac{3}{5}
> && \text{(multiply top and bottom by 2)}
> \end{aligned}
> \tag{1.55}$$

> **NOTE:**
>
> **Definition 1.11 (inverse odds function)**
>
> The **inverse-odds function**, denoted ${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}$, divides the [odds](#def-odds) $\omega$ by 1 plus the odds:
>
> $${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} \stackrel{\text{def}}{=}\frac{\omega}{1 + \omega}
> \tag{1.56}$$

> **NOTE:**
>
> **Corollary 1.3 (The probability is the inverse-odds function of the odds)** [Theorem 1.9](#thm-odds-to-prob) implies that if $\omega$ is the [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi< 1$, then that probability is the [inverse-odds function](#def-inv-odds) of the odds:
>
> $$\pi= {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}
> \tag{1.57}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \pi
> &= \frac{\omega}{1 + \omega}
> && \text{(probability in terms of odds)}
> \\
> &\stackrel{\text{def}}{=}{\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}
> && \text{(definition of the inverse-odds function)}
> \end{aligned}
> \tag{1.58}$$

> **NOTE:**
>
> **Corollary 1.4 (Inverse-odds function inverts the odds function)** By [Theorem 1.9](#thm-odds-to-prob), the [inverse-odds function](#def-inv-odds) is the [inverse](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) of the [odds function](#def-odds-fn):
>
> $${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} = {\operatorname{odds}^{-1}\mathopen{}\left\{\omega\right\}\mathclose{}} \tag{1.59}$$

> **NOTE:**
>
> *Proof*. We apply the two [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) in both orders and show that each order returns the value that went in.
>
> For $\pi\in [0, 1)$, let $\omega= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}$. Using [Corollary 1.1](#cor-oddsf-to-odds) and [Theorem 1.9](#thm-odds-to-prob):
>
> $$\begin{aligned}
> {\operatorname{invodds}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}
> &= {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}
> \\ &\quad \text{(substitute } \omega= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} \text{)}
> \\
> &= \frac
> {\omega}
> {1 + \omega}
> \\ &\quad \text{(definition of the inverse-odds function)}
> \\
> &= \pi
> \\ &\quad \text{(probability as a function of odds)}
> \end{aligned}
> \tag{1.60}$$
>
> For $\omega\geq 0$:
>
> $$\begin{aligned}
> {\operatorname{odds}\mathopen{}\left\{{\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}\right\}\mathclose{}}
> &= \frac{{\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}}{1 - {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}}
> \\ &\quad \text{(definition of the odds function)}
> \\
> &= \frac{\frac{\omega}{1 + \omega}}{1 - \frac{\omega}{1 + \omega}}
> \\ &\quad \text{(definition of the inverse-odds function)}
> \\
> &= \frac{\frac{\omega}{1 + \omega}}{\frac{1 + \omega}{1 + \omega} - \frac{\omega}{1 + \omega}}
> \\ &\quad \text{(write 1 over the common denominator)}
> \\
> &= \frac{\frac{\omega}{1 + \omega}}{\frac{(1 + \omega) - \omega}{1 + \omega}}
> \\ &\quad \text{(subtract the fractions)}
> \\
> &= \frac{\frac{\omega}{1 + \omega}}{\frac{1}{1 + \omega}}
> \\ &\quad \text{(} \omega- \omega= 0 \text{)}
> \\
> &= \frac{\omega}{1 + \omega} \cdot (1 + \omega)
> \\ &\quad \text{(divide by a fraction)}
> \\
> &= \frac{\omega\cdot (1 + \omega)}{1 + \omega}
> \\ &\quad \text{(multiply the numerators)}
> \\
> &= \omega
> \\ &\quad \text{(divide top and bottom by } 1 + \omega\text{)}
> \end{aligned}
> \tag{1.61}$$

The [inverse-odds function](#def-inv-odds) converts [odds](#def-odds) into their corresponding probabilities ([Figure 1.2](#fig-inv-odds)). Its [domain](https://morrison-lab.github.io/mcs/chapters/functions.html#def-domain) is $\omega\in [0,\infty)$ and its [range](https://morrison-lab.github.io/mcs/chapters/functions.html#def-range) is $\pi\in [0, 1)$.

I haven’t seen anyone give the inverse-odds function a concise name; maybe $\operatorname{prob}()$ or $\operatorname{prob}()$ or $\operatorname{risk}()$?

> **NOTE:**
>
> Show R code
>
> ``` downlit
> odds_inv <- function(omega) (1 + omega^-1)^-1
> library(ggplot2)
> ggplot() +
>   geom_function(fun = odds_inv, aes(col = "inverse-odds")) +
>   xlab("Odds") +
>   ylab("Probability") +
>   xlim(0, 5) +
>   ylim(0, 1) +
>   geom_abline(aes(intercept = 0, slope = 1, col = "x=y"))
> ```
>
> [![The inverse-odds function for odds from 0 to 5, with the line y = x for comparison. The curve starts at 0, passes through 0.5 at odds of 1, and flattens out below 1. It lies under the line y = x everywhere after 0.](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-7-1.png)](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-7-1.png "Figure 1.2: The inverse odds function, {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}")
>
> Figure 1.2: The inverse odds function, ${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}$

> **NOTE:**
>
> **Exercise 1.19 (Probability of an event with odds of 1)** What [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) corresponds to an [odds](#def-odds) of $\omega= 1$?

> **NOTE:**
>
> *Solution 1.19* (Probability of an event with odds of 1). Apply the [inverse-odds function](#def-inv-odds) to $\omega= 1$:
>
> $$\begin{aligned}
> \pi
> &= {\operatorname{invodds}\mathopen{}\left\{1\right\}\mathclose{}}
> && \text{(probability is the inverse odds of } \omega\text{)}
> \\
> &= \frac{1}{1+1}
> && \text{(substitute } \omega= 1 \text{)}
> \\
> &= \frac{1}{2}
> && \text{(addition)}
> \\
> &= 0.5
> && \text{(division)}
> \end{aligned}
> \tag{1.62}$$

> **NOTE:**
>
> **Exercise 1.20 (Gap between an odds of 1 and its probability)** Consider the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) of [Exercise 1.19](#exr-odds-probs), whose [odds](#def-odds) are $\omega= 1$.
>
> Find $\omega- \pi$, where $\pi$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the event.

> **NOTE:**
>
> *Solution 1.20* (Gap between an odds of 1 and its probability). [Solution 1.19](#sol-odds-probs) gives $\pi= 0.5$ for $\omega= 1$.
>
> $$\begin{aligned}
> \omega- \pi
> &= 1 - 0.5
> && \text{(substitute } \omega= 1 \text{ and } \pi= 0.5 \text{)}
> \\
> &= 0.5
> && \text{(subtraction)}
> \end{aligned}
> \tag{1.63}$$

> **NOTE:**
>
> **Lemma 1.1 (The inverse odds are the reciprocal of 1 plus the reciprocal odds)** Let $\omega$ be positive [odds](#def-odds). Then the [inverse-odds function](#def-inv-odds) ${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}$ is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of 1 plus ${\omega^{-1}}$:
>
> $$\begin{aligned}
> {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}}
> &= \frac{1}{1+{\omega^{-1}}}
> \\
> &= {\mathopen{}\left(1+{\omega^{-1}}\right)\mathclose{}}^{-1}
> \end{aligned}
> \tag{1.64}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.21](#exr-inv-odds2), worked in [Solution 1.21](#sol-inv-odds2).

> **NOTE:**
>
> **Exercise 1.21** Prove that [Equation 1.64](#eq-inv-odds-reduced) is equivalent to [Definition 1.11](#def-inv-odds).

> **NOTE:**
>
> *Solution 1.21*. Let $\omega> 0$, so that $\omega$ has a [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal), ${\omega^{-1}}$. Starting from [Definition 1.11](#def-inv-odds):
>
> $$\begin{aligned}
> {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} &\stackrel{\text{def}}{=}\frac{\omega}{1 + \omega}
> \\ &\quad \text{(definition of the inverse-odds function)}
> \\
> &= \frac{\omega}{1 + \omega} \cdot \frac{{\omega^{-1}}}{{\omega^{-1}}}
> \\ &\quad \text{(multiply numerator and denominator by } {\omega^{-1}} \text{)}
> \\
> &= \frac{\omega{\omega^{-1}}}{(1 + \omega) {\omega^{-1}}}
> \\ &\quad \text{(multiply the fractions)}
> \\
> &= \frac{1}{(1 + \omega) {\omega^{-1}}}
> \\ &\quad \text{(simplify the numerator: } \omega{\omega^{-1}} = 1 \text{)}
> \\
> &= \frac{1}{{\omega^{-1}} + \omega{\omega^{-1}}}
> \\ &\quad \text{(distribute } {\omega^{-1}} \text{ in the denominator)}
> \\
> &= \frac{1}{{\omega^{-1}} + 1}
> \\ &\quad \text{(simplify the denominator: } \omega{\omega^{-1}} = 1 \text{)}
> \\
> &= \frac{1}{1 + {\omega^{-1}}}
> \\ &\quad \text{(reorder the sum)}
> \\
> &= {\mathopen{}\left(1 + {\omega^{-1}}\right)\mathclose{}}^{-1}
> \\ &\quad \text{(express the reciprocal as a power)}
> \end{aligned}
> \tag{1.65}$$

> **NOTE:**
>
> **Example 1.20 (Computing a probability using the simplified expression)**
>
> If the [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) are $\omega= 3/2$, then by [Lemma 1.1](#lem-invodds-simplified):
>
> $$\begin{aligned}
> {\operatorname{invodds}\mathopen{}\left\{3/2\right\}\mathclose{}} &= \frac{1}{1 + {(3/2)^{-1}}}
> && \text{(simplified inverse-odds expression)}
> \\
> &= \frac{1}{1 + 2/3}
> && \text{(reciprocal)}
> \\
> &= \frac{1}{5/3}
> && \text{(addition)}
> \\
> &= \frac{3}{5}
> && \text{(reciprocal)}
> \end{aligned}
> \tag{1.66}$$

> **NOTE:**
>
> **Lemma 1.2 (The probability of a non-event is one over one plus the odds)** If $\omega$ is the [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi< 1$, then the probability that the event does not [occur](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of one plus the odds:
>
> $$1 - \pi= \frac{1}{1+\omega}
> \tag{1.67}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> 1 - \pi
> &= 1 - \frac{\omega}{1 + \omega}
> && \text{(probability in terms of odds)}
> \\
> &= \frac{{{\color{red}{1+\omega}}}}{1 + \omega} - \frac{{{\color{teal}{\omega}}}}{1 + \omega}
> && \text{(common denominator)}
> \\
> &= \frac{{{\color{red}{(1+\omega)}}} - {{\color{teal}{\omega}}}}{1 + \omega}
> && \text{(subtract the fractions)}
> \\
> &= \frac{1}{1 + \omega}
> && \text{(} \omega- \omega= 0 \text{)}
> \end{aligned}
> \tag{1.68}$$
>
> The first step uses [Theorem 1.9](#thm-odds-to-prob).

> **NOTE:**
>
> **Corollary 1.5 (One plus odds in terms of non-event probability)** If an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi\in [0, 1)$ and [odds](#def-odds) $\omega$, then by [Lemma 1.2](#lem-one-minus-odds-inv), one plus the odds is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the probability of no event:
>
> $$1+\omega= \frac{1}{1-\pi} \tag{1.69}$$

> **NOTE:**
>
> *Proof*. By [Lemma 1.2](#lem-one-minus-odds-inv):
>
> $$\begin{aligned}
> \frac{1}{1 - \pi} &= \frac{1}{\frac{1}{1 + \omega}}
> && \text{(one minus inverse-odds)}
> \\
> &= 1 + \omega
> && \text{(reciprocal of a reciprocal)}
> \end{aligned}
> \tag{1.70}$$

> **NOTE:**
>
> **Example 1.21 (One plus the odds, when** $\pi= 3/5$)
>
> If $\pi= 3/5$, then the [odds](#def-odds) are $\omega= 3/2$ ([Example 1.19](#exm-odds-to-prob)), so $1 + \omega= 5/2$. [Corollary 1.5](#cor-inverse-odds-nonevent) gives the same value from the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $$\begin{aligned}
> \frac{1}{1 - \pi} &= \frac{1}{1 - 3/5}
> && \text{(substitute } \pi= 3/5 \text{)}
> \\
> &= \frac{1}{2/5}
> && \text{(subtraction)}
> \\
> &= \frac{5}{2}
> && \text{(reciprocal)}
> \end{aligned}
> \tag{1.71}$$

### 1.3.3 Odds ratios

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Odds Ratios and Log(Odds Ratios), Clearly Explained!!!*](https://www.youtube.com/watch?v=8nm0G-1uJzA) explains [odds ratios](#def-OR) and log odds ratios and how to test whether an odds ratio differs from 1 [\[11\]](#ref-starmer-statquest).

Now that we have defined [odds](#def-odds), we can introduce another way of comparing event probabilities: [odds ratios](#def-OR).

> **NOTE:**
>
> **Definition 1.12 (Odds ratio)**
>
> The **[odds ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-odds-ratio)** for two [conditional odds](#def-c-odds), $\omega_1$ and $\omega_2$, is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of those [odds](#def-odds) [\[13\]](#ref-wikipedia_odds_ratio):
>
> $$\text{ϙ}(\omega_1, \omega_2) \stackrel{\text{def}}{=}\frac{\omega_1}{\omega_2}$$

Two [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) have the same [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) exactly when they have the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of that event. The reason is that no two probabilities share the same odds.

> **NOTE:**
>
> **Corollary 1.6 (Odds are equal exactly when probabilities are equal)** Let $\pi_1$ and $\pi_2$ be two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) less than 1, and let $\omega_1$ and $\omega_2$ be the corresponding [odds](#def-odds). The odds are equal [if and only if](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) the probabilities are equal:
>
> $$\mathopen{}\left(\omega_1 = \omega_2\right)\mathclose{} \iff \mathopen{}\left(\pi_1 = \pi_2\right)\mathclose{}
> \tag{1.72}$$

> **NOTE:**
>
> *Proof*. Suppose first that $\pi_1 = \pi_2$. [Theorem 1.5](#thm-prob-to-odds) gives the [odds](#def-odds) as a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability):
>
> $$\begin{aligned}
> \omega_1
> &= \frac{\pi_1}{1 - \pi_1}
> && \text{(odds as a function of probability)}
> \\
> &= \frac{\pi_2}{1 - \pi_2}
> && \text{(substitute } \pi_1 = \pi_2 \text{)}
> \\
> &= \omega_2
> && \text{(odds as a function of probability)}
> \end{aligned}
> \tag{1.73}$$
>
> Now suppose that $\omega_1 = \omega_2$. [Theorem 1.9](#thm-odds-to-prob) gives the probability as a function of the odds:
>
> $$\begin{aligned}
> \pi_1
> &= \frac{\omega_1}{1 + \omega_1}
> && \text{(probability as a function of odds)}
> \\
> &= \frac{\omega_2}{1 + \omega_2}
> && \text{(substitute } \omega_1 = \omega_2 \text{)}
> \\
> &= \pi_2
> && \text{(probability as a function of odds)}
> \end{aligned}
> \tag{1.74}$$

> **NOTE:**
>
> **Example 1.22 (Comparing odds in the OC-MI study)**
>
> In [Example 1.3](#exm-oc-mi), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI is 0.0026 for OC users and 0.0007 for OC non-users. These probabilities differ, so [Corollary 1.6](#cor-equal-odds) says that the two [odds](#def-odds) differ too. The odds are 0.002607 and 0.0007005. The [odds ratio](#def-OR) is therefore not 1.

An *[odds ratio](#def-OR)* is a *ratio of [odds](#def-odds)*. An odds is a ratio of probabilities, so odds ratios are ratios of ratios:

> **NOTE:**
>
> **Theorem 1.10 (An odds ratio is a ratio of ratios of probabilities)** Let $\omega_1$ and $\omega_2$ be the [odds](#def-odds) of two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) with [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1$ and $\pi_2$, neither of which is 0 or 1. Then the [odds ratio](#def-OR) is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two ratios, each a probability divided by one minus that probability:
>
> $$\text{ϙ}(\omega_1, \omega_2)
> = \frac{\mathopen{}\left(\frac{\pi_1}{1-\pi_1}\right)\mathclose{}}{\mathopen{}\left(\frac{\pi_2}{1-\pi_2}\right)\mathclose{}}
> \tag{1.75}$$

> **NOTE:**
>
> *Proof*. This proof uses [Definition 1.12](#def-OR) and [Theorem 1.5](#thm-prob-to-odds):
>
> $$\begin{aligned}
> \text{ϙ}(\omega_1, \omega_2)
> &\stackrel{\text{def}}{=}\frac{\omega_1}{\omega_2}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{\mathopen{}\left(\frac{\pi_1}{1-\pi_1}\right)\mathclose{}}{\mathopen{}\left(\frac{\pi_2}{1-\pi_2}\right)\mathclose{}}
> && \text{(each odds from its probability)}
> \end{aligned}
> \tag{1.76}$$

> **NOTE:**
>
> **Example 1.23 (The OC-MI odds ratio as a ratio of ratios)**
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) MI [risks](#def-risk-epi) from [Solution 1.1](#sol-compute-probs) are $\hat{\pi}(OC) = 13/5000$ and $\hat{\pi}(\neg OC) = 7/10000$. [Theorem 1.10](#thm-or-ratio-ratio) expresses the [odds ratio](#def-OR) as a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [odds](#def-odds), each of which is itself a ratio of [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).
>
> $$\begin{aligned}
> \text{ϙ}(\hat{\omega}(OC), \hat{\omega}(\neg OC))
> &\stackrel{\text{def}}{=}\frac{\hat{\omega}(OC)}{\hat{\omega}(\neg OC)}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{\mathopen{}\left(\frac{\hat{\pi}(OC)}{1-\hat{\pi}(OC)}\right)\mathclose{}}{\mathopen{}\left(\frac{\hat{\pi}(\neg OC)}{1-\hat{\pi}(\neg OC)}\right)\mathclose{}}
> && \text{(each odds from its probability)}
> \\
> &= \frac{\mathopen{}\left(\frac{13/5000}{1 - 13/5000}\right)\mathclose{}}{\mathopen{}\left(\frac{7/10000}{1 - 7/10000}\right)\mathclose{}}
> && \text{(substitute the estimated risks)}
> \\
> &\approx \frac{0.002607}{7.005\times 10^{-4}}
> && \text{(compute each odds)}
> \\
> &\approx 3.72
> && \text{(divide)}
> \end{aligned}
> \tag{1.77}$$

> **NOTE:**
>
> **Example 1.24 (Calculating odds ratios)**
>
> In [Example 1.3](#exm-oc-mi), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI are 0.0026 for OC users and 0.0007 for OC non-users. The [odds ratio](#def-OR) for OC users versus OC non-users is:
>
> $$\begin{aligned}
> \text{ϙ}(\omega(OC), \omega(\neg OC))
> &= \frac{\omega(OC)}{\omega(\neg OC)}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{0.0026 / \mathopen{}\left(1 - 0.0026\right)\mathclose{}}{0.0007 / \mathopen{}\left(1 - 0.0007\right)\mathclose{}}
> && \text{(odds from probability)}
> \\
> &\approx \frac{0.002607}{0.0007005}
> && \text{(compute each odds)}
> \\
> &\approx 3.721
> && \text{(divide)}
> \end{aligned}
> \tag{1.78}$$

#### A shortcut for calculating odds ratio estimates

The general form of a two-by-two table is shown in [Table 1.2](#tbl-2x2-generic).

> **NOTE:**
>
> |             | Event | Non-Event | Total   |
> |-------------|-------|-----------|---------|
> | Exposed     | a     | b         | a+b     |
> | Non-exposed | c     | d         | c+d     |
> | Total       | a+c   | b+d       | a+b+c+d |
>
> Table 1.2: [Counts](https://morrison-lab.github.io/sds/data.html#def-count) in a generic two-by-two table.

For the exposed group, this table gives three values:

- The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) is ${\hat{\pi}\mathopen{}\left(Event \mid Exposed\right)\mathclose{}} = a/(a+b)$.

- The estimated probability of no event is ${\hat{\pi}\mathopen{}\left(\neg Event \mid Exposed\right)\mathclose{}} = b/(a+b)$.

- The estimated [odds](#def-odds) are $\hat{\omega}(Event \mid Exposed) = a/b$, because [Theorem 1.6](#thm-est-odds) says to divide the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) by the number of non-events.

> **NOTE:**
>
> **Exercise 1.22 (Odds in the non-exposed group)** [Table 1.2](#tbl-2x2-generic) gives the [counts](https://morrison-lab.github.io/sds/data.html#def-count) of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) and non-events for exposed and non-exposed people.
>
> Show that the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](#def-odds) in the non-exposed group are $\hat{\omega}(Event \mid\neg Exposed) = c/d$.

> **NOTE:**
>
> *Solution 1.22* (Odds in the non-exposed group). The non-exposed group has $c + d$ people, and $c$ of them have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event). So:
>
> $$\begin{aligned}
> \hat{\omega}(Event \mid\neg Exposed)
> &= \frac{{\hat{\pi}\mathopen{}\left(Event \mid\neg Exposed\right)\mathclose{}}}{{\hat{\pi}\mathopen{}\left(\neg Event \mid\neg Exposed\right)\mathclose{}}}
> \\ &\quad \text{(definition of the odds)}
> \\
> &= \frac{c/(c+d)}{d/(c+d)}
> \\ &\quad \text{(sample proportions)}
> \\
> &= \frac{c}{d}
> \\ &\quad \text{(multiply top and bottom by $c+d$)}
> \end{aligned}
> \tag{1.79}$$

> **NOTE:**
>
> **Theorem 1.11 (The estimated odds ratio in a two-by-two table is** $ad/(bc)$) Suppose that the four [counts](https://morrison-lab.github.io/sds/data.html#def-count) $a$, $b$, $c$, and $d$ in [Table 1.2](#tbl-2x2-generic) are all positive. Then the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](#def-OR) of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), comparing exposed with non-exposed people, is the exposed events times the non-exposed non-events, divided by the exposed non-events times the non-exposed events:
>
> $$\hat{\text{ϙ}}_{\omega}(Event \mid Exposed) = \frac{a \cdot d}{b \cdot c}
> \tag{1.80}$$

> **NOTE:**
>
> *Proof*. Start from [Definition 1.12](#def-OR):
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(Event \mid Exposed)
> &= \frac{\hat{\omega}(Event \mid Exposed)}{\hat{\omega}(Event \mid\neg Exposed)}
> \\ &\quad \text{(definition of the odds ratio)}
> \\
> &= \frac{a/b}{c/d}
> \\ &\quad \text{(events divided by non-events)}
> \\
> &= \frac{a}{b} \cdot\frac{d}{c}
> \\ &\quad \text{(multiply by the reciprocal)}
> \\
> &= \frac{a \cdot d}{b \cdot c}
> \\ &\quad \text{(multiply the fractions)}
> \end{aligned}
> \tag{1.81}$$
>
> The second step applies [Theorem 1.6](#thm-est-odds) to each group.

> **NOTE:**
>
> **Example 1.25 (The odds ratio of a heart attack from the four counts)**
>
> In [Table 1.1](#tbl-oc-mi), the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is oral contraceptive (OC) use, and the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) is a heart attack (MI). The four [counts](https://morrison-lab.github.io/sds/data.html#def-count) are $a = 13$, $b = 4987$, $c = 7$, and $d = 9993$. According to [Theorem 1.11](#thm-2x2-or), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](#def-OR) is:
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(MI \mid OC)
> &= \frac{a \cdot d}{b \cdot c}
> && \text{(two-by-two table shortcut)}
> \\
> &= \frac{13 \cdot 9993}{4987 \cdot 7}
> && \text{(substitute the counts)}
> \\
> &\approx 3.721
> && \text{(arithmetic)}
> \end{aligned}
> \tag{1.82}$$
>
> [Example 1.24](#exm-OR) found the same odds ratio from the estimated [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).

#### Properties of odds ratios

[Odds ratios](#def-OR) have a special property: we can swap a covariate with the outcome, and the odds ratio remains the same.

> **NOTE:**
>
> **Theorem 1.12 (Swapping the outcome and the condition does not change an odds ratio)** Let $A$ and $B$ be two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) whose four combinations ($A$ or not, with $B$ or not) all have positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). Then the [odds ratio](#def-OR) of $A$ comparing $B$ with not $B$ equals the odds ratio of $B$ comparing $A$ with not $A$:
>
> $$\text{ϙ}_{\omega}(A \mid B) = \text{ϙ}_{\omega}(B \mid A) \tag{1.83}$$

> **NOTE:**
>
> *Proof*. Start from [Definition 1.9](#def-c-odds) for the [odds](#def-odds) of $A$ given $B$:
>
> $$\begin{aligned}
> \omega(A \mid B)
> &= \frac{{{\Pr\mathopen{}\left(A \mid B\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid B\right)\mathclose{}}}}
> && \text{(definition of conditional odds)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}} / {\Pr\mathopen{}\left(B\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}} / {\Pr\mathopen{}\left(B\right)\mathclose{}}}
> && \text{(definition of conditional probability)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}}
> && \text{(multiply top and bottom by } {\Pr\mathopen{}\left(B\right)\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.84}$$
>
> The odds of $A$ given $\neg B$ are:
>
> $$\begin{aligned}
> \omega(A \mid\neg B)
> &= \frac{{{\Pr\mathopen{}\left(A \mid\neg B\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid\neg B\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional odds)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg B\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg B\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}
> \\ &\quad \text{(multiply top and bottom by } {\Pr\mathopen{}\left(\neg B\right)\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.85}$$
>
> The [odds ratio](#def-OR) of $A$ is therefore:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(A \mid B)
> &= \frac{\omega(A \mid B)}{\omega(A \mid\neg B)}
> \\ &\quad \text{(definition of odds ratio)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}}{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}
> \\ &\quad \text{(substitute both odds)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}}}
> \\ &\quad \text{(multiply by the reciprocal)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}{{{\color{red}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}}}} \cdot{{\color{teal}{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}}}}}}
> \\ &\quad \text{(multiply the fractions)}
> \end{aligned}
> \tag{1.86}$$
>
> [Equation 1.86](#eq-or-swap-a) holds for any two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) whose four combinations all have positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), so it also holds with $A$ and $B$ exchanged:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(B \mid A)
> &= \frac{{\Pr\mathopen{}\left(B, A\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(\neg B, \neg A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg B, A\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(B, \neg A\right)\mathclose{}}}
> \\ &\quad \text{(exchange } A \text{ and } B \text{)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}{{{\color{teal}{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}}}}} \cdot{{\color{red}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}}}}}
> \\ &\quad \text{(the order of two events does not matter)}
> \\
> &= \frac{{\Pr\mathopen{}\left(A, B\right)\mathclose{}} \cdot{\Pr\mathopen{}\left(\neg A, \neg B\right)\mathclose{}}}{{{\color{red}{{\Pr\mathopen{}\left(\neg A, B\right)\mathclose{}}}}} \cdot{{\color{teal}{{\Pr\mathopen{}\left(A, \neg B\right)\mathclose{}}}}}}
> \\ &\quad \text{(reorder the factors)}
> \\
> &= \text{ϙ}_{\omega}(A \mid B)
> \\ &\quad \text{(odds ratio of } A \text{)}
> \end{aligned}
> \tag{1.87}$$

> **NOTE:**
>
> **Example 1.26 (Reversibility of the OC-MI odds ratio)**
>
> [Theorem 1.12](#thm-or-swap) says that $\text{ϙ}_{\omega}(MI \mid OC) = \text{ϙ}_{\omega}(OC \mid MI)$: we can swap the roles of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) (MI) and the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) (OC use) without changing the [odds ratio](#def-OR). The [counts](https://morrison-lab.github.io/sds/data.html#def-count) from [Example 1.3](#exm-oc-mi) confirm this equality.
>
> The first [odds ratio](#def-OR) compares the [odds](#def-odds) of MI between OC users and non-users. Using [Definition 1.12](#def-OR) and [Theorem 1.6](#thm-est-odds), its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is:
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(MI \mid OC)
> &\stackrel{\text{def}}{=}\frac{\hat{\omega}(MI \mid OC)}{\hat{\omega}(MI \mid\neg OC)}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{13/4987}{7/9993}
> && \text{(events divided by non-events)}
> \\
> &\approx \frac{0.002607}{7.005\times 10^{-4}}
> && \text{(divide within each OC-use group)}
> \\
> &\approx 3.72
> && \text{(divide)}
> \end{aligned}
> \tag{1.88}$$
>
> The second odds ratio compares the odds of OC use between MI [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) and non-cases. Its estimate is:
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(OC \mid MI)
> &\stackrel{\text{def}}{=}\frac{\hat{\omega}(OC \mid MI)}{\hat{\omega}(OC \mid\neg MI)}
> && \text{(definition of the odds ratio)}
> \\
> &= \frac{13/7}{4987/9993}
> && \text{(events divided by non-events)}
> \\
> &\approx \frac{1.857}{0.499}
> && \text{(divide within each MI group)}
> \\
> &\approx 3.72
> && \text{(divide)}
> \end{aligned}
> \tag{1.89}$$
>
> Both are equal to $\frac{13 \cdot 9993}{7 \cdot 4987}$, or about 3.72.

> **NOTE:**
>
> **Exercise 1.23 (Reversibility in a two-by-two table)** [Table 1.2](#tbl-2x2-generic) gives the [counts](https://morrison-lab.github.io/sds/data.html#def-count) of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) and non-events for exposed and unexposed people.
>
> Show that $\hat{\text{ϙ}}_{\omega}(Event \mid Exposed) = \hat{\text{ϙ}}_{\omega}(Exposed \mid Event)$.

Conditional odds ratios have the same reversibility property:

> **NOTE:**
>
> **Theorem 1.13 (Swapping the outcome and the condition does not change a conditional odds ratio)** Let $A$, $B$, and $C$ be three [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event). Suppose that $C$ has positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). Suppose also that, given $C$, the four combinations of the first two ($A$ or not, with $B$ or not) all have positive [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob). Then, given $C$, the [odds ratio](#def-OR) of $A$ comparing $B$ with not $B$ equals the odds ratio of $B$ comparing $A$ with not $A$:
>
> $$\text{ϙ}_{\omega}(A \mid B,C) = \text{ϙ}_{\omega}(B \mid A,C) \tag{1.90}$$

> **NOTE:**
>
> *Proof*. The [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) given $C$ obey the same rules as unconditional probabilities, so this proof follows the steps in the proof of [Theorem 1.12](#thm-or-swap), with $C$ added to the condition of every probability.
>
> Start from [Definition 1.9](#def-c-odds) for the [odds](#def-odds) of $A$ given $B$ and $C$:
>
> $$\begin{aligned}
> \omega(A \mid B, C)
> &= \frac{{{\Pr\mathopen{}\left(A \mid B, C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid B, C\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(multiply top and bottom by } {{\Pr\mathopen{}\left(B \mid C\right)\mathclose{}}} \text{)}
> \end{aligned}
> \tag{1.91}$$
>
> The odds of $A$ given $\neg B$ and $C$ are:
>
> $$\begin{aligned}
> \omega(A \mid\neg B, C)
> &= \frac{{{\Pr\mathopen{}\left(A \mid\neg B, C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid\neg B, C\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(multiply top and bottom by } {{\Pr\mathopen{}\left(\neg B \mid C\right)\mathclose{}}} \text{)}
> \end{aligned}
> \tag{1.92}$$
>
> The [odds ratio](#def-OR) of $A$ is therefore:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(A \mid B, C)
> &= \frac{\omega(A \mid B, C)}{\omega(A \mid\neg B, C)}
> \\ &\quad \text{(definition of odds ratio)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(substitute both odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}} \cdot\frac{{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(multiply by the reciprocal)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}{{{\color{red}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}}}} \cdot{{\color{teal}{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}}}}}}
> \\ &\quad \text{(multiply the fractions)}
> \end{aligned}
> \tag{1.93}$$
>
> [Equation 1.93](#eq-conditional-or-swap-a) holds for any two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) whose four combinations all have positive probability given $C$, so it also holds with $A$ and $B$ exchanged:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(B \mid A, C)
> &= \frac{{{\Pr\mathopen{}\left(B, A \mid C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(\neg B, \neg A \mid C\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg B, A \mid C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(B, \neg A \mid C\right)\mathclose{}}}}
> \\ &\quad \text{(exchange } A \text{ and } B \text{)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}{{{\color{teal}{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}}}}} \cdot{{\color{red}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}}}}}
> \\ &\quad \text{(the order of two events does not matter)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(A, B \mid C\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(\neg A, \neg B \mid C\right)\mathclose{}}}}{{{\color{red}{{{\Pr\mathopen{}\left(\neg A, B \mid C\right)\mathclose{}}}}}} \cdot{{\color{teal}{{{\Pr\mathopen{}\left(A, \neg B \mid C\right)\mathclose{}}}}}}}
> \\ &\quad \text{(reorder the factors)}
> \\
> &= \text{ϙ}_{\omega}(A \mid B, C)
> \\ &\quad \text{(odds ratio of } A \text{)}
> \end{aligned}
> \tag{1.94}$$

> **NOTE:**
>
> **Example 1.27 (Reversibility within age groups in the WCGS data)**
>
> Western Collaborative Group Study (`wcgs`) participants [\[14\]](#ref-rosenman1975coronary) were followed in a prospective cohort study of coronary heart disease (CHD) in 3,154 men aged 39–59. The study classified each participant’s behavior pattern as Type A (urgent, competitive) or Type B (relaxed). Let $A$ be CHD by 1969, let $B$ be the Type A pattern, and let $C$ be membership in one age group.
>
> [Table 1.3](#tbl-conditional-or-swap) gives, for each age group, the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](#def-OR) of CHD, $\hat{\text{ϙ}}_{\omega}(A \mid B,C)$, and the estimated odds ratio of the Type A pattern, $\hat{\text{ϙ}}_{\omega}(B \mid A,C)$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_file <- here::here("Data", "wcgs.rda")
> > load(wcgs_file)
> > # count CHD cases and non-cases by age group and behavior pattern
> > or_by_age <-
> >   wcgs |>
> >   dplyr::mutate(
> >     age_group = dplyr::if_else(age >= 50, "50 to 59", "39 to 49")
> >   ) |>
> >   dplyr::summarize(
> >     .by = age_group,
> >     a_e = sum(dibpat == "Type A" & chd69 == "Yes"),
> >     a_n = sum(dibpat == "Type A" & chd69 == "No"),
> >     b_e = sum(dibpat == "Type B" & chd69 == "Yes"),
> >     b_n = sum(dibpat == "Type B" & chd69 == "No")
> >   ) |>
> >   dplyr::mutate(
> >     # odds of CHD, comparing Type A to Type B
> >     or_chd = (a_e / a_n) / (b_e / b_n),
> >     # odds of Type A, comparing CHD cases to non-cases
> >     or_type_a = (a_e / b_e) / (a_n / b_n)
> >   ) |>
> >   dplyr::arrange(age_group)
> > or_by_age_names <- c(
> >   "Age", "Type A, CHD", "Type A, no CHD", "Type B, CHD", "Type B, no CHD",
> >   "Odds ratio of CHD", "Odds ratio of Type A"
> > )
> > knitr::kable(or_by_age, digits = 2, col.names = or_by_age_names)
> > ```
> >
> > | Age | Type A, CHD | Type A, no CHD | Type B, CHD | Type B, no CHD | Odds ratio of CHD | Odds ratio of Type A |
> > |:---|---:|---:|---:|---:|---:|---:|
> > | 39 to 49 | 95 | 972 | 50 | 1132 | 2.21 | 2.21 |
> > | 50 to 59 | 83 | 439 | 29 | 354 | 2.31 | 2.31 |
> >
> > Table 1.3: Numbers of men by behavior pattern and coronary heart disease (CHD) in each age group of the `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with two [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratios](#def-OR). The first compares the [odds](#def-odds) of CHD between Type A and Type B men, and the second compares the odds of Type A between men with and without CHD.
>
> In both age groups the two odds ratios are equal, as [Theorem 1.13](#thm-conditional-OR-swap) states.

#### Odds Ratios vs Probability (Risk) Ratios

> **NOTE:**
>
> **Theorem 1.14 (The odds ratio is the risk ratio times a correction factor)** Let $\pi_1$ and $\pi_2$ be two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that are neither 0 nor 1, and let $\omega_1$ and $\omega_2$ be the corresponding [odds](#def-odds). The [odds ratio](#def-OR) is the [risk ratio](#def-RR) times a correction factor, which is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two probabilities of a non-event, in the opposite order:
>
> $$\text{ϙ}(\omega_1, \omega_2)
> = {\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \cdot \frac{1-\pi_2}{1-\pi_1}
> \tag{1.95}$$

> **NOTE:**
>
> *Proof*. Express each [odds](#def-odds) in terms of its [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), using [Theorem 1.5](#thm-prob-to-odds):
>
> $$\begin{aligned}
> \text{ϙ}(\omega_1, \omega_2)
> &= \frac{\omega_1}{\omega_2}
> && \text{(definition of odds ratio)}
> \\
> &= \frac{\mathopen{}\left(\frac{\pi_1}{1-\pi_1}\right)\mathclose{}}{\mathopen{}\left(\frac{\pi_2}{1-\pi_2}\right)\mathclose{}}
> && \text{(odds from probability)}
> \\
> &= \frac{\pi_1}{1-\pi_1} \cdot \frac{1-\pi_2}{\pi_2}
> && \text{(divide by a fraction)}
> \\
> &= \frac{\pi_1}{\pi_2} \cdot \frac{1-\pi_2}{1-\pi_1}
> && \text{(reorder the factors)}
> \\
> &= {\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \cdot \frac{1-\pi_2}{1-\pi_1}
> && \text{(definition of risk ratio)}
> \end{aligned}
> \tag{1.96}$$

> **NOTE:**
>
> **Example 1.28 (Two rare outcomes have an odds ratio close to their risk ratio)**
>
> Let $\pi_1 = 0.02$ and $\pi_2 = 0.01$.
>
> Show R code
>
> ``` downlit
> p1_rare <- 0.02
> p2_rare <- 0.01
> rr_rare <- p1_rare / p2_rare
> correction_rare <- (1 - p2_rare) / (1 - p1_rare)
> or_rare <- rr_rare * correction_rare
> c(
>   risk_ratio = rr_rare,
>   correction = correction_rare,
>   odds_ratio = or_rare
> )
> #> risk_ratio correction odds_ratio 
> #>    2.00000    1.01020    2.02041
> ```
>
> The correction factor in [Theorem 1.14](#thm-rare-disease-or-rr) is close to 1, so the [odds ratio](#def-OR) is close to the [risk ratio](#def-RR).

> **NOTE:**
>
> **Example 1.29 (Heart attacks are rare in both groups of the OC-MI study)**
>
> In [Example 1.3](#exm-oc-mi), the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is rare for both OC users and OC non-users, so the [odds](#def-odds) in each group are close to the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in that group. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](#def-OR) is 3.721, close to the estimated [risk ratio](#def-RR) of 3.714.

> **NOTE:**
>
> **Example 1.30 (Two frequent outcomes have an odds ratio far from their risk ratio)**
>
> Let $\pi_1 = 0.5$ and $\pi_2 = 0.4$.
>
> Show R code
>
> ``` downlit
> p1_freq <- 0.5
> p2_freq <- 0.4
> rr_freq <- p1_freq / p2_freq
> correction_freq <- (1 - p2_freq) / (1 - p1_freq)
> or_freq <- rr_freq * correction_freq
> c(
>   risk_ratio = rr_freq,
>   correction = correction_freq,
>   odds_ratio = or_freq
> )
> #> risk_ratio correction odds_ratio 
> #>       1.25       1.20       1.50
> ```
>
> The correction factor in [Theorem 1.14](#thm-rare-disease-or-rr) is farther from 1 than in [Example 1.28](#exm-or-rr-rare), so the [odds ratio](#def-OR) is farther from the [risk ratio](#def-RR).

> **NOTE:**
>
> *Remark 1.3* (For a rare outcome, the odds ratio is close to the risk ratio). When $\pi_1$ and $\pi_2$ are both close to 0, the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) of the correction factor in [Equation 1.95](#eq-or-rr-correction) are both close to 1. The factor itself is then close to 1, and the [odds ratio](#def-OR) is close to the [risk ratio](#def-RR).

> **NOTE:**
>
> **Proposition 1.1 (Two risks are equal exactly when their difference is 0, their ratio is 1, and their odds ratio is 1)** Let $\pi_1$ and $\pi_2$ be two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that are neither 0 nor 1, and let $\omega_1$ and $\omega_2$ be the corresponding [odds](#def-odds). Equal probabilities, a [risk difference](#def-RD) of 0, a [risk ratio](#def-RR) of 1 and an [odds ratio](#def-OR) of 1 are [equivalent](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) conditions:
>
> $$\begin{aligned}
> \mathopen{}\left(\pi_1 = \pi_2\right)\mathclose{}
> &\iff \mathopen{}\left({\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} = 0\right)\mathclose{}
> \\ &\quad \text{(risk difference)}
> \\
> &\iff \mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} = 1\right)\mathclose{}
> \\ &\quad \text{(risk ratio)}
> \\
> &\iff \mathopen{}\left(\text{ϙ}(\omega_1, \omega_2) = 1\right)\mathclose{}
> \\ &\quad \text{(odds ratio)}
> \end{aligned}
> \tag{1.97}$$

> **NOTE:**
>
> *Proof*. Each condition reduces to $\pi_1 = \pi_2$. For the [risk difference](#def-RD):
>
> $$\begin{aligned}
> \mathopen{}\left({\operatorname{RD}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} = 0\right)\mathclose{}
> &\iff \mathopen{}\left(\pi_1 - \pi_2 = 0\right)\mathclose{} % <!-- check-macro-expansions: allow: a difference of two probabilities, neither a fixed reference -->
> \\ &\quad \text{(definition of risk difference)}
> \\
> &\iff \mathopen{}\left(\pi_1 = \pi_2\right)\mathclose{}
> \\ &\quad \text{(add } \pi_2 \text{ to both sides)}
> \end{aligned}
> \tag{1.98}$$
>
> For the [risk ratio](#def-RR):
>
> $$\begin{aligned}
> \mathopen{}\left({\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} = 1\right)\mathclose{}
> &\iff \mathopen{}\left(\frac{\pi_1}{\pi_2} = 1\right)\mathclose{}
> \\ &\quad \text{(definition of risk ratio)}
> \\
> &\iff \mathopen{}\left(\pi_1 = \pi_2\right)\mathclose{}
> \\ &\quad \text{(multiply both sides by } \pi_2 \text{)}
> \end{aligned}
> \tag{1.99}$$
>
> For the [odds ratio](#def-OR):
>
> $$\begin{aligned}
> \mathopen{}\left(\text{ϙ}(\omega_1, \omega_2) = 1\right)\mathclose{}
> &\iff \mathopen{}\left(\frac{\omega_1}{\omega_2} = 1\right)\mathclose{}
> \\ &\quad \text{(definition of odds ratio)}
> \\
> &\iff \mathopen{}\left(\omega_1 = \omega_2\right)\mathclose{}
> \\ &\quad \text{(multiply both sides by } \omega_2 \text{)}
> \\
> &\iff \mathopen{}\left(\pi_1 = \pi_2\right)\mathclose{}
> \\ &\quad \text{(equal odds mean equal probabilities)}
> \end{aligned}
> \tag{1.100}$$
>
> The last step is [Corollary 1.6](#cor-equal-odds).

> **NOTE:**
>
> **Example 1.31 (All three measures differ from their null values in the OC-MI study)**
>
> In [Example 1.3](#exm-oc-mi), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an MI for OC users and OC non-users are not equal. So, according to [Proposition 1.1](#prp-null-equivalence), none of the three [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) is at its null value:
>
> - the [risk difference](#def-RD) is 0.0019, not 0
> - the [risk ratio](#def-RR) is 3.714, not 1
> - the [odds ratio](#def-OR) is 3.721, not 1

[Figure 1.3](#fig-rd-rr-or) compares [risk differences](#def-RD), [risk ratios](#def-RR), and [odds ratios](#def-OR) as functions of the underlying probabilities being compared.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> if (run_graphs) {
>   RD <- function(p1, p2) p2 - p1
>   RR <- function(p1, p2) p2 / p1
>   odds <- function(p) p / (1 - p)
>   OR <- function(p1, p2) odds(p2) / odds(p1)
>   OR_minus_RR <- function(p1, p2) OR(p2, p1) - RR(p2, p1)
>
>   n_ticks <- 201
>   probs <- seq(.001, .99, length.out = n_ticks)
>   RD_mat <- outer(probs, probs, RD)
>   RR_mat <- outer(probs, probs, RR)
>   OR_mat <- outer(probs, probs, OR)
>
>   opacity <- .3
>   z_min <- -1
>   z_max <- 5
>   plotly::plot_ly(
>     x = ~probs,
>     y = ~probs
>   ) |>
>     plotly::add_surface(
>       z = ~ t(RD_mat),
>       contours = list(
>         z = list(
>           show = TRUE,
>           start = -1,
>           end = 1,
>           size = .1
>         )
>       ),
>       name = "Risk Difference",
>       showscale = FALSE,
>       opacity = opacity,
>       colorscale = list(c(0, 1), c("green", "green"))
>     ) |>
>     plotly::add_surface(
>       opacity = opacity,
>       colorscale = list(c(0, 1), c("red", "red")),
>       z = ~ t(RR_mat),
>       contours = list(
>         z = list(
>           show = TRUE,
>           start = z_min,
>           end = z_max,
>           size = .2
>         )
>       ),
>       showscale = FALSE,
>       name = "Risk Ratio"
>     ) |>
>     plotly::add_surface(
>       opacity = opacity,
>       colorscale = list(c(0, 1), c("blue", "blue")),
>       z = ~ t(OR_mat),
>       contours = list(
>         z = list(
>           show = TRUE,
>           start = z_min,
>           end = z_max,
>           size = .2
>         )
>       ),
>       showscale = FALSE,
>       name = "Odds Ratio"
>     ) |>
>     # highlight the x = y line, where the two probabilities are equal:
>     # there, the risk difference is 0 and the risk and odds ratios are 1
>     plotly::add_trace(
>       type = "scatter3d",
>       mode = "lines",
>       x = c(probs, NA, probs),
>       y = c(probs, NA, probs),
>       z = c(rep(0, n_ticks), NA, rep(1, n_ticks)),
>       line = list(color = "black", width = 8),
>       name = "equal probabilities (x = y)",
>       inherit = FALSE
>     ) |>
>     plotly::layout(
>       scene = list(
>         xaxis = list(
>           # type = "log",
>           title = "reference group probability"
>         ),
>         yaxis = list(
>           # type = "log",
>           title = "comparison group probability"
>         ),
>         zaxis = list(
>           # type = "log",
>           range = c(z_min, z_max),
>           title = "comparison metric"
>         ),
>         camera = list(eye = list(x = -1.25, y = -1.25, z = 0.5)),
>         aspectratio = list(x = .9, y = .8, z = 0.7)
>       )
>     )
> }
> ```
>
> Figure 1.3: Graph of risk difference, risk ratio, and odds ratio. The black lines mark where the two probabilities are equal (the $x = y$ line): there, the risk difference is 0 and the risk ratio and odds ratio are both 1.

> **NOTE:**
>
> *Remark 1.4* (The three measures share a null hypothesis but not a size).
>
> According to [Proposition 1.1](#prp-null-equivalence), the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) of no effect is the same hypothesis for the [risk difference](#def-RD), the [risk ratio](#def-RR), and the [odds ratio](#def-OR). So in testing that hypothesis, we can shift between the three.
>
> [Point estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) and [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) are different. We need to restrict our conclusions to the ones that we [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate), because the sizes of the three have no simple relationship to each other except when $\pi_1 = \pi_2$ ([Figure 1.3](#fig-rd-rr-or)).

#### Odds Ratios in Case-Control Studies

[Table 1.1](#tbl-oc-mi) [simulates](https://morrison-lab.github.io/sds/simulation-studies.html#def-simulation-study) a [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) study in which two [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) were followed and the number of MIs was [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization). The [risks](#def-risk-epi) are ${{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}$ and ${{\Pr\mathopen{}\left(MI \mid\neg OC\right)\mathclose{}}}$, and we can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) these risks from the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

But suppose we had a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) in which we had 100 women with MI and selected a comparison group of 100 women without MI (matched as groups on age, etc.). Then the investigators chose how many women with MI to include. So we cannot compute ${{\Pr\mathopen{}\left(MI \mid OC\right)\mathclose{}}}$, and we cannot compute the [risk ratio](#def-RR). However, the [odds ratio](#def-OR) can be computed.

> **NOTE:**
>
> **Definition 1.13 (Disease odds ratio)** For a disease $D$ and an exposure $E$, the **disease odds ratio** is the [odds](#def-odds) of disease in the exposed group divided by the odds of disease in the unexposed group:
>
> $$\text{ϙ}_{\omega}(D \mid E) \stackrel{\text{def}}{=}\frac{\omega(D \mid E)}{\omega(D \mid\neg E)} \tag{1.101}$$

In a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study), the investigators choose how many diseased people to include, so we cannot validly compute or use the separate parts $\omega(D \mid E)$ and $\omega(D \mid\neg E)$ of the [disease odds ratio](#def-disease-OR).

> **NOTE:**
>
> **Definition 1.14 (Exposure odds ratio)** For a disease $D$ and an exposure $E$, the **exposure odds ratio** is the [odds](#def-odds) of exposure in the diseased group divided by the odds of exposure in the non-diseased group:
>
> $$\text{ϙ}_{\omega}(E \mid D) \stackrel{\text{def}}{=}\frac{\omega(E \mid D)}{\omega(E \mid\neg D)} \tag{1.102}$$

We can still validly compute and use the [exposure odds ratio](#def-exposure-OR), because the investigators do not choose how many exposed people to include.

> **NOTE:**
>
> **Example 1.32 (Exposure odds ratio in the OC-MI study)**
>
> For the OC-MI study, the estimated [exposure odds ratio](#def-exposure-OR) is:
>
> $$\hat{\text{ϙ}}_{\omega}(OC \mid MI) =
> \frac{\hat{\omega}(OC \mid MI)}{\hat{\omega}(OC \mid\neg MI)}
> \tag{1.103}$$
>
> The [disease odds ratio](#def-disease-OR) has the same value, because [Theorem 1.12](#thm-or-swap) lets us swap the two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event):
>
> $$\hat{\text{ϙ}}_{\omega}(MI \mid OC) = \hat{\text{ϙ}}_{\omega}(OC \mid MI) \tag{1.104}$$

> **NOTE:**
>
> **Exercise 1.24 (The odds ratio from a case-control study)** Suppose that [Table 1.1](#tbl-oc-mi) comes from a [case-control study](#sec-CC-studies).
>
> Calculate the [odds ratio](#def-OR) of OC use with respect to MI, and confirm that it is the same as in [Example 1.24](#exm-OR).

> **NOTE:**
>
> *Solution 1.23* (The odds ratio from a case-control study). [Table 1.4](#tbl-oc-mi2) repeats the [counts](https://morrison-lab.github.io/sds/data.html#def-count).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tbl_oc_mi |> pander::pander()
> > ```
> >
> > |    OC     | MI  | No MI  | Total  |
> > |:---------:|:---:|:------:|:------:|
> > |  OC use   | 13  | 4,987  | 5,000  |
> > | No OC use |  7  | 9,993  | 10,000 |
> > |   Total   | 20  | 14,980 | 15,000 |
> >
> > Table 1.4: Simulated [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from a study of oral contraceptive (OC) use and myocardial infarction (MI)
>
> The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](#def-odds) of OC use among women who had an MI are:
>
> $$\begin{aligned}
> \hat{\omega}(OC \mid MI)
> &= \frac{13 / 20}{7 / 20}
> \\ &\quad \text{(proportion of users over proportion of non-users)}
> \\ &= \frac{13}{7}
> \\ &\quad \text{(multiply top and bottom by the group size)}
> \\ &\approx 1.857
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.105}$$
>
> The estimated odds of OC use among women who had no MI are:
>
> $$\begin{aligned}
> \hat{\omega}(OC \mid\neg MI)
> &= \frac{4987 / 14980}{9993 / 14980}
> \\ &\quad \text{(proportion of users over proportion of non-users)}
> \\ &= \frac{4987}{9993}
> \\ &\quad \text{(multiply top and bottom by the group size)}
> \\ &\approx 0.499
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.106}$$
>
> The estimated [exposure odds ratio](#def-exposure-OR) is:
>
> $$\begin{aligned}
> \hat{\text{ϙ}}_{\omega}(OC \mid MI)
> &= \frac{\hat{\omega}(OC \mid MI)}{\hat{\omega}(OC \mid\neg MI)}
> \\ &\quad \text{(definition of the exposure odds ratio)}
> \\ &= \frac{13 / 7}{4987 / 9993}
> \\ &\quad \text{(substitute both odds)}
> \\ &\approx 3.721
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{1.107}$$
>
> This [odds ratio](#def-OR) is the same one that we calculated in [Example 1.24](#exm-OR).

The chapter on study designs shows why [sampling](../chapters/study-designs.llms.md#sec-control-sampling) people by their [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) keeps the [odds ratio](#def-OR).

#### Odds Ratios in Cross-Sectional Studies

- If a cross-sectional study is a uniform [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), so that everyone has the same chance of being chosen, then we can estimate [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) (sometimes called “prevalence risk” or just “risk”) using standard methods [\[15\]](#ref-LEEJAMES1994ORoR), and we can thus also estimate prevalence differences, [prevalence ratios](../chapters/study-designs.llms.md#def-prevalence-ratio), and prevalence [odds ratios](#def-OR) comparing sub-populations.

- If the cross-sectional study is a stratified probability sample, then we can estimate prevalence, prevalence differences, prevalence ratios, and prevalence odds ratios using specialized methods for complex surveys [\[16\]](#ref-lumleyComplexSurveys2010).

- If the study has sampling biases that we cannot adjust for with survey weights, such as in a convenience sample, then we cannot validly estimate [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence), prevalence differences, or [prevalence ratios](../chapters/study-designs.llms.md#def-prevalence-ratio). We can validly estimate the prevalence *[odds](#def-odds)* [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) if the chance of being [sampled](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) depends on only one of these variables: the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), as in a [case-control study](#sec-CC-studies), or the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure). If that chance depends on both variables, [the sampling can change the odds ratio too](../chapters/study-designs.llms.md#exm-or-sampled).

## 1.4 The logit and expit functions

### 1.4.1 The logit function

> **NOTE:**
>
> **Definition 1.15 (log-odds)**
>
> The **[log-odds](https://morrison-lab.github.io/pds/probability-basics.html#def-log-odds)** of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds](#def-odds) $\omega$ of $A$ [\[17\]](#ref-wikipedia_log-odds). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $\eta$ (“eta”):
>
> $$\eta\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}
> \tag{1.108}$$

> **NOTE:**
>
> **Theorem 1.15 (The log-odds is the logarithm of the probability divided by one minus the probability)** Let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$, neither 0 nor 1. Then the [log-odds](#def-logodds) $\eta$ of $A$ is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $\pi$ divided by $1 - \pi$:
>
> $$\eta= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> \tag{1.109}$$

> **NOTE:**
>
> *Proof*. Using [Definition 1.15](#def-logodds) and [Theorem 1.5](#thm-prob-to-odds):
>
> $$\begin{aligned}
> \eta&\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}
> && \text{(definition of log-odds)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> && \text{(odds as a function of probability)}
> \end{aligned}
> \tag{1.110}$$

> **NOTE:**
>
> **Definition 1.16 (logit function)**
>
> The **logit function**, [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $\operatorname{logit}$, is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [odds function](#def-odds-fn) of a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ that is neither 0 nor 1 [\[17\]](#ref-wikipedia_log-odds), [\[18\]](#ref-wiktionary_logit):
>
> $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}
> \tag{1.111}$$

> **NOTE:**
>
> *Remark 1.5* (The logit function is a composite function). The [logit function](#def-logit-fn) is a [composite function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-composition): it applies the [odds function](#def-odds-fn) first, and then the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log).

> **NOTE:**
>
> **Exercise 1.25 (Expand the logit function)** Express the [logit function](#def-logit-fn) using only its [argument](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument), the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$.

> **NOTE:**
>
> *Solution 1.24* (Expand the logit function). Using [Definition 1.16](#def-logit-fn) and [Definition 1.10](#def-odds-fn):
>
> $$\begin{aligned}
> {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(definition of logit)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> && \text{(definition of the odds function)}
> \end{aligned}
> \tag{1.112}$$

> **NOTE:**
>
> **Theorem 1.16 (The logit function is the log of the probability divided by one minus the probability)** For a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ that is neither 0 nor 1, the [logit function](#def-logit-fn) is the [natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $\pi$ divided by $1 - \pi$:
>
> $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> \tag{1.113}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.25](#exr-prove-eq-logit), worked in [Solution 1.24](#sol-prove-eq-logit).

> **NOTE:**
>
> **Corollary 1.7 (The log-odds is the logit of the probability)** [Theorem 1.16](#thm-logit-function) implies that if $\pi$ is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), neither 0 nor 1, and $\eta$ is the corresponding [log-odds](#def-logodds), then the log-odds is the [logit](#def-logit-fn) of the probability:
>
> $$\eta= {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}
> \tag{1.114}$$

> **NOTE:**
>
> *Proof*. Using [Theorem 1.15](#thm-logodds-pi) and [Theorem 1.16](#thm-logit-function):
>
> $$\begin{aligned}
> \eta&= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> && \text{(log-odds as a function of probability)}
> \\ &= {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}
> && \text{(expanded expression for logit, read right-to-left)}
> \end{aligned}
> \tag{1.115}$$

> **NOTE:**
>
> **Example 1.33 (Log-odds of an event with probability 0.75)**
>
> Suppose the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ is $\pi= 0.75$. [Theorem 1.5](#thm-prob-to-odds) gives the [odds](#def-odds) of $A$:
>
> $$\begin{aligned}
> \omega
> &= \frac{0.75}{1-0.75}
> && \text{(odds as a function of probability)}
> \\ &= \frac{0.75}{0.25}
> && \text{(subtract)}
> \\ &= 3
> && \text{(divide)}
> \end{aligned}
> \tag{1.116}$$
>
> [Corollary 1.7](#cor-logodds-logit) and [Theorem 1.16](#thm-logit-function) give the [log-odds](#def-logodds) of $A$:
>
> $$\begin{aligned}
> \eta
> &= {\operatorname{logit}\mathopen{}\left\{0.75\right\}\mathclose{}}
> && \text{(log-odds as the logit of the probability)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{0.75}{1-0.75}\right\}\mathclose{}}
> && \text{(expanded expression for logit)}
> \\ &= {\operatorname{log}\mathopen{}\left\{\frac{0.75}{0.25}\right\}\mathclose{}}
> && \text{(subtract: } 1 - 0.75 = 0.25\text{)}
> \\ &= {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}
> && \text{(divide: } 0.75 / 0.25 = 3\text{)}
> \\ &\approx 1.0986
> && \text{(evaluate the natural logarithm)}
> \end{aligned}
> \tag{1.117}$$

[Figure 1.4](#fig-logit) shows the [logit function](#def-logit-fn).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> odds <- function(pi) pi / (1 - pi)
>
> logit <- function(p) log(odds(p))
>
> library(ggplot2)
> logit_plot <-
>   ggplot() +
>   geom_function(
>     fun = logit,
>     arrow = arrow(ends = "both")
>   ) +
>   xlim(.001, .999) +
>   ylab("logit(p)") +
>   xlab("Probability, p") +
>   theme_bw()
> print(logit_plot)
> ```
>
> [![The logit function rises from left to right as p goes from 0 to 1. It crosses 0 at p = 0.5. It is steep near both ends, where arrows show that it goes to minus infinity at 0 and to infinity at 1.](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-9-1.png)](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-9-1.png "Figure 1.4: The logit function {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}. It is 0 at \pi= 0.5. It takes every value from -\infty to \infty.")
>
> Figure 1.4: The [logit function](#def-logit-fn) ${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}$. It is 0 at $\pi= 0.5$. It takes every value from $-\infty$ to $\infty$.

### 1.4.2 The expit function

> **NOTE:**
>
> **Lemma 1.3 (The odds are the exponential of the log-odds)** Let $\omega$ be the [odds](#def-odds) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ that is neither certain nor impossible, and let $\eta$ be the [log-odds](#def-logodds) of $A$. Then the odds are the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the log-odds:
>
> $$\omega= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}
> \tag{1.118}$$

> **NOTE:**
>
> *Proof*. Starting from the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [log-odds](#def-logodds):
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(definition of log-odds)}
> \\ &= \omega
> && \text{(the exponential undoes the logarithm)}
> \end{aligned}
> \tag{1.119}$$

> **NOTE:**
>
> **Example 1.34 (Adding 2 to the log-odds multiplies the odds by 7.39)** [Table 1.5](#tbl-odds-from-logodds) uses [Equation 1.118](#eq-odds-from-logodds) to compute the [odds](#def-odds) at five values of the [log-odds](#def-logodds).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > log_odds <- -2:2 * 2
> > odds_values <- exp(log_odds)
> > odds_multiplier <- exp(2) |>
> >   round(2)
> > odds_table <- tibble::tibble(log_odds, odds = odds_values)
> > odds_table_names <- c("Log-odds", "Odds")
> > odds_table |>
> >   knitr::kable(digits = 3, col.names = odds_table_names)
> > ```
> >
> > | Log-odds |   Odds |
> > |---------:|-------:|
> > |       -4 |  0.018 |
> > |       -2 |  0.135 |
> > |        0 |  1.000 |
> > |        2 |  7.389 |
> > |        4 | 54.598 |
> >
> > Table 1.5: [Odds](#def-odds) at five equally spaced values of the [log-odds](#def-logodds)
>
> Each step adds 2 to the log-odds, and it multiplies the odds by ${\operatorname{exp}\mathopen{}\left\{2\right\}\mathclose{}} \approx 7.39$. [Figure 1.5](#fig-odds-from-logodds) shows the odds as a function of the log-odds.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > ggplot(odds_table) +
> >   aes(x = log_odds, y = odds) +
> >   geom_function(fun = exp) +
> >   geom_point(size = 3) +
> >   labs(x = "Log-odds", y = "Odds")
> > ```
> >
> > [![The odds rise along an exponential curve, from near 0 at log-odds -4 to about 55 at log-odds 4. Five dots on the curve mark the values in the table.](binary-outcome-associations_files/figure-revealjs/odds-from-logodds-plot-1.png)](binary-outcome-associations_files/figure-revealjs/odds-from-logodds-plot-1.png "Figure 1.5: Odds as a function of the log-odds, with the five values in Table 1.5 (dots)")
> >
> > Figure 1.5: [Odds](#def-odds) as a function of the [log-odds](#def-logodds), with the five values in [Table 1.5](#tbl-odds-from-logodds) (dots)

> **NOTE:**
>
> **Theorem 1.17 (The probability of an event is a function of its log-odds)** Let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ that is neither certain nor impossible, and let $\eta$ be the [log-odds](#def-logodds) of $A$. Then the probability is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the log-odds, divided by 1 plus that exponential:
>
> $$\pi= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> \tag{1.120}$$

> **NOTE:**
>
> *Proof*. Let $\omega$ be the [odds](#def-odds) of $A$. Then:
>
> $$\begin{aligned}
> \pi
> &= \frac{\omega}{1+\omega}
> && \text{(probability from odds)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> && \text{(substitute } \omega= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.121}$$
>
> The first step is [Theorem 1.9](#thm-odds-to-prob), and the second is [Lemma 1.3](#lem-odds-from-logodds).

> **NOTE:**
>
> **Example 1.35 (Equal steps in the log-odds are unequal steps in the probability)** [Table 1.6](#tbl-prob-from-logodds) uses [Equation 1.120](#eq-prob-from-logodds) to compute the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at the five values of the [log-odds](#def-logodds) in [Example 1.34](#exm-odds-from-logodds).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # odds_table comes from _exm-odds-from-logodds.qmd
> > prob_table <- odds_table |>
> >   dplyr::mutate(probability = odds / (1 + odds))
> > prob_steps <- diff(prob_table$probability) |>
> >   round(2)
> > prob_table_names <- c("Log-odds", "Odds", "Probability")
> > prob_table |>
> >   knitr::kable(digits = 3, col.names = prob_table_names)
> > ```
> >
> > | Log-odds |   Odds | Probability |
> > |---------:|-------:|------------:|
> > |       -4 |  0.018 |       0.018 |
> > |       -2 |  0.135 |       0.119 |
> > |        0 |  1.000 |       0.500 |
> > |        2 |  7.389 |       0.881 |
> > |        4 | 54.598 |       0.982 |
> >
> > Table 1.6: [Probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at five equally spaced values of its [log-odds](#def-logodds)
>
> When the log-odds go from 0 to 2, the probability rises by 0.38. When they go from 2 to 4, it rises by only 0.1. [Figure 1.6](#fig-prob-from-logodds) shows that the dots get closer together near probabilities 0 and 1.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > ggplot(prob_table) +
> >   aes(x = log_odds, y = probability) +
> >   geom_point(size = 3) +
> >   ylim(0, 1) +
> >   labs(x = "Log-odds", y = "Probability")
> > ```
> >
> > [![Five dots for log-odds -4, -2, 0, 2 and 4. Their probabilities are about 0.02, 0.12, 0.50, 0.88 and 0.98, so the vertical gaps are large in the middle and small at the ends.](binary-outcome-associations_files/figure-revealjs/prob-from-logodds-plot-1.png)](binary-outcome-associations_files/figure-revealjs/prob-from-logodds-plot-1.png "Figure 1.6: The five probabilities in Table 1.6, by log-odds")
> >
> > Figure 1.6: The five [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in [Table 1.6](#tbl-prob-from-logodds), by [log-odds](#def-logodds)

> **NOTE:**
>
> **Definition 1.17 (expit function, logistic function, inverse-logit function)**
>
> The **[expit function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-logistic-function)** of a [log-odds](#def-logodds) $\eta$, also known as the **inverse-logit function** or **logistic function**, is the [inverse-odds](#def-inv-odds) of the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of $\eta$ [\[19\]](#ref-wikipedia_expit), [\[20\]](#ref-wiktionary_logistic_function), [\[21\]](#ref-wiktionary_function). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $\operatorname{expit}$:
>
> $${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}
> \tag{1.122}$$

[Figure 1.7](#fig-expit-plot) graphs the [expit function](#def-expit).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
> expit <- function(eta) {
>   exp(eta) / (1 + exp(eta))
> }
> both_ends <- arrow(ends = "both")
> y_title <- expression("Probability, " * expit(eta))
> x_title <- expression("Log-odds, " * eta)
> expit_plot <-
>   ggplot() +
>   geom_function(fun = expit, arrow = both_ends) +
>   xlim(-8, 8) +
>   ylim(0, 1) +
>   labs(x = x_title, y = y_title) +
>   theme_bw()
> print(expit_plot)
> ```
>
> [![The expit function rises in an S shape from near 0 at log-odds -8 to near 1 at log-odds 8. It crosses probability 0.5 at log-odds 0, where it is steepest. Arrows at both ends show that the curve continues.](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-10-1.png)](binary-outcome-associations_files/figure-revealjs/unnamed-chunk-10-1.png "Figure 1.7: The expit function {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}. It is 0.5 at \eta= 0 and stays between 0 and 1.")
>
> Figure 1.7: The [expit function](#def-expit) ${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}$. It is 0.5 at $\eta= 0$ and stays between 0 and 1.

> **NOTE:**
>
> **Theorem 1.18 (The expit function has two equivalent expressions)** For every [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) $\eta$, the [expit function](#def-expit) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of $\eta$ divided by 1 plus that exponential. It is also the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of 1 plus the exponential of $-\eta$:
>
> $$\begin{aligned}
> {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> && \text{(first expression)}
> \\ &= \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}}
> && \text{(second expression)}
> \\ &= {\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}\right)\mathclose{}}^{-1}
> && \text{(second expression as a power)}
> \end{aligned}
> \tag{1.123}$$

> **NOTE:**
>
> *Proof*. We start with the first [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) in [Equation 1.123](#eq-expit-expressions), which comes from the definitions:
>
> $$\begin{aligned}
> {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> &= {\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(definition of expit)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> && \text{(definition of the inverse odds)}
> \end{aligned}
> \tag{1.124}$$
>
> The second expression in [Equation 1.123](#eq-expit-expressions) uses [Lemma 1.1](#lem-invodds-simplified), which applies because ${\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}$ is positive:
>
> $$\begin{aligned}
> {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> &= {\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(definition of expit)}
> \\ &= \frac{1}{1+{\mathopen{}\left({\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right)\mathclose{}}^{-1}}
> && \text{(reduced form of the inverse odds)}
> \\ &= \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}}
> && \text{(reciprocal of an exponential)}
> \\ &= {\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}\right)\mathclose{}}^{-1}
> && \text{(reciprocal as a power of } -1 \text{)}
> \end{aligned}
> \tag{1.125}$$

> **NOTE:**
>
> **Example 1.36 (The second expression also works for very large log-odds)**
>
> At $\eta= 2$ the two [expressions](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) in [Equation 1.123](#eq-expit-expressions) give the same number. At $\eta= 800$ the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) ${\operatorname{exp}\mathopen{}\left\{800\right\}\mathclose{}}$ is too large for the computer to store, so R replaces it by infinity:
>
> Show R code
>
> ``` downlit
> log_odds <- c(2, 800)
> exp_log_odds <- exp(log_odds)
> exp_minus_log_odds <- exp(-log_odds)
> built_in <- plogis(log_odds)
> tibble::tibble(
>   log_odds,
>   first_expression = exp_log_odds / (1 + exp_log_odds),
>   second_expression = 1 / (1 + exp_minus_log_odds),
>   built_in
> )
> ```
>
> The first expression then divides infinity by infinity, which gives `NaN` (“not a number”). The second expression gives 1, the same as R’s built-in [expit function](#def-expit), [`plogis()`](https://rdrr.io/r/stats/Logistic.html).

> **NOTE:**
>
> **Theorem 1.19 (The probability of an event is the expit of its log-odds)** Let $\pi$ be the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $A$ that is neither certain nor impossible, and let $\eta$ be the [log-odds](#def-logodds) of $A$. Then the probability is the [expit](#def-expit) of the log-odds:
>
> $$\pi= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> \tag{1.126}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \pi
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> && \text{(probability from log-odds)}
> \\ &= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> && \text{(first expression for the expit function)}
> \end{aligned}
> \tag{1.127}$$
>
> The first step is [Theorem 1.17](#thm-prob-from-logodds), and the second is [Theorem 1.18](#thm-expit-expressions).

> **NOTE:**
>
> **Example 1.37 (Probability of an event with log-odds** ${\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}$) In [Example 1.33](#exm-logit-numeric), a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of $\pi= 0.75$ corresponded to a [log-odds](#def-logodds) of $\eta= {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \approx 1.0986$. By [Theorem 1.19](#thm-expit-prob-logodds) and [Theorem 1.18](#thm-expit-expressions), the [expit function](#def-expit) recovers the probability from that log-odds:
>
> $$\begin{aligned}
> \pi
> &= {\operatorname{expit}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(probability via the expit function)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}}}
> && \text{(first expression for expit)}
> \\ &= \frac{3}{1 + 3}
> && \text{(substitute } {\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}} = 3\text{)}
> \\ &= \frac{3}{4}
> && \text{(add: } 1 + 3 = 4\text{)}
> \\ &= 0.75
> && \text{(divide: } 3/4 = 0.75\text{)}
> \end{aligned}
> \tag{1.128}$$
>
> [Figure 1.8](#fig-expit-numeric) marks this pair of values on the curve of the [expit](#def-expit) function.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > log_odds <- log(3)
> > probability <- plogis(log_odds)
> > example_point <- tibble::tibble(log_odds, probability)
> > curve_ends <- arrow(ends = "both")
> > expit_label <- expression("Probability, " * expit(eta))
> > log_odds_label <- expression("Log-odds, " * eta)
> > ggplot(example_point) +
> >   aes(x = log_odds, y = probability) +
> >   geom_function(fun = plogis, arrow = curve_ends) +
> >   geom_segment(aes(xend = log_odds, yend = 0), linetype = "dashed") +
> >   geom_segment(aes(xend = -6, yend = probability), linetype = "dashed") +
> >   geom_point(size = 3) +
> >   xlim(-6, 6) +
> >   ylim(0, 1) +
> >   labs(x = log_odds_label, y = expit_label)
> > ```
> >
> > [![The expit function rises in an S shape from near 0 to near 1. Dashed lines run from log-odds 1.10 on the horizontal axis up to a point on the curve, and from there across to probability 0.75 on the vertical axis.](binary-outcome-associations_files/figure-revealjs/expit-numeric-plot-1.png)](binary-outcome-associations_files/figure-revealjs/expit-numeric-plot-1.png "Figure 1.8: The expit function {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} takes the log-odds {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \approx 1.0986 to the probability 0.75.")
> >
> > Figure 1.8: The [expit function](#def-expit) ${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}$ takes the [log-odds](#def-logodds) ${\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \approx 1.0986$ to the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.75.

> **NOTE:**
>
> **Theorem 1.20 (The expit function is the inverse of the logit function)** The [expit function](#def-expit) is the [inverse](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) of the [logit function](#def-logit-fn): for every [log-odds](#def-logodds) $\eta$ and every [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ other than 0 and 1,
>
> $$\begin{aligned}
> {\operatorname{logit}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}} &= \eta
> \\
> {\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}} &= \pi
> \end{aligned}
> \tag{1.129}$$

> **NOTE:**
>
> *Proof*. The [logit](#def-logit-fn) of the [expit](#def-expit) of a [log-odds](#def-logodds) is that log-odds:
>
> $$\begin{aligned}
> {\operatorname{logit}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of logit)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{{\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of expit)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(odds inverts inverse-odds)}
> \\
> &= \eta
> \\ &\quad \text{(logarithm inverts exponential)}
> \end{aligned}
> \tag{1.130}$$
>
> The expit of the logit of a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is that probability:
>
> $$\begin{aligned}
> {\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}
> &\stackrel{\text{def}}{=}{\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of expit)}
> \\
> &= {\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(definition of logit)}
> \\
> &= {\operatorname{invodds}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(exponential inverts logarithm)}
> \\
> &= \pi
> \\ &\quad \text{(inverse-odds inverts odds)}
> \end{aligned}
> \tag{1.131}$$
>
> The third step of [Equation 1.130](#eq-logit-of-expit) and the last step of [Equation 1.131](#eq-expit-of-logit) use [Corollary 1.4](#cor-invodds-odds-inv). The [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) and the [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) are [inverses of each other](https://morrison-lab.github.io/mds/algebra-exponentials.html#thm-exp-log-inverse).

> **NOTE:**
>
> **Example 1.38 (The logit and expit functions undo each other at a probability of 0.75)**
>
> [Example 1.33](#exm-logit-numeric) finds that the [logit](#def-logit-fn) of the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $0.75$ is ${\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}$, and [Example 1.37](#exm-expit-numeric) finds that the [expit](#def-expit) of ${\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}$ is $0.75$. Applying one function and then the other returns the starting number, as [Theorem 1.20](#thm-logit-expit) says:
>
> $$\begin{aligned}
> {\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{0.75\right\}\mathclose{}}\right\}\mathclose{}}
> &= {\operatorname{expit}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}}
> && \text{(the logit of 0.75)}
> \\
> &= 0.75
> && \text{(the expit of } {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{1.132}$$
>
> In the other order, the starting number is ${\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> {\operatorname{logit}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}}\right\}\mathclose{}}
> &= {\operatorname{logit}\mathopen{}\left\{0.75\right\}\mathclose{}}
> && \text{(the expit of } {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \text{)}
> \\
> &= {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}
> && \text{(the logit of 0.75)}
> \end{aligned}
> \tag{1.133}$$

### 1.4.3 Diagram of expit and logit

> **NOTE:**
>
> $$\underbrace{\pi}_{{\Pr\mathopen{}\left(Y=1\right)\mathclose{}}}
> \overbrace{
> \underbrace{
> \underset{
> \xleftarrow[\frac{\omega}{1+\omega}]{}
> }
> {
> \xrightarrow{\frac{\pi}{1-\pi}}
> }
> \underbrace{\omega}_{{\operatorname{odds}\mathopen{}\left\{Y=1\right\}\mathclose{}}}
> \underset{
> \xleftarrow[{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}]{}
> }
> {
> \xrightarrow{{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}}
> }
> }_{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> }^{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}}
> \underbrace{\eta}_{{\eta\mathopen{}\left(Y=1\right)\mathclose{}}}$$
>
> Figure 1.9: Diagram of [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) link and inverse [link functions](../chapters/Intro-to-GLMs.llms.md#sec-why-link)

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[3\]

R. W. Nahhas, *Introduction to regression methods for public health using R*. CRC Press, 2024. Available: <https://www.bookdown.org/rwnahhas/RMPH/>

\[4\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[5\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[6\]

R. E. J. Roach, F. M. Helmerhorst, W. M. Lijfering, T. Stijnen, A. Algra, and O. M. Dekkers, “Combined oral contraceptives: The risk of myocardial infarction and ischemic stroke,” *Cochrane Database of Systematic Reviews*, no. 8, p. CD011054, 2015, Available: <https://doi.org/10.1002/14651858.CD011054.pub2>

\[7\]

Wikipedia contributors, “Treatment and control groups — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Treatment_and_control_groups>

\[8\]

Wiktionary contributors, “Control group — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/control_group>

\[9\]

Wikipedia contributors, “Risk difference — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Risk_difference>

\[10\]

Wikipedia contributors, “Risk ratio — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Risk_ratio>

\[11\]

J. Starmer, “StatQuest with Josh Starmer.” YouTube channel. Available: <https://statquest.org/>

\[12\]

Wiktionary contributors, “Odds — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/odds>

\[13\]

Wikipedia contributors, “Odds ratio — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Odds_ratio>

\[14\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[15\]

J. Lee, “Odds ratio or relative risk for cross-sectional data?” *International journal of epidemiology*, vol. 23, no. 1, pp. 201–203, 1994, doi: [10.1093/ije/23.1.201](https://doi.org/10.1093/ije/23.1.201).

\[16\]

T. Lumley, *Complex surveys : A guide to analysis using R*. in Wiley series in survey methodology. Hoboken, N.J: John Wiley, 2010. doi: [10.1002/9780470580066](https://doi.org/10.1002/9780470580066).

\[17\]

Wikipedia contributors, “Logit — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Logit>

\[18\]

Wiktionary contributors, “Logit — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/logit>

\[19\]

Wikipedia contributors, “Logistic function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Expit>

\[20\]

Wiktionary contributors, “Logistic function — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/logistic_function>

\[21\]

Wiktionary contributors, “Function — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/function>

Back to top

## Footnotes

[^1]: The name “omega” is a contraction of “o mega”, which means “long o” in Greek, in contrast with “omicron” ($\omicron$, “short o”). See <https://www.etymonline.com/search?q=omega> and <https://en.wikipedia.org/wiki/Omega> for more details.
