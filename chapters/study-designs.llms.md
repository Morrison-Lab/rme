# Study Designs and Measures of Association

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

What case-control and cross-sectional studies can estimate

Published

Last modified: 2027-01-01: 18:05:28 (UTC)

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

The way that a study chooses its participants determines which [measures of association](../chapters/binary-outcome-associations.llms.md) it can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate). Two designs are often misread: [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) and cross-sectional studies. Before those two, we look at studies that follow people forward in time.

> **NOTE:**
>
> From the [Measures of Association for Binary Outcomes](../chapters/binary-outcome-associations.llms.md) chapter:
>
> - [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) and [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR)
> - [odds](../chapters/binary-outcome-associations.llms.md#def-odds) and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR)

# 1 Studies that follow people over time

Some studies follow people forward from an exposure to an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). In a [randomized trial](../chapters/causal-inference.llms.md#sec-causal-rct), the investigators assign the exposure by [random choice](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice). In a prospective cohort study, the investigators record exposures that they didn’t assign.

Show R code

``` downlit
data(drug6mp, package = "KMsurv")
heart <- survival::heart
n_shown <- 30
early_days <- 60
shown <- heart |>
  filter(id <= n_shown) |>
  mutate(status = ifelse(transplant == 1, "After transplant", "No transplant yet"))
never <- shown |>
  filter(!any(transplant == 1), .by = id)
n_never <- nrow(never)
n_early <- sum(never$event == 1 & never$stop <= early_days)
```

> **NOTE:**
>
> **Definition 1.1 (Swimmer plot, swimmer chart)**
>
> A **swimmer plot** (also called a **swimmer chart**) is a [graph](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) with one horizontal bar for each person in a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). The length of the bar is the person’s [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) time. Colors and symbols on the bar show what happened to the person, and when [\[1\]](#ref-swimplot).

> **NOTE:**
>
> **Example 1.1 (Time in remission in the 6-MP trial)** Freireich et al. [\[2\]](#ref-freireich1963effect) studied children whose acute leukemia was in remission. In each of 21 pairs of children, a [random choice](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice) assigned one child to the drug 6-mercaptopurine (6-MP), and the other to a placebo. Each child was followed until the leukemia came back (a relapse) or the study ended.
>
> [Figure 1.1](#fig-swimmer-trial) shows every child. All 21 children in the placebo arm relapsed, compared with 9 in the 6-MP arm. The bars that end in a triangle belong to children who were still in remission when they were last seen, so their remissions lasted longer than the bars show.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > children <- bind_rows(
> >   "Placebo" = tibble(weeks = drug6mp$t1, relapsed = TRUE),
> >   "6-MP" = tibble(weeks = drug6mp$t2, relapsed = drug6mp$relapse == 1),
> >   .id = "arm"
> > ) |>
> >   arrange(weeks, desc(relapsed)) |>
> >   mutate(
> >     child = row_number(),
> >     arm = factor(arm, levels = c("Placebo", "6-MP")),
> >     last_seen = ifelse(relapsed, "Relapse", "Still in remission")
> >   )
> > ggplot(children) +
> >   aes(x = weeks, y = factor(child)) +
> >   geom_col(aes(fill = arm), width = 0.7, show.legend = FALSE) +
> >   geom_point(aes(shape = last_seen), size = 2) +
> >   facet_wrap(vars(arm), scales = "free_y") +
> >   scale_shape_manual(values = c("Relapse" = 4, "Still in remission" = 17)) +
> >   scale_fill_manual(values = c("Placebo" = "#E69F00", "6-MP" = "#56B4E9")) +
> >   labs(x = "Weeks since the start of follow-up", y = "Child", shape = NULL) +
> >   theme(
> >     axis.text.y = element_blank(),
> >     axis.ticks.y = element_blank(),
> >     panel.grid.major.y = element_blank(),
> >     legend.position = "bottom"
> >   )
> > ```
> >
> > [![Two panels of horizontal bars, one bar per child, sorted by length. In the placebo panel every bar ends in a relapse, and only two pass 20 weeks. In the 6-MP panel the bars are longer, up to 35 weeks, and more than half end in a triangle for a child still in remission.](study-designs_files/figure-revealjs/swimmer-trial-1.png)](study-designs_files/figure-revealjs/swimmer-trial-1.png "Figure 1.1: Swimmer plot of the 6-MP trial. Each bar is one child’s time in remission.")
> >
> > Figure 1.1: [Swimmer plot](#def-swimmer-plot) of the 6-MP trial. Each bar is one child’s time in remission.

> **NOTE:**
>
> **Example 1.2 (Waiting for a heart transplant)** Crowley and Hu [\[3\]](#ref-crowley1977covariance) studied 103 patients who were accepted into the Stanford heart transplant program. Each patient was followed from acceptance, whether or not a donor heart was found. [Figure 1.2](#fig-swimmer-cohort) shows the 30 patients with the lowest patient numbers.
>
> Exposure changes during [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) in this cohort, and a [swimmer plot](#def-swimmer-plot) shows when. A patient contributes time without a transplant first, and time with a transplant only after living long enough to get one. Among these 30 patients, 13 never got a transplant, and 10 of them died within 60 days of acceptance. A patient who died early had little chance to get a transplant, so many early deaths fall in the group without one. Comparing patients by whether they ever got a transplant would make transplants look better than they are, a problem known as immortal time [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) [\[4, Sec. 3.4\]](#ref-andersen2020intensity).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(shown) +
> >   aes(y = reorder(factor(id), stop, FUN = max)) +
> >   geom_segment(
> >     aes(x = start / 30.4, xend = stop / 30.4, colour = status),
> >     linewidth = 2.5
> >   ) +
> >   geom_point(
> >     data = filter(shown, event == 1),
> >     aes(x = stop / 30.4, shape = "Death"),
> >     size = 2
> >   ) +
> >   scale_shape_manual(values = c("Death" = 4)) +
> >   scale_colour_manual(
> >     limits = c("No transplant yet", "After transplant"),
> >     values = c("No transplant yet" = "#E69F00", "After transplant" = "#56B4E9")
> >   ) +
> >   labs(
> >     x = "Months since acceptance into the program",
> >     y = "Patient",
> >     colour = NULL,
> >     shape = NULL
> >   ) +
> >   theme(
> >     axis.text.y = element_blank(),
> >     axis.ticks.y = element_blank(),
> >     panel.grid.major.y = element_blank(),
> >     legend.position = "bottom"
> >   )
> > ```
> >
> > [![Thirty horizontal bars, one per heart transplant patient, sorted by length. Most bars are shorter than 4 months and end in a death. Each patient with a transplant has a short segment without one first. Of the seven longest bars, from about 22 to 59 months, six are mostly time after a transplant, and one has no transplant.](study-designs_files/figure-revealjs/swimmer-cohort-1.png)](study-designs_files/figure-revealjs/swimmer-cohort-1.png "Figure 1.2: Swimmer plot of 30 patients in the Stanford heart transplant program. A bar without a cross belongs to a patient who was alive when last seen.")
> >
> > Figure 1.2: [Swimmer plot](#def-swimmer-plot) of 30 patients in the Stanford heart transplant program. A bar without a cross belongs to a patient who was alive when last seen.

The R package [`swimplot`](https://cran.r-project.org/package=swimplot) also draws [swimmer plots](#def-swimmer-plot). It is built on `ggplot2`, which draws the plots on this page.

# 2 Case-control studies

In a [case-control study](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study), investigators find people who developed a disease (the *[cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case)*) and choose a comparison group (the *[controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)*). They then compare the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of a past exposure in the two groups.

We can think of the study as a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from a cohort: a group of people who were all [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) of the disease, and who were followed over some period. The investigators have the cases from this cohort, but only some of the other people.

Investigators can choose the controls in three ways:

- [from the people who never developed the disease](#def-case-noncase);
- [from everyone who was in the cohort at the start](#def-case-cohort);
- [from the person-time at risk](#def-incidence-density-sampling).

Each way of choosing the controls estimates a different measure of association [\[5\]](#ref-labrecque2021casecontrol).

In this section, $D$ is the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person develops the disease during the [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) period, and $E$ is the event that a person is exposed.

The examples use the Western Collaborative Group Study (WCGS) [\[6\]](#ref-rosenman1975coronary), which followed 3,154 men and recorded who developed coronary heart disease (CHD). The exposure is Type A behavior, and the unexposed men have Type B behavior. [Table 2.1](#tbl-wcgs-cohort) has the [counts](https://morrison-lab.github.io/sds/data.html#def-count) for the whole cohort, so we can check what each kind of case-control study would find in it.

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
> Table 2.1: CHD [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event), men, and [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) in the WCGS cohort, by behavior type.

## 2.1 Controls without the outcome

> **NOTE:**
>
> **Definition 2.1 (Case-noncase sampling)**
>
> In **case-noncase sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the cohort members who did not develop the disease by the end of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) [\[5\]](#ref-labrecque2021casecontrol), [\[7\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> **Example 2.1 (Case-noncase sampling in the WCGS)**
>
> Suppose that we study all of the men with CHD in [Table 2.1](#tbl-wcgs-cohort), together with a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the men without CHD. On average, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) have the same split between Type A and Type B as all of the men without CHD. So the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of Type A behavior in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), divided by the odds in the controls, [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E \mid\neg D)}
> &= \frac{178 / 79}{1411 / 1486}
> && \text{(counts from the table)}
> \\ &= 2.37
> && \text{(divide)}
> \end{aligned}
> \tag{2.1}$$
>
> This [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is an [exposure odds ratio](../chapters/binary-outcome-associations.llms.md#def-exposure-OR). Because [odds ratios are reversible](../chapters/binary-outcome-associations.llms.md#thm-or-swap), it equals the [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR).

The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) in the case-noncase [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) matches the one in the whole cohort, although the sample has far fewer men without the disease. This property of odds ratios explains why investigators often choose [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study) [\[8, p. 170\]](#ref-vittinghoff2e). To see where it comes from, let $S$ be the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person is in the sample.

> **NOTE:**
>
> **Proposition 2.1 (The odds in a sample are the population odds times a ratio of sampling probabilities)** Let $D$ and $E$ be two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), such as a disease and an [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure). Let $S$ be the event that a person is in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Suppose that ${\Pr\mathopen{}\left(D, E, S\right)\mathclose{}}$ and ${\Pr\mathopen{}\left(\neg D, E, S\right)\mathclose{}}$ are positive. Then the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of $D$ among the sampled people with $E$ are the odds among everyone with $E$, times the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being sampled:
>
> $$\omega(D \mid E, S)
> = \omega(D \mid E) \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \tag{2.2}$$

> **NOTE:**
>
> *Proof*. Start from the [conditional odds](../chapters/binary-outcome-associations.llms.md#def-c-odds) among the sampled people:
>
> $$\begin{aligned}
> \omega(D \mid E, S)
> &= \frac{{{\Pr\mathopen{}\left(D \mid E, S\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg D \mid E, S\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional odds)}
> \\ &= \frac{{\Pr\mathopen{}\left(D, E, S\right)\mathclose{}} / {\Pr\mathopen{}\left(E, S\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg D, E, S\right)\mathclose{}} / {\Pr\mathopen{}\left(E, S\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{{\Pr\mathopen{}\left(D, E, S\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg D, E, S\right)\mathclose{}}}
> \\ &\quad \text{(multiply top and bottom by } {\Pr\mathopen{}\left(E, S\right)\mathclose{}} \text{)}
> \\ &= \frac{{\Pr\mathopen{}\left(D, E\right)\mathclose{}} \cdot{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{\Pr\mathopen{}\left(\neg D, E\right)\mathclose{}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(multiplication rule)}
> \\ &= \frac{{\Pr\mathopen{}\left(D, E\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg D, E\right)\mathclose{}}} \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{{\Pr\mathopen{}\left(D, E\right)\mathclose{}} / {\Pr\mathopen{}\left(E\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg D, E\right)\mathclose{}} / {\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(divide both by } {\Pr\mathopen{}\left(E\right)\mathclose{}} \text{)}
> \\ &= \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg D \mid E\right)\mathclose{}}}} \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \omega(D \mid E) \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(definition of conditional odds)}
> \end{aligned}
> \tag{2.3}$$

> **NOTE:**
>
> **Example 2.2 (Odds of CHD in a case-noncase sample)**
>
> Suppose that a study of the men in [Table 2.1](#tbl-wcgs-cohort) enrolls:
>
> - every man who developed CHD;
> - each man who did not develop CHD, with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.1.
>
> According to [Proposition 2.1](#prp-odds-sampled), the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of CHD among the sampled Type A men are:
>
> $$\begin{aligned}
> \omega(D \mid E, S)
> &= \omega(D \mid E) \cdot\frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}
> \\ &\quad \text{(odds in a sample)}
> \\ &= \frac{178}{1411} \cdot\frac{1}{0.1}
> \\ &\quad \text{(substitute)}
> \\ &\approx 1.26
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{2.4}$$
>
> These odds are 10 times the odds in the whole cohort. The [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of CHD changes too: it is about 0.11 among all of the Type A men, but about 0.56 among the sampled ones.

> **NOTE:**
>
> **Theorem 2.1 (The odds ratio in a sample is the population odds ratio times a sampling factor)** Let $D$ and $E$ be two [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and let $S$ be the event that a person is in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Suppose that sampled people of all four kinds ($D$ or not, with $E$ or not) have positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). Then the [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) among the sampled people is the disease odds ratio in the population, times a factor made of the four probabilities of being sampled:
>
> $$\text{ϙ}_{\omega}(D \mid E, S)
> = \text{ϙ}_{\omega}(D \mid E) \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}}
> \tag{2.5}$$

> **NOTE:**
>
> *Proof*. Start from the [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) among the sampled people:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(D \mid E, S)
> &= \frac{\omega(D \mid E, S)}{\omega(D \mid\neg E, S)}
> \\ &\quad \text{(definition of the disease odds ratio)}
> \\ &= \frac{
>   \omega(D \mid E) \cdot{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}
> }{
>   \omega(D \mid\neg E) \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}
> }
> \\ &\quad \text{(odds in a sample, with } E \text{ and with } \neg E \text{)}
> \\ &= \frac{\omega(D \mid E)}{\omega(D \mid\neg E)} \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}} / {{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}
> \\ &\quad \text{(split the fraction)}
> \\ &= \frac{\omega(D \mid E)}{\omega(D \mid\neg E)} \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}}
> \\ &\quad \text{(multiply by the reciprocal)}
> \\ &= \text{ϙ}_{\omega}(D \mid E) \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}}
> \\ &\quad \text{(definition of the disease odds ratio)}
> \end{aligned}
> \tag{2.6}$$
>
> The second step uses [Proposition 2.1](#prp-odds-sampled) twice: once as stated, and once with $\neg E$ in place of $E$.

> **NOTE:**
>
> **Example 2.3 (A sample that changes the odds ratio)**
>
> Suppose that a study of the men in [Table 2.1](#tbl-wcgs-cohort) finds every Type A man who developed CHD, but only half of the Type B men who did. Suppose also that it enrolls each man who did not develop CHD with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.1. According to [Theorem 2.1](#thm-or-sampled), the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) among the sampled men is:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(D \mid E, S)
> &= \text{ϙ}_{\omega}(D \mid E) \cdot
> \frac{1 \cdot 0.1}{0.1 \cdot 0.5}
> \\ &\quad \text{(substitute the four probabilities)}
> \\ &= \text{ϙ}_{\omega}(D \mid E) \cdot 2
> \\ &\quad \text{(divide)}
> \\ &\approx 4.75
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{2.7}$$
>
> The odds ratio in the whole cohort is about 2.37, so this way of choosing the men doubles it.

> **NOTE:**
>
> **Corollary 2.1 (The odds ratio is unchanged when sampling depends only on the outcome)** In [Theorem 2.1](#thm-or-sampled), suppose also that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being sampled depends on whether a person has the disease, but not on whether the person was exposed:
>
> - ${{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} = {{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}$;
> - ${{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}} = {{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}$.
>
> Then the [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) among the sampled people is the disease odds ratio in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $$\text{ϙ}_{\omega}(D \mid E, S) = \text{ϙ}_{\omega}(D \mid E)
> \tag{2.8}$$

> **NOTE:**
>
> *Proof*. Start from [Equation 2.5](#eq-or-sampled):
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(D \mid E, S)
> &= \text{ϙ}_{\omega}(D \mid E) \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}}
> \\ &\quad \text{(odds ratio in a sample)}
> \\ &= \text{ϙ}_{\omega}(D \mid E) \cdot
> \frac{{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg D, \neg E\right)\mathclose{}}} \cdot{{\Pr\mathopen{}\left(S \mid D, \neg E\right)\mathclose{}}}}
> \\ &\quad \text{(sampling ignores exposure)}
> \\ &= \text{ϙ}_{\omega}(D \mid E) \cdot 1
> \\ &\quad \text{(numerator equals denominator)}
> \\ &= \text{ϙ}_{\omega}(D \mid E)
> \\ &\quad \text{(multiply by 1)}
> \end{aligned}
> \tag{2.9}$$

> **NOTE:**
>
> **Example 2.4 (The odds ratio in the case-noncase sample)**
>
> In the study of [Example 2.2](#exm-odds-sampled), the chance of being enrolled depends on whether a man developed CHD, but not on his behavior type. So [Corollary 2.1](#cor-or-outcome-sampling) applies. Both [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of CHD are 10 times as large as in the whole cohort, and their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) stays the same:
>
> $$\begin{aligned}
> \text{ϙ}_{\omega}(D \mid E, S)
> &= \frac{10 \cdot\omega(D \mid E)}{10 \cdot\omega(D \mid\neg E)}
> \\ &\quad \text{(odds in a sample)}
> \\ &= \frac{\omega(D \mid E)}{\omega(D \mid\neg E)}
> \\ &\quad \text{(divide top and bottom by the shared factor)}
> \\ &= \frac{178 / 1411}{79 / 1486}
> \\ &\quad \text{(counts from the table)}
> \\ &\approx 2.37
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{2.10}$$

## 2.2 Controls from the whole cohort

> **NOTE:**
>
> **Definition 2.2 (Case-cohort sampling)**
>
> In **case-cohort sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of everyone who was in the cohort at the start of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up), whether or not they later developed the disease [\[5\]](#ref-labrecque2021casecontrol), [\[7\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> **Exercise 2.1 (Comparing exposure odds after case-cohort sampling)** With [case-cohort sampling](#def-case-cohort), which measure of association equals the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)?

> **NOTE:**
>
> *Solution 2.1*. See [Theorem 2.2](#thm-case-cohort).

> **NOTE:**
>
> **Theorem 2.2 (Case-cohort sampling gives the risk ratio)** The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of exposure in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), divided by the odds of exposure in the whole cohort, equals the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR):
>
> $$\frac{\omega(E \mid D)}{\omega(E)}
> = \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> \tag{2.11}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E)}
> &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}} / {{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}} / {\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}
> \\ &\quad \text{(definition of odds)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}}
> \\ &\quad \text{(invert and multiply)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}}
> \\ &\quad \text{(regroup)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}}} \cdot\frac{{\Pr\mathopen{}\left(D\right)\mathclose{}}}{{\Pr\mathopen{}\left(D\right)\mathclose{}}}
> \\ &\quad \text{(multiply by 1)}
> \\ &= \frac{{{\Pr\mathopen{}\left(E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}{{\Pr\mathopen{}\left(E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}
> \\ &\quad \text{(regroup)}
> \\ &= {{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}} \cdot\frac{{\Pr\mathopen{}\left(\neg E\right)\mathclose{}}}{{{\Pr\mathopen{}\left(\neg E \mid D\right)\mathclose{}}} {\Pr\mathopen{}\left(D\right)\mathclose{}}}
> \\ &\quad \text{(Bayes' theorem)}
> \\ &= {{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}} \cdot\frac{1}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> \\ &\quad \text{(Bayes' theorem)}
> \\ &= \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{2.12}$$
>
> The proof uses [Bayes’ theorem](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes) twice, once for the exposed people and once for the unexposed people.

> **NOTE:**
>
> **Example 2.5 (Case-cohort sampling in the WCGS)**
>
> Suppose instead that the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of all of the men in [Table 2.1](#tbl-wcgs-cohort). Some of these controls may also be [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case). On average, the controls have the same split between Type A and Type B as the whole cohort, so the study [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{\omega(E \mid D)}{\omega(E)}
> &= \frac{178 / 79}{1589 / 1565}
> && \text{(counts from the table)}
> \\ &= 2.22
> && \text{(divide)}
> \end{aligned}
> \tag{2.13}$$
>
> The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) in the whole cohort has the same value, as [Theorem 2.2](#thm-case-cohort) says:
>
> $$\begin{aligned}
> \frac{{{\Pr\mathopen{}\left(D \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(D \mid\neg E\right)\mathclose{}}}}
> &= \frac{178 / 1589}{79 / 1565}
> && \text{(counts from the table)}
> \\ &= 2.22
> && \text{(divide)}
> \end{aligned}
> \tag{2.14}$$

## 2.3 Controls from the person-time at risk

> **NOTE:**
>
> **Definition 2.3 (Incidence-density sampling)**
>
> In **incidence-density sampling**, the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the cohort’s [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk): each person’s chance of selection is [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to the time that they spent at risk of the disease [\[5\]](#ref-labrecque2021casecontrol), [\[7\]](#ref-wiktionary_sampling).

> **NOTE:**
>
> *Remark 2.1* (Sampling controls when each case occurs). One way to do [incidence-density sampling](#def-incidence-density-sampling) is to choose [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) whenever a case [occurs](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs), from the people who are still [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) at that time. A person can then be a control early in the study and a case later.

> **NOTE:**
>
> **Definition 2.4 (Rate ratio)**
>
> The **rate ratio** of two [event rates](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), ${\lambda}_1$ compared to ${\lambda}_0$, is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of their values [\[9\]](#ref-wikipedia_rate_ratio), where ${\lambda}_0$ is not 0:
>
> $$\text{ϙ}_{{\lambda}}\stackrel{\text{def}}{=}\frac{{\lambda}_1}{{\lambda}_0}
> \tag{2.15}$$

> **NOTE:**
>
> **Example 2.6 (Coronary heart disease rates by behavior type)**
>
> In [Table 2.1](#tbl-wcgs-cohort), the men with Type A behavior had 178 [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in 11,370 [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), an [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) of 15.7 per 1,000 person-years. The men with Type B behavior had 79 events in 11,806 person-years, an estimated rate of 6.7 per 1,000 person-years. The estimated [rate ratio](#def-rate-ratio) comparing Type A with Type B is
>
> $$\begin{aligned}
> \frac{\hat{{\lambda}}_1}{\hat{{\lambda}}_0}
> &= \frac{178 / 11{,}370}{79 / 11{,}806}
> && \text{(divide events by person-years)} \\
> &\approx 2.34.
> && \text{(divide)}
> \end{aligned}
> \tag{2.16}$$

> **NOTE:**
>
> **Exercise 2.2 (Comparing exposure odds after incidence-density sampling)** With [incidence-density sampling](#def-incidence-density-sampling), which measure of association equals the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control)?

> **NOTE:**
>
> *Solution 2.2*. See [Theorem 2.3](#thm-incidence-density-sampling).

> **NOTE:**
>
> **Theorem 2.3 (Incidence-density sampling gives the rate ratio)** Suppose that a cohort has $d_1$ exposed [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) and $d_0$ unexposed cases, and that its exposed and unexposed members spend $T_1$ and $T_0$ [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) [at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk). Then the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the cases, divided by the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of exposed to unexposed [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), equals the [rate ratio](#def-rate-ratio):
>
> $$\frac{d_1 / d_0}{T_1 / T_0} = \frac{d_1 / T_1}{d_0 / T_0}
> \tag{2.17}$$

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
> \tag{2.18}$$

> **NOTE:**
>
> **Example 2.7 (Incidence-density sampling in the WCGS)**
>
> Suppose that the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) are a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of the [person-time](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) in [Table 2.1](#tbl-wcgs-cohort). On average, the controls have the same split between Type A and Type B as the cohort’s [person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years), so the study [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \frac{d_1 / d_0}{T_1 / T_0}
> &= \frac{178 / 79}{11{,}370 / 11{,}806}
> && \text{(counts from the table)}
> \\ &= 2.34
> && \text{(divide)}
> \end{aligned}
> \tag{2.19}$$
>
> By [Theorem 2.3](#thm-incidence-density-sampling), this [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is the [rate ratio](#def-rate-ratio) for CHD, comparing Type A with Type B behavior.

## 2.4 Reporting the right measure

> **NOTE:**
>
> **Theorem 2.4 (The rate ratio lies between the risk ratio and the odds ratio)** Suppose that exposed people develop the disease at the constant [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) ${\lambda}_1$, and that unexposed people develop it at a smaller, positive constant [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) ${\lambda}_0$. Everyone is followed until they develop the disease or a period of length $t$ ends. Let $\pi_1$ and $\pi_0$ be the two [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) over that period, and let $\omega_1$ and $\omega_0$ be the two [odds](../chapters/binary-outcome-associations.llms.md#def-odds). Then the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is less than the [rate ratio](#def-rate-ratio), which is less than the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR):
>
> $$\begin{aligned}
> \frac{\pi_1}{\pi_0} &< \frac{{\lambda}_1}{{\lambda}_0}
> \\ \frac{{\lambda}_1}{{\lambda}_0} &< \frac{\omega_1}{\omega_0}
> \end{aligned}
> \tag{2.20}$$

> **NOTE:**
>
> *Proof*. Let $j$ be 1 for exposed people and 0 for unexposed people. With a constant [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), the time until the disease has an [exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential), so the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is:
>
> $$\pi_j = 1 - {\operatorname{exp}\mathopen{}\left\{-{\lambda}_j t\right\}\mathclose{}}
> \tag{2.21}$$
>
> The larger [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) therefore gives the larger risk. We solve for the rate times the length of the period:
>
> $$\begin{aligned}
> \pi_j + {\operatorname{exp}\mathopen{}\left\{-{\lambda}_j t\right\}\mathclose{}} &= 1
> && \text{(add } {\operatorname{exp}\mathopen{}\left\{-{\lambda}_j t\right\}\mathclose{}} \text{)}
> \\ {\operatorname{exp}\mathopen{}\left\{-{\lambda}_j t\right\}\mathclose{}} &= 1 - \pi_j
> && \text{(subtract } \pi_j \text{)}
> \\ -{\lambda}_j t &= {\operatorname{log}\mathopen{}\left\{1 - \pi_j\right\}\mathclose{}}
> && \text{(take logarithms)}
> \\ {\lambda}_j t &= -{\operatorname{log}\mathopen{}\left\{1 - \pi_j\right\}\mathclose{}}
> && \text{(multiply by } -1 \text{)}
> \end{aligned}
> \tag{2.22}$$
>
> The [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) gives the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $-{\operatorname{log}\mathopen{}\left\{1 - \pi_j u\right\}\mathclose{}}$ with respect to $u$, which is $\pi_j / (1 - \pi_j u)$. The [integral of a derivative](https://morrison-lab.github.io/mds/calculus-ftc.html#cor-ftc-integral-of-deriv) is the net change of the function:
>
> $$\begin{aligned}
> \int_0^1 \frac{\pi_j}{1 - \pi_j u} \, du
> &= -{\operatorname{log}\mathopen{}\left\{1 - \pi_j\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}}
> && \text{(net change)}
> \\ &= -{\operatorname{log}\mathopen{}\left\{1 - \pi_j\right\}\mathclose{}}
> && ({\operatorname{log}\mathopen{}\left\{1\right\}\mathclose{}} = 0)
> \\ &= {\lambda}_j t
> && \text{(the rate from the risk)}
> \end{aligned}
> \tag{2.23}$$
>
> **The [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is less than the [rate ratio](#def-rate-ratio).** Divide [Equation 2.23](#eq-prf-three-ratios-integral) by the risk:
>
> $$\frac{{\lambda}_j t}{\pi_j} = \int_0^1 \frac{1}{1 - \pi_j u} \, du
> \tag{2.24}$$
>
> For each $u$ greater than 0, the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) $1 - \pi_j u$ is smaller for the larger risk $\pi_1$, so the integral is larger:
>
> $$\begin{aligned}
> \frac{{\lambda}_1 t}{\pi_1} &> \frac{{\lambda}_0 t}{\pi_0}
> && \text{(larger integral)}
> \\ \frac{{\lambda}_1}{{\lambda}_0} &> \frac{\pi_1}{\pi_0}
> && \text{(multiply by } \pi_1 / ({\lambda}_0 t) \text{)}
> \end{aligned}
> \tag{2.25}$$
>
> **The rate ratio is less than the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR).** The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are $\omega_j = \pi_j / (1 - \pi_j)$. Multiply [Equation 2.24](#eq-prf-three-ratios-per-risk) by $1 - \pi_j$:
>
> $$\frac{{\lambda}_j t}{\omega_j} = \int_0^1 \frac{1 - \pi_j}{1 - \pi_j u} \, du
> \tag{2.26}$$
>
> The [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) inside that integral, turned upside down, is a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two terms:
>
> $$\begin{aligned}
> \frac{1 - u}{1 - \pi_j} + u
> &= \frac{(1 - u) + u (1 - \pi_j)}{1 - \pi_j}
> && \text{(common denominator)}
> \\ &= \frac{1 - u + u - \pi_j u}{1 - \pi_j}
> && \text{(distribute } u \text{)}
> \\ &= \frac{1 - \pi_j u}{1 - \pi_j}
> && \text{(} {-u} + u = 0 \text{)}
> \end{aligned}
> \tag{2.27}$$
>
> For each $u$ less than 1, the left side of [Equation 2.27](#eq-prf-three-ratios-flip) is larger for the larger risk $\pi_1$. The fraction inside the integral is therefore smaller for $\pi_1$, and so is the integral:
>
> $$\begin{aligned}
> \frac{{\lambda}_1 t}{\omega_1} &< \frac{{\lambda}_0 t}{\omega_0}
> && \text{(smaller integral)}
> \\ \frac{{\lambda}_1}{{\lambda}_0} &< \frac{\omega_1}{\omega_0}
> && \text{(multiply by } \omega_1 / ({\lambda}_0 t) \text{)}
> \end{aligned}
> \tag{2.28}$$

> **NOTE:**
>
> **Example 2.8 (The three measures move apart when the disease is common)** In the WCGS, the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) (2.37), [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) (2.22), and [rate ratio](#def-rate-ratio) (2.34) are close to each other, because only 8% of the men developed CHD.
>
> [Figure 2.1](#fig-three-ratios) shows what happens for a more common disease. Here the exposure always doubles the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), each group has a constant [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate), and everyone is followed until they develop the disease or the period ends.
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
> >   )
> > ```
> >
> > [![Three curves against the risk in the unexposed group, from 1% to 45%. All start near 2 on the left. The risk ratio stays flat at 2. The rate ratio rises slowly to about 4. The odds ratio rises fastest, passing 10 near the right edge.](study-designs_files/figure-revealjs/three-ratios-plot-1.png)](study-designs_files/figure-revealjs/three-ratios-plot-1.png "Figure 2.1: The odds ratio, rate ratio, and risk ratio for an exposure that doubles the risk, by the risk in the unexposed group. The legend names the control sampling that estimates each measure. ")
> >
> > Figure 2.1: The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), [rate ratio](#def-rate-ratio), and [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) for an exposure that doubles the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi), by the risk in the unexposed group. The legend names the [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) sampling that [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) each measure.
>
> The curve for the rate ratio lies between the other two curves, as [Theorem 2.4](#thm-three-ratios-order) says. When the risk in the unexposed group is 1%, the odds ratio is 2.02 and the rate ratio is 2.01. When that risk is 40%, the odds ratio is 6 and the rate ratio is 3.2, although the risk ratio is still 2.

> **NOTE:**
>
> *Remark 2.2* (Logistic regression doesn’t always give a disease odds ratio). We can analyze any of these studies with [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), using case or [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) as the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The exponentiated [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the exposure is then the exposure [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) divided by the exposure odds in the controls. Its interpretation depends on how the controls were chosen: for a [case-cohort sample](#def-case-cohort), it is a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) and not a [disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) [\[5\]](#ref-labrecque2021casecontrol).
>
> Labrecque et al. [\[5\]](#ref-labrecque2021casecontrol) reviewed 20 highly cited [case-control studies](https://morrison-lab.github.io/sds/categorical-tests.html#def-case-control-study): 19 of them reported an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR), but only 4 used a design that [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) one, while 13 used a design that estimates a [rate ratio](#def-rate-ratio).

> **NOTE:**
>
> **Exercise 2.3 (Naming the measure that a study estimates)** On January 1, a health plan had 200,000 members who had never had a stroke. Investigators find every one of these members who had a stroke during that year. As [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control), they choose 1,000 people [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice) from the January 1 list of these members, without checking whether those people had a stroke later. They compare the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of high blood pressure on January 1 between the [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) and the controls.
>
> Which measure of association does this comparison estimate?

> **NOTE:**
>
> *Solution 2.3* (Naming the measure that a study estimates). This study uses [case-cohort sampling](#def-case-cohort), because its [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) come from everyone who was in the cohort at the start. So it [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR), as [Theorem 2.2](#thm-case-cohort) says: the one-year [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of stroke in members with high blood pressure, divided by the one-year risk in members without it.

## 2.5 Individually matched controls

> **TIP:**
>
> David Rocke’s [Epi 204 lecture on 20 April 2021](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-20.mp4) covers this topic ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture7ConditionalLikelihood.pdf)) [\[10\]](#ref-rocke2021epi204).

Investigators can choose [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) who match a particular [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), for example in age or in the hospital that treated them. If the matching variables are [confounders](../chapters/causal-inference.llms.md#def-confounder), comparing each case with its own controls removes their [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) [\[8, pp. 171–172\]](#ref-vittinghoff2e).

Whether matching helps depends on the matching variables:

- **Strong confounders:** matching can make the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) more [precise](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) [\[8, p. 172\]](#ref-vittinghoff2e).
- **Not confounders:** matching can make the estimates less precise, and the study loses each case for which no control matches [\[8, pp. 172–173\]](#ref-vittinghoff2e).

The analysis has to take the matching into account. An ordinary [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) would need an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) for each matched case, and that is often too many [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) to estimate reliably [\[8, p. 172\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Definition 2.5 (Matched set)**
>
> A **matched set** is a case together with the [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) who were chosen for that case because they have the same values of some variables [\[11\]](#ref-wiktionary_matched), [\[12\]](#ref-wiktionary_set).

> **NOTE:**
>
> **Example 2.9 (Secondary infertility after abortion)** Trichopoulos et al. [\[13\]](#ref-trichopoulos1976induced) studied women in Athens with secondary infertility. For each case, the investigators looked for two healthy [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) from the same hospital with the same age, parity, and level of education. The R dataset `infert` has the [matched sets](#def-matched-set). [Table 2.2](#tbl-matched-sets) shows the first two of them.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > infert |>
> >   filter(stratum <= 2) |>
> >   arrange(stratum, desc(case)) |>
> >   mutate(case = ifelse(case == 1, "Case", "Control")) |>
> >   select(stratum, case, age, parity, education, spontaneous, induced) |>
> >   knitr::kable(
> >     col.names = c(
> >       "Set", "Status", "Age", "Parity",
> >       "Education", "Spontaneous", "Induced"
> >     )
> >   )
> > ```
> >
> > | Set | Status  | Age | Parity | Education | Spontaneous | Induced |
> > |----:|:--------|----:|-------:|:----------|------------:|--------:|
> > |   1 | Case    |  26 |      6 | 0-5yrs    |           2 |       1 |
> > |   1 | Control |  26 |      6 | 0-5yrs    |           0 |       2 |
> > |   1 | Control |  26 |      6 | 0-5yrs    |           0 |       2 |
> > |   2 | Case    |  42 |      1 | 0-5yrs    |           0 |       1 |
> > |   2 | Control |  42 |      1 | 0-5yrs    |           0 |       0 |
> > |   2 | Control |  42 |      1 | 0-5yrs    |           0 |       0 |
> >
> > Table 2.2: Two [matched sets](#def-matched-set) from the infertility study, with the numbers of earlier spontaneous and induced abortions (2 stands for two or more).
>
> The study has 83 matched sets. All but one of them have two controls.

> **NOTE:**
>
> **Definition 2.6 (Logistic model for matched sets)** Let $Y_{sj}$ be 1 if person $j$ in [matched set](#def-matched-set) $s$ is a case, and 0 otherwise. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj}$ be that person’s [covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector), and let $\pi_{sj} \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(Y_{sj} = 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj}\right)\mathclose{}}$.
>
> The **logistic model for matched sets** gives each set its own [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $\alpha_s$, and uses the same [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in every set [\[11\]](#ref-wiktionary_matched), [\[14\]](#ref-wiktionary_logistic), [\[15\]](#ref-wiktionary_model), [\[16\]](#ref-wiktionary_sets):
>
> $${\operatorname{logit}\mathopen{}\left\{\pi_{sj}\right\}\mathclose{}} = \alpha_s + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{2.29}$$
>
> The [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors).

> **NOTE:**
>
> **Exercise 2.4 (The probability of being the case)** A [matched set](#def-matched-set) has two people. Before we know who is the case, the first person has [odds](../chapters/binary-outcome-associations.llms.md#def-odds) 1/4 of being a case, and the second person has odds 3/4. Their [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt).
>
> Find the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the first person is the case, given that exactly one of them is a case.

> **NOTE:**
>
> *Solution 2.4* (The probability of being the case). [Odds](../chapters/binary-outcome-associations.llms.md#def-odds) of 1/4 are a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of 1/5, and odds of 3/4 are a probability of 3/7.
>
> - Only the first person is a case with probability $\frac{1}{5} \cdot \frac{4}{7} = \frac{4}{35}$.
> - Only the second person is a case with probability $\frac{4}{5} \cdot \frac{3}{7} = \frac{12}{35}$.
>
> The [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) is $\frac{4/35}{4/35 + 12/35} = \frac{4}{16} = \frac{1}{4}$. This answer is the first person’s odds divided by the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the two odds: $\frac{1/4}{1/4 + 3/4} = \frac{1}{4}$.

> **NOTE:**
>
> **Theorem 2.5 (Given one case per set, the case probabilities don’t depend on the set intercept term)** Suppose that the [logistic model for matched sets](#def-set-logistic) holds and that set $s$ has $m$ people. Given that exactly one of them is a case, the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that person $k$ is the case depends on $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ but not on $\alpha_s$:
>
> $${\Pr\mathopen{}\left(Y_{sk} = 1 \mid\sum_{j=1}^{m} Y_{sj} = 1\right)\mathclose{}}
> = \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sk} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{\sum_{j=1}^{m} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \tag{2.30}$$

> **NOTE:**
>
> *Proof*. Let $\omega_j \stackrel{\text{def}}{=}\pi_{sj} / (1 - \pi_{sj})$ be the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) that person $j$ is a case, so that $\pi_{sj} = \omega_j (1 - \pi_{sj})$. Let $C \stackrel{\text{def}}{=}\prod_{j=1}^{m} (1 - \pi_{sj})$. The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that person $k$ is the only case is:
>
> $$\begin{aligned}
> \pi_{sk} {\prod_{j \ne k} \mathopen{}\left(1 - \pi_{sj}\right)\mathclose{}}
> &= \omega_k \mathopen{}\left(1 - \pi_{sk}\right)\mathclose{} {\prod_{j \ne k} \mathopen{}\left(1 - \pi_{sj}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(write } \pi_{sk} \text{ with the odds)}
> \\
> &= \omega_k \prod_{j=1}^{m} \mathopen{}\left(1 - \pi_{sj}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(include the factor for person } k \text{ in the product)}
> \\
> &= \omega_k C
> \\ &\quad \text{(definition of } C \text{)}
> \end{aligned}
> \tag{2.31}$$
>
> Exactly one person is a case with probability $\sum_{j=1}^{m} \omega_j C$, the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of these probabilities over the people in the set. So:
>
> $$\begin{aligned}
> {\Pr\mathopen{}\left(Y_{sk} = 1 \mid\sum_{j=1}^{m} Y_{sj} = 1\right)\mathclose{}}
> &= \frac{\omega_k C}{\sum_{j=1}^{m} \omega_j C}
> \\ &\quad \text{(conditional probability)}
> \\
> &= \frac{\omega_k}{\sum_{j=1}^{m} \omega_j}
> \\ &\quad \text{(divide top and bottom by } C \text{)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\alpha_s + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sk} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{\sum_{j=1}^{m} {\operatorname{exp}\mathopen{}\left\{\alpha_s + \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(logistic model)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sk} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{\sum_{j=1}^{m} {\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(split the exponentials)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sk} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} \sum_{j=1}^{m} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(factor } {\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} \text{ out of the sum)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sk} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{\sum_{j=1}^{m} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by } {\operatorname{exp}\mathopen{}\left\{\alpha_s\right\}\mathclose{}} \text{)}
> \end{aligned}
> \tag{2.32}$$

> **NOTE:**
>
> **Example 2.10 (A set with one exposed person)** A [matched set](#def-matched-set) has one exposed person and two unexposed people. Suppose that exposure multiplies the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of being a case by 4. By [Theorem 2.5](#thm-matched-set-prob), the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that the exposed person is the case is $4 / (4 + 1 + 1) = 2/3$. The probability is the same in a set of young women and in a set of older women, even if the two sets have very different [intercept terms](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept).

> **NOTE:**
>
> **Definition 2.7 (Conditional likelihood for matched sets)** Suppose that there are $n$ [matched sets](#def-matched-set), that set $s$ has $m_s$ people, and that person $k_s$ is its case. The **conditional likelihood** for matched sets is the product of their [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) from [Theorem 2.5](#thm-matched-set-prob):
>
> $${\mathcal{L}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}} \stackrel{\text{def}}{=}\prod_{s=1}^{n} \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{s k_s} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{\sum_{j=1}^{m_s} {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{sj} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> \tag{2.33}$$
>
> Each [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is over the $m_s$ people in set $s$.

> **NOTE:**
>
> **Definition 2.8 (Conditional logistic regression)**
>
> **Conditional logistic regression** [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ in the [logistic model for matched sets](#def-set-logistic) by the value that maximizes the [conditional likelihood](#def-matched-conditional-lik) [\[17\]](#ref-wikipedia_conditional_logistic_regression).

> **NOTE:**
>
> *Remark 2.3* (The set intercept terms are a problem for maximum likelihood). An [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) for each set would mean 83 of them for only 248 women in [Example 2.9](#exm-matched-set). A larger study would have more women, but each new set would also bring a new intercept term. We don’t want to know the intercept terms themselves. [Conditional logistic regression](#def-conditional-logistic) removes them from the [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik).

> **NOTE:**
>
> **Example 2.11 (Two ways to fit the infertility study)** We fit the infertility [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of [Example 2.9](#exm-matched-set) in two ways: by [conditional logistic regression](#def-conditional-logistic) with [`survival::clogit()`](https://rdrr.io/pkg/survival/man/clogit.html), and by ordinary [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with one [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for each set.
>
> Show R code
>
> ``` downlit
> library(survival)
> clogit_fit <- clogit(
>   case ~ spontaneous + induced + strata(stratum),
>   data = infert
> )
> set_glm <- glm(
>   case ~ spontaneous + induced + factor(stratum),
>   family = binomial,
>   data = infert
> )
> stopifnot(set_glm$converged)
> ```
>
> Show R code
>
> ``` downlit
> abortion_terms <- c("spontaneous", "induced")
> infert_ors <- list(
>   "Conditional" = clogit_fit,
>   "Set indicators" = set_glm
> ) |>
>   lapply(\(fit) {
>     est <- coef(fit)[abortion_terms]
>     se <- sqrt(diag(vcov(fit)))[abortion_terms]
>     tibble(
>       exposure = abortion_terms,
>       or = exp(est),
>       lower = exp(est - qnorm(0.975) * se),
>       upper = exp(est + qnorm(0.975) * se)
>     )
>   }) |>
>   bind_rows(.id = "method")
> or_for <- function(m, x) {
>   with(infert_ors, or[method == m & exposure == x])
> }
> ```
>
> In conditional logistic regression, each additional spontaneous abortion, up to two, multiplies the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of secondary infertility by 7.3, and each additional induced abortion multiplies them by 4.1. The [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are much larger in the model with [set indicators](https://morrison-lab.github.io/sds/data.html#def-indicator-variable): 25.3 and 8.9. [Figure 2.2](#fig-conditional-logistic) compares the two methods.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot(infert_ors) +
> >   aes(
> >     x = or, y = exposure, xmin = lower, xmax = upper,
> >     color = method, shape = method
> >   ) +
> >   geom_pointrange(position = position_dodge(width = 0.5)) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   scale_x_log10() +
> >   labs(
> >     x = "Odds ratio per additional abortion (log scale)",
> >     y = "",
> >     color = "",
> >     shape = ""
> >   )
> > ```
> >
> > [![Estimated odds ratios with 95% confidence intervals on a log scale, for spontaneous and induced abortions. Conditional logistic regression gives about 7 and 4. Logistic regression with set indicators gives about 25 and 9.](study-designs_files/figure-revealjs/clogit-infert-plot-1.png)](study-designs_files/figure-revealjs/clogit-infert-plot-1.png "Figure 2.2: Logistic regression with set indicators gives larger odds ratios than conditional logistic regression in the infertility study.  Lines show 95% confidence intervals.")
> >
> > Figure 2.2: [Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with [set indicators](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) gives larger [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) than [conditional logistic regression](#def-conditional-logistic) in the infertility study. Lines show 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> **Theorem 2.6 (The conditional odds ratio for matched pairs is a ratio of discordant pairs)** Suppose that every [matched set](#def-matched-set) has one case and one [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control), and that the only [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is a binary exposure. Let $a$ be the number of pairs in which only the case is exposed, and let $b$ be the number in which only the control is exposed. If both numbers are positive, the [conditional logistic regression](#def-conditional-logistic) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio):
>
> $${\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} = \frac{a}{b}
> \tag{2.34}$$

> **NOTE:**
>
> *Proof*. By [Theorem 2.5](#thm-matched-set-prob), a pair contributes ${\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} / ({\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1)$ if only the case is exposed, and $1 / ({\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1)$ if only the [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) is exposed. A pair whose two members have the same exposure contributes $1/2$, which doesn’t depend on $\beta$. So for some constant $c$, the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [conditional likelihood](#def-matched-conditional-lik) is:
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\beta\right)\mathclose{}}
> &= a {\operatorname{log}\mathopen{}\left\{\frac{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1}\right\}\mathclose{}} + b {\operatorname{log}\mathopen{}\left\{\frac{1}{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1}\right\}\mathclose{}} + c
> \\ &\quad \text{(sum over pairs)}
> \\
> &= a \beta- a {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1\right\}\mathclose{}} - b {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1\right\}\mathclose{}} + c
> \\ &\quad \text{(log of a quotient)}
> \\
> &= a \beta- (a + b) {\operatorname{log}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1\right\}\mathclose{}} + c
> \\ &\quad \text{(collect terms)}
> \end{aligned}
> \tag{2.35}$$
>
> Its [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is:
>
> $$\ell'(\beta) = a - (a + b) \frac{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1}
> \tag{2.36}$$
>
> Setting the derivative to 0 gives:
>
> $$\begin{aligned}
> (a + b) \frac{{\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} + 1} &= a && \text{(add to both sides)}
> \\
> (a + b) {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} &= a ({\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} + 1) && \text{(multiply)}
> \\
> a {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} + b {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} &= a {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} + a && \text{(distribute)}
> \\
> b {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} &= a && \text{(subtract } a {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} \text{)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} &= \frac{a}{b} && \text{(divide by } b \text{)}
> \end{aligned}
> \tag{2.37}$$
>
> In [Equation 2.36](#eq-matched-pairs-score), ${\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} / ({\operatorname{exp}\mathopen{}\left\{\beta\right\}\mathclose{}} + 1)$ increases with $\beta$, so the derivative decreases with $\beta$. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is therefore [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave), and the solution is its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum).

> **NOTE:**
>
> **Example 2.12 (Pairs from the infertility study)** We keep each case and the first of her [controls](https://morrison-lab.github.io/sds/categorical-tests.html#def-control), and compare women who had any spontaneous abortion with women who had none:
>
> Show R code
>
> ``` downlit
> infert_pairs <- infert |>
>   arrange(stratum, desc(case)) |>
>   slice_head(n = 2, by = stratum) |>
>   mutate(any_spontaneous = as.numeric(spontaneous > 0))
> pair_exposure <- infert_pairs |>
>   mutate(status = ifelse(case == 1, "case", "control")) |>
>   tidyr::pivot_wider(
>     id_cols = stratum,
>     names_from = status,
>     values_from = any_spontaneous
>   )
> only_case <- with(pair_exposure, sum(case == 1 & control == 0))
> only_control <- with(pair_exposure, sum(case == 0 & control == 1))
> pairs_fit <- clogit(
>   case ~ any_spontaneous + strata(stratum),
>   data = infert_pairs
> )
> stopifnot(all.equal(exp(coef(pairs_fit)[[1]]), only_case / only_control))
> ```
>
> Only the case was exposed in 38 pairs, and only the control was exposed in 8 others. By [Theorem 2.6](#thm-matched-pairs-or), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is 38/8 = 4.75, and [`clogit()`](https://rdrr.io/pkg/survival/man/clogit.html) returns the same value. The other 37 sets don’t affect the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> **Theorem 2.7 (With one intercept term per pair, the estimated odds ratio is the square of the conditional estimate)** Take the [matched sets](#def-matched-set) and the binary [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of [Theorem 2.6](#thm-matched-pairs-or), with the same positive numbers $a$ and $b$. Fit the [logistic model for matched sets](#def-set-logistic) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), with one [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) $\hat{\alpha}_s$ for each pair. The [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ${\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}}$ of the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [conditional logistic regression](#def-conditional-logistic) estimate $a / b$:
>
> $${\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} = {\mathopen{}\left(\frac{a}{b}\right)\mathclose{}}^2
> \tag{2.38}$$

> **NOTE:**
>
> *Proof*. A person with [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) $\eta$ and [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$ adds $y\eta- {\operatorname{log}\mathopen{}\left\{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}$ to the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). The [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) this term with respect to $\eta$ is:
>
> $$\begin{aligned}
> \frac{d }{d \eta} \mathopen{}\left(y\eta- {\operatorname{log}\mathopen{}\left\{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}}\right)\mathclose{}
> &= y- \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} && \text{(differentiate)}
> \\
> &= y- {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} && \text{(expit function)}
> \end{aligned}
> \tag{2.39}$$
>
> One minus the [expit](../chapters/binary-outcome-associations.llms.md#def-expit) of $\eta$ is the expit of $-\eta$. The third line multiplies the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) and the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) by ${\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> 1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}
> &= \frac{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} - \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} && \text{(common denominator)}
> \\
> &= \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} && \text{(subtract)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}} + 1} && \text{(multiply by 1)}
> \\
> &= {\operatorname{expit}\mathopen{}\left\{-\eta\right\}\mathclose{}} && \text{(expit function)}
> \end{aligned}
> \tag{2.40}$$
>
> The [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) for the intercept term of a pair adds [Equation 2.39](#eq-prf-set-indicator-person) over its two members. One member is a [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), so the two outcomes add up to 1.
>
> - **If one member is exposed:** the log-odds are $\hat{\alpha}_s + \hat{\beta}$ for the exposed member and $\hat{\alpha}_s$ for the other member. The score equation and [Equation 2.40](#eq-prf-set-indicator-negative) give:
>
> $$\begin{aligned}
> 1 - {\operatorname{expit}\mathopen{}\left\{\hat{\alpha}_s + \hat{\beta}\right\}\mathclose{}} - {\operatorname{expit}\mathopen{}\left\{\hat{\alpha}_s\right\}\mathclose{}} &= 0 && \text{(score equation)}
> \\
> {\operatorname{expit}\mathopen{}\left\{\hat{\alpha}_s + \hat{\beta}\right\}\mathclose{}} &= 1 - {\operatorname{expit}\mathopen{}\left\{\hat{\alpha}_s\right\}\mathclose{}} && \text{(add to both sides)}
> \\
> {\operatorname{expit}\mathopen{}\left\{\hat{\alpha}_s + \hat{\beta}\right\}\mathclose{}} &= {\operatorname{expit}\mathopen{}\left\{-\hat{\alpha}_s\right\}\mathclose{}} && \text{(change the sign)}
> \\
> \hat{\alpha}_s + \hat{\beta}&= -\hat{\alpha}_s && \text{(invert expit)}
> \\
> 2 \hat{\alpha}_s &= -\hat{\beta}&& \text{(collect terms)}
> \\
> \hat{\alpha}_s &= -\frac{\hat{\beta}}{2} && \text{(divide by 2)}
> \end{aligned}
> \tag{2.41}$$
>
> - **If both members have the same [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure):** they have the same log-odds. The score equation says that their two equal [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) add up to 1, so each is $1/2$.
>
> According to [Equation 2.41](#eq-prf-set-indicator-intercept), the log-odds of the exposed member are $-\hat{\beta}/2 + \hat{\beta}$, which equals $\hat{\beta}/2$.
>
> The score equation for $\beta$ adds [Equation 2.39](#eq-prf-set-indicator-person) over the exposed people:
>
> - **If only the case is exposed:** the pair adds $1 - {\operatorname{expit}\mathopen{}\left\{\hat{\beta}/2\right\}\mathclose{}}$.
> - **If only the [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) is exposed:** the pair adds $-{\operatorname{expit}\mathopen{}\left\{\hat{\beta}/2\right\}\mathclose{}}$.
> - **If both are exposed:** the pair adds $1 - 1/2 - 1/2$, which is 0.
> - **If neither is exposed:** the pair adds 0.
>
> The score equation is therefore:
>
> $$\begin{aligned}
> a \mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}}\right)\mathclose{} - b {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} &= 0 % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> && \text{(add over the pairs)}
> \\
> a - a {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} - b {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} &= 0 && \text{(distribute)}
> \\
> (a + b) {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} &= a && \text{(add to both sides)}
> \\
> {\operatorname{expit}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} &= \frac{a}{a + b} && \text{(divide by } a + b \text{)}
> \end{aligned}
> \tag{2.42}$$
>
> The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) for the probability $a / (a + b)$ are $a / b$, because its [complement](https://morrison-lab.github.io/pds/probability-basics.html#def-complement) has probability $b / (a + b)$. The odds are also the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the log-odds:
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}} &= \frac{a}{b} && \text{(two forms of the odds)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\frac{\hat{\beta}}{2}\right\}\mathclose{}}^2 &= {\mathopen{}\left(\frac{a}{b}\right)\mathclose{}}^2 && \text{(square both sides)}
> \\
> {\operatorname{exp}\mathopen{}\left\{\hat{\beta}\right\}\mathclose{}} &= {\mathopen{}\left(\frac{a}{b}\right)\mathclose{}}^2 && \text{(add the exponents)}
> \end{aligned}
> \tag{2.43}$$
>
> According to [Corollary: Derivative of expit](../chapters/logistic-regression.llms.md#cor-deriv-expit), the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) [Equation 2.39](#eq-prf-set-indicator-person) is $-{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right)\mathclose{}$, which is negative. Each person’s term is therefore [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) in $\eta$, and $\eta$ is a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [intercept terms](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) and $\beta$. The log-likelihood is therefore concave in them too, so the solution is its [maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum).

> **NOTE:**
>
> **Example 2.13 (Set indicators for the infertility pairs)** Kleinbaum and Klein [\[18, p. 398\]](#ref-kleinbaum2010logistic) state [Theorem 2.7](#thm-set-indicator-or) without a proof. We fit [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with an [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for each pair in [Example 2.12](#exm-matched-pairs-or), and compare it with [`clogit()`](https://rdrr.io/pkg/survival/man/clogit.html):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > pairs_glm <- glm(
> >   case ~ any_spontaneous + factor(stratum),
> >   family = "binomial",
> >   data = infert_pairs
> > )
> > pairs_glm_logor <- coef(pairs_glm)[["any_spontaneous"]]
> > pairs_glm_or <- exp(pairs_glm_logor)
> > squared_or <- (only_case / only_control)^2
> > stopifnot(pairs_glm$converged)
> > stopifnot(abs(pairs_glm_or - squared_or) < 1e-6)
> > pairs_clogit_logor <- coef(pairs_fit)[["any_spontaneous"]]
> > pairs_columns <- c(
> >   "Method", "Estimated difference in log-odds", "Estimated odds ratio"
> > )
> > tibble::tribble(
> >   ~method, ~log_or,
> >   "Conditional logistic regression", pairs_clogit_logor,
> >   "Logistic regression with set indicators", pairs_glm_logor
> > ) |>
> >   mutate(odds_ratio = exp(log_or)) |>
> >   knitr::kable(digits = 2, col.names = pairs_columns)
> > ```
> >
> > | Method | Estimated difference in log-odds | Estimated odds ratio |
> > |:---|---:|---:|
> > | Conditional logistic regression | 1.56 | 4.75 |
> > | Logistic regression with set indicators | 3.12 | 22.56 |
> >
> > Table 2.3: [Conditional logistic regression](#def-conditional-logistic) and [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with an [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) for each set, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to one [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) per [case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) from the infertility study.
>
> In [Table 2.3](#tbl-set-indicator-or), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) from the [set indicators](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is 22.6, which is the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of 38/8. The estimated [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) is twice as large as the one from [`clogit()`](https://rdrr.io/pkg/survival/man/clogit.html). A larger study would not remove this problem: [Equation 2.38](#eq-set-indicator-or) depends only on the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of $a$ to $b$.

> **NOTE:**
>
> *Remark 2.4* (Links to the Cox model, and limits of matching).
>
> The [conditional likelihood](#def-matched-conditional-lik) has the form of a [Cox partial likelihood](../chapters/exam-formula-sheet.llms.md#def-ph-partial-lik): a [matched set](#def-matched-set) plays the role of a [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set), and its case plays the role of the person who fails. The [`clogit()`](https://rdrr.io/pkg/survival/man/clogit.html) function uses this fact. It fits a stratified [Cox model](../chapters/proportional-hazards-models.llms.md#def-ph-model) in which each set is a stratum [\[19\]](#ref-therneau2024survival).
>
> A matching variable has the same value for everyone in a set, so its term cancels in [Equation 2.30](#eq-matched-set-prob) just as the [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) does. A matched study therefore can’t [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the association between a matching variable and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

# 3 Cross-sectional studies

A cross-sectional study observes each person at one time. It records who has the disease at that time, but not who develops the disease later. So it can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence), which is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of having the disease at a given time. [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) is a different quantity: it is the probability of developing the disease during a period.

In this section, $S$ is the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) that a person has the disease at the time of the survey, and $E$ is the event that a person is exposed.

Only [some cross-sectional samples](../chapters/binary-outcome-associations.llms.md#odds-ratios-in-cross-sectional-studies) can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence). This section asks a different question: what a prevalence comparison says about [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi).

> **NOTE:**
>
> **Definition 3.1 (Prevalence ratio)** The **prevalence ratio** compares the [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) of a disease in the exposed and unexposed groups [\[20\]](#ref-wiktionary_prevalence), [\[21\]](#ref-wiktionary_ratio):
>
> $${\text{ϙ}_{\pi}\mathopen{}\left(E, \neg E\right)\mathclose{}} \stackrel{\text{def}}{=}\frac{{{\Pr\mathopen{}\left(S \mid E\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(S \mid\neg E\right)\mathclose{}}}}
> \tag{3.1}$$

> **NOTE:**
>
> **Example 3.1 (Prevalence ratio from a survey)**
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
> \tag{3.2}$$
>
> Chronic bronchitis is 1.5 times as common in the smokers as in the nonsmokers.

> **NOTE:**
>
> **Exercise 3.1 (Naming what affects the number of existing cases)** Besides the [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), what else affects how many people have a disease at a given time?

> **NOTE:**
>
> *Solution 3.1*. The time that each case lasts also matters, as [Theorem 3.1](#thm-prevalence-odds) shows.

> **NOTE:**
>
> **Theorem 3.1 (Prevalence odds are the rate of new cases times the mean duration)** Suppose that a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has a constant size $N$, of whom a constant number $M$ have the disease. People without the disease develop it at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of $\lambda$ per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). People with the disease recover or die at a rate of $1/m$ per person-year, where $m$ is the mean duration of the disease in years, and a person without the disease replaces each person who dies.
>
> Then the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of having the disease equal the rate of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) times the mean duration:
>
> $$\omega(S) = \lambda m
> \tag{3.3}$$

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
> \tag{3.4}$$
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
> && \text{(multiply top and bottom by } N \text{)}
> \\ &= \lambda m
> && \text{(by the balance equation)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> **Example 3.2 (An exposure that prolongs a disease without causing it)** Suppose that exposed and unexposed people both develop a disease at a [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of 0.02 per [person-year](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years). The exposure doesn’t change the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of getting the disease. But the disease lasts 5 years on average in unexposed people, and 10 years on average in exposed people, perhaps because the exposure helps patients to live longer.
>
> By [Theorem 3.1](#thm-prevalence-odds), the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of having the disease are:
>
> $$\begin{aligned}
> \omega(S \mid\neg E) &= 0.02 \cdot 5 = 0.1
> \\ \omega(S \mid E) &= 0.02 \cdot 10 = 0.2
> \end{aligned}
> \tag{3.6}$$
>
> We use the [inverse odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds) to turn these odds into [prevalences](https://morrison-lab.github.io/sds/classification.html#def-prevalence):
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(S \mid\neg E\right)\mathclose{}}} &= \frac{0.1}{1 + 0.1} = 0.091
> \\ {{\Pr\mathopen{}\left(S \mid E\right)\mathclose{}}} &= \frac{0.2}{1 + 0.2} = 0.167
> \end{aligned}
> \tag{3.7}$$
>
> The [prevalence ratio](#def-prevalence-ratio) is 1.83, although the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 1. [Figure 3.1](#fig-prevalence-duration) shows both groups on the same curve.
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
> >   labs(x = "Mean duration of the disease (years)", y = "Prevalence")
> > ```
> >
> > [![Prevalence against the mean duration of the disease, from 0 to 20 years. The curve starts at 0 and rises to about 0.29, bending slightly downward. One point marks the unexposed group at 5 years and a prevalence of 0.09, and another marks the exposed group at 10 years and a prevalence of 0.17.](study-designs_files/figure-revealjs/prevalence-duration-plot-1.png)](study-designs_files/figure-revealjs/prevalence-duration-plot-1.png "Figure 3.1: Prevalence by the mean duration of a disease, when new cases occur at the same rate in everyone.")
> >
> > Figure 3.1: [Prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) by the mean duration of a disease, when new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) [occur](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) at the same [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) in everyone.

> **NOTE:**
>
> **Corollary 3.1 (The prevalence odds ratio is the rate ratio times the ratio of the mean durations)** Suppose that the conditions of [Theorem 3.1](#thm-prevalence-odds) hold among exposed people and among unexposed people. Let $\lambda_1$ and $\lambda_0$ be the [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) in the two groups, and let $m_1$ and $m_0$ be the mean durations of the disease. Let $E$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) being exposed and let $S$ denote having the disease. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for having the disease is the [rate ratio](#def-rate-ratio) times the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the mean durations:
>
> $$\frac{\omega(S \mid E)}{\omega(S \mid\neg E)} = \frac{\lambda_1}{\lambda_0} \cdot\frac{m_1}{m_0}
> \tag{3.8}$$

> **NOTE:**
>
> *Proof*. Use [Equation 3.3](#eq-prevalence-odds) in each group:
>
> $$\begin{aligned}
> \frac{\omega(S \mid E)}{\omega(S \mid\neg E)}
> &= \frac{\lambda_1 m_1}{\lambda_0 m_0} && \text{(prevalence odds)}
> \\
> &= \frac{\lambda_1}{\lambda_0} \cdot\frac{m_1}{m_0} && \text{(split the fraction)}
> \end{aligned}
> \tag{3.9}$$

> **NOTE:**
>
> **Example 3.3 (The rate ratio implied by the bronchitis survey)**
>
> In the survey of [Example 3.1](#exm-prevalence-ratio), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for having chronic bronchitis is:
>
> $$\frac{60 / 340}{60 / 540} = 1.59
> \tag{3.10}$$
>
> Suppose that the conditions of [Corollary 3.1](#cor-prevalence-odds-ratio) hold. The survey doesn’t record how long the disease lasts, so the [rate ratio](#def-rate-ratio) depends on what we assume about the mean durations:
>
> - **If the disease lasts equally long in both groups:** the rate ratio is also 1.59.
> - **If it lasts 1.5 times as long in smokers:** the rate ratio is 1.59 divided by 1.5, which is 1.06. Smokers and nonsmokers then get the disease at nearly the same [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate), and the odds ratio comes mostly from the longer duration.

> **NOTE:**
>
> **Exercise 3.2 (Reading a prevalence ratio as a risk ratio)** A cross-sectional study takes a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) and [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) a [prevalence ratio](#def-prevalence-ratio).
>
> Can we interpret this estimate as a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR)?

> **NOTE:**
>
> *Solution 3.2* (Reading a prevalence ratio as a risk ratio). In general, we can’t. The [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) makes the survey represent the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), so it lets us [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [prevalence ratio](#def-prevalence-ratio). It doesn’t turn [prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) into [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). By [Theorem 3.1](#thm-prevalence-odds), an exposure can change the prevalence through the [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) of new [cases](https://morrison-lab.github.io/sds/categorical-tests.html#def-case), the duration of the disease, or both. [Example 3.2](#exm-prevalence-duration) has a prevalence ratio of 1.83 with a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) of 1.
>
> The prevalence ratio is close to a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) only under extra assumptions:
>
> - *The conditions of [Theorem 3.1](#thm-prevalence-odds) hold in each group.* In particular, prevalence is stable over time.
> - *The mean duration is the same in both groups.* The durations then cancel in [Equation 3.8](#eq-prevalence-odds-ratio), so the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the prevalence [odds](../chapters/binary-outcome-associations.llms.md#def-odds) equals the [rate ratio](#def-rate-ratio).
> - *The disease is rare in both groups.* [Odds ratios are close to ratios of probabilities](../chapters/binary-outcome-associations.llms.md#thm-rare-disease-or-rr) for rare [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event). [Figure 2.1](#fig-three-ratios) shows that rate ratios are also close to risk ratios when the risks are small.
> - *The exposure came before the disease.* In a cross-sectional study, the disease may have changed the exposure instead.

# References

\[1\]

J. Weiss and W. Xu, *Swimplot: Tools for creating swimmers plots using ’ggplot2’*. 2021. doi: [10.32614/CRAN.package.swimplot](https://doi.org/10.32614/CRAN.package.swimplot).

\[2\]

E. J. Freireich *et al.*, “The effect of 6-mercaptopurine on the duration of steroid-induced remissions in acute leukemia,” *Blood*, vol. 21, pp. 699–716, 1963.

\[3\]

J. Crowley and M. Hu, “Covariance analysis of heart transplant survival data,” *Journal of the American Statistical Association*, vol. 72, no. 357, pp. 27–36, 1977, doi: [10.1080/01621459.1977.10479903](https://doi.org/10.1080/01621459.1977.10479903).

\[4\]

P. K. Andersen *et al.*, “Analysis of time-to-event for observational studies: Guidance to the use of intensity models.” 2020. doi: [10.48550/arXiv.2005.13271](https://doi.org/10.48550/arXiv.2005.13271).

\[5\]

J. A. Labrecque, M. M. G. Hunink, M. A. Ikram, and M. K. Ikram, “Do case-control studies always estimate odds ratios?” *American Journal of Epidemiology*, vol. 190, no. 2, pp. 318–321, 2021, doi: [10.1093/aje/kwaa167](https://doi.org/10.1093/aje/kwaa167).

\[6\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[7\]

Wiktionary contributors, “Sampling — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/sampling>

\[8\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[9\]

Wikipedia contributors, “Rate ratio — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Rate_ratio>

\[10\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[11\]

Wiktionary contributors, “Matched — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/matched>

\[12\]

Wiktionary contributors, “Set — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/set>

\[13\]

D. Trichopoulos, N. Handanos, J. Danezis, A. Kalandidi, and V. Kalapothaki, “Induced abortion and secondary infertility,” *BJOG: An International Journal of Obstetrics & Gynaecology*, vol. 83, no. 8, pp. 645–650, 1976, doi: [10.1111/j.1471-0528.1976.tb00904.x](https://doi.org/10.1111/j.1471-0528.1976.tb00904.x).

\[14\]

Wiktionary contributors, “Logistic — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/logistic>

\[15\]

Wiktionary contributors, “Model — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/model>

\[16\]

Wiktionary contributors, “Sets — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/sets>

\[17\]

Wikipedia contributors, “Conditional logistic regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Conditional_logistic_regression>

\[18\]

D. G. Kleinbaum and M. Klein, *Logistic regression: A self-learning text*, 3rd ed. Springer, 2010. Available: <https://link.springer.com/book/10.1007/978-1-4419-1742-3>

\[19\]

T. M. Therneau, *survival: Survival analysis*. 2024. Available: <https://CRAN.R-project.org/package=survival>

\[20\]

Wiktionary contributors, “Prevalence — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/prevalence>

\[21\]

Wiktionary contributors, “Ratio — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/ratio>

Back to top
