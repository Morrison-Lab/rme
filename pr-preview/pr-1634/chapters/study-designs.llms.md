# Study Designs and Measures of Association

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

What case-control and cross-sectional studies can estimate

Published

Last modified: 2026-12-25: 0:10:19 (UTC)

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

The way that a study chooses its participants determines which [measures of association](../chapters/binary-outcome-associations.llms.md) it can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate). Two designs are often misread: [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) and cross-sectional studies.

> **NOTE:**
>
> From the [Measures of Association for Binary Outcomes](../chapters/binary-outcome-associations.llms.md) chapter:
>
> - [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR)
> - [odds](../chapters/binary-outcome-associations.llms.md#def-odds) and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR)

# 1 Case-control studies

In a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study), investigators find people who developed a disease (the *[cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case)*) and choose a comparison group (the *[controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)*). They then compare the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of a past exposure in the two groups.

We can think of the study as a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from a cohort: a group of people who were all [at risk](../chapters/intro-to-survival-analysis.llms.md#def-number-at-risk) of the disease, and who were followed over some period. The investigators have the cases from this cohort, but only some of the other people.

Investigators can choose the controls in three ways:

- [from the people who never developed the disease](#def-case-noncase);
- [from everyone who was in the cohort at the start](#def-case-cohort);
- [from the person-time at risk](#def-incidence-density-sampling).

Each way of choosing the controls estimates a different measure of association [\[1\]](#ref-labrecque2021casecontrol).

In this section, $D$ is the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person develops the disease during the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) period, and $E$ is the event that a person is exposed.

The examples use the Western Collaborative Group Study (WCGS) [\[2\]](#ref-rosenman1975coronary), which followed 3,154 men and recorded who developed coronary heart disease (CHD). The exposure is Type A behavior, and the unexposed men have Type B behavior. [Table 1](#tbl-wcgs-cohort) has the [counts](https://morrison-lab.github.io/sds/data.html#def-count) for the whole cohort, so we can check what each kind of case-control study would find in it.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_counts |>
>   arrange(desc(dibpat)) |>
>   mutate(person_years = round(person_years)) |>
>   knitr::kable(
>     col.names = c(
>       "Behavior", "CHD", "No CHD", "Total", "Person-years"
>     ),
>     format.args = list(big.mark = ",")
>   )
> ```
>
> | Behavior | CHD | No CHD | Total | Person-years |
> |:---------|----:|-------:|------:|-------------:|
> | Type A   | 178 |  1,411 | 1,589 |       11,370 |
> | Type B   |  79 |  1,486 | 1,565 |       11,806 |
>
> Table 1: CHD [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), men, and [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) in the WCGS cohort, by behavior type.

## 1.1 Controls without the outcome

> **NOTE:**
>
> **Definition 1 (Case-noncase sampling)**  
>
> In **case-noncase sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the cohort members who did not develop the disease by the end of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) [\[1\]](#ref-labrecque2021casecontrol), [\[3\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> **Example 1 (Case-noncase sampling in the WCGS)**  
>
> Suppose that we study all of the men with CHD in [Table 1](#tbl-wcgs-cohort), together with a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the men without CHD. On average, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) have the same split between Type A and Type B as all of the men without CHD. So the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of Type A behavior in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), divided by the odds in the controls, [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E \mid\neg D)}
> &= \frac{178 / 79}{1411 / 1486}
> && \text{(counts from the table)}
> \\ &= 2.37
> && \text{(divide)}
> \end{aligned}
> \tag{1}$$
>
> This [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is an [exposure odds ratio](../chapters/binary-outcome-associations.llms.md#def-exposure-OR). Because [odds ratios are reversible](../chapters/binary-outcome-associations.llms.md#thm-or-swap), it equals the [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR).

## 1.2 Controls from the whole cohort

> **NOTE:**
>
> **Definition 2 (Case-cohort sampling)**  
>
> In **case-cohort sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of everyone who was in the cohort at the start of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), whether or not they later developed the disease [\[1\]](#ref-labrecque2021casecontrol), [\[3\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> **Exercise 1 (Comparing exposure odds after case-cohort sampling)** With [case-cohort sampling](#def-case-cohort), which measure of association equals the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)?

> **NOTE:**
>
> *Solution 1*. See [Theorem 1](#thm-case-cohort).

> **NOTE:**
>
> **Theorem 1 (Case-cohort sampling gives the risk ratio)** The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of exposure in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), divided by the odds of exposure in the whole cohort, equals the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR):
>
> $$\frac{\omega(E \mid D)}{\omega(E)}
> = \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> \tag{2}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E)}
> &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}
> && \text{(definition of odds)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}}
> && \text{(invert and multiply)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}}
> && \text{(regroup)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}} \cdot\frac{{\Pr\mathopen{}\left(D\right)\mathclose{}}}{{\Pr\mathopen{}\left(D\right)\mathclose{}}}
> && \text{(multiply by 1)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}
> && \text{(regroup)}
> \\ &= {{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}
> && \text{(Bayes' theorem)}
> \\ &= {{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}} \cdot\frac{1}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> && \text{(Bayes' theorem)}
> \\ &= \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> && \text{(multiply)}
> \end{aligned}
> \tag{3}$$
>
> The proof uses [Bayes’ theorem](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes) twice, once for the exposed people and once for the unexposed people.

> **NOTE:**
>
> **Example 2 (Case-cohort sampling in the WCGS)**  
>
> Suppose instead that the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of all of the men in [Table 1](#tbl-wcgs-cohort). Some of these controls may also be [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case). On average, the controls have the same split between Type A and Type B as the whole cohort, so the study [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E)}
> &= \frac{178 / 79}{1589 / 1565}
> && \text{(counts from the table)}
> \\ &= 2.22
> && \text{(divide)}
> \end{aligned}
> \tag{4}$$
>
> The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) in the whole cohort has the same value, as [Theorem 1](#thm-case-cohort) says:
>
> $$\begin{aligned}
> \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> &= \frac{178 / 1589}{79 / 1565}
> && \text{(counts from the table)}
> \\ &= 2.22
> && \text{(divide)}
> \end{aligned}
> \tag{5}$$

## 1.3 Controls from the person-time at risk

> **NOTE:**
>
> **Definition 3 (Incidence-density sampling)**  
>
> In **incidence-density sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the cohort’s [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) [at risk](../chapters/intro-to-survival-analysis.llms.md#def-number-at-risk): each person’s chance of selection is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the time that they spent at risk of the disease [\[1\]](#ref-labrecque2021casecontrol), [\[3\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> *Remark 1* (Sampling controls when each case occurs). One way to do [incidence-density sampling](#def-incidence-density-sampling) is to choose [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) whenever a case [occurs](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs), from the people who are still [at risk](../chapters/intro-to-survival-analysis.llms.md#def-number-at-risk) at that time. A person can then be a control early in the study and a case later.

> **NOTE:**
>
> **Exercise 2 (Comparing exposure odds after incidence-density sampling)** With [incidence-density sampling](#def-incidence-density-sampling), which measure of association equals the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)?

> **NOTE:**
>
> *Solution 2*. See [Theorem 2](#thm-incidence-density-sampling).

> **NOTE:**
>
> **Theorem 2 (Incidence-density sampling gives the rate ratio)** Suppose that a cohort has $d_1$ exposed [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) and $d_0$ unexposed cases, and that its exposed and unexposed members spend $T_1$ and $T_0$ [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) [at risk](../chapters/intro-to-survival-analysis.llms.md#def-number-at-risk). Then the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the cases, divided by the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of exposed to unexposed [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), equals the [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio):
>
> $$\frac{d_1 / d_0}{T_1 / T_0} = \frac{d_1 / T_1}{d_0 / T_0}
> \tag{6}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{d_1 / d_0}{T_1 / T_0}
> &= \frac{d_1}{d_0} \cdot\frac{T_0}{T_1}
> && \text{(invert and multiply)}
> \\ &= \frac{d_1}{T_1} \cdot\frac{T_0}{d_0}
> && \text{(swap the denominators)}
> \\ &= \frac{d_1 / T_1}{d_0 / T_0}
> && \text{(multiplying is dividing by the inverse)}
> \end{aligned}
> \tag{7}$$

> **NOTE:**
>
> **Example 3 (Incidence-density sampling in the WCGS)**  
>
> Suppose that the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) in [Table 1](#tbl-wcgs-cohort). On average, the controls have the same split between Type A and Type B as the cohort’s [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), so the study [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{d_1 / d_0}{T_1 / T_0}
> &= \frac{178 / 79}{11{,}370 / 11{,}806}
> && \text{(counts from the table)}
> \\ &= 2.34
> && \text{(divide)}
> \end{aligned}
> \tag{8}$$
>
> By [Theorem 2](#thm-incidence-density-sampling), this [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is the [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio) for CHD, comparing Type A with Type B behavior.

## 1.4 Reporting the right measure

> **NOTE:**
>
> **Example 4 (The three measures move apart when the disease is common)** In the WCGS, the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) (2.37), [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) (2.22), and [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio) (2.34) are close to each other, because only 8% of the men developed CHD.
>
> [Figure 1](#fig-three-ratios) shows what happens for a more common disease. Here the exposure always doubles the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), each group has a constant [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), and everyone is followed until they develop the disease or the period ends.
>
> Show R code
>
> ``` downlit
> three_ratios <-
>   tibble(risk_0 = seq(0.01, 0.45, by = 0.01), risk_1 = 2 * risk_0) |>
>   mutate(
>     odds_ratio = (risk_1 / (1 - risk_1)) / (risk_0 / (1 - risk_0)),
>     rate_ratio = log(1 - risk_1) / log(1 - risk_0)
>   )
> ratios_at <- function(risk) {
>   three_ratios |> filter(dplyr::near(risk_0, risk))
> }
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > three_ratios |>
> >   tidyr::pivot_longer(
> >     c(odds_ratio, rate_ratio),
> >     names_to = "measure",
> >     values_to = "ratio"
> >   ) |>
> >   bind_rows(
> >     three_ratios |> mutate(measure = "risk_ratio", ratio = 2)
> >   ) |>
> >   mutate(
> >     measure = recode(
> >       measure,
> >       odds_ratio = "Odds ratio\n(case-noncase)",
> >       rate_ratio = "Rate ratio\n(incidence-density)",
> >       risk_ratio = "Risk ratio\n(case-cohort)"
> >     )
> >   ) |>
> >   ggplot() +
> >   aes(x = risk_0, y = ratio, colour = measure, linetype = measure) +
> >   geom_line(linewidth = 0.9) +
> >   scale_x_continuous(labels = scales::percent) +
> >   labs(
> >     x = "Risk in the unexposed group",
> >     y = "Ratio, exposed to unexposed",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   theme_bw() +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Three curves against the risk in the unexposed group, from 1% to 45%. All start near 2 on the left. The risk ratio stays flat at 2. The rate ratio rises slowly to about 4. The odds ratio rises fastest, passing 10 near the right edge.](study-designs_files/figure-html/three-ratios-plot-1.png)](study-designs_files/figure-html/three-ratios-plot-1.png "Figure 1: The odds ratio, rate ratio, and risk ratio for an exposure that doubles the risk, by the risk in the unexposed group. The legend names the control sampling that estimates each measure. ")
> >
> > Figure 1: The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio), and [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) for an exposure that doubles the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), by the risk in the unexposed group. The legend names the [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) sampling that [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each measure.
>
> When the risk in the unexposed group is 1%, the odds ratio is 2.02 and the rate ratio is 2.01. When that risk is 40%, the odds ratio is 6 and the rate ratio is 3.2, although the risk ratio is still 2.

> **NOTE:**
>
> *Remark 2* (Logistic regression doesn’t always give a disease odds ratio). We can analyze any of these studies with [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), using case or [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) as the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The exponentiated [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the exposure is then the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the controls. Its interpretation depends on how the controls were chosen: for a [case-cohort sample](#def-case-cohort), it is a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) and not a [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) [\[1\]](#ref-labrecque2021casecontrol).
>
> Labrecque et al. [\[1\]](#ref-labrecque2021casecontrol) reviewed 20 highly cited [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study): 19 of them reported an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), but only 4 used a design that [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) one, while 13 used a design that estimates a [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio).

> **NOTE:**
>
> **Exercise 3 (Naming the measure that a study estimates)** On January 1, a health plan had 200,000 members who had never had a stroke. Investigators find every one of these members who had a stroke during that year. As [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control), they choose 1,000 people [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice) from the January 1 list of these members, without checking whether those people had a stroke later. They compare the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of high blood pressure on January 1 between the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) and the controls.
>
> Which measure of association does this comparison estimate?

> **NOTE:**
>
> *Solution 3* (Naming the measure that a study estimates). This study uses [case-cohort sampling](#def-case-cohort), because its [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) come from everyone who was in the cohort at the start. So it [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR), as [Theorem 1](#thm-case-cohort) says: the one-year [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of stroke in members with high blood pressure, divided by the one-year risk in members without it.

# 2 Cross-sectional studies

A cross-sectional study observes each person at one time. It records who has the disease at that time, but not who develops the disease later. So it can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence), which is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of having the disease at a given time. [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is a different quantity: it is the probability of developing the disease during a period.

In this section, $S$ is the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person has the disease at the time of the survey, and $E$ is the event that a person is exposed.

Only [some cross-sectional samples](../chapters/binary-outcome-associations.llms.md#odds-ratios-in-cross-sectional-studies) can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence). This section asks a different question: what a prevalence comparison says about [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi).

> **NOTE:**
>
> **Definition 4 (Prevalence ratio)** The **prevalence ratio** compares the [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) of a disease in the exposed and unexposed groups [\[4\]](#ref-wiktionary_prevalence), [\[5\]](#ref-wiktionary_ratio):
>
> $${\text{ϙ}_{\pi}\mathopen{}\left(E, \neg E\right)\mathclose{}} \stackrel{\text{def}}{=}\frac{{{\Pr\mathopen{}\left(S \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg E\right)\mathclose{}}}}
> \tag{9}$$

> **NOTE:**
>
> **Example 5 (Prevalence ratio from a survey)**  
>
> Suppose that a survey finds chronic bronchitis in 60 of 400 smokers and in 60 of 600 nonsmokers. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [prevalence ratio](#def-prevalence-ratio) is:
>
> $$\begin{aligned}
> {\hat{\text{ϙ}}_{\pi}\mathopen{}\left(E, \neg E\right)\mathclose{}}
> &= \frac{60 / 400}{60 / 600}
> && \text{(sample proportions)}
> \\ &= \frac{0.15}{0.1}
> && \text{(divide within each group)}
> \\ &= 1.5
> && \text{(divide)}
> \end{aligned}
> \tag{10}$$
>
> Chronic bronchitis is 1.5 times as common in the smokers as in the nonsmokers.

> **NOTE:**
>
> **Exercise 4 (Naming what affects the number of existing cases)** Besides the [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), what else affects how many people have a disease at a given time?

> **NOTE:**
>
> *Solution 4*. The time that each case lasts also matters, as [Theorem 3](#thm-prevalence-odds) shows.

> **NOTE:**
>
> **Theorem 3 (Prevalence odds are the rate of new cases times the mean duration)** Suppose that a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has a constant size $N$, of whom a constant number $M$ have the disease. People without the disease develop it at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of $\lambda$ per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). People with the disease recover or die at a rate of $1/m$ per person-year, where $m$ is the mean duration of the disease in years, and a person without the disease replaces each person who dies.
>
> Then the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of having the disease equal the rate of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) times the mean duration:
>
> $$\omega(S) = \lambda m
> \tag{11}$$

> **NOTE:**
>
> *Proof*. In this [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), $N - M$ people don’t have the disease, and they produce $\lambda (N - M)$ new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) per year. The $M$ people with the disease leave that group at $M / m$ per year. Because $M$ is constant, these two numbers are equal:
>
> $$\begin{aligned}
> \lambda (N - M) &= \frac{M}{m}
> && \text{(new cases replace those that end)}
> \\ \lambda m (N - M) &= M
> && \text{(multiply both sides by } m \text{)}
> \\ \lambda m &= \frac{M}{N - M}
> && \text{(divide both sides by } N - M \text{)}
> \end{aligned}
> \tag{12}$$
>
> The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of having the disease are:
>
> $$\begin{aligned}
> \omega(S)
> &\stackrel{\text{def}}{=}\frac{{\Pr\mathopen{}\left(S\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg S\right)\mathclose{}}}
> && \text{(definition of odds)}
> \\ &= \frac{M / N}{(N - M) / N}
> && \text{(proportions of the population)}
> \\ &= \frac{M}{N - M}
> && \text{(cancel } N \text{)}
> \\ &= \lambda m
> && \text{(by the balance equation)}
> \end{aligned}
> \tag{13}$$

> **NOTE:**
>
> **Example 6 (An exposure that prolongs a disease without causing it)** Suppose that exposed and unexposed people both develop a disease at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of 0.02 per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The exposure doesn’t change the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of getting the disease. But the disease lasts 5 years on average in unexposed people, and 10 years on average in exposed people, perhaps because the exposure helps patients to live longer.
>
> By [Theorem 3](#thm-prevalence-odds), the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of having the disease are:
>
> $$\begin{aligned}
> \omega(S \mid\neg E) &= 0.02 \cdot 5 = 0.1
> \\ \omega(S \mid E) &= 0.02 \cdot 10 = 0.2
> \end{aligned}
> \tag{14}$$
>
> We use the [inverse odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds) to turn these odds into [prevalences](https://morrison-lab.github.io/sds/classification.html#def-prevalence):
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(S \mid\neg E\right)\mathclose{}}} &= \frac{0.1}{1 + 0.1} = 0.091
> \\ {{\Pr\mathopen{}\left(S \mid E\right)\mathclose{}}} &= \frac{0.2}{1 + 0.2} = 0.167
> \end{aligned}
> \tag{15}$$
>
> The [prevalence ratio](#def-prevalence-ratio) is 1.83, although the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 1. [Figure 2](#fig-prevalence-duration) shows both groups on the same curve.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > prevalence_curve <-
> >   tibble(years = seq(0, 20, by = 0.1)) |>
> >   mutate(prevalence = prev_from_odds(new_case_rate * years))
> > prevalence_groups <- tibble(
> >   years = duration,
> >   prevalence = prev,
> >   group = c("Unexposed", "Exposed")
> > )
> > ggplot(prevalence_curve) +
> >   aes(x = years, y = prevalence) +
> >   geom_line() +
> >   geom_point(data = prevalence_groups, size = 3) +
> >   geom_text(
> >     data = prevalence_groups,
> >     aes(label = group),
> >     hjust = 0,
> >     nudge_x = 0.5,
> >     nudge_y = -0.008
> >   ) +
> >   labs(x = "Mean duration of the disease (years)", y = "Prevalence") +
> >   theme_bw()
> > ```
> >
> > [![Prevalence against the mean duration of the disease, from 0 to 20 years. The curve starts at 0 and rises to about 0.29, bending slightly downward. One point marks the unexposed group at 5 years and a prevalence of 0.09, and another marks the exposed group at 10 years and a prevalence of 0.17.](study-designs_files/figure-html/prevalence-duration-plot-1.png)](study-designs_files/figure-html/prevalence-duration-plot-1.png "Figure 2: Prevalence by the mean duration of a disease, when new cases occur at the same rate in everyone.")
> >
> > Figure 2: [Prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) by the mean duration of a disease, when new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) [occur](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) at the same [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) in everyone.

> **NOTE:**
>
> **Exercise 5 (Reading a prevalence ratio as a risk ratio)** A cross-sectional study takes a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [prevalence ratio](#def-prevalence-ratio).
>
> Can we interpret this estimate as a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR)?

> **NOTE:**
>
> *Solution 5* (Reading a prevalence ratio as a risk ratio). In general, we can’t. The [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) makes the survey represent the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), so it lets us [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [prevalence ratio](#def-prevalence-ratio). It doesn’t turn [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) into [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). By [Theorem 3](#thm-prevalence-odds), an exposure can change the prevalence through the [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), the duration of the disease, or both. [Example 6](#exm-prevalence-duration) has a prevalence ratio of 1.83 with a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) of 1.
>
> The prevalence ratio is close to a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) only under extra assumptions:
>
> - *The conditions of [Theorem 3](#thm-prevalence-odds) hold in each group.* In particular, prevalence is stable over time.
> - *The mean duration is the same in both groups.* The durations then cancel, so the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the prevalence [odds](../chapters/binary-outcome-associations.llms.md#def-odds) equals the [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio).
> - *The disease is rare in both groups.* [Odds ratios are close to ratios of probabilities](../chapters/binary-outcome-associations.llms.md#thm-rare-disease-or-rr) for rare [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event). [Figure 1](#fig-three-ratios) shows that rate ratios are also close to risk ratios when the risks are small.
> - *The exposure came before the disease.* In a cross-sectional study, the disease may have changed the exposure instead.

# References

\[1\]

J. A. Labrecque, M. M. G. Hunink, M. A. Ikram, and M. K. Ikram, “Do case-control studies always estimate odds ratios?” *American Journal of Epidemiology*, vol. 190, no. 2, pp. 318–321, 2021, doi: [10.1093/aje/kwaa167](https://doi.org/10.1093/aje/kwaa167).

\[2\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[3\]

Wiktionary contributors, “Sampling — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/sampling>

\[4\]

Wiktionary contributors, “Prevalence — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/prevalence>

\[5\]

Wiktionary contributors, “Ratio — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/ratio>

Back to top
